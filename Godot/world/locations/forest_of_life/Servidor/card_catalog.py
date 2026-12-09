"""Shared card metadata and deterministic version of the three canonical JSON files."""
import hashlib, json
from pathlib import Path
ROOT = Path(__file__).resolve().parent
FILES = ('attack_database.json', 'card_catalog.json', 'tcg_rules.json')
DATA = json.loads((ROOT / FILES[1]).read_text(encoding='utf-8'))
if DATA['schema_version'] != 1:
    raise ValueError('Unsupported card catalog schema')
VERSION = hashlib.sha256(b'\0'.join((ROOT / f).read_bytes() for f in FILES)).hexdigest()
CREATURES = {int(k): v for k,v in DATA['creature_ids'].items()}
GEAR_CARDS = {int(k): v for k,v in DATA['gear_ids'].items()}
MUGIC_CARDS = {v['card_id']: (k,v['tribe']) for k,v in DATA['mugics'].items()}
