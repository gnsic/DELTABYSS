extends CanvasLayer
## On-screen control pad in the bottom-right corner (GDD §3.1). Autoloaded as
## ControlPad, so it is on every screen, on desktop and on phones alike.
## Touch fingers and the left mouse button become the same InputMap actions as
## the keyboard: InputEventAction events sent through Input.parse_input_event(),
## so both Input.is_action_pressed() and _input()/_unhandled_input() see them.
## Rules (layout, several fingers, D-pad): scripts/input/control_pad_logic.gd.
## Decision: docs/decisions/0005-girdi-ve-kontrol-pedi.md
## Tests: tests/unit/test_control_pad_scene.gd

const LAYER := 100 ## Above every game screen.
const FONT_SIZE := 20
const FILL := Color(0.92, 0.92, 0.98, 0.18)
const FILL_PRESSED := Color(0.92, 0.92, 0.98, 0.85)
const LINE := Color(0.92, 0.92, 0.98, 0.55)
const SYMBOL := Color(0.92, 0.92, 0.98, 0.9)
const SYMBOL_PRESSED := Color(0.02, 0.02, 0.05)
const DIRECTIONS: Array[StringName] = [
	InputActions.MOVE_FORWARD, InputActions.MOVE_BACK,
	InputActions.TURN_LEFT, InputActions.TURN_RIGHT,
]
const RELEASE_ON: Array[int] = [
	NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
	NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_EXIT_TREE,
]

## When true, a D-pad corner presses two directions. Battle code turns it on
## for the heart and off again afterwards (decision 0005, K12).
var diagonals_enabled: bool:
	get:
		return _logic.diagonals_enabled()
	set(value):
		_emit(_logic.set_diagonals_enabled(value))
		_redraw()

var _logic := ControlPadLogic.new()
var _area: Control


func _ready() -> void:
	layer = LAYER
	var bounds := ControlPadLogic.bounds()
	_area = Control.new()
	_area.name = "Area"
	_area.position = bounds.position
	_area.size = bounds.size
	_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_area.gui_input.connect(_on_area_gui_input)
	_area.draw.connect(_on_area_draw)
	add_child(_area)
	visibility_changed.connect(_on_visibility_changed)


## Lets go of every action that the pad holds.
func release_all() -> void:
	_emit(_logic.release_all())


func _notification(what: int) -> void:
	if what in RELEASE_ON:
		release_all()


func _input(event: InputEvent) -> void:
	# Light the pad for actions from any source, e.g. the keyboard.
	if not event.is_action_type():
		return
	for action in InputActions.ALL:
		if event.is_action(action):
			_redraw()
			return


func _on_area_gui_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return # Godot's mouse copy of the first finger; the touch itself counts.
	var changes := []
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			changes = _logic.pointer_down(touch.index, _to_screen(touch.position))
		else:
			changes = _logic.pointer_up(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		changes = _logic.pointer_move(drag.index, _to_screen(drag.position))
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			changes = _logic.pointer_down(ControlPadLogic.MOUSE_POINTER, _to_screen(button.position))
		else:
			changes = _logic.pointer_up(ControlPadLogic.MOUSE_POINTER)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		changes = _logic.pointer_move(ControlPadLogic.MOUSE_POINTER, _to_screen(motion.position))
	else:
		return
	_area.accept_event()
	_emit(changes)


func _on_visibility_changed() -> void:
	if not visible:
		release_all()


func _to_screen(local_pos: Vector2) -> Vector2:
	return _area.get_global_transform_with_canvas() * local_pos


func _emit(changes: Array) -> void:
	for change: Array in changes:
		var ev := InputEventAction.new()
		ev.action = change[0]
		ev.pressed = change[1]
		ev.strength = 1.0 if ev.pressed else 0.0
		Input.parse_input_event(ev)
	if not changes.is_empty():
		_redraw()


func _redraw() -> void:
	if _area and _area.is_inside_tree():
		_area.queue_redraw()


func _on_area_draw() -> void:
	# Draw in screen coordinates, the space of the layout constants.
	_area.draw_set_transform(-_area.position)
	var cell := Vector2(ControlPadLogic.DPAD_CELL, ControlPadLogic.DPAD_CELL)
	_area.draw_rect(Rect2(ControlPadLogic.DPAD_CENTER - cell / 2.0, cell).grow(-1.0), FILL)
	for action in DIRECTIONS:
		_draw_arm(action)
	if diagonals_enabled:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_area.draw_circle(ControlPadLogic.DPAD_CENTER + corner * cell, 4.0, LINE)
	for i in ControlPadLogic.BUTTONS.size():
		_draw_button(i)


func _draw_arm(action: StringName) -> void:
	var rect := ControlPadLogic.dpad_arm_rect(action).grow(-1.0)
	var lit := Input.is_action_pressed(action)
	_area.draw_rect(rect, FILL_PRESSED if lit else FILL)
	_area.draw_rect(rect, LINE, false, 1.0)
	# A triangle that points away from the D-pad centre.
	var dir := (rect.get_center() - ControlPadLogic.DPAD_CENTER).normalized()
	var side := Vector2(-dir.y, dir.x)
	var tip := rect.get_center() + dir * 9.0
	var base := rect.get_center() - dir * 6.0
	var arrow := PackedVector2Array([tip, base + side * 9.0, base - side * 9.0])
	_area.draw_colored_polygon(arrow, SYMBOL_PRESSED if lit else SYMBOL)


func _draw_button(index: int) -> void:
	var action: StringName = ControlPadLogic.BUTTONS[index][0]
	var label: String = ControlPadLogic.BUTTONS[index][1]
	var centre := ControlPadLogic.button_center(index)
	var radius := ControlPadLogic.BUTTON_DIAMETER / 2.0
	var lit := Input.is_action_pressed(action)
	_area.draw_circle(centre, radius, FILL_PRESSED if lit else FILL)
	_area.draw_arc(centre, radius, 0.0, TAU, 40, LINE, 1.0)
	var font := ThemeDB.fallback_font
	var baseline := centre.y + (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
	_area.draw_string(font, Vector2(centre.x - radius, baseline), label,
			HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, FONT_SIZE, SYMBOL_PRESSED if lit else SYMBOL)
