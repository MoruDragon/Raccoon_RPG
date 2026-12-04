extends Node

@onready var music: AudioStreamPlayer = $Music
@onready var dialogue: AudioStreamPlayer = $Dialogue

func play_music(track: AudioStream) -> void:
	if track == null:
		return
	
	if music.stream == track and music.playing:
		return
	
	music.stream = track
	music.play()

func stop_music() -> void:
	music.stop()

func play_sfx(sound: AudioStream, volume_db: float = -6.0) -> void:
	if sound == null:
		return
	
	var player := AudioStreamPlayer.new()
	player.stream = sound
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func play_sfx_from_path(path: String, volume_db: float = 0) -> void:
	var sound := load(path) as AudioStream
	play_sfx(sound, volume_db)

func play_dialogue_blip(sound: AudioStream, volume_db: float = -12.0) -> void:
	if sound == null:
		return

	dialogue.stream = sound
	dialogue.volume_db = volume_db
	dialogue.play()

func stop_dialogue() -> void:
	dialogue.stop()
