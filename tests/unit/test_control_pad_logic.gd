extends GutTest
## ControlPadLogic (scripts/input/control_pad_logic.gd): layout rules of
## GDD §3.1 / CLAUDE.md (bottom-right corner, touch targets of 40×40 px or more)
## and the pointer rules of decision 0005. Positions are derived from the
## layout constants, so resizing the pad does not break these tests.

const L := preload("res://scripts/input/control_pad_logic.gd")
const FWD := InputActions.MOVE_FORWARD
const BACK := InputActions.MOVE_BACK
const LEFT := InputActions.TURN_LEFT
const RIGHT := InputActions.TURN_RIGHT
const OK := InputActions.CONFIRM
const NO := InputActions.CANCEL
const MENU := InputActions.MENU

var pad: ControlPadLogic


func before_each() -> void:
	pad = ControlPadLogic.new()


## Point on the D-pad, relative to its centre.
func _d(x: float, y: float) -> Vector2:
	return L.DPAD_CENTER + Vector2(x, y)


## Centre of the button for an action.
func _b(action: StringName) -> Vector2:
	for i in L.BUTTONS.size():
		if L.BUTTONS[i][0] == action:
			return L.button_center(i)
	fail_test("no button for %s" % action)
	return Vector2.ZERO


func _touch_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [L.dpad_touch_rect()]
	for i in L.BUTTONS.size():
		rects.append(L.button_touch_rect(i))
	return rects


# ------------------------------------------------------------------ layout

func test_buttons_are_z_x_c_for_confirm_cancel_menu() -> void:
	# GDD §3.2: Onay (Z), Geri (X), Menü (C).
	var labels := {}
	for button: Array in L.BUTTONS:
		labels[button[0]] = button[1]
	assert_eq(labels, {OK: "Z", NO: "X", MENU: "C"})


func test_pad_sits_in_the_bottom_right_corner() -> void:
	var screen := Rect2(0, 0, L.VIEW_WIDTH, L.VIEW_HEIGHT)
	for rect in _touch_rects():
		assert_true(screen.encloses(rect), "%s inside the screen" % rect)
		assert_gte(rect.position.x, L.VIEW_WIDTH / 2.0, "%s in the right half" % rect)
		assert_gte(rect.position.y, L.VIEW_HEIGHT / 2.0, "%s in the bottom half" % rect)
	assert_true(screen.encloses(L.bounds()))


func test_touch_targets_are_at_least_40_px() -> void:
	for rect in _touch_rects():
		assert_gte(rect.size.x, 40.0)
		assert_gte(rect.size.y, 40.0)
	for action: StringName in [FWD, BACK, LEFT, RIGHT]:
		var arm := L.dpad_arm_rect(action)
		assert_gte(arm.size.x, 40.0)
		assert_gte(arm.size.y, 40.0)
		assert_true(L.dpad_rect().encloses(arm), "%s arm inside the D-pad" % action)


func test_touch_areas_do_not_overlap() -> void:
	var rects := _touch_rects()
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "%s vs %s" % [rects[i], rects[j]])


func test_contains_only_the_pad_areas() -> void:
	assert_true(L.contains(L.DPAD_CENTER))
	assert_true(L.contains(_b(OK)))
	assert_false(L.contains(Vector2(100, 100)))
	assert_false(L.contains(Vector2(320, 400)))


# ------------------------------------------------------------------ buttons

func test_each_button_presses_its_action_until_lifted() -> void:
	for action: StringName in [OK, NO, MENU]:
		assert_eq(pad.pointer_down(0, _b(action)), [[action, true]])
		assert_true(pad.is_held(action))
		assert_eq(pad.pointer_up(0), [[action, false]])
		assert_false(pad.is_held(action))


func test_button_stays_pressed_when_the_finger_slides_off() -> void:
	pad.pointer_down(0, _b(OK))
	assert_eq(pad.pointer_move(0, _b(NO)), [])
	assert_eq(pad.pointer_move(0, Vector2(100, 100)), [])
	assert_eq(pad.held_actions(), [OK])
	assert_eq(pad.pointer_up(0), [[OK, false]])


func test_button_touch_area_is_a_little_larger_than_the_drawing() -> void:
	var edge := _b(OK) + Vector2(L.BUTTON_DIAMETER / 2.0 + L.TOUCH_SLOP - 0.5, 0)
	assert_eq(pad.pointer_down(0, edge), [[OK, true]])


# ------------------------------------------------------------------ D-pad

func test_dpad_arms_give_the_four_directions() -> void:
	var arm := L.DPAD_CELL
	var cases := [[_d(0, -arm), FWD], [_d(0, arm), BACK], [_d(-arm, 0), LEFT], [_d(arm, 0), RIGHT]]
	for c: Array in cases:
		assert_eq(pad.pointer_down(0, c[0]), [[c[1], true]], str(c[1]))
		assert_eq(pad.pointer_up(0), [[c[1], false]])


func test_dead_zone_in_the_centre() -> void:
	var r := L.DEAD_ZONE_RADIUS
	assert_eq(pad.pointer_down(0, _d(0, -(r - 1.0))), [])
	assert_eq(pad.pointer_move(0, _d(0, -r)), [[FWD, true]])
	assert_eq(pad.pointer_move(0, _d(0.5, 0.5)), [[FWD, false]])
	assert_eq(pad.pointer_up(0), [])


