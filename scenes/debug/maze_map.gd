extends GameScreen
## Debug maze map (ROADMAP M2-T2, decision 0010): the maze of a floor seen from
## above, with the start, the hole and the chests marked, so that the maze
## generator (scripts/maze/maze.gd, decision 0009) can be checked by eye.
## - "New seed" or confirm (Z): another seed, another maze.
## - "Change floor": one standard floor of each band of GDD §9.10 in turn.
## - "Path": shows or hides the way from the start to the hole.
## - "Back to title" or cancel (X): back to the title.
## Opened from the title's "Maze map" button, like the input test (decision 0007).
## What is shown and where: scripts/maze/maze_map_logic.gd. The map is drawn
## again only when it changes. Texts: text/texts.csv (decision 0008).
## Tests: tests/unit/test_maze_map_screen.gd, tests/unit/test_screen_flow.gd

## Asked to go back to the title.
signal back_requested

enum Mark { START, HOLE, CHEST }

const PANEL_LEFT := 428.0 ## Right of MazeMapLogic.AREA.
const PANEL_WIDTH := 204.0
const LEGEND_TOP := 136.0
const LEGEND_ICON := 18.0
const LEGEND_STEP := 68.0 ## From one legend item to the next.
## [mark, text key], left to right.
const LEGEND := [[Mark.START, "MAZE_MAP_START"], [Mark.HOLE, "MAZE_MAP_HOLE"], [Mark.CHEST, "MAZE_MAP_CHEST"]]
const FLOOR_COLOR := Color(0.08, 0.08, 0.15)
const WALL_COLOR := Color(0.78, 0.8, 0.95)
const PATH_COLOR := Color(0.3, 0.62, 1.0, 0.7)
const START_COLOR := Color(0.3, 0.85, 0.45)
const HOLE_COLOR := Color(0.95, 0.25, 0.3)

## Picks the seeds. Set it before the screen enters the tree (tests give one
## with a fixed seed); without one the screen makes its own, seeded at random.
var seeds: RandomNumberGenerator

var _logic: MazeMapLogic
var _show_path := false
var _canvas: Control
var _floor_info: Label
var _seed_info: Label
var _steps_info: Label
var _counts_info: Label
var _path_button: Button


func _ready() -> void:
	if seeds == null:
		seeds = RandomNumberGenerator.new()
		seeds.randomize()
	_logic = MazeMapLogic.new(seeds)
	add_background()
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.mouse_filter = MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(PRESET_FULL_RECT)
	_canvas.draw.connect(_on_canvas_draw)
	add_child(_canvas)

	add_label(tr("MAZE_MAP_HEADING"), 20, FG_COLOR, Vector2(PANEL_LEFT, 12), PANEL_WIDTH)
	_floor_info = _add_info("FloorInfo", 48.0)
	_seed_info = _add_info("SeedInfo", 68.0)
	_steps_info = _add_info("StepsInfo", 88.0)
	_counts_info = _add_info("CountsInfo", 108.0)
	for i in LEGEND.size():
		var icon := _legend_icon(i)
		add_label(tr(LEGEND[i][1]), 12, DIM_COLOR, Vector2(icon.end.x + 4.0, LEGEND_TOP),
				LEGEND_STEP - LEGEND_ICON - 4.0)

	var new_seed := add_button(tr("MAZE_MAP_NEW_SEED"), Rect2(PANEL_LEFT, 164, PANEL_WIDTH, 44))
	new_seed.name = "NewSeedButton"
	new_seed.pressed.connect(_on_new_seed)
	var next_floor := add_button(tr("MAZE_MAP_NEXT_FLOOR"), Rect2(PANEL_LEFT, 216, PANEL_WIDTH, 44))
	next_floor.name = "FloorButton"
	next_floor.pressed.connect(_on_next_floor)
	_path_button = add_button("", Rect2(PANEL_LEFT, 268, PANEL_WIDTH, 44))
	_path_button.name = "PathButton"
	_path_button.pressed.connect(_on_path_pressed)
	var back := add_button(tr("COMMON_BACK_TO_TITLE"), Rect2(12, 424, 150, 44))
	back.name = "BackButton"
	back.pressed.connect(back_requested.emit)
	add_label(tr("MAZE_MAP_KEYS"), 12, DIM_COLOR, Vector2(176, 436), 250)
	_refresh()


