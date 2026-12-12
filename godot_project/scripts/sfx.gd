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
	_streams["bell"] = _make_school_bell(0.32)
	_streams["locker"] = _make_locker_latch(0.34)
	_streams["mission_complete"] = _make_sparkle_chime([587.33, 739.99, 880.0, 1174.66], [0.065, 0.065, 0.075, 0.24], 0.36)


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
	var sample_rate: int = 22050
	var total_samples: int = 0
	for d in durations:
		total_samples += int(float(d) * sample_rate)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset: int = 0
	for idx in range(freqs.size()):
		var freq: float = float(freqs[idx])
		var count: int = int(float(durations[idx]) * sample_rate)
		for i in range(count):
			var t: float = float(i) / float(sample_rate)
			var norm: float = float(i) / maxf(1.0, float(count))
			var env: float = minf(1.0, norm * 12.0) * pow(1.0 - norm, 1.35)
			var wave: float = sin(TAU * freq * t) * 0.72 + sin(TAU * freq * 2.0 * t) * 0.22 + sin(TAU * freq * 3.0 * t) * 0.06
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


func _make_sparkle_chime(freqs: Array, durations: Array, volume: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = 0
	for d in durations:
		total_samples += int(float(d) * sample_rate)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset: int = 0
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
	var sample_rate: int = 22050
	var total_samples: int = 0
	for d in durations:
		total_samples += int(float(d) * sample_rate)
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset: int = 0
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


func _make_school_bell(volume: float) -> AudioStreamWAV:
	## Authentic warm elementary school brass period bell ring (dual-frequency shimmer ~880Hz + 1108Hz).
	var sample_rate: int = 22050
	var duration: float = 0.72
	var total_samples: int = int(duration * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset: int = 0
	for i in range(total_samples):
		var t: float = float(i) / float(sample_rate)
		var norm: float = float(i) / maxf(1.0, float(total_samples))
		var attack: float = minf(1.0, t / 0.012)
		var decay: float = pow(1.0 - norm, 1.55)
		# Brief clapper pulse at the start transitioning into a warm singing brass tail
		var pulse_strength: float = clampf(1.0 - (t / 0.34), 0.0, 1.0)
		var pulse: float = 1.0 - (0.38 * pulse_strength) + (0.38 * pulse_strength) * (0.5 + 0.5 * sin(TAU * 16.5 * t))
		var shimmer: float = 0.92 + 0.08 * sin(TAU * 6.5 * t)
		var wave: float = (
			sin(TAU * 880.0 * t) * 0.44
			+ sin(TAU * 1108.73 * t) * 0.36
			+ sin(TAU * 1760.0 * t) * 0.13 * pow(1.0 - norm, 2.0)
			+ sin(TAU * 2217.46 * t) * 0.07 * pow(1.0 - norm, 2.6)
		)
		var s: int = int(clampf(wave * attack * decay * pulse * shimmer * volume, -1.0, 1.0) * 32767.0)
		data[offset] = s & 0xFF
		data[offset + 1] = (s >> 8) & 0xFF
		offset += 2
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav


func _make_locker_latch(volume: float) -> AudioStreamWAV:
	## Crisp metallic locker latch click-clack (two tight percussive mechanical hits).
	var sample_rate: int = 22050
	var duration: float = 0.21
	var total_samples: int = int(duration * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples * 2)
	var offset: int = 0
	for i in range(total_samples):
		var t: float = float(i) / float(sample_rate)
		var sample_val: float = 0.0
		# First transient: crisp handle lift "click" (0.000s - 0.055s)
		if t < 0.055:
			var n1: float = t / 0.055
			var env1: float = minf(1.0, n1 * 45.0) * pow(1.0 - n1, 3.8)
			var metal1: float = (
				sin(TAU * 1420.0 * t) * 0.38
				+ sin(TAU * 2680.0 * t) * 0.34
				+ sin(TAU * 4120.0 * t) * 0.28
			)
			sample_val += metal1 * env1 * 0.85
		# Second transient: deeper steel door latch "clack" (0.088s - 0.205s)
		if t >= 0.088 and t < 0.205:
			var t2: float = t - 0.088
			var n2: float = t2 / 0.117
			var env2: float = minf(1.0, n2 * 50.0) * pow(1.0 - n2, 3.2)
			var body_env: float = minf(1.0, n2 * 35.0) * pow(1.0 - n2, 2.4)
			var metal2: float = (
				sin(TAU * 220.0 * t2) * 0.42 * body_env
				+ sin(TAU * 980.0 * t2) * 0.26 * env2
				+ sin(TAU * 1960.0 * t2) * 0.20 * env2
				+ sin(TAU * 3340.0 * t2) * 0.12 * env2
			)
			sample_val += metal2 * 1.05
		var s: int = int(clampf(sample_val * volume, -1.0, 1.0) * 32767.0)
		data[offset] = s & 0xFF
		data[offset + 1] = (s >> 8) & 0xFF
		offset += 2
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav
