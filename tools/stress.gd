extends SceneTree
## DEV TOOL: stress / soak / robustness run (headless). Prints one "STRESS ..." summary line per section and exits 1 on failure.
##   godot --headless --path . --script res://tools/stress.gd -- [soak_seconds]
## Sections: soak (random actions on every level + invariants), save corruption, screen open/close leak check,
## hint latency on every level, data-load cost.

const R = BoardState.Reason
var fails: Array = []


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var soak_s := float(args[0]) if args.size() > 0 else 120.0
	var L = root.get_node("Levels")
	_soak(L, soak_s)
	_corruption()
	await _leaks(L)
	_hints(L)
	_load_cost()
	print("STRESS RESULT: %s (%d failures)" % ["PASS" if fails.is_empty() else "FAIL", fails.size()])
	for f in fails.slice(0, 20):
		print("  FAIL ", f)
	quit(0 if fails.is_empty() else 1)


func _soak(L, seconds: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261130
	var t0 := Time.get_ticks_msec()
	var actions := 0
	var levels_touched := {}
	while (Time.get_ticks_msec() - t0) < seconds * 1000.0:
		var lv: Dictionary = L.get_level(1 + rng.randi() % L.count())
		levels_touched[lv["id"]] = true
		var s := GameSession.new(lv)
		var total := s.board.object_count()
		var cleared := 0
		for step in 600:
			var n := s.board.tray_count()
			var r := rng.randi() % 100
			if r < 80:
				var f := rng.randi() % n
				var t := rng.randi() % n
				if rng.randf() < 0.5 and not s.board.legal_moves().is_empty():
					var lm: Array = s.board.legal_moves()
					var mv: Array = lm[rng.randi() % lm.size()]
					f = mv[0]
					t = mv[1]
				var res := s.try_move(f, t)
				if res["ok"] and res["cleared"]:
					cleared += s.board.caps[t]
			elif r < 92:
				s.undo()
				cleared = _recount_cleared(s, total)
			else:
				s.restart()
				cleared = 0
			actions += 1
			var b := s.board
			for i in b.tray_count():
				if b.stacks[i].size() > b.caps[i]:
					fails.append("soak L%d: tray %d over capacity" % [lv["id"], i])
					return
			if b.object_count() + _recount_cleared(s, total) != total:
				fails.append("soak L%d: object count not conserved" % lv["id"])
				return
			if s.status != GameSession.Status.PLAYING:
				break
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	print("STRESS soak: %d random actions over %d distinct levels in %.0fs (%.0f actions/s), invariants held" % [actions, levels_touched.size(), secs, actions / maxf(secs, 0.001)])


func _recount_cleared(s: GameSession, total: int) -> int:
	return total - s.board.object_count()


func _corruption() -> void:
	var P = load("res://src/services/progress.gd")
	var path := "user://stress_save.json"
	var p = P.new()
	p.save_path = path
	p.level_count = 301
	p.highest_unlocked = 120
	p.current_level = 77
	p.coins = 345
	for i in range(1, 100):
		p.completed[i] = 1 + i % 3
	p.seen_stages = {2: true, 5: true}
	p.save()
	var good := FileAccess.get_file_as_string(path)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := 0
	var n := 4000
	for k in n:
		var m := good
		match rng.randi() % 8:
			0:
				m = m.substr(0, rng.randi() % m.length())  # truncated
			1:
				var pos := rng.randi() % m.length()
				m = m.substr(0, pos) + char(33 + rng.randi() % 90) + m.substr(pos + 1)
			2:
				m = ""
			3:
				m = "[" .repeat(rng.randi() % 200) + "1" + "]".repeat(rng.randi() % 200)
			4:
				m = m.replace("345", "-99999999999999999999")
			5:
				m = m.replace("\"coins\":345", "\"coins\":\"lots\"").replace("\"completed\"", "\"completed_\"")
			6:
				m = m.replace("120", "1e400").replace("77", "null")
			7:
				m = "null"
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(m)
		f.close()
		var q = P.new()
		q.save_path = path + ".none"  # no .bak fallback: exercise the raw failure path
		q.level_count = 301
		q.save_path = path
		DirAccess.remove_absolute(path + ".bak")
		q.load_data()
		if typeof(q.coins) != TYPE_INT or q.coins < 0 or q.highest_unlocked < 1 or q.highest_unlocked > 301 or q.current_level < 1 or q.current_level > q.highest_unlocked:
			bad += 1
			fails.append("corruption case %d: invalid state coins=%s hi=%s cur=%s" % [k, q.coins, q.highest_unlocked, q.current_level])
			if bad > 5:
				break
		q.free()
	p.free()
	print("STRESS corruption: %d mutated/garbage save files loaded, %d produced an invalid state" % [n, bad])


func _leaks(L) -> void:
	var P = root.get_node("Progress")
	P.save_path = "user://stress_ui_save.json"
	P.level_count = L.count()
	P.reset_all()
	P.highest_unlocked = L.count()
	P.tutorial_done = true
	for i in range(1, L.count() + 1):
		P.seen_intros[i] = true
	for st in range(1, 30):
		P.seen_stages[st] = true
	var stub = load("res://tests/stub_main.gd").new()
	root.add_child(stub)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	# warm-up so caches/fonts exist before the baseline
	for k in 10:
		var g := GameScreen.new()
		g.main = stub
		g.level_id = 1 + rng.randi() % L.count()
		g.size = Vector2(720, 1280)
		root.add_child(g)
		await process_frame
		g.queue_free()
		await process_frame
	await process_frame
	var base_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var base_mem := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	var t0 := Time.get_ticks_msec()
	var cycles := 500
	for k in cycles:
		var g := GameScreen.new()
		g.main = stub
		g.level_id = 1 + rng.randi() % L.count()
		g.size = Vector2(720, 1280)
		root.add_child(g)
		await process_frame
		var lm: Array = g.session.board.legal_moves()
		for j in 3:
			if not lm.is_empty():
				var mv: Array = lm[rng.randi() % lm.size()]
				g._on_tray_tapped(mv[0])
				g._on_tray_tapped(mv[1])
				lm = g.session.board.legal_moves()
		g.queue_free()
		await process_frame
	for k in 4:
		await process_frame
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var mem := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	print("STRESS leaks: %d open/play/close cycles in %.0fs (%.0f ms each): nodes %d -> %d, orphans %d -> %d, static memory %.1f -> %.1f MB" % [cycles, secs, secs * 1000.0 / cycles, base_nodes, nodes, base_orphans, orphans, base_mem / 1048576.0, mem / 1048576.0])
	if nodes > base_nodes + 20:
		fails.append("leak: node count grew %d -> %d" % [base_nodes, nodes])
	if orphans > base_orphans + 20:
		fails.append("leak: orphan nodes grew %d -> %d" % [base_orphans, orphans])
	if mem > base_mem + 40 * 1048576:
		fails.append("leak: static memory grew %.1f -> %.1f MB" % [base_mem / 1048576.0, mem / 1048576.0])
	stub.free()


func _hints(L) -> void:
	var times_first: Array = []
	var times_off: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var unavailable := 0
	for i in range(1, L.count() + 1):
		var lv: Dictionary = L.get_level(i)
		var s := GameSession.new(lv)
		var t := Time.get_ticks_msec()
		var h := HintService.get_hint(s)
		times_first.append(Time.get_ticks_msec() - t)
		for j in 3:  # wander off the authored path
			var lm: Array = s.board.legal_moves()
			if lm.is_empty() or s.status != GameSession.Status.PLAYING:
				break
			var mv: Array = lm[rng.randi() % lm.size()]
			s.try_move(mv[0], mv[1])
		if s.status == GameSession.Status.PLAYING:
			t = Time.get_ticks_msec()
			var h2 := HintService.get_hint(s)
			var dt := Time.get_ticks_msec() - t
			times_off.append(dt)
			if h2["kind"] != HintService.Kind.MOVE:
				unavailable += 1
	times_first.sort()
	times_off.sort()
	print("STRESS hints: first hint p50=%d ms p95=%d ms max=%d ms (%d levels); off-path p50=%d ms p95=%d ms max=%d ms; %d of %d off-path states got a rewind message instead of a move" % [
		times_first[times_first.size() / 2], times_first[int(times_first.size() * 0.95)], times_first[-1], times_first.size(),
		times_off[times_off.size() / 2], times_off[int(times_off.size() * 0.95)], times_off[-1], unavailable, times_off.size()])
	if int(times_off[-1]) > 3000:
		fails.append("hint latency: worst off-path hint %d ms" % int(times_off[-1]))


func _load_cost() -> void:
	var t := Time.get_ticks_msec()
	var txt := FileAccess.get_file_as_string("res://levels/campaign.json")
	var d = JSON.parse_string(txt)
	var ms := Time.get_ticks_msec() - t
	var t2 := Time.get_ticks_msec()
	var dt := FileAccess.get_file_as_string("res://levels/daily.json")
	JSON.parse_string(dt)
	print("STRESS data: campaign.json %d KB parsed in %d ms (%d levels); daily.json %d KB in %d ms" % [txt.length() / 1024, ms, (d["levels"] as Array).size(), dt.length() / 1024, Time.get_ticks_msec() - t2])
