extends Node2D
const QUALITY = preload("res://combat/vfx/quality.gd")
## Bounded, distance-sampled cosmetic trail. Coordinates are local to this node.
const PROFILES = preload("res://combat/vfx/trail_profile.gd")
var _profile: Dictionary = {}
var _samples: Array[Dictionary] = []
var _last := Vector2.ZERO
var _started := false
var _remaining := 0.0
var _budget := 32
func configure(element: String) -> void:
	_profile = PROFILES.profile(element)
	_budget = QUALITY.budget(16, 24, 32)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
func sample(at: Vector2) -> void:
	if _profile.is_empty(): return
	var spacing: float = _profile["spacing"]
	if not _started:
		_started = true
		_last = at
		_remaining = spacing
		_emit(at)
		return
	var offset := at - _last
	var distance := offset.length()
	if distance > spacing * 16.0:
		_last = at
		_remaining = spacing
		return
	if distance > 0.001:
		var heading := offset / distance
		var cursor := _remaining
		while cursor <= distance:
			_emit(_last + heading * cursor)
			cursor += spacing
		_remaining = cursor - distance
	_last = at
func _emit(at: Vector2) -> void:
	if _samples.size() >= _budget: _samples.pop_front()
	_samples.append({"at": at, "age": 0.0})
func _process(delta: float) -> void:
	if _profile.is_empty(): return
	var life: float = _profile["life"]
	for i in range(_samples.size()-1,-1,-1):
		_samples[i]["age"] = float(_samples[i]["age"]) + delta
		if float(_samples[i]["age"]) >= life: _samples.remove_at(i)
	queue_redraw()
func _draw() -> void:
	if _profile.is_empty(): return
	for item in _samples:
		var age: float = item["age"]
		var u := clampf(age / float(_profile["life"]),0.0,1.0)
		var drift: Vector2 = _profile["drift"]
		var at: Vector2 = Vector2(item["at"]) + drift * age
		var size := maxf(1.0,roundf(float(_profile["size"]) * (1.0-u*0.65)))
		var tint: Color = _profile["color"]
		tint.a = (1.0-u)*0.75
		draw_rect(Rect2(at.round()-Vector2.ONE*size,Vector2(size*2.0,size)),tint)
		var core: Color = _profile["core"]
		core.a = (1.0-u)*(1.0-u)
		draw_rect(Rect2(at.round(),Vector2.ONE*size),core)
