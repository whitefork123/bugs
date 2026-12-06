extends CharacterBody2D

const CHARACTER_HURT_AUDIO = preload("res://character_hurt_audio.gd")

signal phase_defeated

const GRAVITY = 1200.0
const PHASE_ONE_HEALTH = 120
const PHASE_TWO_HEALTH = 180
const PHASE_ONE_START_SPEED = 150.0
const PHASE_ONE_ACCELERATION = 185.0
const PHASE_ONE_MAX_SPEED = 560.0
const PHASE_ONE_SPEED_INCREMENT = 35.0
const PHASE_ONE_STUN_DURATION = 2.0
const PHASE_ONE_DAMAGE = 24
const PHASE_TWO_DAMAGE = 10
const PHASE_TWO_WARNING_DURATION = 0.42
const PHASE_TWO_REST_DURATION = 0.45
const PHASE_TWO_PROJECTILE_SPEED = 390.0
const PHASE_TWO_INTRO_DURATION = 0.95
const PHASE_TWO_FRAME_DURATION = 0.085
const PHASE_TWO_LEAP_SPEED = -640.0
const PHASE_TWO_LEAP_HORIZONTAL_SPEED = 370.0
const PHASE_TWO_LEAP_DAMAGE = 22
const PHASE_TWO_GROUND_SLAM_DAMAGE = 22
const PHASE_TWO_SPIN_DURATION = 0.6
const PHASE_TWO_SPIN_DAMAGE = 18
const PHASE_TWO_BLAST_DAMAGE = 26
const PHASE_TWO_CHARGE_SPEED = 600.0
const PHASE_TWO_CHARGE_DAMAGE = 24
const PHASE_TWO_SFX_VOLUME_DB = 6.0
const ARENA_LEFT_INNER = 3320.0
const ARENA_RIGHT_INNER = 4280.0
const DUNG_BALL_PROJECTILE_SCENE = preload("res://dung_ball_projectile.tscn")
const PHASE_ONE_ROLLING_SOUND: AudioStreamMP3 = preload("res://lordsonny-rock-cinematic-161648.mp3")
const WALL_IMPACT_SOUND: AudioStreamMP3 = preload("res://freesound_community-punch_a_wall-82402.mp3")
const PHASE_TWO_GROUND_IMPACT_SOUND: AudioStreamMP3 = preload("res://universfield-ground-impact-352053.mp3")
const PHASE_TWO_EXPLOSION_SOUND: AudioStreamMP3 = preload("res://universfield-cartoon-explosion-impact-352744.mp3")
const PHASE_TWO_WHOOSH_SOUND: AudioStreamMP3 = preload("res://dragon-studio-dramatic-whoosh-swing-487667.mp3")

var phase = 1
var max_health = PHASE_ONE_HEALTH
var health = PHASE_ONE_HEALTH
var phase_one_direction = -1.0
var phase_one_base_speed = PHASE_ONE_START_SPEED
var phase_one_speed = PHASE_ONE_START_SPEED
var phase_one_stunned = false
var phase_one_stun_timer = 0.0
var hit_player_this_run = false
var phase_two_rest_timer = 0.0
var warning_markers: Array[Node2D] = []
var active_projectiles: Array[DungBallProjectile] = []
var phase_two_intro_timer = 0.0
var phase_two_attack_index = 0
var phase_two_move_direction = 1.0
var phase_two_stone_origins: Array[Vector2] = []
var phase_two_dung_rain_targets: Array[Vector2] = []
var phase_two_charge_end_x = 0.0
var phase_two_facing_left = false
var phase_two_special = ""
var phase_two_special_timer = 0.0
var phase_two_special_target = Vector2.ZERO
var phase_two_attack_fired = false
var phase_two_leap_left_ground = false
var player

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $ProgressBar

var idle_sequence: Texture2D
var push_sequence: Texture2D
var roll_sequence: Texture2D
var phase_two_guard: Texture2D
var phase_two_walk: Texture2D
var phase_two_ball_slam: Texture2D
var phase_two_jump_strike: Texture2D
var phase_two_jump_burst: Texture2D
var phase_two_ground_slam: Texture2D
var phase_two_spin: Texture2D
var phase_two_big_blast: Texture2D
var phase_two_throw: Texture2D
var animation_time = 0.0
var animation_frame = 0
var current_action = "idle"
var stun_indicator: Label
var rolling_sound_player: AudioStreamPlayer2D
var wall_impact_player: AudioStreamPlayer2D

