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
const PHASE_TWO_DAMAGE = 14
const PHASE_TWO_WARNING_DURATION = 0.9
const PHASE_TWO_BARRAGE_DURATION = 5.0
const PHASE_TWO_REST_DURATION = 3.0
const PHASE_TWO_SHOT_INTERVAL = 0.8
const PHASE_TWO_PROJECTILE_SPEED = 390.0
const PHASE_TWO_INTRO_DURATION = 0.65
const PHASE_TWO_SPECIAL_WARNING = 0.85
const PHASE_TWO_LEAP_SPEED = -640.0
const PHASE_TWO_LEAP_HORIZONTAL_SPEED = 230.0
const PHASE_TWO_LEAP_DAMAGE = 28
const PHASE_TWO_SPIN_DURATION = 1.35
const PHASE_TWO_SPIN_DAMAGE = 20
const PHASE_TWO_BLAST_DAMAGE = 32
const ARENA_LEFT_INNER = 3320.0
const ARENA_RIGHT_INNER = 4280.0
const DUNG_BALL_PROJECTILE_SCENE = preload("res://dung_ball_projectile.tscn")

enum BarrageState { REST, WARNING, ACTIVE }

var phase = 1
var max_health = PHASE_ONE_HEALTH
var health = PHASE_ONE_HEALTH
var phase_one_direction = -1.0
var phase_one_base_speed = PHASE_ONE_START_SPEED
var phase_one_speed = PHASE_ONE_START_SPEED
var phase_one_stunned = false
var phase_one_stun_timer = 0.0
var hit_player_this_run = false
var barrage_state = BarrageState.REST
var barrage_timer = 0.0
var barrage_shot_timer = 0.0
var warning_origins: Array[Vector2] = []
var warning_markers: Array[Node2D] = []
var active_projectiles: Array[DungBallProjectile] = []
var phase_two_intro_timer = 0.0
var phase_two_attack_index = 0
var phase_two_wave_index = 0
var phase_two_move_direction = 1.0
var phase_two_special = ""
var phase_two_special_timer = 0.0
var phase_two_special_target = Vector2.ZERO
var phase_two_special_hit = false
var phase_two_leap_left_ground = false
var phase_two_throw_pending = false
var phase_two_throw_timer = 0.0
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
var phase_two_aura: Texture2D
var animation_time = 0.0
var animation_frame = 0
var current_action = "idle"
var stun_indicator: Label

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
	phase_two_aura = load("res://dung_beetle_p2_aura.png")
	sprite.texture = idle_sequence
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
		_process_phase_two_barrage(delta)
		move_and_slide()
	else:
		_process_push_movement(delta)


func _process_push_movement(delta):
	if phase_one_stunned:
		velocity.x = 0.0
		phase_one_stun_timer -= delta
		sprite.rotation = sin(animation_time * 16.0) * 0.12
		_set_action("dizzy")
		stun_indicator.visible = true
		_update_action_animation(delta)
		move_and_slide()
		if phase_one_stun_timer <= 0.0:
			phase_one_stunned = false
			phase_one_speed = phase_one_base_speed
			hit_player_this_run = false
			sprite.rotation = 0.0
			stun_indicator.hide()
			_set_action("push")
		return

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
	phase_one_stun_timer = PHASE_ONE_STUN_DURATION
	phase_one_direction *= -1.0
	phase_one_base_speed = minf(
		phase_one_base_speed + PHASE_ONE_SPEED_INCREMENT,
		PHASE_ONE_MAX_SPEED * 0.65
	)
	velocity.x = 0.0
	stun_indicator.show()
	_set_action("dizzy")


