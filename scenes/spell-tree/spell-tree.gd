extends Control
class_name SpellTreeView

const SUBJECT_NODE_SCENE := preload("res://scenes/spell-tree/subject-node.tscn")

@export var course_data: CourseData
@export var reduced_motion := false
@export_range(0.0, 0.5, 0.01) var animation_duration := 0.18

@onready var container = %SpellPath
@onready var map_viewport: SpellMapViewport = %MapViewport
@onready var inspector: SubjectPanel = %SubjectPanel
@onready var field_label: Label = %FieldLabel
@onready var zoom_out_button: Button = %ZoomOut
@onready var zoom_in_button: Button = %ZoomIn
@onready var fit_button: Button = %FitButton
@onready var reset_button: Button = %ResetButton
@onready var exit_button: Button = %ExitButton

var selected_subject: subjectData
var _layout: Dictionary = {}

func _ready() -> void:
	add_to_group("spell_tree_view")
	inspector.reduced_motion = reduced_motion
	inspector.animation_duration = animation_duration
	map_viewport.reduced_motion = reduced_motion
	map_viewport.zoom_duration = animation_duration
	inspector.enrollment_completed.connect(_on_enrollment_completed)
	Player_Global_Data.progression_changed.connect(_refresh_lock_states)
	zoom_out_button.pressed.connect(func(): map_viewport.animate_zoom_at(map_viewport.size * 0.5, map_viewport.content.scale.x - map_viewport.zoom_step))
	zoom_in_button.pressed.connect(func(): map_viewport.animate_zoom_at(map_viewport.size * 0.5, map_viewport.content.scale.x + map_viewport.zoom_step))
	fit_button.pressed.connect(map_viewport.fit_to_tree)
	reset_button.pressed.connect(map_viewport.reset_view)
	exit_button.pressed.connect(_on_button_pressed)
	if course_data != null:
		field_label.text = course_data.course_name if not course_data.course_name.is_empty() else "Academic Knowledge Map"
		build_spell_field()

func _exit_tree() -> void:
	if Player_Global_Data.progression_changed.is_connected(_refresh_lock_states): Player_Global_Data.progression_changed.disconnect(_refresh_lock_states)

func get_subject_cost(data: subjectData) -> int:
	return Player_Global_Data.get_subject_cost(data)

func can_afford_subject(data: subjectData) -> bool:
	return Player_Global_Data.player_exp >= get_subject_cost(data)

func build_spell_field() -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
	container.nodes_map.clear()
	if course_data == null: return
	_layout = SpellTreeLayout.arrange(course_data.subjects)
	container.custom_minimum_size = _layout.size
	container.size = _layout.size
	for data in course_data.subjects:
		if data == null or not _layout.positions.has(data.subject_id): continue
		var node: SubjectNode = SUBJECT_NODE_SCENE.instantiate()
		node.animation_duration = animation_duration
		node.reduced_motion = reduced_motion
		container.add_child(node)
		node.position = _layout.positions[data.subject_id]
		node.size = SpellTreeLayout.NODE_SIZE
		node.setup(data, get_subject_cost(data))
		node.selected.connect(_on_subject_selected)
		container.nodes_map[data.subject_id] = node
	_refresh_lock_states()
	if selected_subject != null and container.nodes_map.has(selected_subject.subject_id):
		_on_subject_selected(selected_subject)
	elif not course_data.subjects.is_empty() and course_data.subjects[0] != null:
		_on_subject_selected(course_data.subjects[0])
	container.queue_redraw()
	await get_tree().process_frame
	if is_instance_valid(map_viewport): map_viewport.fit_to_tree()

func _subject_state(data: subjectData) -> SubjectNode.State:
	if Player_Global_Data.has_completed_subject(data.subject_id): return SubjectNode.State.COMPLETED
	if course_data == null or not AcademicValidator.validate_course(course_data).is_empty(): return SubjectNode.State.LOCKED
	for id in course_data.prerequisites:
		if not Player_Global_Data.has_completed_subject(id): return SubjectNode.State.LOCKED
	for id in data.prerequisites:
		if not Player_Global_Data.has_completed_subject(id): return SubjectNode.State.LOCKED
	for field_id in data.comprehension_requirements:
		if Player_Global_Data.academic_comprehension.get(field_id, 0) < data.comprehension_requirements[field_id]: return SubjectNode.State.LOCKED
	if not can_afford_subject(data): return SubjectNode.State.UNAFFORDABLE
	return SubjectNode.State.AVAILABLE if Player_Global_Data.can_purchase_subject(data, course_data) else SubjectNode.State.LOCKED

func _refresh_lock_states() -> void:
	if not is_instance_valid(container): return
	for id in container.nodes_map:
		var node: SubjectNode = container.nodes_map[id]
		if is_instance_valid(node): node.set_state(_subject_state(node.subject_data), selected_subject != null and selected_subject.subject_id == id)
	container.queue_redraw()

func _on_subject_selected(subject: subjectData) -> void:
	if subject == null: return
	if selected_subject == subject and inspector.subject_data == subject: return
	selected_subject = subject
	container.selected_id = subject.subject_id
	_refresh_lock_states()
	inspector.set_subject(subject, course_data)
	container.queue_redraw()

func _on_enrollment_completed(_subject: subjectData) -> void:
	_refresh_lock_states()
	inspector.refresh_ui()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or event.is_echo() or container.nodes_map.is_empty(): return
	var direction := Vector2.ZERO
	if event.is_action_pressed("ui_left"): direction = Vector2.LEFT
	elif event.is_action_pressed("ui_right"): direction = Vector2.RIGHT
	elif event.is_action_pressed("ui_up"): direction = Vector2.UP
	elif event.is_action_pressed("ui_down"): direction = Vector2.DOWN
	if direction == Vector2.ZERO: return
	var owner := get_viewport().gui_get_focus_owner()
	if owner != null and not (owner is SubjectNode) and not container.is_ancestor_of(owner): return
	var current: SubjectNode = owner if owner is SubjectNode else container.nodes_map.values()[0]
	var best: SubjectNode
	var best_score := INF
	var origin := current.position + current.size * 0.5
	for candidate in container.nodes_map.values():
		if candidate == current: continue
		var offset: Vector2 = candidate.position + candidate.size * 0.5 - origin
		var forward := offset.dot(direction)
		if forward <= 0: continue
		var sideways := absf(offset.cross(direction))
		var score := forward + sideways * 2.2
		if score < best_score:
			best_score = score
			best = candidate
	if best != null:
		best.grab_focus()
		_on_subject_selected(best.subject_data)
		get_viewport().set_input_as_handled()

func _on_button_pressed() -> void:
	var previous := Player_Manager.previous_scene_path
	if previous.is_empty():
		push_warning("Spell tree has no previous scene to return to")
		return
	SceneManager.change_scene(previous)
