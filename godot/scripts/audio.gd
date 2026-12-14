extends Node
## Sound effects and background music, all generated in code (no audio files).
## (Autoload "Sfx".) Sfx.play("hit") plays a short sound; Sfx.music("gong")
## starts the area's tune. Both respect the player's sound and music switches.

const RATE := 32000
# name: [start Hz, end Hz, seconds, noise share 0..1, volume, wave ("sin", "saw", "sq")]
const DEFS := {
	"skill": [330.0, 990.0, 0.28, 0.25, 0.45, "sin"],
	"bell": [392.0, 388.0, 0.9, 0.0, 0.5, "bell"],
	"warn": [660.0, 640.0, 0.22, 0.0, 0.35, "sq"],
	"coin": [1320.0, 1980.0, 0.14, 0.0, 0.35, "sin"],
	"lvl": [523.0, 1047.0, 0.6, 0.0, 0.5, "bell"],
	"ui": [880.0, 700.0, 0.05, 0.0, 0.25, "sin"],
}
# Fighting sounds are built from several layers, the way recorded effects are:
# a sharp first click, a body, and a tail. Each is made in a few slightly
# different versions so that repeated blows never sound identical.
# Layer kinds:
#   "n"  filtered noise: f0 -> f1 centre Hz, q (smaller = narrower), a attack s, d decay s, g gain
#   "s"  sine sweep:     f0 -> f1 Hz, d decay s, g gain
#   "m"  struck metal:   f base Hz, d decay s, g gain (several ringing partials)
# name: [seconds, volume, drive, versions, layers]
const LAYERED := {
	"swing": [0.22, 0.5, 1.0, 4, [
		{"k": "n", "f0": 900.0, "f1": 2600.0, "q": 0.41, "a": 0.07, "d": 0.06, "g": 1.0},
		{"k": "n", "f0": 3200.0, "f1": 4800.0, "q": 0.23, "a": 0.09, "d": 0.035, "g": 0.45}]],
	"swing_heavy": [0.34, 0.6, 1.1, 3, [
		{"k": "n", "f0": 380.0, "f1": 1500.0, "q": 0.36, "a": 0.12, "d": 0.09, "g": 1.0},
		{"k": "n", "f0": 1800.0, "f1": 3400.0, "q": 0.27, "a": 0.14, "d": 0.05, "g": 0.4},
		{"k": "s", "f0": 120.0, "f1": 70.0, "d": 0.12, "g": 0.12, "a": 0.1}]],
	"thrust": [0.16, 0.5, 1.0, 3, [
		{"k": "n", "f0": 1800.0, "f1": 4600.0, "q": 0.20, "a": 0.035, "d": 0.04, "g": 1.0},
		{"k": "n", "f0": 600.0, "f1": 1200.0, "q": 0.45, "a": 0.03, "d": 0.03, "g": 0.4}]],
	"dodge": [0.26, 0.4, 1.0, 3, [
		{"k": "n", "f0": 420.0, "f1": 900.0, "q": 0.54, "a": 0.08, "d": 0.08, "g": 1.0},
		{"k": "n", "f0": 1500.0, "f1": 1100.0, "q": 0.45, "a": 0.02, "d": 0.04, "g": 0.35}]],
	"hit": [0.2, 0.75, 1.4, 4, [
		{"k": "n", "f0": 4200.0, "f1": 2400.0, "q": 0.32, "a": 0.0005, "d": 0.012, "g": 0.9},
		{"k": "n", "f0": 1100.0, "f1": 500.0, "q": 0.50, "a": 0.001, "d": 0.045, "g": 1.0},
		{"k": "s", "f0": 190.0, "f1": 70.0, "d": 0.06, "g": 0.44}]],
	"hit_heavy": [0.36, 0.9, 1.7, 3, [
		{"k": "n", "f0": 3600.0, "f1": 1500.0, "q": 0.36, "a": 0.0005, "d": 0.018, "g": 0.9},
		{"k": "n", "f0": 800.0, "f1": 260.0, "q": 0.54, "a": 0.001, "d": 0.08, "g": 1.0},
		{"k": "s", "f0": 130.0, "f1": 42.0, "d": 0.13, "g": 0.56}]],
	"hurt": [0.3, 0.75, 1.5, 3, [
		{"k": "n", "f0": 2200.0, "f1": 900.0, "q": 0.41, "a": 0.0005, "d": 0.02, "g": 0.7},
		{"k": "n", "f0": 520.0, "f1": 240.0, "q": 0.41, "a": 0.002, "d": 0.09, "g": 1.0},
		{"k": "s", "f0": 150.0, "f1": 55.0, "d": 0.11, "g": 0.48}]],
	"kill": [0.55, 0.8, 1.6, 3, [
		{"k": "n", "f0": 3800.0, "f1": 1200.0, "q": 0.36, "a": 0.0005, "d": 0.02, "g": 0.9},
		{"k": "n", "f0": 700.0, "f1": 180.0, "q": 0.54, "a": 0.001, "d": 0.16, "g": 1.0},
		{"k": "s", "f0": 120.0, "f1": 34.0, "d": 0.22, "g": 0.60}]],
	"boom": [0.8, 0.95, 1.8, 3, [
		{"k": "n", "f0": 2400.0, "f1": 500.0, "q": 0.45, "a": 0.001, "d": 0.04, "g": 0.7},
		{"k": "n", "f0": 420.0, "f1": 90.0, "q": 0.59, "a": 0.004, "d": 0.3, "g": 1.0},
		{"k": "s", "f0": 95.0, "f1": 28.0, "d": 0.3, "g": 0.64}]],
	"clang": [0.4, 0.55, 1.1, 3, [
		{"k": "n", "f0": 4800.0, "f1": 3000.0, "q": 0.27, "a": 0.0005, "d": 0.01, "g": 0.8},
		{"k": "m", "f": 620.0, "d": 0.09, "g": 1.0},
		{"k": "s", "f0": 170.0, "f1": 80.0, "d": 0.04, "g": 0.24}]],
	"parry": [0.6, 0.6, 1.1, 3, [
		{"k": "n", "f0": 5000.0, "f1": 3600.0, "q": 0.23, "a": 0.0005, "d": 0.012, "g": 0.9},
		{"k": "m", "f": 1180.0, "d": 0.2, "g": 1.0}]],
}
const METAL := [1.0, 2.32, 3.86, 5.31, 6.94]   # the uneven overtones of a struck bar

# Five-note scales: 宫 (bright) and 羽 (dark), as ratios of the root.
const SCALES := {"gong": [1.0, 1.125, 1.25, 1.5, 1.6875, 2.0], "yu": [1.0, 1.2, 1.3333, 1.5, 1.8, 2.0]}

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _tune := ""
var _songs := {}
var _last := {}
var _last_v := {}
var _maker: Thread

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -15.0
	add_child(_music)
	for k in DEFS:
		_streams[k] = [_tone(DEFS[k])]
	_bus()
	# The layered sounds take a moment to work out, so they are made in the background.
	_maker = Thread.new()
	_maker.start(_make_layered)

func _exit_tree() -> void:
	if _maker and _maker.is_started():
		_maker.wait_to_finish()

## Sound effects get their own channel with a touch of room echo, and the
## master channel a limiter so a busy fight never crackles.
func _bus() -> void:
	if AudioServer.get_bus_index("Fx") >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, "Fx")
	AudioServer.set_bus_send(i, "Master")
	var rv := AudioEffectReverb.new()
	rv.room_size = 0.35
	rv.damping = 0.7
	rv.wet = 0.12
	rv.dry = 1.0
	rv.hipass = 0.25
	AudioServer.add_bus_effect(i, rv)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, lim)
	for p in _pool:
		p.bus = "Fx"

func _make_layered() -> void:
	for k in LAYERED:
		var d: Array = LAYERED[k]
		var list := []
		for v in int(d[3]):
			list.append(_layered(k, d, v))
		_set_stream.call_deferred(k, list)

func _set_stream(k: String, list: Array) -> void:
	_streams[k] = list

func _layered(nm: String, d: Array, v: int) -> AudioStreamWAV:
	var n := int(float(d[0]) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nm) + v * 7919
	for L in d[4]:
		var j := 1.0 + rng.randf_range(-0.09, 0.09) * (1.0 if v > 0 else 0.0)   # each version sits a little higher or lower
		var g := float(L["g"]) * (1.0 + rng.randf_range(-0.12, 0.12))
		var dec := float(L["d"]) * (1.0 + rng.randf_range(-0.1, 0.1))
		match L["k"]:
			"n":
				var f0 := float(L["f0"]) * j
				var f1 := float(L["f1"]) * j
				var q := float(L["q"])
				var att := float(L["a"])
				var lo := 0.0
				var bd := 0.0
				var lo2 := 0.0
				var bd2 := 0.0
				for i in n:
					var t := float(i) / RATE
					var fc := minf(5200.0, f0 + (f1 - f0) * minf(1.0, t / (att + dec * 2.0)))
					var f := 2.0 * sin(PI * fc / RATE)
					lo += f * bd
					var hi := rng.randf_range(-1.0, 1.0) - lo - q * bd
					bd += f * hi
					lo2 += f * bd2
					bd2 += f * (bd * q - lo2 - q * bd2)
					var e := t / att if t < att else exp(-(t - att) / dec)
					out[i] += bd2 * q * e * g * 4.0
			"s":
				var ph := 0.0
				var att2 := float(L.get("a", 0.002))
				var f0s := float(L["f0"]) * j
				var f1s := float(L["f1"]) * j
				for i in n:
					var t := float(i) / RATE
					ph += (f1s + (f0s - f1s) * exp(-t / (dec * 0.6))) / RATE
					var e := t / att2 if t < att2 else exp(-(t - att2) / dec)
					out[i] += sin(ph * TAU) * e * g
			"m":
				var base := float(L["f"]) * j
				for pi in METAL.size():
					var w := TAU * base * float(METAL[pi]) * (1.0 + rng.randf_range(-0.01, 0.01)) / RATE
					if base * float(METAL[pi]) > RATE * 0.45:
						continue
					var pd := dec / (1.0 + pi * 0.55)
					var pg := g / (1.0 + pi * 0.7)
					for i in n:
						var t := float(i) / RATE
						out[i] += sin(w * i) * exp(-t / pd) * pg
	# Gentle saturation thickens the blow, then the whole sound is levelled and faded out.
	var drive := float(d[2])
	var peak := 0.001
	for i in n:
		out[i] = tanh(out[i] * drive)
		peak = maxf(peak, absf(out[i]))
	var k := float(d[1]) / peak
	var tail := int(RATE * 0.02)
	for i in n:
		out[i] *= k * minf(1.0, float(n - i) / tail)
	return _wav(out)

