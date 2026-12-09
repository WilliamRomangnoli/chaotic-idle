extends Node2D
const QUALITY = preload("res://combat/vfx/quality.gd")
## Cosmetic only. Never resolves hits or changes gameplay.
const PROFILES = preload("res://combat/vfx/trail_profile.gd")
var _profile: Dictionary
var _reason: String
var _age := 0.0
var _life := 0.4
var _heading := Vector2.RIGHT
var _count := 12
const FIRE_IMPACT = preload("res://combat/vfx/elements/fire/impact.png")
var _fire := false
var _orb := false
var available := false
func configure(element: String, reason: String, heading: Vector2) -> void:
	available = false
	_age = 0.0
	show()
	set_process(true)
	_orb = element == "flame_orb"
	_profile = PROFILES.profile("fire" if _orb else element)
	_fire = element == "fire" or _orb
	_reason = reason
	_heading = heading.normalized() if heading.length_squared() > 0.001 else Vector2.RIGHT
	_life = 0.38 if reason in ["hit", "intercepted"] else 0.30
	if _fire: _life = 0.8 if reason in ["hit", "intercepted"] else 0.5
	if _orb: _life = 0.65 if reason in ["hit", "intercepted"] else 0.22
	_count = QUALITY.budget(8, 12, 16)
	z_index = 50
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		available = true
		hide()
		set_process(false)
		return
	visible = QUALITY.on_screen(self)
	if visible: queue_redraw()
func _draw() -> void:
	if _profile.is_empty(): return
	var u := clampf(_age / _life, 0.0, 1.0)
	var impact := _reason in ["hit", "intercepted"]
	if _orb and not impact:
		# A spent projectile cools down; no second explosion.
		for i in range(6):
			var a := float(i) * TAU / 6.0
			var pos := (Vector2(cos(a), sin(a)*0.45) * (4.0 + 10.0*u) - _heading * 9.0*u).round()
			draw_rect(Rect2(pos, Vector2(2,2)), Color(1.0,0.45,0.09,(1.0-u)*(1.0-u)))
		return
	if _fire:
		var frame := mini(23, int(u * 24.0))
		var source := Rect2((frame % 6) * 96, floori(float(frame) / 6.0) * 96, 96, 96)
		var scale_factor := 1.7 if impact else 0.85
		if _orb:
			var size := Vector2(96, 82) * 1.105
			draw_texture_rect_region(FIRE_IMPACT, Rect2(-size*0.5 + Vector2(0,-12), size), source)
			for j in range(5):
				var a := float(j)*TAU/5.0 + 0.4
				var t := clampf((u-0.35)/0.65,0.0,1.0)
				var pos := (Vector2(cos(a)*22.0,sin(a)*9.0)*t + Vector2(0,-18.0*t)).round()
				var r := 3.0 + 5.0*t
				var alpha := sin(t*PI)*0.24
				draw_colored_polygon(PackedVector2Array([pos+Vector2(-r,-r*0.4),pos+Vector2(-r*0.4,-r),pos+Vector2(r*0.5,-r),pos+Vector2(r,0),pos+Vector2(r*0.5,r*0.6),pos+Vector2(-r*0.6,r*0.6)]), Color(0.19,0.17,0.15,alpha))
		else:
			draw_texture_rect_region(FIRE_IMPACT, Rect2(Vector2(-48,-48)*scale_factor, Vector2(96,96)*scale_factor), source)
		if impact:
			for i in range(_count):
				var angle := TAU * float(i) / float(_count) + sin(float(i)*17.0)*0.3
				var radius := ((10.0 + 30.0*u) if _orb else (18.0 + 55.0*u)) * (0.75 + 0.25*sin(float(i)*9.0))
				var offset := Vector2(cos(angle), sin(angle)*0.48)*radius
				var fade := (1.0-u)*(1.0-u)
				draw_rect(Rect2(offset.snapped(Vector2(2,2)), Vector2(2,2)), Color(1.0,0.42+0.4*fade,0.08,fade))
		return
	var tint: Color = _profile["color"]
	var core: Color = _profile["core"]
	tint.a = (1.0-u)*0.85
	core.a = (1.0-u)*(1.0-u)
	var radius := (8.0 + 30.0*u) if impact else (4.0 + 12.0*u)
	for i in range(_count):
		var angle := TAU*float(i)/float(_count)
		var offset := Vector2(cos(angle), sin(angle)*0.65)*radius
		if not impact: offset -= _heading * u * 12.0
		var size := maxf(1.0, roundf(4.0*(1.0-u)))
		draw_rect(Rect2(offset.round(), Vector2.ONE*size), tint)
		if i % 2 == 0: draw_rect(Rect2(offset.round(), Vector2.ONE), core)
	if impact and u < 0.35:
		draw_circle(Vector2.ZERO, maxf(1.0, 10.0*(1.0-u/0.35)), core)
