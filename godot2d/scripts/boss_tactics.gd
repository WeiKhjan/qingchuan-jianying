## Story bosses and area chiefs. Index 0 is also the neutral tuning for
## sparring, co-op and cave encounters which have their own balance.
const DAMAGE := [1.0, 1.14, 1.20]
const RECOVERY := [1.0, 0.86, 0.76]
const PURSUIT := [2.0, 1.35, 1.0]
const FOLLOW_UP := [0.60, 0.74, 0.84]
const BREATH := [0.35, 0.20, 0.10]

static func pattern(attack: Dictionary) -> String:
	return "chain" if attack.has("ch") else str(attack.get("ty", ""))

static func opener(stage: int, has_spirit: bool) -> String:
	if stage == 3:
		return "nova"
	if stage == 2:
		return "spirit" if has_spirit else "chain"
	return "arc"

static func spirit_in_range(at: Dictionary, distance: float) -> bool:
	match at.sh:
		"cone": return distance < at.r + 0.3
		"line": return distance < at.len + 0.3
		_: return distance < 11.0

## Called only after range, health and cooldown checks. Open with the new
## phase move when possible. Chase a retreating player with a different attack.
static func choose(eligible: Array, first: String, last: String, pursue: bool, distance := -1.0) -> Dictionary:
	if distance >= 0.0:
		for at in eligible:
			if pattern(at) == first:
				return at
		var near := zone(eligible, distance)
		if near.any(func(at): return pattern(at) != last):
			eligible = near
	var fresh := []
	var chase := []
	for at in eligible:
		var kind := pattern(at)
		if kind == first:
			return at
		if kind == last:
			continue
		fresh.append(at)
		if pursue and kind in ["charge", "blast", "wave"]:
			chase.append(at)
	if not chase.is_empty():
		return chase.pick_random()
	return fresh.pick_random() if not fresh.is_empty() else eligible.pick_random()

## Spread the extra strikes across the retreat and flanks instead of rolling
## five nearly coincident targets. Leave a route towards the caster.
static func rain_offset(facing: float, index: int, count: int, spread: float) -> Vector2:
	var angle := facing + spread
	if count > 1:
		angle += lerpf(-1.74, 1.74, float(index) / (count - 1))
	return Vector2(sin(angle), cos(angle)) * 3.9

# ---------------------------------------------------------------- the beats of a blow
## Every blow of a boss or a 头目 reads the same way: it draws back, holds still for an instant with a
## glint on the weapon, strikes, and is spent.
const HOLD := 0.14               # the stillness before the strike
const STRIKE := 0.08             # the strike itself
const CHIRP := 0.10              # the glint is heard this long before it is seen
const LEAST_WIND := 0.52         # no first blow comes faster than can be read
const QUICK := 0.34              # a cut that follows straight on another
const LATE := 0.40               # 慢刀: how long the last cut of three is held back
const SPENT := 0.85              # the least rest after a heavy blow, when it can be struck freely
const HEAVY := ["slam", "charge", "spirit", "blast", "nova", "ring", "late"]
## What the player hears as each kind of blow is drawn back, before anything shows on the ground.
const CUE := {"arc": "cue_arc", "chain": "cue_arc", "late": "cue_arc", "charge": "cue_charge", "slam": "cue_slam", "blast": "cue_blast",
	"wave": "cue_wave", "nova": "cue_wave", "spirit": "cue_spirit", "summon": "cue_spirit", "ring": "cue_ring"}

static func heavy(at: Dictionary) -> bool:
	return at.has("late") or pattern(at) in HEAVY

static func held(whole: float) -> bool:
	return whole >= 0.5

## How far the body is into its stroke (0 to 1, 1 being the blow) with `left` seconds of `whole` to go.
static func pose(left: float, whole: float) -> float:
	if not held(whole):
		return clampf(1.0 - left / maxf(0.01, whole), 0.0, 1.0)
	if left > HOLD + STRIKE:
		return 0.72 * (1.0 - (left - HOLD - STRIKE) / (whole - HOLD - STRIKE))
	return 0.72 if left > STRIKE else 1.0 - 0.28 * maxf(0.0, left) / STRIKE

## The same as a speed for a clip timed to land at the end of the wind-up.
static func beat(left: float, whole: float) -> float:
	if not held(whole):
		return 1.0
	if left > HOLD + STRIKE:
		return 0.72 * whole / (whole - HOLD - STRIKE)
	return 0.0 if left > STRIKE else 0.28 * whole / STRIKE

