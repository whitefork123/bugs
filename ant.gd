
extends CharacterBody2D
enum AntState {
	PATROL,
	CHASE,
	ATTACK,
	RETURN
}

var current_state = AntState.PATROL
var start_position: Vector2

const RETURN_DISTANCE = 300.0
const PATROL_RANGE = 120.0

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
	start_position = global_position
	player = get_tree().get_first_node_in_group("player")
	print("螞蟻找到的玩家：", player)
	
func _physics_process(delta):
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0

	if attack_timer > 0:
		attack_timer -= delta

	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")

	if player != null:
		var distance = global_position.distance_to(player.global_position)
		var home_distance = global_position.distance_to(start_position)

		if distance <= ATTACK_DISTANCE:
			current_state = AntState.ATTACK
		elif distance <= DETECT_DISTANCE and home_distance < RETURN_DISTANCE:
			current_state = AntState.CHASE
		elif home_distance >= RETURN_DISTANCE:
			current_state = AntState.RETURN
		else:
			current_state = AntState.PATROL

	match current_state:

		AntState.PATROL:
			velocity.x = direction * SPEED

			if abs(global_position.x - start_position.x) >= PATROL_RANGE:
				direction *= -1

		AntState.CHASE:
			direction = sign(player.global_position.x - global_position.x)
			velocity.x = direction * CHASE_SPEED

		AntState.ATTACK:
			velocity.x = 0

			if attack_timer <= 0 and player != null:
				player.take_damage(ATTACK_DAMAGE)
				attack_timer = ATTACK_COOLDOWN
				print("螞蟻攻擊玩家！")

		AntState.RETURN:
			if abs(global_position.x - start_position.x) < 5:
				current_state = AntState.PATROL
				velocity.x = 0
			else:
				direction = sign(start_position.x - global_position.x)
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