func _process_phase_two_barrage(delta):
	if phase_two_intro_timer > 0.0:
		phase_two_intro_timer = maxf(phase_two_intro_timer - delta, 0.0)
		velocity.x = 0.0
		sprite.rotation = 0.0
		_set_action("aura")
		_update_action_animation(delta)
		return

	if phase_two_special != "":
		_process_phase_two_special(delta)
		return

	if phase_two_throw_pending:
		phase_two_throw_timer -= delta
		if phase_two_throw_timer <= 0.0:
			phase_two_throw_pending = false
			_fire_phase_two_spread()

	if barrage_state == BarrageState.REST:
		barrage_timer -= delta
		_set_phase_two_movement(115.0)
		_set_action("walk")
		_update_action_animation(delta)
		if barrage_timer <= 0.0:
			match phase_two_attack_index % 4:
				0:
					_start_phase_two_warning()
				1:
					_start_phase_two_special("leap")
				2:
					_start_phase_two_special("spin")
				3:
					_start_phase_two_special("blast")
			phase_two_attack_index += 1
		return

	if barrage_state == BarrageState.WARNING:
		_set_phase_two_movement(145.0)
		barrage_timer -= delta
		_set_action("aura")
		_update_warning_markers()
		_update_action_animation(delta)
		if barrage_timer <= 0.0:
			barrage_state = BarrageState.ACTIVE
			barrage_timer = PHASE_TWO_BARRAGE_DURATION
			barrage_shot_timer = 0.0
			phase_two_wave_index = 0
		return

	_set_phase_two_movement(165.0)
	barrage_timer -= delta
	if barrage_timer <= 0.0:
		barrage_state = BarrageState.REST
		barrage_timer = PHASE_TWO_REST_DURATION
		_clear_warning_markers()
		_set_action("walk")
		_update_action_animation(delta)
		return

	barrage_shot_timer -= delta
	if barrage_shot_timer <= 0.0:
		_fire_phase_two_wave()
	_update_warning_markers()
	_update_action_animation(delta)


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


func _start_phase_two_special(special_name: String):
	_clear_warning_markers()
	velocity.x = 0.0
	phase_two_special = special_name + "_warning"
	phase_two_special_timer = PHASE_TWO_SPECIAL_WARNING
	phase_two_special_hit = false
	phase_two_leap_left_ground = false

	if special_name == "spin":
		phase_two_special_target = global_position + Vector2(0.0, -48.0)
		_set_action("spin")
	else:
		phase_two_special_target = Vector2(
			clampf(player.global_position.x, ARENA_LEFT_INNER + 70.0, ARENA_RIGHT_INNER - 70.0),
			575.0
		)
		_set_action("aura")

	warning_markers.append(_create_warning_marker(phase_two_special_target))


func _process_phase_two_special(delta):
	phase_two_special_timer -= delta
	velocity.x = 0.0

	match phase_two_special:
		"leap_warning", "spin_warning", "blast_warning":
			_update_warning_markers()
			if phase_two_special_timer <= 0.0:
				_clear_warning_markers()
				match phase_two_special:
					"leap_warning":
						phase_two_special = "leap"
						phase_two_special_timer = 2.5
						var horizontal_distance = phase_two_special_target.x - global_position.x
						velocity.x = clampf(horizontal_distance, -PHASE_TWO_LEAP_HORIZONTAL_SPEED, PHASE_TWO_LEAP_HORIZONTAL_SPEED)
						velocity.y = PHASE_TWO_LEAP_SPEED
						_set_action("jump")
					"spin_warning":
						phase_two_special = "spin"
						phase_two_special_timer = PHASE_TWO_SPIN_DURATION
						_set_action("spin")
					"blast_warning":
						phase_two_special = "blast"
						phase_two_special_timer = 0.55
						_set_action("big_blast")
						_damage_phase_two_area(phase_two_special_target, 210.0, PHASE_TWO_BLAST_DAMAGE)

		"leap":
			_set_action("jump")
			if not is_on_floor():
				phase_two_leap_left_ground = true
			elif phase_two_leap_left_ground or phase_two_special_timer <= 0.0:
				phase_two_special = "leap_burst"
				phase_two_special_timer = 0.55
				velocity.x = 0.0
				_set_action("jump_burst")
				_damage_phase_two_area(global_position, 190.0, PHASE_TWO_LEAP_DAMAGE)

		"leap_burst":
			_set_action("jump_burst")
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"spin":
			_set_action("spin")
			sprite.rotation += delta * 14.0
			if not phase_two_special_hit and _player_in_phase_two_range(global_position, 150.0):
				player.take_boss_hit(PHASE_TWO_SPIN_DAMAGE)
				phase_two_special_hit = true
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

		"blast":
			_set_action("big_blast")
			if phase_two_special_timer <= 0.0:
				_finish_phase_two_special()

	_update_action_animation(delta)


