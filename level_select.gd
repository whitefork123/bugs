extends Control

const GAME_SCENE = "res://main.tscn"
const SECOND_LEVEL_SCENE = "res://level_2.tscn"
const FAR_BACKGROUND = preload("res://圖片/background/bg_far_seamless.png")
const MID_BACKGROUND = preload("res://圖片/background/下載.png")
const FRONT_BACKGROUND = preload("res://圖片/background/bg_front.png")
const PLAYER_PORTRAIT = preload("res://圖片/圖片/idel_1.png")
const PANEL_COLOR = Color(0.055, 0.075, 0.11, 0.94)
const BORDER_COLOR = Color(0.45, 0.68, 0.31, 1.0)
const TEXT_COLOR = Color(0.91, 0.96, 0.78, 1.0)
const MUTED_COLOR = Color(0.65, 0.75, 0.61, 1.0)
const ACCENT_COLOR = Color(0.62, 0.88, 0.28, 1.0)
const UI_BUTTON_AUDIO = preload("res://ui_button_audio.gd")
const LEVEL_SELECT_MUSIC: AudioStreamMP3 = preload("res://ncone-chiptune-garden-fight-535721.mp3")

var level_select_music: AudioStreamPlayer


func _ready():
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_interface()
	_start_level_select_music()
	queue_redraw()


func _start_level_select_music():
	var music_stream = LEVEL_SELECT_MUSIC.duplicate() as AudioStreamMP3
	music_stream.loop = true

	level_select_music = AudioStreamPlayer.new()
	level_select_music.name = "LevelSelectMusic"
	level_select_music.stream = music_stream
	level_select_music.bus = "Music"
	add_child(level_select_music)
	level_select_music.play()


func _draw():
	var viewport_scale = size / Vector2(1152, 648)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.8, 0.96, 1.0))
	draw_texture_rect(FAR_BACKGROUND, Rect2(Vector2(5, 210) * viewport_scale, size), false)
	draw_texture_rect(MID_BACKGROUND, Rect2(Vector2(2, 87) * viewport_scale, size), false)
	draw_texture_rect(FRONT_BACKGROUND, Rect2(Vector2(3, 47) * viewport_scale, size), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.035, 0.04, 0.32))

	var map_rect = Rect2(size.x * 0.035, size.y * 0.14, size.x * 0.70, size.y * 0.80)
	draw_rect(map_rect, Color(0.055, 0.10, 0.075, 0.68))

	draw_colored_polygon(PackedVector2Array([
		Vector2(map_rect.position.x, map_rect.position.y + map_rect.size.y * 0.23),
		Vector2(map_rect.position.x + map_rect.size.x * 0.31, map_rect.position.y),
		Vector2(map_rect.position.x + map_rect.size.x * 0.63, map_rect.position.y + map_rect.size.y * 0.08),
		Vector2(map_rect.position.x + map_rect.size.x, map_rect.position.y + map_rect.size.y * 0.35),
		Vector2(map_rect.position.x + map_rect.size.x * 0.82, map_rect.position.y + map_rect.size.y),
		Vector2(map_rect.position.x + map_rect.size.x * 0.28, map_rect.position.y + map_rect.size.y * 0.91),
		Vector2(map_rect.position.x, map_rect.position.y + map_rect.size.y * 0.72)
	]), Color(0.12, 0.21, 0.15, 0.58))

	var route = PackedVector2Array([
		Vector2(size.x * 0.18, size.y * 0.68),
		Vector2(size.x * 0.28, size.y * 0.61),
		Vector2(size.x * 0.40, size.y * 0.53),
		Vector2(size.x * 0.48, size.y * 0.42),
		Vector2(size.x * 0.61, size.y * 0.39),
		Vector2(size.x * 0.69, size.y * 0.27)
	])
	draw_polyline(route, Color(0.055, 0.075, 0.05, 0.95), 16.0, false)
	draw_polyline(route, Color(0.68, 0.62, 0.34, 1.0), 5.0, false)

	draw_rect(map_rect, BORDER_COLOR, false, 3.0)