const BEETLE_FRAME_COUNT = 4


func _ready():
	add_to_group("boss")
	player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		add_collision_exception_with(player)
		player.add_collision_exception_with(self)
	health_bar.max_value = max_health
	health_bar.value = health
	idle_sequence = load("res://dung_beetle_idle_sequence.png")
	push_sequence = load("res://dung_beetle_push_sequence.png")
	roll_sequence = load("res://dung_beetle_roll_sequence.png")
	phase_two_guard = load("res://dung_beetle_p2_guard.png")
	phase_two_walk = load("res://dung_beetle_p2_walk.png")
	phase_two_ball_slam = load("res://dung_beetle_p2_ball_slam.png")
	phase_two_jump_strike = load("res://dung_beetle_p2_jump_strike.png")
	phase_two_jump_burst = load("res://dung_beetle_p2_jump_burst.png")
	phase_two_ground_slam = load("res://dung_beetle_p2_ground_slam.png")
	phase_two_spin = load("res://dung_beetle_p2_spin.png")
	phase_two_big_blast = load("res://dung_beetle_p2_big_blast.png")
	phase_two_throw = load("res://dung_beetle_p2_throw.png")
	sprite.texture = idle_sequence
	rolling_sound_player = AudioStreamPlayer2D.new()
	rolling_sound_player.name = "PhaseOneRollingSound"
	var rolling_sound = PHASE_ONE_ROLLING_SOUND.duplicate() as AudioStreamMP3
	rolling_sound.loop = true
	rolling_sound_player.stream = rolling_sound
	rolling_sound_player.bus = "SFX"
	add_child(rolling_sound_player)
	wall_impact_player = AudioStreamPlayer2D.new()
	wall_impact_player.name = "WallImpactSound"
	wall_impact_player.stream = WALL_IMPACT_SOUND
	wall_impact_player.bus = "SFX"
	add_child(wall_impact_player)
	_set_action("push")
	_create_stun_indicator()


func _physics_process(delta):
	animation_time += delta
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if not is_instance_valid(player):
			return
		add_collision_exception_with(player)
		player.add_collision_exception_with(self)

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0

	if phase == 2:
		_process_phase_two(delta)
		move_and_slide()
	else:
		_process_push_movement(delta)


func _process_push_movement(delta):
	if phase_one_stunned:
		rolling_sound_player.stop()
		velocity.x = 0.0
		phase_one_stun_timer -= delta
		sprite.rotation = sin(animation_time * 16.0) * 0.12
		_set_action("dizzy")
		stun_indicator.visible = true
		stun_indicator.scale = Vector2.ONE * (
			1.0 + sin(phase_one_stun_timer * 14.0) * 0.08
		)
		_update_action_animation(delta)
		move_and_slide()
		if phase_one_stun_timer <= 0.0:
			phase_one_stunned = false
			phase_one_speed = phase_one_base_speed
			hit_player_this_run = false
			sprite.rotation = 0.0
			stun_indicator.hide()
			stun_indicator.scale = Vector2.ONE
			_set_action("push")
		return

	if not rolling_sound_player.playing:
		rolling_sound_player.play()

	phase_one_speed = minf(
		phase_one_speed + PHASE_ONE_ACCELERATION * delta,
		PHASE_ONE_MAX_SPEED
	)
	velocity.x = phase_one_direction * phase_one_speed
	sprite.flip_h = phase_one_direction < 0.0
	_set_action("push")
	_update_action_animation(delta)
	move_and_slide()

	if not hit_player_this_run and absf(player.global_position.x - global_position.x) < 76.0:
		if absf(player.global_position.y - global_position.y) < 84.0:
			player.take_boss_hit(PHASE_ONE_DAMAGE)
			hit_player_this_run = true

	if is_on_wall():
		_start_phase_one_stun()


func _start_phase_one_stun():
	phase_one_stunned = true
	rolling_sound_player.stop()
	wall_impact_player.play()
	phase_one_stun_timer = PHASE_ONE_STUN_DURATION
	CHARACTER_HURT_AUDIO.play_dizzy_at(self)
	phase_one_direction *= -1.0
	phase_one_base_speed = minf(
		phase_one_base_speed + PHASE_ONE_SPEED_INCREMENT,
		PHASE_ONE_MAX_SPEED * 0.65
	)
	velocity.x = 0.0
	stun_indicator.show()
	_set_action("dizzy")


