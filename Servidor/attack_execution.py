"""Execution metadata independent of card IDs."""
from attack_database import CARDS

def execution(card):
    return {"kind":"basic","pause":.15} if card == -1 else CARDS[card]["execution"]

def kind(card):
    return execution(card)["kind"]

def effect_rule(card):
    return CARDS.get(card, {}).get("effects", {})
