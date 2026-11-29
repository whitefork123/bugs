extends CharacterBody2D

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
const ARENA_LEFT_INNER = 3320.0
const ARENA_RIGHT_INNER = 4280.0
const DUNG_BALL_PROJECTILE_SCENE = preload("res://dung_ball_projectile.tscn")

enum BarrageState { REST, WARNING, ACTIVE }

@export var phase_two_texture: Texture2D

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
var player

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $ProgressBar

var idle_sequence: Texture2D
var push_sequence: Texture2D
var roll_sequence: Texture2D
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

	_process_push_movement(delta)
	if phase == 2:
		_process_phase_two_barrage(delta)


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
	if barrage_state == BarrageState.REST:
		barrage_timer -= delta
		if barrage_timer <= 0.0:
			_start_phase_two_warning()
		return

	if barrage_state == BarrageState.WARNING:
		barrage_timer -= delta
		_update_warning_markers()
		if barrage_timer <= 0.0:
			barrage_state = BarrageState.ACTIVE
			barrage_timer = PHASE_TWO_BARRAGE_DURATION
			barrage_shot_timer = 0.0
		return

	barrage_timer -= delta
	if barrage_timer <= 0.0:
		barrage_state = BarrageState.REST
		barrage_timer = PHASE_TWO_REST_DURATION
		_clear_warning_markers()
		return

	barrage_shot_timer -= delta
	if barrage_shot_timer <= 0.0:
		_fire_phase_two_wave()
	_update_warning_markers()


func _start_phase_two_warning():
	warning_origins = _get_phase_two_attack_origins()
	barrage_state = BarrageState.WARNING
	barrage_timer = PHASE_TWO_WARNING_DURATION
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
	barrage_shot_timer = PHASE_TWO_SHOT_INTERVAL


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
		_set_action("special")
		return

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
	if phase == 2 and phase_two_texture != null:
		sprite.texture = phase_two_texture
		sprite.scale = Vector2(0.8, 0.8)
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
