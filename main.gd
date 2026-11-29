
extends Node2D

@onready var enemy = $boss
@onready var dragonfly = $蜻蜓


func _ready():
	print("Main 啟動")
	print("小怪：", enemy)
	print("蜻蜓：", dragonfly)

	enemy.enemy_died.connect(_on_enemy_died)

	# 遊戲開始時先隱藏蜻蜓，並停止牠的物理運算
	dragonfly.hide()
	dragonfly.set_physics_process(false)


func _on_enemy_died():
	print("收到小怪死亡訊號！")

	# 顯示蜻蜓並立即開始 Boss 戰鬥
	dragonfly.show()
	dragonfly.set_physics_process(true)
	print("蜻蜓進場完成，開始戰鬥！")
