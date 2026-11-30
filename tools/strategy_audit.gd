extends SceneTree
## DEV TOOL: runs the strategy bots on every campaign level and lists levels a simple strategy beats too often.
##   godot --headless --path . --script res://tools/strategy_audit.gd [-- first last rollouts threshold [id,id,...]]
const Bots = preload("res://tools/strategy_bots.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else 11
	var last := int(args[1]) if args.size() > 1 else 100000
	var rollouts := int(args[2]) if args.size() > 2 else 40
	var thr := float(args[3]) if args.size() > 3 else 25.0
	var only := {}
	if args.size() > 4:
		for tok in args[4].split(","):
			only[int(tok)] = true
	var f := FileAccess.open("res://levels/campaign.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	var bad := []
	var n := 0
	for lv in d["levels"]:
		var id := int(lv["id"])
		if id < first or id > last or (not only.is_empty() and not only.has(id)):
			continue
		var rates: Dictionary = Bots.win_rates(BoardState.from_level(lv), rollouts, id)
		var b: float = Bots.best(rates)
		n += 1
		print("L%3d stage %2d par %2d  match %3.0f  min_h %3.0f  look2 %3.0f  best %3.0f%s" % [id, int(lv["stage"]), (lv["solution"] as Array).size(), rates["match"], rates["min_h"], rates["look2"], b, "   <-- LOOPHOLE" if b > thr else ""])
		if b > thr:
			bad.append(id)
	print("audited %d levels, %d beaten by a simple strategy more than %.0f%% of the time: %s" % [n, bad.size(), thr, str(bad)])
	quit()
