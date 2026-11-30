class_name HintService
extends RefCounted
## Hints always come from the real rules and are always a legal move: search from the player's CURRENT board for a
## winning continuation; if there is none (or none is found in time), answer with a move from the closest earlier
## position that can still be won, plus how many moves to go back. A move is only recommended if check_move() accepts it.

## A hint must feel instant: the live search is capped, then the authored solution takes over.
const SEARCH_MAX_MS := 1200
## Time allowed for finding the closest earlier position that can still be won (when the current one cannot).
const REWIND_SEARCH_MS := 1000

enum Kind { MOVE, UNSOLVABLE, UNAVAILABLE }


## Returns {kind, from, to, message, rewind}. A hint is always a legal move. When the current position can't be
## finished (or the search can't show a way out in time), the move belongs to the closest earlier position that can:
## `rewind` is then the number of moves to go back first (-1 = restart the level), and the move is legal there.
static func get_hint(session: GameSession) -> Dictionary:
	var b := session.board
	if session.status != GameSession.Status.PLAYING:
		return _none("There is nothing to hint right now.")
	# 1) Still on the authored (validated, shortest) solution: instant, optimal hint.
	var sol: Array = session.level.get("solution", [])
	var played := session.board.moves
	if played < sol.size() and _on_authored_path(session, sol):
		var amv: Array = sol[played]
		if b.check_move(int(amv[0]), int(amv[1])) == BoardState.Reason.OK:
			return {"kind": Kind.MOVE, "from": int(amv[0]), "to": int(amv[1]), "message": "", "rewind": 0}
	# 2) Off the authored path: search the real rules from the current board (time-capped).
	var res := Solver.solve_fast(b, 40000, 3.0, SEARCH_MAX_MS)
	if res["found"]:
		var mv: Array = res["moves"][0]
		if b.check_move(mv[0], mv[1]) == BoardState.Reason.OK:
			return {"kind": Kind.MOVE, "from": mv[0], "to": mv[1], "message": "", "rewind": 0}
	# 3) This position can't be finished (or no way out was found in time): answer with a move from the closest
	#    earlier position that can, together with how far back that is.
	var back := _closest_winnable_before(session, sol)
	if not back.is_empty():
		return back
	return {"kind": Kind.UNSOLVABLE, "message": "This level can't be finished from its starting position."}


## Walks the undo history from the newest position backwards and returns the first one a winning continuation exists from.
static func _closest_winnable_before(session: GameSession, sol: Array) -> Dictionary:
	var hist := session.history
	var snaps: Array = []
	if not sol.is_empty():
		var probe := BoardState.from_level(session.level)
		snaps.append(probe.snapshot())
		for mv in sol:
			probe.apply_move(int(mv[0]), int(mv[1]))
			snaps.append(probe.snapshot())
	var t0 := Time.get_ticks_msec()
	for i in range(hist.size() - 1, -1, -1):
		var snap: Dictionary = hist[i]
		var at := int(snap["moves"])
		var cand := session.board.clone()
		cand.restore(snap)
		var mv_found: Array = []
		if at < sol.size() and at < snaps.size() and snap == snaps[at]:
			mv_found = [int(sol[at][0]), int(sol[at][1])]  # on the authored path: its next move is certain
		elif Time.get_ticks_msec() - t0 < REWIND_SEARCH_MS:
			var r := Solver.solve_fast(cand, 30000, 3.0, 250)
			if r["found"]:
				mv_found = r["moves"][0]
		if not mv_found.is_empty() and cand.check_move(mv_found[0], mv_found[1]) == BoardState.Reason.OK:
			return {"kind": Kind.MOVE, "from": mv_found[0], "to": mv_found[1], "message": "", "rewind": hist.size() - i}
	# nothing in the history works (or the history window was cut): the starting position always does
	if not sol.is_empty():
		var start := BoardState.from_level(session.level)
		if start.check_move(int(sol[0][0]), int(sol[0][1])) == BoardState.Reason.OK:
			return {"kind": Kind.MOVE, "from": int(sol[0][0]), "to": int(sol[0][1]), "message": "", "rewind": -1}
	return {}


static func _on_authored_path(session: GameSession, sol: Array) -> bool:
	var probe := BoardState.from_level(session.level)
	for i in session.board.moves:
		if i >= sol.size():
			return false
		probe.apply_move(int(sol[i][0]), int(sol[i][1]))
	return probe.snapshot() == session.board.snapshot()


static func _none(msg: String) -> Dictionary:
	return {"kind": Kind.UNAVAILABLE, "message": msg}
