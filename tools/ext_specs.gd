extends RefCounted
## Specs for campaign levels 81-200 (stages 11-16): bigger boards, more mechanics at once, fewer empty trays,
## tight move limits, and a trap filter (max_trap = highest % of random-tap rollouts allowed to win).
## Same generator and same solver proof as tools/level_specs.gd. Ids continue from the base table (80).

const STAGES := [
	{"stage": 11, "name": "Relentless", "counts": [4, 4, 4, 4, 4], "caps": [4, 4, 4, 4, 4, 4, 4], "empties": 2, "lock": 2, "ice": 2, "lo": 24, "hi": 36, "max_trap": 40},
	{"stage": 12, "name": "Labyrinth", "counts": [5, 5, 5, 5], "caps": [5, 5, 5, 5, 5, 5], "empties": 2, "lock": 2, "ice": 2, "accepts": 1, "lo": 26, "hi": 40, "max_trap": 35},
	{"stage": 13, "name": "Gauntlet", "counts": [4, 4, 4, 4, 4], "caps": [4, 4, 4, 4, 4, 4, 4], "empties": 2, "lock": 2, "ice": 2, "accepts": 1, "source_only": 1, "lo": 28, "hi": 42, "max_trap": 35},
	{"stage": 14, "name": "Summit", "counts": [5, 5, 5, 5, 5], "caps": [5, 5, 5, 5, 5, 5, 5], "empties": 2, "lock": 1, "ice": 1, "lo": 30, "hi": 46, "max_trap": 30, "budget": 400000, "time_limit_s": 240},
	{"stage": 15, "name": "Apex", "counts": [6, 6, 6, 6], "caps": [6, 6, 6, 6, 6, 6], "empties": 2, "lock": 2, "ice": 2, "lo": 28, "hi": 44, "max_trap": 30, "budget": 400000, "time_limit_s": 240},
	{"stage": 16, "name": "Legend", "counts": [5, 5, 5, 5], "caps": [5, 5, 5, 5, 5, 5], "empties": 1, "lock": 3, "ice": 2, "accepts": 1, "source_only": 1, "lo": 30, "hi": 46, "max_trap": 30, "budget": 400000, "time_limit_s": 240},
]
const PER_STAGE := 20


static func specs() -> Array:
	var out: Array = []
	for s in STAGES:
		for k in PER_STAGE:
			var d: Dictionary = (s as Dictionary).duplicate(true)
			d["name"] = "%s %d" % [s["name"], k + 1]
			d["ice_min"] = 3
			d["ice_max"] = 8
			d["limit"] = 3
			d["limit_frac"] = 0.2
			if not d.has("budget"):
				d["budget"] = 250000
			if not d.has("time_limit_s"):
				d["time_limit_s"] = 150
			# vary the mix a little inside a stage so levels do not all feel alike
			if k % 4 == 1 and d.has("lock"):
				d["lock"] = maxi(1, int(d["lock"]) - 1)
			if k % 4 == 2 and d.has("ice"):
				d["ice"] = int(d["ice"]) + 1
			if k % 5 == 3:
				d["lo"] = int(d["lo"]) + 2
			out.append(d)
	return out


# ---- Second extension (levels 201-315 in the spec table; renumbered on merge): different board shapes than stages 11-16.
const STAGES2 := [
	{"stage": 17, "name": "Switchyard", "counts": [3, 3, 3, 3, 3], "caps": [3, 3, 3, 3, 3, 3, 3], "empties": 2, "lock": 2, "ice": 2, "accepts": 1, "source_only": 1, "lo": 22, "hi": 34, "max_bot": 20, "max_trap": 35},
	{"stage": 18, "name": "Permafrost", "counts": [4, 4, 4, 4], "caps": [4, 4, 4, 4, 4, 4], "empties": 1, "lock": 2, "ice": 2, "lo": 24, "hi": 36, "max_bot": 20, "max_trap": 30},
	{"stage": 19, "name": "Citadel", "counts": [6, 6, 6], "caps": [6, 6, 6, 6, 6], "empties": 2, "lock": 1, "ice": 1, "lo": 20, "hi": 32, "max_bot": 20, "max_trap": 35},
	{"stage": 20, "name": "Zenith", "counts": [5, 5, 5, 5], "caps": [5, 5, 5, 5, 5, 5], "empties": 2, "lock": 3, "ice": 2, "accepts": 1, "lo": 30, "hi": 44, "max_bot": 20, "max_trap": 30, "budget": 400000, "time_limit_s": 240},
	{"stage": 21, "name": "Eternity", "counts": [4, 4, 4, 4, 4], "caps": [4, 4, 4, 4, 4, 4, 4], "empties": 1, "lock": 2, "ice": 1, "lo": 28, "hi": 42, "max_bot": 20, "max_trap": 30, "budget": 400000, "time_limit_s": 240},
]
const PER_STAGE2 := 23


## Spec table positions 201..315 (spec index = id - 1). Seeds are spaced 10 000 apart so two levels never share a seed.
static func specs2() -> Array:
	var out: Array = []
	var pad := 200 - 80 - STAGES.size() * PER_STAGE  # 80 base specs + 120 ext specs = ids 1..200
	for s in STAGES2:
		for k in PER_STAGE2:
			var d: Dictionary = (s as Dictionary).duplicate(true)
			d["name"] = "%s %d" % [s["name"], k + 1]
			d["ice_min"] = 3
			d["ice_max"] = 8
			d["limit"] = 3
			d["limit_frac"] = 0.2
			if not d.has("budget"):
				d["budget"] = 250000
			if not d.has("time_limit_s"):
				d["time_limit_s"] = 150
			d["seed0"] = (200 + out.size() + 1) * 10000
			if k % 4 == 1 and d.has("lock"):
				d["lock"] = maxi(1, int(d["lock"]) - 1)
			if k % 4 == 2 and d.has("ice"):
				d["ice"] = int(d["ice"]) + 1
			if k % 5 == 3:
				d["lo"] = int(d["lo"]) + 2
			out.append(d)
	return out


## Third extension (spec ids 316..347): replacement levels for the stages that lost levels to the loophole audit
## and generation failures (Eternity 18, Citadel 10, Zenith 4). Same strict filters as STAGES2 - nothing is loosened.
## Seeds are new (spaced 10 000 apart, from 4 000 000), so a failed seed is not simply retried.
const EXTRA := [[21, 18], [19, 10], [20, 4], [21, 16]]


static func specs3() -> Array:
	var out: Array = []
	for e in EXTRA:
		var base: Dictionary = STAGES2[int(e[0]) - 17]
		for k in int(e[1]):
			var d: Dictionary = base.duplicate(true)
			d["name"] = "%s x%d" % [base["name"], k + 1]
			d["ice_min"] = 3
			d["ice_max"] = 8
			d["limit"] = 3
			d["limit_frac"] = 0.2
			if not d.has("budget"):
				d["budget"] = 250000
			if not d.has("time_limit_s"):
				d["time_limit_s"] = 150
			d["seed0"] = (400 + out.size() + 1) * 10000
			if k % 4 == 1 and d.has("lock"):
				d["lock"] = maxi(1, int(d["lock"]) - 1)
			if k % 4 == 2 and d.has("ice"):
				d["ice"] = int(d["ice"]) + 1
			if k % 5 == 3:
				d["lo"] = int(d["lo"]) + 2
			out.append(d)
	return out
