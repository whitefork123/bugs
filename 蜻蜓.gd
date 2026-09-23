extends CharacterBody2D

const FLY_SPEED = 150.0
const DIVE_SPEED = 450.0

const ATTACK_DISTANCE = 80.0
const SPECIAL_DAMAGE = 20
const SPECIAL_COOLDOWN = 4.0

const HOVER_HEIGHT = 120.0
const STUN_TIME = 2.0
const KNOCKBACK_SPEED = 600.0

var max_health = 100
var health = 100

@onready var health_bar = $ProgressBar

var player
var special_timer = 0.0

var is_diving = false
var dive_timer = 0.0
var stun_timer = 0.0


func _ready():
	add_to_group("boss")
	player = get_tree().get_first_node_in_group("player")


func _physics_process(delta):
	if player == null:
		return

	special_timer -= delta

	# 暈眩狀態
	if stun_timer > 0:
		stun_timer -= delta
		velocity = Vector2.ZERO
		return

	# 俯衝狀態
	if is_diving:
		dive_timer -= delta

		var dive_direction = global_position.direction_to(player.global_position)
		velocity = dive_direction * DIVE_SPEED
		move_and_slide()

		var distance = global_position.distance_to(player.global_position)

		if distance <= ATTACK_DISTANCE:
			dive_attack()

		elif dive_timer <= 0:
			is_diving = false

		return

	# 平常飛行
	var target_position = player.global_position
	target_position.y -= HOVER_HEIGHT

	var direction = global_position.direction_to(target_position)
	velocity = direction * FLY_SPEED

	move_and_slide()

	# 發動俯衝
	if special_timer <= 0:
		start_dive()
		special_timer = SPECIAL_COOLDOWN


func start_dive():
	is_diving = true
	dive_timer = 1.5

	print("🪰 蜻蜓 Boss 準備俯衝！")


func dive_attack():
	print("🪰 蜻蜓 Boss 俯衝攻擊！")

	if player.try_perfect_block():
		print("★ 成功完美格擋蜻蜓的俯衝！ ★")

		var direction = player.global_position.direction_to(global_position)
		velocity = direction * KNOCKBACK_SPEED

		move_and_slide()

		is_diving = false
		stun_timer = STUN_TIME

		print("😵 蜻蜓 Boss 暈眩 2 秒！")
		return

	player.take_damage(SPECIAL_DAMAGE)

	is_diving = false


func take_damage(damage):
	health -= damage

	health_bar.value = health

	print("蜻蜓 Boss 受到 ", damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	print("蜻蜓 Boss 被擊敗！")
	queue_free()
