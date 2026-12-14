class_name SketchCanvas extends TextureRect

## Keep controls registered to the original sketch coordinates at any viewport size.
static func mount(parent: Control, artwork: Texture2D) -> TextureRect:
	var canvas := SketchCanvas.new()
	canvas.texture = artwork
	parent.add_child(canvas)
	return canvas

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	size = texture.get_size()
	var host := get_parent() as Control
	host.resized.connect(_fit.bind(host))
	_fit(host)

func _fit(host: Control) -> void:
	var factor := minf(host.size.x / size.x, host.size.y / size.y)
	scale = Vector2.ONE * factor
	position = (host.size - size * factor) * 0.5

static func place(parent: Control, control: Control, bounds: Rect2) -> void:
	parent.add_child(control)
	control.position = bounds.position
	control.size = bounds.size

static func paper(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(12)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	return box
