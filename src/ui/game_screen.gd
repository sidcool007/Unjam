class_name GameScreen
extends Control
## Gameplay screen: HUD + BoardView + flows (hint, undo, restart, win, fail).
## Rules live in GameSession/BoardState; this screen only wires input to them.

var main  # Main (screen host)
var level_id := 1
## Levels up to this number show green outlines on legal destinations after a tray is tapped (a teaching aid).
## Later levels and daily puzzles do not: finding the move is the puzzle, and Hint is the paid help.
const MOVE_HELP_MAX_LEVEL := 10
var daily_date := ""  # non-empty = daily puzzle mode (no coins, no campaign progress)
var session: GameSession
var board_view: BoardView

var _try_counted := false  # play statistics: has the current attempt been counted yet
var _restored_terminal := false  # entered with a saved finished board
var _level_label: Label
var _sub_label: Label
var _coins_label: Label
var _moves_chip: Label
var _free_chip: Label
var _undo_btn: IconButton
var _hint_btn: IconButton
var _restart_btn: IconButton
var _toast: Label
var _toast_tween: Tween
var _coach: Label
var _modal_open := 0
var _terminal_handled := false
var _reward_done := false
var _tutorial := false


## Play time for the local play report: counted only while the board is on screen, unpaused and not covered by a dialog.
func _process(delta: float) -> void:
	if _modal_open == 0 and session != null and session.status == GameSession.Status.PLAYING:
		Progress.note_time(0 if is_daily() else level_id, minf(delta, 1.0))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var lv: Dictionary = DailyLibrary.level_for(daily_date) if is_daily() else Levels.get_level(level_id)
	session = GameSession.new(lv)
	_restore_saved_session()
	_build_ui(lv)
	board_view.reduce_motion = bool(Progress.settings["reduce_motion"])
	board_view.show_move_help = (not is_daily()) and level_id <= MOVE_HELP_MAX_LEVEL
	if (not is_daily()) and level_id <= MOVE_HELP_MAX_LEVEL:
		session.undo_grace = 99999  # teaching levels: undo never costs anything
	board_view.setup(session)
	board_view.tray_tapped.connect(_on_tray_tapped)
	board_view.busy_changed.connect(_on_busy_changed)
	Progress.coins_changed.connect(func(_c): _update_hud())
	Progress.settings_changed.connect(func():
		board_view.reduce_motion = bool(Progress.settings["reduce_motion"])
		board_view.redraw_all())
	if not is_daily():
		Progress.set_current_level(level_id)
	_update_hud()
	_tutorial = not is_daily() and level_id == 1 and not Progress.tutorial_done
	_after_enter.call_deferred()


func is_daily() -> bool:
	return daily_date != ""


func _restore_saved_session() -> void:
	if is_daily():
		return  # daily puzzles are not resumed after the app is closed
	var s = Progress.session
	if s is Dictionary and int(s.get("level", -1)) == level_id:
		if not session.restore_from(s):
			Progress.clear_session()


func _after_enter() -> void:
	_try_counted = session.has_progress()  # a restored in-progress board was already counted when it began
	if is_daily() and not session.has_progress():
		Progress.hint_runs.erase(0)
	if session.status != GameSession.Status.PLAYING:
		_restored_terminal = true  # shown again, but its win/fail was already counted
		_check_terminal()  # restored into a finished state: show its dialog
		return
	var stage := int(session.level.get("stage", 1))
	var announce := not is_daily() and stage >= 2 and not Progress.seen_stages.has(stage) and not session.has_progress()
	if announce:
		Progress.mark_stage_seen(stage)
	var intro: String = str(session.level.get("intro", ""))
	var show_intro := intro != "" and not is_daily() and not Progress.seen_intros.has(level_id) and not session.has_progress()
	if show_intro:
		Progress.mark_intro_seen(level_id)
	if announce:
		var sm := _show_stage_card(stage)
		if show_intro:
			sm.closed.connect(func(): _show_intro(intro))
	elif show_intro:
		_show_intro(intro)
	_update_coach()


# ------------------------------------------------------------------ UI

