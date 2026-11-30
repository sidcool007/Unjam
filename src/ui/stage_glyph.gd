class_name StageGlyph
extends Control
## Round emblem for a campaign stage: accent disc with a white symbol drawn from primitives.

var stage := 1
var disc := 56.0


static func make(stage_id: int, diameter: float) -> StageGlyph:
	var g := StageGlyph.new()
	g.stage = stage_id
	g.disc = diameter
	g.custom_minimum_size = Vector2(diameter, diameter)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _draw() -> void:
	var c := Vector2(disc / 2.0, disc / 2.0)
	draw_circle(c, disc / 2.0, StageTheme.accent(stage))
	paint(self, StageTheme.glyph(stage), c, disc * 0.27, Color.WHITE)


## Symbol only (no disc), centred at c, about 2r wide.
static func paint(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	var w := maxf(2.5, r * 0.3)
	match kind:
		"dot":
			ci.draw_circle(c, r * 0.8, col)
		"squeeze":
			ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.9), Vector2(r * 0.5, r * 1.8)), col)
			ci.draw_rect(Rect2(c + Vector2(r * 0.5, -r * 0.9), Vector2(r * 0.5, r * 1.8)), col)
			ci.draw_circle(c, r * 0.3, col)
		"gauge":
			ci.draw_arc(c, r, 0, TAU, 28, col, w, true)
			ci.draw_line(c, c + Vector2(r * 0.55, -r * 0.45), col, w, true)
			ci.draw_line(c, c + Vector2(0, -r * 0.7), col, w, true)
		"lock":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.1), Vector2(r * 1.6, r * 1.0)), col)
			ci.draw_arc(c + Vector2(0, -r * 0.1), r * 0.5, PI, TAU, 14, col, w, true)
		"tag":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.9, r * 0.1), c + Vector2(r * 0.35, r * 0.1), c + Vector2(r * 0.35, r), c + Vector2(-r * 0.35, r), c + Vector2(-r * 0.35, r * 0.1), c + Vector2(-r * 0.9, r * 0.1)]), col)
		"snow", "crystal":
			for i in 3:
				var a := i * PI / 3.0
				var d := Vector2(cos(a), sin(a)) * r
				ci.draw_line(c - d, c + d, col, w, true)
			if kind == "crystal":
				ci.draw_arc(c, r * 0.55, 0, TAU, 20, col, maxf(2.0, w * 0.6), true)
		"star", "burst":
			ci.draw_colored_polygon(Shapes.polygon_points("star", c, r * (0.95 if kind == "star" else 1.1)), col)
			if kind == "burst":
				ci.draw_circle(c, r * 0.32, Color(0, 0, 0, 0.28))
		"chevrons":
			for k in 2:
				var y := c.y + (k - 0.5) * r * 1.0
				ci.draw_polyline(PackedVector2Array([Vector2(c.x - r * 0.8, y - r * 0.25), Vector2(c.x, y + r * 0.35), Vector2(c.x + r * 0.8, y - r * 0.25)]), col, w, true)
		"diamond":
			ci.draw_colored_polygon(Shapes.polygon_points("diamond", c, r * 0.9), col)
		"crown":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.7), c + Vector2(-r, -r * 0.6), c + Vector2(-r * 0.5, 0), c + Vector2(0, -r * 0.8), c + Vector2(r * 0.5, 0), c + Vector2(r, -r * 0.6), c + Vector2(r, r * 0.7)]), col)
		"bolt":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.2, -r), c + Vector2(-r * 0.6, r * 0.15), c + Vector2(-r * 0.05, r * 0.15), c + Vector2(-r * 0.25, r), c + Vector2(r * 0.65, -r * 0.2), c + Vector2(r * 0.1, -r * 0.2)]), col)
		"maze":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r, r), c + Vector2(-r, -r), c + Vector2(r, -r), c + Vector2(r, r * 0.4), c + Vector2(-r * 0.35, r * 0.4), c + Vector2(-r * 0.35, -r * 0.3), c + Vector2(r * 0.35, -r * 0.3)]), col, w, true)
		"spikes":
			for k in 3:
				var x := c.x + (k - 1) * r * 0.75
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x - r * 0.38, c.y + r * 0.8), Vector2(x, c.y - r * 0.9), Vector2(x + r * 0.38, c.y + r * 0.8)]), col)
		"peak":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.8), c + Vector2(-r * 0.2, -r * 0.8), c + Vector2(r * 0.25, r * 0.0), c + Vector2(r * 0.55, -r * 0.4), c + Vector2(r, r * 0.8)]), col)
		"flag":
			ci.draw_line(c + Vector2(-r * 0.5, r), c + Vector2(-r * 0.5, -r), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, -r), c + Vector2(r * 0.9, -r * 0.45), c + Vector2(-r * 0.5, r * 0.1)]), col)
		"switch":
			ci.draw_line(c + Vector2(-r, r * 0.6), c + Vector2(-r * 0.1, r * 0.6), col, w, true)
			ci.draw_line(c + Vector2(-r * 0.1, r * 0.6), c + Vector2(r, r * 0.6), col, w, true)
			ci.draw_line(c + Vector2(-r * 0.1, r * 0.6), c + Vector2(r * 0.9, -r * 0.7), col, w, true)
		"castle":
			ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.2), Vector2(r * 2.0, r * 1.1)), col)
			for k in 3:
				ci.draw_rect(Rect2(c + Vector2(-r + k * r * 0.8, -r * 0.8), Vector2(r * 0.4, r * 0.7)), col)
		"sun":
			ci.draw_circle(c, r * 0.5, col)
			for i in 8:
				var a := i * TAU / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * r * 0.75, c + Vector2(cos(a), sin(a)) * r, col, w, true)
		"infinity":
			ci.draw_arc(c + Vector2(-r * 0.5, 0), r * 0.5, 0, TAU, 20, col, w, true)
			ci.draw_arc(c + Vector2(r * 0.5, 0), r * 0.5, 0, TAU, 20, col, w, true)
		_:
			ci.draw_circle(c, r * 0.8, col)
