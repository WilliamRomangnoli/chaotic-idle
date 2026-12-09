extends RefCounted
const ATTACK_DB = preload("res://combat/rules/attack_database.gd")
const ATTACK_EXECUTOR = preload("res://combat/rules/attack_executor.gd")
const ATTACK_PARAMS = preload("res://combat/rules/attack_parameters.gd")
const LOCATIONS = preload("res://world/locations/location_catalog.gd")
const TREE_MAP = preload("res://world/visual/rebuild_remastered/training_map.gd")
var LOCATION_MAP
const GEAR_MANAGER = preload("res://battlegears/battlegear_manager.gd")
const GEAR = preload("res://battlegears/battlegear_database.gd")
const STATUS = preload("res://combat/status_effects/status_effect_manager.gd")
const TCG = preload("res://combat/rules/damage_calculator.gd")
const INTERACTIONS = preload("res://combat/interactions/combat_interaction_rules.gd")
const COLLISIONS = preload("res://combat/interactions/projectile_collision_rules.gd")
const MUGICS = preload("res://mugics/mugic_manager.gd")
const MUGIC_DB = preload("res://mugics/mugic_database.gd")
const CREATURES = preload("res://creatures/shared/creature_database.gd")
const PASSIVES = preload("res://combat/rules/passive_manager.gd")
const RESOLVER = preload("res://combat/rules/combat_rule_resolver.gd")
const EFFECTS = preload("res://combat/rules/attack_effect_resolver.gd")
const TEST_DECK = preload("res://debug/attack_testing/test_deck.gd")
const BOT = preload("res://ai/bot_controller.gd")
var bot_mode := false
var bot_difficulty := 1
var bot_evade_next := 0.0
var bot_evade := false
var bot_hand: Array = []
var bot_pile: Array = []
var bot_discard: Array = []
const BLIND = preload("res://combat/status_effects/blind_zones.gd")
var blind_zones: Array = []
var bot_hits: Array = []
var bot_cooldowns := [0.0,0.0,0.0,0.0]
var bot_next := 0.0
var sequential_test := false
var players: Array = []
var hand: Array = []
var debug_slots: Dictionary = {}
var pile: Array = []
var discard: Array = []
var revision := 0
var clock := 0.0
var squeeze_slot := -1
var orb_pending := false
var orb_opened := false
var orb_left := 10.8
var cooldowns := [0.0,0.0,0.0,0.0]
var hits: Array = []
var environmental_hits: Array = []
var dummy_next_attack: float = 5.0
var rock_walls: Array[Dictionary] = []
var dummy_projectiles: Array[Dictionary] = []
const DUMMY_ATTACK_INTERVAL: float = 30.0
const DUMMY_ATTACK_DAMAGE: float = 5.0
const CONTACT_RADIUS := 48.0
const CONTACT_DAMAGE := 10.0
const CONTACT_COOLDOWN := 1.0
var contact_cd := 0.0
var collision_cd := 0.0
var recoil_left := 0.0
var recoil_dir := Vector2.ZERO
var finished := false
var counter_until := -1.0
func simulate_overworld_mugic() -> void:
	if not finished and clock >= 0 and PASSIVES.kind(players[0]) == "counter" and counter_until < clock:
		counter_until = clock + 1.0
		players[1].energy = minf(players[1].energy, maxf(1.0, players[1].max_energy-30.0))
		emit_message.call({"type":"passive_cast","who":1})
		emit_message.call({"type":"counter_window","seconds":1.0})
var emit_message: Callable
func mandiblor_energy_bonus(creature: String, controlled: Array) -> float:
	var bonus := 0.0
	for ally in controlled:
		if TCG.profile(ally.creature).get("mandiblor", false):
			bonus += float(TCG.profile(creature).get("energy_per_mandiblor", 0))
	return bonus
