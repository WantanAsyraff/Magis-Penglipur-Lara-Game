extends Node
const Description = preload("res://scenes/ui/spell-equipment/spell-description.gd")
var checks := 0
var failures := 0
var completed := false
func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition: failures += 1
	print(("PASS " if condition else "FAIL ") + message)
func spell(file: String) -> SpellData:
	return load("res://data/magis/spells/" + file + ".tres")
func click_at(control: Control, local_point: Vector2) -> void:
	var point := control.get_global_transform_with_canvas() * local_point
	for pressed in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = pressed
		mouse.position = point
		mouse.global_position = point
		get_viewport().push_input(mouse, true)

func _ready() -> void:
	await get_tree().process_frame
	await run()
	check(completed, "Suite completed")
	print("MY_SPELLS: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)
func run() -> void:
	var saved_spells: Array[SpellData] = Player_Global_Data.learned_spells.duplicate()
	var saved_selection: SpellData = Player_Global_Data.selected_spell
	Player_Global_Data.learned_spells.clear()
	Player_Global_Data.selected_spell = null
	var menu: SpellArchivesMenu = load("res://scenes/ui/spell-equipment/spell-archives-menu.tscn").instantiate()
	add_child(menu)
	check(menu.get_node("%SpellNameLabel").text == "No learned spells", "Empty collection has a clear state")
	check(menu.professor.disabled and not menu.dialogue.visible, "An empty archive has no theory dialogue")
	for resource in Spell_Library.all_spells.values():
		Player_Global_Data.add_spell(resource)
	await get_tree().process_frame
	await get_tree().process_frame
	var cards := menu.get_node("%LearnedSpells")
	check(cards.get_child_count() == 42, "List updates to all 42 learned spells")
	check(menu.get_node("%SpellNameLabel").text == Player_Global_Data.learned_spells[0].spell_name, "First learned spell selected on opening without selection")
	for card in cards.get_children():
		check(card.get_node("%SpellNameLabel").text == card.spell_data.spell_name, "Named card: " + card.spell_data.spell_name)
		card.spell_selected.emit(card.spell_data)
		check(menu.get_node("%SpellNameLabel").text == card.spell_data.spell_name and menu.get_node("%SpellTheoryLabel").text == card.spell_data.theory_desc, "Selection updates name and theory: " + card.spell_data.spell_name)
		check(not menu.get_node("%CastersNotesLabel").text.is_empty(), "Stats available: " + card.spell_data.spell_name)
	var bloom := spell("phys-thermal-bloom")
	var stats := Description.stats(bloom)
	check(stats.contains("Damage: 5") and stats.contains("Damage: 12") and stats.contains("If target has Cooled"), "Thermal base damage and conditional damage stay separate")
	check(stats.contains("Lifetime: 5 s") and stats.contains("Effects: (each tick)") and not stats.contains("Projectile Speed:"), "Area details omit unused projectile defaults")
	var modified := bloom.duplicate() as SpellData
	modified.projectile_damage = 999
	modified.knockback_force = 999
	check(not Description.stats(modified).contains("999"), "Explicit payload overrides stale legacy damage and knockback")
	var force := spell("phys-force")
	check(Description.stats(force).contains("Damage: 17") and Description.stats(force).contains("Knockback: 320"), "Legacy adapter remains the source for original Force")
	var heat := Description.stats(spell("phys-heat-engine"))
	check(heat.contains("Mana Regen: +4") and heat.contains("Cast Speed: +25%") and not heat.contains("Projectile Range:"), "Buff magnitudes displayed in appropriate units")
	check(Description.stats(spell("phys-harmonic-stabilization")).contains("Healing: 22 HP"), "Support spell shows healing")
	var jet := Description.stats(spell("phys-pressure-jet"))
	check(jet.contains("Channel: 2 s at 5 MP/s") and jet.contains("During channel") and jet.contains("Beam Width:"), "Channel cost, timing and beam dimensions displayed")
	check(Description.stats(spell("phys-resonance-threshold")).contains("After 3 damaging hit(s)"), "Triggered effects show hit threshold")
	check(Description.stats(spell("phys-static-arc")).contains("up to 3 additional targets"), "Chains show bounded targets")
	check(Description.stats(spell("phys-probabilistic-echo")).contains("50% damage / healing"), "Replay description displayed")
	check(Description.stats(spell("phys-tunneling-step")).contains("Displacement: 160 px"), "Teleport distance displayed")
	check(Description.stats(spell("phys-structural-fabrication")).contains("solid platform / surface"), "Construct behavior displayed")
	check(Description.stats(spell("phys-vector-reversal")).contains("Reverses hostile projectiles"), "Projectile control displayed")
	check(Description.casting(spell("phys-momentum-anchor")).contains("Delivery: Direct Target"), "Delivery label comes from effective targeting")
	# Bounded formatting must not recurse forever on a malformed resource.
	var cyclic := ConditionalEffect.new()
	cyclic.children.append(cyclic)
	modified.effects = [cyclic]
	check(Description.stats(modified).contains("Circular effect reference"), "Circular effects are safe to display")
	cyclic.children.clear()
	# Removing the selected spell cannot leave its information on screen.
	menu._on_spell_selected(force)
	Player_Global_Data.remove_spell(force)
	check(Player_Global_Data.selected_spell != force and menu.get_node("%SpellNameLabel").text != force.spell_name, "Removed selection replaced by a learned spell")
	await get_tree().process_frame
	await get_tree().process_frame
	menu.size = Vector2(800, 600)
	await get_tree().process_frame
	await get_tree().process_frame
	var selected := Player_Global_Data.selected_spell
	var professor := menu.professor
	var face := Vector2(405, 245)
	click_at(professor, Vector2(50, 40))
	check(not menu.dialogue.visible, "Transparent paper outside the professor does not open dialogue")
	click_at(professor, face)
	check(menu.dialogue.visible and menu.get_node("%SpellTheoryLabel").text == selected.theory_desc, "Clicking Emanual opens the selected spell’s theory")
	if not menu.dialogue.visible:
		return
	check(menu.dialogue.get_global_rect().position.y > (professor.get_global_transform_with_canvas() * face).y, "Dialogue opens below Emanual’s face")
	var resting_y := menu.resting_y
	menu.bounce.pause()
	menu.bounce.custom_step(0.08)
	check(professor.position.y < resting_y, "Emanual hops upward on click")
	click_at(professor, face)
	await get_tree().create_timer(0.45).timeout
	check(is_equal_approx(professor.position.y, resting_y), "Repeated clicks return Emanual to his original position")
	var close := menu.dialogue.get_node("Speech/Header/Dismiss") as Button
	click_at(close, close.size * 0.5)
	check(not menu.dialogue.visible, "Close dismisses the explanation")
	click_at(professor, face)
	var long_spell := bloom.duplicate() as SpellData
	long_spell.theory_desc = "An extended theory note. ".repeat(175)
	menu._on_spell_selected(long_spell)
	check(not menu.dialogue.visible, "Changing spells dismisses the previous explanation")
	click_at(professor, face)
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll := menu.get_node("%TheoryScroll") as ScrollContainer
	var theory := menu.get_node("%SpellTheoryLabel") as Label
	check(theory.size.x <= scroll.size.x and scroll.size.x > 0 and scroll.get_v_scroll_bar().max_value > scroll.size.y, "Long theories wrap and scroll at 800 pixels")
	long_spell.theory_desc = ""
	menu._on_spell_selected(long_spell)
	check(not theory.text.strip_edges().is_empty(), "A spell without a theory has a readable fallback")
	menu.queue_free()
	await get_tree().process_frame
	Player_Global_Data.learned_spells = saved_spells
	Player_Global_Data.selected_spell = saved_selection
	completed = true
