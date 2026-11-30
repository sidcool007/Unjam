extends TestCase
## Retention features: stage-completion bonus and the daily share line.

func before_each() -> void:
	Progress.save_path = "user://test_features_save.json"
	Progress.level_count = Levels.count()
	Progress.reset_all()


func test_stage_complete_only_when_every_level_of_the_stage_is_cleared() -> void:
	# Stage 1 = levels 1..4
	for i in [1, 2, 3]:
		Progress.completed[i] = 3
	check(not Progress.stage_complete(4), "level 4 still open")
	Progress.completed[4] = 2
	check(Progress.stage_complete(4))
	check(Progress.stage_complete(1), "any level of the stage reports the same")
	check(not Progress.stage_complete(5), "stage 2 is not complete")
	check(not Progress.stage_complete(99999), "unknown level")


func test_stage_bonus_is_paid_once_with_the_clear() -> void:
	# Win the last level of stage 1 for the first time: +bonus on top of the level reward.
	var stub = load("res://tests/stub_main.gd").new()
	tree.root.add_child(stub)
	for i in [1, 2, 3]:
		Progress.completed[i] = 3
	Progress.highest_unlocked = 4
	var screen := GameScreen.new()
	screen.main = stub
	screen.level_id = 4
	screen.size = Vector2(720, 1280)
	tree.root.add_child(screen)
	await tree.process_frame
	await tree.process_frame
	for ch in screen.get_children():
		if ch is Modal:
			ch.close()
	var coins0: int = Progress.coins
	for mv in screen.session.level["solution"]:
		while screen.board_view.busy:
			await tree.process_frame
		screen._on_tray_tapped(mv[0])
		screen._on_tray_tapped(mv[1])
	for i in 6:
		await tree.process_frame
	while screen.board_view.busy:
		await tree.process_frame
	await tree.process_frame
	eq(screen.session.status, GameSession.Status.WON)
	var stars: int = int(Progress.completed[4])
	eq(Progress.coins - coins0, Progress.REWARD_BASE + stars * Progress.REWARD_PER_STAR + Progress.STAGE_BONUS, "level reward + stage bonus once")
	screen._handle_win()
	await tree.process_frame
	eq(Progress.coins - coins0, Progress.REWARD_BASE + stars * Progress.REWARD_PER_STAR + Progress.STAGE_BONUS, "no second payment")
	screen.queue_free()
	stub.queue_free()
	await tree.process_frame


func test_daily_share_line_is_one_readable_line() -> void:
	var screen := GameScreen.new()
	screen.daily_date = "2026-11-29"
	var t := screen.daily_share_text(2, 14, 12, 5)
	check(t.begins_with("Traybound daily 2026-11-29"), t)
	check(t.contains("14 moves (par 12)") and t.contains("streak 5"), t)
	check(not t.contains("\n"), "single line")
	eq(t.count("★"), 2)
	eq(t.count("☆"), 1)
	screen.free()
