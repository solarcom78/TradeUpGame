extends Node
## Procedural cozy tactile sound effects generator (zero external audio asset dependencies).

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}


func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_players.append(p)

	_streams["click"] = _make_tone([620.0, 880.0], [0.035, 0.045], 0.28)
	_streams["hover"] = _make_tone([520.0], [0.03], 0.12)
	_streams["open_trade"] = _make_tone([440.0, 554.37, 659.25], [0.06, 0.06, 0.11], 0.28)
	_streams["haggle_win"] = _make_tone([587.33, 739.99, 880.0], [0.06, 0.06, 0.14], 0.30)
	_streams["haggle_miss"] = _make_tone([340.0, 290.0], [0.08, 0.12], 0.22)
	_streams["trade_success"] = _make_tone([523.25, 659.25, 783.99, 1046.5], [0.075, 0.075, 0.085, 0.22], 0.36)
	_streams["trade_reject"] = _make_tone([280.0, 220.0], [0.09, 0.14], 0.25)
	_streams["victory"] = _make_tone([523.25, 659.25, 783.99, 1046.5, 987.77, 1046.5, 1318.5], [0.10, 0.10, 0.10, 0.16, 0.09, 0.10, 0.35], 0.40)
	_streams["pickup"] = _make_sparkle_chime([659.25, 880.0, 1174.66], [0.055, 0.06, 0.14], 0.32)
	_streams["npc_trade"] = _make_marimba_chime([587.33, 783.99], [0.085, 0.16], 0.16)


func play(sfx_name: String) -> void:
	if not _streams.has(sfx_name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[sfx_name]
			p.play()
			return
	_players[0].stream = _streams[sfx_name]
	_players[0].play()


func _make_tone(freqs: Array, durations: Array, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var total_samples := 0
	for d in durations:
		total_samples += int(d * sample_rate)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset := 0
	for idx in range(freqs.size()):
		var freq: float = freqs[idx]
		var count: int = int(durations[idx] * sample_rate)
		for i in range(count):
			var t := float(i) / float(sample_rate)
			var norm := float(i) / maxf(1.0, float(count))
			var env := minf(1.0, norm * 12.0) * pow(1.0 - norm, 1.35)
			var wave := sin(TAU * freq * t) * 0.72 + sin(TAU * freq * 2.0 * t) * 0.22 + sin(TAU * freq * 3.0 * t) * 0.06
			var s := int(clampf(wave * env * volume, -1.0, 1.0) * 32767.0)
			data[offset] = s & 0xFF
			data[offset + 1] = (s >> 8) & 0xFF
			offset += 2
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _make_sparkle_chime(freqs: Array, durations: Array, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var total_samples := 0
	for d in durations:
		total_samples += int(float(d) * sample_rate)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset := 0
	for idx in range(freqs.size()):
		var freq: float = float(freqs[idx])
		var count: int = int(float(durations[idx]) * sample_rate)
		for i in range(count):
			var t: float = float(i) / float(sample_rate)
			var norm: float = float(i) / maxf(1.0, float(count))
			var env: float = minf(1.0, norm * 22.0) * pow(1.0 - norm, 1.5)
			var wave: float = (
				sin(TAU * freq * t) * 0.62
				+ sin(TAU * freq * 2.0 * t) * 0.26
				+ sin(TAU * freq * 3.0 * t) * 0.12
			)
			var s: int = int(clampf(wave * env * volume, -1.0, 1.0) * 32767.0)
			data[offset] = s & 0xFF
			data[offset + 1] = (s >> 8) & 0xFF
			offset += 2
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _make_marimba_chime(freqs: Array, durations: Array, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var total_samples := 0
	for d in durations:
		total_samples += int(float(d) * sample_rate)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset := 0
	for idx in range(freqs.size()):
		var freq: float = float(freqs[idx])
		var count: int = int(float(durations[idx]) * sample_rate)
		for i in range(count):
			var t: float = float(i) / float(sample_rate)
			var norm: float = float(i) / maxf(1.0, float(count))
			var env: float = minf(1.0, norm * 28.0) * pow(1.0 - norm, 2.2)
			var overtone_env: float = pow(1.0 - norm, 4.5)
			var wave: float = sin(TAU * freq * t) * 0.86 + sin(TAU * freq * 4.0 * t) * 0.14 * overtone_env
			var s: int = int(clampf(wave * env * volume, -1.0, 1.0) * 32767.0)
			data[offset] = s & 0xFF
			data[offset + 1] = (s >> 8) & 0xFF
			offset += 2
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav
