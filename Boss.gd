extends CharacterBody2D

const SPEED = 80.0
const ATTACK_DISTANCE = 70.0
const ATTACK_DAMAGE = 10
const ATTACK_COOLDOWN = 1.0

var max_health = 100
var health = 100
@onready var health_bar = $ProgressBar

var player
var attack_timer = 0.0


func _ready():
	add_to_group("boss")
	player = get_tree().get_first_node_in_group("player")

func _physics_process(delta):
	if player == null:
		return

	attack_timer -= delta

	var distance = global_position.distance_to(player.global_position)

	if distance > ATTACK_DISTANCE:
		var direction = global_position.direction_to(player.global_position)
		velocity = direction * SPEED
		move_and_slide()
	else:
		velocity = Vector2.ZERO

		if attack_timer <= 0:
			attack_player()
			attack_timer = ATTACK_COOLDOWN


func attack_player():
	player.take_damage(ATTACK_DAMAGE)
	print("Boss 攻擊玩家！")


func take_damage(damage):
	health -= damage
	health_bar.value = health

	print("Boss 受到 ", damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	print("Boss 被擊敗！")
	queue_free()
