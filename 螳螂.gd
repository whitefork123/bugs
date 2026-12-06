


extends CharacterBody2D

signal death_animation_finished

# ==============================
# 基本移動
# ==============================
const SPEED = 300.0
const JUMP_FORCE = -600.0
const GRAVITY = 1200.0
const JUMP_AUDIO: AudioStream = preload("res://dragon-studio-cartoon-jump-463196.mp3")
const LANDING_AUDIO: AudioStream = preload("res://universfield-character-fall-impact-352287_trimmed.wav")
const DASH_AUDIO: AudioStream = preload("res://studiokolomna-fast-whoosh-118248_trimmed.wav")
const ATTACK_AUDIO: AudioStream = preload("res://oxidvideos-sword-swing-sfx-407574_trimmed.wav")
const CHARACTER_HURT_AUDIO = preload("res://character_hurt_audio.gd")

# ==============================
# 攻擊系統
# ==============================
var attack_direction = Vector2.RIGHT
var facing_direction = 1

var attack_cooldown = 0.4
var attack_timer = 0.0

const NORMAL_DAMAGE = 10
const COUNTER_DAMAGE = 20
const DASH_DAMAGE = 20

var j_was_pressed = false
var h_was_pressed = false

# ==============================
# 完美格擋與普通格擋
# ==============================
const PERFECT_BLOCK_TIME = 0.25
const COUNTER_TIME = 1.0

var perfect_block_timer = 0.0
var counter_timer = 0.0

var shift_was_pressed = false
var is_normal_blocking = false

const BLOCK_DRAIN_INTERVAL = 0.2
const BLOCK_DRAIN_COST = 1.0

var block_drain_timer = 0.0

# ==============================
# 衝刺系統
# ==============================
const DASH_SPEED = 700.0
const DASH_DURATION = 0.18
const DASH_COOLDOWN = 0.8
const DASH_INVINCIBLE_DURATION = 0.18

var is_dashing = false
var dash_timer = 0.0
var dash_cooldown_timer = 0.0
var dash_invincible_timer = 0.0

var dash_direction = 1
var ctrl_was_pressed = false
var dash_hit_done = false

# ==============================
# 命中停頓
# ==============================
const HIT_STOP_DURATION = 0.05
var hit_stop_timer = 0.0

# ==============================
# 體力系統
# ==============================
const MAX_STAMINA = 100.0
const DASH_STAMINA_COST = 25.0
const BLOCK_STAMINA_COST = 15.0

const STAMINA_RECOVERY = 20.0
const STAMINA_RECOVERY_DELAY = 0.5

var stamina = MAX_STAMINA
var stamina_recovery_timer = 0.0

# ==============================
# 血量系統
# ==============================
var max_health = 100
var health = 100

# ==============================
# UI 與攻擊區域
# ==============================
@onready var health_bar = get_node_or_null("blood")
@onready var attack_area = get_node_or_null("AttackArea")

@onready var dash_cooldown_text = get_parent().get_node_or_null("UI/DashCooldownText")
@onready var stamina_bar = get_parent().get_node_or_null("UI/StaminaBar")

# ==============================
# 動畫系統（新增）
# ==============================
@onready var anim: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D")
var animation_locked = false
var is_dead = false

var shield_glow: Line2D
var shield_line: Line2D
var shield_flash_timer = 0.0
var shield_flash_phase = false
var jump_audio_player: AudioStreamPlayer2D
var landing_audio_player: AudioStreamPlayer2D
var dash_audio_player: AudioStreamPlayer2D
var attack_audio_player: AudioStreamPlayer2D

# ==============================
# 受擊擊退系統
# ==============================
const KNOCKBACK_DURATION = 0.2
const BOSS_HIT_STUN_DURATION = 2.5

var knockback_timer = 0.0
var stun_timer = 0.0
var stun_indicator: Label
var arena_bounds_enabled = false
var arena_bounds = Rect2()

