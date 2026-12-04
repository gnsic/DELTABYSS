extends Control
## The game's main scene (decision 0007). Shows one screen at a time and moves
## between them as GameFlow (scripts/flow/game_flow.gd) allows. GameFlow keeps
## the run (RunState) for the whole session, so the run outlives every screen.
## Screens only ask to move on through their signals. When GameFlow accepts a
## request, the screen changes at the end of the frame, so a screen is never
## freed inside its own signal. A request in between is refused by GameFlow.
## Screens are children of this node rather than SceneTree scenes: tests can
## run the whole flow without replacing the test runner's scene.
## Tests: tests/unit/test_screen_flow.gd

const TitleScreen := preload("res://scenes/title/title_screen.gd")
const DungeonScreen := preload("res://scenes/dungeon/dungeon_screen.gd")
const GameOverScreen := preload("res://scenes/game_over/game_over_screen.gd")
const InputTestScreen := preload("res://scenes/debug/input_test.gd")
const MazeMapScreen := preload("res://scenes/debug/maze_map.gd")
const SCENES := {
	GameFlow.Screen.TITLE: preload("res://scenes/title/title_screen.tscn"),
	GameFlow.Screen.DUNGEON: preload("res://scenes/dungeon/dungeon_screen.tscn"),
	GameFlow.Screen.GAME_OVER: preload("res://scenes/game_over/game_over_screen.tscn"),
	GameFlow.Screen.INPUT_TEST: preload("res://scenes/debug/input_test.tscn"),
	GameFlow.Screen.MAZE_MAP: preload("res://scenes/debug/maze_map.tscn"),
}

var _flow := GameFlow.new()
var _screen: Control


func _ready() -> void:
	_show_screen()


func flow() -> GameFlow:
	return _flow


## The screen on display.
func current_screen() -> Control:
	return _screen


func _request(accepted: bool) -> void:
	if accepted:
		_show_screen.call_deferred()


func _show_screen() -> void:
	if _screen != null:
		remove_child(_screen)
		_screen.queue_free()
	var scene: PackedScene = SCENES[_flow.screen()]
	_screen = scene.instantiate()
	match _flow.screen():
		GameFlow.Screen.TITLE:
			var title := _screen as TitleScreen
			title.continued.connect(func() -> void: _request(_flow.start_run()))
			title.input_test_requested.connect(func() -> void: _request(_flow.open_input_test()))
			title.maze_map_requested.connect(func() -> void: _request(_flow.open_maze_map()))
		GameFlow.Screen.DUNGEON:
			var dungeon := _screen as DungeonScreen
			dungeon.run = _flow.run()
			dungeon.game_over_requested.connect(func() -> void: _request(_flow.game_over()))
		GameFlow.Screen.GAME_OVER:
			var game_over := _screen as GameOverScreen
			game_over.continued.connect(func() -> void: _request(_flow.return_to_title()))
		GameFlow.Screen.INPUT_TEST:
			var input_test := _screen as InputTestScreen
			input_test.back_requested.connect(func() -> void: _request(_flow.return_to_title()))
		GameFlow.Screen.MAZE_MAP:
			var maze_map := _screen as MazeMapScreen
			maze_map.back_requested.connect(func() -> void: _request(_flow.return_to_title()))
	add_child(_screen)