func setup(deck: Dictionary, callback: Callable) -> void:
	blind_zones.clear()
	emit_message = callback
	bot_mode = PlayerSession.training_bot
	bot_difficulty = clampi(PlayerSession.training_bot_difficulty, 0, 2)
	dummy_next_attack = 5.0
	dummy_projectiles.clear()
	rock_walls.clear()
	var creature: String = CREATURES.CARD_IDS[deck.categories.creature[0]]
	var profile: Dictionary = TCG.profile(creature)
	var map_spec: Dictionary = LOCATIONS.MAPS[int(deck.locations[0])]
	var location_key: String = map_spec.key
	LOCATION_MAP = preload("res://world/visual/rebuild_remastered/training_map.gd") if location_key == "cordac_falls" else LOCATIONS.map_script(location_key)
	LOCATION_MAP.reset_trees()
	environmental_hits.clear()
	var location: Dictionary = TCG.RULES.locations[location_key]
	var max_energy: float = float(profile.energy) + mandiblor_energy_bonus(creature, [{"creature":creature}]) + (float(location.energy_bonus) if profile.tribe == location.required_tribe else 0.0)
	for i in 2:
		players.append({"name":PlayerSession.player_name if i == 0 else "Dummy", "creature":creature if i == 0 else "FRAFDO", "x":(2048.0 if i == 0 or bot_mode else 2530.0) if location_key == "cordac_falls" else float(map_spec.spawns[i][0]),"y":((3955.0 if i == 0 else 3827.0) if bot_mode else (1890.0 if i == 0 else 1620.0)) if location_key == "cordac_falls" else float(map_spec.spawns[i][1]),"dx":0.0,"dy":0.0,"fx":1.0-2*i,"fy":0.0,"run":false,"height":0.0,"vz":0.0,"energy":max_energy if i == 0 else 1000.0,"max_energy":max_energy if i == 0 else 1000.0,"mugic":MUGICS.initial_count(creature) if i == 0 else 0,"mugic_slots":[MUGIC_DB.from_card_id(int(deck.categories.mugic[0])),null,null] if i == 0 else [null,null,null],"mugic_spent":[false,false,false],"battlegear":GEAR.CARDS.get(deck.categories.battlegear[0], "") if i == 0 else "","dash_cd":0.0,"dash_left":0.0,"dash_x":0.0,"dash_y":0.0})
	for actor in players:
		STATUS.reset(actor)
	players[0]["strike_ready"] = PASSIVES.kind(players[0]) == "first_strike"
	GEAR.equip(players[0])
	players[1]["disciplines"] = {"courage":0,"power":0,"wisdom":0,"speed":0}
	players[1]["elements"] = []
	if bot_mode:
		var t: Dictionary = players[1]
		var bot_deck := BOT.deck()
		t.name = "Odu-Bathax (IA %s)" % ["Facil", "Medio", "Dificil"][bot_difficulty]
		t.creature = "ODU_BATHAX"
		var bot_profile := TCG.profile(t.creature)
		t.disciplines = {}
		t.max_energy = float(bot_profile.energy)
		t.energy = t.max_energy
		t.mugic = MUGICS.initial_count(t.creature)
		t.battlegear = GEAR.CARDS[bot_deck.categories.battlegear[0]]
		GEAR.equip(t)
		bot_pile = bot_deck.attacks.duplicate()
		bot_pile.shuffle()
		for i in 3: bot_hand.append(bot_pile.pop_back())
	GEAR.sync_intimidate(players)
	for actor in players:
		actor["location"] = location_key
		actor["location_first_hit_used"] = false
		if actor.creature == location.get("grant_creature", ""):
			var elements: Array = actor.get("elements", TCG.profile(actor.creature).elements).duplicate()
			if not elements.has(location.grant_element): elements.append(location.grant_element)
			actor["elements"] = elements
	if location.has("opening_loss_stat"):
		var stat := str(location.opening_loss_stat)
		var a := TCG.discipline(players[0], stat)
		var b := TCG.discipline(players[1], stat)
		if a != b:
			STATUS.damage(players[0 if a < b else 1], float(location.opening_loss))
	var initiative := 0 if profile.tribe == location.initiative_tribe else -1
	if location.has("opening_energy_stat"):
		var a := TCG.discipline(players[0], str(location.opening_energy_stat))
		var b := TCG.discipline(players[1], str(location.opening_energy_stat))
		if a != b:
			var winner: Dictionary = players[0 if a > b else 1]
			winner.max_energy += float(location.opening_energy_bonus)
			winner.energy += float(location.opening_energy_bonus)
	if location.has("initiative_stat"):
		var a := TCG.discipline(players[0], str(location.initiative_stat))
		var b := TCG.discipline(players[1], str(location.initiative_stat))
		initiative = randi_range(0, 1) if a == b else (0 if a > b else 1)
	sequential_test = TEST_DECK.matches(deck)
	pile = deck.attacks.duplicate()
	if sequential_test:
		pile.reverse()
	else:
		pile.shuffle()
	orb_pending = GEAR_MANAGER.opening_choice_count(players[0]) > 0
	for i in 3: hand.append(pile.pop_back())
	emit_message.call({"type":"match","you":0,"players":players,"countdown":0,"initiative":initiative,"location":location_key,"attack_deck":deck_state()})
func deck_state() -> Dictionary:
	var visible_hand := hand.duplicate()
	for slot in debug_slots:
		visible_hand[slot] = debug_slots[slot]
	return {"type":"attack_deck","hand":visible_hand,"draw_count":pile.size(),"discard":discard.duplicate(),"revision":revision}
func card_rule(card: int) -> Dictionary:
	return RESOLVER.card_rule(card)
func damage(card: int) -> float:
	return RESOLVER.damage(players[0], players[1], card)
func record_feedback(card: int, p: Dictionary, t: Dictionary, amount: float) -> void:
	var labels: Array = []
	var rule: Dictionary = card_rule(card)
	var tribe: String = TCG.profile(p.creature).tribe
	for element in rule.get("elements", {}):
		if element in p.get("elements", []):
			var extra: int = GEAR_MANAGER.elemental_bonus(p, str(element), tribe)
			labels.append("%s +%d" % [str(element).to_upper(), int(rule.elements[element])+extra])
	labels.append_array(EFFECTS.on_hit(p,t,card))
	if p.get("shuffle_decks_pending",false):
		p.erase("shuffle_decks_pending")
		if not sequential_test: pile.shuffle()
		if bot_mode: bot_pile.shuffle()
		revision += 1
		emit_message.call(deck_state())
	var seq: int = int(t.get("feedback_seq", 0))+1
	t["feedback_seq"] = seq
	var events: Array = t.get("feedback", [])
	events.append({"seq":seq,"labels":labels,"zero":amount==0.0,"card":card,"x":t.x,"y":t.y})
	if events.size()>16: events.pop_front()
	t["feedback"] = events
