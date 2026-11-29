extends CharacterBody2D

signal phase_defeated

const GRAVITY = 1200.0
const PHASE_ONE_HEALTH = 120
const PHASE_TWO_HEALTH = 180
const PHASE_ONE_SPEED = 300.0
const PHASE_TWO_SPEED = 520.0
const PHASE_ONE_DAMAGE = 16
const PHASE_TWO_DAMAGE = 26

@export var phase_two_texture: Texture2D
var phase = 1
var max_health = PHASE_ONE_HEALTH
var health = PHASE_ONE_HEALTH
var attack_timer = 1.0
var windup_timer = 0.0
var charge_timer = 0.0
var charge_direction = 1.0
var is_winding_up = false
var is_charging = false
var hit_player_this_charge = false
var player

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_bar: ProgressBar = $ProgressBar


func _ready():
	add_to_group("boss")
	player = get_tree().get_first_node_in_group("player")
	health_bar.max_value = max_health
	health_bar.value = health


func _physics_process(delta):
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if not is_instance_valid(player):
			return

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0

	attack_timer = maxf(attack_timer - delta, 0.0)

	if is_winding_up:
		velocity.x = 0.0
		windup_timer -= delta
		if windup_timer <= 0.0:
			_start_charge()
		move_and_slide()
		return

	if is_charging:
		_charge(delta)
		return

	var horizontal_distance = player.global_position.x - global_position.x
	var vertical_distance = absf(player.global_position.y - global_position.y)
	var distance = absf(horizontal_distance)
	var approach_speed = 70.0 if phase == 1 else 120.0

	if distance > 150.0:
		charge_direction = signf(horizontal_distance)
		velocity.x = charge_direction * approach_speed
	else:
		velocity.x = 0.0
		if attack_timer <= 0.0 and vertical_distance <= 100.0:
			is_winding_up = true
			windup_timer = 0.65 if phase == 1 else 0.4
			charge_direction = signf(horizontal_distance)
			if charge_direction == 0.0:
				charge_direction = 1.0
			hit_player_this_charge = false

	sprite.flip_h = charge_direction < 0.0
	move_and_slide()


func _start_charge():
	is_winding_up = false
	is_charging = true
	charge_timer = 0.85 if phase == 1 else 1.0


func _charge(delta):
	var charge_speed = PHASE_ONE_SPEED if phase == 1 else PHASE_TWO_SPEED
	velocity.x = charge_direction * charge_speed
	sprite.rotation += delta * charge_direction * (7.0 if phase == 1 else 11.0)
	charge_timer -= delta
	move_and_slide()

	if not hit_player_this_charge and absf(player.global_position.x - global_position.x) < 58.0 and absf(player.global_position.y - global_position.y) < 82.0:
		player.take_damage(PHASE_ONE_DAMAGE if phase == 1 else PHASE_TWO_DAMAGE)
		hit_player_this_charge = true

	if is_on_wall() or charge_timer <= 0.0:
		is_charging = false
		sprite.rotation = 0.0
		velocity.x = 0.0
		attack_timer = 1.8 if phase == 1 else 1.1


func take_damage(damage):
	if health <= 0:
		return

	health -= damage
	health_bar.value = maxf(health, 0.0)
	if health > 0:
		return

	if phase == 1:
		phase_defeated.emit()
		phase = 2
		max_health = PHASE_TWO_HEALTH
		health = max_health
		health_bar.max_value = max_health
		health_bar.value = health
		sprite.texture = phase_two_texture
		attack_timer = 0.8
		return

	queue_free()
	phase_defeated.emit()
