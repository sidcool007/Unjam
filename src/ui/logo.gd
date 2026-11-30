class_name Logo
extends Control
## Original wordmark: five shapes "UNJAM" with the last slot left open.


func _draw() -> void:
	var cx := size.x / 2.0
	# the app-icon tray: a 2x2 grid, three shapes and one dashed empty slot ("the last slot")
	var side := 210.0
	var tray := Rect2(Vector2(cx - side / 2.0, 30), Vector2(side, side))
	draw_style_box(UI.box(UI.PANEL, 44, UI.TRAY_EDGE, 4), tray)
	var cell := (side - 40.0) / 2.0
	for i in 4:
		var c0 := Vector2(tray.position.x + 14.0 + (i % 2) * (cell + 12.0), tray.position.y + 14.0 + (i / 2) * (cell + 12.0))
		draw_style_box(UI.box(UI.TRAY, 24), Rect2(c0, Vector2(cell, cell)))
		var ctr := c0 + Vector2(cell, cell) / 2.0
		match i:
			0:
				Shapes.draw_object(self, 1, ctr, cell * 0.36)
			1:
				Shapes.draw_object(self, 0, ctr, cell * 0.4)
			2:
				Shapes.draw_object(self, 2, ctr, cell * 0.38)
			3:
				for k in 12:  # dashed ring: "the last slot"
					draw_arc(ctr, cell * 0.3, k * TAU / 12.0, k * TAU / 12.0 + TAU / 20.0, 6, UI.GOOD_DARK, 7.0, true)
	var f: Font = UI.bold()
	_centered(f, "UNJAM", cx, 360, 128, UI.INK)
	_centered(f, "THE LAST SLOT", cx, 430, 38, UI.ACCENT_DARK)


func _centered(f: Font, text: String, cx: float, y: float, fs: int, col: Color) -> void:
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(cx - w / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
