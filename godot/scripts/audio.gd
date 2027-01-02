extends Node
## Sound effects and background music. (Autoload "Sfx".)
## Sfx.play("hit") plays a short sound; Sfx.music("gong", 293.7, "town") starts
## the area's music. Both respect the player's sound and music switches.
## Recorded sounds in assets/audio are used where they exist (see CREDITS.md);
## anything missing falls back to a sound generated in code.

const RATE := 32000
# name: [start Hz, end Hz, seconds, noise share 0..1, volume, wave ("sin", "saw", "sq")]
const DEFS := {
	"skill": [330.0, 990.0, 0.28, 0.25, 0.45, "sin"],
	"bell": [392.0, 388.0, 0.9, 0.0, 0.5, "bell"],
	"warn": [660.0, 640.0, 0.22, 0.0, 0.35, "sq"],
	# each kind of blow of a boss is heard as it is drawn back, and the glint before it falls
	"cue_arc": [520.0, 980.0, 0.16, 0.3, 0.4, "sin"],
	"cue_charge": [150.0, 420.0, 0.24, 0.3, 0.34, "saw"],
	"cue_slam": [190.0, 74.0, 0.25, 0.15, 0.8, "sin"],
	"cue_blast": [1500.0, 620.0, 0.25, 0.05, 0.32, "sin"],
	"cue_wave": [700.0, 1050.0, 0.22, 0.45, 0.4, "saw"],
	"cue_spirit": [294.0, 441.0, 0.25, 0.0, 0.5, "bell"],
	"cue_ring": [587.0, 294.0, 0.25, 0.0, 0.55, "bell"],
	"glint": [2400.0, 3200.0, 0.09, 0.0, 0.3, "sin"],
	"coin": [1320.0, 1980.0, 0.14, 0.0, 0.35, "sin"],
	"lvl": [523.0, 1047.0, 0.6, 0.0, 0.5, "bell"],
	"ui": [880.0, 700.0, 0.05, 0.0, 0.25, "sin"],
	"heart": [78.0, 40.0, 0.2, 0.0, 1.0, "sin"],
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
	"rake": [0.18, 0.37, 1.1, 3, [
		{"k":"n","f0":4650.0,"f1":1300.0,"q":0.24,"a":0.004,"d":0.04,"g":0.95},
		{"k":"m","f":1430.0,"d":0.032,"g":0.22}]],
	"pole": [0.24, 0.52, 1.2, 3, [
		{"k":"s","f0":320.0,"f1":128.0,"d":0.064,"g":0.78},
		{"k":"n","f0":1540.0,"f1":540.0,"q":0.37,"a":0.002,"d":0.027,"g":0.95}]],
	"edge": [0.28,0.29,1.0,3,[
		{"k":"m","f":892.0,"d":0.092,"g":0.55},
		{"k":"n","f0":2260.0,"f1":860.0,"q":0.48,"a":0.005,"d":0.024,"g":0.5}]],
	# a bowstring let go, and the arrow leaving
	"bow": [0.26, 0.5, 1.1, 3, [
		{"k": "s", "f0": 330.0, "f1": 196.0, "d": 0.07, "g": 0.9},
		{"k": "s", "f0": 700.0, "f1": 392.0, "d": 0.035, "g": 0.32},
		{"k": "n", "f0": 1400.0, "f1": 3800.0, "q": 0.3, "a": 0.03, "d": 0.07, "g": 0.7}]],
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
	"thump": [0.6, 0.95, 1.5, 3, [
		{"k": "n", "f0": 320.0, "f1": 70.0, "q": 0.6, "a": 0.003, "d": 0.2, "g": 0.6},
		{"k": "s", "f0": 95.0, "f1": 36.0, "d": 0.34, "g": 1.0}]],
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

# Recorded sounds: name -> loudness in dB. Files are assets/audio/sfx/<name>_<n>.wav.
const SAMPLES := {
	"swing": -7.0, "swing_heavy": -5.0, "thrust": -7.0, "slash": -8.0, "slash_heavy": -6.0, "stab": -8.0,
	"dodge": -8.0, "hit": -3.0, "hit_heavy": -1.0, "hurt": -2.0, "kill": 0.0, "boom": 0.0, "cut": -13.0,
	"clang": -6.0, "parry": -5.0, "skill": -6.0, "coin": -9.0, "ui": -12.0,
	"step_stone": -17.0, "step_soft": -15.0,
}
# Places paved with stone or planks; everywhere else is earth and grass underfoot.
const HARD_GROUND := ["town", "dock", "temple", "cave", "cliff"]
# An edged weapon sings through the air and bites; a staff or a fist does not.
const EDGED := ["sword", "blade", "glaive", "twin", "talon"]
const EDGED_SWAP := {"swing": "slash", "swing_heavy": "slash_heavy", "thrust": "stab"}
# Music: track -> loudness in dB. Files are assets/audio/music/<track>.ogg.
const TRACKS := {"town": -7.0, "wild": -6.5, "dark": -6.0, "battle": -5.0, "boss": -5.0}

var _streams := {}
var _real := {}          # names that have recorded sounds
var _tracks := {}        # loaded music
var _players: Array[AudioStreamPlayer] = []   # two, so one tune can fade into the next
var _on := -1            # which of the two is sounding
var _fades: Array = [null, null]
var _playing := ""       # the track that is sounding
var _base := ""          # the area's own track
var _combat := 0         # 0 calm, 1 fight, 2 boss
var _hold := 0.0         # seconds the fight music lingers after the last enemy
var _pos := {}           # where each area track was left, to pick it up again
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _tune := ""
var _film: AudioStreamPlayer
var _film_fade: Tween
var _songs := {}
var _last := {}
var _air := AudioStreamPlayer.new()
var _area := ""          # where the hero is, for the sound of the ground
var _step_i := 0
var _last_v := {}
var _maker: Thread
var _draining := false
# In the browser there are no Fx and Music channels (see _bus); their loudness is added per sound.
var _web := OS.has_feature("web")
var _fx_db := 0.0
var _mus_db := 0.0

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
	_load_recorded()
	_bus()
	_air.volume_db = -60
	if not _web:
		_air.bus = "Fx"
	add_child(_air)
	# The layered sounds take a moment to work out, so they are made in the background.
	_maker = Thread.new()
	_maker.start(_make_layered)

## Both window close and the menu exit can arrive during a crossfade.
func quit_game() -> void:
	if _draining:
		return
	await finish_review()
	get_tree().quit()

## Automated runs can end in the middle of a crossfade or a hit.
## Let the audio mixer retire the playbacks before the tree is destroyed.
func finish_review() -> void:
	# The HUD processes while paused. Its second low-health heartbeat can
	# otherwise start a new playback after all the players have stopped.
	_draining = true
	get_tree().paused = true
	set_process(false)
	for p in get_children():
		if p is AudioStreamPlayer:
			p.stop()
	# A fixed-FPS run can advance many simulated frames in one audio
	# buffer period. Drain in wall time, without drawing more review shots.
	RenderingServer.render_loop_enabled = false
	var end := Time.get_ticks_msec() + 250
	while Time.get_ticks_msec() < end:
		OS.delay_msec(10)
		await get_tree().process_frame

func _exit_tree() -> void:
	if _maker and _maker.is_started():
		_maker.wait_to_finish()

## Sound effects get their own channel with a touch of room echo, and the
## master channel a limiter so a busy fight never crackles.
func _bus() -> void:
	if _web:
		# Godot's browser audio has no effects, and adding channels while running wires
		# them into a loop with Master, so nothing reaches the speakers (no sound at all).
		_fx_db = -8.5
		return
	if AudioServer.get_bus_index("Fx") >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, "Fx")
	AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(i, -8.5)
	AudioServer.add_bus()
	var mi := AudioServer.bus_count - 1
	AudioServer.set_bus_name(mi, "Music")
	AudioServer.set_bus_send(mi, "Master")
	_music.bus = "Music"
	for p in _players:
		p.bus = "Music"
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

