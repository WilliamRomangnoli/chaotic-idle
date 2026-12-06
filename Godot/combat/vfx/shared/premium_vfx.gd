extends RefCounted
## Shared visual-only helpers. No combat state or timers.
const DEPTH = preload("res://combat/vfx/shared/premium_depth.gd")

static func sprite(canvas: Node2D, tex: Texture2D, at: Vector2, size_px: Vector2, frame: int, opacity: float, cell: Vector2) -> void:
	var idx := posmod(frame,16)
	canvas.draw_texture_rect_region(tex,Rect2(at-size_px*0.5,size_px),Rect2(Vector2(idx%4,floori(float(idx)/4.0))*cell,cell),Color(1,1,1,clampf(opacity,0.0,1.0)))

static func wind_segment(canvas: Node2D, age: float, low_cost: bool, points: PackedVector2Array, power: float, front: bool) -> void:
	if points.size() < 3: return
	for layer in range(2 if low_cost else 3):
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in range(points.size()):
			var f := float(i)/float(points.size()-1)
			var tangent := (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
			var normal := Vector2(-tangent.y,tangent.x)
			var width := pow(maxf(0.015,sin(PI*f)),0.65)*(9.0-float(layer)*2.8)*(0.85+0.15*sin(f*9.0-age*14.0))
			left.append(points[i]+normal*width)
			right.append(points[i]-normal*width)
		right.reverse()
		left.append_array(right)
		var tint := Color(0.54,0.60,0.63,0.24) if layer == 0 else Color(0.82,0.85,0.84,0.48) if layer == 1 else Color(1.0,0.96,0.86,0.64)
		tint.a *= power*(1.0 if front else 0.52)
		# Draw as strips to avoid triangulation failures at curled ends.
		for i in range(points.size()-1):
			var n := left.size()-1
			var quad := PackedVector2Array([left[i],left[i+1],left[n-i-1],left[n-i]])
			canvas.draw_colored_polygon(quad,tint)

## Envelope with explicit attack and release times (seconds).
static func envelope(age: float, fade_in: float, release_start: float, end_time: float) -> float:
	return smoothstep(0.0, maxf(0.001, fade_in), age) * (1.0 - smoothstep(release_start, maxf(release_start + 0.001, end_time), age))

static func ground_sorted(items: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = items.duplicate()
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ground_y"]) < float(b["ground_y"]))
	return result

static func projected_position(ground: Vector2, height: float) -> Vector2:
	return DEPTH.project(ground, height)
