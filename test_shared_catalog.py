import unittest, subprocess, sys
from pathlib import Path
from card_catalog import DATA, CREATURES, GEAR_CARDS, MUGIC_CARDS, VERSION
from tcg_damage import RULES
from deck_validation import validate_deck
from test_deck_validation import sample
class SharedCatalogTest(unittest.TestCase):
    def test_references(self):
        self.assertEqual(set(CREATURES.values()),set(RULES['creatures']))
        self.assertEqual(set(GEAR_CARDS.values()),set(RULES['gears']))
        self.assertEqual(len(VERSION),64)
        self.assertEqual(len(MUGIC_CARDS),len(DATA['mugics']))
    def test_empty_mugic_all_tribes(self):
        for creature in CREATURES:
            d=sample(creature); d['categories']['mugic']=[-1]
            self.assertEqual(validate_deck(d)['categories']['mugic'],[-1])
    def test_incompatible(self):
        d=sample(16)
        with self.assertRaises(ValueError): validate_deck(d)
    def test_generated(self):
        root=Path(__file__).resolve().parents[1]
        if not (root/'Godot').exists(): self.skipTest('Server-only deployment')
        subprocess.run([sys.executable,str(root/'Servidor/generate_card_catalog.py'),'--check'],check=True)
