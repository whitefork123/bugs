extends CanvasLayer

const PANEL_COLOR = Color(0.055, 0.075, 0.11, 0.94)
const BORDER_COLOR = Color(0.45, 0.68, 0.31, 1.0)
const TEXT_COLOR = Color(0.91, 0.96, 0.78, 1.0)
const MUTED_TEXT_COLOR = Color(0.65, 0.75, 0.61, 1.0)
const GREEN_COLOR = Color(0.62, 0.88, 0.28, 1.0)
const RED_COLOR = Color(0.91, 0.31, 0.28, 1.0)
const LEVEL_SELECT_SCENE = "res://level_select.tscn"
const FAILURE_SOUND: AudioStreamMP3 = preload("res://mori_sound-fx-loose-cartoon-521523.mp3")
const VICTORY_FANFARE: AudioStreamMP3 = preload("res://freesound_community-success-fanfare-trumpets-6185.mp3")
const UI_BUTTON_AUDIO = preload("res://ui_button_audio.gd")

var player: Node
var player_health_bar: ProgressBar
var stamina_bar: ProgressBar
var dash_label: Label
var player_panel: PanelContainer
var boss_panel: PanelContainer
var boss_name_label: Label
var boss_health_bar: ProgressBar
var level_progress_label: Label
var level_progress_bar: ProgressBar
var defeated_boss_count = 0
var pause_overlay: ColorRect
var pause_button: Button
var victory_overlay: ColorRect
var death_overlay: ColorRect
var level_complete = false
var level_failed = false
var failure_sound_player: AudioStreamPlayer
var victory_sound_player: AudioStreamPlayer


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	player = get_parent().get_node_or_null("螳螂")

	_build_player_hud()
	_build_boss_hud()
	_build_pause_menu()
	_build_victory_screen()
	_build_death_screen()
	_connect_level_progress()


func _process(_delta):
	_update_player_hud()
	_update_boss_hud()


func _unhandled_input(event):
	if not level_complete and not level_failed and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		UI_BUTTON_AUDIO.play()
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _build_player_hud():
	var stamina_node = get_node_or_null("StaminaBar") as ProgressBar
	dash_label = get_node_or_null("DashCooldownText") as Label

	player_panel = _make_panel("PlayerHUD", Vector2(320, 148))
	player_panel.anchor_top = 1.0
	player_panel.anchor_bottom = 1.0
	player_panel.offset_left = 22
	player_panel.offset_top = -170
	player_panel.offset_right = 342
	player_panel.offset_bottom = -22

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	player_panel.add_child(layout)

	var title = _make_label("PLAYER STATUS", 17, GREEN_COLOR)
	layout.add_child(title)

	var health_row = HBoxContainer.new()
	health_row.add_theme_constant_override("separation", 8)
	layout.add_child(health_row)
	health_row.add_child(_make_label("HP", 13, TEXT_COLOR, 58))
	player_health_bar = _make_bar(RED_COLOR)
	health_row.add_child(player_health_bar)

	var stamina_row = HBoxContainer.new()
	stamina_row.add_theme_constant_override("separation", 8)
	layout.add_child(stamina_row)
	stamina_row.add_child(_make_label("STAMINA", 13, TEXT_COLOR, 58))

	if stamina_node != null:
		stamina_bar = stamina_node
		stamina_bar.reparent(stamina_row)
		stamina_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		stamina_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stamina_bar.custom_minimum_size = Vector2(0, 20)
		stamina_bar.show_percentage = false
		_style_bar(stamina_bar, GREEN_COLOR)

	if dash_label != null:
		dash_label.reparent(layout)
		dash_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		dash_label.add_theme_color_override("font_color", TEXT_COLOR)
		dash_label.add_theme_font_size_override("font_size", 13)


