extends TestCase
## Studio opening card: hands over to the title screen exactly once, can be skipped by a tap, and never
## navigates if another screen has already taken over (a scripted run opens a level while the card is up).


func before_each() -> void:
	Progress.save_path = "user://test_splash_save.json"
	Progress.reset_all()


func _make(reduce: bool) -> Array:
	Progress.settings["reduce_motion"] = reduce
	var stub = load("res://tests/stub_main.gd").new()
	tree.root.add_child(stub)
	var s := StudioSplash.new()
	s.main = stub
	stub.screen = s
	s.size = Vector2(720, 1280)
	tree.root.add_child(s)
	return [stub, s]


func _cleanup(pair: Array) -> void:
	pair[0].queue_free()
	pair[1].queue_free()
	Progress.settings["reduce_motion"] = false


func test_reduced_motion_shows_the_card_then_moves_on_once() -> void:
	var pair := _make(true)
	await tree.process_frame
	check(pair[0].calls.is_empty(), "not before the card has been seen")
	await tree.create_timer(1.5).timeout
	eq(pair[0].calls.size(), 1, "exactly one hand-over")
	eq(pair[0].calls[0][0], "title_splash")
	_cleanup(pair)


func test_tap_skips_the_card_and_only_once() -> void:
	var pair := _make(false)
	await tree.process_frame
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	pair[1]._gui_input(ev)
	pair[1]._gui_input(ev)
	eq(pair[0].calls.size(), 1, "double tap still navigates once")
	_cleanup(pair)


func test_no_navigation_when_another_screen_took_over() -> void:
	var pair := _make(false)
	pair[0].screen = null  # something else is the current screen now
	await tree.process_frame
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	pair[1]._gui_input(ev)
	check(pair[0].calls.is_empty(), "must not replace a screen it does not own")
	_cleanup(pair)
