import re
from pathlib import Path

import pytest

import rules

LIMITS = {"max_score": {"normal": 250000, "hard": 250000}, "max_points_per_second": 40,
          "grace_points": 1000, "max_seconds": 6 * 3600}


def test_tier_points_match_the_game_ladder():
    tres = (Path(__file__).resolve().parents[2] / "data" / "planet_ladder.tres").read_text()
    points = []
    for block in tres.split("[sub_resource")[1:]:
        m = re.search(r"^points = (\d+)", block, re.M)
        points.append(int(m.group(1)) if m else 1)  # PlanetTier.points defaults to 1
    assert tuple(points) == rules.TIER_POINTS


@pytest.mark.parametrize("raw,clean", [
    ("  Ana<script>  ", "Anascript"),
    ("ABCDEFGHIJKLMNOP", "ABCDEFGHIJKL"),
    ("João-Ü_9", "João-Ü_9"),
    ("<>!!", ""),
])
def test_clean_name_matches_the_game(raw, clean):
    assert rules.clean_name(raw) == clean


@pytest.mark.parametrize("name", ["Luiz", "As Estrelas", "Cuca", "Paulo", "Computador", "Class",
                                  "Torpedo", "Therapist", "kkkk", "Sussex", "Dickens"])
def test_ordinary_names_pass(name):
    assert rules.check_name(name) is None


@pytest.mark.parametrize("name", ["fuck", "FuUuCk you", "sh1t", "f u c k", "caralho", "PORRA", "Ass",
                                  "puta", "my dick", "c4r4lho", "Buçeta"])
def test_rude_names_are_rejected(name):
    assert rules.check_name(rules.clean_name(name)) == "name_rejected"


def test_empty_name_is_rejected():
    assert rules.check_name("") == "name_empty"


@pytest.mark.parametrize("args,code", [
    (("normal", 3700, 9, 400.0), None),
    (("hard", 900, 3, 5.0), None),  # an early black hole is within the grace
    (("easy", 100, 2, 60.0), "bad_mode"),
    (("normal", 0, 2, 60.0), "bad_score"),
    (("normal", -5, 2, 60.0), "bad_score"),
    (("normal", 250001, 9, 9000.0), "bad_score"),
    (("normal", 100, 11, 60.0), "bad_tier"),
    (("normal", 100, -1, 60.0), "bad_tier"),
    (("normal", 20, 9, 60.0), "bad_tier"),  # a Saturn-size body needs a merge worth 45
    (("normal", 100, 2, 0.0), "bad_time"),
    (("normal", 100, 2, 7 * 3600.0), "bad_time"),
    (("normal", 50000, 9, 60.0), "too_fast"),
])
def test_run_checks(args, code):
    assert rules.check_run(*args, LIMITS) == code
