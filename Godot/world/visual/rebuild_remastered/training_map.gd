extends RefCounted
const NORTH = preload("res://world/visual/rebuild_remastered/north_geometry.gd")
const SIZE := Vector2(4096,4096)
const CHUNK := 512
const GROUND = preload("res://world/visual/rebuild_remastered/ground.gd")
const WATER = preload("res://world/visual/rebuild_remastered/water.gd")
const ATLAS = preload("res://world/visual/rebuild_remastered/original/cordac_props.webp")
const CLIFF = preload("res://world/visual/rebuild_remastered/original/paredoes/parede-reta.png")
const ROCK_BREAK = preload("res://world/visual/rebuild_remastered/rock_break.gd")
const ROCK_IDS = [4,5,7,9,12,14,15]
static var fallen: Dictionary = {}
static var trees: Dictionary = {}
static var buckets: Dictionary = build_buckets()
static var textures: Dictionary = {}
static func build_buckets() -> Dictionary:
	var result := {}
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/visual/rebuild_remastered/props.json"))
	for ident in rows.size():
		var entry: Array = rows[ident]
		entry.append(ident)
		if int(entry[3]) in [0,1,2,16,17,18,19,20,25,26,27,4,5,7,9,12,14,15]: trees[ident] = entry
		var key := Vector2i(floori(float(entry[0])/CHUNK),floori(float(entry[1])/CHUNK))
		if not result.has(key): result[key] = []
		result[key].append(entry)
	return result
static func in_abyss(p: Vector2) -> bool:
	var d := p-Vector2(2048,1455)
	var a := atan2(d.y/334.8,d.x/388.8)
	var rough := 13*sin(5*a+0.3)+12*sin(9*a+1.4)+6*sin(19*a-0.8)
	return Vector2(d.x/(370.0+rough/2),d.y/(315.0+0.425*rough)).length_squared() < 1.0
static func prop_radius(e: Array) -> float:
	return maxf(5.0,float(e[2])*(0.30 if int(e[3]) in ROCK_IDS else 0.09))
static func allowed(p: Vector2) -> bool:
	if not Rect2(Vector2(6,6),SIZE-Vector2(12,12)).has_point(p): return false
	if NORTH.north_blocked(p): return false
	var k := Vector2i(floori(p.x/CHUNK),floori(p.y/CHUNK))
	for y in range(k.y-1,k.y+2):
		for x in range(k.x-1,k.x+2):
			for e in buckets.get(Vector2i(x,y),[]):
				if e[4] and not fallen.has(int(e[5])) and p.distance_squared_to(Vector2(float(e[0]),float(e[1]))) < pow(prop_radius(e)+6.0,2): return false
	return true
static func step(pos: Vector2, motion: Vector2) -> Vector2:
	var count := maxi(1,ceili(motion.length()/4.0))
	var d := motion/float(count)
	for i in range(count):
		if in_abyss(pos): break
		if allowed(pos+d): pos += d
		else:
			if allowed(pos+Vector2(d.x,0)): pos.x += d.x
			if allowed(pos+Vector2(0,d.y)): pos.y += d.y
	return pos
static func make_tileset() -> TileSet:
	return TileSet.new()
