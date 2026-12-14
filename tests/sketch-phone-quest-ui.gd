extends Node

const PHONE = preload("res://scenes/ui/phone-ui/phone-ui.tscn")
var checks := 0
var failures := 0

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
	print(("PASS " if condition else "FAIL ") + label)

func settle() -> void:
	for i in 8:
		await get_tree().process_frame

func click(control: Control) -> void:
	var center := control.get_global_transform_with_canvas() * (control.size * 0.5)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.global_position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		get_viewport().push_input(event, true)
	await settle()

func capture(name_: String) -> void:
	var output := OS.get_environment("MPL_UI_CAPTURE_DIR")
	if output.is_empty():
		return
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png(output.path_join(name_ + ".png"))
	check(result == OK, name_ + " screenshot")

func canvas_fits(page: Control) -> bool:
	var bounds := get_viewport().get_visible_rect()
	var art: TextureRect
	for child in page.get_children():
		if child is SketchCanvas:
			art = child
			break
	return art != null and art.texture != null and bounds.grow(1).encloses(art.get_global_rect())

func _ready() -> void:
	await settle()
	QuestManager.persistence_enabled = false
	QuestManager._save_timer.stop()
	var host := get_parent()
	reparent(get_tree().root)
	await run(host)
	print("SKETCH_PHONE_QUEST_UI: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)

func run(host: Node) -> void:
	Player_Global_Data.p_moveable = true
	Player_Global_Data.phone_visible = true
	Player_Global_Data.combat_mode = false
	var phone: Control = PHONE.instantiate()
	host.add_child(phone)
	var world := get_tree().current_scene

	var npc_id := "flac_ariff_npc"
	var instance := QuestManager.offer_quest("defeat_tree_quest", npc_id)
	if instance == null:
		check(false, "Quest fixture becomes available")
		return
	var offer := QuestOfferDialog.show_offer(instance.instance_id, npc_id, self)
	if offer == null:
		check(false, "NPC quest-offer opens")
		return
	await settle()
	check(canvas_fits(offer) and not Player_Global_Data.p_moveable, "NPC sketch fits and the offer owns player input")
	check(offer.body.get_child(0).text == instance.quest_data.title, "NPC sketch shows the live quest title")
	await capture("npc-quest-offer")
	await click(offer.decline_button)
	check(not QuestOfferDialog.is_open() and instance.status == QuestInstance.Status.AVAILABLE, "Clicking Decline leaves the quest available")
	offer = QuestOfferDialog.show_offer(instance.instance_id, npc_id, self)
	if offer == null:
		check(false, "A declined NPC offer can reopen")
		return
	await settle()
	await click(offer.accept_button)
	check(not QuestOfferDialog.is_open() and instance.status == QuestInstance.Status.ACTIVE and Player_Global_Data.p_moveable, "Clicking Accept starts the quest and restores movement")

	phone._set_open(true, false)
	await settle()
	await click(phone.app_list.get_node("Notifikasi"))
	var messages := phone.current_app_node as QuestUI
	if messages == null or not messages.contact_rows.has(npc_id):
		check(false, "The phone opens Mission Messages with the quest contact")
		return
	check(canvas_fits(messages) and get_tree().current_scene == world, "Mission Messages artwork opens over the same world")
	await capture("mission-contacts")
	await click(messages.contact_rows[npc_id])
	check(messages.selected_contact == npc_id and messages.rendered_bubbles.size() >= 2, "Clicking the angled contact opens its real conversation")
	await capture("mission-conversation")
	await click(messages._back_button)
	check(messages.selected_contact.is_empty(), "Mission Messages Back returns to contacts")
	await click(messages._back_button)
	check(phone.current_app_node == null and phone.phone_selected, "Back closes the contact list to the phone launcher")

	await click(phone.app_list.get_node("E-Hailing"))
	var navigation := phone.current_app_node as NavigationApp
	if navigation == null:
		check(false, "The phone opens Navigation")
		return
	var initial := navigation.route.selected_destination()
	check(canvas_fits(navigation) and navigation.location_label.text == initial.scene_name, "Navigation displays the selected route over the map")
	await click(navigation.next_button)
	var destination := navigation.route.selected_destination()
	check(destination != initial and navigation.destination_label.text == destination.scene_name, "Next updates the map and location details")
	await click(navigation.previous_button)
	check(navigation.route.selected_destination() == initial, "Previous restores the prior destination")
	phone._set_open(false, false)
	check(not navigation.can_process() and not (navigation.get_parent() as CanvasLayer).visible, "Closing the phone suspends and hides the expanded map")
	phone._set_open(true, false)
	check(navigation.back_button.has_focus() and navigation.can_process(), "Reopening the phone restores map and keyboard focus")
	await capture("phone-navigation")
	await click(navigation.back_button)
	check(phone.current_app_node == null and phone.phone_selected, "Navigation Back returns to the launcher")

	await click(phone.app_list.get_node("Inventory2"))
	var music := ModalService.holder as Control
	if music == null:
		check(false, "The phone opens Music")
		return
	check(canvas_fits(music) and music.title_label.text == "Skandal", "Music artwork fits with the selected track visible")
	var smaller_size := Vector2i(960, 540)
	get_window().content_scale_size = smaller_size
	await settle()
	check(canvas_fits(music) and get_viewport().get_visible_rect().encloses(music.play_button.get_global_rect()), "Music controls stay inside a smaller viewport")
	music.volume.value = 0
	await click(music.play_button)
	check(music.audio.playing and not music.audio.stream_paused, "Clicking Play starts the real audio stream")
	await capture("music-playing")
	await click(music.play_button)
	check(music.audio.stream_paused, "Clicking Pause suspends playback")
	await click(music.close_button)
	check(get_tree().current_scene == world and not get_tree().paused, "Music Back resumes the same world")

	phone._set_open(true, false)
	await settle()
	await click(phone.app_list.get_node("E-Hailing"))
	navigation = phone.current_app_node as NavigationApp
	if navigation == null:
		check(false, "Navigation reopens after Music")
		return
	await click(navigation.next_button)
	var expected_scene := navigation.route.selected_destination().scene.resource_path
	var requests: Array[String] = []
	var record_request := func(signal_name: String): requests.append(signal_name)
	Player_Global_Data.custom_signal_emitted.connect(record_request)
	await click(navigation.travel_button)
	while SceneManager.is_transitioning:
		await get_tree().process_frame
	Player_Global_Data.custom_signal_emitted.disconnect(record_request)
	check(requests.count("route_selected") == 1, "Head off announces the route once")
	check(get_tree().current_scene.scene_file_path == expected_scene, "Head off loads the selected destination")