func pause_cast(p: Dictionary, duration: float) -> void:
	p["cast_until"] = maxf(float(p.get("cast_until",0.0)),clock+duration)
	p.dash_left = 0.0

func receive(m: Dictionary) -> void:
	if finished: return
	if m.get("type") == "surrender":
		finished = true
		hits.clear()
		dummy_projectiles.clear()
		emit_message.call({"type":"result","winner":1,"reason":"surrender"})
		return
	if orb_pending:
		if orb_opened and m.type == "orb_choose":
			var index := int(m.get("index", -1))
			if index >= 0 and index < (2 if squeeze_slot >= 0 else GEAR_MANAGER.opening_choice_count(players[0])): choose_orb(index)
		return
	if clock < 0: return
	var p: Dictionary = players[0]
	if p.energy <= 0.0: return
	match m.type:
		"gear":
			if not STATUS.can_act(p): return
			GEAR.sacrifice(p, players[1])
			players[1].energy = maxf(0.0, players[1].energy)
			GEAR.sync_intimidate(players)
		"mugic":
			var slot := int(m.get("slot", -1))
			var ok := MUGICS.cast(p, players[1], slot)
			if ok:
				pause_cast(p, 0.30)
				emit_message.call({"type":"mugic_cast","who":0})
			emit_message.call({"type":"mugic_result","mugic":p.mugic,"slot":slot,"mugic_spent":p.mugic_spent,"ok":ok})
		"passive":
			if not STATUS.can_act(p) or not GEAR_MANAGER.allows_ability(p): return
			var result := PASSIVES.activate(p, counter_until >= 0.0 and clock < counter_until)
			if result.ok:
				emit_message.call({"type":"passive_cast","who":0})
				if result.counter:
					counter_until = -1.0
					emit_message.call({"type":"counter_success"})
			emit_message.call({"type":"passive_result","mugic":p.mugic,"ok":result.ok})
		"input":
			var v := Vector2.ZERO if not GEAR_MANAGER.allows_movement(p) else Vector2(m.x,m.y).limit_length()
			p.dx=v.x; p.dy=v.y; p.run=m.run
			if v.length() > 0.1 and clock >= float(p.get("channel_until",0.0)):
				p.fx=v.normalized().x; p.fy=v.normalized().y
			if INTERACTIONS.can_dash(p) and m.jump and p.dash_cd <= 0 and clock >= float(p.get("cast_until",0.0)) and int(m.attack) == -1:
				p.dash_cd=10.0; p.dash_left=0.18; p.dash_x=p.fx; p.dash_y=p.fy
			var k := int(m.attack)
			if k < 0 or k > 3 or clock < cooldowns[k] or clock < float(p.get("channel_until",0.0)): return
			var card := int(debug_slots.get(k, hand[k])) if k < 3 else -1
			if not INTERACTIONS.can_attack(p, players[1], card): return
			var direction := Vector2(m.aim_x,m.aim_y).normalized()
			if direction == Vector2.ZERO: return
			p.fx=direction.x; p.fy=direction.y
			cooldowns[k]=clock+ATTACK_PARAMS.cooldown_for_card(card)
			pause_cast(p,float({-1:0.15,45:0.20,10:0.20,51:0.40,5:1.75}.get(card,ATTACK_PARAMS.execution(card).get("pause",0.25))))
			if card == 5 or card == 59: p["channel_until"] = clock + (1.75 if card == 5 else 1.35)
			var reach: float = ATTACK_PARAMS.ground_range(card, true)
			var distance := clampf(float(m.get("aim_distance",reach)),0.0,reach)
			var bonus := PASSIVES.attack_bonus(p, not EFFECTS.rule(card).get("utility_only",false))
			if bonus > 0:
				emit_message.call({"type":"passive_cast","who":0})
			BLIND.refresh(blind_zones, players, clock)
			var miss := bool(p.get("blind",false)) and ATTACK_PARAMS.kind(card) != "heal"
			if card == 48 and not miss: BLIND.add(blind_zones,0,Vector2(p.x,p.y),direction,clock)
			if card == 1 and not miss: rock_walls.append({"origin":Vector2(p.x,p.y),"dir":direction,"start":clock})
			if not miss and not EFFECTS.cast(p,card,players[1],m.get("hive_consent",false) == true):
				hits.append({"card":card,"origin":Vector2(p.x,p.y),"dir":direction,"distance":distance,"start":clock,"next":0,"bonus":bonus,"zone_hit":false})
				queue_environment(hits[-1],0)
			if k < 3 and EFFECTS.rule(card).get("squeeze_play", false):
				if pile.size() < 2:
					if sequential_test:
						_recycle_test()
					else:
						for old_card in discard: pile.push_front(old_card)
						discard.clear()
				squeeze_slot = k
				orb_pending = true
				orb_opened = true
				orb_left = 10.0
				emit_message.call({"type":"attack","server_time":clock,"who":0,"k":k,"card":card,"x":p.x,"y":p.y,"fx":p.fx,"fy":p.fy,"aim_distance":distance,"miss":miss})
				emit_message.call({"type":"orb_open","mode":"squeeze","cards":[pile[-1],pile[-2]],"seconds":10.0})
				return
			if k < 3 and not debug_slots.has(k):
				discard.append(card); hand[k]=pile.pop_back(); revision+=1
				if sequential_test:
					if pile.is_empty():
						_recycle_test()
				elif pile.size() <= 2:
					pile.append_array(discard); discard.clear(); pile.shuffle()
				emit_message.call(deck_state())
			emit_message.call({"type":"attack","server_time":clock,"who":0,"k":k,"card":card,"x":p.x,"y":p.y,"fx":p.fx,"fy":p.fy,"aim_distance":distance,"miss":miss})
			if not miss and EFFECTS.rule(card).has("advance") and GEAR_MANAGER.allows_movement(p) and STATUS.can_move(p):
				move_pair(float(EFFECTS.rule(card).advance)*direction, Vector2.ZERO)
