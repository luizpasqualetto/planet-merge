"""Planet Merge online leaderboard: one Lambda behind an API Gateway HTTP API.

  GET  /scores?mode=normal&limit=50   top scores of a mode, best first
  POST /scores                        {"mode", "name", "score", "tier", "seconds"}

Table layout (one DynamoDB table):
  pk = "MODE#normal", sk = "<score, 10 digits>#<inverted time>#<id>"
      A query on pk sorted descending gives the best score first, and among
      equal scores the older entry first (the game's local tables do the same).
  pk = "RATE#<hash of IP>", sk = "<hour>"
      Submission counter per visitor per hour. Removed by DynamoDB TTL
      (attribute "expires") shortly after the hour ends. The IP itself is
      never stored, only a salted hash.
CORS is handled by the HTTP API (see template.yaml), not here.
"""

from __future__ import annotations

import base64
import hashlib
import json
import os
import time
import uuid
from datetime import datetime, timezone

import boto3
from boto3.dynamodb.conditions import Key
from botocore.exceptions import ClientError

import rules

LIST_MAX = 100
LIST_DEFAULT = 50
BODY_MAX = 1024
# GET results are kept in memory for a few seconds so a busy minute costs a
# handful of table reads instead of one per visitor.
CACHE_SECONDS = float(os.environ.get("CACHE_SECONDS", "10"))
INVERT = 10**13
RANK_PAGES_MAX = 3

_table = None
_cache: dict[tuple[str, int], tuple[float, list]] = {}


def table():
    global _table
    if _table is None:
        _table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])
    return _table


def limits() -> dict:
    e = os.environ
    return {
        "max_score": {
            "normal": int(e.get("MAX_SCORE_NORMAL", "250000")),
            "hard": int(e.get("MAX_SCORE_HARD", "250000")),
        },
        "max_points_per_second": float(e.get("MAX_POINTS_PER_SECOND", "40")),
        "grace_points": int(e.get("GRACE_POINTS", "1000")),
        "max_seconds": float(e.get("MAX_SECONDS", str(6 * 3600))),
    }


def _response(status: int, body: dict, cache: int = 0) -> dict:
    headers = {"content-type": "application/json"}
    headers["cache-control"] = f"public, max-age={cache}" if cache else "no-store"
    return {"statusCode": status, "headers": headers, "body": json.dumps(body, separators=(",", ":"))}


def _error(status: int, code: str) -> dict:
    return _response(status, {"error": code})


def handler(event: dict, _context=None) -> dict:
    http = event.get("requestContext", {}).get("http", {})
    method = http.get("method", "GET")
    try:
        if method == "GET":
            return get_scores(event)
        if method == "POST":
            return post_score(event, http.get("sourceIp", ""))
        return _error(405, "method_not_allowed")
    except ClientError as exc:
        print(json.dumps({"level": "error", "where": method, "error": str(exc)}))
        return _error(503, "unavailable")


def _mode_param(event: dict) -> str | None:
    mode = (event.get("queryStringParameters") or {}).get("mode", "normal")
    return mode if mode in rules.MODES else None


def get_scores(event: dict) -> dict:
    mode = _mode_param(event)
    if mode is None:
        return _error(400, "bad_mode")
    try:
        limit = int((event.get("queryStringParameters") or {}).get("limit", LIST_DEFAULT))
    except ValueError:
        limit = LIST_DEFAULT
    limit = max(1, min(limit, LIST_MAX))
    return _response(200, {"mode": mode, "scores": top(mode, limit)}, cache=15)


def top(mode: str, limit: int) -> list:
    now = time.time()
    hit = _cache.get((mode, limit))
    if hit and now - hit[0] < CACHE_SECONDS:
        return hit[1]
    res = table().query(
        KeyConditionExpression=Key("pk").eq(f"MODE#{mode}"),
        ScanIndexForward=False,
        Limit=limit,
        ProjectionExpression="#i, #n, score, tier, #d",
        ExpressionAttributeNames={"#i": "id", "#n": "name", "#d": "date"},
    )
    rows = [
        {"rank": i + 1, "id": it["id"], "name": it["name"], "score": int(it["score"]),
         "tier": int(it["tier"]), "date": it["date"]}
        for i, it in enumerate(res.get("Items", []))
    ]
    _cache[(mode, limit)] = (now, rows)
    return rows


