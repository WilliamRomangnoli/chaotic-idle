import unittest
from pathlib import Path
import subprocess, sys
from attack_database import CARDS, ATTACK_COSTS
from tcg_damage import CARD_RULES, ELEMENT_RULES, VINE_RULE
class AttackDatabaseTest(unittest.TestCase):
    def test_catalogue(self):
        self.assertEqual(set(CARDS), set(range(11)) | set(range(44,82)))
        self.assertEqual(len({c['key'] for c in CARDS.values()}), 49)
        self.assertEqual(ATTACK_COSTS[51], 5)
        self.assertEqual(CARDS[51]['max_copies'], 1)
        self.assertEqual(CARD_RULES[0], CARDS[0]['damage'])
        self.assertEqual(ELEMENT_RULES[51], CARDS[51]['damage'])
        self.assertEqual(VINE_RULE, CARDS[44]['damage'])
    def test_generated_client(self):
        script = Path(__file__).resolve().parents[1] / 'tools/generate_attack_database.py'
        if not script.exists(): self.skipTest('Server-only deployment')
        subprocess.run([sys.executable, str(script), '--check'], check=True)
