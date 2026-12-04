extends GameScreen
## The dungeon. A placeholder until the maze view arrives (M3): it shows the run
## and has test buttons for the screen flow (ROADMAP M1-T3, decision 0007).
## - "Go down a floor (test)": one floor down, up to the last DEMO floor. Until
##   the holes arrive (M4-T3).
## - "Game Over (test)": asks for Game Over. Until HP 0 does it (M7-T3).
## The run belongs to GameFlow (scenes/main/main.gd), so it outlives this screen.
## Texts: text/texts.csv (decision 0008).

## Asked for Game Over.
signal game_over_requested

## The run of the session. Main sets it before the screen enters the tree.
var run: RunState

var _info: Label
var _descend_button: Button


func _ready() -> void:
	if run == null:
		run = RunState.new() # The scene on its own, e.g. opened in the editor.
	add_background()
	add_label(tr("DUNGEON_HEADING"), 28, FG_COLOR, Vector2(24, 24), 400)
	add_label(tr("DUNGEON_NOTE"), 12, DIM_COLOR, Vector2(24, 64), 400)
	_info = add_label("", 18, FG_COLOR, Vector2(24, 108), 400)
	_info.name = "RunInfo"
	_descend_button = add_button(tr("DUNGEON_DESCEND_TEST"), Rect2(24, 164, 220, 44))
	_descend_button.name = "DescendButton"
	_descend_button.pressed.connect(_on_descend_pressed)
	var game_over := add_button(tr("DUNGEON_GAME_OVER_TEST"), Rect2(24, 224, 220, 44))
	game_over.name = "GameOverButton"
	game_over.pressed.connect(game_over_requested.emit)
	_refresh()


func _on_descend_pressed() -> void:
	if run.floor_number() < Balance.DEMO_FLOOR_COUNT:
		run.descend()
	_refresh()


func _refresh() -> void:
	_info.text = tr("DUNGEON_RUN_INFO").format({"floor": run.floor_number(), "level": run.level(),
			"hp": run.hp(), "max_hp": run.max_hp(), "gold": run.gold()})
	_descend_button.disabled = run.floor_number() >= Balance.DEMO_FLOOR_COUNT
