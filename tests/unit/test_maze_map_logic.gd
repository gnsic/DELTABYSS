extends GutTest
## MazeMapLogic (scripts/maze/maze_map_logic.gd): the debug maze map of ROADMAP
## M2-T2 and decision 0010 without its nodes.
## - The map shows the maze the game makes for a floor and a seed, one standard
##   floor of each band of GDD §9.10, and a new seed is never the one on show.
## - The layout: square cells of whole pixels inside the map's area, clear of
##   the control pad; one wall on every closed side of the maze and none on a
##   passage; the marks and the path in their cells.
## Walls are checked against the closed sides that the test works out itself.

const NORTH := Maze.Dir.NORTH
const EAST := Maze.Dir.EAST
const SOUTH := Maze.Dir.SOUTH
const WEST := Maze.Dir.WEST
const DIRS: Array[Maze.Dir] = [NORTH, EAST, SOUTH, WEST]
## GDD §9.10, one row per band: [first standard floor, width, height]. Floor 45
## is a shop floor (GDD §8.1), so the map shows floor 46 for its band.
const BANDS := [[1, 10, 10], [12, 10, 11], [23, 10, 11], [34, 11, 11], [46, 11, 12], [56, 11, 12]]
const SCREEN := Rect2(0, 0, 640, 480) ## GDD §11
## Cells smaller than this would be hard to read on a phone.
const MIN_CELL := 32.0


## A map whose seeds come from an rng with the seed `picker_seed`.
func _map(picker_seed: int) -> MazeMapLogic:
	var seeds := RandomNumberGenerator.new()
	seeds.seed = picker_seed
	return MazeMapLogic.new(seeds)


func _generate(floor_number: int, seed_value: int) -> Maze:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return Maze.generate(floor_number, rng)


## Everything that tells two mazes apart: the open sides of every cell, the
## start, the hole and the chests.
func _fingerprint(maze: Maze) -> String:
	var text := "%dx%d " % [maze.width(), maze.height()]
	for y in maze.height():
		for x in maze.width():
			var mask := 0
			for dir in DIRS:
				if maze.is_open(Vector2i(x, y), dir):
					mask |= 1 << dir
			text += "%x" % mask
	return text + " %s %s %s" % [maze.start(), maze.hole(), maze.chests()]


func _where(map: MazeMapLogic) -> String:
	return "floor %d, seed %d" % [map.floor_number(), map.seed_value()]


## The closed sides of the maze as edges of the grid, each once: "h x y" is the
## edge along the top of cell (x, y), "v x y" the edge along its left side. The
## border below the last row is "h x height", right of the last column "v width y".
func _closed_edges(maze: Maze) -> Dictionary:
	var edges := {}
	for y in maze.height():
		for x in maze.width():
			var cell := Vector2i(x, y)
			if not maze.is_open(cell, NORTH):
				edges["h %d %d" % [x, y]] = true
			if not maze.is_open(cell, SOUTH):
				edges["h %d %d" % [x, y + 1]] = true
			if not maze.is_open(cell, WEST):
				edges["v %d %d" % [x, y]] = true
			if not maze.is_open(cell, EAST):
				edges["v %d %d" % [x + 1, y]] = true
	return edges


## The grid edge that a wall rectangle covers, written as in _closed_edges, or
## what is wrong with the rectangle. A wall covers one cell side and reaches
## half its width beyond both ends, so that the corners close.
func _edge_of(map: MazeMapLogic, wall: Rect2) -> String:
	var cell := map.cell_size()
	var thick := MazeMapLogic.WALL_WIDTH
	var corner := (wall.position + Vector2(thick, thick) / 2.0 - map.map_rect().position) / cell
	if corner != corner.round():
		return "off the grid: %s" % wall
	if wall.size == Vector2(cell + thick, thick):
		return "h %d %d" % [int(corner.x), int(corner.y)]
	if wall.size == Vector2(thick, cell + thick):
		return "v %d %d" % [int(corner.x), int(corner.y)]
	return "not one side of a cell: %s" % wall


# ------------------------------------------------------------------ the maze on show

func test_change_floor_shows_one_standard_floor_of_each_band() -> void:
	var floors: Array[int] = []
	for band: Array in BANDS:
		floors.append(band[0])
		assert_eq(Balance.floor_type(band[0]), Balance.FloorType.STANDARD, "floor %d" % band[0])
	assert_eq(MazeMapLogic.band_floors(), floors)
	var map := _map(1)
	var seed_value := map.seed_value()
	for band: Array in BANDS:
		assert_eq(map.floor_number(), band[0])
		assert_eq([map.maze().width(), map.maze().height()], [band[1], band[2]], "size on floor %d" % band[0])
		assert_eq(map.seed_value(), seed_value, "floor %d: the seed stays" % band[0])
		map.next_floor()
	assert_eq(map.floor_number(), 1, "after the last band, floor 1 again")


func test_the_map_shows_the_maze_the_game_makes_for_the_floor_and_the_seed() -> void:
	var map := _map(5)
	for i in 8:
		var made := _generate(map.floor_number(), map.seed_value())
		assert_eq(_fingerprint(map.maze()), _fingerprint(made), _where(map))
		if i % 2 == 0:
			map.new_seed()
		else:
			map.next_floor()


