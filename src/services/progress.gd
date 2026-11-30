extends Node
## Autoload "Progress": persistent progress, coin economy, settings, and the
## saved in-progress session. Save format is documented in docs/SAVE_FORMAT.md.

signal coins_changed(balance: int)
signal progress_changed
signal settings_changed

const SAVE_VERSION := 1
const STARTING_COINS := 50
## Hint prices rise with every hint bought on the same level (reset when that level is cleared). The free hint is not counted.
const HINT_LADDER := [20, 30, 45, 60]
const HINT_COST := 20  # the first hint on a level
const REWARD_BASE := 5
const REWARD_PER_STAR := 2
const MAX_COINS := 1000000
## Paid once, the first time every level of a stage has been cleared.
const STAGE_BONUS := 25

var save_path := "user://traybound_save.json"
var level_count := 40  # set from the campaign by Main

var coins := STARTING_COINS
var highest_unlocked := 1
var current_level := 1
var completed := {}  # level id (int) -> best stars (1..3)
var tutorial_done := false
var seen_intros := {}  # level id (int) -> true
var seen_stages := {}  # stage id (int) -> true (stage announcement shown)
var settings := {"sound": true, "music": true, "reduce_motion": false, "colorblind": false}
const STAT_MAX := 1000000
## Trouble counter per campaign level (fails + restarts with progress). At FREE_HINT_AFTER the next hint on that level is free.
const FREE_HINT_AFTER := 3
var struggle := {}  # level id (int) -> count
var daily_last := ""  # date key of the last completed daily puzzle
var daily_streak := 0
var daily_best := 0
var daily_stars := 0  # stars earned on daily_last
var language := "auto"  # auto | en | hi
var session: Variant = null  # saved in-progress session dict or null
## Local play statistics (never sent anywhere; the player can copy a text report from Settings). Key 0 = daily puzzle.
## Per level: [starts, wins, fails, restarts, undos, hints, best_moves, seconds]
var hint_runs := {}  # level id (0 = daily) -> hints bought since that level was last cleared
var stats := {}
var app_stats := {"launches": 0, "secs": 0.0, "days": []}
var load_status := "new"  # new | ok | recovered_backup | reset_corrupt

var _dirty := false


func _ready() -> void:
	load_data()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		flush()


# ------------------------------------------------------------------ economy

## Stars from moves used vs. par (length of the validated solution).
static func stars_for(moves: int, par: int) -> int:
	if moves <= ceili(par * 1.25):
		return 3
	if moves <= ceili(par * 1.75):
		return 2
	return 1


## Record a level completion. Rewards coins ONLY the first time a level is
## completed (replays update best stars but never pay). Idempotent per level.
## Returns {first_time, coins_awarded, stars, new_best, unlocked_next}.
func complete_level(id: int, moves: int, par: int) -> Dictionary:
	var stars := stars_for(moves, par)
	var first := not completed.has(id)
	var res := {"first_time": first, "coins_awarded": 0, "stars": stars,
		"new_best": false, "unlocked_next": false}
	if id < 1 or id > level_count:
		return res
	if first:
		completed[id] = stars
		res["coins_awarded"] = REWARD_BASE + REWARD_PER_STAR * stars
		coins = mini(coins + int(res["coins_awarded"]), MAX_COINS)
		res["new_best"] = true
	elif stars > int(completed[id]):
		completed[id] = stars
		res["new_best"] = true
	if id + 1 <= level_count and highest_unlocked < id + 1:
		highest_unlocked = id + 1
		res["unlocked_next"] = true
	session = null
	hint_runs.erase(id)  # a cleared level starts its hint prices over
	current_level = mini(id + 1, level_count)
	save()
	coins_changed.emit(coins)
	progress_changed.emit()
	return res


## Records a finished daily puzzle. No coins, no unlocks. Returns {first_today, streak, stars}.
func complete_daily(date_key: String, moves: int, par: int) -> Dictionary:
	var stars := stars_for(moves, par)
	var day := DailyLibrary.day_number(date_key)
	if day < 0:
		return {"first_today": false, "streak": daily_streak, "stars": stars}
	var first := date_key != daily_last
	if first:
		var last_day := DailyLibrary.day_number(daily_last) if daily_last != "" else -99
		daily_streak = daily_streak + 1 if last_day == day - 1 else 1
		daily_best = maxi(daily_best, daily_streak)
		daily_last = date_key
		daily_stars = stars
	else:
		daily_stars = maxi(daily_stars, stars)
	hint_runs.erase(0)
	save()
	progress_changed.emit()
	return {"first_today": first, "streak": daily_streak, "stars": daily_stars}