## The map on show: floor, seed, maze and layout.
func logic() -> MazeMapLogic:
	return _logic


## True while the way from the start to the hole is drawn.
func shows_path() -> bool:
	return _show_path


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.CONFIRM):
		get_viewport().set_input_as_handled()
		_on_new_seed()
	elif event.is_action_pressed(InputActions.CANCEL):
		get_viewport().set_input_as_handled()
		back_requested.emit()


func _on_new_seed() -> void:
	_logic.new_seed()
	_refresh()


func _on_next_floor() -> void:
	_logic.next_floor()
	_refresh()


func _on_path_pressed() -> void:
	_show_path = not _show_path
	_refresh()


func _refresh() -> void:
	var maze := _logic.maze()
	_floor_info.text = tr("MAZE_MAP_FLOOR").format({"floor": _logic.floor_number(),
			"width": maze.width(), "height": maze.height()})
	_seed_info.text = tr("MAZE_MAP_SEED").format({"seed": _logic.seed_value()})
	_steps_info.text = tr("MAZE_MAP_STEPS").format({"steps": _logic.steps_to_hole()})
	_counts_info.text = tr("MAZE_MAP_COUNTS").format({"dead_ends": maze.dead_ends().size(),
			"chests": maze.chests().size()})
	_path_button.text = tr("MAZE_MAP_PATH_ON") if _show_path else tr("MAZE_MAP_PATH_OFF")
	_canvas.queue_redraw()


func _add_info(node_name: String, y: float) -> Label:
	var label := add_label("", 14, FG_COLOR, Vector2(PANEL_LEFT, y), PANEL_WIDTH)
	label.name = node_name
	return label


## Where the icon of legend item `index` goes.
func _legend_icon(index: int) -> Rect2:
	return Rect2(PANEL_LEFT + index * LEGEND_STEP, LEGEND_TOP + 1.0, LEGEND_ICON, LEGEND_ICON)


func _on_canvas_draw() -> void:
	var maze := _logic.maze()
	_canvas.draw_rect(_logic.map_rect(), FLOOR_COLOR)
	if _show_path:
		_canvas.draw_polyline(_logic.path_points(), PATH_COLOR, maxf(2.0, roundf(_logic.cell_size() * 0.2)))
	for wall in _logic.wall_rects():
		_canvas.draw_rect(wall, WALL_COLOR)
	_draw_mark(Mark.START, _logic.cell_rect(maze.start()))
	_draw_mark(Mark.HOLE, _logic.cell_rect(maze.hole()))
	for chest in maze.chests():
		_draw_mark(Mark.CHEST, _logic.cell_rect(chest))
	for i in LEGEND.size():
		_draw_mark(LEGEND[i][0], _legend_icon(i))


## A mark in the middle of `rect` and sized to it: a cell of the map or an icon
## of the legend. Placeholder shapes until the art arrives (CLAUDE.md §5).
func _draw_mark(mark: Mark, rect: Rect2) -> void:
	var middle := rect.get_center()
	var span := rect.size.x
	match mark:
		Mark.START:
			_canvas.draw_circle(middle, span * 0.28, START_COLOR)
		Mark.HOLE:
			_canvas.draw_circle(middle, span * 0.32, Color.BLACK)
			_canvas.draw_arc(middle, span * 0.32, 0.0, TAU, 32, HOLE_COLOR, maxf(2.0, span * 0.08))
		Mark.CHEST:
			var side := roundf(span * 0.5)
			_canvas.draw_rect(Rect2((middle - Vector2(side, side) / 2.0).round(), Vector2(side, side)), ACCENT_COLOR)
