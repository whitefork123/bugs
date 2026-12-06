
extends Node2D

@onready var enemy = $boss
@onready var dragonfly = $蜻蜓
@onready var player = $螳螂
@onready var player_animation: AnimatedSprite2D = $螳螂/AnimatedSprite2D
@onready var boss_room_background = $BossRoomBackground
@onready var ground = $ground

@export var level_title = "第 1 關：蟲林前哨"
@export var level_variant = "forest"

var main_camera: Camera2D
var in_boss_room = false
var camera_locked = false
var camera_lock_position = Vector2.ZERO
var camera_ready = false
var intro_layer: CanvasLayer
var intro_texture_rect: TextureRect
var intro_timer: Timer
var intro_audio_player: AudioStreamPlayer
var footstep_audio_player: AudioStreamPlayer2D
var footstep_timer = 0.0
var footstep_audio_loops = false
var intro_frame_index = 1
const INTRO_FRAME_COUNT = 150
const DRAGONFLY_INTRO_AUDIO: AudioStream = preload("res://dragonfly_intro.ogg")
const GRASS_FOOTSTEP_AUDIO: AudioStream = preload("res://joentnt-walk-on-grass-1-291984.mp3")
const DIRT_FOOTSTEP_AUDIO: AudioStreamWAV = preload("res://soumages-walking-on-dirt-363354_loop.wav")
const PRE_BOSS_MUSIC: AudioStreamMP3 = preload("res://leberch-kalimba-587280.mp3")
const BOSS_BATTLE_MUSIC: AudioStreamMP3 = preload("res://india_happy-war-drums-494866.mp3")
const FOOTSTEP_INTERVAL = 0.45

var level_one_music: AudioStreamPlayer
var boss_battle_music: AudioStreamPlayer


func _ready():
	print("Main 啟動")
	print("小怪：", enemy)
	print("蜻蜓：", dragonfly)

	main_camera = Camera2D.new()
	main_camera.name = "MainCamera"
	main_camera.enabled = true
	main_camera.position_smoothing_enabled = true
	main_camera.position_smoothing_speed = 5.0
	add_child(main_camera)
	main_camera.make_current()

	var viewport_size = get_viewport_rect().size
	player.global_position.x = viewport_size.x * 0.20
	main_camera.global_position = Vector2(
		player.global_position.x + viewport_size.x * 0.30,
		viewport_size.y * 0.50
	)
	camera_ready = true

	if boss_room_background != null:
		boss_room_background.hide()

	if level_variant == "forest":
		enemy.enemy_died.connect(_on_enemy_died)
		dragonfly.boss_defeated.connect(_on_dragonfly_boss_defeated)
		_start_level_one_music()
	else:
		enemy.hide()
		enemy.set_physics_process(false)

	footstep_audio_player = AudioStreamPlayer2D.new()
	footstep_audio_player.name = "Footsteps"
	footstep_audio_player.bus = "SFX"
	player.add_child(footstep_audio_player)
	_set_footstep_surface(level_variant != "forest")

	dragonfly.hide()
	dragonfly.set_physics_process(false)
	_update_boss_room_background()


func _start_level_one_music():
	var music_stream = PRE_BOSS_MUSIC.duplicate() as AudioStreamMP3
	music_stream.loop = true

	level_one_music = AudioStreamPlayer.new()
	level_one_music.name = "LevelOneMusic"
	level_one_music.stream = music_stream
	level_one_music.bus = "Music"
	add_child(level_one_music)
	level_one_music.play()


func _start_boss_battle_music():
	var music_stream = BOSS_BATTLE_MUSIC.duplicate() as AudioStreamMP3
	music_stream.loop = true

	boss_battle_music = AudioStreamPlayer.new()
	boss_battle_music.name = "BossBattleMusic"
	boss_battle_music.stream = music_stream
	boss_battle_music.bus = "Music"
	add_child(boss_battle_music)
	boss_battle_music.play()


func _on_dragonfly_boss_defeated():
	if boss_battle_music != null:
		boss_battle_music.stop()


