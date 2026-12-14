extends Node

const MAIN_SCENE := "res://scenes/ui/spell-equipment/spellku-main-menu.tscn"
const EQUIP_SCENE := "res://scenes/ui/spell-equipment/spell-equipment.tscn"
const ARCHIVE_SCENE := "res://scenes/ui/spell-equipment/spell-archives-menu.tscn"

var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("PASS " if ok else "FAIL ") + label)

func settle() -> void:
	for i in 6:
		await get_tree().process_frame

func center(control: Control) -> Vector2:
	return control.get_global_transform() * (control.size * 0.5)

func hover(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.global_position = point
	get_viewport().push_input(event, true)
	await settle()

func click(control: Control) -> void:
	var point := center(control)
	await hover(point)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		get_viewport().push_input(event, true)
	await settle()

func capture(name_: String, region: Rect2i = Rect2i()) -> void:
	var output := OS.get_environment("MPL_UI_CAPTURE_DIR")
	if output.is_empty():
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if region.has_area():
		image = image.get_region(region)
	var result := image.save_png(output.path_join(name_ + ".png"))
	check(result == OK, name_ + " screenshot captured")

func _ready() -> void:
	await get_tree().process_frame
	var launcher := get_parent()
	reparent(get_tree().root)
	await run(launcher)
	print("SPELL_EQUIPMENT_UI: %d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures else 0)

func run(launcher: Node) -> void:
	Player_Global_Data.learned_spells.assign(Spell_Library.all_spells.values())
	Player_Global_Data.equipped_spells.clear()
	for id in ["phys-structural-fabrication", "phys-resonance-threshold", "thermal-kinetic", "phys-thermal-bloom", "phys-entropy-leak", "phys-heat-engine", "phys-resonate"]:
		Player_Global_Data.equipped_spells.append(load("res://data/magis/spells/" + id + ".tres"))

	var phone: Control = load("res://scenes/ui/phone-ui/phone-ui.tscn").instantiate()
	launcher.add_child(phone)
	Player_Global_Data.phone_visible = true
	Player_Global_Data.combat_mode = false
	phone._set_open(true, false)
	await settle()
	await click(phone.get_node("AppList/SpellKu"))
	while SceneManager.is_transitioning:
		await get_tree().process_frame
	var main := get_tree().current_scene as SpellKuMainMenu
	if not main or main.scene_file_path != MAIN_SCENE:
		check(false, "The real phone launcher opens Spell-Ku")
		return
	check(true, "The real phone launcher opens Spell-Ku")
	await hover(Vector2(1000, 80))
	var background: TextureRect = main.get_node("Layout/Background")
	var equip: Button = main.get_node("Layout/EquipSpellButton")
	var archive: Button = main.get_node("Layout/SpellArchiveButton")
	var leave: Button = main.get_node("Layout/BackButton")
	check(background.texture.resource_path.ends_with("yan-spell-ku-ui.png"), "Spell-Ku opens with the idle artwork")
	await hover(center(equip))
	check(background.texture.resource_path.ends_with("yan-spell-ku-ui-equip.png"), "Mouse hover over Equip swaps artwork")
	await capture("spellku-equip-hover")
	await hover(center(archive))
	check(background.texture.resource_path.ends_with("yan-spell-ku-ui-archive.png"), "Mouse hover over Archives swaps artwork")
	await capture("spellku-archive-hover")
	await hover(center(background))
	check(background.texture.resource_path.ends_with("yan-spell-ku-ui.png"), "Moving off the buttons restores the idle art")
	await hover(center(leave))
	check(background.texture.resource_path.ends_with("yan-spell-ku-ui.png"), "Leave restores the idle artwork")
	await hover(center(background))
	archive.grab_focus()
	await settle()
	check(background.texture.resource_path.ends_with("yan-spell-ku-ui-archive.png"), "Keyboard focus previews Archives")
	check(not equip.accessibility_name.is_empty() and not archive.accessibility_name.is_empty() and not leave.accessibility_name.is_empty(), "Sketch buttons expose accessible names")
	leave.grab_focus()
	await settle()
	check(background.texture.resource_path.ends_with("yan-spell-ku-ui.png"), "Keyboard focus on Leave restores idle artwork")

	await click(equip)
	var menu := get_tree().current_scene as Control
	if not menu or menu.scene_file_path != EQUIP_SCENE:
		check(false, "Equip opens the live equipment scene")
		return
	check(true, "Equip opens the live equipment scene")
	var library := menu.get_node("%LearnedSpells") as VBoxContainer
	var slots := menu.get_node("%SpellEquipmentContainer").get_children()
	var scroll := menu.get_node("%LibraryScroll") as ScrollContainer
	check(slots.size() == 8 and slots[7].disabled and slots[7].text.is_empty(), "Book exposes eight positions with the last one empty")
	var extra: SpellData = library.get_child(0).spell_data
	await click(library.get_child(0))
	check(Player_Global_Data.equipped_spells.back() == extra and slots[7].text == extra.spell_name, "Clicking a learned spell appends it to the next drawn slot")
	check(library.get_child_count() == 34 and menu.get_node("%EquippedCountLabel").text == "8 / 8 slots used", "Equipped spell leaves the library and updates the count")
	await click(library.get_child(0))
	check(Player_Global_Data.equipped_spells.size() == 8 and menu.get_node("%FeedbackLabel").text.contains("full"), "Full book rejects a ninth spell with feedback")

	var removed: SpellData = Player_Global_Data.equipped_spells[1]
	await click(slots[1])
	check(not Player_Global_Data.is_spell_equipped(removed) and library.get_child_count() == 35 and slots[7].disabled, "Clicking a drawn slot unequips its spell and returns it to the library")
	check(slots[1].text == Player_Global_Data.equipped_spells[1].spell_name and slots[6].text == extra.spell_name, "Slots follow the compacted loadout order")
	var card := library.get_child(0) as Control
	card.grab_focus()
	var accept := InputEventKey.new()
	accept.keycode = KEY_ENTER
	accept.pressed = true
	get_viewport().push_input(accept, true)
	await settle()
	check(Player_Global_Data.equipped_spells.size() == 8 and get_viewport().gui_get_focus_owner() != null, "Keyboard equips a spell and retains focus after refresh")
	Player_Global_Data.spells_updated.emit()
	Player_Global_Data.spells_updated.emit()
	await settle()
	check(library.get_child_count() == 34, "Repeated updates keep a single card per learned spell")
	await capture("spellku-equipped-wide")

	var filter := menu.get_node("%CategoryFilter") as SpellCategoryFilter
	filter.select(filter.get_item_index(SpellCategoryFilter.Category.RANGED))
	filter.item_selected.emit(filter.selected)
	await settle()
	check(library.get_child_count() > 0 and library.get_child_count() < 34, "The spell type filter narrows the scrollable library")
	check(menu.get_node("%EquippedCountLabel").text == "8 / 8 slots used" and not slots[7].disabled, "Filtering leaves the full book intact")
	filter.select(0)
	filter.item_selected.emit(filter.selected)
	await settle()

	var slot_centers := PackedVector2Array([
		Vector2(1396, 508), Vector2(1702, 656), Vector2(1316, 616), Vector2(1600, 780),
		Vector2(1226, 728), Vector2(1496, 904), Vector2(1142, 844), Vector2(1358, 980),
	])
	var artwork := menu.get_node("Layout/Background") as TextureRect
	for dimensions: Vector2 in [Vector2(640, 600), Vector2(800, 600), Vector2(1280, 720), Vector2(1920, 1080)]:
		menu.size = dimensions
		await settle()
		var scale_factor := minf(dimensions.x / 1920.0, dimensions.y / 1080.0)
		var art_origin := (dimensions - Vector2(1920, 1080) * scale_factor) * 0.5
		var aligned := artwork.get_global_rect().position.is_equal_approx(art_origin)
		for index in slots.size():
			aligned = aligned and center(slots[index]).is_equal_approx(art_origin + slot_centers[index] * scale_factor)
		var viewport_bounds := Rect2(Vector2.ZERO, dimensions)
		check(aligned and viewport_bounds.encloses(artwork.get_global_rect()), "%dx%d keeps all eight slots aligned to scaled artwork" % [dimensions.x, dimensions.y])
		check(scroll.get_v_scroll_bar().max_value > scroll.size.y, "%dx%d keeps the learned list scrollable" % [dimensions.x, dimensions.y])
		var cards_fit := true
		for card_control: Control in library.get_children():
			cards_fit = cards_fit and card_control.position.x >= 0
			cards_fit = cards_fit and card_control.position.x + card_control.size.x <= library.size.x
			cards_fit = cards_fit and card_control.get_node("%SpellCostLabel").get_global_rect().end.y <= card_control.get_global_rect().end.y
		check(cards_fit, "%dx%d keeps learned card content inside the scroll column" % [dimensions.x, dimensions.y])
		check(slots.all(func(slot): return slot.focus_mode == Control.FOCUS_ALL and not slot.accessibility_name.is_empty()), "%dx%d keeps all equipped spells keyboard accessible" % [dimensions.x, dimensions.y])
		if dimensions == Vector2(1280, 720):
			await capture("spellku-equipped-small", Rect2i(Vector2i.ZERO, Vector2i(dimensions)))

	var last: SpellData = Player_Global_Data.equipped_spells.back()
	await click(slots[7])
	check(not Player_Global_Data.is_spell_equipped(last) and slots[7].disabled, "The lowest rotated slot accepts clicks at its drawn position")

	Player_Global_Data.learned_spells.clear()
	Player_Global_Data.equipped_spells.clear()
	Player_Global_Data.spells_updated.emit()
	await settle()
	check(menu.get_node("%LearnedEmptyLabel").visible and slots.all(func(slot): return slot.disabled), "Empty loadout leaves the book slots visible in the art and explains how to learn spells")
	await click(menu.get_node("Layout/BackButton"))
	main = get_tree().current_scene as SpellKuMainMenu
	if not main:
		check(false, "Back returns to the live Spell-Ku menu")
		return
	check(true, "Back returns to the live Spell-Ku menu")
	await click(main.get_node("Layout/SpellArchiveButton"))
	check(get_tree().current_scene.scene_file_path == ARCHIVE_SCENE, "Archives opens the existing archive scene")
