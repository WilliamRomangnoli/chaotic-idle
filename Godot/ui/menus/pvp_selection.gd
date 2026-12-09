extends Control
const LIB = preload("res://core/deck_library.gd")
const COLLECTION = preload("res://core/collection/collection_manager.gd")
const VALIDATOR = preload("res://core/deck_validator.gd")
var owned: Dictionary = {}
var collection_error := OK
@export var training := false
const TEST_DECK = preload("res://debug/attack_testing/test_deck.gd")
var test_record: Dictionary = {}
var records: Dictionary = {}
var opponent_picker: OptionButton
var picker: OptionButton
var details: Label
var preview: TextureRect
var confirm: Button
var create_room: Button
var join_room: Button
var code_input: LineEdit
var leaving: bool = false
func _ready() -> void:
    var nav := preload("res://core/back_navigation.gd").new()
    nav.destination = "res://ui/menus/main_menu.tscn"
    add_child(nav)
    var result := COLLECTION.load_collection(PlayerSession.player_name.strip_edges().to_lower())
    owned = result.cards
    collection_error = result.error
    if LIB.is_dev():
        owned = LIB.dev_cards()
        collection_error = OK
    records = LIB.current_decks().get(1, {}).duplicate(true)
    if training and LIB.is_dev():
        test_record = TEST_DECK.record()
        var test_key: String = str(test_record.name)
        while records.has(test_key):
            test_key += " (teste)"
        records[test_key] = test_record
    var bg := ColorRect.new()
    bg.color = Color("101923")
    add_child(bg)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center := CenterContainer.new()
    add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var col := VBoxContainer.new()
    col.custom_minimum_size.x = 300
    center.add_child(col)
    var heading := Label.new()
    heading.text = "TREINO - SELECIONE O DECK" if training else "PVP 1x1 - SELECIONE O DECK"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(heading)
    picker = OptionButton.new()
    picker.add_item("Selecione um deck")
    var names: Array = records.keys()
    names.sort()
    for title in names:
        if not records[title] is Dictionary:
            continue
        var entry: Dictionary = records[title]
        picker.add_item(str(title) + (" (rascunho)" if not _valid_for_mode(entry) else ""))
        picker.set_item_metadata(picker.item_count - 1, title)
    col.add_child(picker)
    preview = TextureRect.new()
    preview.custom_minimum_size = Vector2(120, 160)
    preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    col.add_child(preview)
    details = Label.new()
    details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    details.custom_minimum_size.x = 320
    details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(details)
    if training:
        opponent_picker = OptionButton.new()
        opponent_picker.add_item("Dummy - teste de ataques")
        opponent_picker.add_item("Bot IA - Odu-Bathax (Facil)")
        opponent_picker.add_item("Bot IA - Odu-Bathax (Medio)")
        opponent_picker.add_item("Bot IA - Odu-Bathax (Dificil)")
        col.add_child(opponent_picker)
    confirm = Button.new()
    confirm.text = "TREINAR" if training else "BUSCAR PARTIDA"
    col.add_child(confirm)
    confirm.pressed.connect(_confirm)
    if not training:
        create_room = Button.new()
        create_room.text = "CRIAR SALA PRIVADA"
        col.add_child(create_room)
        create_room.pressed.connect(func(): _confirm("create"))
        code_input = LineEdit.new()
        code_input.placeholder_text = "Codigo da sala (6 caracteres)"
        code_input.max_length = 6
        col.add_child(code_input)
        join_room = Button.new()
        join_room.text = "ENTRAR COM CODIGO"
        col.add_child(join_room)
        join_room.pressed.connect(func(): _confirm("private"))
        code_input.text_changed.connect(func(_value: String): _update_private())
    var back := Button.new()
    back.text = "VOLTAR"
    col.add_child(back)
    back.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn"))
    picker.item_selected.connect(_choose)
    _choose(0)
func _choose(index: int) -> void:
    confirm.disabled = true
    _update_private()
    preview.texture = null
    details.text = "Escolha um deck salvo no formato 1x1."
    if index <= 0:
        return
    var record: Dictionary = records[picker.get_item_metadata(index)]
    var issues := _mode_errors(record)
    if not issues.is_empty():
        details.text = "Deck salvo — indisponivel para combate:\n" + "\n".join(issues)
        return
    var creature: String = {11:"maxxor",12:"frafdo",16:"chaor",18:"mudeenu",19:"odu_bathax"}[record["categories"]["creature"][0]]
    preview.texture = load("res://ui/menus/deck_cards/%s.png" % creature)
    var points: int = 0
    for idx in record["attacks"]:
        points += LIB.COSTS[idx]
    if _is_test(record):
        details.text = "%s | %d ataques | %d BP (sem limite)\nOrdem sequencial - somente treino" % [creature.to_upper(), record.attacks.size(), points]
    else:
        details.text = "%s | 10 ataques | %d/10 BP\nLocal: Cordac Falls" % [creature.to_upper(), points]
    confirm.disabled = false
    _update_private()
func _update_private() -> void:
    if training or not is_instance_valid(create_room):
        return
    create_room.disabled = confirm.disabled
    join_room.disabled = confirm.disabled or code_input.text.strip_edges().length() != 6

func _confirm(mode: String = "public") -> void:
    if leaving or confirm.disabled or picker.selected <= 0:
        return
    var record: Dictionary = records[picker.get_item_metadata(picker.selected)]
    if not _valid_for_mode(record):
        return
    PlayerSession.training_bot = training and is_instance_valid(opponent_picker) and opponent_picker.selected > 0
    PlayerSession.training_bot_difficulty = opponent_picker.selected - 1 if PlayerSession.training_bot else 1
    PlayerSession.selected_deck = record.duplicate(true)
    PlayerSession.selected_creature = {11:"MAXXOR",12:"FRAFDO",16:"CHAOR",18:"MUDEENU",19:"ODU_BATHAX"}[record["categories"]["creature"][0]]
    PlayerSession.matchmaking_mode = mode
    PlayerSession.private_code = code_input.text.strip_edges().to_upper() if mode == "private" else ""
    leaving = true
    if get_tree().change_scene_to_file("res://modes/training/deck_training.tscn" if training else "res://modes/pvp/pvp_online.tscn") != OK:
        leaving = false

func _is_test(record: Dictionary) -> bool:
    return training and not test_record.is_empty() and record == test_record

func _valid_for_mode(record: Dictionary) -> bool:
    return _mode_errors(record).is_empty()

func _mode_errors(record: Dictionary) -> PackedStringArray:
    if _is_test(record):
        return PackedStringArray()
    var issues := LIB.validation_errors(record)
    if record.get("format", 0) != 1:
        issues.append("Somente decks 1x1 neste modo.")
    if collection_error != OK:
        issues.append("Colecao indisponivel.")
        return issues
    var groups: Array = [record.get("attacks", []), record.get("locations", [])]
    var categories: Variant = record.get("categories", {})
    if categories is Dictionary:
        groups.append_array(categories.values())
    for group in groups:
        if not group is Array:
            continue
        for id in group:
            if id is int and id >= 0 and group.count(id) > int(owned.get(id, 0)):
                issues.append("Cartas insuficientes na colecao.")
                return issues
    return issues
