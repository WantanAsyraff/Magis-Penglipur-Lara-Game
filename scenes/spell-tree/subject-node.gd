extends Button
class_name SubjectNode

signal selected(subject: subjectData)
enum State { COMPLETED, AVAILABLE, UNAFFORDABLE, LOCKED }

@export var animation_duration := 0.16
@export var reduced_motion := false
var subject_data: subjectData
var state := State.LOCKED
var is_selected := false
var _tween: Tween

@onready var icon_rect: TextureRect = %SubjectIcon
@onready var fallback: Label = %IconFallback
@onready var title_label: Label = %SubjectTitle
@onready var meta_label: Label = %SubjectMeta
@onready var status_label: Label = %SubjectStatus

func _ready() -> void:
	custom_minimum_size = SpellTreeLayout.NODE_SIZE
	focus_mode = Control.FOCUS_ALL
	pressed.connect(func(): if subject_data: selected.emit(subject_data))
	focus_entered.connect(func():
		_animate_focus(true)
		if subject_data: selected.emit(subject_data))
	focus_exited.connect(func(): _animate_focus(false))
	mouse_entered.connect(func(): _animate_focus(true))
	mouse_exited.connect(func(): if not has_focus(): _animate_focus(false))
	_apply_style()

func setup(data: subjectData, cost: int = 0) -> void:
	subject_data = data
	if not is_node_ready(): await ready
	icon_rect.texture = data.subject_icon
	icon_rect.visible = data.subject_icon != null
	fallback.visible = not icon_rect.visible
	title_label.text = data.subject_name if not data.subject_name.is_empty() else data.subject_id
	meta_label.text = "%s  ·  %d XP" % [data.magis_comprehension, cost]
	tooltip_text = "%s\n%s" % [data.subject_name, data.subject_id]
	_apply_style()

func set_state(value: State, selected_now: bool = false) -> void:
	var was_completed := state == State.COMPLETED
	state = value
	is_selected = selected_now
	_apply_style()
	if not was_completed and state == State.COMPLETED and is_node_ready() and not reduced_motion:
		modulate.a = 0.55
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 1.0, animation_duration * 2.0)

func _apply_style() -> void:
	if not is_node_ready(): return
	var border := Color("57657c")
	var text_color := Color("dce6ef")
	var surface := Color("162335")
	var label := "LOCKED"
	match state:
		State.COMPLETED:
			border = Color("d8ad63"); text_color = Color("f4e1b6"); surface = Color("302a28"); label = "COMPLETED"
		State.AVAILABLE:
			border = Color("6cc5c8"); text_color = Color("e8f8f9"); surface = Color("19313e"); label = "AVAILABLE"
		State.UNAFFORDABLE:
			border = Color("a78c69"); text_color = Color("e5d9c6"); surface = Color("302a2a"); label = "NEED XP"
	if is_selected: border = Color("72d7ef")
	var box := StyleBoxFlat.new()
	box.bg_color = surface
	box.border_color = border
	box.set_border_width_all(2 if is_selected else 1)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(8)
	for variant in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(variant, box)
	title_label.add_theme_color_override("font_color", text_color)
	meta_label.add_theme_color_override("font_color", Color("a6b8c8"))
	status_label.add_theme_color_override("font_color", border)
	status_label.text = label
	modulate.a = 0.75 if state == State.LOCKED and not is_selected else 1.0

func _animate_focus(active: bool) -> void:
	if _tween and _tween.is_running(): _tween.kill()
	if reduced_motion:
		scale = Vector2.ONE
		return
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * (1.035 if active else 1.0), animation_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
