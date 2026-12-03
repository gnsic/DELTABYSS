class_name ControlPadLogic
extends RefCounted
## Rules of the on-screen control pad (GDD §3.1, §3.2; decision 0005), free of
## nodes so that they can be unit tested. Positions are game pixels (640×480).
## scenes/ui/control_pad.gd feeds pointer events in (every touch finger and the
## mouse is one pointer) and turns the returned changes into InputEventAction
## events.
##
## - A pointer binds to what it first touches: an action button or the D-pad.
##   A pointer that goes down anywhere else is ignored until it lifts.
## - An action button stays pressed until its pointer lifts, even if it slides off.
## - The D-pad works like a stick: the direction is the angle from the D-pad
##   centre, also outside the D-pad, except inside a small dead zone. 4-way by
##   default (the larger axis wins, a tie goes to the vertical axis). With
##   diagonals enabled (battle only, decision K12) a corner presses two directions.
## - Several pointers may hold the same action; it is released when the last
##   one lets go.
## Every mutating method returns the changes it caused, releases first:
## [[action: StringName, pressed: bool], ...].
## Tests: tests/unit/test_control_pad_logic.gd

## Pointer id of the mouse (touch indices are 0 or more).
const MOUSE_POINTER := -1

# ---- Layout. All sizes live here; the scene draws from these values.
const VIEW_WIDTH := 640.0 ## GDD §11
const VIEW_HEIGHT := 480.0
const MARGIN := 8.0 ## Space between the pad and the screen edges.
const DPAD_CELL := 48.0 ## One arm of the cross.
const DPAD_SIZE := DPAD_CELL * 3.0
const DPAD_CENTER_X := VIEW_WIDTH - MARGIN - DPAD_SIZE / 2.0
const DPAD_CENTER_Y := VIEW_HEIGHT - MARGIN - DPAD_SIZE / 2.0
const DPAD_CENTER := Vector2(DPAD_CENTER_X, DPAD_CENTER_Y)
const DEAD_ZONE_RADIUS := 12.0 ## No direction this close to the D-pad centre.
const BUTTON_DIAMETER := 44.0
const COLUMN_GAP := 8.0 ## Between the button column and the D-pad.
const BUTTON_COLUMN_X := DPAD_CENTER_X - DPAD_SIZE / 2.0 - COLUMN_GAP - BUTTON_DIAMETER / 2.0
## Touch areas reach this far beyond the drawn shapes on every side.
const TOUCH_SLOP := 3.0
## Centre distance of the buttons: their touch areas meet without overlapping.
const BUTTON_PITCH := BUTTON_DIAMETER + 2.0 * TOUCH_SLOP
## tan(22.5°). With diagonals on, each corner sector is 45° wide.
const DIAGONAL_SLOPE := 0.41421356

## Action buttons from top to bottom: [action, label] (key names of GDD §3.2).
const BUTTONS := [
	[InputActions.MENU, "C"],
	[InputActions.CANCEL, "X"],
	[InputActions.CONFIRM, "Z"],
]


class PointerState:
	var on_dpad := false
	var position := Vector2.ZERO
	var actions: Array[StringName] = []


var _diagonals := false
var _pointers := {} ## pointer id (int) -> PointerState
var _holders := {} ## action (StringName) -> number of pointers holding it


static func dpad_rect() -> Rect2:
	var size := Vector2(DPAD_SIZE, DPAD_SIZE)
	return Rect2(DPAD_CENTER - size / 2.0, size)


static func dpad_touch_rect() -> Rect2:
	return dpad_rect().grow(TOUCH_SLOP)


## Drawn square of the D-pad arm for a direction action.
static func dpad_arm_rect(action: StringName) -> Rect2:
	var offset := Vector2.ZERO
	match action:
		InputActions.MOVE_FORWARD:
			offset = Vector2.UP
		InputActions.MOVE_BACK:
			offset = Vector2.DOWN
		InputActions.TURN_LEFT:
			offset = Vector2.LEFT
		InputActions.TURN_RIGHT:
			offset = Vector2.RIGHT
	var size := Vector2(DPAD_CELL, DPAD_CELL)
	return Rect2(DPAD_CENTER + offset * DPAD_CELL - size / 2.0, size)


static func button_center(index: int) -> Vector2:
	var middle := (BUTTONS.size() - 1) / 2.0
	return Vector2(BUTTON_COLUMN_X, DPAD_CENTER_Y + (index - middle) * BUTTON_PITCH)