func daily_done_today() -> bool:
	return daily_last == DailyLibrary.today_key()


## Streak as it should be shown now: a streak whose last day is older than yesterday has lapsed.
func daily_streak_now() -> int:
	if daily_last == "":
		return 0
	var gap := DailyLibrary.day_number(DailyLibrary.today_key()) - DailyLibrary.day_number(daily_last)
	return daily_streak if gap <= 1 else 0


## True when every campaign level of the stage that `id` belongs to has been cleared.
func stage_complete(id: int) -> bool:
	if not Levels.has_level(id):
		return false
	var st := int(Levels.get_level(id)["stage"])
	for l in Levels.levels:
		if int(l["stage"]) == st and not completed.has(int(l["id"])):
			return false
	return true


func can_afford(amount: int) -> bool:
	return amount > 0 and coins >= amount


## Spends coins; false (and no change) if the balance is insufficient.
func spend_coins(amount: int) -> bool:
	if not can_afford(amount):
		return false
	coins -= amount
	save()
	coins_changed.emit(coins)
	return true


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins = mini(coins + amount, MAX_COINS)
	save()
	coins_changed.emit(coins)


# ------------------------------------------------------------------ progress

func is_unlocked(id: int) -> bool:
	return id >= 1 and id <= highest_unlocked and id <= level_count


func is_completed(id: int) -> bool:
	return completed.has(id)


func stars_of(id: int) -> int:
	return int(completed.get(id, 0))


func total_stars() -> int:
	var n := 0
	for k in completed:
		n += int(completed[k])
	return n


## The level the Play/Continue button should open.
func continue_level() -> int:
	return clampi(current_level, 1, mini(highest_unlocked, level_count))


func set_current_level(id: int) -> void:
	if is_unlocked(id):
		current_level = id
		_dirty = true


## Price of the next hint on this level (0 = the daily puzzle).
func hint_cost(id: int) -> int:
	return HINT_LADDER[mini(int(hint_runs.get(id, 0)), HINT_LADDER.size() - 1)]


func note_hint_bought(id: int) -> void:
	hint_runs[id] = mini(int(hint_runs.get(id, 0)) + 1, 99)
	_dirty = true


func _st(id: int) -> Dictionary:
	if not stats.has(id):
		stats[id] = {"s": 0, "w": 0, "f": 0, "r": 0, "u": 0, "h": 0, "m": 0, "t": 0.0}
	return stats[id]


func _bump(id: int, key: String) -> void:
	var d := _st(id)
	d[key] = mini(int(d[key]) + 1, STAT_MAX)
	_dirty = true


func note_start(id: int) -> void:
	_bump(id, "s")


func note_win(id: int, moves: int) -> void:
	_bump(id, "w")
	var d := _st(id)
	if int(d["m"]) == 0 or moves < int(d["m"]):
		d["m"] = clampi(moves, 1, 9999)


func note_fail(id: int) -> void:
	_bump(id, "f")


func note_restart(id: int) -> void:
	_bump(id, "r")


func note_undo(id: int) -> void:
	_bump(id, "u")


func note_hint(id: int) -> void:
	_bump(id, "h")


## Time actually spent playing (called every frame by the game screen while it is in front and unpaused).
func note_time(id: int, secs: float) -> void:
	_st(id)["t"] = float(_st(id)["t"]) + secs
	app_stats["secs"] = float(app_stats["secs"]) + secs
	_dirty = true


func note_launch() -> void:
	app_stats["launches"] = mini(int(app_stats["launches"]) + 1, STAT_MAX)
	var today := Time.get_date_string_from_system()
	var days: Array = app_stats["days"]
	if days.is_empty() or days[-1] != today:
		days.append(today)
		if days.size() > 120:
			days.pop_front()
	_dirty = true


func mark_stage_seen(stage: int) -> void:
	seen_stages[stage] = true
	_dirty = true


func mark_intro_seen(id: int) -> void:
	seen_intros[id] = true
	_dirty = true


func set_tutorial_done() -> void:
	tutorial_done = true
	save()


func set_setting(key: String, value: bool) -> void:
	if settings.has(key):
		settings[key] = value
		_sync_ui_flags()
		save()
		settings_changed.emit()


## Mirrors display settings into the static UI tokens (palette choice).
func _sync_ui_flags() -> void:
	UI.colorblind = bool(settings.get("colorblind", false))
	I18n.apply(language)


