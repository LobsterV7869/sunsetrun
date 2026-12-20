extends Node

# The engine blends two synthesized exhaust loops at a common virtual crank speed.
# Gains are linear. Silent layers release their decoder until used again.
const TRACK_LABELS := ["Off", "Afterglow", "Fast Lane"]
const TRACKS := ["", "afterglow", "fastlane"]
const LAYERS := ["motor", "rev", "skid", "road", "street", "siren"]
const EFFECTS := {
	"horn": 0.30, "crash": 0.52, "boost": 0.39, "pickup": 0.34,
	"success": 0.43, "door": 0.42, "busted": 0.43, "click": 0.28,
	"pulse": 0.34, "step1": 0.21, "step2": 0.21, "step3": 0.21
}
const UP := [13.0, 23.0, 34.0, 46.0, 64.0]
const DOWN := [0.0, 10.5, 20.0, 30.0, 42.0]
const RATIO := [0.147, 0.086, 0.060, 0.045, 0.035]
var _players: Dictionary = {}
var _songs: Array[AudioStream] = []
var _radio: AudioStreamPlayer
var _station := 0
var _paused := false
var _muted := false
var _gear := 0
var _rev := 0.48
var _load := 0.0
var _duck := 0.0
var _shift := 0.0
var _foot := 0.0
var _step := 0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	for layer in LAYERS:
		_add_player(layer, true)
	for effect in EFFECTS:
		_add_player(effect, false)
	for index in range(1, TRACKS.size()):
		_songs.append(_clip(TRACKS[index], true))
	_radio = AudioStreamPlayer.new()
	_radio.volume_linear = 0.0
	add_child(_radio)

func _clip(id: String, repeat: bool) -> AudioStream:
	var song := id in TRACKS
	var path := "res://audio/" + id + (".ogg" if song else ".wav")
	var stream: AudioStream
	# A direct source launch may happen before the editor has imported assets.
	if ResourceLoader.exists(path):
		stream = load(path)
	elif song:
		stream = AudioStreamOggVorbis.load_from_file(path)
	else:
		stream = AudioStreamWAV.load_from_file(path)
	if stream is AudioStreamOggVorbis:
		stream.loop = repeat
	elif stream is AudioStreamWAV and repeat:
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return stream

func _add_player(id: String, repeat: bool) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _clip(id, repeat)
	player.volume_linear = 0.0 if repeat else float(EFFECTS[id])
	add_child(player)
	_players[id] = player

func station() -> String:
	return TRACK_LABELS[_station]

func radio() -> String:
	_station = (_station + 1) % TRACK_LABELS.size()
	_radio.stop()
	_radio.volume_linear = 0.0
	if _station > 0:
		_radio.stream = _songs[_station - 1]
		if not (_paused or _muted):
			_radio.play()
	return station()

func set_muted(value: bool) -> void:
	_muted = value
	if value:
		for key in EFFECTS:
			_players[key].stop()
	_sync_pause()

func set_paused(value: bool) -> void:
	_paused = value
	_sync_pause()

func _sync_pause() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stream_paused = _paused or _muted

func cue(id: String) -> void:
	if _muted or _paused:
		return
	if id == "step":
		_step = _step % 3 + 1
		id += str(_step)
	if not EFFECTS.has(id):
		return
	var player: AudioStreamPlayer = _players[id]
	if player.playing and id in ["crash", "horn", "pulse"]:
		if player.get_playback_position() < 0.12:
			return
	if id in ["success", "busted", "crash", "boost", "pulse"]:
		_duck = 0.55
	if id in ["crash", "door", "pickup"] or id.begins_with("step"):
		player.pitch_scale = _rng.randf_range(0.92, 1.09)
	player.play()

func _layer(player: AudioStreamPlayer, gain: float, pitch: float, dt: float, response := 11.0) -> void:
	var level := lerpf(player.volume_linear, gain, 1.0 - exp(-response * dt))
	if level < 0.001 and gain < 0.001:
		if player.playing:
			player.stop()
		player.volume_linear = 0.0
		return
	player.volume_linear = maxf(level, 0.0)
	player.pitch_scale = pitch
	if not player.playing:
		player.play()

func drive(speed_mps: float, throttle: float, skidding: bool, chasing: bool, in_car: bool, dt: float) -> void:
	if _paused or _muted or dt <= 0.0:
		return
	var speed := absf(speed_mps)
	var power := clampf(absf(throttle), 0.0, 1.0)
	if not in_car:
		_gear = 0
		_shift = 0.0
		_rev = 0.48
		_load = 0.0
		if speed > 0.64:
			_foot -= dt
			if _foot <= 0.0:
				cue("step")
				_foot = clampf(1.58 / speed, 0.248, 0.48)
		else:
			_foot = 0.0
	else:
		_foot = 0.0
		if _gear < 4 and speed > UP[_gear]:
			_gear += 1
			_shift = 0.14
		elif _gear > 0 and speed < DOWN[_gear]:
			_gear -= 1
		_shift = maxf(_shift - dt, 0.0)
		_load = lerpf(_load, power if _shift == 0.0 else 0.0, 1.0 - exp(-17.0 * dt))
		var rpm := 0.48 + speed * float(RATIO[_gear]) + _load * 0.26
		if skidding:
			rpm += 0.26
		_rev = lerpf(_rev, minf(rpm, 3.12), 1.0 - exp(-9.4 * dt))
	var pace := clampf(speed / 35.0, 0.0, 1.0)
	var cabin := 1.0 if in_car else 0.0
	var motor := (0.135 + 0.059 * pace) * (1.0 - _load * 0.79)
	_layer(_players.motor, motor * cabin, _rev, dt)
	_layer(_players.rev, _load * 0.214 * cabin, _rev, dt, 16.0)
	_layer(_players.road, pace * 0.149 * cabin, 0.77 + 0.42 * pace, dt, 4.0)
	_layer(_players.skid, 0.149 * cabin if skidding else 0.0, 0.84 + pace * 0.34, dt)
	_layer(_players.street, 0.13 if not in_car else 0.0, 1.0, dt, 3.0)
	_layer(_players.siren, 0.109 if chasing else 0.0, 1.0, dt, 2.6)
	_duck = maxf(0.0, _duck - dt * 0.84)
	if _station > 0:
		_layer(_radio, 0.47 * (1.0 - _duck), 1.0, dt, 7.5)
