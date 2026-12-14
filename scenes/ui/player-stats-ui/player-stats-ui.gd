class_name UserStatsUI extends PhoneAppPage

const FALLBACK_SPELL_ICON := preload("res://assets/temp/temp-mana.png")

@onready var layout: Control = $Layout
@onready var profile_name: Label = $Layout/Label
@onready var details_scroll: ScrollContainer = %StatsScroll
@onready var progression_scroll: ScrollContainer = %ProgressionScroll
@onready var spell_icons: HFlowContainer = %SpellIcons

var role_label: Label
var mood_label: Label
var level_label: Label
var currency_label: Label
var status_label: Label
var health_bar: ProgressBar
var mana_bar: ProgressBar
var health_label: Label
var mana_label: Label
var dash_label: Label
var academic_labels: Array[Label] = []
var completed_label: Label
var chapter_label: Label
var mission_label: Label
var objectives_label: Label
var active_scroll: ScrollContainer
var _elapsed := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	resized.connect(_fit_layout)
	_fit_layout()
	close_button = $Layout/Button
	close_button.pressed.connect(_on_back_button_pressed)
	close_button.call_deferred("grab_focus")

	var stats := _scroll_content(details_scroll)
	role_label = _field(stats, "Role")
	level_label = _field(stats, "Level")
	currency_label = _field(stats, "Wallet")
	health_label = _field(stats, "Health")
	health_bar = _bar(stats, Color("4b8c76"))
	mana_label = _field(stats, "Mana")
	mana_bar = _bar(stats, Color("577c9e"))
	dash_label = _field(stats, "Dash charges")
	mood_label = _field(stats, "Mood")
	status_label = _field(stats, "Status")
	for title in ["Field", "Major", "Minor"]:
		academic_labels.append(_field(stats, title))
	completed_label = _field(stats, "Completed")

	var progression := _scroll_content(progression_scroll)
	chapter_label = _wrapped_label(progression, 20, MUTED)
	mission_label = _wrapped_label(progression, 30)
	progression.add_child(text("Key objectives", 22))
	objectives_label = _wrapped_label(progression, 21)
	active_scroll = details_scroll
	Player_Global_Data.spells_updated.connect(_refresh_spells)
	Player_Global_Data.goals_changed.connect(_refresh_progression.unbind(1))
	StoryDirector.story_state_changed.connect(_refresh_progression)
	_refresh_stats()
	_refresh_spells()
	_refresh_progression()

func _fit_layout() -> void:
	var factor := minf(size.x / layout.size.x, size.y / layout.size.y)
	layout.scale = Vector2.ONE * factor
	layout.position = (size - layout.size * factor) * 0.5

func _scroll_content(scroll: ScrollContainer) -> VBoxContainer:
	var content := column(8)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return content

func _wrapped_label(parent: Container, font_size: int, color: Color = INK) -> Label:
	var label := text("", font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _field(parent: Container, title: String) -> Label:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var key := text(title, 20, MUTED)
	row.add_theme_constant_override("separation", 12)
	key.custom_minimum_size.x = 152
	row.add_child(key)
	return _wrapped_label(row, 21)

func _bar(parent: Container, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 7
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.2:
		_elapsed = 0.0
		_refresh_stats()

func _refresh_stats() -> void:
	var data := Player_Global_Data
	var actor := Player_Manager.get_local_player() as Player
	var dash_max := actor.get_max_dash_charges() if actor else data.MAX_DASH_CHARGES
	profile_name.text = data.p_name if not data.p_name.is_empty() else "Yan"
	profile_name.tooltip_text = profile_name.text
	role_label.text = data.p_role if not data.p_role.is_empty() else "—"
	mood_label.text = data.p_mood if not data.p_mood.is_empty() else "—"
	level_label.text = "%d · %.0f XP" % [data.player_level, data.player_exp]
	currency_label.text = "RM %.2f" % data.p_curr_ringgit
	status_label.text = "Casting" if data.is_casting else ("In combat" if data.combat_mode else "Exploring")
	health_label.text = "%d / %d" % [data.p_curr_health, data.p_max_health]
	health_bar.max_value = maxi(1, data.p_max_health)
	health_bar.value = data.p_curr_health
	mana_label.text = "%.0f / %.0f" % [data.p_curr_mana, data.p_max_mana]
	mana_bar.max_value = maxf(1.0, data.p_max_mana)
	mana_bar.value = data.p_curr_mana
	dash_label.text = "%d / %d" % [data.current_dash_charges, dash_max]
	var academic := [data.current_field, data.current_major, data.current_minor]
	for i in academic.size():
		academic_labels[i].text = academic[i] if not academic[i].is_empty() else "—"
	completed_label.text = "%d quests · %d subjects" % [data.completed_quests.size(), data.completed_subjects.size()]

func _refresh_spells() -> void:
	for child in spell_icons.get_children():
		spell_icons.remove_child(child)
		child.queue_free()
	for spell in Player_Global_Data.equipped_spells:
		if spell == null:
			continue
		var icon := TextureRect.new()
		icon.texture = spell.spell_icon if spell.spell_icon else FALLBACK_SPELL_ICON
		icon.tooltip_text = spell.spell_name
		icon.accessibility_name = spell.spell_name
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spell_icons.add_child(icon)
	if spell_icons.get_child_count() == 0:
		spell_icons.add_child(text("No spells equipped.", 20, MUTED))

func _refresh_progression() -> void:
	var stage := StoryDirector.get_stage(StoryDirector.get_current_stage_id())
	var chapter := StoryDirector.get_chapter(StoryDirector.get_current_chapter_id())
	chapter_label.text = chapter.chapter_name if chapter else ""
	chapter_label.visible = not chapter_label.text.is_empty()
	mission_label.text = stage.display_name if stage else "No current story mission"
	var story_objective := StoryDirector.get_current_objective()
	var objectives: PackedStringArray = []
	if not story_objective.is_empty():
		objectives.append(story_objective)
	for goal in Player_Global_Data.active_goals:
		if not goal.is_empty() and goal != "Main Story: " + story_objective and not objectives.has(goal):
			objectives.append(goal)
	objectives_label.text = "\n\n".join(objectives) if not objectives.is_empty() else "No active objectives."

func _input(event: InputEvent) -> void:
	super._input(event)
	if get_viewport().is_input_handled() or not active_scroll:
		return
	if event.is_action_pressed("ui_left"):
		active_scroll = details_scroll
		active_scroll.grab_focus()
	elif event.is_action_pressed("ui_right"):
		active_scroll = progression_scroll
		active_scroll.grab_focus()
	elif event.is_action_pressed("ui_down"):
		active_scroll.scroll_vertical += 70
	elif event.is_action_pressed("ui_up"):
		active_scroll.scroll_vertical -= 70
	elif event.is_action_pressed("ui_page_down"):
		active_scroll.scroll_vertical += int(active_scroll.size.y)
	elif event.is_action_pressed("ui_page_up"):
		active_scroll.scroll_vertical -= int(active_scroll.size.y)
	else:
		return
	get_viewport().set_input_as_handled()