func _build_boss_hud():
	boss_panel = _make_panel("BossHUD", Vector2(420, 82))
	boss_panel.anchor_left = 0.5
	boss_panel.anchor_right = 0.5
	boss_panel.offset_left = -210
	boss_panel.offset_top = 18
	boss_panel.offset_right = 210
	boss_panel.offset_bottom = 100
	boss_panel.visible = false

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	boss_panel.add_child(layout)

	boss_name_label = _make_label("BOSS", 17, GREEN_COLOR)
	boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(boss_name_label)

	boss_health_bar = _make_bar(RED_COLOR)
	boss_health_bar.custom_minimum_size = Vector2(0, 22)
	layout.add_child(boss_health_bar)


func move_player_hud_to_top_left():
	player_panel.anchor_left = 0.0
	player_panel.anchor_top = 0.0
	player_panel.anchor_right = 0.0
	player_panel.anchor_bottom = 0.0
	player_panel.offset_left = 22.0
	player_panel.offset_top = 18.0
	player_panel.offset_right = 342.0
	player_panel.offset_bottom = 166.0


func _connect_level_progress():
	if player != null and player.has_signal("death_animation_finished"):
		player.connect("death_animation_finished", _show_death_screen)

	if get_parent().get("level_variant") == "desert":
		return

	var first_boss = get_parent().get_node_or_null("boss")
	if first_boss != null and first_boss.has_signal("enemy_died"):
		first_boss.connect("enemy_died", _on_boss_defeated)

	var dragonfly = get_parent().get_node_or_null("蜻蜓")
	if dragonfly != null and dragonfly.has_signal("boss_defeated"):
		dragonfly.connect("boss_defeated", _on_boss_defeated)


func _build_pause_menu():
	pause_button = Button.new()
	pause_button.text = "PAUSE"
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -126
	pause_button.offset_top = 22
	pause_button.offset_right = -22
	pause_button.offset_bottom = 60
	pause_button.add_theme_font_size_override("font_size", 14)
	_style_button(pause_button)
	pause_button.pressed.connect(_toggle_pause)
	add_child(pause_button)

	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0.015, 0.025, 0.035, 0.78)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.visible = false
	add_child(pause_overlay)

	var panel = _make_panel("PauseMenu", Vector2(420, 570))
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -210
	panel.offset_top = -285
	panel.offset_right = 210
	panel.offset_bottom = 285
	panel.z_index = 1
	panel.reparent(pause_overlay, false)

	var layout = VBoxContainer.new()
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 12)
	panel.add_child(layout)
	var title = _make_label("PAUSED", 22, GREEN_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)

	layout.add_child(_make_label("CONTROLS", 15, GREEN_COLOR))
	var instructions = _make_label(
		"A / D    MOVE       SPACE   JUMP\nJ          ATTACK     W / A / S / D   AIM\nSHIFT   GUARD       CTRL    DASH\nESC     RESUME",
		13,
		TEXT_COLOR
	)
	instructions.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	instructions.add_theme_constant_override("shadow_offset_x", 1)
	instructions.add_theme_constant_override("shadow_offset_y", 1)
	layout.add_child(instructions)

	layout.add_child(_make_label("LEVEL", 15, GREEN_COLOR))
	layout.add_child(_make_label(str(get_parent().get("level_title")), 15, TEXT_COLOR))
	level_progress_label = _make_label("首領進度  0 / 2", 13, TEXT_COLOR)
	layout.add_child(level_progress_label)
	level_progress_bar = _make_bar(GREEN_COLOR)
	level_progress_bar.max_value = 2
	level_progress_bar.custom_minimum_size = Vector2(0, 14)
	layout.add_child(level_progress_bar)

	layout.add_child(_make_label("音量", 15, GREEN_COLOR))
	_add_volume_control(layout, "主音量", "Master")
	_add_volume_control(layout, "背景音樂", "Music")
	_add_volume_control(layout, "音效", "SFX")

	var resume_button = Button.new()
	resume_button.text = "RESUME"
	_style_button(resume_button)
	resume_button.pressed.connect(_toggle_pause)
	layout.add_child(resume_button)

	var restart_button = Button.new()
	restart_button.text = "RESTART"
	_style_button(restart_button)
	restart_button.pressed.connect(_restart_game)
	layout.add_child(restart_button)

	var level_select_button = Button.new()
	level_select_button.text = "重新選擇關卡"
	_style_button(level_select_button)
	level_select_button.pressed.connect(_return_to_level_select)
	layout.add_child(level_select_button)

	pause_overlay.visible = false
	assert(panel.get_parent() == pause_overlay)


