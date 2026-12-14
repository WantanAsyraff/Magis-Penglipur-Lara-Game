class_name PlayerAnim
extends Node

@onready var playerAnim: AnimatedSprite2D = %PlayerSprite
@onready var _player: Player = get_parent() as Player

var _pending_casts: Array[String] = []
var _playing_cast := false
var _cast_idle: StringName
var _cast_faces_left := false

func _ready() -> void:
	_player.incantation_direction_accepted.connect(_queue_cast)
	playerAnim.animation_looped.connect(_on_animation_looped)

func _queue_cast(direction: String) -> void:
	_pending_casts.append(direction)

func _on_animation_looped() -> void:
	# Ping-pong emits at both ends. Frame zero finishes the return trip.
	if _playing_cast and playerAnim.frame == 0:
		_playing_cast = false

func _play_cast(direction: String) -> void:
	_playing_cast = true
	_cast_idle = &"idle"
	match direction:
		"left": playerAnim.flip_h = true
		"right": playerAnim.flip_h = false
		"up": _cast_idle = &"idle_up"
		"down": _cast_idle = &"idle_down"
	_cast_faces_left = playerAnim.flip_h
	playerAnim.stop()
	playerAnim.play(StringName("casting_" + direction))

func _process(_delta: float) -> void:
	if multiplayer.has_multiplayer_peer() and not _player.is_multiplayer_authority():
		return
	if _playing_cast:
		return
	if not _pending_casts.is_empty():
		_play_cast(_pending_casts.pop_front())
		return
	var dir := Input.get_axis("move_left", "move_right")
	var animation: StringName = &"idle"
	if not _player._in_casting_stance:
		if Input.is_action_pressed("block"):
			animation = &"block"
		elif Player_Global_Data.is_dashing:
			animation = &"dash"
		elif not _player.is_on_floor():
			animation = &"falling"
		elif not Player_Global_Data.combat_mode and _phone_is_open():
			animation = &"phone"
		elif absf(dir) > 0.1:
			animation = &"walk"

	if animation == &"idle" and not _cast_idle.is_empty():
		animation = _cast_idle
		playerAnim.flip_h = _cast_faces_left
	elif dir != 0:
		playerAnim.flip_h = dir < 0
	if playerAnim.animation != animation or not playerAnim.is_playing():
		playerAnim.play(animation)

func _phone_is_open() -> bool:
	for phone in get_tree().get_nodes_in_group("phone_ui"):
		if phone.phone_selected and phone.is_visible_in_tree():
			return true
	return false
