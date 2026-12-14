extends Control
class_name SpellMapViewport

@export_range(0.1, 0.5, 0.01) var zoom_step := 0.12
@export_range(0.1, 1.0, 0.05) var minimum_zoom := 0.2
@export_range(1.0, 2.0, 0.05) var maximum_zoom := 1.5
@export_range(0.0, 0.5, 0.01) var zoom_duration := 0.12
@export var reduced_motion := false
var _panning := false
var _pan_button := MOUSE_BUTTON_MIDDLE
var _zoom_tween: Tween
@onready var content: Control = %SpellPath

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("101c2b"), true)
	var step := 36.0
	var color := Color("34465b", 0.24)
	for x in int(size.x / step) + 1: draw_line(Vector2(x * step, 0), Vector2(x * step, size.y), color, 1)
	for y in int(size.y / step) + 1: draw_line(Vector2(0, y * step), Vector2(size.x, y * step), color, 1)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			animate_zoom_at(event.position, content.scale.x + zoom_step)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			animate_zoom_at(event.position, content.scale.x - zoom_step)
			accept_event()
		elif event.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_LEFT]:
			_panning = event.pressed
			_pan_button = event.button_index
			if _panning: accept_event()

func _input(event: InputEvent) -> void:
	if not _panning: return
	if event is InputEventMouseButton and event.button_index == _pan_button and not event.pressed:
		_panning = false
		return
	if event is InputEventMouseMotion:
		var held := MOUSE_BUTTON_MASK_MIDDLE if _pan_button == MOUSE_BUTTON_MIDDLE else MOUSE_BUTTON_MASK_LEFT
		if event.button_mask & held:
			content.position += event.relative
			get_viewport().set_input_as_handled()
		else: _panning = false

func animate_zoom_at(point: Vector2, requested: float) -> void:
	if _zoom_tween and _zoom_tween.is_running(): _zoom_tween.kill()
	var target := clampf(requested, minimum_zoom, maximum_zoom)
	if reduced_motion or zoom_duration <= 0:
		zoom_at(point, target)
		return
	_zoom_tween = create_tween()
	_zoom_tween.tween_method(func(value: float): zoom_at(point, value), content.scale.x, target, zoom_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func zoom_at(point: Vector2, requested: float) -> void:
	var old_zoom := content.scale.x
	var new_zoom := clampf(requested, minimum_zoom, maximum_zoom)
	if is_equal_approx(old_zoom, new_zoom): return
	var graph_point := (point - content.position) / old_zoom
	content.scale = Vector2.ONE * new_zoom
	content.position = point - graph_point * new_zoom

func fit_to_tree() -> void:
	if content.custom_minimum_size.x <= 0 or size.x <= 0: return
	var bounds := content.custom_minimum_size
	var factor := minf((size.x - 32.0) / bounds.x, (size.y - 32.0) / bounds.y)
	var zoom := clampf(factor, 0.05, 1.0)
	content.scale = Vector2.ONE * zoom
	content.position = (size - bounds * zoom) * 0.5

func reset_view() -> void:
	content.scale = Vector2.ONE
	content.position = Vector2(24, maxf(24.0, (size.y - content.custom_minimum_size.y) * 0.5))
