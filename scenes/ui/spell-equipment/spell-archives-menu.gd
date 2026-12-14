class_name SpellArchivesMenu
extends Control

const SPELL_SLOT = preload("res://scenes/ui/spell-combat-ui/spell-slot.tscn")

@onready var layout: Control = $Layout
@onready var professor: TextureButton = %YanSpellkuInfoProfEmanual
@onready var dialogue: PanelContainer = %EmanualTextDialogue
@onready var resting_y := professor.position.y
var bounce: Tween

func _ready() -> void:
	resized.connect(_fit_layout)
	_fit_layout()
	var hit_mask := BitMap.new()
	hit_mask.create_from_image_alpha(professor.texture_normal.get_image())
	professor.texture_click_mask = hit_mask
	Player_Global_Data.spells_updated.connect(_populate_spell_list)
	%CategoryFilter.item_selected.connect(func(_index): _populate_spell_list())
	_populate_spell_list()

func _fit_layout() -> void:
	var factor := minf(size.x / layout.size.x, size.y / layout.size.y)
	layout.scale = Vector2.ONE * factor
	layout.position = (size - layout.size * factor) * 0.5

func _populate_spell_list() -> void:
	for child in %LearnedSpells.get_children():
		%LearnedSpells.remove_child(child)
		child.queue_free()
	var filtered: Array[SpellData] = []
	for spell in Player_Global_Data.learned_spells:
		if not %CategoryFilter.matches(spell): continue
		filtered.append(spell)
		var slot = SPELL_SLOT.instantiate()
		%LearnedSpells.add_child(slot)
		slot.set_spell(spell, Player_Global_Data.is_spell_equipped(spell))
		slot.spell_selected.connect(_on_spell_selected)
	var selected := Player_Global_Data.selected_spell
	if not filtered.has(selected):
		selected = filtered[0] if not filtered.is_empty() else null
	professor.disabled = selected == null
	if selected:
		_on_spell_selected(selected)
	else:
		dialogue.hide()
		Player_Global_Data.selected_spell = null
		%TextureRect.texture = null
		%SpellNameLabel.text = "No learned spells" if Player_Global_Data.learned_spells.is_empty() else "No matching spells"
		%SpellFlavourLabel.text = "Learn a spell to view its incantation, effects and theory." if Player_Global_Data.learned_spells.is_empty() else "Choose another spell type or All spells."
		%SpellMoveLabel.text = ""
		%SpellTheoryLabel.text = ""
		%CastersNotesLabel.text = ""

func _on_spell_selected(spell: SpellData) -> void:
	if spell != Player_Global_Data.selected_spell:
		dialogue.hide()
		%StatsScroll.scroll_vertical = 0
		%DescriptionScroll.scroll_vertical = 0
	Player_Global_Data.selected_spell = spell
	%TextureRect.texture = spell.spell_icon
	%SpellNameLabel.text = spell.spell_name
	%SpellFlavourLabel.text = spell.spell_flavour_text
	%SpellMoveLabel.text = SpellDescription.casting(spell)
	%CastersNotesLabel.text = SpellDescription.stats(spell)
	%SpellTheoryLabel.text = spell.theory_desc if not spell.theory_desc.strip_edges().is_empty() else "I don’t have a theory note for this spell yet."

func _on_professor_pressed() -> void:
	if bounce:
		bounce.kill()
	professor.position.y = resting_y
	bounce = create_tween()
	bounce.tween_property(professor, "position:y", resting_y - 18.0, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce.tween_property(professor, "position:y", resting_y, 0.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	%TheoryScroll.scroll_vertical = 0
	dialogue.show()

func _dismiss_theory() -> void:
	dialogue.hide()
	professor.grab_focus()

func _on_back_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/spell-equipment/spellku-main-menu.tscn")