static func button_touch_rect(index: int) -> Rect2:
	var size := Vector2(BUTTON_DIAMETER, BUTTON_DIAMETER)
	return Rect2(button_center(index) - size / 2.0, size).grow(TOUCH_SLOP)


## Smallest rectangle that holds every touch area.
static func bounds() -> Rect2:
	var rect := dpad_touch_rect()
	for i in BUTTONS.size():
		rect = rect.merge(button_touch_rect(i))
	return rect


## Action of the button under pos, or &"" if there is none.
static func button_at(pos: Vector2) -> StringName:
	for i in BUTTONS.size():
		if button_touch_rect(i).has_point(pos):
			return BUTTONS[i][0]
	return &""


## True if a pointer that goes down at pos is taken by the pad.
static func contains(pos: Vector2) -> bool:
	return button_at(pos) != &"" or dpad_touch_rect().has_point(pos)


func diagonals_enabled() -> bool:
	return _diagonals


## Turns the 8-way D-pad on or off. Pointers already on the D-pad follow at once.
func set_diagonals_enabled(enabled: bool) -> Array:
	_diagonals = enabled
	var changes := []
	for id: int in _pointers:
		var p: PointerState = _pointers[id]
		if p.on_dpad:
			changes.append_array(_rebind(p, dpad_actions(p.position)))
	return changes


## Directions the D-pad gives for a pointer at pos (vertical first).
func dpad_actions(pos: Vector2) -> Array[StringName]:
	var none: Array[StringName] = []
	var d := pos - DPAD_CENTER
	if d.length_squared() < DEAD_ZONE_RADIUS * DEAD_ZONE_RADIUS:
		return none
	var horizontal := InputActions.TURN_LEFT if d.x < 0.0 else InputActions.TURN_RIGHT
	var vertical := InputActions.MOVE_FORWARD if d.y < 0.0 else InputActions.MOVE_BACK
	var ax := absf(d.x)
	var ay := absf(d.y)
	var result: Array[StringName] = []
	if not _diagonals:
		result.append(horizontal if ax > ay else vertical)
	elif ay < ax * DIAGONAL_SLOPE:
		result.append(horizontal)
	elif ax < ay * DIAGONAL_SLOPE:
		result.append(vertical)
	else:
		result.append_array([vertical, horizontal])
	return result


func pointer_down(id: int, pos: Vector2) -> Array:
	var changes := pointer_up(id) # A repeated down replaces a stale binding.
	var button := button_at(pos)
	var wanted: Array[StringName] = []
	if button != &"":
		wanted.append(button)
	elif dpad_touch_rect().has_point(pos):
		wanted = dpad_actions(pos)
	else:
		return changes
	var p := PointerState.new()
	p.on_dpad = button == &""
	p.position = pos
	_pointers[id] = p
	changes.append_array(_rebind(p, wanted))
	return changes


func pointer_move(id: int, pos: Vector2) -> Array:
	var p: PointerState = _pointers.get(id)
	if p == null or not p.on_dpad:
		return []
	p.position = pos
	return _rebind(p, dpad_actions(pos))


func pointer_up(id: int) -> Array:
	var p: PointerState = _pointers.get(id)
	if p == null:
		return []
	_pointers.erase(id)
	var none: Array[StringName] = []
	return _rebind(p, none)


## Lets go of everything, e.g. when the window loses focus.
func release_all() -> Array:
	var changes := []
	for id: int in _pointers.keys():
		changes.append_array(pointer_up(id))
	return changes


func is_held(action: StringName) -> bool:
	return _holders.has(action)


## Actions the pad holds now, in InputActions.ALL order.
func held_actions() -> Array[StringName]:
	var held: Array[StringName] = []
	for action in InputActions.ALL:
		if is_held(action):
			held.append(action)
	return held


func _rebind(p: PointerState, actions: Array[StringName]) -> Array:
	var changes := []
	for action in p.actions:
		if action not in actions:
			_holders[action] -= 1
			if _holders[action] == 0:
				_holders.erase(action)
				changes.append([action, false])
	for action in actions:
		if action not in p.actions:
			if not _holders.has(action):
				changes.append([action, true])
			_holders[action] = _holders.get(action, 0) + 1
	p.actions = actions
	return changes