func _add_volume_control(layout: VBoxContainer, title: String, bus_name: String):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		push_error("找不到音訊匯流排：%s" % bus_name)
		return

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_make_label(title, 13, TEXT_COLOR, 90))

	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(120, 20)

	var value_label = _make_label("", 13, TEXT_COLOR, 42)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value = roundi(
		db_to_linear(AudioServer.get_bus_volume_db(bus_index)) * 100.0
	)
	value_label.text = "%d%%" % roundi(slider.value)
	slider.value_changed.connect(_on_volume_changed.bind(bus_name, value_label))

	row.add_child(slider)
	row.add_child(value_label)
	layout.add_child(row)


func _on_volume_changed(value: float, bus_name: String, value_label: Label):
	var bus_index = AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		push_error("找不到音訊匯流排：%s" % bus_name)
		return

	value_label.text = "%d%%" % roundi(value)
	AudioServer.set_bus_volume_db(
		bus_index,
		linear_to_db(maxf(value / 100.0, 0.0001))
	)


func _update_player_hud():
	if not is_instance_valid(player):
		return

	var health = float(player.get("health"))
	var max_health = float(player.get("max_health"))
	player_health_bar.max_value = max_health
	player_health_bar.value = health

	var world_health_bar = player.get_node_or_null("blood")
	if world_health_bar != null:
		world_health_bar.hide()


func _update_boss_hud():
	var active_boss: Node
	for candidate in get_tree().get_nodes_in_group("boss"):
		if candidate.is_queued_for_deletion():
			continue
		if candidate is CanvasItem and not candidate.is_visible_in_tree():
			continue
		active_boss = candidate
		break

	boss_panel.visible = active_boss != null
	if active_boss == null:
		return

	var max_health = float(active_boss.get("max_health"))
	boss_name_label.text = "BOSS  /  " + str(active_boss.name).to_upper()
	boss_health_bar.max_value = max_health
	boss_health_bar.value = float(active_boss.get("health"))

	var world_health_bar = active_boss.get_node_or_null("ProgressBar")
	if world_health_bar != null:
		world_health_bar.hide()


func _on_boss_defeated():
	defeated_boss_count = mini(defeated_boss_count + 1, 2)
	level_progress_bar.value = defeated_boss_count

	if defeated_boss_count >= 2:
		level_progress_label.text = "關卡完成！"
		_show_victory_screen()
	else:
		level_progress_label.text = "首領進度  %d / 2" % defeated_boss_count


func _build_victory_screen():
	victory_overlay = ColorRect.new()
	victory_overlay.name = "VictoryOverlay"
	victory_overlay.color = Color(0.015, 0.025, 0.035, 0.84)
	victory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	victory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	victory_overlay.visible = false
	victory_overlay.z_index = 10
	add_child(victory_overlay)

	var panel = _make_panel("VictoryPanel", Vector2(440, 290))
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -220
	panel.offset_top = -145
	panel.offset_right = 220
	panel.offset_bottom = 145
	panel.reparent(victory_overlay, false)

	var layout = VBoxContainer.new()
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 14)
	panel.add_child(layout)

	var title = _make_label("關卡完成！", 28, GREEN_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)

	var result = _make_label("首領已全數擊敗", 16, TEXT_COLOR)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(result)

	var replay_button = Button.new()
	replay_button.text = "再玩一次"
	_style_button(replay_button)
	replay_button.pressed.connect(_restart_game)
	layout.add_child(replay_button)

	var level_select_button = Button.new()
	level_select_button.text = "返回選關"
	_style_button(level_select_button)
	level_select_button.pressed.connect(_return_to_level_select)
	layout.add_child(level_select_button)


