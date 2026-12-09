extends ColorRect
signal return_requested
const CATALOG = preload("res://modes/exploration/idle/idle_catalog.gd")
var manager
var map_id := ""
var status: Label
var progress: ProgressBar
var claim_button: Button
var cancel_button: Button
var choices: VBoxContainer
var feedback: Label

func _ready() -> void:
	color = Color("#101923")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 310
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var heading := Label.new()
	heading.text = "ATIVIDADES IDLE"
	box.add_child(heading)
	status = Label.new()
	box.add_child(status)
	progress = ProgressBar.new()
	progress.max_value = 100
	box.add_child(progress)
	choices = VBoxContainer.new()
	box.add_child(choices)
	for id in CATALOG.available(map_id):
		var button := Button.new()
		button.text = str(CATALOG.ACTIVITIES[id].name)
		button.pressed.connect(_start.bind(id))
		choices.add_child(button)
	if choices.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "Nenhuma atividade nesta localização."
		choices.add_child(empty)
	claim_button = Button.new()
	claim_button.text = "Resgatar fragmento de teste"
	claim_button.pressed.connect(_claim)
	box.add_child(claim_button)
	cancel_button = Button.new()
	cancel_button.text = "Cancelar atividade"
	cancel_button.pressed.connect(_cancel)
	box.add_child(cancel_button)
	feedback = Label.new()
	box.add_child(feedback)
	var back := Button.new()
	back.text = "Voltar ao scanner"
	back.pressed.connect(func(): return_requested.emit())
	box.add_child(back)
	_process(0.0)

func _process(_delta: float) -> void:
	var active: bool = not manager.activity_id.is_empty()
	choices.visible = not active
	progress.visible = active
	claim_button.visible = active
	cancel_button.visible = active
	claim_button.disabled = not manager.ready()
	if active:
		progress.value = 100.0 * manager.elapsed / maxf(1.0, manager.duration)
		status.text = "%s — %ds restantes" % [CATALOG.ACTIVITIES[manager.activity_id].name, ceili(manager.duration - manager.elapsed)]
	else:
		status.text = "Selecione uma atividade."

func _start(id: String) -> void:
	feedback.text = "" if manager.start(id, map_id) else "Não foi possível iniciar."

func _claim() -> void:
	var result: int = manager.claim()
	feedback.text = "Recompensa adicionada ao inventário." if result == OK else "Falha ao resgatar: %d" % result

func _cancel() -> void:
	manager.cancel()
	feedback.text = "Atividade cancelada."
