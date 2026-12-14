class_name RoutePanel extends PanelContainer

signal destination_changed(destination: SceneData)

@export var destinations: Array[SceneData] = []
@export var completion_signal_name: String = "route_selected"

var current_index: int = 0

func _ready() -> void:
	_update_label()

func selected_destination() -> SceneData:
	return destinations[current_index] if current_index < destinations.size() else null

func _on_button_pressed() -> void:
	var selected := selected_destination()
	if selected == null or selected.scene == null or SceneManager.is_transitioning:
		return
	Player_Manager.set_meta("next_spawn_marker", selected.default_spawn_marker)
	Player_Global_Data.custom_signal_emitted.emit(completion_signal_name)
	SceneManager.change_scene(selected.scene.resource_path)
	Player_Global_Data.p_moveable = true

func _on_prev_button_pressed() -> void:
	_change_destination(-1)

func _on_next_button_pressed() -> void:
	_change_destination(1)

func _change_destination(offset: int) -> void:
	if destinations.is_empty():
		return
	current_index = wrapi(current_index + offset, 0, destinations.size())
	_update_label()

func _update_label() -> void:
	var selected := selected_destination()
	%LocationLabel.text = selected.scene_name if selected else tr("No destinations")
	destination_changed.emit(selected)
