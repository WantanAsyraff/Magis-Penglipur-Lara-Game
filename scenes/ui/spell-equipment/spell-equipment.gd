extends Control

const SPELL_SLOT = preload("res://scenes/ui/spell-combat-ui/spell-slot.tscn")

@onready var layout: Control = $Layout
@onready var learned_spells: VBoxContainer = %LearnedSpells
@onready var category_filter: SpellCategoryFilter = %CategoryFilter
@onready var feedback: Label = %FeedbackLabel

var equipped_slots: Array[Button]
var _refresh_pending := false

func _ready() -> void:
	resized.connect(_fit_layout)
	_fit_layout()
	Player_Global_Data.spells_updated.connect(_schedule_refresh)
	category_filter.item_selected.connect(func(_index): _populate_both())
	equipped_slots.assign(%SpellEquipmentContainer.get_children())
	for index in equipped_slots.size():
		equipped_slots[index].pressed.connect(_on_equipped_slot_pressed.bind(index))
	_populate_both()

func _fit_layout() -> void:
	var factor := minf(size.x / layout.size.x, size.y / layout.size.y)
	layout.scale = Vector2.ONE * factor
	layout.position = (size - layout.size * factor) * 0.5

func _schedule_refresh() -> void:
	if _refresh_pending:
		return
	_refresh_pending = true
	_populate_both.call_deferred()

func _populate_both() -> void:
	_refresh_pending = false
	var focus := get_viewport().gui_get_focus_owner()
	var learned_focus := focus.get_index() if focus and focus.get_parent() == learned_spells else -1
	var equipped_focus := equipped_slots.find(focus as Button) if focus is Button else -1
	for child in learned_spells.get_children():
		learned_spells.remove_child(child)
		child.queue_free()
	for spell in Player_Global_Data.learned_spells:
		if not Player_Global_Data.is_spell_equipped(spell) and category_filter.matches(spell):
			_add_learned_card(spell)

	var equipped := Player_Global_Data.equipped_spells
	for index in equipped_slots.size():
		var slot := equipped_slots[index]
		var spell: SpellData = equipped[index] if index < equipped.size() else null
		slot.disabled = spell == null
		slot.text = spell.spell_name if spell else ""
		slot.tooltip_text = tr("Remove %s") % spell.spell_name if spell else ""
		slot.accessibility_name = slot.tooltip_text

	var available := learned_spells.get_child_count()
	%LearnedCountLabel.text = tr("%d available") % available
	%EquippedCountLabel.text = tr("%d / %d slots used") % [equipped.size(), equipped_slots.size()]
	%LearnedEmptyLabel.visible = available == 0
	if Player_Global_Data.learned_spells.is_empty():
		%LearnedEmptyLabel.text = "Learn a spell to add it to your loadout."
	elif category_filter.get_selected_id() != SpellCategoryFilter.Category.ALL:
		%LearnedEmptyLabel.text = "No spells available for this type."
	else:
		%LearnedEmptyLabel.text = "All learned spells are equipped."

	if learned_focus >= 0 and available > 0:
		learned_spells.get_child(mini(learned_focus, available - 1)).grab_focus()
	elif equipped_focus >= equipped.size() and not equipped.is_empty():
		equipped_slots[equipped.size() - 1].grab_focus()
	elif learned_focus >= 0 or (equipped_focus >= 0 and equipped.is_empty()):
		if available > 0:
			learned_spells.get_child(0).grab_focus()
		else:
			category_filter.grab_focus()

func _add_learned_card(spell: SpellData) -> void:
	var card: SpellSlot = SPELL_SLOT.instantiate()
	card.custom_minimum_size.y = 164
	learned_spells.add_child(card)
	card.set_spell(spell)
	card.accessibility_name = tr("Equip %s") % spell.spell_name
	card.spell_selected.connect(_on_learned_spell_selected)
	var normal := card.get_theme_stylebox("panel")
	var focused := normal.duplicate() as StyleBoxFlat
	focused.border_color = Color("f1c779")
	focused.set_border_width_all(3)
	card.focus_entered.connect(card.add_theme_stylebox_override.bind("panel", focused))
	card.focus_exited.connect(card.add_theme_stylebox_override.bind("panel", normal))

func _on_learned_spell_selected(spell: SpellData) -> void:
	Player_Global_Data.selected_spell = spell
	if Player_Global_Data.equipped_spells.size() >= equipped_slots.size():
		feedback.text = tr("All %d slots are full. Remove an equipped spell to make room.") % equipped_slots.size()
		return
	Player_Global_Data.equip_spell(spell)
	feedback.text = tr("%s equipped.") % spell.spell_name

func _on_equipped_slot_pressed(index: int) -> void:
	var equipped := Player_Global_Data.equipped_spells
	if _refresh_pending or index >= equipped.size():
		return
	var spell := equipped[index]
	Player_Global_Data.selected_spell = spell
	Player_Global_Data.unequip_spell(spell)
	feedback.text = tr("%s removed from your loadout.") % spell.spell_name

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/spell-equipment/spellku-main-menu.tscn")