func _process(delta):
	if intro_texture_rect != null and is_instance_valid(intro_texture_rect):
		return

	_update_footsteps(delta)

	if not camera_ready or main_camera == null:
		return

	var viewport_size = get_viewport_rect().size

	if camera_locked:
		main_camera.global_position = camera_lock_position
	elif in_boss_room and is_instance_valid(dragonfly):
		_update_dragonfly_arena_bounds(viewport_size)
		main_camera.global_position = Vector2(
			viewport_size.x * 0.50,
			viewport_size.y * 0.50
		)
	else:
		var movement_camera_target = Vector2(
			player.global_position.x + viewport_size.x * 0.05,
			viewport_size.y * 0.50
		)
		main_camera.global_position = main_camera.global_position.lerp(
			movement_camera_target,
			1.0 - exp(-5.0 * delta)
		)

	_update_boss_room_background()


func _update_footsteps(delta: float):
	if footstep_audio_player == null:
		return

	if (
		player_animation.animation != "run"
		or not player.is_on_floor()
		or absf(player.velocity.x) <= 1.0
	):
		footstep_timer = 0.0
		if footstep_audio_loops:
			footstep_audio_player.stop()
		return

	if footstep_audio_loops:
		if not footstep_audio_player.playing:
			footstep_audio_player.play()
		return

	footstep_timer -= delta
	if footstep_timer <= 0.0 and not footstep_audio_player.playing:
		footstep_audio_player.play()
		footstep_timer = FOOTSTEP_INTERVAL


func _set_footstep_surface(use_dirt: bool):
	footstep_audio_player.stop()
	footstep_timer = 0.0
	if use_dirt:
		var dirt_stream = DIRT_FOOTSTEP_AUDIO.duplicate() as AudioStreamWAV
		dirt_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		dirt_stream.loop_end = roundi(dirt_stream.get_length() * dirt_stream.mix_rate)
		footstep_audio_player.stream = dirt_stream
		footstep_audio_loops = true
	else:
		footstep_audio_player.stream = GRASS_FOOTSTEP_AUDIO
		footstep_audio_loops = false


func lock_camera_at(position: Vector2):
	camera_locked = true
	camera_lock_position = position
	if main_camera != null:
		main_camera.global_position = position


func _update_boss_room_background():
	if boss_room_background == null:
		return

	var viewport_size = get_viewport_rect().size
	boss_room_background.global_position = main_camera.global_position

	if in_boss_room:
		var texture_size = boss_room_background.texture.get_size()
		boss_room_background.scale = Vector2(
			viewport_size.x / texture_size.x,
			viewport_size.y / texture_size.y
		)


func _on_enemy_died():
	print("收到小怪死亡訊號！")

	if level_one_music != null:
		level_one_music.stop()
	if footstep_audio_player != null:
		footstep_audio_player.stop()
	footstep_timer = 0.0
	player.set_physics_process(false)
	player.set_process(false)

	var ui = get_node_or_null("UI")
	if ui != null:
		ui.hide()

	intro_layer = CanvasLayer.new()
	intro_layer.name = "DragonflyIntroLayer"
	intro_layer.layer = 100
	add_child(intro_layer)

	intro_texture_rect = TextureRect.new()
	intro_texture_rect.name = "DragonflyIntroFrames"
	intro_texture_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	intro_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	intro_layer.add_child(intro_texture_rect)

	intro_timer = Timer.new()
	intro_timer.wait_time = 1.0 / 15.0
	intro_timer.timeout.connect(_advance_intro_frame)
	intro_layer.add_child(intro_timer)

	intro_frame_index = 1
	_show_intro_frame()
	intro_audio_player = AudioStreamPlayer.new()
	intro_audio_player.stream = DRAGONFLY_INTRO_AUDIO
	intro_audio_player.bus = "SFX"
	intro_audio_player.finished.connect(intro_audio_player.queue_free)
	add_child(intro_audio_player)
	intro_audio_player.play()
	intro_timer.start()


func _show_intro_frame():
	var frame_path = "res://intro_frames/frame_%04d.jpg" % intro_frame_index
	var texture = load(frame_path)
	if texture != null:
		intro_texture_rect.texture = texture


func _advance_intro_frame():
	intro_frame_index += 1
	if intro_frame_index > INTRO_FRAME_COUNT:
		_finish_dragonfly_intro()
	else:
		_show_intro_frame()


