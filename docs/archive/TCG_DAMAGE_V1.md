# Elements & Disciplines V1
Base: chaotic-idle-main(5).zip. Extract patch into project root. Deploy server.py, tcg_damage.py and tcg_rules.json together to Render before exporting the updated Godot client.

Rules: base + owned elemental damage + Check (own stat >= threshold) + Challenge (own minus target >= threshold) + applicable gear. Fire 5 is applied once to the fire component. No elemental weakness. Basic punch unchanged. Rock Wave divides total by five; Power Pulse by seven. Each wave/projectile can hit once. Training uses the opposing creature's disciplines as dummy reference. PvP evaluates server-owned profiles on impact; client visuals deal zero local damage. Support uses zero adjacent allies in 1v1. Future modifiers may be supplied by trusted game logic; no client input for stats.

Catalog: Servidor/tcg_rules.json and constant RULES in Godot/combat/shared/tcg_damage.gd must match. test_tcg_catalog.py verifies this in full project. Existing HP, cooldowns, controls, sprites, gear and Mugic activation unchanged.

Run from Servidor: python -m unittest test_tcg_damage test_tcg_catalog test_battlegear test_mugic; python test_passive.py; python test_rematch.py. Godot runtime test required.
