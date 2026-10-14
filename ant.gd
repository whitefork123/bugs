
extends CharacterBody2D

const SPEED = 60.0
const CHASE_SPEED = 100.0
const GRAVITY = 1200.0
const DETECT_DISTANCE = 200.0

var direction = 1
var player = null
const MAX_HEALTH = 30
var health = MAX_HEALTH
const ATTACK_DISTANCE = 50.0
const ATTACK_DAMAGE = 5
const ATTACK_COOLDOWN = 1.0

var attack_timer = 0.0

func _ready():
	add_to_group("enemies")
	player = get_tree().get_first_node_in_group("player")
	print("螞蟻找到的玩家：", player)

func _physics_process(delta):
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")

	if player != null:
		var distance = abs(global_position.x - player.global_position.x)

		if distance <= DETECT_DISTANCE:
			if player.global_position.x < global_position.x:
				direction = -1
			else:
				direction = 1

			if distance <= ATTACK_DISTANCE:
				velocity.x = 0

				if attack_timer <= 0:
					player.take_damage(ATTACK_DAMAGE)
					attack_timer = ATTACK_COOLDOWN
					print("螞蟻攻擊玩家！")
			else:
				velocity.x = direction * CHASE_SPEED
	else:
		velocity.x = direction * SPEED
	move_and_slide()

	if is_on_wall():
		direction *= -1

func take_damage(damage):
	health -= damage
	print("螞蟻受到 ", damage, " 點傷害，目前血量：", health)

	if health <= 0:
		die()

func die():
	print("螞蟻被擊敗！")
	queue_free()