func _build_ui(lv: Dictionary) -> void:
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := ColumnMargin.make(20, 18, 20, 18)
	add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	# top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	vb.add_child(top)
	var pause := IconButton.make("pause", "", Vector2(UI.MIN_TOUCH, UI.MIN_TOUCH))
	pause.pressed.connect(_on_pause)
	top.add_child(pause)
	if not is_daily():
		top.add_child(StageGlyph.make(int(lv.get("stage", 1)), 64.0))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	_level_label = UI.label(tr("Daily puzzle") if is_daily() else tr("Level %d") % level_id, UI.FONT_H1)
	_sub_label = UI.label(daily_date if is_daily() else CampaignText.level_name(lv), UI.FONT_SMALL, UI.INK_SOFT)
	titles.add_child(_level_label)
	titles.add_child(_sub_label)
	top.add_child(titles)
	var coin_chip := PanelContainer.new()
	coin_chip.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 30, UI.TRAY_EDGE, 2))
	coin_chip.custom_minimum_size = Vector2(150, UI.MIN_TOUCH)
	var ch := HBoxContainer.new()
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_theme_constant_override("separation", 8)
	coin_chip.add_child(ch)
	var coin_icon := Control.new()
	coin_icon.custom_minimum_size = Vector2(36, 36)
	coin_icon.draw.connect(func(): Shapes.draw_icon(coin_icon, "coin", Vector2(18, 18), 16, UI.WARN))
	coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ch.add_child(coin_icon)
	_coins_label = UI.label("0", UI.FONT_H2)
	ch.add_child(_coins_label)
	top.add_child(coin_chip)

	# info chips
	var info := HBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 14)
	vb.add_child(info)
	_moves_chip = _chip(info)
	_free_chip = _chip(info)

	# coach text (tutorial)
	_coach = UI.wrap_label("", UI.FONT_BODY, UI.INK)
	_coach.visible = false
	_coach.custom_minimum_size = Vector2(0, 76)
	vb.add_child(_coach)

	board_view = BoardView.new()
	board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(board_view)

	# bottom bar
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 18)
	vb.add_child(bottom)
	_undo_btn = IconButton.make("undo", "Undo")
	_undo_btn.pressed.connect(_on_undo)
	bottom.add_child(_undo_btn)
	_hint_btn = IconButton.make("hint", "Hint")
	_hint_btn.pressed.connect(_on_hint)
	bottom.add_child(_hint_btn)
	_restart_btn = IconButton.make("restart", "Restart")
	_restart_btn.pressed.connect(_on_restart)
	bottom.add_child(_restart_btn)
	bottom.move_child(_restart_btn, 0)  # Restart (destructive) sits away from Hint (costs coins)

	_toast = UI.label("", UI.FONT_BODY, Color.WHITE)
	_toast.add_theme_stylebox_override("normal", UI.box(Color(UI.INK, 0.92), 28))
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.anchor_left = 0.08
	_toast.anchor_right = 0.92
	_toast.anchor_top = 1.0
	_toast.anchor_bottom = 1.0
	_toast.offset_left = 0
	_toast.offset_right = 0
	_toast.offset_top = -262
	_toast.offset_bottom = -186
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_toast.z_index = 20
	add_child(_toast)


func _chip(parent: Control) -> Label:
	var l := UI.label("", UI.FONT_BODY, UI.INK)
	l.add_theme_stylebox_override("normal", _chip_style(UI.PANEL))
	l.custom_minimum_size = Vector2(250, 56)
	parent.add_child(l)
	return l


func _chip_style(fill: Color) -> StyleBoxFlat:
	var sb := UI.box(fill, 28, UI.TRAY_EDGE, 2)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	return sb


