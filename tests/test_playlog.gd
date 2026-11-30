extends TestCase
## Local play statistics and the plain-text play report (nothing is ever sent anywhere).

const ProgressScript = preload("res://src/services/progress.gd")
const PATH := "user://test_save_playlog.json"


func _new() -> Node:
	var p = ProgressScript.new()
	p.save_path = PATH
	p.level_count = 301
	return p


func test_counters_and_best_moves() -> void:
	var p := _new()
	p.note_start(12)
	p.note_start(12)
	p.note_fail(12)
	p.note_restart(12)
	p.note_undo(12)
	p.note_undo(12)
	p.note_hint(12)
	p.note_win(12, 20)
	p.note_win(12, 17)
	p.note_win(12, 25)
	var d: Dictionary = p.stats[12]
	eq([d["s"], d["w"], d["f"], d["r"], d["u"], d["h"], d["m"]], [2, 3, 1, 1, 2, 1, 17], "counters; best moves is the minimum")
	p.free()


func test_time_and_launches_accumulate() -> void:
	var p := _new()
	p.note_time(5, 1.5)
	p.note_time(5, 2.0)
	p.note_launch()
	p.note_launch()
	check(absf(float(p.stats[5]["t"]) - 3.5) < 0.001, "time adds up")
	eq(int(p.app_stats["launches"]), 2)
	eq((p.app_stats["days"] as Array).size(), 1, "one calendar day, however many launches")
	p.free()


func test_stats_survive_save_and_reload() -> void:
	var p := _new()
	p.reset_all()
	p.note_start(7)
	p.note_win(7, 9)
	p.note_time(7, 61.0)
	p.note_start(0)  # daily bucket
	p.note_launch()
	p.save()
	var q := _new()
	q.load_data()
	eq(int(q.stats[7]["w"]), 1)
	eq(int(q.stats[7]["m"]), 9)
	eq(int(q.stats[7]["t"]), 61)
	eq(int(q.stats[0]["s"]), 1, "daily bucket persists")
	eq(int(q.app_stats["launches"]), 1)
	q.reset_all()
	check(q.stats.is_empty(), "reset erases the statistics")
	p.free()
	q.free()


func test_bad_stats_data_is_ignored_not_trusted() -> void:
	var p := _new()
	p.apply_dict({"version": 1, "stats": {"3": [1, 1, 0, 0, 0, 0, 5, 30], "x": [1], "4": "no", "999": [1, 1, 1, 1, 1, 1, 1, 1], "5": [1, 2, 3, "a", 5, 6, 7, 8], "6": [-5, 99999999999, 0, 0, 0, 0, 100000, 0]},
		"app": {"launches": "many", "secs": -4, "days": ["2026-11-30", 7, "bad"]}})
	check(p.stats.has(3), "valid entry kept")
	check(not p.stats.has(4) and not p.stats.has(999) and not p.stats.has(5), "malformed / out-of-range entries dropped")
	eq(int(p.stats[6]["s"]), 0, "negative clamps to 0")
	eq(int(p.stats[6]["w"]), ProgressScript.STAT_MAX, "huge clamps to the cap")
	eq(int(p.stats[6]["m"]), 9999, "moves clamp")
	eq(int(p.app_stats["launches"]), 0)
	eq((p.app_stats["days"] as Array).size(), 1, "only well-formed dates kept")
	p.free()


func test_report_text_has_the_facts_a_developer_needs() -> void:
	var stats := {
		0: {"s": 3, "w": 2, "f": 0, "r": 0, "u": 0, "h": 0, "m": 8, "t": 120.0},
		15: {"s": 4, "w": 0, "f": 3, "r": 1, "u": 5, "h": 2, "m": 0, "t": 400.0},
		16: {"s": 1, "w": 1, "f": 0, "r": 0, "u": 0, "h": 0, "m": 10, "t": 61.0},
	}
	var txt := PlayReport.build({"version": "0.1.0", "date": "2026-11-30", "level_count": 301, "cleared": 1, "stars": 3, "coins": 120, "highest": 17,
		"stats": stats, "app": {"launches": 5, "secs": 4000.0, "days": ["2026-11-29", "2026-11-30"]}, "stage_of": func(id: int) -> int: return 4})
	check(txt.begins_with("TRAYBOUND PLAY REPORT"))
	check(txt.contains("Launches 5"), "launches")
	check(txt.contains("play time 1h06m"), "play time formatting: " + txt.substr(0, 120))
	check(txt.contains("Daily puzzle: 3 started, 2 cleared"))
	check(txt.contains("L15 (stage 4): 4, 0, 3, 1, 5, 2, -, 6:40"), "row format")
	check(txt.contains("Not cleared after 3+ tries: L15"), "stuck levels are called out")
	check(txt.contains("Used 2+ hints: L15"))
	check(not txt.contains("L0 "), "the daily bucket is not listed as a level")
	check(txt.length() < 4000, "short enough to paste into a message")


func test_hint_price_rises_per_level_and_resets_when_the_level_is_cleared() -> void:
	var p := _new()
	p.reset_all()
	eq(p.hint_cost(7), 20, "first hint")
	p.note_hint_bought(7)
	eq(p.hint_cost(7), 30, "second")
	p.note_hint_bought(7)
	eq(p.hint_cost(7), 45, "third")
	p.note_hint_bought(7)
	eq(p.hint_cost(7), 60, "fourth")
	p.note_hint_bought(7)
	p.note_hint_bought(7)
	eq(p.hint_cost(7), 60, "the price stops rising at the top step")
	eq(p.hint_cost(8), 20, "another level is unaffected")
	p.save()
	var q := _new()
	q.load_data()
	eq(q.hint_cost(7), 60, "the ladder survives a restart (leaving and re-entering is no loophole)")
	q.complete_level(7, 10, 8)
	eq(q.hint_cost(7), 20, "clearing the level starts the prices over")
	p.free()
	q.free()


func test_bad_hint_run_data_is_ignored() -> void:
	var p := _new()
	p.apply_dict({"version": 1, "hint_runs": {"3": 2, "x": 1, "9999": 4, "5": "many", "6": -3}})
	eq(p.hint_cost(3), 45)
	eq(p.hint_cost(6), 20, "negative clamps to zero")
	eq(p.hint_cost(5), 20, "non-numbers dropped")
	p.free()
