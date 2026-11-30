extends TestCase
## Soak test of the real UI: opening, playing and closing game screens many times must not leak nodes or memory.
## (tools/stress.gd runs the same idea with more cycles; this is the fast version that runs on every CI build.)

const CYCLES := 150


func before_each() -> void:
	Progress.save_path = "user://test_leaks_save.json"
	Progress.level_count = Levels.count()
	Progress.reset_all()
	Progress.highest_unlocked = Levels.count()
	Progress.tutorial_done = true
	for i in range(1, Levels.count() + 1):
		Progress.seen_intros[i] = true
	for st in range(1, 30):
		Progress.seen_stages[st] = true


func test_open_play_close_screens_does_not_leak() -> void:
	var stub = load("res://tests/stub_main.gd").new()
	tree.root.add_child(stub)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for k in 8:  # warm-up: fonts and caches exist before the baseline is taken
		await _cycle(stub, rng)
	var base_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var base_mem := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	for k in CYCLES:
		await _cycle(stub, rng)
	for k in 4:
		await tree.process_frame
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var mem := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	print("      %d cycles: nodes %d -> %d, orphans %d -> %d, static memory %.1f -> %.1f MB" % [CYCLES, base_nodes, nodes, base_orphans, orphans, base_mem / 1048576.0, mem / 1048576.0])
	check(nodes <= base_nodes + 20, "node count grew %d -> %d" % [base_nodes, nodes])
	check(orphans <= base_orphans + 20, "orphan nodes grew %d -> %d" % [base_orphans, orphans])
	check(mem <= base_mem + 40 * 1048576, "static memory grew %.1f -> %.1f MB" % [base_mem / 1048576.0, mem / 1048576.0])
	stub.queue_free()
	await tree.process_frame


func _cycle(stub: Node, rng: RandomNumberGenerator) -> void:
	var g := GameScreen.new()
	g.main = stub
	g.level_id = 1 + rng.randi() % Levels.count()
	g.size = Vector2(720, 1280)
	tree.root.add_child(g)
	await tree.process_frame
	var lm: Array = g.session.board.legal_moves()
	for j in 3:
		if not lm.is_empty():
			var mv: Array = lm[rng.randi() % lm.size()]
			g._on_tray_tapped(mv[0])
			g._on_tray_tapped(mv[1])
			lm = g.session.board.legal_moves()
	g.queue_free()
	await tree.process_frame