func _recycle_test() -> void:
	var used: Array = discard.duplicate()
	used.sort()
	used.reverse()
	pile = used + pile
	discard.clear()

func choose_orb(index: int) -> void:
	if squeeze_slot >= 0:
		if index < 0 or index >= 2: return
		var options: Array = [pile.pop_back(),pile.pop_back()]
		pile.push_front(options[1-index])
		discard.append(hand[squeeze_slot])
		hand[squeeze_slot] = options[index]
		revision += 1
		squeeze_slot = -1
		orb_pending = false
		players[0].dx = 0.0; players[0].dy = 0.0
		emit_message.call(deck_state())
		emit_message.call({"type":"orb_close"})
		return
	if not GEAR_MANAGER.choose_opening_card(pile, GEAR_MANAGER.opening_choice_count(players[0]), index): return
	orb_pending = false
	emit_message.call({"type":"orb_close"})

const KNOCKBACK_DISTANCE = {70:100.0,50:90.0,1:80.0,64:80.0,80:60.0,5:50.0,79:50.0,60:40.0,45:30.0}

func queue_knockback(a: Dictionary, target: Dictionary) -> void:
	var distance: float = KNOCKBACK_DISTANCE.get(int(a.card),0.0)
	if distance <= 0.0 or target.energy <= 0.0 or not GEAR_MANAGER.allows_movement(target): return
	var direction := Vector2(a.dir).normalized()
	if int(a.card) in [70,79,45]:
		direction = (Vector2(target.x,target.y)-Vector2(a.origin)).normalized()
	if direction == Vector2.ZERO: direction = Vector2(a.dir).normalized()
	if direction == Vector2.ZERO: return
	target["knockback_dir"] = direction
	target["knockback_left"] = 0.2
	target["knockback_speed"] = distance/0.2
	target.dash_left = 0.0

func knockback_motion(actor: Dictionary, normal: Vector2, delta: float) -> Vector2:
	var left := float(actor.get("knockback_left",0.0))
	if left <= 0.0: return normal
	var elapsed := minf(left,delta)
	actor["knockback_left"] = left-elapsed
	return Vector2(actor.get("knockback_dir",Vector2.ZERO))*float(actor.get("knockback_speed",0.0))*elapsed

func abyss_check(actor: Dictionary) -> bool:
	if LOCATION_MAP != TREE_MAP or not TREE_MAP.in_abyss(Vector2(actor.x,actor.y)): return false
	if not bool(actor.get("abyss_fall",false)):
		actor["abyss_fall"] = true
		actor.energy = 0.0
		actor.dash_left = 0.0
	return true

func move_pair(move: Vector2, dummy_move: Vector2) -> void:
	if bool(players[0].get("abyss_fall",false)) or bool(players[1].get("abyss_fall",false)): return
	var p: Dictionary = players[0]
	var t: Dictionary = players[1]
	var steps: int = maxi(1, ceili(maxf(move.length(), dummy_move.length()) / 4.0))
	for i in steps:
		var a := Vector2(p.x,p.y)
		var b := Vector2(t.x,t.y)
		var next_a: Vector2 = LOCATION_MAP.step(a, move/steps)
		var next_b: Vector2 = LOCATION_MAP.step(b, dummy_move/steps)
		if COLLISIONS.wall_blocks(rock_walls,clock,a,next_a,true):
			next_a = a
			p.dash_left = 0.0
		if COLLISIONS.wall_blocks(rock_walls,clock,b,next_b,true):
			next_b = b
			t.dash_left = 0.0
		if next_a.distance_to(next_b) < CONTACT_RADIUS:
			p.dash_left = 0.0
			if not bot_mode and contact_cd <= 0.0:
				STATUS.damage(p, CONTACT_DAMAGE+GEAR_MANAGER.contact_damage_bonus(p))
				contact_cd = CONTACT_COOLDOWN
			if not bot_mode and collision_cd <= 0.0:
				STATUS.damage(p, 2.0)
				STATUS.damage(t, 2.0)
				collision_cd = 0.5
				recoil_dir = (b-a).normalized()
				if recoil_dir == Vector2.ZERO: recoil_dir = Vector2.RIGHT
				recoil_left = 0.15
			break
		p.x=next_a.x; p.y=next_a.y
		t.x=next_b.x; t.y=next_b.y
		var fall_a := abyss_check(p)
		var fall_b := abyss_check(t)
		if fall_a or fall_b: break

