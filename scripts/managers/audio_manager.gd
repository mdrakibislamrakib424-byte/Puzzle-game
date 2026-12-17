extends Node
## Audio system (autoload "AudioManager").
## Creates Music/SFX buses at runtime, pools SFX players and applies
## sound/music settings from the save file.

const C = preload("res://scripts/core/constants.gd")

const SFX_POOL_SIZE: int = 8

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	_ensure_bus(C.BUS_MUSIC)
	_ensure_bus(C.BUS_SFX)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = C.BUS_MUSIC
	add_child(_music_player)

	for i: int in SFX_POOL_SIZE:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = C.BUS_SFX
		add_child(player)
		_sfx_players.append(player)

	_set_bus_enabled(C.BUS_SFX, SaveManager.get_bool(C.SECTION_SETTINGS, "sound_enabled", true))
	_set_bus_enabled(C.BUS_MUSIC, SaveManager.get_bool(C.SECTION_SETTINGS, "music_enabled", true))
	EventBus.settings_changed.connect(_on_settings_changed)


func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return
	for player: AudioStreamPlayer in _sfx_players:
		if not player.playing:
			player.stream = stream
			player.play()
			return
	# All voices busy: drop the sound (never block gameplay).


func play_music(stream: AudioStream) -> void:
	if stream == null or (_music_player.stream == stream and _music_player.playing):
		return
	_music_player.stream = stream
	_music_player.play()


func stop_music() -> void:
	_music_player.stop()


func _on_settings_changed(key: String, value: Variant) -> void:
	match key:
		"sound_enabled":
			_set_bus_enabled(C.BUS_SFX, bool(value))
		"music_enabled":
			_set_bus_enabled(C.BUS_MUSIC, bool(value))


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, C.BUS_MASTER)


func _set_bus_enabled(bus_name: String, enabled: bool) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1:
		Log.warn("AudioManager", "Bus not found: %s" % bus_name)
		return
	AudioServer.set_bus_mute(index, not enabled)