## The rest after a blow. A heavy one always leaves the same opening, whatever the difficulty.
static func rest(at: Dictionary, intensity: int) -> float:
	var r := float(at.get("rec", 0.6))
	return maxf(r, SPENT / RECOVERY[intensity]) if heavy(at) else r

## The next of a string of three cuts: two quick, and the last held back.
static func next_cut(at: Dictionary) -> Dictionary:
	var b := at.duplicate()
	b["ch"] = int(at["ch"]) - 1
	b["w"] = QUICK
	if b["ch"] == 0:
		b["w"] = QUICK + LATE
		b["late"] = true
	return b

## 回环: once a boss has found its second wind, the ground its slam spared is struck next, and the
## ground the slam struck is the safe place.
static func ring_after(slam: Dictionary) -> Dictionary:
	return {"ty": "ring", "r": float(slam["r"]), "r2": float(slam["r"]) + 4.5, "w": 1.0, "rec": 1.0, "d": int(slam.get("d", 10))}

## 绝招: once only, near the end. Out, in, out again; and then it kneels, spent.
static func last_stand(top: int) -> Dictionary:
	var end := {"ty": "slam", "r": 3.6, "w": 0.95, "rec": 0.2, "d": top, "spent": true}
	var mid := {"ty": "ring", "r": 6.5, "r2": 13.0, "w": 1.3, "rec": 0.2, "d": top, "then": end}
	return {"ty": "slam", "r": 6.5, "w": 1.7, "rec": 0.2, "d": top, "then": mid, "ult": true}
const LAST := 0.15               # the share of its health at which that comes
const KNEEL := 2.5

## Every story boss has something for each distance: cuts close by, a charge further out, and a
## blow from afar.
static func fill(atks: Array) -> void:
	var top := 1
	for at in atks:
		top = maxi(top, int(at.get("d", 0)))
	var has := func(k: String) -> bool: return atks.any(func(x): return x["ty"] == k)
	if not has.call("charge"):
		atks.append({"ty": "charge", "len": 9, "wd": 1.5, "w": 0.7, "rec": 0.8, "d": int(round(top * 0.85))})
	if not has.call("wave") and not has.call("blast"):
		atks.append({"ty": "wave", "len": 12, "wd": 1.2, "w": 0.7, "rec": 0.7, "n": 1, "d": int(round(top * 0.75))})

## The blows that belong to this distance. A rain of swords (five or more) falls at any.
static func zone(eligible: Array, distance: float) -> Array:
	var fit := ["arc", "chain", "slam", "nova", "spirit", "summon"] if distance < 3.6 else ["charge", "spirit", "slam", "blast", "nova", "wave"] if distance < 8.0 else ["wave", "blast", "charge", "summon"]
	return eligible.filter(func(at): return pattern(at) in fit or (at["ty"] == "blast" and int(at.get("n", 1)) >= 5))

## 头目 teach, one each: the held cut, or the ring after the slam. The bosses put them together.
const LESSON := {"bamboo": "late", "mountain": "ring", "marsh": "late", "valley": "ring", "dock": "late", "temple": "ring",
	"firefly": "late", "cliff": "ring", "huashan": "late", "beggar": "ring", "tang": "ring", "kunlun": "late"}
const LATE_TIP := "慢刀！连斩的第三刀会故意顿一下，看见刀光一闪再闪身或拼招。"
const RING_TIP := "回环！震地之后，外圈还有一击，绿圈之内才安全：先退开，再贴回去。"

# ---------------------------------------------------------------- the ground and the hero
const STOP := 0.08               # the longest any blow holds the two who meet in it
const PILLAR_R := 0.7
const PILLARS := [1.57, 3.67, 5.76]      # where the three stand round the ground
const PILLAR_OUT := 7.5
const DASHED := 1.5              # how long a boss lies open after running into one
const WAIT := 9.0                # how long a boss stands back while those it called fight
const SIP := 0.8                 # drinking 金创药 in a fight takes this long, standing still
const MERCY := 0.6               # a hero with more than this share of life is not felled by one blow
const BUFFER := 0.15             # a dodge or a blow asked for this early still comes

## A heavy blow of one's own is a promise: no dodging out of it until most of its rest is over.
static func committed(at: float, lands: float, ends: float) -> bool:
	return at < lands + (ends - lands) * 0.7
