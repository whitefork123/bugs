extends StaticBody2D

const DAMAGE = 12


func _ready():
	$DamageArea.body_entered.connect(_on_body_entered)


func _on_body_entered(body):
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(DAMAGE)