func _process_phase_two(delta):
	if phase_two_intro_timer > 0.0:
		phase_two_intro_timer = maxf(phase_two_intro_timer - delta, 0.0)
		velocity.x = 0.0
		sprite.rotation = 0.0
		_set_action("guard")
		_update_action_animation(delta)
		return

	if phase_two_special != "":
		_process_phase_two_special(delta)
		return

	phase_two_rest_timer -= delta
	_set_phase_two_movement(165.0)
	_set_action("walk")
	_update_action_animation(delta)
	if phase_two_rest_timer > 0.0:
		return

	match phase_two_attack_index % 9:
		0:
			_start_phase_two_special("throw")
		1:
			_start_phase_two_special("ground_slam")
		2:
			_start_phase_two_special("leap")
		3:
			_start_phase_two_special("charge")
		4:
			_start_phase_two_special("spin")
		5:
			_start_phase_two_special("ground_slam")
		6:
			_start_phase_two_special("dung_rain")
		7:
			_start_phase_two_special("ball_slam")
		8:
			_start_phase_two_special("blast")
	phase_two_attack_index += 1


func _set_phase_two_movement(speed: float):
	var horizontal_distance = player.global_position.x - global_position.x
	var direction = signf(horizontal_distance)
	if direction == 0.0:
		direction = phase_two_move_direction
	elif absf(horizontal_distance) < 180.0:
		direction *= -1.0

	if global_position.x <= ARENA_LEFT_INNER + 70.0:
		direction = 1.0
	elif global_position.x >= ARENA_RIGHT_INNER - 70.0:
		direction = -1.0

	phase_two_move_direction = direction
	velocity.x = direction * speed


func _predict_player_x(lead_time: float) -> float:
	var predicted_x = player.global_position.x + clampf(
		player.velocity.x * lead_time,
		-260.0,
		260.0
	)
	return clampf(predicted_x, ARENA_LEFT_INNER + 70.0, ARENA_RIGHT_INNER - 70.0)


func _start_phase_two_special(special_name: String):
	_clear_warning_markers()
	velocity.x = 0.0
	phase_two_special = special_name + "_warning"
	phase_two_special_timer = PHASE_TWO_WARNING_DURATION
	phase_two_attack_fired = false
	phase_two_leap_left_ground = false
	phase_two_facing_left = player.global_position.x < global_position.x
	phase_two_stone_origins.clear()
	phase_two_dung_rain_targets.clear()

	match special_name:
		"leap":
			var flight_time = 2.0 * absf(PHASE_TWO_LEAP_SPEED) / GRAVITY
			var max_leap_distance = PHASE_TWO_LEAP_HORIZONTAL_SPEED * flight_time
			phase_two_special_target = Vector2(
				clampf(
					_predict_player_x(PHASE_TWO_WARNING_DURATION + flight_time * 0.75),
					maxf(ARENA_LEFT_INNER + 70.0, global_position.x - max_leap_distance),
					minf(ARENA_RIGHT_INNER - 70.0, global_position.x + max_leap_distance)
				),
				575.0
			)
		"blast":
			phase_two_special_target = Vector2(
				_predict_player_x(PHASE_TWO_WARNING_DURATION + PHASE_TWO_FRAME_DURATION * 2.0),
				575.0
			)
		"throw":
			phase_two_special_target = Vector2(
				_predict_player_x(PHASE_TWO_WARNING_DURATION + 0.4),
				player.global_position.y
			)
		"charge":
			var predicted_player_x = _predict_player_x(PHASE_TWO_WARNING_DURATION + 0.4)
			var charge_direction = signf(predicted_player_x - global_position.x)
			if charge_direction == 0.0:
				charge_direction = phase_two_move_direction
			phase_two_facing_left = charge_direction < 0.0
			phase_two_charge_end_x = clampf(
				predicted_player_x + charge_direction * 170.0,
				ARENA_LEFT_INNER + 70.0,
				ARENA_RIGHT_INNER - 70.0
			)
			phase_two_special_target = Vector2(predicted_player_x, player.global_position.y)
		"dung_rain":
			var center_x = clampf(
				_predict_player_x(PHASE_TWO_WARNING_DURATION + 0.9),
				ARENA_LEFT_INNER + 150.0,
				ARENA_RIGHT_INNER - 150.0
			)
			phase_two_dung_rain_targets.append(Vector2(center_x - 150.0, 555.0))
			phase_two_dung_rain_targets.append(Vector2(center_x, 555.0))
			phase_two_dung_rain_targets.append(Vector2(center_x + 150.0, 555.0))
			phase_two_special_target = Vector2(center_x, 555.0)
		_:
			phase_two_special_target = global_position

	_set_action("guard")
	if special_name == "ground_slam":
		phase_two_stone_origins = _get_phase_two_stone_origins()
		for origin in phase_two_stone_origins:
			warning_markers.append(_create_warning_marker(origin, 34.0, -24.0))
	elif special_name == "dung_rain":
		for target in phase_two_dung_rain_targets:
			warning_markers.append(_create_warning_marker(target, 58.0, -26.0))
	else:
		var marker_position = phase_two_special_target
		var marker_radius = 145.0
		match special_name:
			"throw":
				marker_radius = 60.0
			"ball_slam":
				marker_radius = 120.0
			"leap", "blast":
				marker_radius = 155.0
			"charge":
				marker_radius = 90.0
		warning_markers.append(_create_warning_marker(marker_position, marker_radius))


