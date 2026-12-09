extends Control
signal return_requested
var embedded := false
var collection_profile := ""
var collection_snapshot: Dictionary = {}
var scan_count := 0
var sync_error := ""
const LIB = preload("res://core/deck_library.gd")
const COLLECTION = preload("res://core/collection/collection_manager.gd")
var owned: Dictionary = {}
var collection_error := OK
var search_text := ""
var tribe_filter := ""
var element_filter := ""
var bp_filter := ""
var stat_filter := ""
var stat_min := 0
var sort_name := false


const IDS = ["ectoplasma", "rock_wave", "skeletal_strike", "shadow_strike", "power_pulse", "lavalanche", "quick_exit", "shriek_shock", "sprit_gust", "flashwarp", "flash_mend", "maxxor", "frafdo", "viledriver", "song_of_ressurgence", "cordac_falls", "chaor", "canon_of_casuality", "mudeenu", "odu_bathax", "aqua_shield", "cyclance", "diamond_of_vlaric", "dragon_pulse", "elixir_of_tenacity", "whepcrack", "gauntlets_of_might", "liquilizer", "mipedian_cactus", "mowercycle", "mugicians_lyre", "vlaric_shard", "torwegg", "nexus_fuse", "phobia_mask", "riverland_star", "prism_of_vacuity", "pyroblaster", "ring_of_naarin", "staff_of_wisdom", "stone_mail", "talisman_of_the_mandiblor", "torrent_krinth", "orb_of_foresight", "vine_snare", "flash_kick", "inferno_gust", "lightning_burst", "rustoxic", "torrent_of_flame", "rip_tide", "allmageddon"]
const NAMES = ["Ektoplasm", "Rock Wave", "Skeletal Strike", "Shadow Strike", "Power Pulse", "Lavalanche", "Quick Exit", "Shriek Shock", "Spirit Gust", "Flashwarp", "Flash Mend", "Maxxor", "Frafdo", "Viledriver", "Song of Resurgence", "Cordac Falls", "Chaor", "Canon of Casualty", "Prince Mudeenu", "Odu-Bathax", "Aqua Shield", "Cyclance", "Diamond of Vlaric", "Dragon Pulse", "Elixir of Tenacity", "Whepcrack", "Gauntlets of Might", "Liquilizer", "Mipedian Cactus", "Mowercycle", "Mugician's Lyre", "Vlaric Shard", "Torwegg", "Nexus Fuse", "Phobia Mask", "Riverland Star", "Prism of Vacuity", "Pyroblaster", "Ring of Na'arin", "Staff of Wisdom", "Stone Mail", "Talisman of the Mandiblor", "Torrent Krinth", "Orb of Foresight", "Vine Snare", "Flash Kick", "Inferno Gust", "Lightning Burst", "Rustoxic", "Torrent of Flame", "Rip Tide", "Allmageddon"]
const ATTACK_DB = preload("res://combat/rules/attack_database.gd")
const COSTS = ATTACK_DB.COSTS
const SAVE = "user://attack_decks.cfg"
const ATTACK_COUNT = 11
const CATEGORIES = ["creature", "battlegear", "mugic", "location"]
var extra: Dictionary = {}
var library: Dictionary = {}
var deck_picker: OptionButton
var deck_name: LineEdit
var editing_name: String = ""
var delete_dialog: ConfirmationDialog
const LIBRARY_SAVE = "user://named_decks.cfg"
var decks: Dictionary = {}
var format_size: int = 1
var slots: GridContainer
var reserved: VBoxContainer
const LOCATION_DB = preload("res://world/locations/location_catalog.gd")
const VALIDATOR = preload("res://core/deck_validator.gd")
const RULES = VALIDATOR.RULES
var status: Label
var selected: int = -1
var catalog: GridContainer
var catalog_empty: Label
var filter_buttons: ButtonGroup = ButtonGroup.new()
var active_filter: String = "all"
const FILTERS = {"all": "Todas", "creature": "Criaturas", "attack": "Ataques", "battlegear": "Equipamentos", "mugic": "Mugics", "location": "Locais"}

