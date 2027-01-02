extends Node
## Sound effects and background music (autoload "A"), the same as the 3D Godot
## version: recorded CC0 sound effects and five pieces by Kevin MacLeod (see
## CREDITS.md). Bells, the level-up chime and the warning tone are generated
## in code. A.sfx("hit") plays a sound; the world calls A.update() every frame
## and the music follows the area and how the fight stands.

const RATE := 32000
# Sounds made in code: name: [start Hz, end Hz, seconds, noise share 0..1, volume, wave]
const DEFS := {
	"skill": [330.0, 990.0, 0.28, 0.25, 0.45, "sin"],
	"thud": [130.0, 42.0, 0.2, 0.3, 0.8, "sin"],      # the body of a heavy blow, under the recorded hit
	"thump": [95.0, 38.0, 0.34, 0.2, 0.95, "sin"],    # 处决, wall slams, a boss changing stage
	"bell": [392.0, 388.0, 0.9, 0.0, 0.5, "bell"],
	# each kind of blow of a boss is heard as it is drawn back, and the glint before it falls
	"cue_arc": [520.0, 980.0, 0.16, 0.3, 0.4, "sin"],
	"cue_charge": [150.0, 420.0, 0.24, 0.3, 0.34, "saw"],
	"cue_slam": [190.0, 74.0, 0.25, 0.15, 0.8, "sin"],
	"cue_blast": [1500.0, 620.0, 0.25, 0.05, 0.32, "sin"],
	"cue_wave": [700.0, 1050.0, 0.22, 0.45, 0.4, "saw"],
	"cue_spirit": [294.0, 441.0, 0.25, 0.0, 0.5, "bell"],
	"cue_ring": [587.0, 294.0, 0.25, 0.0, 0.55, "bell"],
	"glint": [2400.0, 3200.0, 0.09, 0.0, 0.3, "sin"],
	"warn": [660.0, 640.0, 0.22, 0.0, 0.35, "sq"],
	"coin": [1320.0, 1980.0, 0.14, 0.0, 0.35, "sin"],
	"lvl": [523.0, 1047.0, 0.6, 0.0, 0.5, "bell"],
	"ui": [880.0, 700.0, 0.05, 0.0, 0.25, "sin"],
	"bow": [470.0, 150.0, 0.17, 0.3, 0.6, "bell"],        # the string let go, and the arrow's hiss after it
	"bow_heavy": [330.0, 82.0, 0.3, 0.38, 0.8, "bell"],   # a full draw
	"bow_draw": [140.0, 230.0, 0.3, 0.55, 0.22, "saw"],   # the stave creaking as it bends
}
# Recorded sounds: name -> loudness in dB. Files are assets/audio/sfx/<name>_<n>.wav.
const SAMPLES := {
	"swing": -7.0, "swing_heavy": -5.0, "thrust": -7.0, "slash": -8.0, "slash_heavy": -6.0, "stab": -8.0,
	"dodge": -8.0, "hit": -3.0, "hit_heavy": -1.0, "hurt": -2.0, "kill": 0.0, "boom": 0.0, "cut": -13.0,
	"clang": -6.0, "parry": -5.0, "skill": -6.0, "coin": -9.0, "ui": -12.0,
}
# An edged weapon sings through the air and bites; a staff or a fist does not.
const EDGED := ["sword", "blade", "glaive", "twin", "talon", "bow"]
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
var _last := {}
var _last_v := {}
var _area_id := ""
var _mus_t := 0.0

const FX_DB := -8.5      # sound effects sit this far under the music
var _fx_db := 0.0        # applied per sound where there is no Fx channel (browser)

# Give the audio mixer time to release Ogg playback before destroying the tree.
var draining := false

func drain() -> void:
	draining = true
	get_tree().paused = true
	for player in get_children():
		if player is AudioStreamPlayer:
			player.stop()
	RenderingServer.render_loop_enabled = false
	var end := Time.get_ticks_msec() + 250
	while Time.get_ticks_msec() < end:
		OS.delay_msec(10)
		await get_tree().process_frame

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for k in DEFS:
		_streams[k] = [_tone(DEFS[k])]
	_load_recorded()
	_bus()