func _process_phase_two_special(delta):
	phase_two_special_timer = maxf(phase_two_special_timer - delta, 0.0)
	if phase_two_special != "leap" and phase_two_special != "charge":
		velocity.x = 0.0

	match phase_two_special:
		"throw_warning", "ball_slam_warning", "leap_warning", "spin_warning", "ground_slam_warning", "blast_warning", "charge_warning", "dung_rain_warning":
			_update_warning_markers()
			if phase_two_special_timer <= 0.0:
				_clear_warning_markers()
				match phase_two_special:
					"throw_warning":
						phase_two_special = "throw"
						phase_two_special_timer = 0.4
						_set_action("throw")
					"ball_slam_warning":
						phase_two_special = "ball_slam"
						phase_two_special_timer = 0.54
						_set_action("ball_slam")
					"leap_warning":
						phase_two_special = "leap"
						phase_two_special_timer = 2.4
						CHARACTER_HURT_AUDIO.play_stream_at(
							self, PHASE_TWO_WHOOSH_SOUND, PHASE_TWO_SFX_VOLUME_DB
						)
						var horizontal_distance = phase_two_special_target.x - global_position.x
						var flight_time = 2.0 * absf(PHASE_TWO_LEAP_SPEED) / GRAVITY
						velocity.x = clampf(
							horizontal_distance / flight_time,
							-PHASE_TWO_LEAP_HORIZONTAL_SPEED,
							PHASE_TWO_LEAP_HORIZONTAL_SPEED
						)
						velocity.y = PHASE_TWO_LEAP_SPEED
						_set_action("jump")
					"spin_warning":
						phase_two_special = "spin"
						phase_two_special_timer = PHASE_TWO_SPIN_DURATION
						CHARACTER_HURT_AUDIO.play_stream_at(
							self, PHASE_TWO_WHOOSH_SOUND, PHASE_TWO_SFX_VOLUME_DB
						)
						_set_action("spin")
					"ground_slam_warning":
						phase_two_special = "ground_slam"
						phase_two_special_timer = 0.52
						_set_action("ground_slam")
					"blast_warning":
						phase_two_special = "blast"
						phase_two_special_timer = 0.4
						_set_action("big_blast")
					"charge_warning":
						phase_two_special = "charge"
						CHARACTER_HURT_AUDIO.play_stream_at(
							self, PHASE_TWO_WHOOSH_SOUND, PHASE_TWO_SFX_VOLUME_DB
						)
						phase_two_special_timer = clampf(
							absf(phase_two_charge_end_x - global_position.x)
								/ PHASE_TWO_CHARGE_SPEED + 0.08,
							0.55,
							1.5
						)
						_set_action("spin")
					"dung_rain_warning":
						phase_two_special = "dung_rain"
						phase_two_special_timer = 0.4
						_set_action("ground_slam")

		"throw":
			if not phase_two_attack_fired and animation_time >= PHASE_TWO_FRAME_DURATION * 2.0:
				_fire_phase_two_spread()
				phase_two_attack_fired = true
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"ball_slam":
			if not phase_two_attack_fired and animation_time >= PHASE_TWO_FRAME_DURATION * 4.0:
				_fire_phase_two_ring()
				phase_two_attack_fired = true
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"leap":
			_set_action("jump")
			if not is_on_floor():
				phase_two_leap_left_ground = true
			elif phase_two_leap_left_ground:
				phase_two_special = "leap_burst"
				phase_two_special_timer = 0.4
				velocity.x = 0.0
				phase_two_attack_fired = false
				_set_action("jump_burst")

		"leap_burst":
			_set_action("jump_burst")
			if not phase_two_attack_fired and animation_time >= PHASE_TWO_FRAME_DURATION * 2.0:
				CHARACTER_HURT_AUDIO.play_stream_at(
					self, PHASE_TWO_GROUND_IMPACT_SOUND, PHASE_TWO_SFX_VOLUME_DB
				)
				_damage_phase_two_area(global_position, 155.0, PHASE_TWO_LEAP_DAMAGE)
				phase_two_attack_fired = true
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"spin":
			_set_action("spin")
			if not phase_two_attack_fired and animation_time >= PHASE_TWO_FRAME_DURATION * 2.0:
				_damage_phase_two_area(global_position, 145.0, PHASE_TWO_SPIN_DAMAGE)
				phase_two_attack_fired = true
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"ground_slam":
			_set_action("ground_slam")
			if not phase_two_attack_fired and animation_time >= PHASE_TWO_FRAME_DURATION * 4.0:
				CHARACTER_HURT_AUDIO.play_stream_at(
					self, PHASE_TWO_GROUND_IMPACT_SOUND, PHASE_TWO_SFX_VOLUME_DB
				)
				_damage_phase_two_area(global_position, 140.0, PHASE_TWO_GROUND_SLAM_DAMAGE)
				_fire_phase_two_cross()
				phase_two_attack_fired = true
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"blast":
			_set_action("big_blast")
			if not phase_two_attack_fired and animation_time >= PHASE_TWO_FRAME_DURATION * 2.0:
				CHARACTER_HURT_AUDIO.play_stream_at(
					self, PHASE_TWO_EXPLOSION_SOUND, PHASE_TWO_SFX_VOLUME_DB
				)
				_damage_phase_two_area(phase_two_special_target, 155.0, PHASE_TWO_BLAST_DAMAGE)
				phase_two_attack_fired = true
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"charge":
			_set_action("spin")
			sprite.rotation += signf(velocity.x) * delta * 8.0
			if not phase_two_attack_fired and absf(player.global_position.x - global_position.x) < 94.0:
				if absf(player.global_position.y - global_position.y) < 100.0:
					player.take_damage(PHASE_TWO_CHARGE_DAMAGE)
					phase_two_attack_fired = true
			var remaining_distance = phase_two_charge_end_x - global_position.x
			velocity.x = signf(remaining_distance) * PHASE_TWO_CHARGE_SPEED
			if absf(remaining_distance) <= PHASE_TWO_CHARGE_SPEED * delta or phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"dung_rain":
			_set_action("ground_slam")
			if not phase_two_attack_fired and animation_time >= PHASE_TWO_FRAME_DURATION * 2.0:
				_fire_phase_two_dung_rain()
				phase_two_attack_fired = true
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

	_update_action_animation(delta)