func note_struggle(id: int) -> void:
	if id < 1 or id > level_count:
		return
	struggle[id] = mini(int(struggle.get(id, 0)) + 1, 99)
	save()


func has_free_hint(id: int) -> bool:
	return int(struggle.get(id, 0)) >= FREE_HINT_AFTER


func consume_free_hint(id: int) -> void:
	struggle.erase(id)
	save()


func set_language(lang: String) -> void:
	if lang in I18n.LANGUAGES:
		language = lang
		_sync_ui_flags()
		save()
		settings_changed.emit()


func save_session(d: Variant) -> void:
	session = d
	save()


func clear_session() -> void:
	if session != null:
		session = null
		save()


func reset_all() -> void:
	_set_defaults()
	save()
	coins_changed.emit(coins)
	progress_changed.emit()
	settings_changed.emit()


# ------------------------------------------------------------------ persistence

func _set_defaults() -> void:
	coins = STARTING_COINS
	highest_unlocked = 1
	current_level = 1
	completed = {}
	tutorial_done = false
	seen_intros = {}
	seen_stages = {}
	stats = {}
	hint_runs = {}
	app_stats = {"launches": 0, "secs": 0.0, "days": []}
	settings = {"sound": true, "music": true, "reduce_motion": false, "colorblind": false}
	language = "auto"
	daily_last = ""
	daily_streak = 0
	daily_best = 0
	daily_stars = 0
	struggle = {}
	session = null
	_sync_ui_flags()


func _struggle_for_save() -> Dictionary:
	var out := {}
	for k in struggle:
		out[str(k)] = struggle[k]
	return out


func _hint_runs_for_save() -> Dictionary:
	var out := {}
	for k in hint_runs:
		out[str(k)] = int(hint_runs[k])
	return out


func _stats_for_save() -> Dictionary:
	var out := {}
	for id in stats:
		var d: Dictionary = stats[id]
		out[str(id)] = [int(d["s"]), int(d["w"]), int(d["f"]), int(d["r"]), int(d["u"]), int(d["h"]), int(d["m"]), snappedf(float(d["t"]), 0.1)]
	return out


func _apply_stats(raw: Variant, app: Variant) -> void:
	stats = {}
	app_stats = {"launches": 0, "secs": 0.0, "days": []}
	if raw is Dictionary:
		for k in raw:
			var ks := str(k)
			var arr = raw[k]
			if not ks.is_valid_int() or not (arr is Array) or (arr as Array).size() != 8:
				continue
			var id := int(ks)
			if id < 0 or id > level_count:
				continue
			var ok := true
			for v in arr:
				if not (v is float or v is int):
					ok = false
			if not ok:
				continue
			stats[id] = {"s": clampi(int(arr[0]), 0, STAT_MAX), "w": clampi(int(arr[1]), 0, STAT_MAX), "f": clampi(int(arr[2]), 0, STAT_MAX),
				"r": clampi(int(arr[3]), 0, STAT_MAX), "u": clampi(int(arr[4]), 0, STAT_MAX), "h": clampi(int(arr[5]), 0, STAT_MAX),
				"m": clampi(int(arr[6]), 0, 9999), "t": clampf(float(arr[7]), 0.0, float(STAT_MAX * 10))}
	if app is Dictionary:
		var l = app.get("launches")
		if l is float or l is int:
			app_stats["launches"] = clampi(int(l), 0, STAT_MAX)
		var sc = app.get("secs")
		if sc is float or sc is int:
			app_stats["secs"] = clampf(float(sc), 0.0, float(STAT_MAX * 10))
		var dy = app.get("days")
		if dy is Array:
			var days: Array = []
			for x in dy:
				if x is String and (x as String).length() == 10:
					days.append(x)
			app_stats["days"] = days.slice(maxi(0, days.size() - 120))


func to_dict() -> Dictionary:
	var comp := {}
	for k in completed:
		comp[str(k)] = completed[k]
	var intros := []
	for k in seen_intros:
		intros.append(int(k))
	return {
		"version": SAVE_VERSION,
		"coins": coins,
		"highest_unlocked": highest_unlocked,
		"current_level": current_level,
		"completed": comp,
		"tutorial_done": tutorial_done,
		"seen_intros": intros,
		"seen_stages": seen_stages.keys(),
		"settings": settings.duplicate(),
		"language": language,
		"struggle": _struggle_for_save(),
		"daily": {"last": daily_last, "streak": daily_streak, "best": daily_best, "stars": daily_stars},
		"hint_runs": _hint_runs_for_save(),
		"stats": _stats_for_save(),
		"app": {"launches": int(app_stats["launches"]), "secs": snappedf(float(app_stats["secs"]), 0.1), "days": (app_stats["days"] as Array).duplicate()},
		"session": session,
	}