func _update_hud() -> void:
	if session == null or _coins_label == null:
		return
	var b := session.board
	_coins_label.text = str(Progress.coins)
	if b.max_moves > 0:
		var left := b.moves_left()
		_moves_chip.text = tr("Moves left: %d") % left
		_moves_chip.add_theme_stylebox_override("normal", _chip_style(Color("ffd9d3") if left <= 3 else UI.PANEL))
	else:
		_moves_chip.text = tr("Moves: %d") % b.moves
		_moves_chip.add_theme_stylebox_override("normal", _chip_style(UI.PANEL))
	var free := b.free_slots()
	_free_chip.text = tr("Last slot!") if free == 1 else tr("Free slots: %d") % free
	_free_chip.add_theme_stylebox_override("normal", _chip_style(Color("ffe9a8") if free <= 1 else UI.PANEL))
	var playing := session.status == GameSession.Status.PLAYING
	var idle := playing and not board_view.busy and _modal_open == 0
	_undo_btn.disabled = not (session.can_undo() and not board_view.busy)
	_hint_btn.disabled = not idle
	_restart_btn.disabled = board_view.busy
	_hint_btn.refresh(tr("free") if ((not is_daily()) and Progress.has_free_hint(level_id)) else "%d" % Progress.hint_cost(_hint_id()))
	_undo_btn.queue_redraw()
	_restart_btn.queue_redraw()


func _show_toast(text: String) -> void:
	if text == "":
		return
	_toast.text = text
	if _toast_tween != null:
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(clampf(1.2 + text.length() * 0.05, 1.9, 4.5))  # long reasons stay readable
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.3)


# ------------------------------------------------------------------ input / moves

func _on_tray_tapped(i: int) -> void:
	if board_view.busy or _modal_open > 0 or session.status != GameSession.Status.PLAYING:
		return
	board_view.clear_hint()
	var sel := board_view.selected_tray
	if sel < 0:
		var pick := session.board.check_pick(i)
		if pick == BoardState.Reason.OK:
			Audio.play("select")
			board_view.select(i)
		else:
			Audio.play("invalid")
			board_view.shake(i)
			_show_toast(CampaignText.reason_text(pick))
		_update_coach()
		return
	if sel == i:
		Audio.play("tap")
		board_view.deselect()
		_update_coach()
		return
	var res := session.try_move(sel, i)
	if res["ok"]:
		Audio.play("clear" if res["cleared"] else "move")
		board_view.animate_move(res)
		_after_move()
	else:
		Audio.play("invalid")
		board_view.shake(i)
		_show_toast(CampaignText.reason_text(res["reason"]))


func _after_move() -> void:
	if not _try_counted and session.board.moves >= 1:
		_try_counted = true  # a "try" starts with the first move on a fresh board (not when a level is merely opened)
		Progress.note_start(0 if is_daily() else level_id)
	_update_hud()
	if session.status == GameSession.Status.PLAYING and not is_daily():
		Progress.save_session(session.to_dict())
	_update_coach()


func _on_busy_changed(is_busy: bool) -> void:
	_update_hud()
	if not is_busy:
		_check_terminal()
		_update_coach()


func _check_terminal() -> void:
	if _terminal_handled or board_view.busy:
		return
	if session.status == GameSession.Status.WON:
		_terminal_handled = true
		_handle_win.call_deferred()
	elif session.status == GameSession.Status.FAILED:
		_terminal_handled = true
		_handle_fail.call_deferred()


