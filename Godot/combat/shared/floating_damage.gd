extends RefCounted
## Shared visual feedback; does not change combat state.
const DURATION := 0.95
const RISE := 48.0
const FONT_SIZE := 26

static func show_damage(target: Node2D, amount: float, offset: Vector2) -> void:
	if amount <= 0.0 or not is_instance_valid(target):
		return
	show_text(target, "-%d" % roundi(amount) if is_equal_approx(amount, float(roundi(amount))) else "-%.1f" % amount, Color(1.0, 0.30, 0.30), offset, FONT_SIZE)

static func show_heal(target: Node2D, amount: float, offset: Vector2) -> void:
	if amount > 0.0:
		show_text(target, "+%d" % roundi(amount) if is_equal_approx(amount, float(roundi(amount))) else "+%.1f" % amount, Color(0.35, 1.0, 0.45), offset, FONT_SIZE)

static func show_text(target: Node2D, value: String, tint: Color, offset: Vector2, font_size: int = 15) -> void:
	if not is_instance_valid(target): return
	var popup := Label.new()
	popup.text = value
	popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.add_theme_font_size_override("font_size", font_size)
	popup.add_theme_color_override("font_color", tint)
	popup.add_theme_color_override("font_outline_color", Color.BLACK)
	popup.add_theme_constant_override("outline_size", 5)
	popup.z_index = 60
	popup.z_as_relative = false
	# World-space popup stays at the impact point even if the fighter moves.
	target.add_child(popup)
	popup.top_level = true
	popup.size = Vector2(180, 36)
	popup.global_position = target.global_position + offset + Vector2(-90 + randf_range(-12, 12), -36)
	var tween := popup.create_tween().set_parallel(true)
	tween.tween_property(popup, "global_position:y", popup.global_position.y - RISE, DURATION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.55).set_delay(DURATION - 0.55)
	tween.chain().tween_callback(popup.queue_free)
