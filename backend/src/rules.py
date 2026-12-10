"""Checks a submitted score before it reaches the table.

Kept free of AWS code so the rules can be unit tested on their own. Every
function returns an error code string (or None when the value is fine); the
codes are what the game shows the player.
"""

from __future__ import annotations

import unicodedata

MODES = ("normal", "hard")
NAME_MAX = 12

# Points for reaching each tier, Asteroid (0) to Sun (10). Copied from
# data/planet_ladder.tres; tests/test_rules.py fails if the two drift apart.
TIER_POINTS = (1, 3, 6, 10, 15, 21, 28, 36, 45, 55, 66)
# The biggest tier that can come out of the thrower without a merge.
MAX_DROPPED_TIER = 5


def clean_name(raw: str) -> str:
    """Same rule as Highscores.clean_name in the game: letters, digits,
    spaces, - and _ only, trimmed, at most 12 characters."""
    out = []
    for c in str(raw).strip():
        if c.isalpha() or c in "0123456789 -_":
            out.append(c)
    return "".join(out)[:NAME_MAX].strip()


# Rejected when they appear anywhere in the folded name (strong enough that a
# false hit inside a longer word is unlikely in 12 characters).
_BLOCK_ANYWHERE = (
    # English
    "fuck", "shit", "cunt", "nigg", "faggot", "whore", "bitch", "nazi",
    "hitler", "pedophil", "pussy", "slut", "retard", "asshole",
    # Portuguese
    "porra", "caralho", "buceta", "boceta", "cacete", "piroca", "viado",
    "arrombad", "fdp", "vagabund", "punheta", "xoxota",
)
# Rejected only as the whole name or a whole word in it (they hide inside
# ordinary words: "class", "cuidado", "paulo").
_BLOCK_WORD = (
    "ass", "fag", "cum", "tit", "tits", "porn", "sex", "cock", "dick", "pedo",
    "cu", "pau", "rola", "puta", "merda", "bosta",
)

_LEET = str.maketrans({"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "@": "a", "$": "s", "!": "i"})


def _fold(text: str, collapse: bool = True) -> str:
    """Lower case, no accents, leetspeak undone and (with collapse) runs of a
    letter squeezed to one, so "fuuuck" reads as "fuck"."""
    t = unicodedata.normalize("NFKD", text.lower().translate(_LEET))
    t = "".join(c for c in t if not unicodedata.combining(c))
    if not collapse:
        return t
    out = []
    for c in t:
        if not out or out[-1] != c:
            out.append(c)
    return "".join(out)


_ANYWHERE = tuple(_fold(w) for w in _BLOCK_ANYWHERE)
_WORDS = frozenset(_fold(w, collapse=False) for w in _BLOCK_WORD)


def check_name(name: str) -> str | None:
    if not name:
        return "name_empty"
    squashed = "".join(c for c in _fold(name) if c.isalpha())
    plain = _fold(name, collapse=False)
    words = "".join(c if c.isalpha() else " " for c in plain).split()
    if any(w in squashed for w in _ANYWHERE):
        return "name_rejected"
    # Whole words only, and spelled as typed: "as" and "Cuca" are fine.
    if "".join(words) in _WORDS or any(w in _WORDS for w in words):
        return "name_rejected"
    return None


def check_run(mode: str, score: int, tier: int, seconds: float, limits: dict) -> str | None:
    """Sanity checks that catch hand-made requests and edited clients.

    limits: max_score (per mode dict), max_points_per_second, grace_points,
    max_seconds.
    """
    if mode not in MODES:
        return "bad_mode"
    if not (0 <= tier < len(TIER_POINTS)):
        return "bad_tier"
    if score <= 0 or score > limits["max_score"][mode]:
        return "bad_score"
    if seconds <= 0 or seconds > limits["max_seconds"]:
        return "bad_time"
    # Scoring is limited by how fast bodies can be thrown and merged. The
    # grace covers a black hole (500) and a combo early in a run.
    if score > limits["grace_points"] + limits["max_points_per_second"] * seconds:
        return "too_fast"
    # A tier above what the thrower drops was made by a merge, which scored
    # at least that tier's points.
    if tier > MAX_DROPPED_TIER and score < TIER_POINTS[tier]:
        return "bad_tier"
    return None