## Sound effects get their own channel with a touch of room echo, and the
## master channel a limiter so a busy fight never crackles.
func _bus() -> void:
	if OS.has_feature("web"):
		# In the browser, Godot plays sounds straight through Web Audio, which has no effects,
		# and adding a channel while running cuts the master output off the speakers
		# (no sound at all). So there is no extra channel there; the volume step is applied per sound.
		_fx_db = FX_DB
		return
	if AudioServer.get_bus_index("Fx") >= 0:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, "Fx")
	AudioServer.set_bus_send(i, "Master")
	AudioServer.set_bus_volume_db(i, FX_DB)   # recorded blows are loud; keep them under the limiter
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

func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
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

func sfx(nm: String, _vol := 0.0, pitch := 1.0) -> void:
	if draining or not G.S.get("snd", true):
		return
	if G.S.has("eq") and G.wc_cur() in EDGED:
		if EDGED_SWAP.has(nm) and _real.has(EDGED_SWAP[nm]):
			nm = EDGED_SWAP[nm]
		elif (nm == "hit" or nm == "hit_heavy") and _real.has("cut"):
			sfx("cut")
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
	p.pitch_scale = randf_range(0.95, 1.05) * pitch
	p.volume_db = randf_range(-1.5, 0.0) + (float(SAMPLES[nm]) if _real.has(nm) else 0.0) + _fx_db
	p.play()

const HIT_PITCH := {"sword": 1.05, "blade": 0.91, "glaive": 0.77, "spear": 1.14, "staff": 0.86, "twin": 1.22, "talon": 1.32, "bow": 1.26,
	"lianzhu": 1.3, "chuanyun": 0.9, "jianyu": 1.2}

func hit(heavy: bool, family := "") -> void:
	sfx("hit_heavy" if heavy else "hit", 0.0, HIT_PITCH.get(family, 1.0))
	if family == "staff":
		sfx("thud", 0.0, 1.3)
	elif family == "spear":
		sfx("stab", 0.0, 0.88)
	elif family == "talon":
		sfx("slash", 0.0, 1.35)
	if heavy:
		sfx("thud")

## Called every frame by the world with the current area. The town, the open
## country and the dark places each have their own piece; fight and boss music
## fade in while enemies are close and linger a few seconds after the last falls.
func update(dt: float, area, _busy := false, _boss := false) -> void:
	if area == null or G.W == null:
		return
	var aid: String = G.W.AREA_ID
	if aid != _area_id:
		_area_id = aid
		_base = "town" if aid == "town" else ("dark" if area.get("mode", "gong") == "yu" else "wild")
		if not _tracks.has(_base) and not _tracks.is_empty():
			_base = _tracks.keys()[0]
	# how the fight stands, checked a few times a second
	_mus_t -= dt
	if _mus_t <= 0.0:
		_mus_t = 0.3
		var lvl := 0
		var P: Dictionary = G.W.P
		if not P.get("dead", false):
			for e in G.W.EN:
				if not e.dead and not G.W.is_post(e) and Vector2(e.x - P.x, e.z - P.z).length() < 18.0:
					lvl = maxi(lvl, 2 if e.d.get("boss") and not e.get("spar") else 1)
		if lvl > 0:
			_combat = lvl
			_hold = 4.0
	if _hold > 0.0:
		_hold -= dt
		if _hold <= 0.0:
			_combat = 0
	if not G.S.get("mus", true):
		if _playing != "":
			stop_music()
		return
	var want := _want()
	if want != _playing:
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
	if want == "" or not _tracks.has(want):
		_on = -1
		return
	_on = (_on + 1) % 2 if _on >= 0 else 0
	var p := _players[_on]
	p.stream = _tracks[want]
	p.volume_db = -40.0
	var fight := want == "battle" or want == "boss"
	p.play(0.0 if fight else float(_pos.get(want, 0.0)))
	_fade(_on, float(TRACKS[want]), 0.35 if fight else 1.2, false)

func _fade(i: int, to_db: float, secs: float, then_stop: bool) -> void:
	if _fades[i] != null and _fades[i].is_valid():
		_fades[i].kill()
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_players[i], "volume_db", to_db, secs)
	if then_stop:
		tw.tween_callback(_players[i].stop)
	_fades[i] = tw

func stop_music() -> void:
	for p in _players:
		p.stop()
	_playing = ""
	_on = -1
