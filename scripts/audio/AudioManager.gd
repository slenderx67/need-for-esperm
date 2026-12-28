class_name AudioManager
extends Node

## Manages all original procedural audio assets:
## upbeat race music loop, speed-linked swimming swish, turbo, pickups,
## collisions, bubble pops, item SFX, victory fanfare, and cartoon baby cry.

var _music_player: AudioStreamPlayer
var _swim_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _pool_idx: int = 0


func _ready() -> void:
	_load_streams()

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.volume_db = -11.5
	add_child(_music_player)

	_swim_player = AudioStreamPlayer.new()
	_swim_player.name = "SwimLoopPlayer"
	_swim_player.volume_db = -26.0
	add_child(_swim_player)

	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_sfx_pool.append(p)

	if _streams.has("music_race"):
		var s: AudioStream = _streams["music_race"]
		if s is AudioStreamWAV:
			(s as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_music_player.stream = s
		_music_player.play()

	if _streams.has("swim_loop"):
		var sw: AudioStream = _streams["swim_loop"]
		if sw is AudioStreamWAV:
			(sw as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		_swim_player.stream = sw
		_swim_player.play()


func _load_streams() -> void:
	var names: Array[String] = [
		"music_race", "swim_loop", "pickup_item", "turbo_burst",
		"bump_hit", "bubble_pop", "shield_on", "spermicide_spray",
		"pill_wave", "diu_drop", "victory_fanfare", "baby_cry",
		"countdown_beep", "countdown_go",
	]
	for n in names:
		var path: String = "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			_streams[n] = load(path)


func play_sfx(sfx_name: String, volume_db: float = -4.0, pitch: float = 1.0) -> void:
	if not _streams.has(sfx_name) or _sfx_pool.is_empty():
		return
	var p: AudioStreamPlayer = _sfx_pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _sfx_pool.size()
	p.stream = _streams[sfx_name]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func update_swim_intensity(speed_ratio: float, boosting: bool) -> void:
	if _swim_player == null:
		return
	var target_vol: float = lerpf(-34.0, -14.0 if boosting else -18.0, clampf(speed_ratio, 0.0, 1.0))
	_swim_player.volume_db = lerpf(_swim_player.volume_db, target_vol, 0.12)
	_swim_player.pitch_scale = lerpf(0.85, 1.55 if boosting else 1.32, clampf(speed_ratio, 0.0, 1.1))


func duck_music_for_victory() -> void:
	if _music_player != null:
		_music_player.volume_db = -26.0
	if _swim_player != null:
		_swim_player.stop()


func restore_music() -> void:
	if _music_player != null:
		_music_player.volume_db = -11.5
		if not _music_player.playing:
			_music_player.play()
