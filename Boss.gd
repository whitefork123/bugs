extends CharacterBody2D

const CHARACTER_HURT_AUDIO = preload("res://character_hurt_audio.gd")

signal enemy_died
const SPEED = 80.0
const ATTACK_DISTANCE = 40.0
const ATTACK_DAMAGE = 10
const ATTACK_COOLDOWN = 1.0
const BITE_SOUND = preload("res://soumages-crunchy-bite-2-340948.mp3")

const SPECIAL_DISTANCE = 200.0
const SPECIAL_DAMAGE = 20
const SPECIAL_COOLDOWN = 5.0

# 完美格擋
const BLOCK_STUN_TIME = 1.0
const KNOCKBACK_SPEED = 400.0

var max_health = 100
var health = 100

@onready var health_bar = $ProgressBar
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var player
var bite_sound_player: AudioStreamPlayer
var attack_timer = 0.0
var special_timer = 0.0
var stun_timer = 0.0


func _ready():
	add_to_group("boss")
	player = get_tree().get_first_node_in_group("player")
	anim.animation_finished.connect(_on_animation_finished)
	anim.play("idle")

	bite_sound_player = AudioStreamPlayer.new()
	bite_sound_player.name = "BiteSound"
	bite_sound_player.stream = BITE_SOUND
	bite_sound_player.bus = "SFX"
	bite_sound_player.max_polyphony = 2
	add_child(bite_sound_player)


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

	_update_animation()


func attack_player():
	_play_attack_animation()

	if player.try_perfect_block():
		perfect_blocked()
		return

	player.take_damage(ATTACK_DAMAGE)
	print("Boss 普通攻擊！")


func special_attack():
	_play_attack_animation()

	if player.try_perfect_block():
		perfect_blocked()
		return

	player.take_damage(SPECIAL_DAMAGE)
	print("Boss 發動特殊攻擊！")


func _play_attack_animation():
	if anim.animation != "attack":
		anim.play("attack")

	bite_sound_player.play()


func _update_animation():
	if anim.animation == "attack":
		return

	var next_animation = "walk" if velocity.length_squared() > 1.0 else "idle"
	if anim.animation != next_animation:
		anim.play(next_animation)


func _on_animation_finished():
	if anim.animation == "attack":
		_update_animation()


func perfect_blocked():
	print("★ Boss 被完美格擋！ ★")

	stun_timer = BLOCK_STUN_TIME
	CHARACTER_HURT_AUDIO.play_dizzy_at(self)

	var direction = player.global_position.direction_to(global_position)
	velocity = direction * KNOCKBACK_SPEED

	move_and_slide()


func take_damage(damage):
	health -= damage
	CHARACTER_HURT_AUDIO.play_at(self)

	health_bar.value = health

	print("Boss 受到 ", damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func die():
	CHARACTER_HURT_AUDIO.play_boss_death_at(self)
	print("Boss 被擊敗！")
	enemy_died.emit()
	queue_free()