func test_a_new_seed_shows_a_new_maze() -> void:
	var map := _map(3)
	var problems: Array[String] = []
	for i in 300:
		var seed_before := map.seed_value()
		var maze_before := _fingerprint(map.maze())
		map.new_seed()
		var seed_now := map.seed_value()
		if seed_now == seed_before or seed_now < 0 or seed_now >= MazeMapLogic.SEED_COUNT:
			problems.append("press %d: seed %d after %d" % [i, seed_now, seed_before])
		elif _fingerprint(map.maze()) == maze_before:
			problems.append("press %d: seed %d shows the maze of %d" % [i, seed_now, seed_before])
	assert_eq(problems, [])
	assert_eq(map.floor_number(), 1, "the floor stays")


func test_a_pick_never_stands_for_the_seed_on_show() -> void:
	# new_seed() picks one of SEED_COUNT - 1 numbers: every seed but the one on
	# show, each exactly once. Picks below that seed keep their number, the
	# others move one up.
	var last := MazeMapLogic.SEED_COUNT - 1
	var rows := [ # [seed on show, pick, new seed]
		[0, 0, 1], [0, last - 1, last],
		[last, 0, 0], [last, last - 1, last - 1],
		[500, 0, 0], [500, 499, 499], [500, 500, 501], [500, last - 1, last],
	]
	for row: Array in rows:
		assert_eq(MazeMapLogic.seed_after(row[0], row[1]), row[2], "seed %d, pick %d" % [row[0], row[1]])


func test_the_same_picker_seed_gives_the_same_maps() -> void:
	# Only the rng given to the map picks its seeds: the global random state
	# changes in between and must not matter (CLAUDE.md §4).
	seed(1)
	var first := _map(11)
	seed(2)
	randi()
	var second := _map(11)
	for i in 5:
		assert_eq(second.seed_value(), first.seed_value(), "press %d: seed" % i)
		assert_eq(_fingerprint(second.maze()), _fingerprint(first.maze()), "press %d: maze" % i)
		seed(i)
		first.new_seed()
		seed(i + 100)
		randi()
		second.new_seed()
	randomize()


# ------------------------------------------------------------------ layout

func test_the_map_area_is_on_the_screen_and_clear_of_the_control_pad() -> void:
	var area := MazeMapLogic.AREA
	assert_true(SCREEN.encloses(area), "on the screen: %s" % area)
	assert_false(area.intersects(ControlPadLogic.bounds()), "clear of the control pad: %s" % area)


func test_every_maze_fits_its_area_with_square_cells_of_whole_pixels() -> void:
	var area := MazeMapLogic.AREA
	var map := _map(2)
	for band: Array in BANDS:
		var where := _where(map)
		var cell := map.cell_size()
		var rect := map.map_rect()
		assert_eq(cell, roundf(cell), "%s: whole pixels" % where)
		assert_gte(cell, MIN_CELL, "%s: big enough for a phone" % where)
		assert_eq(rect.size, Vector2(band[1], band[2]) * cell, "%s: square cells" % where)
		assert_eq(rect.position, rect.position.round(), "%s: on whole pixels" % where)
		assert_true(area.encloses(rect.grow(MazeMapLogic.WALL_WIDTH / 2.0)), "%s: inside the area with its walls" % where)
		var margins := [rect.position.x - area.position.x, area.end.x - rect.end.x,
				rect.position.y - area.position.y, area.end.y - rect.end.y]
		assert_almost_eq(margins[0], margins[1], 1.0, "%s: centred across" % where)
		assert_almost_eq(margins[2], margins[3], 1.0, "%s: centred up and down" % where)
		map.next_floor()


func test_every_closed_side_has_one_wall_and_no_passage_has_one() -> void:
	var map := _map(9)
	for band: Array in BANDS:
		for i in 3:
			var where := _where(map)
			var walls := {}
			var problems: Array[String] = []
			for wall in map.wall_rects():
				var edge := _edge_of(map, wall)
				if walls.has(edge):
					problems.append("twice: " + edge)
				walls[edge] = true
			var closed := _closed_edges(map.maze())
			for edge: String in closed:
				if not walls.has(edge):
					problems.append("no wall on the closed side " + edge)
			for edge: String in walls:
				if not closed.has(edge):
					problems.append("a wall on " + edge)
			assert_eq(problems, [], where)
			map.new_seed()
		map.next_floor()


func test_the_marks_and_the_path_sit_in_their_cells() -> void:
	var map := _map(4)
	for band: Array in BANDS:
		var where := _where(map)
		var maze := map.maze()
		var cell := map.cell_size()
		var origin := map.map_rect().position
		var square := func(c: Vector2i) -> Rect2: return Rect2(origin + Vector2(c) * cell, Vector2(cell, cell))
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(maze.width() - 1, maze.height() - 1)]:
			assert_eq(map.cell_rect(corner), square.call(corner), "%s: cell %s" % [where, corner])
		# One mark of the right kind on the start, the hole and every chest.
		var marks := [[MazeMapLogic.Mark.START, square.call(maze.start())],
				[MazeMapLogic.Mark.HOLE, square.call(maze.hole())]]
		for chest in maze.chests():
			marks.append([MazeMapLogic.Mark.CHEST, square.call(chest)])
		assert_eq(map.marks(), marks, "%s: marks" % where)
		var way := maze.path_between(maze.start(), maze.hole())
		var points := map.path_points()
		assert_eq(map.steps_to_hole(), way.size() - 1, "%s: steps" % where)
		assert_eq(points.size(), way.size(), "%s: one point per cell on the way" % where)
		for i in mini(points.size(), way.size()):
			assert_eq(points[i], map.cell_rect(way[i]).get_center(), "%s: point %d" % [where, i])
		map.next_floor()
