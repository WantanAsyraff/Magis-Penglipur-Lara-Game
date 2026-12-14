class_name SubjectPanel extends PanelContainer

signal enrollment_completed(subject: subjectData)
const SPELL_CARD_SCENE := preload("res://scenes/spell-tree/spell-card.tscn")

@export var animation_duration := 0.18
@export var reduced_motion := false
var subject_data: subjectData
var course_data: CourseData
var xp_cost := 0
var cards: Array[SpellCard] = []

@onready var icon: TextureRect = %SubjectIcon
@onready var icon_fallback: Label = %IconFallback
@onready var name_label: Label = %SubjectName
@onready var id_label: Label = %SubjectId
@onready var rank_label: Label = %Rank
@onready var status_label: Label = %Status
@onready var field_label: Label = %Field
@onready var foundation_label: Label = %Foundation
@onready var notes_label: Label = %Notes
@onready var spell_list: VBoxContainer = %SpellList
@onready var prerequisites_label: Label = %Prerequisites
@onready var comprehension_label: Label = %Comprehension
@onready var cost_label: Label = %Cost
@onready var reason_label: Label = %Reason
@onready var enroll_button: Button = %EnrollButton
@onready var scroll: ScrollContainer = %InspectorScroll

func _ready() -> void:
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color("172536")
	surface.border_color = Color("b39663")
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(12)
	surface.set_content_margin_all(14)
	add_theme_stylebox_override("panel", surface)
	enroll_button.pressed.connect(_on_enroll_pressed)
	if not Player_Global_Data.progression_changed.is_connected(refresh_ui): Player_Global_Data.progression_changed.connect(refresh_ui)
	refresh_ui()

func _exit_tree() -> void:
	if Player_Global_Data.progression_changed.is_connected(refresh_ui): Player_Global_Data.progression_changed.disconnect(refresh_ui)

func set_subject(data: subjectData, course: CourseData) -> void:
	subject_data = data
	course_data = course
	if not is_node_ready(): await ready
	for child in spell_list.get_children(): child.queue_free()
	cards.clear()
	if subject_data != null:
		for spell in subject_data.contained_spells:
			var card: SpellCard = SPELL_CARD_SCENE.instantiate()
			card.animation_duration = animation_duration
			card.reduced_motion = reduced_motion
			spell_list.add_child(card)
			card.setup(spell)
			card.expansion_requested.connect(_on_card_requested)
			cards.append(card)
	else:
		var empty := Label.new()
		empty.text = "Select a subject on the map."
		spell_list.add_child(empty)
	if subject_data != null and subject_data.contained_spells.is_empty():
		var empty := Label.new()
		empty.text = "No spells authored for this subject."
		spell_list.add_child(empty)
	refresh_ui()
	scroll.scroll_vertical = 0
	if not reduced_motion:
		modulate.a = 0.72
		create_tween().tween_property(self, "modulate:a", 1.0, animation_duration)

func refresh_ui() -> void:
	if not is_node_ready(): return
	if subject_data == null:
		name_label.text = "Select a subject"
		id_label.text = "ACADEMIC KNOWLEDGE MAP"
		rank_label.text = ""
		status_label.text = ""
		field_label.text = "Choose any subject, including locked ones, to inspect its curriculum."
		foundation_label.text = ""
		notes_label.text = ""
		prerequisites_label.text = ""
		comprehension_label.text = ""
		cost_label.text = ""
		reason_label.text = ""
		enroll_button.visible = false
		icon.visible = false
		icon_fallback.visible = true
		return
	xp_cost = Player_Global_Data.get_subject_cost(subject_data)
	icon.texture = subject_data.subject_icon
	icon.visible = icon.texture != null
	icon_fallback.visible = not icon.visible
	name_label.text = subject_data.subject_name if not subject_data.subject_name.is_empty() else subject_data.subject_id
	id_label.text = subject_data.subject_id
	rank_label.text = "%s · %s" % [subject_data.magis_archetype, subject_data.magis_comprehension]
	field_label.text = _fallback(subject_data.field_of_study, "No field description authored.")
	foundation_label.text = _fallback(subject_data.theoretical_foundation, "No theoretical foundation authored.")
	notes_label.text = _fallback(subject_data.casters_notes, "No caster notes authored.")
	var missing: Array[String] = []
	var all_required: Array[String] = []
	for id in subject_data.prerequisites:
		all_required.append(id)
		if not Player_Global_Data.has_completed_subject(id): missing.append(id)
	if course_data != null:
		for id in course_data.prerequisites:
			if not id in all_required: all_required.append(id)
			if not Player_Global_Data.has_completed_subject(id) and not id in missing: missing.append(id)
	prerequisites_label.text = "Prerequisites: " + (", ".join(all_required) if not all_required.is_empty() else "None")
	var academic: Array[String] = []
	var academic_missing: Array[String] = []
	for field_id in subject_data.comprehension_requirements:
		var required: int = subject_data.comprehension_requirements[field_id]
		var available: int = Player_Global_Data.academic_comprehension.get(field_id, 0)
		academic.append("%s: %d / %d" % [field_id, available, required])
		if available < required: academic_missing.append(String(field_id))
	comprehension_label.text = "Academic comprehension: " + (" · ".join(academic) if not academic.is_empty() else "No additional requirement")
	cost_label.text = "Cost: %d XP    Available: %d XP" % [xp_cost, int(Player_Global_Data.player_exp)]
	var completed := Player_Global_Data.has_completed_subject(subject_data.subject_id)
	var eligible := Player_Global_Data.can_purchase_subject(subject_data, course_data)
	if completed:
		status_label.text = "COMPLETED"
		reason_label.text = "This subject is already completed. Its spells remain available to inspect."
	elif not missing.is_empty():
		status_label.text = "LOCKED"
		reason_label.text = "Complete first: " + ", ".join(missing)
	elif not academic_missing.is_empty():
		status_label.text = "LOCKED"
		reason_label.text = "Raise comprehension in: " + ", ".join(academic_missing)
	elif Player_Global_Data.player_exp < xp_cost:
		status_label.text = "NEED XP"
		reason_label.text = "Insufficient XP for enrollment."
	elif eligible:
		status_label.text = "AVAILABLE"
		reason_label.text = "Requirements met. Enrollment is available."
	else:
		status_label.text = "LOCKED"
		reason_label.text = "Course registration or Resource validation prevents enrollment."
	enroll_button.visible = true
	enroll_button.disabled = not eligible
	enroll_button.text = "Completed" if completed else ("Enroll · %d XP" % xp_cost if eligible else "Enrollment unavailable")

func _on_card_requested(card: SpellCard) -> void:
	var expand := not card.expanded
	for other in cards:
		if other != card and other.expanded: other.set_expanded(false)
	card.set_expanded(expand)

func _on_enroll_pressed() -> void:
	if subject_data == null or not Player_Global_Data.purchase_subject(subject_data, course_data):
		refresh_ui()
		return
	refresh_ui()
	enrollment_completed.emit(subject_data)

func _fallback(value: String, empty_text: String) -> String:
	return value if not value.strip_edges().is_empty() else empty_text
