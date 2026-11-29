extends Control

const GAME_SCENE = "res://main.tscn"
const SECOND_LEVEL_SCENE = "res://level_2.tscn"
const PANEL_COLOR = Color(0.055, 0.08, 0.10, 0.96)
const BORDER_COLOR = Color(0.47, 0.68, 0.34, 1.0)
const TEXT_COLOR = Color(0.92, 0.96, 0.79, 1.0)
const MUTED_COLOR = Color(0.62, 0.71, 0.61, 1.0)
const ACCENT_COLOR = Color(0.67, 0.91, 0.34, 1.0)


func _ready():
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_interface()
	queue_redraw()


func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.045, 0.055, 1.0))

	var map_rect = Rect2(size.x * 0.035, size.y * 0.14, size.x * 0.70, size.y * 0.80)
	draw_rect(map_rect, Color(0.08, 0.14, 0.12, 1.0))

	draw_colored_polygon(PackedVector2Array([
		Vector2(map_rect.position.x, map_rect.position.y + map_rect.size.y * 0.23),
		Vector2(map_rect.position.x + map_rect.size.x * 0.31, map_rect.position.y),
		Vector2(map_rect.position.x + map_rect.size.x * 0.63, map_rect.position.y + map_rect.size.y * 0.08),
		Vector2(map_rect.position.x + map_rect.size.x, map_rect.position.y + map_rect.size.y * 0.35),
		Vector2(map_rect.position.x + map_rect.size.x * 0.82, map_rect.position.y + map_rect.size.y),
		Vector2(map_rect.position.x + map_rect.size.x * 0.28, map_rect.position.y + map_rect.size.y * 0.91),
		Vector2(map_rect.position.x, map_rect.position.y + map_rect.size.y * 0.72)
	]), Color(0.12, 0.21, 0.15, 1.0))

	for tree_position in [
		Vector2(0.09, 0.31), Vector2(0.28, 0.24), Vector2(0.53, 0.18),
		Vector2(0.78, 0.25), Vector2(0.91, 0.49), Vector2(0.72, 0.77),
		Vector2(0.47, 0.85), Vector2(0.19, 0.79), Vector2(0.55, 0.57)
	]:
		var point = map_rect.position + map_rect.size * tree_position
		draw_rect(Rect2(point.x - 12, point.y - 12, 24, 24), Color(0.19, 0.31, 0.18, 1.0))
		draw_rect(Rect2(point.x - 6, point.y - 6, 12, 12), Color(0.29, 0.42, 0.22, 1.0))

	var route = PackedVector2Array([
		Vector2(size.x * 0.18, size.y * 0.68),
		Vector2(size.x * 0.28, size.y * 0.61),
		Vector2(size.x * 0.40, size.y * 0.53),
		Vector2(size.x * 0.48, size.y * 0.42),
		Vector2(size.x * 0.61, size.y * 0.39),
		Vector2(size.x * 0.69, size.y * 0.27)
	])
	draw_polyline(route, Color(0.055, 0.085, 0.075, 1.0), 16.0, true)
	draw_polyline(route, Color(0.68, 0.62, 0.34, 1.0), 5.0, true)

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
