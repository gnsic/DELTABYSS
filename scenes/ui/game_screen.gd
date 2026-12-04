class_name GameScreen
extends Control
## Base of the full-screen screens that scenes/main/main.gd shows one at a time
## (decision 0007): title, dungeon, Game Over, maze map. Builds labels and
## buttons in game pixels (640×480) and offers "tap or confirm to continue".
## - Buttons take no keyboard focus (Enter must stay "confirm", decision 0005),
##   are at least 40×40 px (CLAUDE.md §4) and stay out of the control pad's
##   corner (decision 0005).
## - continue_after(): the prompt shows after a short pause. From then on a tap
##   on the open screen (when the finger lifts) or the confirm action (Z, Enter,
##   the pad's Z) emits `continued`, once. Other actions do nothing.
## Taps reach this node through Godot's mouse copy of the first finger; touches
## on the control pad or on a button stay there.
## Tests: tests/unit/test_screen_flow.gd

## The player tapped or pressed confirm after the prompt came up. Emitted once.
signal continued

const BG_COLOR := Color(0.02, 0.02, 0.05)
const FG_COLOR := Color(0.92, 0.92, 0.98)
const DIM_COLOR := Color(0.55, 0.55, 0.7)
const ACCENT_COLOR := Color(1.0, 0.82, 0.2)
const MIN_TOUCH_SIZE := 40.0 ## CLAUDE.md §4
const BLINK_SECONDS := 0.6 ## Half a blink of the prompt.

var _can_continue := false


## True from the moment the prompt comes up until `continued` is emitted.
func can_continue() -> bool:
	return _can_continue


func add_background() -> ColorRect:
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.mouse_filter = MOUSE_FILTER_IGNORE # Taps go to the screen itself.
	bg.set_anchors_preset(PRESET_FULL_RECT)
	add_child(bg)
	return bg


func add_label(text: String, font_size: int, color: Color, pos: Vector2, width: float,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.position = pos
	label.size = Vector2(width, font_size + 8)
	add_child(label)
	return label


## A button at `rect` (game pixels) that follows the rules above.
func add_button(text: String, rect: Rect2) -> Button:
	assert(rect.size.x >= MIN_TOUCH_SIZE and rect.size.y >= MIN_TOUCH_SIZE, "too small to tap: " + text)
	assert(not rect.intersects(ControlPadLogic.bounds()), "under the control pad: " + text)
	var button := Button.new()
	button.text = text
	button.focus_mode = FOCUS_NONE
	button.position = rect.position
	button.size = rect.size
	add_child(button)
	return button


## Hides `prompt` for `delay` seconds, then shows it blinking and lets the next
## tap or confirm emit `continued`. Input before that is ignored, so a tap meant
## for the screen before cannot skip this one.
func continue_after(delay: float, prompt: Label) -> void:
	prompt.visible = false
	gui_input.connect(_on_gui_input)
	var wait := create_tween()
	wait.tween_interval(delay)
	wait.tween_callback(_show_prompt.bind(prompt))


func _show_prompt(prompt: Label) -> void:
	_can_continue = true
	prompt.visible = true
	var blink := create_tween().set_loops()
	blink.tween_property(prompt, "modulate:a", 0.35, BLINK_SECONDS)
	blink.tween_property(prompt, "modulate:a", 1.0, BLINK_SECONDS)


func _unhandled_input(event: InputEvent) -> void:
	if _can_continue and event.is_action_pressed(InputActions.CONFIRM):
		get_viewport().set_input_as_handled()
		_continue()


func _on_gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or button.pressed:
		return
	accept_event()
	if _can_continue:
		_continue()


func _continue() -> void:
	_can_continue = false
	continued.emit()
