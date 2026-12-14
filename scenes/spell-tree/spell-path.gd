extends Control

var nodes_map: Dictionary = {}
var selected_id := ""

func _draw() -> void:
	var ancestry := {}
	_collect_ancestors(selected_id, ancestry)
	for id in nodes_map:
		var node: SubjectNode = nodes_map[id]
		if not is_instance_valid(node) or node.subject_data == null: continue
		for parent_id in node.subject_data.prerequisites:
			if not nodes_map.has(parent_id): continue
			var parent: SubjectNode = nodes_map[parent_id]
			if not is_instance_valid(parent): continue
			var highlighted := ancestry.has(id) and ancestry.has(parent_id)
			var complete := Player_Global_Data.has_completed_subject(parent_id) and Player_Global_Data.has_completed_subject(id)
			var color := Color("70d5e7") if highlighted else (Color("c99c59") if complete else Color("526174"))
			var start := parent.position + Vector2(parent.size.x, parent.size.y * 0.5)
			var end := node.position + Vector2(0, node.size.y * 0.5)
			var dx := maxf(28.0, (end.x - start.x) * 0.45)
			var points := PackedVector2Array()
			for step in 20:
				var t := float(step) / 19.0
				points.append(start.cubic_interpolate(end, start + Vector2(dx, 0), end - Vector2(dx, 0), t))
			draw_polyline(points, color, 3.5 if highlighted else 2.0, true)

func _collect_ancestors(id: String, result: Dictionary) -> void:
	if id.is_empty() or result.has(id) or not nodes_map.has(id): return
	result[id] = true
	var node: SubjectNode = nodes_map[id]
	if node.subject_data == null: return
	for parent_id in node.subject_data.prerequisites: _collect_ancestors(parent_id, result)
