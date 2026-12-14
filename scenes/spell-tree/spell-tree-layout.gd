class_name SpellTreeLayout extends RefCounted
## Deterministic layered layout for CourseData prerequisites. Does not mutate Resources.
const NODE_SIZE := Vector2(190, 80)
const COLUMN_GAP := 94.0
const ROW_GAP := 30.0
const MARGIN := Vector2(42, 42)

static func arrange(subjects: Array[subjectData]) -> Dictionary:
	var by_id := {}
	for subject in subjects:
		if subject != null and not subject.subject_id.is_empty(): by_id[subject.subject_id] = subject
	var depths := {}
	for id in by_id: _depth(id, by_id, depths, {})
	var layers := {}
	for id in by_id:
		var depth: int = depths.get(id, 0)
		if not layers.has(depth): layers[depth] = []
		layers[depth].append(id)
	var keys := layers.keys()
	keys.sort()
	for depth in keys:
		layers[depth].sort()
	# Two barycentric passes keep related branches adjacent while preserving stable ID ties.
	for pass_index in 2:
		for depth in keys:
			if depth == 0: continue
			var previous: Array = layers.get(depth - 1, [])
			layers[depth].sort_custom(func(a: String, b: String):
				var av := _parent_order(by_id[a], previous)
				var bv := _parent_order(by_id[b], previous)
				return av < bv if not is_equal_approx(av, bv) else a < b)
	var max_rows := 0
	for depth in keys: max_rows = maxi(max_rows, layers[depth].size())
	var height := MARGIN.y * 2.0 + max_rows * NODE_SIZE.y + maxf(0, max_rows - 1) * ROW_GAP
	var positions := {}
	for depth in keys:
		var layer: Array = layers[depth]
		var layer_height := layer.size() * NODE_SIZE.y + maxf(0, layer.size() - 1) * ROW_GAP
		var top := MARGIN.y + (height - MARGIN.y * 2.0 - layer_height) * 0.5
		for index in layer.size():
			positions[layer[index]] = Vector2(MARGIN.x + depth * (NODE_SIZE.x + COLUMN_GAP), top + index * (NODE_SIZE.y + ROW_GAP))
	var width: float = MARGIN.x * 2.0 + float(keys.back() if not keys.is_empty() else 0) * (NODE_SIZE.x + COLUMN_GAP) + NODE_SIZE.x
	return {"positions": positions, "size": Vector2(width, maxf(height, 240)), "layers": layers, "depths": depths}

static func _depth(id: String, by_id: Dictionary, memo: Dictionary, visiting: Dictionary) -> int:
	if memo.has(id): return memo[id]
	if visiting.has(id): return 0
	visiting[id] = true
	var result := 0
	for parent_id in by_id[id].prerequisites:
		if by_id.has(parent_id): result = maxi(result, 1 + _depth(parent_id, by_id, memo, visiting))
	visiting.erase(id)
	memo[id] = result
	return result

static func _parent_order(subject: subjectData, previous: Array) -> float:
	var sum := 0.0
	var count := 0
	for parent_id in subject.prerequisites:
		var index := previous.find(parent_id)
		if index >= 0:
			sum += index
			count += 1
	return sum / count if count > 0 else 10000.0