## Recorded sounds and music, where the files exist.
func _load_recorded() -> void:
	for k in SAMPLES:
		var list := []
		for i in range(1, 9):
			var path := "res://assets/audio/sfx/%s_%d.wav" % [k, i]
			if not ResourceLoader.exists(path):
				break
			list.append(load(path))
		if not list.is_empty():
			_streams[k] = list
			_real[k] = true
	for t in TRACKS:
		var path := "res://assets/audio/music/%s.ogg" % t
		if ResourceLoader.exists(path):
			var st = load(path)
			if st is AudioStreamOggVorbis:
				st.loop = true
			_tracks[t] = st
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		_players.append(p)

func _make_layered() -> void:
	for k in LAYERED:
		if _real.has(k):
			continue
		var d: Array = LAYERED[k]
		var list := []
		for v in int(d[3]):
			list.append(_layered(k, d, v))
		_set_stream.call_deferred(k, list)
	# Low filtered wind with a second, brighter rustle. A private generator
	# keeps sound generation independent of item drops and attack rolls.
	var rng := RandomNumberGenerator.new()
	rng.seed = 817
	var air := PackedFloat32Array()
	air.resize(4 * RATE)
	var low := 0.0
	var high := 0.0
	for i in air.size():
		var u := float(i) / air.size()
		var noise := rng.randf_range(-1.0,1.0)
		low = lerpf(low,noise,0.031)
		high = lerpf(high,noise,0.27)
		air[i] = (low * 1.6 + high*0.16) * (0.68 + sin(u*TAU)*0.21 + sin(u*TAU*3)*0.09) * minf(1.0, minf(u,1.0-u)*120)
	_air_ready.call_deferred(_wav(air,true))

