# Universal attack catalogue

Canonical source: `Servidor/attack_database.json`. After editing, run `python tools/generate_attack_database.py` from the repository root. Commit both files. `--check` verifies parity. Godot uses generated constants, so web exports need no extra JSON filter. Numeric IDs and asset keys are preserved. Damage rules and build points are shared; geometry, cooldowns, legacy fixed-slot rules and special effects remain in existing modules. No PvP mechanics are changed intentionally.
