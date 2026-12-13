extends Node
## Effets sonores et musiques, avec fondu enchaîné. Autoload `Sfx`.
## Les effets sont générés par tools/gen_audio.gd, les musiques viennent du jeu d'origine.

const VOICES := 12
const MUSIC := {
	"menu": "res://assets/audio/music_menu.mp3",
	"shop": "res://assets/audio/music_shop.mp3",
	"combat": "res://assets/audio/music_combat.mp3",
	"boss": "res://assets/audio/music_boss.mp3",
}

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _cache := {}
var _music: AudioStreamPlayer
var _fading: AudioStreamPlayer
var _track := ""
var _silent := false


func _ready() -> void:
	_silent = DisplayServer.get_name() == "headless"
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_fading = AudioStreamPlayer.new()
	add_child(_music)
	add_child(_fading)


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var v: float = Profile.settings["sfx"]
	if _silent or v <= 0.01:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound, -1000)) < 45:
		return
	_last[sound] = now
	if not _cache.has(sound):
		_cache[sound] = load("res://assets/audio/%s.wav" % sound)
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = _cache[sound]
	p.volume_db = volume_db - 5.0 + linear_to_db(v)
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func _music_db() -> float:
	return linear_to_db(maxf(float(Profile.settings["music"]), 0.0001)) - 9.0


func music(track: String) -> void:
	if _silent or track == _track:
		return
	_track = track
	var old := _music
	_music = _fading
	_fading = old
	var s: AudioStreamMP3 = load(MUSIC[track])
	s.loop = true
	_music.stream = s
	_music.volume_db = -50.0
	_music.play()
	var tw := create_tween().set_parallel()
	tw.tween_property(_music, "volume_db", _music_db(), 0.8)
	tw.tween_property(_fading, "volume_db", -50.0, 0.8)
	tw.chain().tween_callback(_fading.stop)


func apply_volume() -> void:
	_music.volume_db = _music_db()


func vibrate(ms := 12) -> void:
	if Profile.settings["vibration"] and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
