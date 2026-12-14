class_name NavigationApp
extends Control

signal back_pressed

@export var artwork: Texture2D
const INK := Color("4d2429")

@onready var route: RoutePanel = $RoutePanel
var back_button: Button
var previous_button: Button
var next_button: Button
var travel_button: Button
var location_label: Label
var destination_label: Label
var description_label: Label

func _ready() -> void:
	theme = preload("res://assets/styles/inventory-theme.tres")
	var canvas := SketchCanvas.mount(self, artwork)
	back_button = _button(canvas, "Back button", tr("Back"), Rect2(1705, 56, 168, 155), back_pressed.emit)
	previous_button = _button(canvas, "Previous", "‹", Rect2(526, 861, 84, 84), route._on_prev_button_pressed)
	previous_button.accessibility_name = tr("Previous destination")
	next_button = _button(canvas, "Next", "›", Rect2(1040, 861, 80, 84), route._on_next_button_pressed)
	next_button.accessibility_name = tr("Next destination")
	travel_button = _button(canvas, "Travel", tr("Head off"), Rect2(1603, 792, 267, 154), route._on_button_pressed)
	location_label = _label(canvas, Rect2(610, 861, 430, 84), 30)
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	destination_label = _label(canvas, Rect2(1295, 302, 537, 110), 40)
	description_label = _label(canvas, Rect2(1320, 437, 478, 248), 30)
	route.destination_changed.connect(_show_destination)
	_show_destination(route.selected_destination())
	focus_entry()

func _button(canvas: Control, node_name: String, caption: String, bounds: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.add_theme_font_size_override("font_size", 36)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	SketchCanvas.place(canvas, button, bounds)
	return button

func _label(canvas: Control, bounds: Rect2, font_size: int) -> Label:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", SketchCanvas.paper(Color.WHITE))
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = 5
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	SketchCanvas.place(canvas, panel, bounds)
	return label

func _show_destination(destination: SceneData) -> void:
	var heading := destination.scene_name if destination else tr("No destinations")
	location_label.text = heading
	destination_label.text = heading
	description_label.text = destination.description if destination and not destination.description.is_empty() else tr("No location description.")
	previous_button.disabled = route.destinations.size() < 2
	next_button.disabled = previous_button.disabled
	travel_button.disabled = destination == null or destination.scene == null

func focus_entry() -> void:
	if is_instance_valid(back_button):
		back_button.grab_focus()