class CardSlot extends Button:
    var owner_ui: Control
    var card_index: int = -1
    var slot_index: int = -1
    var category: String = "attack"
    var caption_label: Label
    var art: TextureRect
    func _get_drag_data(_position: Vector2) -> Variant:
        if card_index < 0:
            return null
        var preview := TextureRect.new()
        preview.texture = art.texture if is_instance_valid(art) else icon
        preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        preview.size = Vector2(100, 140)
        preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_drag_preview(preview)
        return {"category": category, "card": card_index, "source": slot_index}
    func _can_drop_data(_position: Vector2, data: Variant) -> bool:
        return slot_index >= 0 and owner_ui.can_place(slot_index, data, category)
    func _drop_data(_position: Vector2, data: Variant) -> void:
        owner_ui.place(slot_index, data, category)

func _ready() -> void:
    var result := COLLECTION.load_collection(collection_profile if not collection_profile.is_empty() else PlayerSession.player_name.strip_edges().to_lower())
    if not collection_snapshot.is_empty():
        result = collection_snapshot
    collection_error = result.error
    owned = result.cards
    if LIB.is_dev():
        owned = LIB.dev_cards()
        collection_error = OK
    library = LIB.current_decks()
    var bg := ColorRect.new()
    bg.color = Color("101923")
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)
    var scroll := ScrollContainer.new()
    scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(scroll)
    var root := VBoxContainer.new()
    root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    root.add_theme_constant_override("separation", 8)
    scroll.add_child(root)
    var header := HBoxContainer.new()
    root.add_child(header)
    var back := Button.new()
    back.text = "Voltar"
    back.pressed.connect(_return_from_builder)
    header.add_child(back)
    var title := Label.new()
    title.text = "DECK BUILDER"
    title.add_theme_font_size_override("font_size", 24)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    for n in [1, 3, 6]:
        var b := Button.new()
        b.text = "%d x %d" % [n, n]
        b.pressed.connect(_switch.bind(n))
        header.add_child(b)
    var library_bar := HFlowContainer.new()
    root.add_child(library_bar)
    deck_picker = OptionButton.new()
    deck_picker.custom_minimum_size.x = 180
    deck_picker.item_selected.connect(_load_named)
    library_bar.add_child(deck_picker)
    deck_name = LineEdit.new()
    deck_name.placeholder_text = "Nome do deck"
    deck_name.max_length = 48
    deck_name.custom_minimum_size.x = 180
    library_bar.add_child(deck_name)
    var new_button := Button.new()
    new_button.text = "Novo deck"
    new_button.pressed.connect(_new_named)
    library_bar.add_child(new_button)
    var delete_button := Button.new()
    delete_button.text = "Excluir deck"
    delete_button.pressed.connect(_ask_delete)
    library_bar.add_child(delete_button)
    delete_dialog = ConfirmationDialog.new()
    delete_dialog.confirmed.connect(_delete_named)
    add_child(delete_dialog)
    var label := Label.new()
    label.text = "CATÁLOGO — arraste uma carta ou toque nela e depois no slot"
    root.add_child(label)
    var filters := HFlowContainer.new()
    root.add_child(filters)
    for key in FILTERS:
        var filter_button := Button.new()
        filter_button.text = FILTERS[key]
        filter_button.toggle_mode = true
        filter_button.button_group = filter_buttons
        filter_button.button_pressed = key == active_filter
        filter_button.pressed.connect(_filter_catalog.bind(str(key)))
        filters.add_child(filter_button)
    var search := LineEdit.new()
    search.placeholder_text = "Pesquisar carta"
    search.custom_minimum_size.x = 180
    search.text_changed.connect(func(value: String):
        search_text = value
        _filter_catalog(active_filter))
    filters.add_child(search)
    _add_filter(filters, ["Tribo: todas", "overworld", "underworld", "danian", "mipedian", "generic"], "tribe_filter")
    _add_filter(filters, ["Elemento: todos", "fire", "earth", "water", "air"], "element_filter")
    _add_filter(filters, ["BP: todos", "0", "1", "2", "3", "4", "5"], "bp_filter")
    _add_filter(filters, ["Atributo: todos", "courage", "power", "wisdom", "speed", "energy"], "stat_filter")
    var minimum := SpinBox.new()
    minimum.max_value = 200
    minimum.prefix = "Min. "
    minimum.value_changed.connect(func(value: float):
        stat_min = int(value)
        _filter_catalog(active_filter))
    filters.add_child(minimum)
    var order := CheckButton.new()
    order.text = "A-Z"
    order.toggled.connect(func(value: bool):
        sort_name = value
        _filter_catalog(active_filter))
    filters.add_child(order)
    catalog = GridContainer.new()
    catalog.columns = 6
    root.add_child(catalog)
    for id in owned:
        var i := int(id)
        if _category(i).is_empty():
            continue
        var card := _card(i, -1)
        card.pressed.connect(_select.bind(i))
        catalog.add_child(card)
        card.custom_minimum_size = Vector2(110, 190)
        card.art = TextureRect.new()
        card.art.texture = card.icon
        card.art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        card.art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        card.art.mouse_filter = Control.MOUSE_FILTER_IGNORE
        card.add_child(card.art)
        card.art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        card.art.offset_left = 5
        card.art.offset_right = -5
        card.art.offset_top = 4
        card.art.offset_bottom = -44
        card.caption_label = Label.new()
        card.caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        card.caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        card.caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        card.caption_label.add_theme_font_size_override("font_size", 12)
        card.caption_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        card.add_child(card.caption_label)
        card.caption_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
        card.caption_label.offset_top = -42
        card.caption_label.offset_bottom = -2
        card.icon = null
    catalog_empty = Label.new()
    catalog_empty.text = "Nenhuma carta disponivel nesta categoria."
    catalog_empty.hide()
    root.add_child(catalog_empty)
    reserved = VBoxContainer.new()
    root.add_child(reserved)
    var attack_label := Label.new()
    attack_label.text = "ATAQUES — arraste para os slots abaixo"
    root.add_child(attack_label)
    slots = GridContainer.new()
    slots.columns = 6
    root.add_child(slots)
    status = Label.new()
    root.add_child(status)
    var actions := HBoxContainer.new()
    root.add_child(actions)
    var clear := Button.new()
    clear.text = "Limpar deck"
    clear.pressed.connect(_clear)
    actions.add_child(clear)
    var save := Button.new()
    save.text = "Salvar deck"
    save.pressed.connect(_save)
    actions.add_child(save)
    _switch(1)
    _filter_catalog(active_filter)

