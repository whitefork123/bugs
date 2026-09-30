extends CharacterBody2D

signal enemy_died

const SPEED = 80.0
const ATTACK_DISTANCE = 70.0
const ATTACK_DAMAGE = 10
const ATTACK_COOLDOWN = 1.0

const SPECIAL_DISTANCE = 200.0
const SPECIAL_DAMAGE = 20
const SPECIAL_COOLDOWN = 5.0

# 完美格擋
const BLOCK_STUN_TIME = 1.0
const KNOCKBACK_SPEED = 400.0

var max_health = 100
var health = 100

@onready var health_bar = $ProgressBar

var player
var attack_timer = 0.0
var special_timer = 0.0
var stun_timer = 0.0


func _ready():
	add_to_group("boss")
	player = get_tree().get_first_node_in_group("player")


func _physics_process(delta):
	if player == null:
		return

	attack_timer -= delta
	special_timer -= delta

	# Boss 被完美格擋後暫停
	if stun_timer > 0:
		stun_timer -= delta
		velocity = Vector2.ZERO
		return

	var distance = global_position.distance_to(player.global_position)

	# 追蹤玩家
	if distance > ATTACK_DISTANCE:
		var direction = global_position.direction_to(player.global_position)
		velocity = direction * SPEED
		move_and_slide()
	else:
		velocity = Vector2.ZERO

		# 普通攻擊
		if attack_timer <= 0:
			attack_player()
			attack_timer = ATTACK_COOLDOWN

	# 特殊攻擊
	if distance <= SPECIAL_DISTANCE and special_timer <= 0:
		special_attack()
		special_timer = SPECIAL_COOLDOWN


func attack_player():
	if player.try_perfect_block():
		perfect_blocked()
		return

	player.take_damage(ATTACK_DAMAGE)
	print("Boss 普通攻擊！")


func special_attack():
	if player.try_perfect_block():
		perfect_blocked()
		return

	player.take_damage(SPECIAL_DAMAGE)
	print("Boss 發動特殊攻擊！")


func perfect_blocked():
	print("★ Boss 被完美格擋！ ★")

	stun_timer = BLOCK_STUN_TIME

	var direction = player.global_position.direction_to(global_position)
	velocity = direction * KNOCKBACK_SPEED

	move_and_slide()


func take_damage(damage):
	health -= damage

	health_bar.value = health

	print("Boss 受到 ", damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	print("Boss 被擊敗！")
	enemy_died.emit()
	queue_free()
