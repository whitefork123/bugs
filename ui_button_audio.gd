extends RefCounted

const UI_BUTTON_AUDIO: AudioStream = preload("res://tommasomotteran-magical-ui-selection-stinger-mysterious-fantasy-game-sfx-628444.mp3")


static func play():
	var main_loop = Engine.get_main_loop()
	if not main_loop is SceneTree:
		return

	var root = (main_loop as SceneTree).root
	if root == null:
		return

	var audio_player = AudioStreamPlayer.new()
	audio_player.stream = UI_BUTTON_AUDIO
	audio_player.bus = "SFX"
	audio_player.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(audio_player)
	audio_player.finished.connect(audio_player.queue_free)
	audio_player.play()
