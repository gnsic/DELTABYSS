extends GutTest
## The debug maze map screen (scenes/debug/maze_map.gd; ROADMAP M2-T2, decision
## 0010) on its own, with a fixed seed picker: what it shows, its buttons and
## keys, and that the map stays clear of the panel and the control pad.
## The way there from the title and back: test_screen_flow.gd.
## Buttons are pressed through their signals. Actions go through Input like a
## key press or the pad, and Input.flush_buffered_events() applies them
## (CLAUDE.md §7).

const MazeMapScene := preload("res://scenes/debug/maze_map.tscn")
const MazeMapScreen := preload("res://scenes/debug/maze_map.gd")
const PICKER_SEED := 2024
## What "Change floor" shows, press after press: one floor of each band of GDD
## §9.10 with its size, then floor 1 again.
const FLOOR_TEXTS: Array[String] = ["Floor 12 · 10×11", "Floor 23 · 10×11", "Floor 34 · 11×11",
		"Floor 46 · 11×12", "Floor 56 · 11×12", "Floor 1 · 10×10"]

var screen: MazeMapScreen


func before_each() -> void:
	var seeds := RandomNumberGenerator.new()
	seeds.seed = PICKER_SEED
	screen = MazeMapScene.instantiate()
	screen.seeds = seeds
	add_child_autofree(screen)


func after_each() -> void:
	# Never leak a pressed action into the next test.
	for action in InputActions.ALL:
		Input.action_release(action)


func _press(button_name: String) -> void:
	var button := screen.get_node_or_null(button_name) as Button
	assert_not_null(button, "button %s" % button_name)
	if button != null:
		button.pressed.emit()


## Pressed and let go, as the keyboard or the pad sends it.
func _press_action(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		ev.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func _text(node_name: String) -> String:
	var node := screen.get_node_or_null(node_name)
	assert_not_null(node, "node %s" % node_name)
	return "" if node == null else String(node.get("text"))


## Every label text of the screen, one per line.
func _texts() -> String:
	var lines := PackedStringArray()
	for label: Label in screen.find_children("*", "Label", true, false):
		lines.append(label.text)
	return "\n".join(lines)


func test_the_screen_shows_the_maze_of_its_map() -> void:
	var map := screen.logic()
	var maze := map.maze()
	assert_eq(_text("FloorInfo"), "Floor 1 · 10×10")
	assert_eq(_text("SeedInfo"), "Seed %d" % map.seed_value())
	assert_eq(_text("StepsInfo"), "To the hole: %d steps" % map.steps_to_hole())
	assert_eq(_text("CountsInfo"), "%d dead ends · %d chests" % [maze.dead_ends().size(), maze.chests().size()])
	var texts := _texts()
	for text: String in ["Maze map", "Start", "Hole", "Chest", "Z: new seed · X: back to title"]:
		assert_string_contains(texts, text)
	assert_eq(_text("PathButton"), "Path: off", "the path is hidden at first")
	assert_false(screen.shows_path())


func test_new_seed_and_confirm_show_a_new_maze_on_every_press() -> void:
	var map := screen.logic()
	for i in 6:
		var seed_before := map.seed_value()
		var maze_before := map.maze()
		if i % 2 == 0:
			_press("NewSeedButton")
		else:
			_press_action(InputActions.CONFIRM)
		var what := "press %d" % i
		assert_ne(map.seed_value(), seed_before, "%s: another seed" % what)
		assert_ne(map.maze(), maze_before, "%s: another maze" % what)
		assert_eq(_text("SeedInfo"), "Seed %d" % map.seed_value(), what)
		assert_eq(_text("StepsInfo"), "To the hole: %d steps" % map.steps_to_hole(), what)
		assert_eq(map.floor_number(), 1, "%s: the floor stays" % what)


func test_change_floor_goes_round_the_bands_and_keeps_the_seed() -> void:
	var seed_text := _text("SeedInfo")
	for expected in FLOOR_TEXTS:
		_press("FloorButton")
		assert_eq(_text("FloorInfo"), expected)
		assert_eq(_text("SeedInfo"), seed_text, "%s: the seed stays" % expected)


func test_the_path_button_shows_and_hides_the_way_to_the_hole() -> void:
	_press("PathButton")
	assert_true(screen.shows_path())
	assert_eq(_text("PathButton"), "Path: on")
	_press("NewSeedButton")
	assert_true(screen.shows_path(), "still on for the next maze")
	_press("PathButton")
	assert_false(screen.shows_path())
	assert_eq(_text("PathButton"), "Path: off")


func test_back_and_cancel_ask_for_the_title_and_other_actions_do_nothing() -> void:
	watch_signals(screen)
	var seed_value := screen.logic().seed_value()
	for action: StringName in [InputActions.MOVE_FORWARD, InputActions.MOVE_BACK,
			InputActions.TURN_LEFT, InputActions.TURN_RIGHT, InputActions.MENU]:
		_press_action(action)
	assert_signal_not_emitted(screen, "back_requested", "arrows and menu stay")
	assert_eq(screen.logic().seed_value(), seed_value, "arrows and menu keep the maze")
	_press("BackButton")
	assert_signal_emit_count(screen, "back_requested", 1, "the button")
	_press_action(InputActions.CANCEL)
	assert_signal_emit_count(screen, "back_requested", 2, "cancel (X)")


func test_the_map_stays_clear_of_the_panel_and_the_control_pad() -> void:
	var others: Array[Rect2] = [ControlPadLogic.bounds()]
	var names: Array[String] = ["the control pad"]
	for node in screen.find_children("*", "", true, false):
		if node is Label or node is Button:
			others.append((node as Control).get_global_rect())
			names.append("\"%s\"" % node.get("text"))
	assert_gt(others.size(), 10, "the panel was found")
	for _band in FLOOR_TEXTS.size():
		var map := screen.logic().map_rect().grow(MazeMapLogic.WALL_WIDTH / 2.0)
		for i in others.size():
			assert_false(map.intersects(others[i]), "%s: the map %s and %s %s" % [
					_text("FloorInfo"), map, names[i], others[i]])
		_press("FloorButton")
