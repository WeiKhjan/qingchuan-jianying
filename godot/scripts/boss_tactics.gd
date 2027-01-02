## Story bosses and area chiefs. Index 0 is also the neutral tuning for
## sparring, co-op and cave encounters which have their own balance.
const DAMAGE := [1.0, 1.14, 1.20]
const RECOVERY := [1.0, 0.86, 0.76]
const PURSUIT := [2.0, 1.35, 1.0]
const FOLLOW_UP := [0.60, 0.74, 0.84]
const BREATH := [0.35, 0.20, 0.10]

static func pattern(attack: Dictionary) -> String:
	return "chain" if attack.has("ch") else str(attack.ty)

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
static func choose(eligible: Array, first: String, last: String, pursue: bool) -> Dictionary:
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
