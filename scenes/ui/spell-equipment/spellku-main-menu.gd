class_name SpellKuMainMenu extends Control


@export var equip_background: Texture2D
@export var archive_background: Texture2D

@onready var layout: Control = $Layout
@onready var background: TextureRect = $Layout/Background
@onready var idle_background := background.texture
@onready var equip_button: Button = $Layout/EquipSpellButton
@onready var archive_button: Button = $Layout/SpellArchiveButton
@onready var back_button: Button = $Layout/BackButton

var hovered_button: Button

func _ready() -> void:
	resized.connect(_fit_layout)
	_fit_layout()
	for button in [equip_button, archive_button, back_button]:
		button.mouse_entered.connect(_on_button_hovered.bind(button))
		button.mouse_exited.connect(_on_button_unhovered.bind(button))
		button.focus_entered.connect(_update_background)
		button.focus_exited.connect(_update_background)

func _fit_layout() -> void:
	var factor := minf(size.x / layout.size.x, size.y / layout.size.y)
	layout.scale = Vector2.ONE * factor
	layout.position = (size - layout.size * factor) * 0.5

func _on_button_hovered(button: Button) -> void:
	hovered_button = button
	_update_background()

func _on_button_unhovered(button: Button) -> void:
	if hovered_button == button:
		hovered_button = null
		_update_background()

func _update_background() -> void:
	var active := hovered_button if hovered_button else get_viewport().gui_get_focus_owner()
	if active == equip_button:
		background.texture = equip_background
	elif active == archive_button:
		background.texture = archive_background
	else:
		background.texture = idle_background

func _on_equip_spell_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/spell-equipment/spell-equipment.tscn")

func _on_spell_archive_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/spell-equipment/spell-archives-menu.tscn")

func _on_back_button_pressed() -> void:
	if Player_Global_Data.previous_scene == "":
		push_error("BackButton: No previous scene stored.")
		return
	Player_Manager.last_player_position = Player_Global_Data.previous_position
	SceneManager.change_scene(Player_Global_Data.previous_scene)
	Player_Global_Data.p_moveable = true
