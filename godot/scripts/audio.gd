extends Node
## Sound effects and background music, all generated in code (no audio files).
## (Autoload "Sfx".) Sfx.play("hit") plays a short sound; Sfx.music("gong")
## starts the area's tune. Both respect the player's sound and music switches.

const RATE := 22050
# name: [start Hz, end Hz, seconds, noise share 0..1, volume, wave ("sin", "saw", "sq")]
const DEFS := {
	"swing": [520.0, 180.0, 0.13, 0.85, 0.35, "sin"],
	"swing_heavy": [360.0, 90.0, 0.2, 0.85, 0.45, "sin"],
	"thrust": [900.0, 300.0, 0.1, 0.7, 0.35, "sin"],
	"hit": [240.0, 90.0, 0.09, 0.55, 0.55, "sq"],
	"hit_heavy": [170.0, 50.0, 0.18, 0.6, 0.75, "sq"],
	"kill": [330.0, 60.0, 0.3, 0.4, 0.6, "saw"],
	"hurt": [200.0, 110.0, 0.16, 0.3, 0.6, "saw"],
	"dodge": [300.0, 700.0, 0.14, 0.8, 0.3, "sin"],
	"skill": [330.0, 990.0, 0.28, 0.25, 0.45, "sin"],
	"boom": [110.0, 30.0, 0.5, 0.7, 0.9, "sin"],
	"bell": [392.0, 388.0, 0.9, 0.0, 0.5, "bell"],
	"parry": [1400.0, 900.0, 0.16, 0.2, 0.45, "sq"],
	"warn": [660.0, 640.0, 0.22, 0.0, 0.35, "sq"],
	"coin": [1320.0, 1980.0, 0.14, 0.0, 0.35, "sin"],
	"lvl": [523.0, 1047.0, 0.6, 0.0, 0.5, "bell"],
	"ui": [880.0, 700.0, 0.05, 0.0, 0.25, "sin"],
}
# Five-note scales: 宫 (bright) and 羽 (dark), as ratios of the root.
const SCALES := {"gong": [1.0, 1.125, 1.25, 1.5, 1.6875, 2.0], "yu": [1.0, 1.2, 1.3333, 1.5, 1.8, 2.0]}

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _tune := ""
var _songs := {}
var _last := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -15.0
	add_child(_music)
	for k in DEFS:
		_streams[k] = _tone(DEFS[k])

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
	p.stream = _streams[nm]
	p.pitch_scale = randf_range(0.94, 1.06)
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