func _handle_win() -> void:
	if _reward_done:
		return
	_reward_done = true
	if not _restored_terminal:
		Progress.note_win(0 if is_daily() else level_id, session.board.moves)
	var par := DailyLibrary.par_of(session.level) if is_daily() else Levels.par(level_id)
	var res: Dictionary
	if is_daily():
		res = Progress.complete_daily(daily_date, session.effort(), par)
		res["coins_awarded"] = 0
	else:
		res = Progress.complete_level(level_id, session.effort(), par)
		if res["first_time"] and Progress.stage_complete(level_id):
			Progress.add_coins(Progress.STAGE_BONUS)
			res["stage_bonus"] = Progress.STAGE_BONUS
	if _tutorial:
		Progress.set_tutorial_done()
	Audio.play("win")
	_update_hud()
	_coach.visible = false
	var m := Modal.make(tr("Daily puzzle complete!") if is_daily() else tr("Level %d clear!") % level_id, false)
	var stars := Control.new()
	stars.custom_minimum_size = Vector2(0, 110)
	var st: int = res["stars"]
	var reduce := bool(Progress.settings["reduce_motion"])
	var star_t := [0.0 if not reduce else 1.0, 0.0 if not reduce else 1.0, 0.0 if not reduce else 1.0]
	stars.draw.connect(func():
		for k in 3:
			var centre := Vector2(stars.size.x / 2.0 + (k - 1) * 120.0, 58.0 - (14.0 if k == 1 else 0.0))
			var base_r := 52.0 if k == 1 else 44.0
			if k < st:
				if star_t[k] > 0.0:
					Shapes.draw_icon(stars, "star", centre, base_r * star_t[k], UI.WARN)
			else:
				Shapes.draw_icon(stars, "star_off", centre, base_r, UI.WARN))
	m.add_content(stars)
	if not reduce:
		for k in st:
			var kk := k
			stars.create_tween().tween_method(func(v: float):
				star_t[kk] = v
				stars.queue_redraw(), 0.0, 1.0, 0.28).set_delay(0.15 + 0.2 * k).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	m.add_text(tr("Solved in %d moves (par %d)") % [session.board.moves, par], UI.INK_SOFT, UI.FONT_BODY)
	if int(res.get("stage_bonus", 0)) > 0:
		m.add_text(tr("Stage complete! +%d bonus coins") % int(res["stage_bonus"]), UI.GOOD_DARK, UI.FONT_BODY)
	if session.extra_for_undos() > 0:
		m.add_text(tr("%d extra undos added to your star count.") % session.extra_for_undos(), UI.INK_SOFT, UI.FONT_SMALL)
	if res["coins_awarded"] > 0:
		var n: int = res["coins_awarded"]
		var coin_lbl := UI.label(tr("+%d coins") % (n if reduce else 0), UI.FONT_H2)
		m.add_content(coin_lbl)
		if not reduce:
			coin_lbl.create_tween().tween_method(func(v: float): coin_lbl.text = tr("+%d coins") % int(round(v)), 0.0, float(n), 0.55).set_delay(0.3)
		Audio.play("coin")
	elif is_daily():
		m.add_text(tr("Streak: %d days") % int(res["streak"]), UI.INK, UI.FONT_BODY)
		m.add_text("Come back tomorrow for a new puzzle.", UI.INK_SOFT, UI.FONT_SMALL)
	else:
		m.add_text("Replay: no new coins", UI.INK_SOFT, UI.FONT_SMALL)
	var has_next := (not is_daily()) and level_id < Levels.count()
	if is_daily():
		var share_text := daily_share_text(int(res["stars"]), session.board.moves, par, int(res.get("streak", 0)))
		m.add_button("Back to menu", "primary", func(): main.open_menu())
		m.add_button("Copy result", "secondary", func():
			DisplayServer.clipboard_set(share_text)
			_show_toast("Result copied"), false)
		m.add_button("Play again", "secondary", func(): main.open_daily(true))
	elif has_next:
		m.add_button("Next level", "primary", func(): main.open_game(level_id + 1))
	else:
		m.add_text("You finished every level. Thanks for playing!", UI.INK, UI.FONT_BODY)
	if not is_daily():
		m.add_button("Play again", "secondary", func(): main.open_game(level_id, true))
		m.add_button("Level select", "ghost", func(): main.open_levels())
	_open_modal(m)


## One line a player can paste into a chat. No permission needed (plain clipboard).
func daily_share_text(stars: int, moves: int, par: int, streak: int) -> String:
	var star_str := ""
	for i in 3:
		star_str += "\u2605" if i < stars else "\u2606"
	return "Traybound daily %s %s | %d moves (par %d) | streak %d" % [daily_date, star_str, moves, par, streak]


func _handle_fail() -> void:
	Audio.play("fail")
	if not _restored_terminal:
		Progress.note_fail(0 if is_daily() else level_id)
	if not is_daily():
		Progress.note_struggle(level_id)
	var out_of_moves := session.board.max_moves > 0 and session.board.moves >= session.board.max_moves
	var m := Modal.make("Out of moves" if out_of_moves else "No moves left", false)
	m.add_text("Every slot is blocked or the move limit is reached. Undo to try a different plan." if not out_of_moves else "You ran out of moves. Undo to try a different plan, or restart the level.", UI.INK_SOFT)
	if session.can_undo():
		m.add_button("Undo last move", "primary", func(): _do_undo())
	m.add_button("Restart level", "secondary", func(): _do_restart())
	m.add_button("Back to menu" if is_daily() else "Level select", "ghost", func(): main.open_menu() if is_daily() else main.open_levels())
	_open_modal(m)


