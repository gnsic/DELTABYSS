extends Control
## Input test screen (ROADMAP M1-T1). Every game action has a row that lights
## up while the action is held, whatever the source: keyboard, mouse or the
## on-screen control pad (autoload ControlPad, bottom right). The screen counts
## presses, times how long an action is held, shows how many actions are held
## at once and has a switch for the pad's diagonal (battle) mode.
## A debug screen: the title's "Input test" button opens it and "Back to title"
## goes back (decision 0007). It shows the build label (decision 0001).
## Texts: text/texts.csv (decision 0008). The action names (move_forward...)
## are code names, so their labels are marked as not translated.

## Asked to go back to the title.
signal back_requested

## The pad autoload is reached by node path: `--check-only` (tools/ci_check.sh)
## does not know autoload names, so `ControlPad.x` would not compile there.
const ControlPadScript := preload("res://scenes/ui/control_pad.gd")
const BG_COLOR := Color(0.02, 0.02, 0.05)
const FG_COLOR := Color(0.92, 0.92, 0.98)
const DIM_COLOR := Color(0.55, 0.55, 0.7)
const LAMP_OFF := Color(0.18, 0.18, 0.26)
const LAMP_ON := Color(1.0, 0.82, 0.2)
const LEFT := 24.0
const TEXT_WIDTH := 400.0 ## Text on the left stays clear of the pad.
const ROW_TOP := 84.0
const ROW_HEIGHT := 30.0

## [action, text key of its meaning, text key of its keys], in InputActions.ALL order.
const ROWS := [
	[InputActions.MOVE_FORWARD, "INPUT_TEST_MOVE_FORWARD", "INPUT_TEST_KEYS_UP"],
	[InputActions.MOVE_BACK, "INPUT_TEST_MOVE_BACK", "INPUT_TEST_KEYS_DOWN"],
	[InputActions.TURN_LEFT, "INPUT_TEST_TURN_LEFT", "INPUT_TEST_KEYS_LEFT"],
	[InputActions.TURN_RIGHT, "INPUT_TEST_TURN_RIGHT", "INPUT_TEST_KEYS_RIGHT"],
	[InputActions.CONFIRM, "INPUT_TEST_CONFIRM", "INPUT_TEST_KEYS_CONFIRM"],
	[InputActions.CANCEL, "INPUT_TEST_CANCEL", "INPUT_TEST_KEYS_CANCEL"],
	[InputActions.MENU, "INPUT_TEST_MENU", "INPUT_TEST_KEYS_MENU"],
]


class Row:
	var action: StringName
	var lamp: ColorRect
	var name_label: Label
	var count_label: Label
	var time_label: Label
	var held := false
	var presses := 0
	var seconds := 0.0


var _rows: Array[Row] = []
var _pad: ControlPadScript
var _together: Label
var _last_event: Label
var _diagonal_button: Button


func _ready() -> void:
	_pad = get_node(^"/root/ControlPad") as ControlPadScript
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_add_label(tr("INPUT_TEST_HEADING"), 24, FG_COLOR, Vector2(LEFT, 14), TEXT_WIDTH)
	_add_label(tr("INPUT_TEST_HELP"), 12, DIM_COLOR, Vector2(LEFT, 52), TEXT_WIDTH)
	for i in ROWS.size():
		_add_row(i)
	var below := ROW_TOP + ROWS.size() * ROW_HEIGHT + 8.0
	_together = _add_label("", 14, FG_COLOR, Vector2(LEFT, below), TEXT_WIDTH)
	_last_event = _add_label(tr("INPUT_TEST_LAST_EVENT_NONE"), 14, DIM_COLOR,
			Vector2(LEFT, below + 24.0), TEXT_WIDTH)

	_diagonal_button = Button.new()
	_diagonal_button.focus_mode = Control.FOCUS_NONE # Enter must stay "confirm".
	_diagonal_button.position = Vector2(440, 14)
	_diagonal_button.size = Vector2(176, 40)
	_diagonal_button.pressed.connect(_on_diagonal_pressed)
	add_child(_diagonal_button)
	_add_label(tr("INPUT_TEST_DIAGONAL_NOTE"), 10, DIM_COLOR, Vector2(440, 58), 176)
	_update_diagonal_text()

	var back := Button.new()
	back.name = "BackButton"
	back.text = tr("COMMON_BACK_TO_TITLE")
	back.focus_mode = Control.FOCUS_NONE # Enter must stay "confirm".
	back.position = Vector2(LEFT, 356) # Left of the pad, above the build label.
	back.size = Vector2(150, 40)
	back.pressed.connect(back_requested.emit)
	add_child(back)

	var version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	_add_label(tr("COMMON_BUILD").format({"version": version}), 12, DIM_COLOR,
			Vector2(LEFT, 408), TEXT_WIDTH)
	_add_label(tr("INPUT_TEST_PLATFORM").format({"platform": OS.get_name(), "width": 640, "height": 480}),
			12, DIM_COLOR, Vector2(LEFT, 428), TEXT_WIDTH)
	_add_label(tr("COMMON_UNOFFICIAL"), 10, DIM_COLOR, Vector2(LEFT, 452), TEXT_WIDTH)
	_refresh("")


