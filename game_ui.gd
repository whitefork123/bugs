extends CanvasLayer

const PANEL_COLOR = Color(0.055, 0.075, 0.11, 0.94)
const BORDER_COLOR = Color(0.45, 0.68, 0.31, 1.0)
const TEXT_COLOR = Color(0.91, 0.96, 0.78, 1.0)
const MUTED_TEXT_COLOR = Color(0.65, 0.75, 0.61, 1.0)
const GREEN_COLOR = Color(0.62, 0.88, 0.28, 1.0)
const RED_COLOR = Color(0.91, 0.31, 0.28, 1.0)

var player: Node
var player_health_bar: ProgressBar
var stamina_bar: ProgressBar
var dash_label: Label
var boss_panel: PanelContainer
var boss_name_label: Label
var boss_health_bar: ProgressBar
var level_progress_label: Label
var level_progress_bar: ProgressBar
var defeated_boss_count = 0
var pause_overlay: ColorRect
var pause_button: Button


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	player = get_parent().get_node_or_null("螳螂")

	_build_player_hud()
	_build_boss_hud()
	_build_pause_menu()
	_connect_level_progress()


func _process(_delta):
	_update_player_hud()
	_update_boss_hud()


func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _build_player_hud():
	var stamina_node = get_node_or_null("StaminaBar") as ProgressBar
	dash_label = get_node_or_null("DashCooldownText") as Label

	var panel = _make_panel("PlayerHUD", Vector2(320, 148))
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 22
	panel.offset_top = -170
	panel.offset_right = 342
	panel.offset_bottom = -22

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	panel.add_child(layout)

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


func _connect_level_progress():
	var first_boss = get_parent().get_node_or_null("boss")
	if first_boss != null and first_boss.has_signal("enemy_died"):
		first_boss.connect("enemy_died", _on_boss_defeated)

	var dragonfly = get_parent().get_node_or_null("蜻蜓")
	if dragonfly != null:
		dragonfly.tree_exited.connect(_on_boss_defeated)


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

	var panel = _make_panel("PauseMenu", Vector2(380, 420))
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -190
	panel.offset_top = -210
	panel.offset_right = 190
	panel.offset_bottom = 210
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
	layout.add_child(_make_label("第 1 關：蟲林前哨", 15, TEXT_COLOR))
	level_progress_label = _make_label("首領進度  0 / 2", 13, TEXT_COLOR)
	layout.add_child(level_progress_label)
	level_progress_bar = _make_bar(GREEN_COLOR)
	level_progress_bar.max_value = 2
	level_progress_bar.custom_minimum_size = Vector2(0, 14)
	layout.add_child(level_progress_bar)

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

	pause_overlay.visible = false
	assert(panel.get_parent() == pause_overlay)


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
	else:
		level_progress_label.text = "首領進度  %d / 2" % defeated_boss_count


func _toggle_pause():
	var paused = not get_tree().paused
	get_tree().paused = paused
	pause_overlay.visible = paused
	pause_button.text = "RESUME" if paused else "PAUSE"


func _restart_game():
	get_tree().paused = false
	get_tree().reload_current_scene()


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

	var normal = _panel_style()
	var hover = _panel_style()
	hover.bg_color = Color(0.12, 0.19, 0.13, 1.0)
	var pressed = _panel_style()
	pressed.bg_color = Color(0.2, 0.31, 0.18, 1.0)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
