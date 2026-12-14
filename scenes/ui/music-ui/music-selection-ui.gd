extends PhoneAppPage

@export var artwork: Texture2D
const PAPER_INK := Color("4d2429")
@export var tracks: Array[AudioStream] = [preload("res://assets/audio/music/aku-skandal.mp3")]
@export var track_titles: PackedStringArray = ["Skandal"]
@export var track_artists: PackedStringArray = ["Hujan"]
var audio: AudioStreamPlayer
var current_index := 0
var play_button: Button
var previous_button: Button
var next_button: Button
var seek: HSlider
var volume: HSlider
var elapsed_label: Label
var duration_label: Label
var title_label: Label
var artist_label: Label
var state_label: Label
var library: VBoxContainer
var record: RecordArt
class RecordArt extends Control:
	var playing := false
	var angle := 0.0
	func _process(delta: float) -> void:
		if playing: angle += delta*.35; queue_redraw()
	func _draw() -> void:
		var center := size*.5; var radius := minf(size.x,size.y)*.47
		draw_circle(center,radius,Color("101e27"))
		for ratio in [.95,.84,.72,.6]: draw_arc(center,radius*ratio,0,TAU,80,Color("3c5661"),1,true)
		draw_circle(center,radius*.3,Color("b4cfb3")); draw_circle(center,radius*.055,Color("1d3039"))
		draw_line(center+Vector2.from_angle(angle)*radius*.36,center+Vector2.from_angle(angle)*radius*.85,Color("71918e"),2,true)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = preload("res://assets/styles/inventory-theme.tres")
	var canvas := SketchCanvas.mount(self, artwork)
	var world := get_tree().current_scene
	if world == null: world = self
	audio = world.get_node_or_null("PhoneMusicPlayer") as AudioStreamPlayer
	if audio == null:
		audio = AudioStreamPlayer.new(); audio.name = "PhoneMusicPlayer"; audio.process_mode = Node.PROCESS_MODE_ALWAYS; audio.volume_db = linear_to_db(.45); world.add_child(audio)
	audio.finished.connect(_on_track_finished)
	for i in tracks.size():
		if tracks[i] != null and tracks[i] == audio.stream: current_index = i; break
	var library_panel := _paper(canvas, Rect2(55, 200, 352, 803))
	var library_body := column(12)
	library_panel.add_child(library_body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	library_body.add_child(scroll)
	library = column(12)
	library.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(library)
	for i in tracks.size():
		var song := action("%s\n%s" % [_title(i), _artist(i)], _select.bind(i))
		song.alignment = HORIZONTAL_ALIGNMENT_LEFT
		song.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		song.toggle_mode = true
		song.custom_minimum_size.y = 160
		song.add_theme_font_size_override("font_size", 28)
		song.disabled = tracks[i] == null
		library.add_child(song)
	if tracks.is_empty():
		var empty := text(tr("No tracks in your library."), 28, PAPER_INK)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		library.add_child(empty)

	record = RecordArt.new()
	_paper(canvas, Rect2(525, 38, 348, 352)).add_child(record)
	var track_details := column(4)
	_paper(canvas, Rect2(462, 389, 438, 156)).add_child(track_details)
	state_label = text("", 20, PAPER_INK)
	track_details.add_child(state_label)
	title_label = text("", 32, PAPER_INK)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.max_lines_visible = 2
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	track_details.add_child(title_label)
	artist_label = text("", 24, PAPER_INK)
	artist_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	track_details.add_child(artist_label)

	close_button = _sketch_button(canvas, tr("Back"), Rect2(1688, 60, 178, 179), _on_back_button_pressed)
	next_button = _sketch_button(canvas, tr("Next"), Rect2(1687, 448, 183, 122), _change.bind(1))
	play_button = _sketch_button(canvas, tr("Play"), Rect2(1695, 593, 177, 133), _toggle_play)
	previous_button = _sketch_button(canvas, tr("Previous"), Rect2(1702, 741, 164, 130), _change.bind(-1))

	var controls := column(14)
	_paper(canvas, Rect2(454, 574, 414, 197)).add_child(controls)
	seek = HSlider.new()
	seek.accessibility_name = tr("Playback position")
	seek.step = .1
	seek.custom_minimum_size.y = 30
	controls.add_child(seek)
	seek.value_changed.connect(_seek)
	var times := HBoxContainer.new()
	controls.add_child(times)
	elapsed_label = text("0:00", 23, PAPER_INK)
	elapsed_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	times.add_child(elapsed_label)
	duration_label = text("0:00", 23, PAPER_INK)
	times.add_child(duration_label)
	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 14)
	controls.add_child(volume_row)
	volume_row.add_child(text(tr("Volume"), 23, PAPER_INK))
	volume = HSlider.new()
	volume.accessibility_name = tr("Volume")
	volume.max_value = 1
	volume.step = .01
	volume.value = db_to_linear(audio.volume_db)
	volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_row.add_child(volume)
	volume.value_changed.connect(func(value): audio.volume_db = linear_to_db(maxf(.0001, value)))
	_refresh_track()
	close_button.grab_focus()