func _build_death_screen():
	death_overlay = ColorRect.new()
	death_overlay.name = "DeathOverlay"
	death_overlay.color = Color(0.015, 0.025, 0.035, 0.84)
	death_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	death_overlay.visible = false
	death_overlay.z_index = 10
	add_child(death_overlay)

	var panel = _make_panel("DeathPanel", Vector2(440, 290))
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -220
	panel.offset_top = -145
	panel.offset_right = 220
	panel.offset_bottom = 145
	panel.reparent(death_overlay, false)

	var layout = VBoxContainer.new()
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 14)
	panel.add_child(layout)

	var title = _make_label("你已陣亡", 28, RED_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)

	var result = _make_label("再試一次，擊敗首領！", 16, TEXT_COLOR)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(result)

	var replay_button = Button.new()
	replay_button.text = "重新挑戰"
	_style_button(replay_button)
	replay_button.pressed.connect(_restart_game)
	layout.add_child(replay_button)

	var level_select_button = Button.new()
	level_select_button.text = "返回選關"
	_style_button(level_select_button)
	level_select_button.pressed.connect(_return_to_level_select)
	layout.add_child(level_select_button)


func _show_victory_screen():
	if level_complete or level_failed:
		return

	level_complete = true
	pause_overlay.hide()
	pause_button.hide()
	victory_overlay.show()

	victory_sound_player = AudioStreamPlayer.new()
	victory_sound_player.name = "VictoryFanfare"
	victory_sound_player.process_mode = Node.PROCESS_MODE_ALWAYS
	victory_sound_player.stream = VICTORY_FANFARE
	victory_sound_player.bus = "SFX"
	add_child(victory_sound_player)
	victory_sound_player.play()

	get_tree().paused = true


func _show_death_screen():
	if level_complete or level_failed:
		return

	level_failed = true
	pause_overlay.hide()
	pause_button.hide()
	death_overlay.show()

	failure_sound_player = AudioStreamPlayer.new()
	failure_sound_player.name = "FailureSound"
	failure_sound_player.process_mode = Node.PROCESS_MODE_ALWAYS
	failure_sound_player.stream = FAILURE_SOUND
	failure_sound_player.bus = "SFX"
	add_child(failure_sound_player)
	failure_sound_player.play()

	get_tree().paused = true


func _toggle_pause():
	if level_complete or level_failed:
		return

	var paused = not get_tree().paused
	get_tree().paused = paused
	pause_overlay.visible = paused
	pause_button.text = "RESUME" if paused else "PAUSE"


func _restart_game():
	get_tree().paused = false
	get_tree().reload_current_scene()


func _return_to_level_select():
	get_tree().paused = false
	var error = get_tree().change_scene_to_file(LEVEL_SELECT_SCENE)
	if error != OK:
		push_error("無法載入選關畫面：%s（錯誤碼 %d）" % [LEVEL_SELECT_SCENE, error])


func _make_panel(panel_name: String, minimum_size: Vector2) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.name = panel_name
	panel.custom_minimum_size = minimum_size
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	return panel


func _make_label(text: String, font_size: int, color: Color, min_width: float = 0.0) -> Label:
	var label = Label.new()
	label.text = text
	label.custom_minimum_size.x = min_width
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _make_bar(fill_color: Color) -> ProgressBar:
	var bar = ProgressBar.new()
	bar.min_value = 0
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 20)
	_style_bar(bar, fill_color)
	return bar


func _style_bar(bar: ProgressBar, fill_color: Color):
	var background = StyleBoxFlat.new()
	background.bg_color = Color(0.12, 0.16, 0.19, 1.0)
	background.set_border_width_all(2)
	background.border_color = Color(0.25, 0.34, 0.31, 1.0)

	var fill = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_border_width_all(1)
	fill.border_color = Color(0.9, 0.97, 0.69, 0.9)
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)


func _panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.set_border_width_all(3)
	style.border_color = BORDER_COLOR
	style.set_content_margin_all(11)
	return style


func _style_button(button: Button):
	button.custom_minimum_size = Vector2(0, 38)
	button.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(UI_BUTTON_AUDIO.play)

	var normal = _panel_style()
	var hover = _panel_style()
	hover.bg_color = Color(0.12, 0.19, 0.13, 1.0)
	var pressed = _panel_style()
	pressed.bg_color = Color(0.2, 0.31, 0.18, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
