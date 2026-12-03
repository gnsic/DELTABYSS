class_name InputActions
extends RefCounted
## Names of the game's InputMap actions (project.godot [input]; GDD §3.2,
## decisions K15 and 0005). Game code listens to these actions only, never to
## raw keys, so the keyboard, the mouse and the on-screen control pad
## (scenes/ui/control_pad.gd) all drive the game the same way.
##
## In battle the arrow actions move the heart: up = MOVE_FORWARD,
## down = MOVE_BACK, left = TURN_LEFT, right = TURN_RIGHT (GDD §3.2).
## Auto-repeat while held: poll Input.is_action_pressed() with a timer of your
## own; the control pad sends no echo events (decision 0005).

const MOVE_FORWARD := &"move_forward"
const MOVE_BACK := &"move_back"
const TURN_LEFT := &"turn_left"
const TURN_RIGHT := &"turn_right"
const CONFIRM := &"confirm"
const CANCEL := &"cancel"
const MENU := &"menu"

## Every game action, in display order.
const ALL: Array[StringName] = [MOVE_FORWARD, MOVE_BACK, TURN_LEFT, TURN_RIGHT, CONFIRM, CANCEL, MENU]