func _paper(canvas: Control, bounds: Rect2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", SketchCanvas.paper(Color.WHITE))
	SketchCanvas.place(canvas, panel, bounds)
	return panel

func _sketch_button(canvas: Control, caption: String, bounds: Rect2, callback: Callable) -> Button:
	var button := action(caption, callback)
	button.add_theme_font_size_override("font_size", 30)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	SketchCanvas.place(canvas, button, bounds)
	return button

func _title(index: int) -> String:
	if index < track_titles.size() and not track_titles[index].is_empty(): return track_titles[index]
	return tracks[index].resource_path.get_file().get_basename().replace("-"," ").capitalize() if tracks[index] else "Unavailable track"
func _artist(index: int) -> String:
	return track_artists[index] if index < track_artists.size() else ""
func _select(index: int) -> void:
	if index < 0 or index >= tracks.size() or tracks[index] == null: return
	var continue_playing := audio.playing and not audio.stream_paused
	current_index = index
	if audio.stream != tracks[index]:
		audio.stop(); audio.stream_paused = false; audio.remove_meta("phone_seek"); audio.stream = tracks[index]
		seek.set_value_no_signal(0)
		if continue_playing: audio.play()
	_refresh_track()
func _refresh_track() -> void:
	var available := current_index >= 0 and current_index < tracks.size() and tracks[current_index] != null
	if available:
		if audio.stream == null: audio.stream = tracks[current_index]
		title_label.text = _title(current_index); title_label.tooltip_text = title_label.text; artist_label.text = _artist(current_index); seek.max_value = maxf(1,tracks[current_index].get_length()); duration_label.text = _time(tracks[current_index].get_length())
	else: title_label.text = "Your soundtrack starts here"; artist_label.text = "No playable tracks"; duration_label.text = "0:00"
	seek.editable = available; play_button.disabled = not available; volume.editable = available
	previous_button.disabled = tracks.size() < 2; next_button.disabled = tracks.size() < 2
	for i in library.get_child_count():
		if library.get_child(i) is Button: library.get_child(i).set_pressed_no_signal(i == current_index)
	if audio.has_meta("phone_seek"): seek.set_value_no_signal(float(audio.get_meta("phone_seek")))
	elif audio.playing: seek.set_value_no_signal(audio.get_playback_position())
	_update_playback()
func _toggle_play() -> void:
	if current_index < 0 or current_index >= tracks.size() or tracks[current_index] == null: return
	if audio.stream != tracks[current_index]: audio.stop(); audio.stream = tracks[current_index]
	if audio.stream_paused:
		audio.stream_paused = false
		if audio.has_meta("phone_seek"):
			audio.play(float(audio.get_meta("phone_seek"))); audio.remove_meta("phone_seek")
	elif audio.playing: audio.stream_paused = true
	else:
		audio.play(seek.value); audio.remove_meta("phone_seek")
	_update_playback()
func _change(direction: int) -> void:
	if tracks.size() > 1: _select(posmod(current_index+direction,tracks.size()))
func _seek(value: float) -> void:
	if audio.playing and not audio.stream_paused: audio.seek(value)
	else: audio.set_meta("phone_seek",value)
	elapsed_label.text = _time(value)
func _process(_delta: float) -> void:
	if not is_instance_valid(audio) or play_button == null: return
	_update_playback()
	if audio.playing and not audio.stream_paused and not seek.has_focus(): seek.set_value_no_signal(audio.get_playback_position())
	elapsed_label.text = _time(audio.get_playback_position() if audio.playing and not audio.stream_paused else seek.value)
func _update_playback() -> void:
	var playing := audio.playing and not audio.stream_paused
	play_button.text = tr("Pause") if playing else tr("Play")
	state_label.text = "NOW PLAYING" if playing else ("PAUSED" if audio.stream_paused else "READY TO PLAY")
	record.playing = playing
func _time(seconds: float) -> String:
	var whole := maxi(0,int(seconds)); return "%d:%02d" % [whole/60,whole%60]

func _on_track_finished() -> void:
	audio.remove_meta("phone_seek")
	seek.set_value_no_signal(0)
	elapsed_label.text = "0:00"
	_update_playback()