func tick_dummy_attack(p: Dictionary, t: Dictionary, delta: float) -> void:
	if p.energy <= 0.0 or t.energy <= 0.0:
		return
	var target_position: Vector2 = Vector2(p.x, p.y)
	if clock >= dummy_next_attack and STATUS.can_act(t) and INTERACTIONS.can_attack(t, p, 8):
		dummy_next_attack += DUMMY_ATTACK_INTERVAL
		var origin: Vector2 = Vector2(t.x, t.y)
		var heading: Vector2 = (target_position - origin).normalized()
		if heading == Vector2.ZERO:
			heading = Vector2.LEFT
		t.fx = heading.x
		t.fy = heading.y
		var miss := bool(t.get("blind",false))
		if not miss: dummy_projectiles.append({"card":8,"origin":origin,"dir":heading,"start":clock})
		emit_message.call({"type":"attack","server_time":clock,"who":1,"k":0,"card":8,"x":origin.x,"y":origin.y,"fx":heading.x,"fy":heading.y,"aim_distance":0.0,"miss":miss})
	_resolve_projectile_clashes(dummy_projectiles, delta)
	# Fixed Spirit Gust trajectory and lifetime.
	for projectile in dummy_projectiles.duplicate():
		if not INTERACTIONS.can_track(p, 8):
			dummy_projectiles.erase(projectile)
			continue
		var age: float = clock - float(projectile.start)
		if age < 0.25:
			continue
		var distance: float = minf(ATTACK_PARAMS.HOMING_RANGE, (age - ATTACK_PARAMS.PROJECTILE_DELAY) * ATTACK_PARAMS.HOMING_SPEED)
		var direction: Vector2 = projectile.dir
		var offset: Vector2 = target_position - Vector2(projectile.origin)
		var current: Vector2 = Vector2(projectile.origin) + direction * (30.0 + distance)
		var previous: Vector2 = projectile.get("previous", Vector2(projectile.origin))
		projectile["previous"] = current
		if (LOCATION_MAP.cover(int(projectile.card),previous,current)) or COLLISIONS.wall_blocks(rock_walls,clock,previous,current) or COLLISIONS.blocks_projectile(hits, clock, previous, current, delta, false):
			dummy_projectiles.erase(projectile)
			emit_message.call({"type":"training_intercept","x":current.x,"y":current.y})
			continue
		var hit: bool = offset.distance_to(direction * (30.0 + distance)) <= 35.0
		if hit:
			STATUS.damage(p, DUMMY_ATTACK_DAMAGE)
		if hit or distance >= ATTACK_PARAMS.HOMING_RANGE:
			dummy_projectiles.erase(projectile)

func bot_motion(p: Dictionary, t: Dictionary, delta: float) -> Vector2:
	if not STATUS.can_move(t):
		t.dash_left = 0.0
		return Vector2.ZERO
	var origin := Vector2(t.x,t.y)
	var offset := Vector2(p.x,p.y)-origin
	var direction := offset.normalized()
	var distance := offset.length()
	var move := direction if distance > 190.0 else (-direction if distance < 85.0 else direction.orthogonal()*0.65)
	var danger := false
	if clock >= bot_evade_next:
		bot_evade_next = clock + float([1.2, 0.6, 0.25][bot_difficulty])
		bot_evade = randf() < float([0.25, 0.65, 0.95][bot_difficulty])
	for a in hits:
		if not bot_evade: break
		if ATTACK_PARAMS.kind(int(a.card)) not in ["projectile","wave","fan"]: continue
		var relative := origin-Vector2(a.origin)
		if relative.dot(Vector2(a.dir)) > 0 and absf(relative.cross(Vector2(a.dir))) < 55.0:
			move = Vector2(a.dir).orthogonal()
			danger = true
			break
	if origin.distance_to(LOCATION_MAP.step(origin,move*35.0)) < 8.0:
		move = -move.orthogonal()
	t.dash_cd = maxf(0.0,float(t.dash_cd)-delta)
	if not STATUS.can_move(t) or not GEAR_MANAGER.allows_movement(t):
		t.dash_left = 0.0
		move = Vector2.ZERO
	if (danger and bot_difficulty > 0 or danger and randf() < delta * 0.5 or bot_difficulty == 2 and distance > 320.0) and t.dash_cd <= 0.0 and move != Vector2.ZERO and INTERACTIONS.can_dash(t) and clock >= float(t.get("cast_until",0.0)):
		t.dash_cd = 10.0
		t.dash_left = 0.18
		t.dash_x = move.normalized().x
		t.dash_y = move.normalized().y
	t.dx = move.x; t.dy = move.y; t.run = false
	if clock >= float(t.get("channel_until",0.0)):
		t.fx = direction.x; t.fy = direction.y
	t["cast_locked"] = clock < float(t.get("cast_until",0.0))
	if t.cast_locked: return Vector2.ZERO
	var step := minf(delta,float(t.dash_left))
	t.dash_left = maxf(0.0,float(t.dash_left)-step)
	return (Vector2(t.dash_x,t.dash_y)*(120.0/0.18)*step + move*140.0*(delta-step))*STATUS.movement_multiplier(t)

