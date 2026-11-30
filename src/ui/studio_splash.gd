class_name StudioSplash
extends Control
## Opening card: the studio's fox traces in as a glowing outline, fills with colour, then
## "THE NERD FOX / GAMES STUDIO / presents", then goes straight to the menu (which shows the game logo). A tap skips it.

const NAVY := Color("0b1026")

var main
var _mark: FoxMark
var _texts: Array = []
var _finished := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = NAVY
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vb)
	_mark = FoxMark.new()
	_mark.custom_minimum_size = Vector2(300, 285)
	_mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(_mark)
	var name_l := UI.label("THE NERD FOX", 70, FoxMark.CREAM)
	var sub_l := UI.label("G A M E S    S T U D I O", UI.FONT_BODY, FoxMark.GLOW)
	var pres_l := UI.label("presents", UI.FONT_BODY - 2, Color("9ea3c4"))
	for l in [name_l, sub_l, pres_l]:
		l.modulate.a = 0.0
		vb.add_child(l)
		_texts.append(l)
	if Progress.settings.get("reduce_motion", false):
		_mark.outline = 1.0
		_mark.fill = 1.0
		for l in _texts:
			l.modulate.a = 1.0
		get_tree().create_timer(1.0).timeout.connect(_finish)
		return
	var tw := create_tween()
	tw.tween_property(_mark, "outline", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_mark, "fill", 1.0, 0.4)
	tw.tween_property(name_l, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(sub_l, "modulate:a", 1.0, 0.35).set_delay(0.12)
	tw.parallel().tween_property(pres_l, "modulate:a", 1.0, 0.35).set_delay(0.3)
	tw.tween_interval(0.6)
	tw.tween_callback(_finish)


func _gui_input(ev: InputEvent) -> void:
	if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
		_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if main != null and main.has_method("current_screen") and main.current_screen() == self:
		main.open_menu()