def _body(event: dict) -> dict | None:
    raw = event.get("body") or ""
    if event.get("isBase64Encoded"):
        raw = base64.b64decode(raw).decode("utf-8", "replace")
    if len(raw) > BODY_MAX:
        return None
    try:
        data = json.loads(raw)
    except ValueError:
        return None
    return data if isinstance(data, dict) else None


def _int(v) -> int | None:
    # bool is an int in Python; a score of true is not a score.
    if isinstance(v, bool):
        return None
    if isinstance(v, int):
        return v
    if isinstance(v, float) and v.is_integer():
        return int(v)
    return None


def post_score(event: dict, ip: str) -> dict:
    data = _body(event)
    if data is None:
        return _error(400, "bad_request")
    mode = data.get("mode")
    score = _int(data.get("score"))
    tier = _int(data.get("tier"))
    seconds = data.get("seconds")
    if not isinstance(mode, str) or score is None or tier is None \
            or isinstance(seconds, bool) or not isinstance(seconds, (int, float)):
        return _error(400, "bad_request")
    name = rules.clean_name(data.get("name", "") if isinstance(data.get("name"), str) else "")
    problem = rules.check_run(mode, score, tier, float(seconds), limits()) or rules.check_name(name)
    if problem:
        print(json.dumps({"level": "info", "rejected": problem, "mode": mode, "score": score,
                          "tier": tier, "seconds": seconds}))
        return _error(400, problem)
    if not take_rate_slot(ip):
        return _error(429, "rate_limited")

    now = time.time()
    entry_id = uuid.uuid4().hex[:12]
    sk = f"{score:010d}#{INVERT - int(now * 1000):013d}#{entry_id}"
    pk = f"MODE#{mode}"
    table().put_item(Item={
        "pk": pk, "sk": sk, "id": entry_id, "name": name, "score": score, "tier": tier,
        "seconds": int(seconds), "date": datetime.fromtimestamp(now, timezone.utc).strftime("%Y-%m-%d"),
        "created": int(now),
    })
    # Rank = 1 + entries that sort above this one.
    above = table().query(KeyConditionExpression=Key("pk").eq(pk) & Key("sk").gt(sk), Select="COUNT")
    count = above["Count"]
    # At most a few pages, so one submit can't read a huge table; past that the
    # rank is a lower bound, which only matters far below the visible top 50.
    pages = 1
    while "LastEvaluatedKey" in above and pages < RANK_PAGES_MAX:
        pages += 1
        above = table().query(KeyConditionExpression=Key("pk").eq(pk) & Key("sk").gt(sk),
                              Select="COUNT", ExclusiveStartKey=above["LastEvaluatedKey"])
        count += above["Count"]
    for key in [k for k in _cache if k[0] == mode]:
        del _cache[key]
    return _response(201, {"id": entry_id, "rank": count + 1, "name": name, "mode": mode})


def _ip_hash(ip: str) -> str:
    salt = os.environ.get("IP_SALT", "") or os.environ.get("TABLE_NAME", "")
    return hashlib.sha256(f"{salt}|{ip}".encode()).hexdigest()[:32]


def take_rate_slot(ip: str) -> bool:
    """Counts a submission for this visitor this hour; False when over the limit."""
    limit = int(os.environ.get("SUBMITS_PER_HOUR", "20"))
    hour = int(time.time() // 3600)
    try:
        table().update_item(
            Key={"pk": f"RATE#{_ip_hash(ip)}", "sk": str(hour)},
            UpdateExpression="ADD n :one SET expires = :exp",
            ConditionExpression="attribute_not_exists(n) OR n < :limit",
            ExpressionAttributeValues={":one": 1, ":limit": limit, ":exp": (hour + 2) * 3600},
        )
        return True
    except ClientError as exc:
        if exc.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return False
        raise
