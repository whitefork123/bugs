extends RefCounted

const HURT_AUDIO: AudioStream = preload("res://stepir44-hurt-sound-435314_trimmed.wav")
const DEATH_AUDIO: AudioStream = preload("res://universfield-male-death-scream-123078_trimmed.wav")
const BOSS_DEATH_AUDIO: AudioStream = preload("res://freesound_gamestudio-boss-character-attack-vocal-2-408436_trimmed.wav")
const SCORPION_ATTACK_AUDIO: AudioStream = preload("res://yodguard-scorpion-claw-attack-7-482512.mp3")
const DIZZY_AUDIO: AudioStream = preload("res://universfield-whistle-slide-down-323778.mp3")


static func play_at(character: Node2D):
	_play_audio_at(character, HURT_AUDIO)


static func play_death_at(character: Node2D):
	_play_audio_at(character, DEATH_AUDIO)


static func play_boss_death_at(character: Node2D):
	_play_audio_at(character, BOSS_DEATH_AUDIO)


static func play_scorpion_attack_at(character: Node2D):
	_play_audio_at(character, SCORPION_ATTACK_AUDIO)


static func play_dizzy_at(character: Node2D):
	_play_audio_at(character, DIZZY_AUDIO)


static func play_stream_at(character: Node2D, stream: AudioStream, volume_db: float = 0.0):
	_play_audio_at(character, stream, volume_db)


static func _play_audio_at(character: Node2D, stream: AudioStream, volume_db: float = 0.0):
	if not is_instance_valid(character) or not character.is_inside_tree():
		return

	var scene = character.get_tree().current_scene
	if scene == null:
		return

	var audio_player = AudioStreamPlayer2D.new()
	audio_player.stream = stream
	audio_player.bus = "SFX"
	audio_player.volume_db = volume_db
	scene.add_child(audio_player)
	audio_player.global_position = character.global_position
	audio_player.finished.connect(audio_player.queue_free)
	audio_player.play()
