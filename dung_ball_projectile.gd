class_name DungBallProjectile
extends Area2D

var direction = Vector2.LEFT
var speed = 390.0
var damage = 14
var age = 0.0

const LIFETIME = 5.0


func _ready():
	body_entered.connect(_on_body_entered)
	direction = direction.normalized()


func _physics_process(delta):
	age += delta
	global_position += direction * speed * delta
	rotation += delta * speed * 0.025
	if age >= LIFETIME:
		queue_free()


func _on_body_entered(body):
	if body.is_in_group("player"):
		body.take_damage(damage)
	queue_free()
