class_name StageBanner
extends PanelContainer
## Stage header: emblem, "Stage N · Name", the one-line promise and (optionally) a progress count.


static func make(stage: int, progress_text: String = "") -> StageBanner:
	var b := StageBanner.new()
	var acc := StageTheme.accent(stage)
	b.add_theme_stylebox_override("panel", UI.box(Color(acc, 0.12), 28, Color(acc, 0.9), 3))
	var m := MarginContainer.new()
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 18)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	b.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	m.add_child(row)
	row.add_child(StageGlyph.make(stage, 72.0))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(UI.label(TranslationServer.translate("Stage %d · %s") % [stage, TranslationServer.translate(StageTheme.title(stage))], UI.FONT_BODY, UI.INK, HORIZONTAL_ALIGNMENT_LEFT))
	var tag := UI.wrap_label(TranslationServer.translate(StageTheme.tagline(stage)), UI.FONT_SMALL, UI.INK_SOFT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(tag)
	if progress_text != "":
		row.add_child(UI.label(progress_text, UI.FONT_SMALL, UI.INK_SOFT))
	return b