func _damage_phase_two_area(origin: Vector2, radius: float, damage: int):
	if _player_in_phase_two_range(origin, radius):
		player.take_damage(damage)


func _player_in_phase_two_range(origin: Vector2, radius: float) -> bool:
	if not is_instance_valid(player):
		return false
	var offset = player.global_position - origin
	var vertical_radius = radius * 0.38
	return (
		(offset.x * offset.x) / (radius * radius)
		+ (offset.y * offset.y) / (vertical_radius * vertical_radius)
		<= 1.0
	)


func _finish_phase_two_special():
	phase_two_special = ""
	phase_two_special_timer = 0.0
	velocity.x = 0.0
	sprite.rotation = 0.0
	phase_two_rest_timer = PHASE_TWO_REST_DURATION
	_set_action("walk")


func _get_phase_two_stone_origins() -> Array[Vector2]:
	var camera = get_viewport().get_camera_2d()
	var camera_position = camera.global_position if camera != null else global_position
	var viewport_size = get_viewport_rect().size
	var view_top = camera_position.y - viewport_size.y * 0.5
	var predicted_player_x = _predict_player_x(PHASE_TWO_WARNING_DURATION + 0.35)
	var side_y = clampf(
		player.global_position.y,
		view_top + 48.0,
		minf(view_top + viewport_size.y - 72.0, 550.0)
	)
	var top_x = clampf(
		predicted_player_x,
		ARENA_LEFT_INNER + 70.0,
		ARENA_RIGHT_INNER - 70.0
	)
	var bottom_x = clampf(
		top_x + 140.0,
		ARENA_LEFT_INNER + 70.0,
		ARENA_RIGHT_INNER - 70.0
	)
	if absf(bottom_x - top_x) < 90.0:
		bottom_x = clampf(
			top_x - 140.0,
			ARENA_LEFT_INNER + 70.0,
			ARENA_RIGHT_INNER - 70.0
		)
	var bottom_y = minf(view_top + viewport_size.y - 48.0, 555.0)

	var origins: Array[Vector2] = [
		Vector2(ARENA_LEFT_INNER + 24.0, side_y),
		Vector2(ARENA_RIGHT_INNER - 24.0, side_y),
		Vector2(top_x, view_top + 42.0),
		Vector2(bottom_x, bottom_y)
	]
	return origins


