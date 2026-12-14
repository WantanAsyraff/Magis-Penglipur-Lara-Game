extends Control

func _ready() -> void:
	if "--spell-tree-preview" not in OS.get_cmdline_user_args():
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute("res://docs/previews/spell-tree-redesign")
	var view: SpellTreeView = load("res://scenes/spell-tree/spell-tree.tscn").instantiate()
	add_child(view)
	for dimensions in [Vector2i(1280, 720), Vector2i(1920, 1080)]:
		get_window().size = dimensions
		get_window().content_scale_size = dimensions
		for i in 5: await get_tree().process_frame
		var map_rect := view.map_viewport.get_global_rect()
		var inspector_rect := view.inspector.get_global_rect()
		if map_rect.size.x < 380 or inspector_rect.size.x < 330 or inspector_rect.end.x > dimensions.x or inspector_rect.end.y > dimensions.y:
			push_error("SPELL_TREE_PREVIEW: invalid layout at %s: map=%s inspector=%s" % [dimensions, map_rect, inspector_rect])
			get_tree().quit(1)
			return
		view._on_subject_selected(view.course_data.subjects[0])
		for i in 2: await get_tree().process_frame
		view.map_viewport.fit_to_tree()
		await RenderingServer.frame_post_draw
		var overview := "res://docs/previews/spell-tree-redesign/overview-%dx%d.png" % [dimensions.x, dimensions.y]
		var image := get_viewport().get_texture().get_image()
		if image == null or image.save_png(overview) != OK:
			push_error("SPELL_TREE_PREVIEW: failed " + overview)
			get_tree().quit(1)
			return
		var selected: subjectData = view.course_data.subjects[4]
		view._on_subject_selected(selected)
		if not view.inspector.cards.is_empty(): view.inspector.cards[0].set_expanded(true, false)
		view.map_viewport.reset_view()
		for i in 5: await get_tree().process_frame
		view.inspector.scroll.scroll_vertical = maxi(0, int(view.inspector.spell_list.position.y) - 42)
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var detail := "res://docs/previews/spell-tree-redesign/detail-%dx%d.png" % [dimensions.x, dimensions.y]
		if get_viewport().get_texture().get_image().save_png(detail) != OK:
			push_error("SPELL_TREE_PREVIEW: failed " + detail)
			get_tree().quit(1)
			return
		print("SPELL_TREE_PREVIEW: captured ", overview, " and ", detail)
	get_tree().quit()
