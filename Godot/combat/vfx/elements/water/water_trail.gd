extends Node2D
const QUALITY = preload("res://combat/vfx/elements/water/water_quality.gd")
static var active_particles: int = 0
var recycled: Array[Dictionary] = []
const ATLAS = preload("res://combat/vfx/elements/water/water_atlas.gd")
var particles: Array[Dictionary] = []
var elapsed := 0.0
var last := Vector2.ZERO
var initialized := false
var emitting := true
var low_quality := OS.has_feature("web") or OS.has_feature("mobile")
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func sample(point: Vector2, heading: Vector2, delta: float) -> void:
	if not emitting: return
	if not initialized:
		last = point
		initialized = true
	elapsed += delta
	var interval := QUALITY.interval()
	if elapsed < interval: return
	elapsed = fmod(elapsed, interval)
	var cap := QUALITY.trail_cap()
	var normal := heading.orthogonal()
	for key in ["trail", "foam", "droplets", "bubbles"]:
		if particles.size() >= cap or active_particles >= QUALITY.global_cap(): break
		var pos := point.lerp(last, randf()) + normal * randf_range(-6.0, 6.0)
		var entry: Dictionary = {} if recycled.is_empty() else recycled.pop_back()
		entry.merge({"key":key,"p":pos,"v":-heading*randf_range(12.0,38.0)+normal*randf_range(-22.0,22.0),"age":0.0,"life":randf_range(0.24,0.58),"size":randf_range(0.75,1.2)}, true)
		particles.append(entry)
		active_particles += 1
	last = point
func _process(delta: float) -> void:
	for i in range(particles.size()-1,-1,-1):
		var p: Dictionary = particles[i]
		p.age += delta
		if p.age >= p.life:
			particles.remove_at(i)
			active_particles = maxi(0, active_particles - 1)
			if recycled.size() < 72: recycled.append(p)
			continue
		p.p += (p.v + Vector2(sin(p.age*18.0)*8.0, 6.0))*delta
	if not emitting and particles.is_empty(): queue_free()
	queue_redraw()
func _exit_tree() -> void:
	active_particles = maxi(0, active_particles - particles.size())
	particles.clear()
	recycled.clear()
func _draw() -> void:
	for p in particles:
		var t: float = p.age / p.life
		var size := Vector2(36,18) if p.key == "trail" else (Vector2(24,12) if p.key == "foam" else Vector2(12,12))
		ATLAS.paint(self,p.key,to_local(p.p),size*float(p.size),t,Color(0.85,0.96,1.0,(1.0-t)*0.78))
