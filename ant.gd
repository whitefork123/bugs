
extends CharacterBody2D

const CHARACTER_HURT_AUDIO = preload("res://character_hurt_audio.gd")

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
var platform_patrol_enabled = false
var platform_patrol_min_x = 0.0
var platform_patrol_max_x = 0.0

const MAX_HEALTH = 30
var health = MAX_HEALTH

const ATTACK_DISTANCE = 50.0
const ATTACK_DAMAGE = 5
const ATTACK_COOLDOWN = 1.0
const BITE_SOUND = preload("res://squarebun-apple-bite-316785.mp3")

var attack_timer = 0.0
var attack_finished = true
var bite_sound_player: AudioStreamPlayer

# 除錯計時器
var debug_timer = 0.0

@onready var anim = $AnimatedSprite2D


func _ready():
	add_to_group("enemies")
	start_position = global_position
	player = get_tree().get_first_node_in_group("player")

	print("螞蟻找到的玩家：", player)

	bite_sound_player = AudioStreamPlayer.new()
	bite_sound_player.name = "BiteSound"
	bite_sound_player.stream = BITE_SOUND
	bite_sound_player.bus = "SFX"
	add_child(bite_sound_player)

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

	# 判斷玩家距離
	if player != null and is_instance_valid(player):

		var distance = abs(global_position.x - player.global_position.x)
		var home_distance = abs(global_position.x - start_position.x)

		# 已經進入返回狀態，必須先回到出生位置
		if current_state == AntState.RETURN:

			if home_distance <= 5.0:
				current_state = AntState.PATROL
			else:
				current_state = AntState.RETURN

		# 攻擊狀態
		elif current_state == AntState.ATTACK:

			if distance > ATTACK_DISTANCE + 20:

				if home_distance >= RETURN_DISTANCE:
					current_state = AntState.RETURN

				elif distance <= DETECT_DISTANCE:
					current_state = AntState.CHASE

				else:
					current_state = AntState.PATROL

		# 玩家進入攻擊範圍
		elif distance <= ATTACK_DISTANCE:
			current_state = AntState.ATTACK

		# 超過返回距離
		elif home_distance >= RETURN_DISTANCE:
			current_state = AntState.RETURN

		# 玩家進入追擊範圍
		elif distance <= DETECT_DISTANCE:
			current_state = AntState.CHASE

		# 其他情況繼續巡邏
		else:
			current_state = AntState.PATROL

	# 執行狀態
	match current_state:

		AntState.PATROL:

			if direction > 0 and global_position.x >= start_position.x + PATROL_RANGE:
				direction = -1
			elif direction < 0 and global_position.x <= start_position.x - PATROL_RANGE:
				direction = 1

			velocity.x = direction * SPEED

		AntState.CHASE:

			if player != null and is_instance_valid(player):
				var target_direction = sign(player.global_position.x - global_position.x)

				if target_direction != 0:
					direction = target_direction

				velocity.x = direction * CHASE_SPEED

		AntState.ATTACK:

			velocity.x = 0

			if attack_timer <= 0 and attack_finished:
				if player != null and is_instance_valid(player):

					attack_finished = false
					anim.play("attack")

					bite_sound_player.play()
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

	_apply_platform_patrol_bounds(delta)
	move_and_slide()

	update_animation()

	# 每 0.2 秒輸出一次移動狀態
	debug_timer += delta

	if debug_timer >= 0.2:
		debug_timer = 0.0

		print(
			"狀態：", current_state,
			" | 方向：", direction,
			" | X速度：", velocity.x,
			" | X位置：", global_position.x
		)


func set_platform_patrol_bounds(min_x: float, max_x: float):
	platform_patrol_enabled = true
	platform_patrol_min_x = min_x
	platform_patrol_max_x = max_x
	start_position = global_position
	current_state = AntState.PATROL


func _apply_platform_patrol_bounds(delta: float):
	if not platform_patrol_enabled:
		return

	var next_x = global_position.x + velocity.x * delta
	if next_x < platform_patrol_min_x:
		global_position.x = platform_patrol_min_x
		velocity.x = 0.0
		direction = 1
	elif next_x > platform_patrol_max_x:
		global_position.x = platform_patrol_max_x
		velocity.x = 0.0
		direction = -1


func update_animation():

	# 角色方向
	anim.flip_h = direction < 0

	# 攻擊時不切換動畫
	if current_state == AntState.ATTACK:
		velocity.x = 0
		return

	# 其他動畫
	if abs(velocity.x) > 1:

		if anim.animation != "walk":
			anim.play("walk")

	else:

		if anim.animation != "idle":
			anim.play("idle")


func _on_animation_finished():

	if anim.animation == "attack":

		attack_finished = true

		if current_state == AntState.ATTACK:
			anim.play("idle")


func take_damage(damage):

	health -= damage
	CHARACTER_HURT_AUDIO.play_at(self)

	print("螞蟻受到 ", damage, " 點傷害，目前血量：", health)

	if health <= 0:
		die()


func die():

	print("螞蟻被擊敗！")
	queue_free()
