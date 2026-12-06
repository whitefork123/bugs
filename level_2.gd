extends Node2D

const SCORPION_SCENE = preload("res://scorpion.tscn")
const PYRAMID_PORTAL_SCENE = preload("res://pyramid_portal.tscn")
const DUNG_BEETLE_SCENE = preload("res://dung_beetle_boss.tscn")

const DESERT_FAR = preload("res://desert_far_background.png")
const DESERT_MID = preload("res://desert_mid_background.png")
const DESERT_FRONT = preload("res://desert_front_background.png")
const BOSS_ROOM_BACKGROUND = preload("res://boss_room_background.jpg")
const PRE_BOSS_DESERT_MUSIC: AudioStreamMP3 = preload("res://krasnoshchok-egypt-egyptian-desert-music-511853.mp3")
const DUNG_BEETLE_PHASE_ONE_MUSIC: AudioStreamMP3 = preload("res://mondamusic-battle-battle-music-560153.mp3")
const DUNG_BEETLE_PHASE_TWO_MUSIC: AudioStreamMP3 = preload("res://viacheslavstarostin-epic-epic-music-642023.mp3")
const BOSS_ROOM_PLATFORM_LAYOUT = [
	{"center": Vector2(273, 442), "width": 112},
	{"center": Vector2(435, 512), "width": 118},
	{"center": Vector2(948, 471), "width": 118},
	{"center": Vector2(1197, 356), "width": 204}
]

@export_group("Desert Background")
@export var desert_far_position: Vector2 = Vector2(541.4, 478)
@export var desert_mid_position: Vector2 = Vector2(489.5, 489)
@export var desert_front_position: Vector2 = Vector2(403, 478)

const PLATFORM_POSITIONS = [
	Vector2(650, 500),
	Vector2(1000, 430),
	Vector2(1350, 485),
	Vector2(1700, 410)
]
const SCORPION_POSITIONS = [
	Vector2(750, 575),
	Vector2(1120, 575),
	Vector2(1500, 575),
	Vector2(1900, 575),
	Vector2(2300, 575),
	Vector2(2600, 575)
]
var level: Node2D
var boss_room_entered = false
var desert_music: AudioStreamPlayer
var dung_beetle_phase_one_music: AudioStreamPlayer
var dung_beetle_phase_two_music: AudioStreamPlayer
var dung_beetle_phase_two_started = false


func _ready():
	level = $Main
	_configure_desert()
	_start_desert_music()


func _start_desert_music():
	var music_stream = PRE_BOSS_DESERT_MUSIC.duplicate() as AudioStreamMP3
	music_stream.loop = true

	desert_music = AudioStreamPlayer.new()
	desert_music.name = "DesertLevelMusic"
	desert_music.stream = music_stream
	desert_music.bus = "Music"
	add_child(desert_music)
	desert_music.play()


func _start_dung_beetle_phase_one_music():
	var music_stream = DUNG_BEETLE_PHASE_ONE_MUSIC.duplicate() as AudioStreamMP3
	music_stream.loop = true

	dung_beetle_phase_one_music = AudioStreamPlayer.new()
	dung_beetle_phase_one_music.name = "DungBeetlePhaseOneMusic"
	dung_beetle_phase_one_music.stream = music_stream
	dung_beetle_phase_one_music.bus = "Music"
	add_child(dung_beetle_phase_one_music)
	dung_beetle_phase_one_music.play()


func _start_dung_beetle_phase_two_music():
	var music_stream = DUNG_BEETLE_PHASE_TWO_MUSIC.duplicate() as AudioStreamMP3
	music_stream.loop = true

	dung_beetle_phase_two_music = AudioStreamPlayer.new()
	dung_beetle_phase_two_music.name = "DungBeetlePhaseTwoMusic"
	dung_beetle_phase_two_music.stream = music_stream
	dung_beetle_phase_two_music.bus = "Music"
	add_child(dung_beetle_phase_two_music)
	dung_beetle_phase_two_music.play()


func _on_dung_beetle_phase_defeated():
	if not dung_beetle_phase_two_started:
		dung_beetle_phase_two_started = true
		if dung_beetle_phase_one_music != null:
			dung_beetle_phase_one_music.stop()
		_start_dung_beetle_phase_two_music()
	elif dung_beetle_phase_two_music != null:
		dung_beetle_phase_two_music.stop()