func _filter_catalog(category: String) -> void:
    active_filter = category
    selected = -1
    var visible_count: int = 0
    for child in catalog.get_children():
        var card := child as CardSlot
        if card == null:
            continue
        card.visible = (category == "all" or card.category == category) and _matches(card.card_index)
        if card.visible:
            visible_count += 1
    if sort_name:
        var children := catalog.get_children()
        children.sort_custom(func(a: Node, b: Node): return _card_name(a.card_index).nocasecmp_to(_card_name(b.card_index)) < 0)
        for i in range(children.size()):
            catalog.move_child(children[i], i)
    catalog_empty.text = "Erro ao carregar coleção." if collection_error != OK else "Nenhuma carta adquirida corresponde aos filtros."
    if not sync_error.is_empty():
        catalog_empty.text = sync_error
    catalog_empty.visible = visible_count == 0 or not sync_error.is_empty()
    _refresh()

func _card(index: int, slot: int) -> CardSlot:
    var b := CardSlot.new()
    b.owner_ui = self
    b.card_index = index
    b.slot_index = slot
    b.category = _category(index) if index >= 0 else "attack"
    b.custom_minimum_size = Vector2(110, 148)
    b.expand_icon = true
    if index >= 0 and not _category(index).is_empty():
        var asset: String = ATTACK_DB.CARDS[index].asset_key if COSTS.has(index) else (str(LOCATION_DB.card_spec(index).key) if index in VALIDATOR.LOCATIONS else IDS[index])
        var path := "res://ui/menus/deck_cards/%s.png" % asset
        if ResourceLoader.exists(path): b.icon = load(path)
        b.tooltip_text = ATTACK_DB.card_name(index) if COSTS.has(index) else (str(LOCATION_DB.card_spec(index).name) if index in VALIDATOR.LOCATIONS else NAMES[index])
        if index == 82:
            b.tooltip_text += " | Iniciativa: Sabedoria | +5 Energia para maior Poder (empate: sem efeito)"
        if COSTS.has(index):
            b.tooltip_text += " | BP %d" % COSTS[index]
    else:
        b.text = "ATAQUE %d\n+" % (slot + 1)
    return b