func _open_modal(m: Modal) -> void:
	_modal_open += 1
	add_child(m)
	_update_hud()
	m.closed.connect(func():
		_modal_open = maxi(0, _modal_open - 1)
		_update_hud()
		_update_coach())


# ------------------------------------------------------------------ buttons

func _on_undo() -> void:
	if board_view.busy or _modal_open > 0:
		return
	_do_undo()


func _do_undo() -> void:
	if board_view.busy:
		return
	if session.undo():
		Progress.note_undo(0 if is_daily() else level_id)
		Audio.play("undo")
		_terminal_handled = false
		board_view.clear_hint()
		board_view.rebuild(true)
		if not is_daily():
			Progress.save_session(session.to_dict())
		_update_hud()
		_update_coach()


func _on_restart() -> void:
	if board_view.busy or _modal_open > 0:
		return
	if session.has_progress():
		var m := Modal.make("Restart level?")
		m.add_text("Your progress in this level will be lost.", UI.INK_SOFT)
		m.add_button("Restart", "danger", func(): _do_restart())
		m.add_button("Keep playing", "secondary")
		_open_modal(m)
	else:
		_do_restart()


func _do_restart() -> void:
	_try_counted = false
	if session.has_progress() and session.status == GameSession.Status.PLAYING:
		Progress.note_restart(0 if is_daily() else level_id)
	if (not is_daily()) and session.has_progress() and session.status == GameSession.Status.PLAYING:
		Progress.note_struggle(level_id)  # restarting a level you were in the middle of counts as trouble
	session.restart()
	_terminal_handled = false
	board_view.clear_hint()
	board_view.rebuild(true)
	if not is_daily():
		Progress.clear_session()
	_update_hud()
	_update_coach()


func _on_hint() -> void:
	if board_view.busy or _modal_open > 0 or session.status != GameSession.Status.PLAYING:
		return
	var hint := HintService.get_hint(session)
	if hint["kind"] != HintService.Kind.MOVE:
		var m4 := Modal.make("No hint right now")
		m4.add_text(tr(str(hint["message"])), UI.INK_SOFT)
		m4.add_button("OK", "primary")
		_open_modal(m4)
		return
	var hid := _hint_id()
	var free := (not is_daily()) and Progress.has_free_hint(level_id)
	var cost := Progress.hint_cost(hid)
	var rewind := int(hint.get("rewind", 0))
	if not free and not Progress.can_afford(cost):
		var m := Modal.make("Not enough coins")
		m.add_text(tr("A hint costs %d coins and you have %d. Complete levels to earn more.") % [cost, Progress.coins], UI.INK_SOFT)
		m.add_button("OK", "primary")
		_open_modal(m)
		return
	var md := Modal.make("Free hint" if free else "Need a hint?")
	if rewind != 0:
		md.add_text(tr("This position can't be finished."), UI.INK)
		if rewind > 1:
			md.add_text(tr("The hint goes back %d moves first (free, not counted against your stars), then shows the next move.") % rewind, UI.INK_SOFT)
		elif rewind == 1:
			md.add_text(tr("The hint goes back 1 move first (free, not counted against your stars), then shows the next move."), UI.INK_SOFT)
		else:
			md.add_text(tr("The hint restarts the level first (free, not counted against your stars), then shows the next move."), UI.INK_SOFT)
	elif free:
		md.add_text("Tricky one! This hint is on us.", UI.INK_SOFT)
	if not free:
		md.add_text(tr("Show a good next move for %d coins? You have %d.") % [cost, Progress.coins], UI.INK_SOFT)
		if int(Progress.hint_runs.get(hid, 0)) > 0:
			md.add_text(tr("Each hint on the same level costs more. The price starts over when you clear the level."), UI.INK_SOFT)
		md.add_button((tr("Go back and show hint (%d)") if rewind != 0 else tr("Show hint (%d)")) % cost, "primary", func(): _confirm_hint(hint, false))
	else:
		md.add_button("Go back and show free hint" if rewind != 0 else "Show free hint", "primary", func(): _confirm_hint(hint, true))
	md.add_button("Not now", "secondary")
	_open_modal(md)