func _finish_dragonfly_intro():
	if intro_timer != null and is_instance_valid(intro_timer):
		intro_timer.stop()
		intro_timer.queue_free()
	if intro_layer != null and is_instance_valid(intro_layer):
		intro_layer.queue_free()
	intro_texture_rect = null

	in_boss_room = true
	_set_footstep_surface(true)
	for background_name in ["farbackground", "midbackground", "frontbackground"]:
		var background = get_node_or_null(background_name)
		if background != null:
			background.hide()
	if boss_room_background != null:
		boss_room_background.show()

	var ui = get_node_or_null("UI")
	if ui != null:
		ui.show()

	var viewport_size = get_viewport_rect().size
	_configure_boss_room_ground(viewport_size)
	_add_dragonfly_arena_walls(viewport_size)
	player.global_position = Vector2(
		viewport_size.x * 0.35,
		viewport_size.y * (590.0 / 768.0) - 40.0
	)
	dragonfly.global_position = Vector2(
		viewport_size.x * 0.72,
		viewport_size.y * 0.49
	)
	_update_dragonfly_arena_bounds(viewport_size)
	main_camera.global_position = Vector2(
		viewport_size.x * 0.50,
		viewport_size.y * 0.50
	)

	player.set_physics_process(true)
	player.set_process(true)
	dragonfly.show()
	dragonfly.set_physics_process(true)
	_start_boss_battle_music()
	print("蜻蜓進場完成，開始戰鬥！")


func _update_dragonfly_arena_bounds(viewport_size: Vector2):
	var arena_margin = Vector2(
		minf(48.0, viewport_size.x * 0.5),
		minf(48.0, viewport_size.y * 0.5)
	)
	player.set_arena_bounds(Rect2(arena_margin, viewport_size - arena_margin * 2.0))


func _add_dragonfly_arena_walls(viewport_size: Vector2):
	var wall_thickness = 48.0
	_create_dragonfly_arena_wall(
		"DragonflyArenaLeftWall",
		Vector2(wall_thickness * 0.5, viewport_size.y * 0.5),
		Vector2(wall_thickness, viewport_size.y * 4.0)
	)
	_create_dragonfly_arena_wall(
		"DragonflyArenaRightWall",
		Vector2(viewport_size.x - wall_thickness * 0.5, viewport_size.y * 0.5),
		Vector2(wall_thickness, viewport_size.y * 4.0)
	)
	_create_dragonfly_arena_wall(
		"DragonflyArenaCeiling",
		Vector2(viewport_size.x * 0.5, wall_thickness * 0.5),
		Vector2(viewport_size.x, wall_thickness)
	)


func _create_dragonfly_arena_wall(wall_name: String, wall_position: Vector2, wall_size: Vector2):
	var wall = StaticBody2D.new()
	wall.name = wall_name
	wall.position = wall_position

	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = wall_size
	collision.shape = shape
	wall.add_child(collision)
	add_child(wall)


func _configure_boss_room_ground(viewport_size: Vector2):
	ground.position.y = viewport_size.y * (590.0 / 768.0) + 25.0

	var platform_layout = [
		{"node": "RaisedPlatform1", "x": 261.0 / 1378.0, "y": 442.0 / 768.0},
		{"node": "RaisedPlatform2", "x": 504.0 / 1378.0, "y": 490.0 / 768.0},
		{"node": "RaisedPlatform3", "x": 871.0 / 1378.0, "y": 449.0 / 768.0},
		{"node": "RaisedPlatform4", "x": 1223.0 / 1378.0, "y": 486.0 / 768.0}
	]

	for platform_data in platform_layout:
		var platform = get_node_or_null(platform_data.node)
		if platform == null:
			continue

		platform.position = Vector2(
			viewport_size.x * platform_data.x,
			viewport_size.y * platform_data.y
		)
		platform.get_node("CollisionShape2D").scale = Vector2(
			viewport_size.x / 1378.0,
			viewport_size.y / 768.0
		)
		platform.get_node("Soil").hide()
		platform.get_node("Moss").hide()

	var ants = get_tree().get_nodes_in_group("enemies")
	var platform_width = 190.0 * viewport_size.x / 1378.0
	for index in range(mini(ants.size(), platform_layout.size())):
		var ant = ants[index]
		var platform_data = platform_layout[index]
		var platform_center = Vector2(
			viewport_size.x * platform_data.x,
			viewport_size.y * platform_data.y
		)
		var platform_surface_y = platform_center.y + 12.0 * (
			1.0 - viewport_size.y / 768.0
		)
		ant.global_position = Vector2(
			platform_center.x,
			platform_surface_y - 20.0
		)
		ant.velocity = Vector2.ZERO
		ant.call(
			"set_platform_patrol_bounds",
			platform_center.x - platform_width * 0.5 + 16.0,
			platform_center.x + platform_width * 0.5 - 16.0
		)