func _build_interface():
	var title = _make_label("蟲林遠征", 30, ACCENT_COLOR)
	title.position = Vector2(34, 18)
	title.size = Vector2(360, 42)
	add_child(title)

	var subtitle = _make_label("選擇目的地，開始冒險", 15, MUTED_COLOR)
	subtitle.position = Vector2(36, 61)
	subtitle.size = Vector2(360, 26)
	add_child(subtitle)

	var player_portrait = TextureRect.new()
	player_portrait.texture = PLAYER_PORTRAIT
	player_portrait.position = Vector2(325, 10)
	player_portrait.size = Vector2(53, 98)
	player_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	player_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	player_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(player_portrait)

	var map_title = _make_label("世界地圖", 15, TEXT_COLOR)
	map_title.position = Vector2(size.x * 0.055, size.y * 0.16)
	map_title.size = Vector2(160, 26)
	add_child(map_title)

	var first_level = _make_button("第 1 關\n蟲林前哨", ACCENT_COLOR)
	first_level.anchor_left = 0.18
	first_level.anchor_top = 0.68
	first_level.anchor_right = 0.18
	first_level.anchor_bottom = 0.68
	first_level.offset_left = -72
	first_level.offset_top = -34
	first_level.offset_right = 72
	first_level.offset_bottom = 34
	first_level.pressed.connect(_start_first_level)
	add_child(first_level)

	var second_marker = _make_button("第 2 關\n沙漠金字塔", ACCENT_COLOR)
	second_marker.anchor_left = 0.48
	second_marker.anchor_top = 0.42
	second_marker.anchor_right = 0.48
	second_marker.anchor_bottom = 0.42
	second_marker.offset_left = -58
	second_marker.offset_top = -30
	second_marker.offset_right = 58
	second_marker.offset_bottom = 30
	second_marker.pressed.connect(_start_second_level)
	add_child(second_marker)

	var third_marker = _make_button("？？？\n未解鎖", MUTED_COLOR)
	third_marker.disabled = true
	third_marker.anchor_left = 0.69
	third_marker.anchor_top = 0.27
	third_marker.anchor_right = 0.69
	third_marker.anchor_bottom = 0.27
	third_marker.offset_left = -58
	third_marker.offset_top = -30
	third_marker.offset_right = 58
	third_marker.offset_bottom = 30
	add_child(third_marker)

	var detail_panel = PanelContainer.new()
	detail_panel.anchor_left = 0.76
	detail_panel.anchor_top = 0.18
	detail_panel.anchor_right = 0.96
	detail_panel.anchor_bottom = 0.88
	detail_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(detail_panel)

	var details = VBoxContainer.new()
	details.add_theme_constant_override("separation", 12)
	detail_panel.add_child(details)
	details.add_child(_make_label("已開放關卡", 14, ACCENT_COLOR))
	details.add_child(_make_label("第 1 關　蟲林前哨", 19, TEXT_COLOR))
	details.add_child(_make_label("第 2 關　沙漠金字塔", 19, TEXT_COLOR))
	details.add_child(_make_label("避開仙人掌，穿越金字塔。", 15, TEXT_COLOR))

	var start_hint = _make_label("點擊地圖上的關卡進入。", 13, MUTED_COLOR)
	start_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(start_hint)

	var footer = _make_label("點擊地圖標記開始", 13, MUTED_COLOR)
	footer.anchor_left = 0.76
	footer.anchor_top = 0.91
	footer.anchor_right = 0.96
	footer.anchor_bottom = 0.97
	add_child(footer)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String, text_color: Color) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(116, 60)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_disabled_color", MUTED_COLOR)
	button.add_theme_stylebox_override("normal", _panel_style())
	button.add_theme_stylebox_override("hover", _hover_style())
	button.add_theme_stylebox_override("pressed", _hover_style())
	button.add_theme_stylebox_override("disabled", _panel_style())
	button.pressed.connect(UI_BUTTON_AUDIO.play)
	return button


func _panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.border_color = BORDER_COLOR
	style.set_border_width_all(3)
	style.set_content_margin_all(14)
	return style


func _hover_style() -> StyleBoxFlat:
	var style = _panel_style()
	style.bg_color = Color(0.12, 0.21, 0.13, 1.0)
	style.border_color = ACCENT_COLOR
	return style


func _start_first_level():
	var error = get_tree().change_scene_to_file(GAME_SCENE)
	if error != OK:
		push_error("無法載入第 1 關：%s" % error_string(error))


func _start_second_level():
	var error = get_tree().change_scene_to_file(SECOND_LEVEL_SCENE)
	if error != OK:
		push_error("無法載入第 2 關：%s" % error_string(error))
