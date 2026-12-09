extends SceneTree
const C = preload("res://core/collection/collection_manager.gd")
const I = preload("res://core/collection/inventory_manager.gd")
const S = preload("res://core/collection/profile_store.gd")
var failures := 0
func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
func _initialize() -> void:
	var p := "v181_test_" + str(Time.get_ticks_usec()) + "_" + str(randi())
	check(C.quantity(p, 11) == 0, "empty profile")
	check(C.is_official(0) and C.is_official(11) and C.is_official(14) and C.is_official(13) and C.is_official(15), "official categories")
	check(C.grant_reward(p, {11: 1, 0: 2}, {"test_pack": 1}, "test:1") == OK, "grant")
	check(C.grant_cards(p, {11: 1}, "test:1") == ERR_ALREADY_EXISTS, "duplicate")
	check(C.grant_cards(p, {999999: 1}, "test:2") == ERR_INVALID_PARAMETER, "unknown card")
	check(C.grant_cards(p, {11: -1}, "test:3") == ERR_INVALID_PARAMETER, "negative")
	check(C.grant_cards(p, {11: 1}, "test:4") == OK, "second copy")
	check(C.quantity(p, 11) == 2 and C.quantity(p, 0) == 2 and I.quantity(p, "test_pack") == 1, "persisted quantities")
	check(C.quantity(p + "_other", 11) == 0, "profile isolation")
	for suffix in ["", ".bak", ".tmp"]:
		var path := S.profile_path(p) + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("V1.8.1 failures: ", failures)
	quit(0 if failures == 0 else 1)
