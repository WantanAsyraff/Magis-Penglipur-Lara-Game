class_name ItemListRow extends Button

signal selected_id(id: String)
const FALLBACK_ICON := preload("res://assets/temp/cratebox.png")

var item: ItemData

func setup(data: ItemData) -> void:
	item = data
	icon = item.item_icon if item.item_icon else FALLBACK_ICON
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	custom_minimum_size = Vector2(92, 92)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	add_theme_color_override("icon_disabled_color", Color.WHITE)
	pressed.connect(_select)
	focus_entered.connect(_select)
	refresh()

func set_selectable(value: bool) -> void:
	disabled = not value
	focus_mode = Control.FOCUS_ALL if value else Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP if value else Control.MOUSE_FILTER_IGNORE

func refresh() -> void:
	accessibility_name = "%s ×%d" % [item.item_name, Inventory_Manager.get_item_quantity(item.item_id)]
	tooltip_text = accessibility_name + "\n" + item.description

func mark(value: bool) -> void:
	add_theme_stylebox_override("normal", get_theme_stylebox("selected" if value else "normal", "InventoryRow"))

func _select() -> void:
	if not disabled:
		selected_id.emit(item.item_id)

func _get_drag_data(_at: Vector2) -> Variant:
	if disabled or not Inventory_Manager.has_item(item.item_id):
		return null
	set_drag_preview(InventoryPresentation.preview(item))
	return {"type":"inventory_item", "id":item.item_id, "from_slot":-1}