func tick_bot(p: Dictionary, t: Dictionary, delta: float) -> void:
	if p.energy <= 0.0 or t.energy <= 0.0: return
	if STATUS.can_act(t) and clock >= bot_next and clock >= float(t.get("cast_until",0.0)):
		bot_next = clock + float([1.2, 0.6, 0.25][bot_difficulty])
		var origin := Vector2(t.x,t.y)
		var offset := Vector2(p.x,p.y)-origin
		var k := BOT.choose(t,p,bot_hand,bot_cooldowns,clock,offset.length(),bot_difficulty)
		if k >= 0:
			var card := int(bot_hand[k]) if k < 3 else -1
			var direction := offset.normalized()
			if direction == Vector2.ZERO: direction = Vector2.LEFT
			if ATTACK_PARAMS.kind(card) in ["projectile", "wave", "fan", "cone"]:
				var spread: float = [0.32, 0.14, 0.035][bot_difficulty]
				direction = direction.rotated(randf_range(-spread, spread))
			var distance := minf(offset.length(),ATTACK_PARAMS.ground_range(card,true))
			bot_cooldowns[k] = clock+ATTACK_PARAMS.cooldown_for_card(card)
			pause_cast(t,1.75 if card == 5 else float(ATTACK_PARAMS.execution(card).get("pause",0.25)))
			if card == 59:
				t["channel_until"] = clock + 1.35
				t.fx = direction.x; t.fy = direction.y
			var miss := bool(t.get("blind",false)) and ATTACK_PARAMS.kind(card) != "heal"
			if card == 48 and not miss: BLIND.add(blind_zones,1,origin,direction,clock)
			if card == 1 and not miss: rock_walls.append({"origin":origin,"dir":direction,"start":clock})
			if not miss and not EFFECTS.cast(t,card,p,true):
				bot_hits.append({"card":card,"origin":origin,"dir":direction,"distance":distance,"start":clock,"next":0,"bonus":PASSIVES.attack_bonus(t,true),"zone_hit":false})
				queue_environment(bot_hits[-1],1)
			if k < 3:
				bot_discard.append(card)
				if bot_pile.is_empty():
					bot_pile = bot_discard.duplicate()
					bot_discard.clear()
					bot_pile.shuffle()
				bot_hand[k] = bot_pile.pop_back()
			emit_message.call({"type":"attack","server_time":clock,"who":1,"k":k,"card":card,"x":origin.x,"y":origin.y,"fx":direction.x,"fy":direction.y,"aim_distance":distance,"miss":miss})
	_resolve_projectile_clashes(bot_hits, delta)
	for a in bot_hits.duplicate():
		if p.energy <= 0.0 or t.energy <= 0.0: break
		var card: int = a.card
		if not INTERACTIONS.can_track(p,card):
			bot_hits.erase(a)
			continue

		var outcome: Dictionary = ATTACK_EXECUTOR.evaluate(a,clock-float(a.start),Vector2(t.x,t.y),Vector2(p.x,p.y))
		if tree_block(a,Vector2(t.x,t.y),Vector2(p.x,p.y),bool(outcome.hit)):
			bot_hits.erase(a)
			emit_message.call({"type":"projectile_intercept","who":1,"card":card,"cast_time":a.start,"x":p.x,"y":p.y})
			continue
		if outcome.hit:
			var amount := RESOLVER.hit(t,p,card,float(a.bonus),bool(a.zone_hit))
			if not a.zone_hit:
				record_feedback(card,t,p,amount)
				queue_knockback(a,p)
			a.zone_hit = true
		if outcome.done or (outcome.hit and not EFFECTS.rule(card).get("persistent",false)): bot_hits.erase(a)