func _ready():
	add_to_group("player")

	print("目前玩家節點：", get_path())
	print("AttackArea：", attack_area)

	jump_audio_player = AudioStreamPlayer2D.new()
	jump_audio_player.name = "JumpAudio"
	jump_audio_player.stream = JUMP_AUDIO
	jump_audio_player.bus = "SFX"
	add_child(jump_audio_player)

	landing_audio_player = AudioStreamPlayer2D.new()
	landing_audio_player.name = "LandingAudio"
	landing_audio_player.stream = LANDING_AUDIO
	landing_audio_player.bus = "SFX"
	add_child(landing_audio_player)

	dash_audio_player = AudioStreamPlayer2D.new()
	dash_audio_player.name = "DashAudio"
	dash_audio_player.stream = DASH_AUDIO
	dash_audio_player.bus = "SFX"
	add_child(dash_audio_player)

	attack_audio_player = AudioStreamPlayer2D.new()
	attack_audio_player.name = "AttackAudio"
	attack_audio_player.stream = ATTACK_AUDIO
	attack_audio_player.bus = "SFX"
	add_child(attack_audio_player)

	create_directional_shield()

	if health_bar != null:
		health_bar.value = health

	if stamina_bar != null:
		stamina_bar.value = stamina

	_create_stun_indicator()

	# 連接動畫播放結束訊號
	if anim != null:
		anim.animation_finished.connect(_on_animation_finished)
		anim.play("idle")


func create_directional_shield():
	shield_glow = Line2D.new()
	shield_glow.width = 18.0
	shield_glow.default_color = Color(0.2, 0.65, 1.0, 0.35)
	shield_glow.visible = false
	shield_glow.z_index = 3
	add_child(shield_glow)

	shield_line = Line2D.new()
	shield_line.width = 5.0
	shield_line.default_color = Color(0.75, 0.9, 1.0, 0.95)
	shield_line.visible = false
	shield_line.z_index = 4
	add_child(shield_line)


func _physics_process(delta):

	if is_dead:
		return

	update_shield_flash(delta)

	# ==============================
	# 命中停頓
	# ==============================
	if hit_stop_timer > 0:
		hit_stop_timer -= delta
		return

	# ==============================
	# 更新衝刺冷卻
	# ==============================
	if dash_cooldown_timer > 0:
		dash_cooldown_timer -= delta

	if dash_invincible_timer > 0:
		dash_invincible_timer -= delta

	if dash_cooldown_text != null:
		if dash_cooldown_timer > 0:
			dash_cooldown_text.text = "DASH: %.1fs" % dash_cooldown_timer
			dash_cooldown_text.add_theme_color_override("font_color", Color.RED)
		else:
			dash_cooldown_text.text = "DASH READY"
			dash_cooldown_text.add_theme_color_override("font_color", Color.GREEN)

	if stun_timer > 0.0:
		stun_timer = maxf(stun_timer - delta, 0.0)
		is_dashing = false
		is_normal_blocking = false
		perfect_block_timer = 0.0
		counter_timer = 0.0
		velocity.x = 0.0
		if not is_on_floor():
			velocity.y += GRAVITY * delta
		else:
			velocity.y = 0.0
		stun_indicator.visible = stun_timer > 0.0
		stun_indicator.scale = Vector2.ONE * (1.0 + sin(stun_timer * 14.0) * 0.08)
		ctrl_was_pressed = Input.is_key_pressed(KEY_CTRL)
		shift_was_pressed = Input.is_key_pressed(KEY_SHIFT)
		j_was_pressed = Input.is_key_pressed(KEY_J)
		h_was_pressed = Input.is_key_pressed(KEY_H)
		_move_and_slide_with_landing_sound()
		update_directional_shield()
		return

	# ==============================
	# 衝刺計時
	# ==============================
	if is_dashing:
		dash_timer -= delta

		if dash_timer <= 0:
			is_dashing = false

	# ==============================
	# Ctrl 衝刺
	# ==============================
	var ctrl_pressed = Input.is_key_pressed(KEY_CTRL)

	if ctrl_pressed and not ctrl_was_pressed:
		if not is_dashing and dash_cooldown_timer <= 0 and stamina >= DASH_STAMINA_COST:

			is_dashing = true
			dash_audio_player.play()
			play_action_animation("pushattack")
			dash_timer = DASH_DURATION
			dash_cooldown_timer = DASH_COOLDOWN

			dash_direction = facing_direction
			dash_hit_done = false

			dash_invincible_timer = DASH_INVINCIBLE_DURATION

			stamina -= DASH_STAMINA_COST
			stamina_recovery_timer = STAMINA_RECOVERY_DELAY

			print("衝刺消耗體力，目前體力：", stamina)

	ctrl_was_pressed = ctrl_pressed

	# ==============================
	# 體力恢復
	# ==============================
	if stamina_recovery_timer > 0:
		stamina_recovery_timer -= delta
	else:
		if stamina < MAX_STAMINA:
			stamina += STAMINA_RECOVERY * delta
			stamina = min(stamina, MAX_STAMINA)

	# ==============================
	# 更新體力條
	# ==============================
	if stamina_bar != null:
		stamina_bar.value = stamina

	# ==============================
	# 記住四方向攻擊
	# ==============================
	if Input.is_action_pressed("attack_up"):
		attack_direction = Vector2.UP
	elif Input.is_action_pressed("attack_down"):
		attack_direction = Vector2.DOWN
	elif Input.is_action_pressed("attack_left"):
		attack_direction = Vector2.LEFT
	elif Input.is_action_pressed("attack_right"):
		attack_direction = Vector2.RIGHT

	if attack_timer > 0:
		attack_timer -= delta

	# ==============================
	# 重力
	# ==============================
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	# ==============================
	# 左右移動
	# ==============================
	var direction = Input.get_axis("move_left", "move_right")

	if direction != 0:
		facing_direction = int(sign(direction))

