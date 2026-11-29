extends CharacterBody2D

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

@onready var sprite: Sprite2D = $Sprite2D


func _ready():
	add_to_group("enemies")
	start_position = global_position
	player = get_tree().get_first_node_in_group("player")


func _physics_process(delta):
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
			velocity.x = 0.0
			if attack_timer <= 0.0:
				player.take_damage(ATTACK_DAMAGE)
				attack_timer = ATTACK_COOLDOWN
		elif distance <= DETECT_DISTANCE:
			direction = signf(horizontal_distance)
			velocity.x = direction * CHASE_SPEED
		else:
			_patrol()
	else:
		_patrol()

	move_and_slide()
	sprite.flip_h = direction < 0


func _patrol():
	if direction > 0 and global_position.x >= start_position.x + PATROL_RANGE:
		direction = -1
	elif direction < 0 and global_position.x <= start_position.x - PATROL_RANGE:
		direction = 1

	velocity.x = direction * PATROL_SPEED


func take_damage(damage):
	health -= damage
	if health <= 0:
		queue_free()