func tick(delta: float) -> void:
	for wall in rock_walls.duplicate():
		if clock-float(wall.start)>15.7: rock_walls.erase(wall)
	if finished: return
	if orb_pending and clock + delta >= 0:
		if squeeze_slot < 0: clock = 0.0
		if not orb_opened:
			orb_opened = true
			emit_message.call({"type":"state","players":players,"countdown":0,"remaining":0})
			emit_message.call({"type":"orb_open","cards":GEAR_MANAGER.opening_options(pile, GEAR_MANAGER.opening_choice_count(players[0])),"seconds":10.8})
		orb_left -= delta
		if orb_left <= 0: choose_orb(0)
		return
	clock += delta
	var p: Dictionary = players[0]
	var t: Dictionary = players[1]
	if clock >= 0:
		LOCATION_MAP.tick_trees(delta,players)
		tick_environment()
		STATUS.tick(p, delta)
		STATUS.tick(t, delta)
		if not STATUS.can_move(p): p.dash_left = 0.0
		if counter_until >= 0.0 and clock >= counter_until:
			counter_until = -1.0
			t.energy = minf(t.max_energy, t.energy + 10.0)
		p.dash_cd=maxf(0,p.dash_cd-delta)
		var step := minf(delta,p.dash_left)
		p.dash_left=maxf(0,p.dash_left-step)
		var move := Vector2(p.dash_x,p.dash_y)* (120.0/0.18)*step + Vector2(p.dx,p.dy)*(260.0 if p.run else 140.0)*(delta-step)
		p["cast_locked"] = clock < float(p.get("cast_until",0.0))
		move *= STATUS.movement_multiplier(p)
		if p.cast_locked: move = Vector2.ZERO
		contact_cd = maxf(0.0, contact_cd-delta)
		collision_cd = maxf(0.0, collision_cd-delta)
		var dummy_move := bot_motion(p,t,delta) if bot_mode else Vector2.ZERO
		if recoil_left > 0.0:
			var recoil_step := minf(delta,recoil_left)
			recoil_left -= recoil_step
			dummy_move = recoil_dir * (35.0/0.15) * recoil_step
			move = Vector2.ZERO if not GEAR_MANAGER.allows_movement(p) else -dummy_move
		if not STATUS.can_move(p): move = Vector2.ZERO
		if not STATUS.can_move(t): dummy_move = Vector2.ZERO
		move = knockback_motion(p,move,delta)
		dummy_move = knockback_motion(t,dummy_move,delta)
		if p.energy > 0.0 and t.energy > 0.0: move_pair(move,dummy_move)
		BLIND.refresh(blind_zones, players, clock)
		if p.energy > 0.0 and t.energy > 0.0:
			if bot_mode:
				tick_bot(p,t,delta)
			else:
				tick_dummy_attack(p,t,delta)
		for a in hits.duplicate():
			if p.energy <= 0.0 or t.energy <= 0.0: break
			var age: float = clock-a.start
			var card: int = a.card
			if not INTERACTIONS.can_track(t, card):
				hits.erase(a)
				continue

			var outcome: Dictionary = ATTACK_EXECUTOR.evaluate(a, age, Vector2(p.x,p.y), Vector2(t.x,t.y))
			var hit: bool = outcome.hit
			var done: bool = outcome.done
			if outcome.retreat and GEAR_MANAGER.allows_movement(p) and STATUS.can_move(p):
				move_pair(-Vector2(a.dir)*ATTACK_PARAMS.QUICK_EXIT_RETREAT,Vector2.ZERO)
			if tree_block(a,Vector2(p.x,p.y),Vector2(t.x,t.y),hit):
				hits.erase(a)
				emit_message.call({"type":"projectile_intercept","who":0,"card":card,"cast_time":a.start,"x":t.x,"y":t.y})
				continue
			if hit:
				var amount := RESOLVER.hit(p,t,card,float(a.bonus),bool(a.zone_hit))
				if not bool(a.zone_hit):
					record_feedback(card,p,t,amount)
					queue_knockback(a,t)
				a.zone_hit = true
			if done or (hit and not EFFECTS.rule(card).get("persistent",false)): hits.erase(a)
	emit_message.call({"type":"state","players":players,"countdown":maxi(0,ceili(-clock)),"remaining":0})
	if p.energy <= 0.0 or t.energy <= 0.0:
		finished = true
		hits.clear()
		dummy_projectiles.clear()
		var winner: int = -1 if p.energy <= 0.0 and t.energy <= 0.0 else (1 if p.energy <= 0.0 else 0)
		emit_message.call({"type":"result","winner":winner,"reason":"energia"})

## Entry point for future card effects and training tests.
func apply_status(actor_index: int, kind: String, duration: float, amount: float = 0.0, interval: float = 1.0, blocked: Array = []) -> bool:
	if finished or clock < 0.0 or actor_index < 0 or actor_index >= players.size(): return false
	if players[actor_index].energy <= 0.0: return false
	return STATUS.apply(players[actor_index], kind, duration, amount, interval, blocked)

## Training only: changes base values without clearing accumulated discipline effects.
func configure_dummy(values: Dictionary, elements: Array, energy: float) -> void:
	if finished or players.size() != 2: return
	var t: Dictionary = players[1]
	for stat in STATUS.DISCIPLINES:
		t.disciplines[stat] = clampf(float(values.get(stat,0)),0.0,1000.0)
	t.elements = elements.duplicate()
	t.max_energy = clampf(energy,1.0,10000.0)
	t.energy = t.max_energy

# Local training override; the underlying deck remains intact.
func debug_set_slot(slot: int, card: int) -> bool:
	if finished or orb_pending or slot < 0 or slot >= hand.size(): return false
	if card == -1:
		debug_slots.erase(slot)
	elif ATTACK_DB.CARDS.has(card):
		debug_slots[slot] = card
	else:
		return false
	cooldowns[slot] = clock
	revision += 1
	emit_message.call(deck_state())
	return true


func _shot_position(a: Dictionary, time: float) -> Vector2:
	var card: int = int(a.card)
	var distance := clampf((time-float(a.start)-ATTACK_PARAMS.projectile_delay(card))*ATTACK_PARAMS.projectile_speed(card),0.0,ATTACK_PARAMS.projectile_range(card))
	return Vector2(a.origin)+Vector2(a.dir)*(ATTACK_PARAMS.PROJECTILE_OFFSET+distance)