func _create_warning_marker(
	world_position: Vector2,
	radius: float,
	triangle_offset: float = -62.0
) -> Node2D:
	var marker = Node2D.new()
	marker.position = world_position
	marker.z_index = 20

	var danger_points = PackedVector2Array()
	for point_index in range(33):
		var angle = TAU * float(point_index) / 32.0
		danger_points.append(
			Vector2(cos(angle) * radius, sin(angle) * radius * 0.38)
		)

	var danger_zone = Polygon2D.new()
	danger_zone.polygon = danger_points
	danger_zone.color = Color(1.0, 0.24, 0.04, 0.16)
	danger_zone.z_index = -2
	danger_zone.z_as_relative = false
	marker.add_child(danger_zone)

	var danger_outline = Line2D.new()
	danger_outline.points = danger_points
	danger_outline.width = 3.0
	danger_outline.default_color = Color(1.0, 0.43, 0.08, 0.8)
	danger_outline.z_index = -2
	danger_outline.z_as_relative = false
	marker.add_child(danger_outline)

	var triangle = Polygon2D.new()
	triangle.polygon = PackedVector2Array([
		Vector2(0, -18),
		Vector2(17, 13),
		Vector2(-17, 13)
	])
	triangle.position.y = triangle_offset
	triangle.color = Color(1.0, 0.73, 0.12, 1.0)
	marker.add_child(triangle)

	var outline = Line2D.new()
	outline.points = PackedVector2Array([
		Vector2(0, -18),
		Vector2(17, 13),
		Vector2(-17, 13),
		Vector2(0, -18)
	])
	outline.width = 3.0
	outline.default_color = Color(0.18, 0.08, 0.03, 1.0)
	marker.add_child(outline)

	var exclamation = Line2D.new()
	exclamation.points = PackedVector2Array([Vector2(0, -7), Vector2(0, 3)])
	exclamation.width = 3.0
	exclamation.default_color = Color(0.18, 0.08, 0.03, 1.0)
	marker.add_child(exclamation)

	var dot = Polygon2D.new()
	dot.polygon = PackedVector2Array([
		Vector2(-2, 7),
		Vector2(2, 7),
		Vector2(2, 11),
		Vector2(-2, 11)
	])
	dot.color = Color(0.18, 0.08, 0.03, 1.0)
	marker.add_child(dot)

	get_parent().add_child(marker)
	return marker


func _update_warning_markers():
	var pulse = 1.0 + sin(animation_time * 18.0) * 0.14
	for marker in warning_markers:
		if is_instance_valid(marker):
			marker.scale = Vector2.ONE * pulse


