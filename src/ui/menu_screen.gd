class_name MenuScreen
extends Control

var main


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := ColumnMargin.make(40, 24, 40, 24)
	add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	margin.add_child(vb)

	# top row: coins
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(top)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 30, UI.TRAY_EDGE, 2))
	chip.custom_minimum_size = Vector2(150, 72)
	var ch := HBoxContainer.new()
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_theme_constant_override("separation", 8)
	chip.add_child(ch)
	var ci := Control.new()
	ci.custom_minimum_size = Vector2(36, 36)
	ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ci.draw.connect(func(): Shapes.draw_icon(ci, "coin", Vector2(18, 18), 16, UI.WARN))
	ch.add_child(ci)
	ch.add_child(UI.label(str(Progress.coins), UI.FONT_H2))
	top.add_child(chip)

	vb.add_child(_spacer(1.0))  # on tall phones the block sits a little above centre
	var logo := Logo.new()
	logo.custom_minimum_size = Vector2(0, 470)
	logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(logo)

	# progress indicator
	var total := Levels.count()
	var done := Progress.completed.size()
	var prog := VBoxContainer.new()
	prog.add_theme_constant_override("separation", 8)
	vb.add_child(prog)
	prog.add_child(UI.label(tr("%d / %d levels cleared   ·   %d stars") % [done, total, Progress.total_stars()], UI.FONT_SMALL + 2, UI.INK_SOFT))
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 18)
	bar.draw.connect(func():
		bar.draw_style_box(UI.box(UI.TRAY, 9), Rect2(Vector2.ZERO, bar.size))
		var frac := float(done) / maxf(1.0, float(total))
		if frac > 0.0:
			bar.draw_style_box(UI.box(UI.ACCENT, 9), Rect2(Vector2.ZERO, Vector2(maxf(18.0, bar.size.x * frac), bar.size.y))))
	prog.add_child(bar)

	var started := Progress.completed.size() > 0 or Progress.session != null or Progress.current_level > 1
	var cont := Progress.continue_level()
	var play := UI.button((tr("Continue · Level %d") % cont) if started else "Play", "primary", UI.FONT_H1)
	play.custom_minimum_size = Vector2(0, 112)
	play.pressed.connect(func():
		Audio.play("tap")
		main.open_game(cont))
	vb.add_child(play)
	if DailyLibrary.available():
		var streak := Progress.daily_streak_now()
		var dtxt := tr("Daily puzzle")
		if Progress.daily_done_today():
			dtxt = tr("Daily puzzle · done today")
		elif streak > 0:
			dtxt = tr("Daily puzzle · %d-day streak") % streak
		var daily := UI.button(dtxt, "secondary")
		daily.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		daily.pressed.connect(func():
			Audio.play("tap")
			main.open_daily())
		vb.add_child(daily)
	var levels := UI.button("Levels", "secondary")
	levels.pressed.connect(func():
		Audio.play("tap")
		main.open_levels())
	vb.add_child(levels)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	var settings := UI.button("Settings", "ghost", UI.FONT_BODY)
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(_open_settings)
	row.add_child(settings)
	var about := UI.button("Privacy & credits", "ghost", UI.FONT_BODY)
	about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	about.pressed.connect(func():
		Audio.play("tap")
		main.open_credits())
	row.add_child(about)

	vb.add_child(_spacer(1.8))
	if Progress.load_status == "recovered_backup" or Progress.load_status == "reset_corrupt":
		var warn := UI.wrap_label(tr("Your save file could not be read. %s") % tr("A backup was restored." if Progress.load_status == "recovered_backup" else "Starting fresh."), UI.FONT_SMALL, UI.ACCENT_DARK)
		vb.add_child(warn)


func _spacer(ratio: float) -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = ratio
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _open_settings() -> void:
	Audio.play("tap")
	var m := Modal.make("Settings")
	m.add_content(SettingsPanel.make())
	m.add_button("How to play", "secondary", func(): _show_rules())
	var reset := m.add_button("Reset all progress", "ghost", func(): _confirm_reset(), false)
	m.add_button("Done", "primary")
	add_child(m)


func _show_rules() -> void:
	var m := Modal.make("How to play")
	m.add_text(CampaignText.RULES_TEXT, UI.INK, UI.FONT_SMALL + 2)
	m.add_button("Got it", "primary")
	add_child(m)


func _confirm_reset() -> void:
	var m := Modal.make("Reset progress?")
	m.add_text("This erases completed levels, coins and settings on this device. It can't be undone.", UI.INK_SOFT)
	m.add_button("Erase everything", "danger", func():
		Progress.reset_all()
		main.open_menu())
	m.add_button("Keep my progress", "secondary")
	add_child(m)