func test_four_way_picks_the_larger_axis() -> void:
	assert_eq(pad.dpad_actions(_d(-40, -30)), [LEFT])
	assert_eq(pad.dpad_actions(_d(-30, -40)), [FWD])
	assert_eq(pad.dpad_actions(_d(30, 40)), [BACK])


func test_four_way_tie_goes_to_the_vertical_axis() -> void:
	assert_eq(pad.dpad_actions(_d(-40, -40)), [FWD])
	assert_eq(pad.dpad_actions(_d(40, 40)), [BACK])


func test_eight_way_corners_press_two_directions() -> void:
	pad.set_diagonals_enabled(true)
	assert_eq(pad.dpad_actions(_d(-40, -40)), [FWD, LEFT])
	assert_eq(pad.dpad_actions(_d(40, -30)), [FWD, RIGHT])
	assert_eq(pad.dpad_actions(_d(-30, 40)), [BACK, LEFT])
	assert_eq(pad.dpad_actions(_d(40, 40)), [BACK, RIGHT])


func test_eight_way_keeps_single_directions_near_the_axes() -> void:
	# A corner sector is 45° wide: within 22.5° of an axis only one direction.
	pad.set_diagonals_enabled(true)
	assert_eq(pad.dpad_actions(_d(-40, -10)), [LEFT])
	assert_eq(pad.dpad_actions(_d(10, -40)), [FWD])
	assert_eq(pad.dpad_actions(_d(40, 15)), [RIGHT])


func test_sliding_on_the_dpad_changes_direction_without_lifting() -> void:
	assert_eq(pad.pointer_down(0, _d(0, -40)), [[FWD, true]])
	assert_eq(pad.pointer_move(0, _d(0, -30)), [])
	assert_eq(pad.pointer_move(0, _d(40, 0)), [[FWD, false], [RIGHT, true]])
	assert_eq(pad.pointer_up(0), [[RIGHT, false]])


func test_dpad_keeps_its_direction_outside_the_pad() -> void:
	# Like a stick: a thumb that drifts off the D-pad keeps moving the heart.
	pad.pointer_down(0, _d(0, -40))
	assert_eq(pad.pointer_move(0, _d(0, -300)), [])
	assert_eq(pad.held_actions(), [FWD])


func test_corner_slide_in_eight_way_mode() -> void:
	pad.set_diagonals_enabled(true)
	assert_eq(pad.pointer_down(0, _d(0, -40)), [[FWD, true]])
	assert_eq(pad.pointer_move(0, _d(-40, -40)), [[LEFT, true]])
	assert_eq(pad.pointer_move(0, _d(-40, 0)), [[FWD, false]])
	assert_eq(pad.held_actions(), [LEFT])


func test_switching_diagonals_while_held_updates_the_directions() -> void:
	pad.pointer_down(0, _d(-40, -40))
	assert_eq(pad.held_actions(), [FWD])
	assert_eq(pad.set_diagonals_enabled(true), [[LEFT, true]])
	assert_true(pad.diagonals_enabled())
	assert_eq(pad.set_diagonals_enabled(false), [[LEFT, false]])
	assert_eq(pad.held_actions(), [FWD])


# ------------------------------------------------------------------ pointers

func test_two_fingers_hold_two_actions() -> void:
	assert_eq(pad.pointer_down(0, _d(0, -40)), [[FWD, true]])
	assert_eq(pad.pointer_down(1, _b(OK)), [[OK, true]])
	assert_eq(pad.held_actions(), [FWD, OK])
	assert_eq(pad.pointer_up(0), [[FWD, false]])
	assert_eq(pad.held_actions(), [OK])
	assert_eq(pad.pointer_up(1), [[OK, false]])


func test_two_fingers_on_the_dpad_make_a_diagonal() -> void:
	pad.pointer_down(0, _d(0, -40))
	pad.pointer_down(1, _d(-40, 0))
	assert_eq(pad.held_actions(), [FWD, LEFT])


func test_same_action_from_two_pointers_is_counted() -> void:
	assert_eq(pad.pointer_down(0, _b(OK)), [[OK, true]])
	assert_eq(pad.pointer_down(L.MOUSE_POINTER, _b(OK)), [])
	assert_eq(pad.pointer_up(0), [])
	assert_true(pad.is_held(OK))
	assert_eq(pad.pointer_up(L.MOUSE_POINTER), [[OK, false]])


func test_pointer_starting_outside_the_pad_is_ignored() -> void:
	assert_eq(pad.pointer_down(0, Vector2(100, 100)), [])
	assert_eq(pad.pointer_move(0, L.DPAD_CENTER + Vector2(0, -40)), [])
	assert_eq(pad.pointer_move(0, _b(OK)), [])
	assert_eq(pad.pointer_up(0), [])
	assert_eq(pad.held_actions(), [])


func test_repeated_down_replaces_a_stale_pointer() -> void:
	# A lost "up" (e.g. the browser dropped it) must not leave a stuck action.
	pad.pointer_down(0, _b(OK))
	assert_eq(pad.pointer_down(0, _b(NO)), [[OK, false], [NO, true]])
	assert_eq(pad.held_actions(), [NO])


func test_release_all_lets_go_of_everything_once() -> void:
	pad.pointer_down(0, _d(40, 0))
	pad.pointer_down(1, _b(MENU))
	pad.pointer_down(2, _b(MENU))
	assert_eq(pad.release_all(), [[RIGHT, false], [MENU, false]])
	assert_eq(pad.held_actions(), [])
	assert_eq(pad.pointer_up(1), [])
	assert_eq(pad.release_all(), [])
