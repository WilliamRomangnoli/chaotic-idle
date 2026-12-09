"""Canonical universal attack catalogue; numeric IDs preserve saved decks and protocol."""
import json
from pathlib import Path
_DATA = json.loads(Path(__file__).with_name("attack_database.json").read_text(encoding="utf-8"))
CARDS = {card["id"]: card for card in _DATA["cards"]}
if len(CARDS) != len(_DATA["cards"]) or _DATA["schema_version"] != 1:
    raise ValueError("Invalid attack catalogue")
ATTACK_COSTS = {i: card["cost"] for i, card in CARDS.items()}

COOLDOWN_BASE = 4.0
COOLDOWN_PER_BP = 2.0
BASIC_COOLDOWN = 0.35

def cooldown_for_card(card):
    return BASIC_COOLDOWN if card == -1 else CARDS[card]["execution"].get("cooldown", COOLDOWN_BASE + COOLDOWN_PER_BP * ATTACK_COSTS[card])
