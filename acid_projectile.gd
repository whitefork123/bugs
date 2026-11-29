extends Area2D

var direction = Vector2.RIGHT
var speed = 500.0
var damage = 10
var age = 0.0

func _ready():
	body_entered.connect(_on_body_entered)
	$Sprite2D.rotation = direction.angle() + PI / 2.0

func _physics_process(delta):
	age += delta
	position += direction * speed * delta
	var pulse = 0.38 + sin(age * 18.0) * 0.035
	$Sprite2D.scale = Vector2.ONE * pulse

func _on_body_entered(body):
	if body.is_in_group("player"):
		body.take_damage(damage)
		queue_free()
