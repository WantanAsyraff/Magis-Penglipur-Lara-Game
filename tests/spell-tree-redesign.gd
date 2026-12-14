extends Control

var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("SPELL_TREE_REDESIGN: " + label)

func frames(count: int = 3) -> void:
	for i in count: await get_tree().process_frame

func _subject(id: String, required: Array[String] = []) -> subjectData:
	var value := subjectData.new()
	value.subject_id = id
	value.subject_name = id.capitalize()
	value.difficulty_level = 1
	value.prerequisites = required
	return value

func click_at(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		get_viewport().push_input(event, true)
		await get_tree().process_frame

func _ready() -> void:
	await frames()
	var old_completed := Player_Global_Data.completed_subjects.duplicate()
	var old_spells := Player_Global_Data.learned_spells.duplicate()
	var old_xp: float = Player_Global_Data.player_exp
	var old_academic := Player_Global_Data.academic_comprehension.duplicate(true)
	Player_Global_Data.completed_subjects.clear()
	Player_Global_Data.learned_spells.clear()
	Player_Global_Data.academic_comprehension.clear()
	Player_Global_Data.player_exp = 0
	var course := CourseData.new()
	course.course_id = "test.knowledge_map"
	course.course_name = "Test Knowledge Map"
	var a := _subject("test.a")
	var b := _subject("test.b", ["test.a"])
	var c := _subject("test.c", ["test.a"])
	var d := _subject("test.d", ["test.b", "test.c"])
	var e := _subject("test.e", ["test.c"])
	var legacy := SpellData.new()
	legacy.spell_id = "test.legacy_spell"
	legacy.spell_name = "Legacy Bolt"
	legacy.projectile_damage = 11
	legacy.spell_incantation = ["up", "right"]
	var typed := SpellData.new()
	typed.spell_id = "test.typed_heal"
	typed.spell_name = "Typed Heal"
	typed.spell_category = SpellData.SpellCategory.HEALING
	typed.delivery = SpellData.Delivery.SELF
	var heal := HealEffect.new()
	heal.amount = 12
	typed.effects = [heal]
	a.contained_spells = [legacy, typed]
	course.subjects = [a, b, c, d, e]
	var view: SpellTreeView = load("res://scenes/spell-tree/spell-tree.tscn").instantiate()
	view.course_data = course
	add_child(view)
	await frames()
	check(view.container.nodes_map.size() == 5, "scene builds all branching subjects")
	var layout := SpellTreeLayout.arrange(course.subjects)
	check(layout.depths["test.a"] == 0 and layout.depths["test.d"] == 2, "prerequisite depth controls columns")
	var overlap := false
	for left_id in layout.positions:
		for right_id in layout.positions:
			if left_id >= right_id: continue
			if Rect2(layout.positions[left_id], SpellTreeLayout.NODE_SIZE).intersects(Rect2(layout.positions[right_id], SpellTreeLayout.NODE_SIZE)): overlap = true
	check(not overlap, "branching nodes never overlap")
	check(layout.size.x < 1000 and layout.size.y < 600, "synthetic branch layout is compact")
	var locked: SubjectNode = view.container.nodes_map["test.d"]
	check(locked.state == SubjectNode.State.LOCKED and not locked.disabled, "locked node stays inspectable")
	await click_at(locked.get_global_rect().get_center())
	check(view.selected_subject == d, "pointer click reaches a locked subject node")
	check(view.inspector.subject_data == d and view.inspector.enroll_button.disabled and "Complete first" in view.inspector.reason_label.text, "locked inspector explains prerequisites")
	view._on_subject_selected(a)
	await frames()
	check(view.inspector.cards.size() == 2, "one persistent inspector builds two spell cards")
	var first: SpellCard = view.inspector.cards[0]
	var second: SpellCard = view.inspector.cards[1]
	await click_at(first.header.get_global_rect().get_center())
	await frames()
	check(first.expanded and first.details.visible, "pointer click expands spell card")
	second.header.pressed.emit()
	await frames()
	check(second.expanded and not first.expanded, "accordion allows one expanded card")
	second.header.pressed.emit()
	await frames()
	check(not second.expanded, "expanded spell collapses on second activation")
	check(SpellCardDetails.incantation(legacy) == "↑  →", "incantation renders directional icons")
	var legacy_rows := SpellCardDetails.statistics(legacy)
	var typed_rows := SpellCardDetails.statistics(typed)
	check(legacy_rows.any(func(row: Dictionary): return row.label == "Damage") and not typed_rows.any(func(row: Dictionary): return row.label == "Damage"), "legacy damage appears only where relevant")
	check(typed_rows.any(func(row: Dictionary): return row.label == "Healing" and "12" in row.value), "typed V2 healing effect is described accurately")
	check(first.flavour.text == "No description authored." and first.fallback.visible, "missing optional data uses readable fallbacks")
	var cost := Player_Global_Data.get_subject_cost(a)
	check(view.container.nodes_map["test.a"].state == SubjectNode.State.UNAFFORDABLE, "insufficient XP has its own state")
	Player_Global_Data.player_exp = cost
	await frames()
	check(view.container.nodes_map["test.a"].state == SubjectNode.State.AVAILABLE and not view.inspector.enroll_button.disabled, "eligibility follows authoritative purchase API")
	view.inspector.enroll_button.pressed.emit()
	await frames()
	check(Player_Global_Data.has_completed_subject("test.a") and Player_Global_Data.player_exp == 0, "purchase spends XP exactly once")
	check(Player_Global_Data.learned_spells.size() == 2 and view.container.nodes_map["test.a"].state == SubjectNode.State.COMPLETED, "purchase grants spells once and refreshes state")
	view.inspector.enroll_button.pressed.emit()
	check(Player_Global_Data.learned_spells.size() == 2 and Player_Global_Data.player_exp == 0, "completed subject cannot charge or grant twice")
	view.container.nodes_map["test.a"].grab_focus()
	locked.grab_focus()
	check(locked.has_focus() and view.inspector.subject_data == d, "locked node receives keyboard or controller focus")
	var nav := InputEventAction.new()
	nav.action = "ui_left"
	nav.pressed = true
	Input.parse_input_event(nav)
	await frames()
	check(view.inspector.subject_data != d and view.get_viewport().gui_get_focus_owner() is SubjectNode, "directional input moves focus and updates inspector")
	var map := view.map_viewport
	var anchor := Vector2(120, 90)
	var graph_before := (anchor - map.content.position) / map.content.scale.x
	map.zoom_at(anchor, 0.75)
	var graph_after := (anchor - map.content.position) / map.content.scale.x
	check(graph_before.distance_to(graph_after) < 0.01, "zoom keeps graph point under cursor")
	map.reset_view()
	check(is_equal_approx(map.content.scale.x, 1.0), "reset restores actual size")
	remove_child(view)
	view.queue_free()
	view = load("res://scenes/spell-tree/spell-tree.tscn").instantiate()
	view.course_data = course
	add_child(view)
	await frames()
	check(view.container.nodes_map["test.a"].state == SubjectNode.State.COMPLETED and view.get_node("Margin/Layout/Main").get_child_count() == 2, "reopened tree retains completion and one inspector")
	remove_child(view)
	view.queue_free()
	Player_Global_Data.completed_subjects = old_completed
	Player_Global_Data.learned_spells = old_spells
	Player_Global_Data.academic_comprehension = old_academic
	Player_Global_Data.player_exp = old_xp
	Player_Global_Data.progression_changed.emit()
	print("SPELL_TREE_REDESIGN: %d checks, %d failures" % [checks, failures])
	get_tree().quit(failures)
