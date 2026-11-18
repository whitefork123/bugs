
extends CharacterBody2D

@export var acid_projectile_scene: PackedScene

const FLY_SPEED = 150.0
const HOVER_MOVE_SPEED = 220.0
const DIVE_SPEED = 450.0

const ATTACK_DISTANCE = 80.0
const SPECIAL_DAMAGE = 20
const SPECIAL_COOLDOWN = 4.0

const HOVER_HEIGHT = 250.0
const STUN_TIME = 2.0
const KNOCKBACK_SPEED = 600.0

const SPIT_COUNT = 5
const SPIT_INTERVAL = 0.25
const SPIT_DAMAGE = 10
const SPIT_ANGLES = [-10.0, -20.0, 0.0, 20.0, 10.0]
const CIRCLE_BULLET_COUNT = 16
const CIRCLE_BULLET_DAMAGE = 8
const CIRCLE_BULLET_SPEED = 250.0

const WINDUP_TIME = 0.8
const RECOVERY_TIME = 1.0

var hover_direction = 1
var hover_timer = 0.0
var hover_height_offset = 0.0

const HOVER_POSITIONS = [
	Vector2(-180, -250),
	Vector2(0, -300),
	Vector2(180, -250)
]

var current_hover_target = Vector2.ZERO
var hover_change_timer = 0.0
const HOVER_CHANGE_INTERVAL = 2.0
const HOVER_DISTANCE = 180.0
const HOVER_SIDE = 1
const HEIGHT_VARIATION = 80.0

var max_health = 100
var health = 100

@onready var health_bar = $ProgressBar

var player
var special_timer = 0.0

var is_diving = false
var dive_timer = 0.0
var stun_timer = 0.0

var is_preparing_dive = false
var windup_timer = 0.0

var is_recovering = false
var recovery_timer = 0.0
const DIVE_WAIT_TIME = 1.0
var dive_wait_timer = 0.0
var is_waiting_after_dive = false

var is_spitting = false
var spit_count = 0
var spit_timer = 0.0
var stun_finished = false


func _ready():
	print("Boss 初始血量：", health, " / 最大血量：", max_health)
	add_to_group("boss")
	randomize()
	player = get_tree().get_first_node_in_group("player")

	if player != null:
		choose_hover_position()

func _physics_process(delta):
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return

	special_timer -= delta

	# 暈眩狀態
	if stun_timer > 0:
		stun_timer -= delta
		velocity = Vector2.ZERO

		if stun_timer <= 0:
			print("蜻蜓暈眩結束，準備飛回高空！")

			is_diving = false
			is_spitting = false
			is_preparing_dive = false
			spit_count = 0

			choose_hover_position()
			is_recovering = true

		return