# 受擊擊退期間，暫停一般左右移動控制
	if knockback_timer > 0:
		knockback_timer -= delta

		if knockback_timer <= 0:
			velocity.x = 0
			velocity.y = 0

	elif is_dashing:
		velocity.x = dash_direction * DASH_SPEED

	else:
		if direction != 0:
			velocity.x = direction * SPEED
		else:
			velocity.x = 0

	# ==============================
	# 跳躍
	# ==============================
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_FORCE
		jump_audio_player.play()

	# ==============================
	# Shift 完美格擋
	# ==============================
	var shift_pressed = Input.is_key_pressed(KEY_SHIFT)

	if shift_pressed and not shift_was_pressed:

		if stamina >= BLOCK_STAMINA_COST:
			stamina -= BLOCK_STAMINA_COST
			stamina_recovery_timer = STAMINA_RECOVERY_DELAY

			perfect_block_timer = PERFECT_BLOCK_TIME
			is_normal_blocking = false
			block_drain_timer = 0.0
			play_block_animation()
			start_perfect_block_flash()

			print("開始完美格擋！目前體力：", stamina)
		else:
			print("體力不足，無法格擋！")

	shift_was_pressed = shift_pressed

	# ==============================
	# 完美格擋結束後進入普通格擋
	# ==============================
	if perfect_block_timer > 0:
		perfect_block_timer -= delta

		if perfect_block_timer <= 0:
			is_normal_blocking = true
			block_drain_timer = 0.0
			print("進入普通格擋！")

	# ==============================
	# 普通格擋消耗體力
	# ==============================
	if is_normal_blocking:

		if not shift_pressed:
			is_normal_blocking = false
			block_drain_timer = 0.0
			print("解除普通格擋！")

		elif stamina <= 0:
			is_normal_blocking = false
			block_drain_timer = 0.0
			print("體力耗盡，解除格擋！")

		else:
			block_drain_timer += delta

			if block_drain_timer >= BLOCK_DRAIN_INTERVAL:
				block_drain_timer -= BLOCK_DRAIN_INTERVAL

				stamina = max(stamina - BLOCK_DRAIN_COST, 0.0)
				stamina_recovery_timer = STAMINA_RECOVERY_DELAY

				print("普通格擋消耗體力，目前體力：", stamina)

				if stamina <= 0:
					is_normal_blocking = false
					print("體力耗盡，解除格擋！")

	# ==============================
	# 反擊時間
	# ==============================
	if counter_timer > 0:
		counter_timer -= delta

	# ==============================
	# H 鍵測試受到傷害
	# ==============================
	var h_pressed = Input.is_key_pressed(KEY_H)

	if h_pressed and not h_was_pressed:
		take_damage(10)

	h_was_pressed = h_pressed

	# ==============================
	# J 鍵普通攻擊
	# ==============================
	var j_pressed = Input.is_key_pressed(KEY_J)

	if j_pressed and not j_was_pressed:
		attack_boss()

	j_was_pressed = j_pressed

	# ==============================
	# 移動
	# ==============================
	_move_and_slide_with_landing_sound()

	# ==============================
	# 衝刺刺擊
	# ==============================
	if is_dashing and not dash_hit_done:
		dash_attack()

	# 更新一般移動／格擋動畫
	update_animation()
	update_directional_shield()


func _move_and_slide_with_landing_sound():
	var was_on_floor = is_on_floor()
	move_and_slide()
	if arena_bounds_enabled:
		var bounded_position = Vector2(
			clampf(global_position.x, arena_bounds.position.x, arena_bounds.end.x),
			clampf(global_position.y, arena_bounds.position.y, arena_bounds.end.y)
		)
		if not is_equal_approx(global_position.x, bounded_position.x):
			velocity.x = 0.0
		if not is_equal_approx(global_position.y, bounded_position.y):
			velocity.y = 0.0
		global_position = bounded_position
	if not was_on_floor and is_on_floor():
		landing_audio_player.play()


func set_arena_bounds(bounds: Rect2):
	arena_bounds = bounds
	arena_bounds_enabled = true