func _air_ready(stream: AudioStreamWAV) -> void:
	if not _draining:
		_air.stream = stream
		if Game.state.get("snd",true):
			_air.play()

func weapon_hit(family: String, heavy: bool) -> void:
	play("hit_heavy" if heavy else "hit")
	match family:
		"talon": play("rake",1.18)
		"staff": play("pole",0.87)
		"spear": play("pole",1.38)
		"twin": play("edge",1.24)
		"blade": play("edge",0.86)
		"glaive": play("edge",0.64)
		"sword": play("edge",1.0)
		"bow": play("pole",1.6)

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

func play(nm: String, pitch := 1.0) -> void:
	if _draining or not Game.state.get("snd", true):
		return
	if Game.state.has("eq") and Game.wc_cur() in EDGED:
		if EDGED_SWAP.has(nm) and _real.has(EDGED_SWAP[nm]):
			nm = EDGED_SWAP[nm]
		elif (nm == "hit" or nm == "hit_heavy") and _real.has("cut"):
			play("cut")
	if not _streams.has(nm):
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
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.volume_db = randf_range(-1.5, 0.0) + (float(SAMPLES[nm]) if _real.has(nm) else 0.0) + _fx_db
	p.play()

## The sound of a rendered film, from this second on. Null: it dies away.
func film(st: AudioStream, from := 0.0) -> void:
	if _film == null:
		_film = AudioStreamPlayer.new()
		if not _web:
			_film.bus = "Fx"
		add_child(_film)
	if _film_fade:
		_film_fade.kill()
	if st == null:
		if _film.playing:
			_film_fade = create_tween()
			_film_fade.tween_property(_film, "volume_db", -50.0, 0.7)
			_film_fade.tween_callback(_film.stop)
		return
	if _draining or not Game.state.get("snd", true):
		return
	_film.stream = st
	_film.volume_db = _fx_db + 3.0
	_film.play(from)

## Starts the music for an area. With recorded music the town, the open
## country and the dark places each have their own piece; without it, a
## plucked tune is made in the given scale ("gong" bright, "yu" dark).
## One footfall of the hero, on whatever this area has underfoot.
func step(run: bool) -> void:
	var nm := "step_stone" if _area in HARD_GROUND else "step_soft"
	if _draining or not _real.has(nm) or not Game.state.get("snd", true):
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	var list: Array = _streams[nm]
	_step_i = (_step_i + 1) % list.size()   # left, right, left: the files alternate feet
	p.stream = list[_step_i]
	p.pitch_scale = randf_range(0.93, 1.07)
	p.volume_db = float(SAMPLES[nm]) + (2.0 if run else 0.0) + randf_range(-1.5, 0.0) + _fx_db
	p.play()

