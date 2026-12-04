extends GutTest
## The main scene (scenes/main/main.gd) with its screens: the flow of ROADMAP
## M1-T3 as the player meets it (decision 0007). Title -> dungeon -> Game Over
## -> title, the pause before a prompt counts, taps and confirm, the debug input
## test and maze map (decision 0010), and the button rules of CLAUDE.md §4 and
## decision 0005.
## A tap goes straight to the screen's gui_input, as Godot's GUI hands it over
## (Godot's mouse copy of a finger); a button is pressed through its signal.
## Confirm goes through Input like a key press or the pad's Z, and
## Input.flush_buffered_events() applies it (CLAUDE.md §7).
## Every test runs as on a phone set to Turkish: the game still shows English,
## its only language (K6, decision 0008).

const MainScene := preload("res://scenes/main/main.tscn")
const Main := preload("res://scenes/main/main.gd")
const TitleScreen := preload("res://scenes/title/title_screen.gd")
const DungeonScreen := preload("res://scenes/dungeon/dungeon_screen.gd")
const GameOverScreen := preload("res://scenes/game_over/game_over_screen.gd")
const InputTestScreen := preload("res://scenes/debug/input_test.gd")
const MazeMapScreen := preload("res://scenes/debug/maze_map.gd")
const SWAP_FRAMES := 2 ## Main changes the screen at the end of a frame.
const PROMPT_TIMEOUT := 3.0 ## Game time.
## The pauses before a prompt are game time, and so are GUT's waits. Game time
## runs this much faster here, so the tests do not sit through the pauses. Kept
## low enough that one frame (1/60 s × 4) stays small next to the pauses.
const TIME_SCALE := 4.0
## GDD §7.1 start values on floor 1, as the dungeon placeholder shows them.
const NEW_RUN_INFO := "Floor 1 · LV 1 · HP 100/100 · Gold 0"
## Language of the device in these tests.
const TURKISH_PHONE := "tr_TR"

var main: Main
var _locale_before := ""


func before_all() -> void:
	Engine.time_scale = TIME_SCALE
	_locale_before = TranslationServer.get_locale()
	TranslationServer.set_locale(TURKISH_PHONE)


func after_all() -> void:
	Engine.time_scale = 1.0
	TranslationServer.set_locale(_locale_before)


func before_each() -> void:
	main = add_child_autofree(MainScene.instantiate())


func after_each() -> void:
	# Never leak a pressed action into the next test.
	for action in InputActions.ALL:
		Input.action_release(action)


func _screen() -> Control:
	return main.current_screen()


