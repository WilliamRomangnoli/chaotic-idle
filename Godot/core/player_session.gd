extends Node
## Dados temporários da sessão local. Não é autenticação de conta.
var player_name: String = "Player"
var selected_creature := "MAXXOR"
var has_entered_name: bool = false

var _touch_cached := -1

func is_touch_device() -> bool:
	if _touch_cached >= 0:
		return _touch_cached == 1
	_touch_cached = 1 if _detect_touch() else 0
	return _touch_cached == 1

func _detect_touch() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || matchMedia('(any-pointer: coarse)').matches"))
	return OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

var selected_deck: Dictionary = {}

var matchmaking_mode: String = "public"
var private_code: String = ""

var training_bot := false

var training_bot_difficulty := 1