func _wav(data: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = data.size()
	return w

func _tone(d: Array) -> AudioStreamWAV:
	var n := int(float(d[2]) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(d)
	var low := 0.0
	for i in n:
		var t := float(i) / n
		var f := lerpf(d[0], d[1], t)
		ph += f / RATE
		var s := 0.0
		match d[5]:
			"saw": s = fmod(ph, 1.0) * 2.0 - 1.0
			"sq": s = 1.0 if fmod(ph, 1.0) < 0.5 else -1.0
			"bell": s = sin(ph * TAU) * 0.6 + sin(ph * TAU * 2.01) * 0.25 + sin(ph * TAU * 3.02) * 0.15
			_: s = sin(ph * TAU)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.35)
		s = lerpf(s, low * 1.6, d[3])
		var env := minf(1.0, t * 40.0) * pow(1.0 - t, 2.0)
		out[i] = s * env * float(d[4])
	return _wav(out)

func play(nm: String) -> void:
	if not _streams.has(nm) or not Game.state.get("snd", true):
		return
	# The same sound many times in one frame would only get louder.
	var now := Time.get_ticks_msec()
	if now - int(_last.get(nm, -100)) < 40:
		return
	_last[nm] = now
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	var list: Array = _streams[nm]
	var v := randi() % list.size()
	if list.size() > 1 and v == int(_last_v.get(nm, -1)):
		v = (v + 1) % list.size()   # never the same version twice running
	_last_v[nm] = v
	p.stream = list[v]
	p.pitch_scale = randf_range(0.95, 1.05)
	p.volume_db = randf_range(-1.5, 0.0)
	p.play()

## Starts the tune for an area: a slow plucked melody over a low drone.
## One tune is made per scale and then played higher or lower for each place.
func music(mode: String, root: float) -> void:
	if not SCALES.has(mode):
		mode = "gong"
	if mode != _tune:
		_tune = mode
		if not _songs.has(mode):
			_songs[mode] = _song(SCALES[mode], 261.6, hash(mode))
		_music.stream = _songs[mode]
	_music.pitch_scale = root / 261.6
	refresh()

func refresh() -> void:
	var on: bool = Game.state.get("mus", true) and _music.stream != null
	if on and not _music.playing:
		_music.play()
	elif not on and _music.playing:
		_music.stop()

func _song(scale: Array, root: float, seed_n: int) -> AudioStreamWAV:
	var beats := 32
	var beat := 0.55
	var n := int(beats * beat * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	var step := 2
	for b in beats:
		if rng.randf() < 0.28 and b % 4 != 0:
			continue
		step = clampi(step + rng.randi_range(-2, 2), 0, scale.size() - 1)
		var f: float = root * float(scale[step]) * (0.5 if rng.randf() < 0.2 else 1.0)
		var start := int(b * beat * RATE)
		var len := int(1.6 * RATE)
		var w := TAU * f / RATE
		for i in len:
			var e := exp(-3.2 * float(i) / RATE) * minf(1.0, i / 60.0)
			var j := (start + i) % n          # tails wrap round so the loop has no seam
			out[j] += (sin(w * i) + 0.35 * sin(w * i * 2.0) + 0.12 * sin(w * i * 3.0)) * e * 0.22
	var wd := TAU * root * 0.25 / RATE
	for i in n:
		out[i] += sin(wd * i) * 0.05 + sin(wd * i * 1.5) * 0.03
	return _wav(out, true)
