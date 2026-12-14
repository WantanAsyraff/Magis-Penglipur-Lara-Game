extends PanelContainer
class_name SpellCard

signal expansion_requested(card: SpellCard)

@export var animation_duration := 0.2
@export var reduced_motion := false
var spell_data: SpellData
var expanded := false
var _tween: Tween

@onready var header: Button = %Header
@onready var icon: TextureRect = %SpellIcon
@onready var fallback: Label = %IconFallback
@onready var name_label: Label = %SpellName
@onready var category_label: Label = %Category
@onready var arrow: Label = %Arrow
@onready var details: Control = %Details
@onready var content: VBoxContainer = %DetailContent
@onready var flavour: Label = %Flavour
@onready var theory: Label = %Theory
@onready var incantation_label: Label = %Incantation
@onready var stats: VBoxContainer = %Stats
@onready var classification_rows: VBoxContainer = %Classification

func _ready() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("182536")
	box.border_color = Color("475b6e")
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(6)
	add_theme_stylebox_override("panel", box)
	header.focus_mode = Control.FOCUS_ALL
	header.pressed.connect(func(): expansion_requested.emit(self))
	details.visible = false
	details.custom_minimum_size.y = 0

func setup(spell: SpellData) -> void:
	spell_data = spell
	if not is_node_ready(): await ready
	icon.texture = spell.spell_icon if spell else null
	icon.visible = icon.texture != null
	fallback.visible = not icon.visible
	name_label.text = spell.spell_name if spell and not spell.spell_name.is_empty() else (spell.spell_id if spell else "Unknown spell")
	category_label.text = SpellCardDetails.category(spell)
	flavour.text = spell.spell_flavour_text if spell and not spell.spell_flavour_text.is_empty() else "No description authored."
	theory.text = spell.theory_desc if spell and not spell.theory_desc.is_empty() else "No theory notes authored."
	incantation_label.text = SpellCardDetails.incantation(spell)
	for child in stats.get_children(): child.queue_free()
	for child in classification_rows.get_children(): child.queue_free()
	for row in SpellCardDetails.statistics(spell): stats.add_child(_row(row))
	for row in SpellCardDetails.classification(spell): classification_rows.add_child(_row(row))
	set_expanded(false, false)

func set_expanded(value: bool, animate: bool = true) -> void:
	if _tween and _tween.is_running(): _tween.kill()
	expanded = value
	arrow.text = "⌄" if expanded else "›"
	header.tooltip_text = ("Collapse " if expanded else "Expand ") + name_label.text
	if not is_node_ready(): return
	if expanded:
		details.visible = true
		await get_tree().process_frame
		if not is_instance_valid(self) or not expanded: return
		var target := content.get_combined_minimum_size().y + 8.0
		if reduced_motion or not animate:
			details.custom_minimum_size.y = target
			details.modulate.a = 1.0
		else:
			_tween = create_tween().set_parallel(true)
			_tween.tween_property(details, "custom_minimum_size:y", target, animation_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_tween.tween_property(details, "modulate:a", 1.0, animation_duration)
	else:
		if reduced_motion or not animate:
			details.custom_minimum_size.y = 0
			details.visible = false
		else:
			_tween = create_tween().set_parallel(true)
			_tween.tween_property(details, "custom_minimum_size:y", 0.0, animation_duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			_tween.tween_property(details, "modulate:a", 0.0, animation_duration)
			_tween.finished.connect(func(): if is_instance_valid(details) and not expanded: details.visible = false)

func _row(data: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key := Label.new()
	key.text = String(data.label)
	key.custom_minimum_size.x = 112
	key.add_theme_color_override("font_color", Color("9fb9c7"))
	row.add_child(key)
	var value := Label.new()
	value.text = String(data.value)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.add_theme_color_override("font_color", Color("eee9df"))
	row.add_child(value)
	return row