func _damage_phase_two_area(origin: Vector2, radius: float, damage: int):
	if _player_in_phase_two_range(origin, radius):
		player.take_boss_hit(damage)


func _player_in_phase_two_range(origin: Vector2, radius: float) -> bool:
	if not is_instance_valid(player):
		return false
	return (
		absf(player.global_position.x - origin.x) <= radius
		and absf(player.global_position.y - origin.y) <= 150.0
	)


func _finish_phase_two_special():
	phase_two_special = ""
	phase_two_special_timer = 0.0
	velocity.x = 0.0
	sprite.rotation = 0.0
	barrage_state = BarrageState.REST
	barrage_timer = 1.8
	_set_action("walk")


func _start_phase_two_warning():
	warning_origins = _get_phase_two_attack_origins()
	barrage_state = BarrageState.WARNING
	barrage_timer = PHASE_TWO_WARNING_DURATION
	velocity.x = 0.0
	for origin in warning_origins:
		warning_markers.append(_create_warning_marker(origin))


func _get_phase_two_attack_origins() -> Array[Vector2]:
	var camera = get_viewport().get_camera_2d()
	var camera_position = camera.global_position if camera != null else global_position
	var viewport_size = get_viewport_rect().size
	var view_top = camera_position.y - viewport_size.y * 0.5
	var target = player.global_position
	var side_y = clampf(
		target.y,
		view_top + 48.0,
		minf(view_top + viewport_size.y - 72.0, 550.0)
	)
	var top_x = clampf(target.x, ARENA_LEFT_INNER + 70.0, ARENA_RIGHT_INNER - 70.0)
	var bottom_x = clampf(top_x + 140.0, ARENA_LEFT_INNER + 70.0, ARENA_RIGHT_INNER - 70.0)
	if absf(bottom_x - top_x) < 90.0:
		bottom_x = clampf(top_x - 140.0, ARENA_LEFT_INNER + 70.0, ARENA_RIGHT_INNER - 70.0)
	var bottom_y = minf(view_top + viewport_size.y - 48.0, 555.0)

	var origins: Array[Vector2] = [
		Vector2(ARENA_LEFT_INNER + 24.0, side_y),
		Vector2(ARENA_RIGHT_INNER - 24.0, side_y),
		Vector2(top_x, view_top + 42.0),
		Vector2(bottom_x, bottom_y)
	]
	return origins


func _create_warning_marker(world_position: Vector2) -> Node2D:
	var marker = Node2D.new()
	marker.position = world_position
	marker.z_index = 20

	var triangle = Polygon2D.new()
	triangle.polygon = PackedVector2Array([
		Vector2(0, -18),
		Vector2(17, 13),
		Vector2(-17, 13)
	])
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


func _fire_phase_two_wave():
	match phase_two_wave_index % 3:
		0:
			_set_action("throw")
			phase_two_throw_pending = true
			phase_two_throw_timer = 0.3
		1:
			_set_action("ball_slam")
			_fire_phase_two_ring()
		2:
			_set_action("ground_slam")
			_fire_phase_two_cross()
	phase_two_wave_index += 1
	barrage_shot_timer = PHASE_TWO_SHOT_INTERVAL


func _fire_phase_two_spread():
	var origin = global_position + Vector2(0.0, -52.0)
	var direction = (player.global_position - origin).normalized()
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


