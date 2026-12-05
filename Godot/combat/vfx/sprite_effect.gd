extends Node2D
var sprite: Sprite2D
var duration: float = 1.0
var elapsed: float = 0.0
var frames: int = 1
var velocity := Vector2.ZERO
func _process(delta: float) -> void:
	elapsed += delta
	position += velocity * delta
	sprite.frame = clampi(int(elapsed / duration * frames), 0, frames - 1)
	if elapsed >= duration:
		queue_free()
