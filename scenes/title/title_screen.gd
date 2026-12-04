extends GameScreen
## Title screen (ROADMAP M1-T3, decision 0007): "Tap to start". A tap
## outside the control pad, or confirm (Z, Enter, the pad's Z), starts a run
## through `continued`.
## The tap also unlocks sound: browsers let a page play sound only after the
## player first touches it, and Godot's web build resumes the audio context on
## every tap, click and key press. Nothing plays before this screen is passed.
## Shows the build label (decision 0001) and the "not official" line
## (CLAUDE.md §5). Two small debug buttons, top right: "Input test" opens the
## input test screen (decision 0005), "Maze map" the maze map (decision 0010).
## Texts: text/texts.csv (decision 0008).

## Asked for the input test screen.
signal input_test_requested
## Asked for the maze map.
signal maze_map_requested

## Seconds before the prompt shows and a tap counts, so that the second tap of a
## double tap on the screen before does not start a run at once.
const PROMPT_DELAY := 0.5
const TEXT_LEFT := 24.0
const TEXT_WIDTH := 400.0 ## Bottom lines end before the control pad.


func _ready() -> void:
	add_background()
	add_label(tr("TITLE_NAME"), 56, FG_COLOR, Vector2(0, 108), 640, HORIZONTAL_ALIGNMENT_CENTER)
	var prompt := add_label(tr("TITLE_PROMPT"), 24, ACCENT_COLOR, Vector2(0, 236), 640,
			HORIZONTAL_ALIGNMENT_CENTER)
	prompt.name = "Prompt"
	add_label(tr("TITLE_KEYBOARD_HINT"), 12, DIM_COLOR, Vector2(0, 276), 640, HORIZONTAL_ALIGNMENT_CENTER)
	var version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	add_label(tr("COMMON_BUILD").format({"version": version}), 12, DIM_COLOR,
			Vector2(TEXT_LEFT, 426), TEXT_WIDTH)
	add_label(tr("COMMON_UNOFFICIAL"), 10, DIM_COLOR, Vector2(TEXT_LEFT, 450), TEXT_WIDTH)
	var input_test := add_button(tr("TITLE_INPUT_TEST"), Rect2(508, 12, 120, 40))
	input_test.name = "InputTestButton"
	input_test.pressed.connect(input_test_requested.emit)
	var maze_map := add_button(tr("TITLE_MAZE_MAP"), Rect2(508, 60, 120, 40))
	maze_map.name = "MazeMapButton"
	maze_map.pressed.connect(maze_map_requested.emit)
	continue_after(PROMPT_DELAY, prompt)
