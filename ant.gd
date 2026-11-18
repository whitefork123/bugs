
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

@onready var anim = $AnimatedSprite2D


func _ready():
	add_to_group("enemies")
	start_position = global_position
	player = get_tree().get_first_node_in_group("player")

	print("螞蟻找到的玩家：", player)

	anim.animation_finished.connect(_on_animation_finished)
	anim.play("idle")


func _physics_process(delta):
	# 重力
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0

	# 攻擊冷卻
	if attack_timer > 0:
		attack_timer -= delta

	# 尋找玩家
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")

	if player != null:
		var distance = global_position.distance_to(player.global_position)
		var home_distance = global_position.distance_to(start_position)

		# 攻擊狀態判斷
		if current_state == AntState.ATTACK:
			if distance > ATTACK_DISTANCE + 20:
				if distance <= DETECT_DISTANCE and home_distance < RETURN_DISTANCE:
					current_state = AntState.CHASE
				elif home_distance >= RETURN_DISTANCE:
					current_state = AntState.RETURN
				else:
					current_state = AntState.PATROL

		elif distance <= ATTACK_DISTANCE:
			current_state = AntState.ATTACK

		elif distance <= DETECT_DISTANCE and home_distance < RETURN_DISTANCE:
			current_state = AntState.CHASE

		elif home_distance >= RETURN_DISTANCE:
			current_state = AntState.RETURN

		else:
			current_state = AntState.PATROL

	# 狀態執行
	match current_state:

		AntState.PATROL:
			# 左右巡邏，避免反覆切換方向
			if direction > 0 and global_position.x >= start_position.x + PATROL_RANGE:
				direction = -1
			elif direction < 0 and global_position.x <= start_position.x - PATROL_RANGE:
				direction = 1

			velocity.x = direction * SPEED

		AntState.CHASE:
			var target_direction = sign(player.global_position.x - global_position.x)

			if target_direction != 0:
				direction = target_direction

			velocity.x = direction * CHASE_SPEED

		AntState.ATTACK:
			velocity.x = 0

			if attack_timer <= 0 and player != null:
				anim.play("attack")

				player.take_damage(ATTACK_DAMAGE)
				attack_timer = ATTACK_COOLDOWN

				print("螞蟻攻擊玩家！")

		AntState.RETURN:
			if abs(global_position.x - start_position.x) < 5:
				current_state = AntState.PATROL
				velocity.x = 0
			else:
				var return_direction = sign(start_position.x - global_position.x)

				if return_direction != 0:
					direction = return_direction

				velocity.x = direction * SPEED

	move_and_slide()

	update_animation()


func update_animation():
	if direction != 0:
		anim.flip_h = direction < 0

	# 攻擊動畫
	if current_state == AntState.ATTACK:
		velocity.x = 0

		if anim.animation == "attack" and anim.is_playing():
			return

		if anim.animation != "idle":
			anim.play("idle")

		return

	# 走路動畫
	if abs(velocity.x) > 1:
		if anim.animation != "walk":
			anim.play("walk")
	else:
		if anim.animation != "idle":
			anim.play("idle")


func _on_animation_finished():
	if anim.animation == "attack":
		anim.play("idle")


func take_damage(damage):
	health -= damage

	print("螞蟻受到 ", damage, " 點傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	print("螞蟻被擊敗！")
	queue_free()