func _fire_phase_two_cross():
	var camera = get_viewport().get_camera_2d()
	var camera_position = camera.global_position if camera != null else global_position
	var viewport_size = get_viewport_rect().size
	var view_top = camera_position.y - viewport_size.y * 0.5
	var min_lane_y = view_top + 48.0
	var max_lane_y = minf(view_top + viewport_size.y - 72.0, 550.0)
	var min_lane_x = ARENA_LEFT_INNER + 40.0
	var max_lane_x = ARENA_RIGHT_INNER - 40.0
	var side_y = warning_origins[0].y
	var side_lanes: Array[float] = [
		clampf(side_y - 70.0, min_lane_y, max_lane_y),
		side_y,
		clampf(side_y + 70.0, min_lane_y, max_lane_y)
	]
	var top_x = warning_origins[2].x
	var top_lanes: Array[float] = [
		clampf(top_x - 100.0, min_lane_x, max_lane_x),
		top_x,
		clampf(top_x + 100.0, min_lane_x, max_lane_x)
	]
	var bottom_x = warning_origins[3].x
	var bottom_lanes: Array[float] = [
		clampf(bottom_x - 60.0, min_lane_x, max_lane_x),
		clampf(bottom_x, min_lane_x, max_lane_x),
		clampf(bottom_x + 60.0, min_lane_x, max_lane_x)
	]

	for lane_y in side_lanes:
		_spawn_phase_two_projectile(Vector2(warning_origins[0].x, lane_y), Vector2.RIGHT)
		_spawn_phase_two_projectile(Vector2(warning_origins[1].x, lane_y), Vector2.LEFT)
	for lane_x in top_lanes:
		_spawn_phase_two_projectile(Vector2(lane_x, warning_origins[2].y), Vector2.DOWN)
	for lane_x in bottom_lanes:
		_spawn_phase_two_projectile(Vector2(lane_x, warning_origins[3].y), Vector2.UP)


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
	stun_indicator.position = Vector2(-36, -112)
	stun_indicator.add_theme_color_override("font_color", Color(1.0, 0.84, 0.18, 1.0))
	stun_indicator.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.03, 1.0))
	stun_indicator.add_theme_constant_override("outline_size", 3)
	stun_indicator.add_theme_font_size_override("font_size", 22)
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
		_set_action("hit")
		return

	if phase == 1:
		phase_defeated.emit()
		phase = 2
		max_health = PHASE_TWO_HEALTH
		health = max_health
		health_bar.max_value = max_health
		health_bar.value = health
		phase_one_stunned = false
		stun_indicator.hide()
		sprite.rotation = 0.0
		barrage_state = BarrageState.REST
		barrage_timer = 0.0
		phase_two_intro_timer = PHASE_TWO_INTRO_DURATION
		phase_two_attack_index = 0
		phase_two_wave_index = 0
		phase_two_special = ""
		phase_two_throw_pending = false
		phase_two_throw_timer = 0.0
		_set_action("aura")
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
		animation_frame = int(animation_time / 0.10) % frame_count
		var phase_two_region = AtlasTexture.new()
		phase_two_region.atlas = phase_two_sequence
		phase_two_region.region = _get_frame_region(
			phase_two_sequence, animation_frame, frame_count
		)
		sprite.texture = phase_two_region
		sprite.scale = Vector2(1.2, 1.2)
		if is_instance_valid(player):
			sprite.flip_h = player.global_position.x > global_position.x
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
	var region = AtlasTexture.new()
	region.atlas = sequence
	region.region = _get_frame_region(sequence, animation_frame, BEETLE_FRAME_COUNT)
	sprite.texture = region
	sprite.scale = Vector2(0.8, 0.8)


func _get_frame_region(sequence: Texture2D, frame_index: int, frame_count: int) -> Rect2:
	var texture_width = sequence.get_width()
	var frame_start = floori(float(texture_width * frame_index) / frame_count)
	var frame_end = floori(float(texture_width * (frame_index + 1)) / frame_count)
	return Rect2(frame_start, 0.0, frame_end - frame_start, sequence.get_height())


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
		"aura":
			return phase_two_aura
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
		"spin", "throw", "aura":
			return 4
		"big_blast":
			return 3
		_:
			return 5