func _switch(n: int) -> void:
    format_size = n
    selected = -1
    if not decks.has(n):
        var empty: Array = []
        empty.resize(RULES[n][1])
        empty.fill(-1)
        decks[n] = empty
    _ensure_extra(n)
    _sanitize_owned()
    editing_name = ""
    deck_name.text = ""
    _refresh_picker()
    _refresh()

func _category(idx: int) -> String:
    return VALIDATOR.category(idx)

func _ensure_extra(n: int) -> void:
    if not extra.has(n):
        extra[n] = {}
    for category in CATEGORIES:
        var count: int = RULES[n][2] if category == "mugic" else n
        if category == "location":
            count = RULES[n][3]
        var old: Variant = extra[n].get(category, [])
        var clean: Array = []
        clean.resize(count)
        clean.fill(-1)
        if old is Array:
            for i in range(mini(count, old.size())):
                var idx: int = int(old[i])
                if idx >= ATTACK_COUNT and (idx < IDS.size() or idx in VALIDATOR.LOCATIONS) and _category(idx) == category and clean.count(idx) < VALIDATOR.copy_limit(idx):
                    clean[i] = idx
        extra[n][category] = clean

func _refresh_extra() -> void:
    for child in reserved.get_children():
        reserved.remove_child(child)
        child.queue_free()
    for category in CATEGORIES:
        var label := Label.new()
        label.text = {"creature":"CRIATURAS", "battlegear":"BATTLEGEARS", "mugic":"MUGICS", "location":"LOCAIS"}[category]
        reserved.add_child(label)
        var holder := GridContainer.new()
        holder.columns = 6
        reserved.add_child(holder)
        var current: Array = extra[format_size][category]
        for i in range(current.size()):
            var card := _card(current[i], i)
            card.category = category
            if current[i] == -1:
                card.text = "%s %d\n+" % [label.text, i + 1]
            card.pressed.connect(_extra_pressed.bind(category, i))
            holder.add_child(card)

func _extra_pressed(category: String, i: int) -> void:
    if selected >= 0:
        place(i, {"category": _category(selected), "card": selected, "source": -1}, category)
    else:
        extra[format_size][category][i] = -1
        _refresh()


func _refresh() -> void:
    _refresh_extra()
    for child in slots.get_children():
        slots.remove_child(child)
        child.queue_free()
    var current: Array = decks[format_size]
    var total: int = 0
    for i in range(current.size()):
        var idx: int = int(current[i])
        var card := _card(idx, i)
        card.pressed.connect(_slot_pressed.bind(i))
        slots.add_child(card)
        if COSTS.has(idx):
            total += COSTS[idx]
    for child in catalog.get_children():
        var card := child as CardSlot
        if card != null:
            var id := card.card_index
            var kind := _category(id)
            var used: Array = decks[format_size] if kind == "attack" else extra[format_size][kind]
            var count: int = int(owned.get(id, 0))
            card.caption_label.text = "%s\n%d/%d usadas" % [_card_name(id), used.count(id), count]
            card.art.modulate = Color(0.48, 0.48, 0.48) if used.count(id) >= count else Color.WHITE
            card.self_modulate = Color(0.65, 1.0, 0.8) if selected == id else Color.WHITE
    status.text = "%d x %d | Ataques: %d/%d | Build Points: %d/%d | Max. 2 copias" % [format_size, format_size, current.size() - current.count(-1), current.size(), total, RULES[format_size][4]]

func _select(i: int) -> void:
    if int(owned.get(i, 0)) <= 0:
        return
    selected = i
    _refresh_catalog_selection()
    status.text = "%s selecionado — toque em um slot da categoria correta" % (ATTACK_DB.card_name(i) if COSTS.has(i) else (str(LOCATION_DB.card_spec(i).name) if i in VALIDATOR.LOCATIONS else NAMES[i]))

