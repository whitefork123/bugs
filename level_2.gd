extends Node2D

const CACTUS_SCENE = preload("res://cactus_hazard.tscn")
const SCORPION_SCENE = preload("res://scorpion.tscn")
const PYRAMID_PORTAL_SCENE = preload("res://pyramid_portal.tscn")
const DUNG_BEETLE_SCENE = preload("res://dung_beetle_boss.tscn")

const DESERT_FAR = preload("res://desert_far.svg")
const DESERT_MID = preload("res://desert_mid.svg")
const DESERT_FRONT = preload("res://desert_front.svg")

const PLATFORM_POSITIONS = [
	Vector2(650, 500),
	Vector2(1000, 430),
	Vector2(1350, 485),
	Vector2(1700, 410)
]
const SCORPION_POSITIONS = [
	Vector2(750, 575),
	Vector2(1120, 575),
	Vector2(1500, 575),
	Vector2(1900, 575),
	Vector2(2300, 575),
	Vector2(2600, 575)
]
const CACTUS_POSITIONS = [
	Vector2(950, 575),
	Vector2(1450, 575),
	Vector2(2050, 575),
	Vector2(2500, 575)
]

var level: Node2D
var boss_room_entered = false


func _ready():
	level = $Main
	_configure_desert()


func _configure_desert():
	(level.get_node("farbackground/far") as Sprite2D).texture = DESERT_FAR
	(level.get_node("midbackground/mid") as Sprite2D).texture = DESERT_MID
	(level.get_node("frontbackground/front") as Sprite2D).texture = DESERT_FRONT

	for platform_index in range(PLATFORM_POSITIONS.size()):
		var platform = level.get_node("RaisedPlatform%d" % (platform_index + 1)) as StaticBody2D
		platform.position = PLATFORM_POSITIONS[platform_index]
		(platform.get_node("Soil") as Polygon2D).color = Color(0.5, 0.3, 0.14, 1.0)
		(platform.get_node("Moss") as Polygon2D).color = Color(0.9, 0.65, 0.28, 1.0)

	var final_platform = (level.get_node("RaisedPlatform2") as StaticBody2D).duplicate() as StaticBody2D
	final_platform.name = "RaisedPlatform5"
	final_platform.position = Vector2(2050, 350)
	level.add_child(final_platform)
	(final_platform.get_node("Soil") as Polygon2D).color = Color(0.5, 0.3, 0.14, 1.0)
	(final_platform.get_node("Moss") as Polygon2D).color = Color(0.9, 0.65, 0.28, 1.0)

	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()

	for position in SCORPION_POSITIONS:
		var scorpion = SCORPION_SCENE.instantiate() as CharacterBody2D
		scorpion.position = position
		level.add_child(scorpion)

	for position in CACTUS_POSITIONS:
		var cactus = CACTUS_SCENE.instantiate() as StaticBody2D
		cactus.position = position
		level.add_child(cactus)

	var portal = PYRAMID_PORTAL_SCENE.instantiate() as Area2D
	portal.name = "PyramidPortal"
	portal.position = Vector2(2850, 575)
	portal.connect("player_entered", Callable(self, "_enter_boss_room"))
	level.add_child(portal)


func _enter_boss_room(player):
	if boss_room_entered or not is_instance_valid(player):
		return

	boss_room_entered = true
	Callable(self, "_activate_boss_room").call_deferred(player)


func _activate_boss_room(player):
	player.velocity = Vector2.ZERO
	player.global_position = Vector2(3500, 530)

	var portal = level.get_node_or_null("PyramidPortal")
	if portal != null:
		portal.hide()
		portal.set_deferred("monitoring", false)

	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()

	_create_boss_room()

	var boss = DUNG_BEETLE_SCENE.instantiate() as CharacterBody2D
	boss.position = Vector2(4050, 575)
	level.add_child(boss)
	boss.connect("phase_defeated", Callable(level.get_node("UI"), "_on_boss_defeated"))


func _create_boss_room():
	var pyramid = Polygon2D.new()
	pyramid.name = "BossRoomPyramid"
	pyramid.z_index = -4
	pyramid.position = Vector2(3800, 575)
	pyramid.polygon = PackedVector2Array([
		Vector2(-550, 0),
		Vector2(0, -500),
		Vector2(550, 0)
	])
	pyramid.color = Color(0.61, 0.36, 0.17, 1.0)
	level.add_child(pyramid)

	var inner_pyramid = Polygon2D.new()
	inner_pyramid.name = "BossRoomInnerPyramid"
	inner_pyramid.z_index = -3
	inner_pyramid.position = Vector2(3800, 575)
	inner_pyramid.polygon = PackedVector2Array([
		Vector2(-410, 0),
		Vector2(0, -370),
		Vector2(410, 0)
	])
	inner_pyramid.color = Color(0.78, 0.5, 0.23, 1.0)
	level.add_child(inner_pyramid)

	var doorway = Polygon2D.new()
	doorway.name = "BossRoomDoorway"
	doorway.z_index = -2
	doorway.polygon = PackedVector2Array([
		Vector2(3740, 575),
		Vector2(3740, 445),
		Vector2(3860, 445),
		Vector2(3860, 575)
	])
	doorway.color = Color(0.2, 0.14, 0.16, 1.0)
	level.add_child(doorway)

	_add_arena_wall(3300)
	_add_arena_wall(4300)


func _add_arena_wall(x_position: float):
	var wall = StaticBody2D.new()
	wall.name = "BossRoomWall"
	wall.position = Vector2(x_position, 287.5)

	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(40, 575)
	collision.shape = shape
	wall.add_child(collision)
	level.add_child(wall)