func _fire_phase_two_spread():
	var origin = global_position + Vector2(0.0, -52.0)
	var projectile_flight_time = origin.distance_to(player.global_position) / PHASE_TWO_PROJECTILE_SPEED
	var predicted_target = Vector2(
		_predict_player_x(projectile_flight_time),
		player.global_position.y
	)
	var direction = (predicted_target - origin).normalized()
	if direction == Vector2.ZERO:
		direction = Vector2.LEFT
	origin += Vector2(signf(direction.x) * 46.0, 0.0)
	for spread_index in range(3):
		var spread_angle = (float(spread_index) - 1.0) * 0.24
		_spawn_phase_two_projectile(origin, direction.rotated(spread_angle))


func _fire_phase_two_ring():
	var origin = global_position + Vector2(0.0, -48.0)
	for projectile_index in range(8):
		var angle = TAU * float(projectile_index) / 8.0
		_spawn_phase_two_projectile(origin, Vector2.RIGHT.rotated(angle))


func _fire_phase_two_dung_rain():
	var camera = get_viewport().get_camera_2d()
	var camera_position = camera.global_position if camera != null else global_position
	var view_top = camera_position.y - get_viewport_rect().size.y * 0.5
	for target in phase_two_dung_rain_targets:
		_spawn_phase_two_projectile(
			Vector2(target.x, maxf(view_top + 24.0, target.y - 320.0)),
			Vector2.DOWN
		)


func _fire_phase_two_cross():
	var camera = get_viewport().get_camera_2d()
	var camera_position = camera.global_position if camera != null else global_position
	var viewport_size = get_viewport_rect().size
	var view_top = camera_position.y - viewport_size.y * 0.5
	var min_lane_y = view_top + 48.0
	var max_lane_y = minf(view_top + viewport_size.y - 72.0, 550.0)
	var min_lane_x = ARENA_LEFT_INNER + 40.0
	var max_lane_x = ARENA_RIGHT_INNER - 40.0
	var side_y = phase_two_stone_origins[0].y
	var side_lanes: Array[float] = [
		clampf(side_y - 70.0, min_lane_y, max_lane_y),
		side_y,
		clampf(side_y + 70.0, min_lane_y, max_lane_y)
	]
	var top_x = phase_two_stone_origins[2].x
	var top_lanes: Array[float] = [
		clampf(top_x - 100.0, min_lane_x, max_lane_x),
		top_x,
		clampf(top_x + 100.0, min_lane_x, max_lane_x)
	]
	var bottom_x = phase_two_stone_origins[3].x
	var bottom_lanes: Array[float] = [
		clampf(bottom_x - 60.0, min_lane_x, max_lane_x),
		clampf(bottom_x, min_lane_x, max_lane_x),
		clampf(bottom_x + 60.0, min_lane_x, max_lane_x)
	]

	for lane_y in side_lanes:
		_spawn_phase_two_projectile(
			Vector2(phase_two_stone_origins[0].x, lane_y),
			Vector2.RIGHT
		)
		_spawn_phase_two_projectile(
			Vector2(phase_two_stone_origins[1].x, lane_y),
			Vector2.LEFT
		)
	for lane_x in top_lanes:
		_spawn_phase_two_projectile(
			Vector2(lane_x, phase_two_stone_origins[2].y),
			Vector2.DOWN
		)
	for lane_x in bottom_lanes:
		_spawn_phase_two_projectile(
			Vector2(lane_x, phase_two_stone_origins[3].y),
			Vector2.UP
		)


func _spawn_phase_two_projectile(origin: Vector2, direction: Vector2):
	var projectile = DUNG_BALL_PROJECTILE_SCENE.instantiate() as DungBallProjectile
	projectile.direction = direction
	projectile.speed = PHASE_TWO_PROJECTILE_SPEED
	projectile.damage = PHASE_TWO_DAMAGE
	active_projectiles.append(projectile)
	get_parent().add_child(projectile)
	projectile.global_position = origin


func _create_stun_indicator():
	stun_indicator = Label.new()
	stun_indicator.text = "★★★"
	stun_indicator.position = Vector2(-36, -94)
	stun_indicator.add_theme_color_override("font_color", Color(1.0, 0.84, 0.18, 1.0))
	stun_indicator.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.03, 1.0))
	stun_indicator.add_theme_constant_override("outline_size", 3)
	stun_indicator.add_theme_font_size_override("font_size", 20)
	stun_indicator.hide()
	add_child(stun_indicator)


