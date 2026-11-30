extends TestCase


func test_hint_is_always_a_legal_move_and_wins() -> void:
	var lv := tiny_level({"solution": []})
	lv["trays"] = [{"cap": 3, "items": [0, 1, 0]}, {"cap": 3, "items": [1, 0, 1]},
		{"cap": 3, "items": []}, {"cap": 3, "items": []}]
	var s := GameSession.new(lv)
	var guard := 0
	while s.status == GameSession.Status.PLAYING and guard < 40:
		guard += 1
		var h := HintService.get_hint(s)
		eq(h["kind"], HintService.Kind.MOVE)
		if h["kind"] != HintService.Kind.MOVE:
			return
		var r := s.try_move(h["from"], h["to"])
		check(r["ok"], "hint move accepted by the real rules")
		if not r["ok"]:
			return
	eq(s.status, GameSession.Status.WON, "following hints solves the level")


func test_hint_detects_unwinnable_position() -> void:
	# one tray can never clear: type 1 has 2 objects but all trays have cap 3
	var lv := {"id": 1, "types": 2, "trays": [
		{"cap": 3, "items": [0, 1, 0]}, {"cap": 3, "items": [1, 0]}, {"cap": 3, "items": []}],
		"solution": []}
	var s := GameSession.new(lv)
	var h := HintService.get_hint(s)
	eq(h["kind"], HintService.Kind.UNSOLVABLE, "exhaustive search proves no solution")
	check(String(h["message"]) != "")


func test_hint_after_mistake_is_always_a_legal_move() -> void:
	var lv := {"id": 1, "types": 2, "trays": [
		{"cap": 3, "items": [0, 1, 0]}, {"cap": 3, "items": [1, 0, 1]}, {"cap": 3, "items": []}],
		"solution": []}
	var s := GameSession.new(lv)
	s.try_move(0, 2)
	s.try_move(1, 0)
	var h := HintService.get_hint(s)
	eq(h["kind"], HintService.Kind.MOVE, "a hint is always a move")
	if int(h.get("rewind", 0)) > 0:
		check(s.rewind(int(h["rewind"])), "the rewind it asks for is possible")
	check(s.board.check_move(h["from"], h["to"]) == BoardState.Reason.OK, "the move is legal where the player ends up")


func test_dead_end_hint_goes_back_to_the_last_winnable_position() -> void:
	# Level with a known solution; wander into positions that cannot be won and check that every hint is a legal move
	# from a position that can still be won, and that the rewind does not count as undos.
	var lib: Node = load("res://src/core/level_library.gd").new()
	lib.load_campaign("res://levels/campaign.json")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var rewinds := 0
	for id in [12, 30, 55, 90, 140]:
		var lv: Dictionary = lib.get_level(id)
		for attempt in 6:
			var s := GameSession.new(lv)
			for j in 8:
				var lm: Array = s.board.legal_moves()
				if lm.is_empty() or s.status != GameSession.Status.PLAYING:
					break
				var mv: Array = lm[rng.randi() % lm.size()]
				s.try_move(mv[0], mv[1])
			if s.status != GameSession.Status.PLAYING:
				continue
			var h := HintService.get_hint(s)
			eq(h["kind"], HintService.Kind.MOVE, "level %d: hint is a move" % id)
			var n := int(h.get("rewind", 0))
			if n > 0:
				rewinds += 1
				var undos_before := s.undo_count
				check(s.rewind(n), "level %d: rewind %d possible" % [id, n])
				eq(s.undo_count, undos_before, "a hint rewind is not an undo")
			elif n < 0:
				rewinds += 1
				s.restart()
			check(s.board.check_move(h["from"], h["to"]) == BoardState.Reason.OK, "level %d: legal move after the rewind" % id)
			# the position it leads back to really can be won
			var probe := s.board.clone()
			probe.apply_move(h["from"], h["to"])
			var r := Solver.solve_fast(probe, 60000, 3.0, 3000)
			check(r["found"] or probe.is_won(), "level %d: the position after the hint can still be won" % id)
	print("      %d of the sampled positions needed a rewind" % rewinds)
	lib.free()


func test_hint_not_available_after_finish() -> void:
	var lv := {"id": 1, "types": 1, "trays": [{"cap": 2, "items": [0]}, {"cap": 2, "items": [0]}], "solution": []}
	var s := GameSession.new(lv)
	s.try_move(0, 1)
	eq(s.status, GameSession.Status.WON)
	eq(HintService.get_hint(s)["kind"], HintService.Kind.UNAVAILABLE)
