
extends CharacterBody2D

const CHARACTER_HURT_AUDIO = preload("res://character_hurt_audio.gd")

signal boss_defeated

@export var acid_projectile_scene: PackedScene

const SPIT_SOUND = preload("res://freesound_community-spit-36265.mp3")
const DIVE_SOUND = preload("res://universfield-blade-piercing-body-352462.mp3")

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
const CIRCLE_BULLET_INTERVAL = 0.045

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
@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")

var spit_sound_player: AudioStreamPlayer
var dive_sound_player: AudioStreamPlayer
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
var is_circle_spitting = false
var spit_count = 0
var spit_timer = 0.0
var spit_direction = Vector2.RIGHT
var circle_bullet_index = 0
var circle_bullet_timer = 0.0
var circle_spit_angle = 0.0
var stun_finished = false


func _ready():
	print("Boss 初始血量：", health, " / 最大血量：", max_health)
	add_to_group("boss")
	randomize()
	player = get_tree().get_first_node_in_group("player")

	spit_sound_player = AudioStreamPlayer.new()
	spit_sound_player.name = "SpitSound"
	spit_sound_player.stream = SPIT_SOUND
	spit_sound_player.bus = "SFX"
	spit_sound_player.pitch_scale = 1.5
	spit_sound_player.max_polyphony = SPIT_COUNT
	add_child(spit_sound_player)

	dive_sound_player = AudioStreamPlayer.new()
	dive_sound_player.name = "DiveSound"
	dive_sound_player.stream = DIVE_SOUND
	dive_sound_player.bus = "SFX"
	add_child(dive_sound_player)

	if anim != null:
		anim.play("idle")

	if player != null:
		choose_hover_position()

func _physics_process(delta):
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return

	update_dragonfly_animation()

	special_timer -= delta

	# 暈眩狀態
	if stun_timer > 0:
		stun_timer -= delta
		velocity = Vector2.ZERO

		if stun_timer <= 0:

			is_diving = false
			is_spitting = false
			is_circle_spitting = false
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
				is_circle_spitting = true
				circle_bullet_index = 0
				circle_bullet_timer = 0.0
				circle_spit_angle = 0.0
			else:
				spit_timer = SPIT_INTERVAL

		return

	if is_circle_spitting:
		velocity = Vector2.ZERO
		circle_bullet_timer -= delta

		if circle_bullet_timer <= 0:
			shoot_circle_bullet(circle_bullet_index)
			circle_bullet_index += 1
			circle_bullet_timer = CIRCLE_BULLET_INTERVAL

			if circle_bullet_index >= CIRCLE_BULLET_COUNT:
				circle_spit_angle = TAU
				is_circle_spitting = false
				is_preparing_dive = true
				windup_timer = WINDUP_TIME
				print("360 度吐汁完成！準備俯衝！")
				return

		var bullet_progress = 1.0 - clampf(circle_bullet_timer / CIRCLE_BULLET_INTERVAL, 0.0, 1.0)
		circle_spit_angle = TAU * (circle_bullet_index - 1 + bullet_progress) / CIRCLE_BULLET_COUNT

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
		spit_direction = global_position.direction_to(player.global_position)
		special_timer = SPECIAL_COOLDOWN

		print("蜻蜓 Boss 開始吐出酸液！")


func update_dragonfly_animation():
	if anim == null:
		return

	var animation_name = "idle"

	if is_diving:
		animation_name = "dive"
		orient_animation_to_direction(velocity)
	elif is_circle_spitting:
		animation_name = "spit_360"
		orient_animation_to_direction(Vector2.RIGHT.rotated(circle_spit_angle))
	elif is_spitting:
		animation_name = "spit"
		orient_animation_to_direction(spit_direction)
	elif is_preparing_dive:
		animation_name = "dive"
		anim.rotation = 0
		anim.flip_h = global_position.x > player.global_position.x
	elif is_recovering or abs(velocity.x) > 1 or abs(velocity.y) > 1:
		animation_name = "fly"
		anim.rotation = 0
		anim.flip_h = global_position.x > player.global_position.x
	else:
		anim.rotation = 0
		anim.flip_h = global_position.x > player.global_position.x

	if anim.animation != animation_name:
		anim.play(animation_name)


func orient_animation_to_direction(direction: Vector2):
	if direction.length_squared() < 0.001:
		anim.rotation = 0
		return

	var angle = direction.angle()
	anim.flip_h = angle > PI / 2.0 or angle < -PI / 2.0
	if anim.flip_h:
		angle = wrapf(angle + PI, -PI, PI)

	anim.rotation = angle



func shoot_acid():
	if acid_projectile_scene == null:
		return

	spit_sound_player.play()

	var projectile = acid_projectile_scene.instantiate()

	var base_direction = global_position.direction_to(player.global_position)
	var angle = SPIT_ANGLES[spit_count]
	var shot_direction = base_direction.rotated(deg_to_rad(angle))
	spit_direction = shot_direction

	projectile.direction = shot_direction
	projectile.damage = SPIT_DAMAGE

	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position

	print("Boss 酸液第 ", spit_count + 1, " 發！角度：", angle)

func shoot_circle_bullet(index: int):
	if acid_projectile_scene == null:
		return

	var projectile = acid_projectile_scene.instantiate()
	var angle = TAU * index / CIRCLE_BULLET_COUNT
	var direction = Vector2.RIGHT.rotated(angle)

	projectile.direction = direction
	projectile.damage = CIRCLE_BULLET_DAMAGE
	projectile.speed = CIRCLE_BULLET_SPEED

	get_tree().current_scene.add_child(projectile)
	projectile.global_position = global_position

func start_dive():
	is_diving = true
	dive_timer = 1.5
	dive_sound_player.play()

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
		CHARACTER_HURT_AUDIO.play_dizzy_at(self)

		print("蜻蜓 Boss 暈眩 2 秒！")
		return

	player.take_damage(SPECIAL_DAMAGE)
	is_diving = false
	is_waiting_after_dive = true
	dive_wait_timer = DIVE_WAIT_TIME

	print("蜻蜓俯衝完成，停留 1 秒！")


func take_damage(damage):
	health -= damage
	CHARACTER_HURT_AUDIO.play_at(self)
	health_bar.value = health

	print("蜻蜓 Boss 受到 ", damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	CHARACTER_HURT_AUDIO.play_boss_death_at(self)
	print("蜻蜓 Boss 被擊敗！")
	boss_defeated.emit()
	queue_free()

func choose_hover_position():
	var index = randi_range(0, HOVER_POSITIONS.size() - 1)
	var viewport_size = get_viewport_rect().size

	current_hover_target = player.global_position + HOVER_POSITIONS[index]
	current_hover_target.x = clampf(current_hover_target.x, 75.0, viewport_size.x - 75.0)
	current_hover_target.y = clampf(current_hover_target.y, 100.0, viewport_size.y - 100.0)

	print("蜻蜓選擇飛行位置：", index)