func _clear_warning_markers():
	for marker in warning_markers:
		if is_instance_valid(marker):
			marker.queue_free()
	warning_markers.clear()


func _exit_tree():
	_clear_warning_markers()
	for projectile in active_projectiles:
		if is_instance_valid(projectile):
			projectile.queue_free()


func take_damage(damage):
	if health <= 0:
		return

	health -= damage
	CHARACTER_HURT_AUDIO.play_at(self)
	health_bar.value = maxf(health, 0.0)
	if health > 0:
		if phase == 1 or phase_two_special == "":
			_set_action("hit")
		return

	if phase == 1:
		rolling_sound_player.stop()
		phase_defeated.emit()
		phase = 2
		max_health = PHASE_TWO_HEALTH
		health = max_health
		health_bar.max_value = max_health
		health_bar.value = health
		phase_one_stunned = false
		stun_indicator.hide()
		sprite.rotation = 0.0
		_clear_warning_markers()
		phase_two_rest_timer = 0.8
		phase_two_intro_timer = PHASE_TWO_INTRO_DURATION
		phase_two_attack_index = 0
		phase_two_stone_origins.clear()
		phase_two_special = ""
		phase_two_attack_fired = false
		phase_two_leap_left_ground = false
		_set_action("guard")
		return

	CHARACTER_HURT_AUDIO.play_boss_death_at(self)
	phase_defeated.emit()
	queue_free()


func _set_action(action_name: String):
	if current_action == action_name:
		return
	current_action = action_name
	animation_frame = 0
	animation_time = 0.0
	_update_action_animation(0.0)


func _update_action_animation(_delta):
	if phase == 2:
		var phase_two_sequence = _get_phase_two_sequence(current_action)
		var frame_count = _get_phase_two_frame_count(current_action)
		if current_action == "walk" or current_action == "guard" or current_action == "spin":
			animation_frame = int(animation_time / PHASE_TWO_FRAME_DURATION) % frame_count
		else:
			animation_frame = mini(
				int(animation_time / PHASE_TWO_FRAME_DURATION),
				frame_count - 1
			)
		var phase_two_frame_width = phase_two_sequence.get_width() / float(frame_count)
		var phase_two_region = AtlasTexture.new()
		phase_two_region.atlas = phase_two_sequence
		phase_two_region.region = Rect2(
			animation_frame * phase_two_frame_width,
			0.0,
			phase_two_frame_width,
			phase_two_sequence.get_height()
		)
		sprite.texture = phase_two_region
		sprite.scale = Vector2(1.2, 1.2)
		if is_instance_valid(player):
			if absf(velocity.x) > 1.0:
				sprite.flip_h = velocity.x < 0.0
			elif phase_two_special != "":
				sprite.flip_h = phase_two_facing_left
			else:
				sprite.flip_h = player.global_position.x < global_position.x
		return

	var sequence: Texture2D
	match current_action:
		"push":
			sequence = push_sequence
		"dizzy":
			sequence = roll_sequence
		"hit":
			sequence = idle_sequence
		_:
			sequence = idle_sequence

	animation_frame = int(animation_time / 0.10) % BEETLE_FRAME_COUNT
	var frame_width = sequence.get_width() / float(BEETLE_FRAME_COUNT)
	var region = AtlasTexture.new()
	region.atlas = sequence
	region.region = Rect2(
		animation_frame * frame_width,
		0.0,
		frame_width,
		sequence.get_height()
	)
	sprite.texture = region
	sprite.scale = Vector2(0.8, 0.8)


func _get_phase_two_sequence(action_name: String) -> Texture2D:
	match action_name:
		"walk":
			return phase_two_walk
		"throw":
			return phase_two_throw
		"ball_slam":
			return phase_two_ball_slam
		"jump":
			return phase_two_jump_strike
		"jump_burst":
			return phase_two_jump_burst
		"ground_slam":
			return phase_two_ground_slam
		"spin":
			return phase_two_spin
		"big_blast":
			return phase_two_big_blast
		_:
			return phase_two_guard


func _get_phase_two_frame_count(action_name: String) -> int:
	match action_name:
		"walk":
			return 6
		"ball_slam":
			return 6
		"jump", "jump_burst", "ground_slam":
			return 5
		"spin", "throw":
			return 4
		"big_blast":
			return 3
		_:
			return 5
