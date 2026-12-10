import base64
import json

import app


def call(method, body=None, query=None, ip="1.2.3.4", b64=False):
    raw = json.dumps(body) if isinstance(body, dict) else body
    if b64 and raw is not None:
        raw = base64.b64encode(raw.encode()).decode()
    event = {"requestContext": {"http": {"method": method, "sourceIp": ip}},
             "queryStringParameters": query, "body": raw, "isBase64Encoded": b64}
    res = app.handler(event)
    return res["statusCode"], json.loads(res["body"]), res["headers"]


def run(name="Luiz", score=1000, mode="normal", tier=6, seconds=300):
    return {"name": name, "score": score, "mode": mode, "tier": tier, "seconds": seconds}


def test_empty_board(table):
    code, body, headers = call("GET", query={"mode": "normal"})
    assert code == 200 and body == {"mode": "normal", "scores": []}
    assert "max-age" in headers["cache-control"]


def test_submit_then_list_best_first(table):
    for i, s in enumerate([500, 3000, 1200]):
        code, body, _ = call("POST", run(name=f"P{i}", score=s), ip=f"10.0.0.{i}")
        assert code == 201
    code, body, _ = call("GET", query={"mode": "normal"})
    assert [r["score"] for r in body["scores"]] == [3000, 1200, 500]
    assert [r["rank"] for r in body["scores"]] == [1, 2, 3]
    assert set(body["scores"][0]) == {"rank", "id", "name", "score", "tier", "date"}


def test_submit_returns_rank_and_id(table):
    call("POST", run(score=5000), ip="a")
    call("POST", run(score=100), ip="b")
    code, body, _ = call("POST", run(name="Mid", score=2000), ip="c")
    assert code == 201 and body["rank"] == 2 and len(body["id"]) == 12 and body["name"] == "Mid"


def test_ties_keep_the_older_entry_first(table, monkeypatch):
    t = [1_000_000.0]
    monkeypatch.setattr(app.time, "time", lambda: t[0])
    call("POST", run(name="First", score=800), ip="a")
    t[0] += 5
    code, body, _ = call("POST", run(name="Second", score=800), ip="b")
    assert body["rank"] == 2
    _, board, _ = call("GET", query={"mode": "normal"})
    assert [r["name"] for r in board["scores"]] == ["First", "Second"]


def test_modes_are_separate(table):
    call("POST", run(mode="hard", score=700), ip="a")
    _, normal, _ = call("GET", query={"mode": "normal"})
    _, hard, _ = call("GET", query={"mode": "hard"})
    assert normal["scores"] == [] and [r["score"] for r in hard["scores"]] == [700]


def test_limit_param(table):
    for i in range(7):
        call("POST", run(score=100 + i), ip=f"ip{i}")
    _, body, _ = call("GET", query={"mode": "normal", "limit": "3"})
    assert [r["score"] for r in body["scores"]] == [106, 105, 104]
    code, body, _ = call("GET", query={"mode": "normal", "limit": "lots"})
    assert code == 200 and len(body["scores"]) == 7


def test_bad_mode_on_get(table):
    assert call("GET", query={"mode": "easy"})[0] == 400


def test_name_is_cleaned_and_checked(table):
    code, body, _ = call("POST", run(name="  <b>Ana</b> "))
    assert code == 201 and body["name"] == "bAnab"
    code, body, _ = call("POST", run(name="caralho"), ip="x")
    assert code == 400 and body["error"] == "name_rejected"


def test_cheats_and_junk_are_refused(table):
    for bad in [run(score=10**7), run(score=50000, seconds=10), run(tier=42), run(mode="easy"),
                {**run(), "score": "1000"}, {**run(), "score": True}, {**run(), "seconds": None},
                {**run(), "name": 5}]:
        code, body, _ = call("POST", bad)
        assert code == 400, bad
    assert call("POST", "not json")[0] == 400
    assert call("POST", "[1,2]")[0] == 400
    assert call("POST", json.dumps(run()) + " " * 2000)[0] == 400
    assert table.scan()["Items"] == []


def test_base64_bodies_work(table):
    assert call("POST", run(), b64=True)[0] == 201


def test_rate_limit_per_ip(table):
    for i in range(5):
        assert call("POST", run(score=100 + i), ip="9.9.9.9")[0] == 201
    code, body, _ = call("POST", run(score=999), ip="9.9.9.9")
    assert code == 429 and body["error"] == "rate_limited"
    assert call("POST", run(score=999), ip="8.8.8.8")[0] == 201


def test_ip_is_not_stored(table):
    call("POST", run(), ip="203.0.113.7")
    dump = json.dumps(table.scan()["Items"], default=str)
    assert "203.0.113.7" not in dump


def test_new_score_shows_despite_the_cache(table):
    call("POST", run(score=100), ip="a")
    call("GET", query={"mode": "normal"})
    call("POST", run(score=200), ip="b")
    _, body, _ = call("GET", query={"mode": "normal"})
    assert [r["score"] for r in body["scores"]] == [200, 100]


def test_other_methods(table):
    assert call("DELETE")[0] == 405


def test_admin_delete(table, capsys):
    import admin
    _, body, _ = call("POST", run(name="Spam", score=900), ip="a")
    call("POST", run(name="Ok", score=800), ip="b")
    assert admin.main(["--table", "scores", "delete", "normal", body["id"]]) == 0
    app._cache.clear()
    _, board, _ = call("GET", query={"mode": "normal"})
    assert [r["name"] for r in board["scores"]] == ["Ok"]
    admin.main(["--table", "scores", "delete-name", "normal", "Ok"])
    app._cache.clear()
    assert call("GET", query={"mode": "normal"})[1]["scores"] == []