func _slot_pressed(i: int) -> void:
    if selected >= 0:
        place(i, {"category": _category(selected), "card": selected, "source": -1})
    else:
        decks[format_size][i] = -1
        _refresh()

func _valid(cards: Array, n: int) -> bool:
    return VALIDATOR.attacks_valid(cards, n)

func _candidate(slot: int, data: Variant, category: String) -> Array:
    if not data is Dictionary or data.get("category") != category:
        return []
    var idx: int = int(data.get("card", -1))
    var current: Array = decks[format_size] if category == "attack" else extra[format_size][category]
    if slot < 0 or slot >= current.size() or idx < 0 or _category(idx).is_empty():
        return []
    if _category(idx) != category:
        return []
    var source: int = int(data.get("source", -1))
    var candidate: Array = current.duplicate()
    if source >= 0:
        if source >= current.size() or current[source] != idx:
            return []
        candidate[source] = current[slot]
    candidate[slot] = idx
    return candidate

func can_place(slot: int, data: Variant, category: String = "attack") -> bool:
    var candidate: Array = _candidate(slot, data, category)
    if candidate.is_empty():
        return false
    if not _owned_array(candidate):
        return false
    if category == "attack":
        return _valid(candidate, format_size)
    return VALIDATOR.category_valid(candidate, category)

func place(slot: int, data: Dictionary, category: String = "attack") -> void:
    if not can_place(slot, data, category):
        status.text = "Carta bloqueada: categoria, Unique, limite de copias ou Build Points."
        return
    if category == "attack":
        decks[format_size] = _candidate(slot, data, category)
    else:
        extra[format_size][category] = _candidate(slot, data, category)
    selected = -1
    _refresh.call_deferred()

func _clear() -> void:
    decks[format_size].fill(-1)
    for category in CATEGORIES:
        extra[format_size][category].fill(-1)
    selected = -1
    _refresh()

func _refresh_picker() -> void:
    deck_picker.clear()
    deck_picker.add_item("Selecionar deck salvo")
    deck_picker.select(0)
    var names: Array = library.get(format_size, {}).keys()
    names.sort()
    for entry in names:
        var record: Dictionary = library[format_size][entry]
        if not _owned_array(record.get("attacks", [])) or not _owned_array(record.get("locations", [])):
            continue
        var allowed := true
        for group in record.get("categories", {}).values():
            if not _owned_array(group):
                allowed = false
        if not allowed:
            continue
        deck_picker.add_item(str(entry))
        if str(entry) == editing_name:
            deck_picker.select(deck_picker.item_count - 1)

func _load_named(index: int) -> void:
    if index == 0:
        return
    var name_key: String = deck_picker.get_item_text(index)
    var record: Dictionary = library[format_size][name_key]
    decks[format_size] = record["attacks"].duplicate(true)
    extra[format_size] = record["categories"].duplicate(true)
    extra[format_size]["location"] = record.get("locations", []).duplicate(true)
    _ensure_extra(format_size)
    _sanitize_owned()
    editing_name = name_key
    deck_name.text = name_key
    selected = -1
    _refresh()

func _new_named() -> void:
    editing_name = ""
    deck_name.clear()
    _refresh_picker()
    _clear()
    deck_name.grab_focus()

func _persist_library(candidate: Dictionary) -> bool:
    LIB.store_decks(candidate)
    library = candidate
    return true

