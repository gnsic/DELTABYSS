extends GutTest
## Input actions (project.godot [input]) against GDD §3.2 and decision K15.
## Keys are bound by physical position (decision 0005), so these tests build
## key events the way a US QWERTY keyboard sends them.

# GDD §3.2: arrows, Z = confirm, X = cancel (back), C = menu.
# K15 extra keys: Enter, Shift, Ctrl. Numpad Enter counts as Enter (0005).
const BINDINGS := {
	&"move_forward": [KEY_UP],
	&"move_back": [KEY_DOWN],
	&"turn_left": [KEY_LEFT],
	&"turn_right": [KEY_RIGHT],
	&"confirm": [KEY_Z, KEY_ENTER, KEY_KP_ENTER],
	&"cancel": [KEY_X, KEY_SHIFT],
	&"menu": [KEY_C, KEY_CTRL],
}


func _key(physical: Key, location := KEY_LOCATION_UNSPECIFIED) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = physical
	ev.keycode = physical
	ev.location = location
	ev.pressed = true
	# A real Shift or Ctrl press also reports its own modifier flag.
	ev.shift_pressed = physical == KEY_SHIFT
	ev.ctrl_pressed = physical == KEY_CTRL
	return ev


func test_all_lists_the_seven_actions_in_order() -> void:
	assert_eq(InputActions.ALL, [
		InputActions.MOVE_FORWARD, InputActions.MOVE_BACK,
		InputActions.TURN_LEFT, InputActions.TURN_RIGHT,
		InputActions.CONFIRM, InputActions.CANCEL, InputActions.MENU,
	])
	assert_eq(InputActions.ALL, BINDINGS.keys())


func test_every_action_exists_in_the_input_map() -> void:
	for action: StringName in InputActions.ALL:
		assert_true(InputMap.has_action(action), "missing action %s" % action)


func test_each_key_triggers_its_action() -> void:
	for action: StringName in BINDINGS:
		for key: Key in BINDINGS[action]:
			assert_true(InputMap.event_is_action(_key(key), action),
					"%s should trigger %s" % [OS.get_keycode_string(key), action])


func test_each_key_triggers_no_other_game_action() -> void:
	for action: StringName in BINDINGS:
		for key: Key in BINDINGS[action]:
			for other: StringName in InputActions.ALL:
				if other != action:
					assert_false(InputMap.event_is_action(_key(key), other),
							"%s must not trigger %s" % [OS.get_keycode_string(key), other])


func test_actions_have_no_extra_bindings() -> void:
	for action: StringName in BINDINGS:
		assert_eq(InputMap.action_get_events(action).size(), BINDINGS[action].size(),
				"bindings of %s" % action)


func test_bindings_use_physical_keys_on_any_device() -> void:
	for action: StringName in InputActions.ALL:
		for ev: InputEvent in InputMap.action_get_events(action):
			var key := ev as InputEventKey
			assert_not_null(key, "%s: only keyboard events are bound" % action)
			if key == null:
				continue
			assert_ne(key.physical_keycode, KEY_NONE, "%s: bound by position" % action)
			assert_eq(key.keycode, KEY_NONE, "%s: no layout-dependent keycode" % action)
			assert_eq(key.device, -1, "%s: every keyboard" % action)


func test_left_and_right_modifiers_both_work() -> void:
	for location: KeyLocation in [KEY_LOCATION_LEFT, KEY_LOCATION_RIGHT]:
		assert_true(InputMap.event_is_action(_key(KEY_SHIFT, location), InputActions.CANCEL))
		assert_true(InputMap.event_is_action(_key(KEY_CTRL, location), InputActions.MENU))


func test_confirm_works_while_shift_is_held() -> void:
	# Holding Shift (cancel) must not block Z (confirm): matching is not exact.
	var z := _key(KEY_Z)
	z.shift_pressed = true
	assert_true(InputMap.event_is_action(z, InputActions.CONFIRM))
