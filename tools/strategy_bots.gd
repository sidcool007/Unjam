extends RefCounted
## DEV TOOL. Human-like strategies used to detect "loophole" levels: a level that a simple rule of thumb
## clears is not a puzzle. Each bot plays with the real rules (move limit ignored); win rate is measured over
## seeded rollouts. A level is "robust" when even the best bot wins rarely.
##   match   : prefer stacking onto a matching top, then empty trays; never disturb a pure tray
##   min_h   : 1-ply greedy on "objects out of place", never undoing the previous move
##   look2   : 2-ply greedy on the same measure
## The level's own move limit (if any) is applied, exactly as a player experiences it.

const BOTS := ["match", "min_h", "look2"]


static func win_rates(board: BoardState, rollouts: int, seed_v: int) -> Dictionary:
	var out := {}
	for bot in BOTS:
		out[bot] = _win_rate(board, bot, rollouts, seed_v)
	return out


## True when no strategy bot wins more than max_pct % of rollouts (cheap bots first, so weak layouts fail fast).
static func passes(board: BoardState, max_pct: float, rollouts: int, seed_v: int) -> bool:
	for bot in BOTS:
		if _win_rate(board, bot, rollouts, seed_v) > max_pct:
			return false
	return true


static func best(rates: Dictionary) -> float:
	var m := 0.0
	for k in rates:
		m = maxf(m, float(rates[k]))
	return m


static func _win_rate(board: BoardState, bot: String, rollouts: int, seed_v: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v * 31 + 7
	var base := board.clone()  # the level's real move limit applies: a human has to finish inside it too
	var wins := 0
	for k in rollouts:
		var b := base.clone()
		var last: Array = [-1, -1]
		var steps := 0
		while steps < 250:
			if b.is_won():
				wins += 1
				break
			var lm := b.legal_moves()
			if lm.is_empty():
				break
			var mv: Array = _choose(b, lm, bot, rng, last)
			b.apply_move(mv[0], mv[1])
			last = mv
			steps += 1
	return 100.0 * float(wins) / float(rollouts)


static func _choose(b: BoardState, lm: Array, bot: String, rng: RandomNumberGenerator, last: Array) -> Array:
	var best_s := -1e9
	var pick: Array = lm[0]
	for mv in lm:
		if mv[0] == last[1] and mv[1] == last[0]:
			continue  # no immediate reversal (a human would not shuffle back and forth)
		var s := 0.0
		match bot:
			"match":
				s = _match_score(b, mv)
			"min_h":
				var c := b.clone()
				c.apply_move(mv[0], mv[1])
				s = -Solver._h(c)
			_:
				var c1 := b.clone()
				c1.apply_move(mv[0], mv[1])
				var m2 := c1.legal_moves()
				if c1.is_won() or m2.is_empty():
					s = -Solver._h(c1)
				else:
					var lo := 1e9
					for mv2 in m2:
						var c2 := c1.clone()
						c2.apply_move(mv2[0], mv2[1])
						lo = minf(lo, Solver._h(c2))
					s = -lo
		s += rng.randf() * 0.01
		if s > best_s:
			best_s = s
			pick = mv
	return pick


static func _match_score(b: BoardState, mv: Array) -> float:
	var src: PackedInt32Array = b.stacks[mv[0]]
	var dst: PackedInt32Array = b.stacks[mv[1]]
	var t := BoardState.obj_type(src[src.size() - 1])
	var s := 0.0
	if not dst.is_empty():
		s += 2.0 + float(dst.size()) / float(b.caps[mv[1]])
	else:
		s += 0.5
	# do not take an object off a tray that is already a pure stack of that type
	var pure := true
	for o in src:
		if BoardState.obj_type(o) != t:
			pure = false
	if pure and src.size() < b.caps[mv[0]]:
		s -= 3.0
	return s