# ==================================
# 普通攻擊
# ==================================
func attack_boss():

	if attack_area == null:
		print("錯誤：找不到 AttackArea")
		return

	if attack_timer > 0:
		return

	attack_timer = attack_cooldown
	attack_audio_player.play()
	play_directional_attack_animation("attack", attack_direction)

	# 設定四方向攻擊位置
	if attack_direction == Vector2.UP:
		attack_area.position = Vector2(0, -65)
	elif attack_direction == Vector2.DOWN:
		attack_area.position = Vector2(0, 40)
	elif attack_direction == Vector2.LEFT:
		attack_area.position = Vector2(-40, 0)
	else:
		attack_area.position = Vector2(40, 0)

	var bodies = attack_area.get_overlapping_bodies()

	print("攻擊區域偵測到：", bodies)

	var closest_boss = null
	var closest_distance = INF

	for body in bodies:

		if body.is_in_group("boss") or body.is_in_group("enemies"):

			var distance = global_position.distance_to(body.global_position)

			if distance < closest_distance:
				closest_boss = body
				closest_distance = distance

	if closest_boss != null:

		if counter_timer > 0:
			closest_boss.take_damage(COUNTER_DAMAGE)
			print("完美格擋反擊！造成 ", COUNTER_DAMAGE, " 傷害！")
			counter_timer = 0
		else:
			closest_boss.take_damage(NORMAL_DAMAGE)
			print("玩家攻擊 Boss！")

	else:
		print("攻擊沒有命中 BOSS！")


# ==================================
# 衝刺刺擊
# ==================================
func dash_attack():

	if attack_area == null:
		return

	attack_area.position = Vector2(40 * dash_direction, 0)

	var bodies = attack_area.get_overlapping_bodies()

	for body in bodies:

		if body.is_in_group("boss") or body.is_in_group("enemies"):

			if body.has_method("take_damage"):

				body.take_damage(DASH_DAMAGE)

				print("衝刺刺擊命中！造成 ", DASH_DAMAGE, " 點傷害！")

				dash_hit_done = true

				hit_stop_timer = HIT_STOP_DURATION
				dash_invincible_timer = DASH_INVINCIBLE_DURATION

				print("命中停頓觸發！")
				return


# ==================================
# 完美格擋判定
# ==================================
func try_perfect_block():

	if perfect_block_timer > 0:

		perfect_block_timer = 0
		counter_timer = COUNTER_TIME
		start_perfect_block_flash()

		print("完美格擋成功！可以反擊！")

		return true

	return false


# ==================================
# 玩家受到傷害
# ==================================
func take_damage(damage):
	var received_damage = damage

	if dash_invincible_timer > 0:
		print("衝刺無敵！沒有受到傷害！")
		return

	if perfect_block_timer > 0:
		perfect_block_timer = 0
		counter_timer = COUNTER_TIME
		play_block_animation()
		start_perfect_block_flash()

		print("完美格擋！完全沒有受到傷害！")
		return

	if is_normal_blocking:
		var blocked_damage = ceili(damage * 0.5)
		health -= blocked_damage
		received_damage = blocked_damage
		play_block_animation()
	else:
		health -= damage
		play_action_animation("hit")

	CHARACTER_HURT_AUDIO.play_at(self)

	if health_bar != null:
		health_bar.value = health

	print("玩家受到 ", received_damage, " 傷害，目前血量：", health)

	if health <= 0:
		die()


func take_boss_hit(damage):
	var previous_health = health
	take_damage(damage)
	if health < previous_health:
		apply_stun(BOSS_HIT_STUN_DURATION)


func apply_stun(duration: float):
	if is_dead:
		return

	stun_timer = duration
	CHARACTER_HURT_AUDIO.play_dizzy_at(self)
	is_dashing = false
	dash_timer = 0.0
	is_normal_blocking = false
	perfect_block_timer = 0.0
	counter_timer = 0.0
	if anim != null and not is_dead:
		play_action_animation("hit")
	stun_indicator.show()


func _create_stun_indicator():
	stun_indicator = Label.new()
	stun_indicator.text = "★★★"
	stun_indicator.position = Vector2(-36, -94)
	stun_indicator.add_theme_color_override("font_color", Color(1.0, 0.84, 0.18, 1.0))
	stun_indicator.add_theme_color_override("font_outline_color", Color(0.16, 0.08, 0.03, 1.0))
	stun_indicator.add_theme_constant_override("outline_size", 3)
	stun_indicator.add_theme_font_size_override("font_size", 20)
	stun_indicator.hide()
	add_child(stun_indicator)


