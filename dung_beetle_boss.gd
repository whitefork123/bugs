extends CharacterBody2D

signal phase_defeated

const GRAVITY = 1200.0
const PHASE_ONE_HEALTH = 120
const PHASE_TWO_HEALTH = 180
const PHASE_ONE_SPEED = 300.0
const PHASE_TWO_SPEED = 520.0
const PHASE_ONE_DAMAGE = 16
const PHASE_TWO_DAMAGE = 26

@export var phase_two_texture: Texture2D
var phase = 1
var max_health = PHASE_ONE_HEALTH
var health = PHASE_ONE_HEALTH
var attack_timer = 1.0
var windup_timer = 0.0
var charge_timer = 0.0
var charge_direction = 1.0
var is_winding_up = false
var is_charging = false
var hit_player_this_charge = false
var attack_style_index = 0
var player

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $ProgressBar
var idle_sequence: Texture2D
var push_sequence: Texture2D
var roll_sequence: Texture2D
var animation_time = 0.0
var animation_frame = 0
var current_action = "idle"

const BEETLE_FRAME_COUNT = 4


func _ready():
	add_to_group("boss")
	player = get_tree().get_first_node_in_group("player")
	health_bar.max_value = max_health
	health_bar.value = health
	idle_sequence = load("res://dung_beetle_idle_sequence.png")
	push_sequence = load("res://dung_beetle_push_sequence.png")
	roll_sequence = load("res://dung_beetle_roll_sequence.png")
	sprite.texture = idle_sequence
	_set_action("idle")


func _physics_process(delta):
	animation_time += delta
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if not is_instance_valid(player):
			return

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0

	attack_timer = maxf(attack_timer - delta, 0.0)

	if is_winding_up:
		velocity.x = 0.0
		sprite.flip_h = charge_direction > 0.0
		_update_action_animation(delta)
		windup_timer -= delta
		if windup_timer <= 0.0:
			_start_charge()
		move_and_slide()
		return

	if is_charging:
		_update_action_animation(delta)
		_charge(delta)
		return

	var horizontal_distance = player.global_position.x - global_position.x
	var vertical_distance = absf(player.global_position.y - global_position.y)
	var distance = absf(horizontal_distance)
	var approach_speed = 70.0 if phase == 1 else 120.0

	if distance > 150.0:
		charge_direction = signf(horizontal_distance)
		velocity.x = charge_direction * approach_speed
		_set_action("walk")
	else:
		velocity.x = 0.0
		_set_action("idle")
		if attack_timer <= 0.0 and vertical_distance <= 100.0:
			is_winding_up = true
			windup_timer = 0.65 if phase == 1 else 0.4
			charge_direction = signf(horizontal_distance)
			if charge_direction == 0.0:
				charge_direction = 1.0
			hit_player_this_charge = false
			match attack_style_index % 5:
				0:
					_set_action("push")
				1:
					_set_action("throw")
				2:
					_set_action("create")
				3:
					_set_action("jump")
				4:
					_set_action("special")
			attack_style_index += 1

	sprite.flip_h = charge_direction > 0.0
	move_and_slide()
	_update_action_animation(delta)


func _start_charge():
	is_winding_up = false
	is_charging = true
	charge_timer = 0.85 if phase == 1 else 1.0
	if phase == 2:
		_set_action("special")
	else:
		_set_action("roll")


func _charge(delta):
	var charge_speed = PHASE_ONE_SPEED if phase == 1 else PHASE_TWO_SPEED
	velocity.x = charge_direction * charge_speed
	sprite.flip_h = charge_direction > 0.0
	sprite.rotation += delta * charge_direction * (7.0 if phase == 1 else 11.0)
	charge_timer -= delta
	move_and_slide()

	if not hit_player_this_charge and absf(player.global_position.x - global_position.x) < 58.0 and absf(player.global_position.y - global_position.y) < 82.0:
		player.take_damage(PHASE_ONE_DAMAGE if phase == 1 else PHASE_TWO_DAMAGE)
		hit_player_this_charge = true

	if is_on_wall() or charge_timer <= 0.0:
		is_charging = false
		sprite.rotation = 0.0
		velocity.x = 0.0
		attack_timer = 1.8 if phase == 1 else 1.1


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
		_set_action("special")
		attack_timer = 0.8
		return

	queue_free()
	phase_defeated.emit()


func _set_action(action_name: String):
	if current_action == action_name:
		return
	current_action = action_name
	animation_frame = 0
	animation_time = 0.0
	_update_action_animation(0.0)


func _update_action_animation(_delta):
	var sequence: Texture2D
	match current_action:
		"walk":
			sequence = idle_sequence
		"push":
			sequence = push_sequence
		"roll":
			sequence = roll_sequence
		"throw":
			sequence = push_sequence
		"create":
			sequence = push_sequence
		"jump":
			sequence = roll_sequence
		"hit":
			sequence = idle_sequence
		"special":
			sequence = roll_sequence
		_:
			sequence = idle_sequence

	animation_frame = int(animation_time / 0.10) % BEETLE_FRAME_COUNT
	var region = AtlasTexture.new()
	region.atlas = sequence
	region.region = Rect2(animation_frame * (sequence.get_width() / float(BEETLE_FRAME_COUNT)), 0.0, sequence.get_width() / float(BEETLE_FRAME_COUNT), sequence.get_height())
	sprite.texture = region
	sprite.scale = Vector2(0.8, 0.8)