func _send_action(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


## Pressed and let go, as the keyboard or the pad sends it.
func _press_action(action: StringName) -> void:
	_send_action(action, true)
	_send_action(action, false)


func _confirm() -> void:
	_press_action(InputActions.CONFIRM)


## A finger on the open screen: Godot's mouse copy of the first touch.
func _finger(pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.device = InputEvent.DEVICE_ID_EMULATION
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = Vector2(300, 200)
	ev.pressed = pressed
	_screen().gui_input.emit(ev)


func _tap() -> void:
	_finger(true)
	_finger(false)


func _press(button_name: String) -> void:
	var button := _screen().get_node_or_null(button_name) as Button
	assert_not_null(button, "button %s" % button_name)
	if button != null:
		button.pressed.emit()


func _wait_for_swap() -> void:
	await wait_process_frames(SWAP_FRAMES)


func _prompt() -> Label:
	return _screen().get_node("Prompt") as Label


## Waits until the screen's prompt is up, so that a tap or confirm counts.
func _wait_for_prompt() -> void:
	var screen := _screen() as GameScreen
	await wait_until(func() -> bool: return screen.can_continue(), PROMPT_TIMEOUT)
	assert_true(screen.can_continue(), "prompt up on %s" % screen.name)
	assert_true(_prompt().visible, "prompt visible on %s" % screen.name)


## From the title to the dungeon with confirm.
func _start_run() -> void:
	await _wait_for_prompt()
	_confirm()
	await _wait_for_swap()
	assert_is(_screen(), DungeonScreen, "the dungeon after the start")


## Every label text of the screen, one per line.
func _texts() -> String:
	var lines := PackedStringArray()
	for label: Label in _screen().find_children("*", "Label", true, false):
		lines.append(label.text)
	return "\n".join(lines)


func _run_info() -> String:
	return (_screen().get_node("RunInfo") as Label).text


## Checks the button rules on the screen on display. Returns how many buttons.
func _check_buttons(where: String) -> int:
	var pad := ControlPadLogic.bounds()
	var buttons := _screen().find_children("*", "Button", true, false)
	for node in buttons:
		var button := node as Button
		var rect := button.get_global_rect()
		var what := "%s, %s:" % [where, button.text]
		assert_true(rect.size.x >= 40.0 and rect.size.y >= 40.0, "%s at least 40×40 px (%s)" % [what, rect.size])
		assert_false(rect.intersects(pad), "%s clear of the control pad (%s)" % [what, rect])
		assert_eq(button.focus_mode, Control.FOCUS_NONE, "%s no keyboard focus" % what)
	return buttons.size()


# ------------------------------------------------------------------ title

func test_the_project_starts_with_the_main_scene() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://scenes/main/main.tscn")


func test_the_game_opens_on_the_title() -> void:
	assert_is(_screen(), TitleScreen)
	assert_eq(main.flow().screen(), GameFlow.Screen.TITLE)
	assert_eq(main.get_child_count(), 1, "one screen at a time")


func test_the_title_shows_the_build_label_and_the_unofficial_line() -> void:
	var version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	var texts := _texts()
	assert_string_contains(texts, "DELTABYSS")
	assert_string_contains(texts, "Tap to start")
	assert_string_contains(texts, "Build: " + version)
	assert_string_contains(texts, "Unofficial fan game · Not affiliated with Toby Fox")


func test_a_phone_set_to_turkish_shows_the_game_in_english() -> void:
	assert_eq(TranslationServer.get_locale(), TURKISH_PHONE, "the device language")
	# English is the only language loaded, so Godot also shapes and upper-cases
	# text by English rules: "i" becomes "I", not the Turkish "İ" (decision 0008).
	assert_eq(TranslationServer.get_tool_locale(), "en", "the language text is shaped in")
	assert_eq(TextServerManager.get_primary_interface().string_to_upper("i"), "I")
	var texts := _texts()
	assert_string_contains(texts, "Tap to start")
	assert_string_contains(texts, "Keyboard: Z or Enter")
	await _start_run()
	assert_eq(_run_info(), NEW_RUN_INFO)


func test_input_before_the_prompt_is_ignored() -> void:
	# The prompt waits a moment, so the second tap of a double tap on the screen
	# before does not start a run at once.
	var title := _screen() as GameScreen
	assert_false(title.can_continue(), "no prompt at first")
	assert_false(_prompt().visible, "prompt hidden at first")
	_confirm()
	_tap()
	await _wait_for_swap()
	assert_is(_screen(), TitleScreen, "still the title")
	assert_eq(main.flow().screen(), GameFlow.Screen.TITLE)


func test_confirm_on_the_title_starts_a_run() -> void:
	await _start_run()
	assert_eq(main.flow().screen(), GameFlow.Screen.DUNGEON)
	assert_same((_screen() as DungeonScreen).run, main.flow().run(), "the dungeon shows the run of GameFlow")
	assert_eq(main.get_child_count(), 1, "the title is gone")


func test_a_tap_on_the_title_starts_a_run_when_the_finger_lifts() -> void:
	await _wait_for_prompt()
	_finger(true)
	await _wait_for_swap()
	assert_is(_screen(), TitleScreen, "nothing while the finger is down")
	_finger(false)
	await _wait_for_swap()
	assert_is(_screen(), DungeonScreen)


func test_other_actions_do_not_start_a_run() -> void:
	# For example the arrows of the control pad.
	await _wait_for_prompt()
	for action in InputActions.ALL:
		if action != InputActions.CONFIRM:
			_press_action(action)
	await _wait_for_swap()
	assert_is(_screen(), TitleScreen)


func test_a_double_tap_starts_one_run() -> void:
	await _wait_for_prompt()
	watch_signals(main)
	var title := _screen() as TitleScreen
	_tap()
	_tap()
	_confirm()
	title.continued.emit() # Even if the title asked twice, GameFlow says no.
	await _wait_for_swap()
	assert_is(_screen(), DungeonScreen)
	assert_signal_emit_count(main, "child_entered_tree", 1, "one new screen")
	assert_eq(main.get_child_count(), 1)


func test_the_input_test_opens_from_the_title_and_goes_back() -> void:
	_press("InputTestButton")
	await _wait_for_swap()
	assert_is(_screen(), InputTestScreen)
	assert_eq(main.flow().screen(), GameFlow.Screen.INPUT_TEST)
	_confirm() # Lights the confirm row; does not leave the screen.
	await _wait_for_swap()
	assert_is(_screen(), InputTestScreen)
	_press("BackButton")
	await _wait_for_swap()
	assert_is(_screen(), TitleScreen)
	assert_eq(main.flow().screen(), GameFlow.Screen.TITLE)


func test_the_maze_map_opens_from_the_title_and_goes_back() -> void:
	_press("MazeMapButton")
	await _wait_for_swap()
	assert_is(_screen(), MazeMapScreen)
	assert_eq(main.flow().screen(), GameFlow.Screen.MAZE_MAP)
	_confirm() # A new maze; does not leave the screen.
	await _wait_for_swap()
	assert_is(_screen(), MazeMapScreen)
	_press("BackButton")
	await _wait_for_swap()
	assert_is(_screen(), TitleScreen)
	assert_eq(main.flow().screen(), GameFlow.Screen.TITLE)
	_press("MazeMapButton")
	await _wait_for_swap()
	_press_action(InputActions.CANCEL) # X goes back too.
	await _wait_for_swap()
	assert_is(_screen(), TitleScreen)
	assert_eq(main.get_child_count(), 1, "one screen at a time")


# ------------------------------------------------------------------ dungeon placeholder

func test_the_dungeon_shows_a_new_run() -> void:
	await _start_run()
	assert_eq(_run_info(), NEW_RUN_INFO)


func test_descend_goes_one_floor_down_until_the_last_demo_floor() -> void:
	await _start_run()
	var run := main.flow().run()
	_press("DescendButton")
	assert_eq(run.floor_number(), 2)
	assert_eq(_run_info(), "Floor 2 · LV 1 · HP 100/100 · Gold 0")
	for i in Balance.DEMO_FLOOR_COUNT: # More presses than floors are left.
		_press("DescendButton")
	assert_eq(run.floor_number(), Balance.DEMO_FLOOR_COUNT, "stops on the last DEMO floor")
	var button := _screen().get_node("DescendButton") as Button
	assert_true(button.disabled, "disabled on the last DEMO floor")


func test_the_game_over_button_shows_game_over_and_resets_the_run() -> void:
	await _start_run()
	_press("DescendButton")
	_press("DescendButton")
	assert_eq(main.flow().run().floor_number(), 3)
	_press("GameOverButton")
	await _wait_for_swap()
	assert_is(_screen(), GameOverScreen)
	assert_eq(main.flow().screen(), GameFlow.Screen.GAME_OVER)
	assert_eq(main.flow().run().floor_number(), 1, "the run is reset (GDD §5.5)")
	assert_string_contains(_texts(), "GAME OVER")
	assert_eq(main.get_child_count(), 1)


# ------------------------------------------------------------------ Game Over

func test_game_over_waits_then_goes_back_to_the_title_and_a_new_run() -> void:
	await _start_run()
	_press("DescendButton")
	_press("GameOverButton")
	await _wait_for_swap()
	var game_over := _screen() as GameScreen
	_confirm()
	_tap()
	await _wait_for_swap()
	assert_is(_screen(), GameOverScreen, "no skipping at once")
	await wait_seconds(GameOverScreen.PROMPT_DELAY / 3.0)
	assert_false(game_over.can_continue(), "still waiting a third of the way through the pause")
	assert_false(_prompt().visible, "prompt still hidden a third of the way through the pause")
	await _wait_for_prompt()
	_tap()
	await _wait_for_swap()
	assert_is(_screen(), TitleScreen)
	await _start_run()
	assert_eq(_run_info(), NEW_RUN_INFO, "the next run starts on floor 1")


# ------------------------------------------------------------------ layout

func test_every_button_is_touch_sized_clear_of_the_pad_and_unfocusable() -> void:
	var checked := _check_buttons("title")
	_press("InputTestButton")
	await _wait_for_swap()
	checked += _check_buttons("input test")
	_press("BackButton")
	await _wait_for_swap()
	_press("MazeMapButton")
	await _wait_for_swap()
	checked += _check_buttons("maze map")
	_press("BackButton")
	await _wait_for_swap()
	await _start_run()
	checked += _check_buttons("dungeon")
	_press("GameOverButton")
	await _wait_for_swap()
	checked += _check_buttons("Game Over")
	assert_gt(checked, 0, "buttons were checked")
