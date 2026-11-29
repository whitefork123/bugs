
extends Node2D

@onready var enemy = $boss
@onready var dragonfly = $蜻蜓

@export var level_title = "第 1 關：蟲林前哨"
@export var level_variant = "forest"


func _ready():
	print("Main 啟動")
	print("小怪：", enemy)
	print("蜻蜓：", dragonfly)

	if level_variant == "forest":
		enemy.enemy_died.connect(_on_enemy_died)
	else:
		enemy.hide()
		enemy.set_physics_process(false)

	dragonfly.hide()
	dragonfly.set_physics_process(false)


func _on_enemy_died():
	print("收到小怪死亡訊號！")

	# 顯示蜻蜓並立即開始 Boss 戰鬥
	dragonfly.show()
	dragonfly.set_physics_process(true)
	print("蜻蜓進場完成，開始戰鬥！")