# ==================================
# 玩家死亡
# ==================================
func die():

	if is_dead:
		return

	is_dead = true
	animation_locked = true
	is_dashing = false
	CHARACTER_HURT_AUDIO.play_death_at(self)

	print("玩家死亡")

	if anim != null:
		anim.play("die")
	else:
		get_tree().reload_current_scene()


# ==================================
# 動畫控制（新增）
# ==================================
func play_action_animation(animation_name: String):
	if anim == null or is_dead:
		return

	animation_locked = true
	anim.flip_h = facing_direction < 0
	anim.rotation_degrees = 0
	set_animation(animation_name)


func play_block_animation():
	if anim == null or is_dead:
		return

	anim.flip_h = facing_direction < 0
	anim.rotation_degrees = 0
	anim.play("block")


func start_perfect_block_flash():
	shield_flash_timer = 0.24
	shield_flash_phase = true


func update_shield_flash(delta):
	if shield_flash_timer > 0:
		shield_flash_timer -= delta
		shield_flash_phase = !shield_flash_phase

		if shield_flash_phase:
			shield_glow.default_color = Color(0.2, 0.65, 1.0, 0.75)
			shield_line.default_color = Color(0.95, 0.98, 1.0, 1.0)
		else:
			shield_glow.default_color = Color(0.55, 0.85, 1.0, 0.55)
			shield_line.default_color = Color(0.55, 0.75, 1.0, 1.0)
	else:
		shield_glow.default_color = Color(0.2, 0.65, 1.0, 0.35)
		shield_line.default_color = Color(0.75, 0.9, 1.0, 0.95)


func update_directional_shield():
	if shield_glow == null or shield_line == null:
		return

	var blocking = is_normal_blocking or perfect_block_timer > 0
	shield_glow.visible = blocking
	shield_line.visible = blocking

	if not blocking:
		return

	var shield_points = PackedVector2Array()
	var direction = facing_direction

	if attack_direction == Vector2.UP:
		shield_points.append_array(PackedVector2Array([
			Vector2(-42, -38), Vector2(-25, -52), Vector2(0, -60),
			Vector2(25, -52), Vector2(42, -38)
		]))
	elif attack_direction == Vector2.DOWN:
		shield_points.append_array(PackedVector2Array([
			Vector2(-42, 38), Vector2(-25, 52), Vector2(0, 60),
			Vector2(25, 52), Vector2(42, 38)
		]))
	elif direction < 0:
		shield_points.append_array(PackedVector2Array([
			Vector2(-42, -45), Vector2(-55, -25), Vector2(-60, 0),
			Vector2(-55, 25), Vector2(-42, 45)
		]))
	else:
		shield_points.append_array(PackedVector2Array([
			Vector2(42, -45), Vector2(55, -25), Vector2(60, 0),
			Vector2(55, 25), Vector2(42, 45)
		]))

	shield_glow.points = shield_points
	shield_line.points = shield_points


func play_directional_attack_animation(animation_name: String, direction: Vector2):
	if anim == null or is_dead:
		return

	animation_locked = true

	if direction == Vector2.UP:
		anim.flip_h = false
		anim.rotation_degrees = -90
	elif direction == Vector2.DOWN:
		anim.flip_h = false
		anim.rotation_degrees = 90
	else:
		anim.rotation_degrees = 0
		anim.flip_h = direction == Vector2.LEFT or facing_direction < 0

	set_animation(animation_name)


func set_animation(animation_name: String):
	if anim == null or anim.animation == animation_name:
		return

	anim.play(animation_name)


func update_animation():
	if anim == null or is_dead or animation_locked:
		return

	anim.flip_h = facing_direction < 0
	anim.rotation_degrees = 0

	# 格擋動畫：按住 Shift 時播放
	if is_normal_blocking or perfect_block_timer > 0:
		set_animation("block")

	# 跑步動畫
	elif abs(velocity.x) > 1:
		set_animation("run")

	# 站立動畫
	else:
		set_animation("idle")


func _on_animation_finished():
	if anim == null:
		return

	# 死亡動畫結束後通知 UI
	if anim.animation == "die":
		death_animation_finished.emit()
		return

	# 攻擊、衝刺攻擊、受傷動畫播放完後解除鎖定
	if anim.animation == "attack" or anim.animation == "pushattack" or anim.animation == "hit":
		animation_locked = false
		anim.rotation_degrees = 0
		update_animation()


# ==============================
# 受擊擊退
# ==============================
func apply_knockback(direction: Vector2, force: float):
	velocity = direction.normalized() * force
	knockback_timer = KNOCKBACK_DURATION