func _hint_id() -> int:
	return 0 if is_daily() else level_id


## Goes back first when the hint says so (free, not an "undo" for the star count), then shows the move.
func _confirm_hint(hint: Dictionary, free: bool) -> void:
	var rewind := int(hint.get("rewind", 0))
	if rewind != 0:
		if rewind < 0:
			session.restart()
			_try_counted = false
			if not is_daily():
				Progress.clear_session()
		elif not session.rewind(rewind):
			_show_toast("That hint is no longer valid. You weren't charged.")
			return
		_terminal_handled = false
		board_view.clear_hint()
		board_view.rebuild(true)
		if rewind > 0 and not is_daily():
			Progress.save_session(session.to_dict())
		_update_hud()
	_apply_hint(hint, free)


func _apply_hint(hint: Dictionary, free: bool = false) -> void:
	# Re-validate with the real rules and charge only for a legal move.
	if session.board.check_move(hint["from"], hint["to"]) != BoardState.Reason.OK:
		_show_toast("That hint is no longer valid. You weren't charged.")
		return
	if free:
		if is_daily() or not Progress.has_free_hint(level_id):
			return
		Progress.consume_free_hint(level_id)
	elif not Progress.spend_coins(Progress.hint_cost(_hint_id())):
		_show_toast("Not enough coins.")
		return
	else:
		Progress.note_hint_bought(_hint_id())
	Progress.note_hint(_hint_id())
	Audio.play("coin")
	board_view.show_hint(hint["from"], hint["to"])
	_update_hud()


## Android back button during play: open the pause menu (never loses progress).
func request_exit() -> void:
	_on_pause()


func _on_pause() -> void:
	if board_view.busy or _modal_open > 0:
		return
	var m := Modal.make("Paused")
	m.add_content(SettingsPanel.make())
	m.add_button("Resume", "primary")
	m.add_button("How to play", "secondary", func(): _show_rules())
	m.add_button("Back to menu" if is_daily() else "Level select", "ghost", func(): main.open_menu() if is_daily() else main.open_levels())
	_open_modal(m)


func _show_rules() -> void:
	var m := Modal.make("How to play")
	m.add_text(CampaignText.RULES_TEXT, UI.INK, UI.FONT_SMALL + 2)
	m.add_button("Got it", "primary")
	_open_modal(m)


func _show_stage_card(stage: int) -> Modal:
	var m := Modal.make("", false)
	m.add_content(StageBanner.make(stage))
	m.add_button("Let's go", "primary")
	_open_modal(m)
	return m


func _show_intro(key: String) -> void:
	if not CampaignText.INTROS.has(key):
		return
	var data: Array = CampaignText.INTROS[key]
	var m := Modal.make(data[0], false)
	m.add_text(data[1], UI.INK)
	m.add_button("Let's go", "primary")
	_open_modal(m)


# ------------------------------------------------------------------ tutorial coach

func _update_coach() -> void:
	if not _tutorial or Progress.tutorial_done or session.status != GameSession.Status.PLAYING:
		_coach.visible = false
		return
	if board_view.busy or _modal_open > 0:
		return
	var hint := HintService.get_hint(session)
	if hint["kind"] != HintService.Kind.MOVE:
		_coach.visible = false
		return
	_coach.visible = true
	if board_view.selected_tray < 0:
		_coach.text = "Tap the glowing tray to lift its top shape."
		board_view.show_hint(hint["from"], -1)
	elif board_view.selected_tray == hint["from"]:
		_coach.text = "Now tap the highlighted tray to drop it there."
		board_view.show_hint(-1, hint["to"])
	else:
		_coach.text = "Tap the lifted tray again to put it back, then try the glowing one."