func _save() -> void:
    if collection_error != OK or not _owned_array(decks[format_size]):
        status.text = "Coleção indisponível ou cartas não adquiridas."
        return
    for kind in CATEGORIES:
        if not _owned_array(extra[format_size][kind]):
            status.text = "Deck contém cartas não adquiridas."
            return
    var name_key: String = deck_name.text.strip_edges()
    if name_key.is_empty():
        status.text = "Digite um nome para salvar o deck."
        deck_name.grab_focus()
        return
    var candidate: Dictionary = library.duplicate(true)
    if not candidate.has(format_size):
        candidate[format_size] = {}
    if candidate[format_size].has(name_key) and name_key != editing_name:
        status.text = "Nome ja utilizado. Selecione o deck salvo para edita-lo ou escolha outro nome."
        return
    # A different name creates a separate copy, preserving the original.
    var categories: Dictionary = extra[format_size].duplicate(true)
    var locations: Array = categories["location"]
    categories.erase("location")
    candidate[format_size][name_key] = {
        "name": name_key,
        "format": format_size,
        "attacks": decks[format_size].duplicate(true),
        "categories": categories,
        "locations": locations
    }
    if _persist_library(candidate):
        editing_name = name_key
        deck_name.text = name_key
        _refresh_picker()
        var issues := VALIDATOR.errors(candidate[format_size][name_key])
        status.text = "Deck salvo e validado." if issues.is_empty() else "Rascunho salvo: " + "; ".join(issues)

func _ask_delete() -> void:
    if editing_name.is_empty():
        status.text = "Selecione um deck salvo para excluir."
        return
    delete_dialog.dialog_text = "Excluir o deck '%s'?" % editing_name
    delete_dialog.popup_centered()

func _delete_named() -> void:
    if editing_name.is_empty():
        return
    var candidate: Dictionary = library.duplicate(true)
    candidate[format_size].erase(editing_name)
    if _persist_library(candidate):
        _new_named()
        status.text = "Deck excluido."

func _return_from_builder() -> void:
    if embedded:
        return_requested.emit()
    else:
        get_tree().change_scene_to_file("res://ui/menus/main_menu.tscn")

func _card_name(id: int) -> String:
    if COSTS.has(id):
        return ATTACK_DB.card_name(id)
    if id in VALIDATOR.LOCATIONS:
        return str(LOCATION_DB.card_spec(id).name)
    return NAMES[id] if id >= 0 and id < NAMES.size() else str(id)

func _add_filter(parent: Control, choices: Array, property: String) -> void:
    var picker := OptionButton.new()
    for choice in choices:
        picker.add_item(str(choice))
    picker.item_selected.connect(func(index: int):
        set(property, "" if index == 0 else picker.get_item_text(index))
        _filter_catalog(active_filter))
    parent.add_child(picker)

func _matches(id: int) -> bool:
    var query := search_text.strip_edges().to_lower()
    if not query.is_empty() and not _card_name(id).to_lower().contains(query):
        return false
    var kind := _category(id)
    var meta: Dictionary = {}
    if kind == "creature":
        meta = VALIDATOR.CREATURE.profile(VALIDATOR.CREATURE.CARD_IDS[id])
    elif kind == "mugic":
        meta = VALIDATOR.MUGIC.get_card(VALIDATOR.MUGIC.from_card_id(id))
    elif kind == "attack":
        meta = ATTACK_DB.CARDS[id].get("damage", {})
    if not tribe_filter.is_empty() and str(meta.get("tribe", "")) != tribe_filter:
        return false
    if not element_filter.is_empty() and not (element_filter in meta.get("elements", [])):
        return false
    if not bp_filter.is_empty() and (not COSTS.has(id) or int(COSTS[id]) != int(bp_filter)):
        return false
    if not stat_filter.is_empty() and (not meta.has(stat_filter) or int(meta[stat_filter]) < stat_min):
        return false
    return true

func _owned_array(cards: Array) -> bool:
    for id in cards:
        if id != -1 and cards.count(id) > int(owned.get(id, 0)):
            return false
    return true

func _sanitize_owned() -> void:
    var groups: Array = [decks[format_size]]
    for kind in CATEGORIES:
        groups.append(extra[format_size][kind])
    for group in groups:
        var seen: Dictionary = {}
        for i in range(group.size()):
            var id := int(group[i])
            if id == -1:
                continue
            seen[id] = int(seen.get(id, 0)) + 1
            if seen[id] > int(owned.get(id, 0)):
                group[i] = -1

func _refresh_catalog_selection() -> void:
    for child in catalog.get_children():
        var card := child as CardSlot
        if card != null:
            card.self_modulate = Color(0.65, 1.0, 0.8) if selected == card.card_index else Color.WHITE