# 俯衝後停留 1 秒
	if is_waiting_after_dive:
		velocity = Vector2.ZERO
		dive_wait_timer -= delta

		if dive_wait_timer <= 0:
			is_waiting_after_dive = false
			choose_hover_position()
			is_recovering = true
			print("蜻蜓停留結束，返回高空！")

		return

	# 俯衝狀態
	if is_diving:
		dive_timer -= delta

		var dive_direction = global_position.direction_to(player.global_position)
		velocity = dive_direction * DIVE_SPEED
		move_and_slide()

		var player_distance = global_position.distance_to(player.global_position)

		if player_distance <= ATTACK_DISTANCE:
			dive_attack()
		elif dive_timer <= 0:
			is_diving = false
			choose_hover_position()
			is_recovering = true
		elif dive_timer <= 0:
			is_diving = false
			choose_hover_position()
			is_recovering = true

		return

	# 酸液連續發射
	if is_spitting:
		velocity = Vector2.ZERO
		spit_timer -= delta

		if spit_timer <= 0:
			shoot_acid()
			spit_count += 1

			if spit_count >= SPIT_COUNT:
				is_spitting = false

				# 發射 360 度環形彈幕
				shoot_circle_bullets()

				is_preparing_dive = true
				windup_timer = WINDUP_TIME
				print("酸液與環形彈幕攻擊完成！準備俯衝！")
			else:
				spit_timer = SPIT_INTERVAL

		return

	# 俯衝前預警
	if is_preparing_dive:
		windup_timer -= delta
		velocity = Vector2.ZERO

		if windup_timer <= 0:
			is_preparing_dive = false
			start_dive()

		return

	# 俯衝後飛回高空
	if is_recovering:
		var recovery_target = current_hover_target
		var recovery_direction = global_position.direction_to(recovery_target)

		velocity = recovery_direction * FLY_SPEED
		move_and_slide()

		if global_position.distance_to(recovery_target) < 20.0:
			is_recovering = false
			velocity = Vector2.ZERO
			hover_timer = 0.0
			print("蜻蜓已回到高空！")

		return

	# 平常在高空移動
	var distance = global_position.distance_to(current_hover_target)

	if distance > 25.0:
		var direction = global_position.direction_to(current_hover_target)
		var speed = HOVER_MOVE_SPEED

		if distance < 100.0:
			speed = lerp(80.0, HOVER_MOVE_SPEED, distance / 100.0)

		velocity = direction * speed
		move_and_slide()
		return

	# 到達高空位置後停留
	velocity = Vector2.ZERO
	hover_timer += delta

	# 停留兩秒後選擇新的飛行位置
	if hover_timer >= HOVER_CHANGE_INTERVAL:
		hover_timer = 0.0
		choose_hover_position()

	# 只有到達高空位置才開始攻擊
	if special_timer <= 0:
		if acid_projectile_scene == null:
			print("錯誤：尚未設定 AcidProjectile.tscn！")
			special_timer = 1.0
			return

		is_spitting = true
		spit_count = 0
		spit_timer = 0.0
		special_timer = SPECIAL_COOLDOWN

		print("蜻蜓 Boss 開始吐出酸液！")



func shoot_acid():
	if acid_projectile_scene == null:
		return

	var projectile = acid_projectile_scene.instantiate()

	var base_direction = global_position.direction_to(player.global_position)
	var angle = SPIT_ANGLES[spit_count]
	var shot_direction = base_direction.rotated(deg_to_rad(angle))

	projectile.direction = shot_direction
	projectile.damage = SPIT_DAMAGE

	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position

	print("Boss 酸液第 ", spit_count + 1, " 發！角度：", angle)

func shoot_circle_bullets():
	if acid_projectile_scene == null:
		return

	for i in range(CIRCLE_BULLET_COUNT):
		var projectile = acid_projectile_scene.instantiate()

		var angle = TAU * i / CIRCLE_BULLET_COUNT
		var direction = Vector2.RIGHT.rotated(angle)

		projectile.direction = direction
		projectile.damage = CIRCLE_BULLET_DAMAGE

		get_tree().current_scene.add_child(projectile)
		projectile.global_position = global_position

	print("蜻蜓 Boss 發射 16 顆環形彈幕！")

func start_dive():
	is_diving = true
	dive_timer = 1.5

	print("蜻蜓 Boss 準備俯衝！")


func dive_attack():
	print("蜻蜓 Boss 俯衝攻擊！")

	if player.try_perfect_block():
		print("成功完美格擋蜻蜓的俯衝！")
		is_waiting_after_dive = false

		var direction = player.global_position.direction_to(global_position)
		velocity = direction * KNOCKBACK_SPEED

		move_and_slide()

		is_diving = false
		stun_timer = STUN_TIME

		print("蜻蜓 Boss 暈眩 2 秒！")
		return

	player.take_damage(SPECIAL_DAMAGE)

	is_diving = false
	is_waiting_after_dive = true
	dive_wait_timer = DIVE_WAIT_TIME

	print("蜻蜓俯衝完成，停留 1 秒！")


func take_damage(damage):
	health -= damage
	health_bar.value = health

	print("蜻蜓 Boss 受到 ", damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	print("蜻蜓 Boss 被擊敗！")
	queue_free()

func choose_hover_position():
	var index = randi_range(0, HOVER_POSITIONS.size() - 1)

	current_hover_target = player.global_position + HOVER_POSITIONS[index]

	print("蜻蜓選擇飛行位置：", index)