func _resolve_projectile_clashes(opposing: Array, delta: float) -> void:
	for a in hits.duplicate():
		if ATTACK_PARAMS.kind(int(a.card)) != "projectile": continue
		for b in opposing.duplicate():
			if ATTACK_PARAMS.kind(int(b.card)) != "projectile": continue
			var lo := maxf(clock-delta,maxf(float(a.start)+ATTACK_PARAMS.projectile_delay(int(a.card)),float(b.start)+ATTACK_PARAMS.projectile_delay(int(b.card))))
			var hi := minf(clock,minf(float(a.start)+ATTACK_PARAMS.projectile_delay(int(a.card))+ATTACK_PARAMS.projectile_range(int(a.card))/ATTACK_PARAMS.projectile_speed(int(a.card)),float(b.start)+ATTACK_PARAMS.projectile_delay(int(b.card))+ATTACK_PARAMS.projectile_range(int(b.card))/ATTACK_PARAMS.projectile_speed(int(b.card))))
			if hi < lo: continue
			var a0 := _shot_position(a,lo)
			var b0 := _shot_position(b,lo)
			var a1 := _shot_position(a,hi)
			var b1 := _shot_position(b,hi)
			var r := a0-b0
			var motion := a1-b1-r
			var u := clampf(-r.dot(motion)/motion.length_squared(),0.0,1.0) if motion.length_squared()>0.0001 else 0.0
			if (r+motion*u).length()>ATTACK_PARAMS.INTERCEPT_RADIUS: continue
			var point := (a0.lerp(a1,u)+b0.lerp(b1,u))*0.5
			hits.erase(a)
			opposing.erase(b)
			emit_message.call({"type":"projectile_intercept","who":0,"card":a.card,"cast_time":a.start,"x":point.x,"y":point.y})
			emit_message.call({"type":"projectile_intercept","who":1,"card":b.card,"cast_time":b.start,"x":point.x,"y":point.y,"silent":true})
			break

func tree_block(a: Dictionary, caster: Vector2, target: Vector2, hit: bool) -> bool:
	var card := int(a.card)
	var age := clock-float(a.start)
	var kind := ATTACK_PARAMS.kind(card)
	if kind in ["projectile","homing"] and age >= ATTACK_PARAMS.projectile_delay(card):
		var origin := Vector2(a.origin)
		var direction := Vector2(a.dir)
		var distance := clampf((age-ATTACK_PARAMS.projectile_delay(card))*ATTACK_PARAMS.projectile_speed(card),0.0,ATTACK_PARAMS.projectile_range(card))
		if kind == "homing": direction = direction.rotated(clampf(direction.angle_to(target-origin),-PI/3.0,PI/3.0)*minf(1.0,distance/160.0))
		var current := origin+direction*(30.0+distance)
		var previous: Vector2 = a.get("tree_previous",origin)
		a["tree_previous"] = current
		if LOCATION_MAP.cover(card,previous,current): return true
	return hit and LOCATION_MAP.cover(card,Vector2(a.origin),target)

func tree_area(a: Dictionary, caster: Vector2) -> void:
	var card := int(a.card)
	if int(preload("res://combat/rules/attack_database.gd").COSTS.get(card,0)) <= 1: return
	if ATTACK_PARAMS.kind(card) in ["projectile","homing"]: return
	for ident in LOCATION_MAP.trees:
		if LOCATION_MAP.fallen.has(ident): continue
		if LOCATION_MAP != TREE_MAP and int(LOCATION_MAP.trees[ident][3]) != 0: continue
		var e: Array = LOCATION_MAP.trees[ident]
		var pos := Vector2(float(e[0]),float(e[1]))
		var probe: Dictionary = a.duplicate()
		probe["next"] = 0
		probe["zone_hit"] = false
		var result: Dictionary = ATTACK_EXECUTOR.evaluate(probe,clock-float(a.start),caster,pos)
		if ATTACK_PARAMS.kind(card) == "radial":
			var spec: Dictionary = ATTACK_PARAMS.execution(card)
			var age := clock-float(a.start)
			var front := float(spec.radius)*clampf((age-float(spec.delay))/float(spec.duration),0.0,1.0)
			result.hit = age >= float(spec.delay) and pos.distance_to(Vector2(a.origin)) <= front+24.0+LOCATION_MAP.prop_radius(e)
		if bool(result.hit): LOCATION_MAP.impact_tree(int(ident),pos-Vector2(a.origin))

func queue_environment(a: Dictionary, who: int) -> void:
	if int(preload("res://combat/rules/attack_database.gd").COSTS.get(int(a.card),0)) <= 1: return
	if ATTACK_PARAMS.kind(int(a.card)) in ["projectile","homing"]: return
	var copy: Dictionary = a.duplicate()
	copy["who"] = who
	environmental_hits.append(copy)

func tick_environment() -> void:
	for a in environmental_hits.duplicate():
		var caster: Dictionary = players[int(a.who)]
		var pos := Vector2(float(caster.x),float(caster.y))
		tree_area(a,pos)
		var probe: Dictionary = a.duplicate()
		probe["next"] = 0
		var result: Dictionary = ATTACK_EXECUTOR.evaluate(probe,clock-float(a.start),pos,Vector2(-10000,-10000))
		if bool(result.done) or clock-float(a.start)>4.0: environmental_hits.erase(a)
