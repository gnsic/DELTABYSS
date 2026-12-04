class_name GameFlow
extends RefCounted
## The screen flow of the game (ROADMAP M1-T3, decision 0007): which screen is
## showing and where it may lead. Pure logic. scenes/main/main.gd shows the
## screens and asks this class before every change.
##
##   TITLE --start_run--> DUNGEON --game_over--> GAME_OVER --return_to_title--> TITLE
##   TITLE --open_input_test--> INPUT_TEST --return_to_title--> TITLE   (debug)
##   TITLE --open_maze_map--> MAZE_MAP --return_to_title--> TITLE       (debug)
##
## A request that does not fit the current screen returns false and changes
## nothing, e.g. a second tap that arrives before the title screen is gone.
## The run (RunState) lives here, so it outlives every screen: a start from the
## title begins a new run, and Game Over resets it (GDD §5.5, decision 0006).
## Tests: tests/unit/test_game_flow.gd

enum Screen { TITLE, DUNGEON, GAME_OVER, INPUT_TEST, MAZE_MAP }

var _screen := Screen.TITLE
var _run := RunState.new()


func screen() -> Screen:
	return _screen


## The run of this session. Always the same object; Game Over resets it.
func run() -> RunState:
	return _run


## Title -> dungeon. Every run starts on floor 1 with the values of GDD §7.1.
func start_run() -> bool:
	if not _move(Screen.TITLE, Screen.DUNGEON):
		return false
	_run.reset()
	return true


## Dungeon -> Game Over. Nothing of the run is kept (GDD §5.5).
func game_over() -> bool:
	if not _move(Screen.DUNGEON, Screen.GAME_OVER):
		return false
	_run.reset()
	return true


## Game Over or a debug screen -> title.
func return_to_title() -> bool:
	return (_move(Screen.GAME_OVER, Screen.TITLE) or _move(Screen.INPUT_TEST, Screen.TITLE)
			or _move(Screen.MAZE_MAP, Screen.TITLE))


## Title -> input test (debug screen of decision 0005).
func open_input_test() -> bool:
	return _move(Screen.TITLE, Screen.INPUT_TEST)


## Title -> maze map (debug screen of decision 0010).
func open_maze_map() -> bool:
	return _move(Screen.TITLE, Screen.MAZE_MAP)


func _move(from: Screen, to: Screen) -> bool:
	if _screen != from:
		return false
	_screen = to
	return true