func _exit_tree() -> void:
	_pad.diagonals_enabled = false # Leave the pad in its normal 4-way mode.


func _input(event: InputEvent) -> void:
	if event.is_action_type() and not event.is_echo():
		_refresh(_source_of(event))


func _process(delta: float) -> void:
	# Runs only while something is held: times it and notices releases that
	# came without an event (e.g. the window lost focus).
	for row in _rows:
		if row.held:
			row.seconds += delta
			row.time_label.text = tr("INPUT_TEST_SECONDS").format({"seconds": "%.1f" % row.seconds})
	_refresh("")


## `source`: text key of where the event came from, or "" for none.
func _refresh(source: String) -> void:
	var held_count := 0
	for row in _rows:
		var now := Input.is_action_pressed(row.action)
		if now != row.held:
			row.held = now
			if now:
				row.presses += 1
				row.seconds = 0.0
				row.count_label.text = tr("INPUT_TEST_PRESSES").format({"count": row.presses})
			row.lamp.color = LAMP_ON if now else LAMP_OFF
			row.name_label.add_theme_color_override("font_color", LAMP_ON if now else FG_COLOR)
			if source != "":
				_last_event.text = tr("INPUT_TEST_LAST_EVENT").format({"action": row.action,
						"state": tr("INPUT_TEST_PRESSED") if now else tr("INPUT_TEST_RELEASED"),
						"source": tr(source)})
		if row.held:
			held_count += 1
	_together.text = tr("INPUT_TEST_HELD_TOGETHER").format({"count": held_count})
	set_process(held_count > 0)


func _on_diagonal_pressed() -> void:
	_pad.diagonals_enabled = not _pad.diagonals_enabled
	_update_diagonal_text()


func _update_diagonal_text() -> void:
	_diagonal_button.text = (tr("INPUT_TEST_DIAGONAL_ON") if _pad.diagonals_enabled
			else tr("INPUT_TEST_DIAGONAL_OFF"))


func _add_row(index: int) -> void:
	var y := ROW_TOP + index * ROW_HEIGHT
	var row := Row.new()
	row.action = ROWS[index][0]
	row.lamp = ColorRect.new()
	row.lamp.color = LAMP_OFF
	row.lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.lamp.position = Vector2(LEFT, y + 3.0)
	row.lamp.size = Vector2(16, 16)
	add_child(row.lamp)
	row.name_label = _add_label(String(row.action), 14, FG_COLOR, Vector2(LEFT + 26.0, y), 140)
	row.name_label.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED # A code name, not a text.
	_add_label(tr(ROWS[index][1]), 14, DIM_COLOR, Vector2(190, y), 100)
	_add_label(tr(ROWS[index][2]), 14, DIM_COLOR, Vector2(300, y), 110)
	row.count_label = _add_label(tr("INPUT_TEST_PRESSES").format({"count": 0}), 14, DIM_COLOR,
			Vector2(420, y), 80)
	row.time_label = _add_label("", 14, DIM_COLOR, Vector2(510, y), 100)
	_rows.append(row)


func _add_label(text: String, font_size: int, color: Color, pos: Vector2, width: float) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.position = pos
	label.size = Vector2(width, font_size + 8)
	add_child(label)
	return label


## Text key of where `event` came from.
static func _source_of(event: InputEvent) -> String:
	if event is InputEventKey:
		return "INPUT_TEST_SOURCE_KEYBOARD"
	if event is InputEventAction:
		return "INPUT_TEST_SOURCE_PAD"
	return "INPUT_TEST_SOURCE_OTHER"