func music(mode: String, root: float, area := "") -> void:
	_area = area
	if not _tracks.is_empty():
		_base = "town" if area == "town" else ("dark" if mode == "yu" else "wild")
		if not _tracks.has(_base):
			_base = _tracks.keys()[0]
		refresh()
		return
	if not SCALES.has(mode):
		mode = "gong"
	if mode != _tune:
		_tune = mode
		if not _songs.has(mode):
			_songs[mode] = _song(SCALES[mode], 261.6, hash(mode))
		_music.stream = _songs[mode]
	_music.pitch_scale = root / 261.6
	refresh()

## Told by the world how the fight stands: 0 calm, 1 enemies close, 2 a boss.
## The fight music lingers a few seconds after the last enemy falls.
func combat(level: int) -> void:
	if level > 0:
		_combat = level
		_hold = 4.0

func _process(dt: float) -> void:
	if _air.playing:
		var wet := _area in ["marsh","dock"]
		_air.pitch_scale = 1.6 if wet else 0.74 if _area == "kunlun" else 1.0
		var level := -16.0 if wet else -21.0 if _area in ["bamboo","kunlun","mountain"] else -29.0
		if _combat > 0 or get_tree().paused or (Game.world and Game.world.busy):
			level -= 9.0
		_air.volume_db = move_toward(_air.volume_db,level + _fx_db,dt*30.0)
	if _tracks.is_empty():
		return
	if _hold > 0.0:
		_hold -= dt
		if _hold <= 0.0:
			_combat = 0
	var want := _want()
	if want != _playing and Game.state.get("mus", true):
		_switch(want)

func _want() -> String:
	if _combat >= 2 and _tracks.has("boss"):
		return "boss"
	if _combat >= 1 and _tracks.has("battle"):
		return "battle"
	return _base

## Fades the sounding track out and the wanted one in.
func _switch(want: String) -> void:
	if _on >= 0:
		var old := _players[_on]
		if _playing != "" and _playing != "battle" and _playing != "boss":
			_pos[_playing] = old.get_playback_position()
		_fade(_on, -60.0, 1.1, true)
	_playing = want
	if want == "":
		_on = -1
		return
	_on = (_on + 1) % 2 if _on >= 0 else 0
	var p := _players[_on]
	p.stream = _tracks[want]
	p.volume_db = -40.0
	var fight := want == "battle" or want == "boss"
	p.play(0.0 if fight else float(_pos.get(want, 0.0)))
	_fade(_on, float(TRACKS[want]) + _mus_db, 0.35 if fight else 1.2, false)

func _fade(i: int, to_db: float, secs: float, then_stop: bool) -> void:
	if _fades[i] != null and _fades[i].is_valid():
		_fades[i].kill()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_players[i], "volume_db", to_db, secs)
	if then_stop:
		tw.tween_callback(_players[i].stop)
	_fades[i] = tw

## Sets the two loudness steps from the settings.
func volumes() -> void:
	if _web:
		if Game.state.is_empty():
			return
		_fx_db = -8.5 + float(Game.VOL_DB[Game.vol("snd")])
		_mus_db = float(Game.VOL_DB[Game.vol("mus")])
		_music.volume_db = -15.0 + _mus_db
		if _on >= 0 and _tracks.has(_playing):
			_fade(_on, float(TRACKS[_playing]) + _mus_db, 0.2, false)
		return
	var fi := AudioServer.get_bus_index("Fx")
	var mi := AudioServer.get_bus_index("Music")
	if fi < 0 or mi < 0 or Game.state.is_empty():
		return
	# Recorded blows are loud; they sit 8.5 dB down to stay under the limiter.
	AudioServer.set_bus_volume_db(fi, -8.5 + float(Game.VOL_DB[Game.vol("snd")]))
	AudioServer.set_bus_volume_db(mi, float(Game.VOL_DB[Game.vol("mus")]))

func refresh() -> void:
	if _draining:
		return
	volumes()
	if not Game.state.get("snd",true):
		_air.stop()
	elif _air.stream and not _air.playing:
		_air.play()
	if not _tracks.is_empty():
		if not Game.state.get("mus", true):
			for p in _players:
				p.stop()
			_playing = ""
			_on = -1
		return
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