static func update_chunks(parent: Node2D, active: Dictionary, focus: Vector2, _tiles: TileSet) -> void:
	var root_key := Vector2i(-99,-99)
	if not active.has(root_key):
		var world := Node2D.new()
		world.y_sort_enabled = true
		world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		parent.add_child(world)
		active[root_key] = [world]
		world.add_child(GROUND.new())
		world.add_child(WATER.new())
		var ambient := CanvasModulate.new()
		ambient.color = Color(0.98,1.0,0.96)
		world.add_child(ambient)
	var world: Node2D = active[root_key][0]
	var center := Vector2i(floori(focus.x/CHUNK),floori(focus.y/CHUNK))
	for key in active.keys():
		if key == root_key: continue
		if absi(key.x-center.x)>2 or absi(key.y-center.y)>2:
			for node in active[key]:
				node.hide()
				node.queue_free()
			active.erase(key)
	for y in range(maxi(0,center.y-2),mini(8,center.y+3)):
		for x in range(maxi(0,center.x-2),mini(8,center.x+3)):
			var key := Vector2i(x,y)
			if active.has(key): continue
			var nodes: Array = []
			for e in buckets.get(key,[]):
				var idx := int(e[3])
				var cell := float(ATLAS.get_width())/4.0
				if not textures.has(idx):
					var tex := AtlasTexture.new()
					tex.atlas = ATLAS
					tex.region = Rect2(float(idx%4)*cell+2,floorf(float(idx)/4.0)*cell+2,cell-4,cell-4)
					tex.filter_clip = true
					textures[idx] = tex
				var prop := Node2D.new()
				prop.set_meta("prop_id",int(e[5]))
				prop.position = Vector2(float(e[0]),float(e[1]))
				world.add_child(prop)
				var art := Sprite2D.new()
				art.texture = textures[idx]
				art.scale = Vector2.ONE*float(e[2])/(cell-4)
				if trees.has(int(e[5])) and not idx in ROCK_IDS:
					art.scale.y *= 1.2
				art.position.y = -float(e[2])*0.42*(1.2 if trees.has(int(e[5])) and not idx in ROCK_IDS else 1.0)
				prop.add_child(art)
				nodes.append(prop)
			active[key] = nodes

	for key in active.keys():
		if key == root_key: continue
		for prop in active[key]:
			var ident: int = prop.get_meta("prop_id",-1)
			if not fallen.has(ident):
				prop.show()
				var restored: Sprite2D = prop.get_child(0)
				restored.show()
				if prop.has_node("RockBreak"):
					var debris: Node = prop.get_node("RockBreak")
					prop.remove_child(debris)
					debris.queue_free()
				restored.rotation = 0.0
				restored.modulate = Color.WHITE
				if trees.has(ident):
					var row: Array = trees[ident]
					restored.position.y = -float(row[2])*0.42*(1.0 if int(row[3]) in ROCK_IDS else 1.2)
				continue
			var f: Array = fallen[ident]
			var art: Sprite2D = prop.get_child(0)
			var direction := Vector2(float(f[0]),float(f[1]))
			var progress := 1.0-clampf(float(f[2])/0.8,0.0,1.0)
			if int(trees[ident][3]) in ROCK_IDS:
				prop.show()
				art.visible = progress < 0.18
				var effect: Node2D = prop.get_node_or_null("RockBreak")
				if effect == null:
					effect = ROCK_BREAK.new()
					effect.name = "RockBreak"
					prop.add_child(effect)
				effect.update_break(progress, float(trees[ident][2]), direction, ident, art.texture)
				continue
			art.rotation = lerp_angle(0.0,direction.angle()+PI/2.0,progress)
			art.position = Vector2.UP.rotated(art.rotation)*float(trees[ident][2])*0.42*1.2

static func reset_trees() -> void:
	fallen.clear()

static func sync_trees(rows: Array) -> void:
	fallen.clear()
	for row in rows: fallen[int(row[0])] = [row[1],row[2],row[3]]

static func tree_snapshot() -> Array:
	var result: Array = []
	for ident in fallen:
		var f: Array = fallen[ident]
		result.append([ident,f[0],f[1],f[2]])
	return result

static func cover(card: int, a: Vector2, b: Vector2) -> bool:
	var best := -1
	var distance := INF
	for ident in trees:
		if fallen.has(ident) and float(fallen[ident][2]) <= 0.0: continue
		var e: Array = trees[ident]
		var pos := Vector2(float(e[0]),float(e[1]))
		var closest := Geometry2D.get_closest_point_to_segment(pos,a,b) if a != b else a
		if pos.distance_to(closest) <= prop_radius(e) and pos.distance_to(a) < distance:
			best = ident
			distance = pos.distance_to(a)
	if best < 0: return false
	if int(preload("res://combat/rules/attack_database.gd").COSTS.get(card,0)) > 1:
		var direction := (b-a).normalized() if a != b else Vector2.RIGHT
		impact_tree(best,direction)
	return true

static func tick_trees(delta: float, players: Array) -> void:
	for ident in fallen:
		var f: Array = fallen[ident]
		if float(f[2]) <= 0.0: continue
		f[2] = maxf(0.0,float(f[2])-delta)
		if float(f[2]) > 0.0: continue
		var e: Array = trees[ident]
		if int(e[3]) in ROCK_IDS: continue
		var a := Vector2(float(e[0]),float(e[1]))
		var b := a+Vector2(float(f[0]),float(f[1]))*float(e[2])*0.8
		for p in players:
			var pos := Vector2(float(p.x),float(p.y))
			if float(p.energy)>0.0 and pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,a,b)) <= 24.0+prop_radius(e):
				preload("res://combat/status_effects/status_effect_manager.gd").apply(p,"stun",1.5)
				p.dash_left = 0.0

static func impact_tree(ident: int, direction: Vector2) -> void:
	if fallen.has(ident) or not trees.has(ident): return
	var d := direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	fallen[ident] = [d.x,d.y,0.8]
