
extends CharacterBody2D

@export var acid_projectile_scene: PackedScene

const FLY_SPEED = 150.0
const DIVE_SPEED = 450.0

const ATTACK_DISTANCE = 80.0
const SPECIAL_DAMAGE = 20
const SPECIAL_COOLDOWN = 4.0

const HOVER_HEIGHT = 250.0
const STUN_TIME = 2.0
const KNOCKBACK_SPEED = 600.0

const SPIT_COUNT = 3
const SPIT_INTERVAL = 0.6
const SPIT_DAMAGE = 10
const SPIT_ANGLES = [-20.0, 0.0, 20.0]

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

var is_spitting = false
var spit_count = 0
var spit_timer = 0.0


func _ready():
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
				is_preparing_dive = true
				windup_timer = WINDUP_TIME
				print("蜻蜓酸液三連發完成！準備俯衝！")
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

	# 俯衝後恢復高度
	if is_recovering:
		var recovery_target = player.global_position
		recovery_target.y -= HOVER_HEIGHT

		var recovery_direction = global_position.direction_to(recovery_target)
		velocity = recovery_direction * FLY_SPEED
		move_and_slide()

		if global_position.distance_to(recovery_target) < 20.0:
			is_recovering = false
			velocity = Vector2.ZERO
			print("蜻蜓 Boss 已回到飛行高度！")

		return

# 平常飛行：在玩家附近左右巡邏
	hover_timer += delta

	if hover_timer >= 2.0:
		hover_timer = 0.0
		hover_direction *= -1
		hover_height_offset = randf_range(-HEIGHT_VARIATION, HEIGHT_VARIATION)

	var target_position = player.global_position

	target_position.x += HOVER_DISTANCE * hover_direction
	target_position.y -= HOVER_HEIGHT + hover_height_offset

	var direction = global_position.direction_to(target_position)

	velocity = direction * FLY_SPEED
	move_and_slide()

	# 開始三連發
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



func start_dive():
	is_diving = true
	dive_timer = 1.5

	print("蜻蜓 Boss 準備俯衝！")


func dive_attack():
	print("蜻蜓 Boss 俯衝攻擊！")

	if player.try_perfect_block():
		print("成功完美格擋蜻蜓的俯衝！")

		var direction = player.global_position.direction_to(global_position)
		velocity = direction * KNOCKBACK_SPEED

		move_and_slide()

		is_diving = false
		stun_timer = STUN_TIME

		print("蜻蜓 Boss 暈眩 2 秒！")
		return

	player.take_damage(SPECIAL_DAMAGE)

	is_diving = false
	is_recovering = true
	recovery_timer = RECOVERY_TIME

	print("蜻蜓 Boss 俯衝結束，進入恢復狀態！")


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
