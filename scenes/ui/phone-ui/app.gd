class_name App extends Button
signal app_pressed(app_scene: PackedScene)
@export var newApp: PackedScene
@export var fullscreen: bool = false

func _ready() -> void:
	pressed.connect(_on_clicked)

func _on_clicked():
	if newApp == null:
		print("Error: No app scene assigned to this icon!")
		return
	if fullscreen:
		Player_Global_Data.previous_scene = Player_Global_Data.current_scene
		Player_Global_Data.previous_position = Player_Manager.last_player_position
		SceneManager.change_scene(newApp)
	else:
		app_pressed.emit(newApp)
