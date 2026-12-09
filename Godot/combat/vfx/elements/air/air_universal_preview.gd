extends Node2D
const Library = preload("res://combat/vfx/elements/air/air_library.gd")
func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = 4.5
	timer.timeout.connect(_spawn)
	add_child(timer)
	timer.start()
	_spawn()
func _spawn() -> void:
	Library.spawn(self,Vector2(150,245),{"fire":false,"distortion":false})
	Library.spawn(self,Vector2(450,245),{"fire":true,"distortion":false})
	Library.spawn(self,Vector2(750,245),{"kind":"vortex","tint":Color(0.55,0.8,1),"distortion":false})
	var kinds := ["gust","blade","shockwave","aura","burst"]
	for i in range(kinds.size()):
		Library.spawn(self,Vector2(90+i*175,440),{"kind":kinds[i],"duration":2.5,"distance":60})
