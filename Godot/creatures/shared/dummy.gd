class_name Dummy
extends Node2D

const FLOATING_DAMAGE = preload("res://combat/shared/floating_damage.gd")
## Dummy de treino: leva dano de soco e magias, mostra a vida acima da cabeça e números de dano.
## Se o jogador (grupo "player") chegar perto demais, o dummy bate nele.
## Ao zerar a vida ele cai e se levanta de novo, com a vida cheia, depois de alguns segundos.
## Uso: var d := Dummy.new(); d.position = pé_do_dummy; add_child(d)

signal damaged(amount: float)
signal died

const SPRITE_PATH := "res://creatures/shared/dummy.png"  # 26x23 em pixel nativo (tirado do gif)
const SPRITE_SCALE := 4.0
const SPRITE_HEIGHT := 23.0 * SPRITE_SCALE

const CONTACT_RADIUS := 48.0   # chegou mais perto que isso, leva dano
const CONTACT_DAMAGE := 8.0
const CONTACT_COOLDOWN := 0.8  # tempo entre uma pancada e a próxima
const RESPAWN_TIME := 2.5

var max_hp := 500.0
var hp := 500.0

var _sprite: Sprite2D
var _dead := false
var _contact_cd := 0.0


func _ready() -> void:
	add_to_group("enemies")
	hp = max_hp
	_sprite = Sprite2D.new()
	_sprite.texture = load(SPRITE_PATH)
	if _sprite.texture == null:
		push_error("Não achei %s. Coloque o arquivo na raiz do projeto (res://)." % SPRITE_PATH)
	_sprite.scale = Vector2.ONE * SPRITE_SCALE
	_sprite.offset = Vector2(0.0, -11.5)  # base do sprite (pé do poste) fica na posição do nó
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_contact_cd = maxf(0.0, _contact_cd - delta)
	if _dead or _contact_cd > 0.0:
		return
	for p in get_tree().get_nodes_in_group("player"):
		if p is Node2D and (p as Node2D).global_position.distance_to(global_position) < CONTACT_RADIUS:
			if p.has_method("take_damage"):
				p.call("take_damage", CONTACT_DAMAGE, global_position)
				_contact_cd = CONTACT_COOLDOWN
				_flash(Color(3.0, 1.2, 1.2))  # avisa que bateu


## Chamado pelo soco e pelas magias do jogador.
func take_damage(amount: float) -> void:
	if _dead:
		return
	var previous_hp := hp
	hp = maxf(0.0, hp - amount)
	if hp < 0.0000001:
		hp = 0.0
	damaged.emit(amount)
	_flash(Color(1.0, 0.18, 0.18))
	_shake()
	FLOATING_DAMAGE.show_damage(self, previous_hp - hp, Vector2(0, -SPRITE_HEIGHT - 38.0))
	queue_redraw()
	if hp <= 0.0:
		_die()


func _die() -> void:
	_dead = true
	died.emit()
	var tw := create_tween()
	tw.tween_property(_sprite, "rotation", 1.4, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_sprite, "modulate:a", 0.45, 0.35)
	await get_tree().create_timer(RESPAWN_TIME).timeout
	hp = max_hp
	_dead = false
	_sprite.rotation = 0.0
	_sprite.modulate = Color.WHITE
	_flash(Color(2.0, 2.0, 3.0))
	queue_redraw()


func _flash(color: Color) -> void:
	_sprite.modulate = color
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.15)


func _shake() -> void:
	var tw := create_tween()
	tw.tween_property(_sprite, "position:x", 5.0, 0.03)
	tw.tween_property(_sprite, "position:x", -5.0, 0.05)
	tw.tween_property(_sprite, "position:x", 0.0, 0.04)


func _draw() -> void:
	# sombra e anel da área em que o dummy bate
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 34.0, Color(0, 0, 0, 0.3))
	draw_arc(Vector2.ZERO, CONTACT_RADIUS, 0.0, TAU, 48, Color(1.0, 0.25, 0.2, 0.4), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# barra de vida
	var w := 76.0
	var h := 9.0
	var top := -SPRITE_HEIGHT - 20.0
	var r := Rect2(-w / 2.0, top, w, h)
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(r.grow(2.0), Color(0.05, 0.04, 0.03))
	draw_rect(r, Color(0.25, 0.05, 0.05))
	draw_rect(Rect2(r.position, Vector2(w * ratio, h)), Color(1.0 - ratio * 0.7, 0.25 + ratio * 0.6, 0.2))
	draw_rect(r.grow(2.0), Color(0.88, 0.68, 0.22), false, 1.5)
	var font := ThemeDB.fallback_font
	var text := "%d / %d" % [roundi(hp), roundi(max_hp)]
	var p := Vector2(-w / 2.0, top - 5.0)
	draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_CENTER, w, 12, 4, Color.BLACK)
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color.WHITE)
