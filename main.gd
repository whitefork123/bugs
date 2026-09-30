extends Node2D

@onready var enemy = $boss
@onready var dragonfly = $蜻蜓
@onready var dragonfly_animation = $蜻蜓/AnimationPlayer


func _ready():
	enemy.enemy_died.connect(_on_enemy_died)
	dragonfly.hide()


func _on_enemy_died():
	dragonfly.show()
	dragonfly_animation.play("boss_intro")
