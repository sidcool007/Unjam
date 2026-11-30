class_name CreditsScreen
extends Control

var main

const PRIVACY_TEXT := "Traybound keeps everything on your device. There is no account, no analytics, no advertising and no network access. The game asks for no Android permissions. Your progress, coins and settings are stored in a small local file that you can erase at any time from Settings > Reset all progress. It also keeps simple play statistics (tries, moves and time per level) on your device; nothing is sent anywhere unless you choose to copy a play report from Settings and share it yourself."
const CREDITS_TEXT := "Game design, code, artwork and sound: original work created for this project. All shapes are drawn in code and all sounds are synthesised in code, so no third-party artwork, music or sound files are used."
const STUDIO_TEXT := "© 2026 The Nerd Fox Games Studio. All rights reserved."
const OPEN_SOURCE_TEXT := "Made with the Godot Engine (MIT licence, © Juan Linietsky, Ariel Manzur and contributors). The full licence texts are below."


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := ColumnMargin.make(32, 18, 32, 18)
	add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	vb.add_child(top)
	var back := IconButton.make("back", "", Vector2(UI.MIN_TOUCH, UI.MIN_TOUCH))
	back.pressed.connect(func():
		Audio.play("tap")
		main.open_menu())
	top.add_child(back)
	top.add_child(UI.label("Privacy & credits", UI.FONT_H1))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 24
	vb.add_child(scroll)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UI.box(UI.PANEL, 30))
	scroll.add_child(card)
	var m := MarginContainer.new()
	for s in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 28)
	card.add_child(m)
	var ver := str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	m.add_child(body)
	_section(body, tr("PRIVACY"), tr(PRIVACY_TEXT))
	_section(body, tr("CREDITS"), tr(CREDITS_TEXT))
	_section(body, tr("STUDIO"), tr(STUDIO_TEXT))
	_section(body, tr("OPEN SOURCE"), tr(OPEN_SOURCE_TEXT))
	var toggle := UI.button(tr("Open-source licences"), "secondary", UI.FONT_BODY)
	body.add_child(toggle)
	var holder: Array = [null]  # the (long) licence label is only built the first time it is opened
	toggle.pressed.connect(func():
		Audio.play("tap")
		if holder[0] == null:
			var lic := UI.wrap_label(_licence_text(), UI.FONT_SMALL - 4, UI.INK_SOFT)
			lic.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			body.add_child(lic)
			body.move_child(lic, toggle.get_index() + 1)
			holder[0] = lic
		else:
			holder[0].visible = not holder[0].visible
		toggle.text = tr("Hide licences") if holder[0].visible else tr("Open-source licences"))
	_section(body, tr("VERSION"), "Traybound: The Last Slot " + ver)


func _section(box: VBoxContainer, heading: String, text: String) -> void:
	var h := UI.label(heading, UI.FONT_SMALL + 2, UI.INK, HORIZONTAL_ALIGNMENT_LEFT)
	h.add_theme_font_override("font", UI.bold())
	box.add_child(h)
	var t := UI.wrap_label(text, UI.FONT_SMALL + 2, UI.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(t)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	box.add_child(gap)


## Full licence notices for the engine and the third-party components bundled in it (read from the engine itself).
static func _licence_text() -> String:
	var out := Engine.get_license_text() + "\n\n"
	for c in Engine.get_copyright_info():
		out += "%s\n" % str(c.get("name", ""))
		for part in c.get("parts", []):
			out += "  %s  [%s]\n" % [", ".join(PackedStringArray(part.get("copyright", []))), str(part.get("license", ""))]
	out += "\n"
	var info := Engine.get_license_info()
	for k in info:
		out += "=== %s ===\n%s\n\n" % [k, str(info[k])]
	return out
