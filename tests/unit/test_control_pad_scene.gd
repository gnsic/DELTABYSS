extends GutTest
## The ControlPad scene (scenes/ui/control_pad.gd): pointer events in, real
## InputMap actions out (decision 0005). Events go straight to the pad's input
## area, as Godot's GUI hands them over (local coordinates). Then
## Input.flush_buffered_events() applies the InputEventAction events that the
## pad sent, as the engine does once per frame.

const PadScene := preload("res://scenes/ui/control_pad.tscn")
const Pad := preload("res://scenes/ui/control_pad.gd")
const L := preload("res://scripts/input/control_pad_logic.gd")
const FWD := InputActions.MOVE_FORWARD
const LEFT := InputActions.TURN_LEFT
const RIGHT := InputActions.TURN_RIGHT
const OK := InputActions.CONFIRM
const NO := InputActions.CANCEL
const MENU := InputActions.MENU


## Records the action events that reach _unhandled_input().
class Recorder extends Node:
	var events := []

	func _unhandled_input(event: InputEvent) -> void:
		var action := event as InputEventAction
		if action:
			events.append([action.action, action.pressed])


var pad: Pad
var area: Control


func before_each() -> void:
	pad = add_child_autofree(PadScene.instantiate())
	area = pad.get_node("Area")


func after_each() -> void:
	# Never leak a pressed action into the next test.
	for action in InputActions.ALL:
		Input.action_release(action)


## Screen position of the button or D-pad arm for an action.
func _at(action: StringName) -> Vector2:
	for i in L.BUTTONS.size():
		if L.BUTTONS[i][0] == action:
			return L.button_center(i)
	return L.dpad_arm_rect(action).get_center()


## Screen position -> the area's local coordinates, as the GUI delivers them.
func _local(pos: Vector2) -> Vector2:
	return area.get_global_transform_with_canvas().affine_inverse() * pos


func _send(event: InputEvent) -> void:
	area.gui_input.emit(event)
	Input.flush_buffered_events()


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = _local(pos)
	ev.pressed = pressed
	_send(ev)


func _drag(index: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = _local(pos)
	_send(ev)


func _mouse(pos: Vector2, pressed: bool, device := 0, button := MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.device = device
	ev.button_index = button
	ev.position = _local(pos)
	ev.pressed = pressed
	_send(ev)


func _key(physical: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = physical
	ev.keycode = physical
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _pressed() -> Array[StringName]:
	var held: Array[StringName] = []
	for action in InputActions.ALL:
		if Input.is_action_pressed(action):
			held.append(action)
	return held


func test_pad_is_autoloaded_above_every_screen() -> void:
	var autoload := get_tree().root.get_node_or_null("ControlPad") as Pad
	assert_not_null(autoload, "ControlPad autoload with the pad script")
	if autoload:
		assert_eq(autoload.layer, 100)
		assert_true(autoload.visible)


func test_input_area_covers_the_pad() -> void:
	var rect := Rect2(area.get_global_transform_with_canvas().origin, area.size)
	assert_eq(rect, L.bounds())
	assert_eq(area.mouse_filter, Control.MOUSE_FILTER_STOP)


func test_touch_holds_the_action_until_lifted() -> void:
	_touch(0, _at(OK), true)
	assert_eq(_pressed(), [OK])
	await wait_process_frames(5)
	assert_eq(_pressed(), [OK], "still held 5 frames later")
	_touch(0, _at(OK), false)
	assert_eq(_pressed(), [])


func test_pad_sends_events_that_reach_unhandled_input() -> void:
	var recorder: Recorder = add_child_autofree(Recorder.new())
	_touch(0, _at(MENU), true)
	_touch(0, _at(MENU), false)
	assert_eq(recorder.events, [[MENU, true], [MENU, false]])


func test_two_fingers_press_two_buttons_at_once() -> void:
	_touch(0, _at(FWD), true)
	_touch(1, _at(OK), true)
	assert_eq(_pressed(), [FWD, OK])
	_touch(0, _at(FWD), false)
	assert_eq(_pressed(), [OK])
	_touch(1, _at(OK), false)
	assert_eq(_pressed(), [])


func test_sliding_a_finger_on_the_dpad() -> void:
	_touch(0, _at(FWD), true)
	_drag(0, _at(RIGHT))
	assert_eq(_pressed(), [RIGHT])
	_touch(0, _at(RIGHT), false)
	assert_eq(_pressed(), [])


func test_mouse_left_button_works_like_a_finger() -> void:
	_mouse(_at(NO), true)
	assert_eq(_pressed(), [NO])
	_mouse(_at(NO), false)
	assert_eq(_pressed(), [])


func test_other_mouse_buttons_do_nothing() -> void:
	_mouse(_at(NO), true, 0, MOUSE_BUTTON_RIGHT)
	assert_eq(_pressed(), [])
	_mouse(_at(NO), false, 0, MOUSE_BUTTON_RIGHT)


func test_mouse_copies_of_a_touch_are_ignored() -> void:
	# Godot copies the first finger into fake mouse events. Counting them too
	# would keep the action held after the finger lifts.
	_touch(0, _at(OK), true)
	_mouse(_at(OK), true, InputEvent.DEVICE_ID_EMULATION)
	_touch(0, _at(OK), false)
	assert_eq(_pressed(), [])
	_mouse(_at(OK), false, InputEvent.DEVICE_ID_EMULATION)


func test_keyboard_keeps_an_action_held_after_the_pad_lets_go() -> void:
	_key(KEY_Z, true)
	_touch(0, _at(OK), true)
	_touch(0, _at(OK), false)
	assert_true(Input.is_action_pressed(OK), "Z is still down on the keyboard")
	_key(KEY_Z, false)
	assert_false(Input.is_action_pressed(OK))


func test_pad_keeps_an_action_held_after_the_keyboard_lets_go() -> void:
	_touch(0, _at(OK), true)
	_key(KEY_Z, true)
	_key(KEY_Z, false)
	assert_true(Input.is_action_pressed(OK), "the finger is still on Z")
	_touch(0, _at(OK), false)
	assert_false(Input.is_action_pressed(OK))


func test_focus_loss_releases_everything() -> void:
	for what: int in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_touch(0, _at(FWD), true)
		_touch(1, _at(OK), true)
		pad.notification(what)
		Input.flush_buffered_events()
		assert_eq(_pressed(), [], "after notification %d" % what)
		# No stale finger is left behind: the next touch works at once.
		_touch(1, _at(OK), true)
		assert_eq(_pressed(), [OK])
		_touch(1, _at(OK), false)


func test_hiding_the_pad_releases_everything() -> void:
	_touch(0, _at(OK), true)
	pad.visible = false
	Input.flush_buffered_events()
	assert_eq(_pressed(), [])


func test_diagonals_switch_while_a_corner_is_held() -> void:
	_touch(0, L.DPAD_CENTER + Vector2(-40, -40), true)
	assert_eq(_pressed(), [FWD])
	pad.diagonals_enabled = true
	Input.flush_buffered_events()
	assert_eq(_pressed(), [FWD, LEFT])
	pad.diagonals_enabled = false
	Input.flush_buffered_events()
	assert_eq(_pressed(), [FWD])
	assert_false(pad.diagonals_enabled)
