class_name PlayReport
extends RefCounted
## Plain-text report of the local play statistics. Nothing is sent anywhere: the player may copy it from Settings
## and share it (for example with the developer when giving feedback).


## data: {version, date, level_count, cleared, stars, coins, highest, stats: {id: {s,w,f,r,u,h,m,t}}, app: {launches, secs, days},
##        stage_of: Callable(id) -> int}
static func build(data: Dictionary) -> String:
	var stats: Dictionary = data.get("stats", {})
	var app: Dictionary = data.get("app", {})
	var out: Array = []
	out.append("TRAYBOUND PLAY REPORT")
	out.append("Version %s | %s" % [data.get("version", "?"), data.get("date", "?")])
	out.append("Launches %d | play time %s | days played %d" % [int(app.get("launches", 0)), _mmss(float(app.get("secs", 0.0))), (app.get("days", []) as Array).size()])
	out.append("Cleared %d/%d | stars %d | coins %d | highest unlocked %d" % [int(data.get("cleared", 0)), int(data.get("level_count", 0)), int(data.get("stars", 0)), int(data.get("coins", 0)), int(data.get("highest", 1))])
	var daily: Dictionary = stats.get(0, {})
	if not daily.is_empty():
		out.append("Daily puzzle: %d started, %d cleared" % [int(daily["s"]), int(daily["w"])])
	var ids: Array = []
	for id in stats:
		if int(id) >= 1 and int(stats[id]["s"]) + int(stats[id]["w"]) + int(stats[id]["f"]) > 0:
			ids.append(int(id))
	ids.sort()
	out.append("")
	out.append("Per level (tries, wins, fails, restarts, undos, hints, best moves, time):")
	var shown := ids.slice(maxi(0, ids.size() - 120))
	if shown.size() < ids.size():
		out.append("(latest 120 of %d levels played)" % ids.size())
	var stage_of: Callable = data.get("stage_of", Callable())
	for id in shown:
		var d: Dictionary = stats[id]
		var stage := int(stage_of.call(id)) if stage_of.is_valid() else 0
		out.append("L%d (stage %d): %d, %d, %d, %d, %d, %d, %s, %s" % [id, stage, d["s"], d["w"], d["f"], d["r"], d["u"], d["h"], str(d["m"]) if int(d["m"]) > 0 else "-", _mmss(float(d["t"]))])
	var stuck: Array = []
	var hinty: Array = []
	var slow: Array = []
	for id in ids:
		var d: Dictionary = stats[id]
		if int(d["s"]) >= 3 and int(d["w"]) == 0:
			stuck.append(id)
		if int(d["h"]) >= 2:
			hinty.append(id)
		slow.append([int(float(d["t"])), id])
	slow.sort_custom(func(a, b): return a[0] > b[0])
	out.append("")
	out.append("Not cleared after 3+ tries: %s" % (_list(stuck) if not stuck.is_empty() else "none"))
	out.append("Used 2+ hints: %s" % (_list(hinty) if not hinty.is_empty() else "none"))
	var top: Array = []
	for i in mini(5, slow.size()):
		top.append("L%d (%s)" % [slow[i][1], _mmss(float(slow[i][0]))])
	out.append("Longest time: %s" % (", ".join(top) if not top.is_empty() else "none"))
	return "\n".join(out)


static func _list(ids: Array) -> String:
	var parts: Array = []
	for id in ids.slice(0, 30):
		parts.append("L%d" % id)
	return ", ".join(parts) + (" ..." if ids.size() > 30 else "")


static func _mmss(secs: float) -> String:
	var t := int(secs)
	if t >= 3600:
		return "%dh%02dm" % [t / 3600, (t % 3600) / 60]
	return "%d:%02d" % [t / 60, t % 60]
