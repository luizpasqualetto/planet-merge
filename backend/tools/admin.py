"""Look after the online leaderboard from your own computer.

Uses your local AWS credentials (the same ones `sam deploy` uses).

  python tools/admin.py --table TABLE list normal [--top 100]
  python tools/admin.py --table TABLE delete normal ID [ID ...]
  python tools/admin.py --table TABLE delete-name normal NAME
  python tools/admin.py --table TABLE clear normal      (asks before wiping)

TABLE is the stack's TableName output. Add --region if it isn't your default.
"""

from __future__ import annotations

import argparse
import sys

import boto3
from boto3.dynamodb.conditions import Attr, Key


def _all(table, mode: str, **extra):
    kwargs = {"KeyConditionExpression": Key("pk").eq(f"MODE#{mode}"), "ScanIndexForward": False, **extra}
    while True:
        page = table.query(**kwargs)
        yield from page.get("Items", [])
        if "LastEvaluatedKey" not in page:
            return
        kwargs["ExclusiveStartKey"] = page["LastEvaluatedKey"]


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--table", required=True)
    p.add_argument("--region")
    sub = p.add_subparsers(dest="cmd", required=True)
    ls = sub.add_parser("list")
    ls.add_argument("mode", choices=["normal", "hard"])
    ls.add_argument("--top", type=int, default=50)
    de = sub.add_parser("delete")
    de.add_argument("mode", choices=["normal", "hard"])
    de.add_argument("ids", nargs="+")
    dn = sub.add_parser("delete-name")
    dn.add_argument("mode", choices=["normal", "hard"])
    dn.add_argument("name")
    cl = sub.add_parser("clear")
    cl.add_argument("mode", choices=["normal", "hard"])
    a = p.parse_args(argv)

    table = boto3.resource("dynamodb", region_name=a.region).Table(a.table)
    if a.cmd == "list":
        for i, it in enumerate(_all(table, a.mode)):
            if i >= a.top:
                break
            print(f"{i + 1:>4}. {it['id']}  {it['score']:>8}  {it['name']:<12}  tier {it['tier']}  {it['seconds']}s  {it['date']}")
        return 0
    if a.cmd == "delete":
        wanted = set(a.ids)
        doomed = [it for it in _all(table, a.mode) if it["id"] in wanted]
    elif a.cmd == "delete-name":
        doomed = list(_all(table, a.mode, FilterExpression=Attr("name").eq(a.name)))
    else:
        doomed = list(_all(table, a.mode))
        answer = input(f"Delete all {len(doomed)} {a.mode} scores? Type '{a.mode}' to confirm: ")
        if answer.strip() != a.mode:
            print("Nothing deleted.")
            return 1
    with table.batch_writer() as batch:
        for it in doomed:
            batch.delete_item(Key={"pk": it["pk"], "sk": it["sk"]})
    print(f"Deleted {len(doomed)} score(s). The game shows the change within about 30 seconds.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
