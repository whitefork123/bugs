extends CharacterBody2D

const SPEED = 300.0
const JUMP_FORCE = -500.0
const GRAVITY = 1200.0
var attack_direction = Vector2.RIGHT

const PERFECT_BLOCK_TIME = 0.25
const COUNTER_TIME = 1.0
const COUNTER_DAMAGE = 20

var max_health = 100
var health = 100

var h_was_pressed = false
var j_was_pressed = false
var attack_cooldown = 0.4
var attack_timer = 0.0
var shift_was_pressed = false
var facing_direction = 1
var perfect_block_timer = 0.0
var counter_timer = 0.0

@onready var health_bar = $ProgressBar
@onready var attack_area = get_node_or_null("AttackArea")


func _ready():
	add_to_group("player")
	print("目前玩家節點：", get_path())
	print("找到的攻擊區域：", attack_area)
	print("Player 路徑：", get_path())
	print("AttackArea：", attack_area)
	for child in get_children():
		print("玩家子節點：", child.name)


func _physics_process(delta):
	if Input.is_action_pressed("attack_up"):
		attack_direction = Vector2.UP

	if attack_timer > 0:
		attack_timer -= delta
	# 重力
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	# 左右移動
	var direction = Input.get_axis("move_left", "move_right")

	if direction != 0:
		velocity.x = direction * SPEED
		facing_direction = int(sign(direction))


	else:
		velocity.x = 0

	# 跳躍
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_FORCE

	# 完美格擋
	var shift_pressed = Input.is_key_pressed(KEY_SHIFT)

	if shift_pressed and not shift_was_pressed:
		perfect_block_timer = PERFECT_BLOCK_TIME
		print("開始完美格擋判定！")

	shift_was_pressed = shift_pressed

	if perfect_block_timer > 0:
		perfect_block_timer -= delta

	# 反擊時間
	if counter_timer > 0:
		counter_timer -= delta

	# H 鍵：測試受到傷害
	if Input.is_key_pressed(KEY_H) and not h_was_pressed:
		take_damage(10)

	h_was_pressed = Input.is_key_pressed(KEY_H)

	# J 鍵：攻擊 Boss
	if Input.is_key_pressed(KEY_J) and not j_was_pressed:
		attack_boss()

	j_was_pressed = Input.is_key_pressed(KEY_J)

	move_and_slide()



func attack_boss():
	if attack_direction == Vector2.UP:
		attack_area.position = Vector2(0, -40)
	elif attack_direction == Vector2.DOWN:
		attack_area.position = Vector2(0, 40)
	elif attack_direction == Vector2.LEFT:
		attack_area.position = Vector2(-40, 0)
	else:
		attack_area.position = Vector2(40, 0)
	if attack_area == null:
		print("錯誤：找不到 AttackArea")
		return

	if attack_timer > 0:
		return

	attack_timer = attack_cooldown

	var bodies = attack_area.get_overlapping_bodies()
	print("攻擊區域偵測到：", bodies)

	var closest_boss = null
	var closest_distance = INF

	for body in bodies:
		if body.is_in_group("boss") or body.is_in_group("enemies"):
			var distance = global_position.distance_to(body.global_position)

			if distance < closest_distance:
				closest_boss = body
				closest_distance = distance


	if closest_boss != null:
		if counter_timer > 0:
			closest_boss.take_damage(COUNTER_DAMAGE)
			print("完美格擋反擊！造成 ", COUNTER_DAMAGE, " 傷害！")
			counter_timer = 0
		else:
			closest_boss.take_damage(10)
			print("玩家攻擊 Boss！")
	else:
		print("攻擊沒有命中 BOSS！")

func try_perfect_block():
	if perfect_block_timer > 0:
		perfect_block_timer = 0
		counter_timer = COUNTER_TIME
		print("完美格擋成功！可以反擊！")
		return true

	return false


func take_damage(damage):
	if perfect_block_timer > 0:
		perfect_block_timer = 0
		counter_timer = COUNTER_TIME
		print("完美格擋！完全沒有受到傷害！")
		return

	health -= damage

	health_bar.value = health

	print("玩家受到 ", damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	print("玩家死亡")
	get_tree().reload_current_scene()
