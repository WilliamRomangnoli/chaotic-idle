extends CanvasLayer
const QUALITY = preload("res://combat/vfx/quality.gd")


const DB = preload("res://combat/rules/attack_database.gd")
var battle
var panel: PanelContainer
var entry: LineEdit
var output: RichTextLabel
var owns_pause := false

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel = PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_top = 18
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.055, 0.065, 0.97)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "DEBUG | Ataques — F2 / ´ para fechar"
	column.add_child(title)
	output = RichTextLabel.new()
	output.custom_minimum_size = Vector2(0, 140)
	output.scroll_following = true
	column.add_child(output)
	entry = LineEdit.new()
	entry.placeholder_text = "-slot 1 Rock Wave"
	entry.text_submitted.connect(_execute)
	column.add_child(entry)
	var close := Button.new()
	close.text = "Fechar console"
	close.pressed.connect(_close)
	column.add_child(close)
	_log("-slot 1 Rock Wave | -list | -clear 1 | -help")
	panel.hide()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var toggle: bool = event.keycode == KEY_F2 or event.keycode == KEY_QUOTELEFT or event.unicode == 180 or event.unicode == 96
	if not toggle and not (owns_pause and event.keycode == KEY_ESCAPE): return
	if owns_pause:
		get_viewport().set_input_as_handled()
		_close()
	elif is_instance_valid(battle) and battle.debug_console_available() and not get_tree().paused:
		get_viewport().set_input_as_handled()
		battle.debug_console_opened()
		owns_pause = true
		get_tree().paused = true
		panel.show()
		entry.grab_focus()

func _close() -> void:
	if not owns_pause: return
	entry.release_focus()
	panel.hide()
	owns_pause = false
	get_tree().paused = false

func _exit_tree() -> void:
	if owns_pause and get_tree() != null:
		get_tree().paused = false

func _log(message: String) -> void:
	output.add_text(message + "\n")

func _execute(raw: String) -> void:
	entry.clear()
	var words := raw.strip_edges().split(" ", false)
	if words.is_empty(): return
	var command := words[0].to_lower()
	if command == "-vfx":
		_log("FPS: %d | Memória estática: %.1f MiB | Draw calls: %d | Nós: %d | Qualidade: %s" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), QUALITY.mode])
		return
	if command == "-quality" and words.size() == 2:
		_log("Qualidade salva." if QUALITY.set_quality(words[1]) else "Modo inválido ou falha ao salvar.")
		return
	if command == "-help":
		_log("-vfx | -quality auto/low/medium/high")
		_log("-slot <1-3> <nome> | -clear <1-3> | -list [filtro]")
		return
	if command == "-list":
		var filter := " ".join(words.slice(1)).to_lower()
		var names: Array[String] = []
		if filter.is_empty() or "rock wave v2".contains(filter): names.append("Rock Wave V2")
		for id in DB.CARDS:
			var name_text := DB.card_name(id)
			if filter.is_empty() or name_text.to_lower().contains(filter): names.append(name_text)
		names.sort()
		_log(", ".join(names) if not names.is_empty() else "Nenhum ataque encontrado.")
		return
	if command not in ["-slot", "-clear"] or words.size() < 2 or words[1] not in ["1", "2", "3"]:
		_log("Comando inválido. Use -slot 1 Rock Wave ou -help.")
		return
	var slot := int(words[1]) - 1
	if command == "-clear":
		_log("Slot restaurado." if battle.debug_console_slot(slot, -1) else "Não foi possível restaurar o slot.")
		return
	var wanted := " ".join(words.slice(2)).to_lower().replace("_", " ")
	if wanted == "rock wave v2":
		_log("OK: Slot %d = Rock Wave V2 (visual experimental)" % (slot + 1) if battle.debug_console_slot(slot, 1, true) else "Não foi possível alterar o slot agora.")
		return
	for id in DB.CARDS:
		if DB.card_name(id).to_lower() == wanted or str(DB.CARDS[id].key).replace("_", " ") == wanted:
			if battle.debug_console_slot(slot, id):
				_log("OK: Slot %d = %s (fixo)" % [slot + 1, DB.card_name(id)])
			else:
				_log("Não foi possível alterar o slot agora.")
			return
	_log("Ataque não encontrado. Use -list para consultar os nomes.")
