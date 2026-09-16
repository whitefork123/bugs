extends CharacterBody2D

const SPEED = 300.0
const JUMP_FORCE = -500.0
const GRAVITY = 1200.0

var max_health = 100
var health = 100
var h_was_pressed = false
var j_was_pressed = false

@onready var health_bar = $ProgressBar


func _ready():
	add_to_group("player")


func _physics_process(delta):
	# 重力
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	# 左右移動
	var direction = Input.get_axis("move_left", "move_right")

	if direction != 0:
		velocity.x = direction * SPEED
	else:
		velocity.x = 0

	# 跳躍
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_FORCE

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
	var boss = get_tree().get_first_node_in_group("boss")

	if boss != null:
		var distance = global_position.distance_to(boss.global_position)

		if distance <= 100:
			boss.take_damage(10)
			print("玩家攻擊 Boss！")


func take_damage(damage):
	health -= damage

	health_bar.value = health

	print("玩家受到 ", damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	print("玩家死亡")
	get_tree().reload_current_scene()
