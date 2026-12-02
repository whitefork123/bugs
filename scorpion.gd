extends CharacterBody2D

const CHARACTER_HURT_AUDIO = preload("res://character_hurt_audio.gd")

const GRAVITY = 1200.0
const PATROL_RANGE = 90.0
const DETECT_DISTANCE = 280.0
const ATTACK_DISTANCE = 58.0
const PATROL_SPEED = 55.0
const CHASE_SPEED = 95.0
const ATTACK_DAMAGE = 8
const ATTACK_COOLDOWN = 1.4
const MAX_HEALTH = 36

var health = MAX_HEALTH
var start_position = Vector2.ZERO
var player
var direction = 1
var attack_timer = 0.0
var attack_style_index = 0

@onready var sprite: Sprite2D = $Sprite2D
var attack_sequence: Texture2D
var walk_sequence: Texture2D
var animation_time = 0.0
var animation_frame = 0
var current_action = "idle"

const SCORPION_FRAME_COUNT = 4


func _ready():
	add_to_group("enemies")
	start_position = global_position
	player = get_tree().get_first_node_in_group("player")
	attack_sequence = load("res://scorpion_attack_sequence.png")
	walk_sequence = load("res://scorpion_walk_sequence.png")
	sprite.texture = walk_sequence
	_set_action("idle")


func _physics_process(delta):
	animation_time += delta
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0

	attack_timer = maxf(attack_timer - delta, 0.0)
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")

	if is_instance_valid(player):
		var horizontal_distance = player.global_position.x - global_position.x
		var vertical_distance = absf(player.global_position.y - global_position.y)
		var distance = absf(horizontal_distance)

		if distance <= ATTACK_DISTANCE and vertical_distance <= 70.0:
			if horizontal_distance != 0.0:
				direction = signf(horizontal_distance)
			velocity.x = 0.0
			if attack_timer <= 0.0:
				CHARACTER_HURT_AUDIO.play_scorpion_attack_at(self)
				match attack_style_index % 3:
					0:
						_set_action("stab")
						player.take_damage(ATTACK_DAMAGE)
					1:
						_set_action("poison")
						player.take_damage(ATTACK_DAMAGE - 2)
					2:
						_set_action("jump")
						velocity.y = -420.0
						player.take_damage(ATTACK_DAMAGE)
				attack_style_index += 1
				attack_timer = ATTACK_COOLDOWN
		elif distance <= DETECT_DISTANCE:
			direction = signf(horizontal_distance)
			velocity.x = direction * CHASE_SPEED
			_set_action("walk")
		else:
			_patrol()
	else:
		_patrol()

	move_and_slide()
	sprite.flip_h = direction > 0
	_update_action_animation(delta)


func _patrol():
	if direction > 0 and global_position.x >= start_position.x + PATROL_RANGE:
		direction = -1
	elif direction < 0 and global_position.x <= start_position.x - PATROL_RANGE:
		direction = 1

	velocity.x = direction * PATROL_SPEED
	_set_action("walk")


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
			sequence = walk_sequence
		"stab":
			sequence = attack_sequence
		"poison":
			sequence = attack_sequence
		"jump":
			sequence = attack_sequence
		_:
			sequence = walk_sequence

	animation_frame = int(animation_time / 0.10) % SCORPION_FRAME_COUNT
	var region = AtlasTexture.new()
	region.atlas = sequence
	var frame_width = sequence.get_width() / float(SCORPION_FRAME_COUNT)
	region.region = Rect2(animation_frame * frame_width, 0.0, frame_width, sequence.get_height())
	sprite.texture = region
	sprite.scale = Vector2(0.72, 0.72)


func take_damage(damage):
	health -= damage
	CHARACTER_HURT_AUDIO.play_at(self)
	if health <= 0:
		queue_free()