## Validates & applies untrusted data. Returns false (state unchanged) if it
## is structurally unusable. Individual bad fields fall back to defaults.
func apply_dict(d: Variant) -> bool:
	if not (d is Dictionary):
		return false
	if not (d.get("version") is float or d.get("version") is int):
		return false
	var ver := int(d["version"])
	if ver < 1 or ver > SAVE_VERSION:
		return false  # unknown/future format: never guess
	_set_defaults()
	var c = d.get("coins")
	if c is float or c is int:
		coins = clampi(int(c), 0, MAX_COINS)
	var comp = d.get("completed")
	if comp is Dictionary:
		for k in comp:
			var id := int(str(k)) if str(k).is_valid_int() else -1
			var st = comp[k]
			if id >= 1 and id <= level_count and (st is float or st is int):
				completed[id] = clampi(int(st), 1, 3)
	var hu = d.get("highest_unlocked")
	if hu is float or hu is int:
		highest_unlocked = clampi(int(hu), 1, level_count)
	for id in completed:  # completed levels imply their successor is unlocked
		highest_unlocked = maxi(highest_unlocked, mini(int(id) + 1, level_count))
	var cl = d.get("current_level")
	if cl is float or cl is int:
		current_level = clampi(int(cl), 1, highest_unlocked)
	tutorial_done = d.get("tutorial_done") is bool and d["tutorial_done"]
	var si = d.get("seen_intros")
	if si is Array:
		for x in si:
			if x is float or x is int:
				seen_intros[int(x)] = true
	var ss = d.get("seen_stages")
	if ss is Array:
		for x in ss:
			if (x is float or x is int) and int(x) >= 1 and int(x) <= 99:
				seen_stages[int(x)] = true
	var hr = d.get("hint_runs")
	if hr is Dictionary:
		for k in hr:
			var ks := str(k)
			if ks.is_valid_int() and (hr[k] is float or hr[k] is int) and int(ks) >= 0 and int(ks) <= level_count:
				hint_runs[int(ks)] = clampi(int(hr[k]), 0, 99)
	_apply_stats(d.get("stats"), d.get("app"))
	var st = d.get("settings")
	if st is Dictionary:
		for k in settings.keys():
			if st.get(k) is bool:
				settings[k] = st[k]
	language = str(d["language"]) if d.get("language") is String and d["language"] in I18n.LANGUAGES else "auto"
	struggle = {}
	var sg = d.get("struggle")
	if sg is Dictionary:
		for k in sg:
			var kid := int(str(k)) if str(k).is_valid_int() else -1
			if kid >= 1 and kid <= level_count and (sg[k] is float or sg[k] is int):
				struggle[kid] = clampi(int(sg[k]), 1, 99)
	var dd = d.get("daily")
	if dd is Dictionary and dd.get("last") is String and DailyLibrary.day_number(dd["last"]) >= 0 \
			and (dd.get("streak") is float or dd.get("streak") is int) and (dd.get("best") is float or dd.get("best") is int):
		daily_last = dd["last"]
		daily_streak = clampi(int(dd["streak"]), 0, 100000)
		daily_best = clampi(int(dd["best"]), daily_streak, 100000)
		daily_stars = clampi(int(dd.get("stars", 0)), 0, 3) if (dd.get("stars") is float or dd.get("stars") is int) else 0
	_sync_ui_flags()
	if d.get("session") is Dictionary:
		session = d["session"]  # structurally verified by GameSession.restore_from
	return true


func save() -> bool:
	_dirty = false
	var text := JSON.stringify(to_dict())
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Progress: cannot write save (%d)" % FileAccess.get_open_error())
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(save_path):
		DirAccess.copy_absolute(save_path, save_path + ".bak")
	return DirAccess.rename_absolute(tmp, save_path) == OK


func flush() -> void:
	if _dirty:
		save()


func load_data() -> void:
	for candidate in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var f := FileAccess.open(candidate, FileAccess.READ)
		if f == null:
			continue
		var json := JSON.new()
		var parsed = json.data if json.parse(f.get_as_text()) == OK else null
		if apply_dict(parsed):
			load_status = "ok" if candidate == save_path else "recovered_backup"
			return
	_set_defaults()
	load_status = "reset_corrupt" if FileAccess.file_exists(save_path) else "new"
