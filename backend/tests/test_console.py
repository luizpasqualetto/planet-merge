"""The console edition (console/leaderboard.yaml) must match the SAM one."""

import re
from pathlib import Path

import app
import index

ROOT = Path(__file__).resolve().parents[1]


def test_zip_entry_point_is_the_handler():
    assert index.handler is app.handler


def _env_names(text):
    block = text.split("Variables:", 1)[1].split("\n\n", 1)[0]
    return set(re.findall(r"^\s+([A-Z_]+):", block, re.M))


def test_console_template_matches_sam_template():
    sam = (ROOT / "template.yaml").read_text()
    console = (ROOT / "console" / "leaderboard.yaml").read_text()
    assert _env_names(sam) == _env_names(console)
    for param in ["AllowedOrigins", "MaxScoreNormal", "MaxScoreHard", "MaxPointsPerSecond", "SubmitsPerHour", "IpSalt"]:
        assert f"  {param}:" in sam and f"  {param}:" in console
    for needle in ["ThrottlingRateLimit: 10", "ReadCapacityUnits: 10", "AttributeName: expires", "python3.14"]:
        assert needle in sam and needle in console