func _configure_desert():
	var far_background = level.get_node("farbackground/far") as Sprite2D
	far_background.texture = DESERT_FAR
	far_background.position = desert_far_position
	_configure_seamless_background(
		level.get_node("farbackground") as Parallax2D,
		far_background
	)
	var mid_background = level.get_node("midbackground/mid") as Sprite2D
	mid_background.texture = DESERT_MID
	mid_background.position = desert_mid_position
	mid_background.rotation = 0.0
	_configure_seamless_background(
		level.get_node("midbackground") as Parallax2D,
		mid_background
	)
	var front_background = level.get_node("frontbackground/front") as Sprite2D
	front_background.texture = DESERT_FRONT
	front_background.position = desert_front_position
	front_background.scale = Vector2.ONE
	front_background.rotation = 0.0
	_configure_seamless_background(
		level.get_node("frontbackground") as Parallax2D,
		front_background
	)

	for platform_index in range(PLATFORM_POSITIONS.size()):
		var platform = level.get_node("RaisedPlatform%d" % (platform_index + 1)) as StaticBody2D
		platform.position = PLATFORM_POSITIONS[platform_index]
		(platform.get_node("Soil") as Polygon2D).color = Color(0.5, 0.3, 0.14, 1.0)
		(platform.get_node("Moss") as Polygon2D).color = Color(0.9, 0.65, 0.28, 1.0)

	var final_platform = (level.get_node("RaisedPlatform2") as StaticBody2D).duplicate() as StaticBody2D
	final_platform.name = "RaisedPlatform5"
	final_platform.position = Vector2(2050, 350)
	level.add_child(final_platform)
	(final_platform.get_node("Soil") as Polygon2D).color = Color(0.5, 0.3, 0.14, 1.0)
	(final_platform.get_node("Moss") as Polygon2D).color = Color(0.9, 0.65, 0.28, 1.0)

	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()

	for position in SCORPION_POSITIONS:
		var scorpion = SCORPION_SCENE.instantiate() as CharacterBody2D
		scorpion.position = position
		level.add_child(scorpion)

	var portal = PYRAMID_PORTAL_SCENE.instantiate() as Area2D
	portal.name = "PyramidPortal"
	portal.position = Vector2(2850, 575)
	portal.connect("player_entered", Callable(self, "_enter_boss_room"))
	level.add_child(portal)


func _configure_seamless_background(parallax: Parallax2D, sprite: Sprite2D):
	var mirrored_sprite = sprite.duplicate() as Sprite2D
	mirrored_sprite.name = "%sMirror" % sprite.name
	mirrored_sprite.position = sprite.position + Vector2(sprite.texture.get_width(), 0)
	mirrored_sprite.flip_h = not sprite.flip_h
	parallax.add_child(mirrored_sprite)
	parallax.repeat_size = Vector2(sprite.texture.get_width() * 2, 0)


func _enter_boss_room(player):
	if boss_room_entered or not is_instance_valid(player):
		return

	boss_room_entered = true
	if desert_music != null:
		desert_music.stop()
	Callable(self, "_activate_boss_room").call_deferred(player)


func _activate_boss_room(player):
	player.velocity = Vector2.ZERO
	player.global_position = Vector2(3500, 530)
	level.call(
		"lock_camera_at",
		Vector2(3800, get_viewport_rect().size.y * 0.5)
	)

	var portal = level.get_node_or_null("PyramidPortal")
	if portal != null:
		portal.hide()
		portal.set_deferred("monitoring", false)

	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()

	_create_boss_room()

	level.get_node("UI").call("move_player_hud_to_top_left")
	var boss = DUNG_BEETLE_SCENE.instantiate() as CharacterBody2D
	boss.position = Vector2(4050, 575)
	level.add_child(boss)
	boss.connect("phase_defeated", Callable(self, "_on_dung_beetle_phase_defeated"))
	boss.connect("phase_defeated", Callable(level.get_node("UI"), "_on_boss_defeated"))
	_start_dung_beetle_phase_one_music()


func _create_boss_room():
	var background = Sprite2D.new()
	background.name = "BossRoomBackground"
	background.texture = BOSS_ROOM_BACKGROUND
	background.position = Vector2(3800, get_viewport_rect().size.y * 0.5)
	background.z_index = -4
	var fit_scale = maxf(
		1152.0 / BOSS_ROOM_BACKGROUND.get_width(),
		648.0 / BOSS_ROOM_BACKGROUND.get_height()
	)
	background.scale = Vector2.ONE * fit_scale
	level.add_child(background)

	var texture_center = BOSS_ROOM_BACKGROUND.get_size() * 0.5
	for index in range(BOSS_ROOM_PLATFORM_LAYOUT.size()):
		var platform_data = BOSS_ROOM_PLATFORM_LAYOUT[index]
		var platform = level.get_node("RaisedPlatform%d" % (index + 1)) as StaticBody2D
		var collision = platform.get_node("CollisionShape2D") as CollisionShape2D
		platform.position = background.position + (platform_data.center - texture_center) * fit_scale
		collision.position = Vector2(0, 12.0 * fit_scale)
		collision.scale = Vector2(platform_data.width * fit_scale / 190.0, fit_scale)
		platform.get_node("Soil").hide()
		platform.get_node("Moss").hide()

	_add_arena_wall(3300)
	_add_arena_wall(4300)


func _add_arena_wall(x_position: float):
	var wall = StaticBody2D.new()
	wall.name = "BossRoomWall"
	wall.position = Vector2(x_position, 287.5)

	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(40, 575)
	collision.shape = shape
	wall.add_child(collision)
	level.add_child(wall)
