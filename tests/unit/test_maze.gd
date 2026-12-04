extends GutTest
## Maze (scripts/maze/maze.gd) against GDD §4.2 and §9.10 and decision 0009:
## the maze of a standard floor is a perfect maze (exactly one path between two
## cells) of the band's size, the start is a corner, the hole is on the cell
## farthest from the start, and the chests are on dead ends. path_between()
## gives the way between two cells (the debug map of M2-T2 draws it).
## The generated mazes are checked with a breadth-first search and a direction
## table written here, so the checks do not trust the code they check.

const NORTH := Maze.Dir.NORTH
const EAST := Maze.Dir.EAST
const SOUTH := Maze.Dir.SOUTH
const WEST := Maze.Dir.WEST
const DIRS: Array[Maze.Dir] = [NORTH, EAST, SOUTH, WEST]
## One step towards each direction: y grows to the south (decision 0009).
const STEP := {NORTH: Vector2i(0, -1), EAST: Vector2i(1, 0), SOUTH: Vector2i(0, 1), WEST: Vector2i(-1, 0)}

# GDD §9.10, one standard floor per band (GDD §8.1: not a shop or a boss floor):
# [floor, width, height, chests_min, chests_max]
const BANDS := [
	[1, 10, 10, 2, 3], [12, 10, 11, 2, 2], [23, 10, 11, 3, 3],
	[34, 11, 11, 3, 3], [46, 11, 12, 4, 4], [56, 11, 12, 4, 4],
]
## Seeds per band: 6 × 40 = 240 mazes, made once for the whole file.
const SEEDS := 40

## [floor, seed, maze, band row of BANDS] for every band and seed.
var _mazes: Array = []


func before_all() -> void:
	for band: Array in BANDS:
		for seed_value in SEEDS:
			_mazes.append([band[0], seed_value, _generate(band[0], seed_value), band])


func _generate(floor_number: int, seed_value: int) -> Maze:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return Maze.generate(floor_number, rng)


## Steps from `from` to every cell it can reach along open passages.
func _distances(maze: Maze, from: Vector2i) -> Dictionary:
	var dist := {from: 0}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for dir in DIRS:
			var next: Vector2i = cell + STEP[dir]
			if maze.is_open(cell, dir) and not dist.has(next):
				dist[next] = dist[cell] + 1
				queue.append(next)
	return dist


## Every cell of the grid, row by row.
func _cells(maze: Maze) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in maze.height():
		for x in maze.width():
			cells.append(Vector2i(x, y))
	return cells


func _open_sides(maze: Maze, cell: Vector2i) -> int:
	var count := 0
	for dir in DIRS:
		if maze.is_open(cell, dir):
			count += 1
	return count


## Each passage joins two cells, so it is counted from both of its sides.
@warning_ignore("integer_division")
func _passage_count(maze: Maze) -> int:
	var sides := 0
	for cell in _cells(maze):
		sides += _open_sides(maze, cell)
	return sides / 2


## Everything that tells two mazes apart: the open sides of every cell, the
## start, the hole and the chests.
func _fingerprint(maze: Maze) -> String:
	var text := "%dx%d " % [maze.width(), maze.height()]
	for cell in _cells(maze):
		var mask := 0
		for dir in DIRS:
			if maze.is_open(cell, dir):
				mask |= 1 << dir
		text += "%x" % mask
	return text + " %s %s %s" % [maze.start(), maze.hole(), maze.chests()]


func _where(row: Array) -> String:
	return "floor %d, seed %d" % [row[0], row[1]]


## The direction from `cell` to `next`, or -1 when they are not neighbors.
func _dir_between(cell: Vector2i, next: Vector2i) -> int:
	for dir in DIRS:
		if cell + STEP[dir] == next:
			return dir
	return -1


## A 3×3 maze from a list of [cell, direction] passages.
func _hand_made(passages: Array) -> Maze:
	var maze := Maze.new(3, 3)
	for passage: Array in passages:
		maze.open_passage(passage[0], passage[1])
	return maze


## 3×3, one corridor: (0,0) → (2,0), down to (2,1) → (0,1), down to (0,2) → (2,2).
func _snake() -> Maze:
	return _hand_made([
		[Vector2i(0, 0), EAST], [Vector2i(1, 0), EAST], [Vector2i(2, 0), SOUTH],
		[Vector2i(2, 1), WEST], [Vector2i(1, 1), WEST], [Vector2i(0, 1), SOUTH],
		[Vector2i(0, 2), EAST], [Vector2i(1, 2), EAST],
	])


## 3×3, a corridor down the middle column with a short branch to each side.
func _comb() -> Maze:
	var passages := [[Vector2i(1, 0), SOUTH], [Vector2i(1, 1), SOUTH]]
	for y in 3:
		passages.append([Vector2i(1, y), WEST])
		passages.append([Vector2i(1, y), EAST])
	return _hand_made(passages)


# ------------------------------------------------------------------ the grid

func test_a_new_grid_has_a_wall_on_every_side() -> void:
	var maze := Maze.new(4, 3)
	assert_eq([maze.width(), maze.height()], [4, 3])
	for cell in _cells(maze):
		assert_eq(_open_sides(maze, cell), 0, "%s" % cell)
	assert_eq(maze.dead_ends(), [], "no cell has an open side")


func test_cells_are_inside_the_grid() -> void:
	var maze := Maze.new(4, 3)
	for cell: Vector2i in [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 2), Vector2i(3, 2)]:
		assert_true(maze.has_cell(cell), "%s" % cell)
	for cell: Vector2i in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(4, 0), Vector2i(0, 3)]:
		assert_false(maze.has_cell(cell), "%s" % cell)


func test_a_passage_is_open_from_both_sides() -> void:
	var maze := Maze.new(3, 3)
	var middle := Vector2i(1, 1)
	maze.open_passage(middle, EAST)
	assert_true(maze.is_open(middle, EAST))
	assert_true(maze.is_open(Vector2i(2, 1), WEST), "the other side")
	maze.open_passage(Vector2i(1, 0), SOUTH)
	assert_true(maze.is_open(middle, NORTH), "opened from the cell above")
	assert_false(maze.is_open(middle, SOUTH))
	assert_false(maze.is_open(middle, WEST))
	assert_eq(_open_sides(maze, middle), 2)
	assert_eq(_passage_count(maze), 2)


func test_directions_go_round_clockwise() -> void:
	# Turning right is the next direction (decision 0009).
	for dir in DIRS:
		var right: Maze.Dir = DIRS[(dir + 1) % 4]
		assert_eq(STEP[right], Vector2i(-STEP[dir].y, STEP[dir].x), "right of %d" % dir)
		assert_eq(Maze.neighbor(Vector2i(5, 5), dir), Vector2i(5, 5) + STEP[dir], "step %d" % dir)
		assert_eq(STEP[Maze.opposite(dir)], -STEP[dir], "opposite of %d" % dir)
	assert_eq(Maze.neighbor(Vector2i(2, 2), NORTH), Vector2i(2, 1), "north is up (y - 1)")


# ------------------------------------------------------------------ dead ends and the farthest cell

func test_dead_ends_are_cells_with_one_open_side() -> void:
	assert_eq(_snake().dead_ends(), [Vector2i(0, 0), Vector2i(2, 2)], "the two ends of the corridor")
	assert_eq(_comb().dead_ends(),
			[Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(2, 2)],
			"every branch, in row order")


func test_the_farthest_cell_is_counted_along_the_passages() -> void:
	var snake := _snake()
	assert_eq(snake.farthest_from(Vector2i(0, 0)), Vector2i(2, 2), "the other end of the corridor")
	assert_eq(snake.farthest_from(Vector2i(2, 2)), Vector2i(0, 0))
	# (0,0) is right next to (0,1), behind a wall: 5 steps along the corridor.
	assert_eq(snake.farthest_from(Vector2i(0, 1)), Vector2i(0, 0))


func test_a_tie_goes_to_the_first_cell_in_row_order() -> void:
	# Snake: (0,0) and (2,2) are both 4 steps from the middle cell.
	assert_eq(_snake().farthest_from(Vector2i(1, 1)), Vector2i(0, 0))
	# Comb: (0,2) and (2,2) are both 4 steps from (0,0).
	assert_eq(_comb().farthest_from(Vector2i(0, 0)), Vector2i(0, 2))


func test_cells_that_cannot_be_reached_are_never_the_farthest() -> void:
	var maze := Maze.new(3, 1)
	maze.open_passage(Vector2i(0, 0), EAST)
	assert_eq(maze.farthest_from(Vector2i(0, 0)), Vector2i(1, 0), "(2,0) is walled off")


# ------------------------------------------------------------------ the way between two cells

func test_the_path_follows_the_passages() -> void:
	var corridor: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1),
			Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)]
	var snake := _snake()
	assert_eq(snake.path_between(Vector2i(0, 0), Vector2i(2, 2)), corridor, "the whole corridor")
	var back := corridor.duplicate()
	back.reverse()
	assert_eq(snake.path_between(Vector2i(2, 2), Vector2i(0, 0)), back, "the other way round")
	# (0,0) is right next to (0,1), behind a wall: the way goes round.
	assert_eq(snake.path_between(Vector2i(0, 1), Vector2i(0, 0)),
			[Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 0), Vector2i(1, 0), Vector2i(0, 0)])
	assert_eq(snake.path_between(Vector2i(1, 1), Vector2i(1, 1)), [Vector2i(1, 1)], "from a cell to itself")
	assert_eq(_comb().path_between(Vector2i(0, 0), Vector2i(2, 2)),
			[Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)],
			"down the middle column")


func test_there_is_no_path_to_a_cell_that_cannot_be_reached() -> void:
	var maze := Maze.new(3, 1)
	maze.open_passage(Vector2i(0, 0), EAST)
	assert_eq(maze.path_between(Vector2i(0, 0), Vector2i(2, 0)), [], "(2,0) is walled off")
	assert_eq(maze.path_between(Vector2i(2, 0), Vector2i(1, 0)), [], "and nothing leads out of it")


# ------------------------------------------------------------------ generated mazes (GDD §9.10)

func test_the_size_comes_from_gdd_9_10() -> void:
	for band: Array in BANDS:
		var maze := _generate(band[0], 1)
		assert_eq([maze.width(), maze.height()], [band[1], band[2]], "floor %d" % band[0])


func test_every_standard_demo_floor_gets_a_10_by_10_maze() -> void:
	# GDD §10: floors 1–4 and 6–9 are standard; 5 and 10 are shops, 11 is a boss.
	for floor_number: int in [1, 2, 3, 4, 6, 7, 8, 9]:
		var maze := _generate(floor_number, 7)
		assert_eq([maze.width(), maze.height()], [10, 10], "floor %d" % floor_number)


# Each test below looks at all 240 mazes and lists what is wrong, with the
# floor and the seed, in a single check: an empty list means every maze passed.

func test_every_cell_can_be_reached_from_the_start() -> void:
	var problems: Array[String] = []
	for row: Array in _mazes:
		var maze: Maze = row[2]
		var reached := _distances(maze, maze.start()).size()
		if reached != maze.width() * maze.height():
			problems.append("%s: %d cells reached" % [_where(row), reached])
	assert_eq(problems, [])


func test_there_are_no_loops() -> void:
	# A connected grid of n cells with n − 1 passages has exactly one path
	# between any two cells: a perfect maze.
	var problems: Array[String] = []
	for row: Array in _mazes:
		var maze: Maze = row[2]
		var passages := _passage_count(maze)
		if passages != maze.width() * maze.height() - 1:
			problems.append("%s: %d passages" % [_where(row), passages])
	assert_eq(problems, [])


func test_passages_stay_inside_the_grid_and_agree_on_both_sides() -> void:
	var problems: Array[String] = []
	for row: Array in _mazes:
		var maze: Maze = row[2]
		for cell in _cells(maze):
			for dir in DIRS:
				if not maze.is_open(cell, dir):
					continue
				var next: Vector2i = cell + STEP[dir]
				if not maze.has_cell(next) or not maze.is_open(next, Maze.opposite(dir)):
					problems.append("%s: %s, side %d" % [_where(row), cell, dir])
	assert_eq(problems, [])


func test_the_start_is_a_corner() -> void:
	var problems: Array[String] = []
	var corners_seen := {}
	for row: Array in _mazes:
		var maze: Maze = row[2]
		var right := maze.width() - 1
		var bottom := maze.height() - 1
		var corners := [Vector2i(0, 0), Vector2i(right, 0), Vector2i(0, bottom), Vector2i(right, bottom)]
		var corner := corners.find(maze.start())
		if corner < 0:
			problems.append("%s: start %s" % [_where(row), maze.start()])
		corners_seen[corner] = true
	assert_eq(problems, [])
	assert_eq(corners_seen.size(), 4, "each of the four corners is used")


func test_the_hole_is_on_the_cell_farthest_from_the_start() -> void:
	var problems: Array[String] = []
	for row: Array in _mazes:
		var maze: Maze = row[2]
		var dist := _distances(maze, maze.start())
		var farthest: int = dist.values().max()
		var hole_steps: int = dist.get(maze.hole(), -1)
		if hole_steps != farthest or maze.hole() == maze.start():
			problems.append("%s: hole %s is %d steps away, the farthest cell %d" % [
					_where(row), maze.hole(), hole_steps, farthest])
	assert_eq(problems, [])


func test_the_path_from_the_start_to_the_hole_is_the_shortest_way() -> void:
	# The debug map (M2-T2) draws this path and counts its steps.
	var problems: Array[String] = []
	for row: Array in _mazes:
		var maze: Maze = row[2]
		var path := maze.path_between(maze.start(), maze.hole())
		var steps: int = _distances(maze, maze.start()).get(maze.hole(), -1)
		if path.size() != steps + 1 or path.front() != maze.start() or path.back() != maze.hole():
			problems.append("%s: %d cells on the way, %d steps to the hole" % [_where(row), path.size(), steps])
			continue
		for i in range(1, path.size()):
			var dir := _dir_between(path[i - 1], path[i])
			if dir < 0 or not maze.is_open(path[i - 1], dir as Maze.Dir):
				problems.append("%s: no passage from %s to %s" % [_where(row), path[i - 1], path[i]])
	assert_eq(problems, [])


func test_chests_are_on_dead_ends_other_than_the_start_and_the_hole() -> void:
	var problems: Array[String] = []
	for row: Array in _mazes:
		var maze: Maze = row[2]
		var seen := {}
		for chest in maze.chests():
			if not maze.has_cell(chest) or _open_sides(maze, chest) != 1:
				problems.append("%s: chest %s is not on a dead end" % [_where(row), chest])
			if chest == maze.start() or chest == maze.hole():
				problems.append("%s: chest %s is on the start or the hole" % [_where(row), chest])
			if seen.has(chest):
				problems.append("%s: two chests on %s" % [_where(row), chest])
			seen[chest] = true
	assert_eq(problems, [])


func test_the_chest_count_follows_gdd_9_10() -> void:
	var problems: Array[String] = []
	var counts := {} # floor -> {count: true}
	for row: Array in _mazes:
		var maze: Maze = row[2]
		var band: Array = row[3]
		var count := maze.chests().size()
		if count < band[3] or count > band[4]:
			problems.append("%s: %d chests" % [_where(row), count])
		if not counts.has(row[0]):
			counts[row[0]] = {}
		counts[row[0]][count] = true
	assert_eq(problems, [])
	# Floors 1–11: "2 or 3 at random" (GDD §9.10): both happen.
	assert_eq(counts[1].keys().size(), 2, "floor 1 gets 2 and 3 chests")


func test_the_same_seed_gives_the_same_maze() -> void:
	# The global random state changes in between: only the rng that is
	# passed in may decide the maze (shuffle(), pick_random() and randi() use
	# the global one).
	for floor_number: int in [1, 23, 56]:
		for seed_value: int in [0, 42, 987654321]:
			seed(1)
			var first := _fingerprint(_generate(floor_number, seed_value))
			seed(2)
			randi()
			var second := _fingerprint(_generate(floor_number, seed_value))
			assert_eq(second, first, "floor %d, seed %d" % [floor_number, seed_value])
	randomize()


func test_different_seeds_give_different_mazes() -> void:
	var seen := {}
	for row: Array in _mazes:
		if row[0] == 1:
			seen[_fingerprint(row[2])] = true
	assert_eq(seen.size(), SEEDS, "%d seeds, %d different mazes" % [SEEDS, SEEDS])


func test_chests_gives_a_copy() -> void:
	var maze: Maze = _mazes[0][2]
	var count := maze.chests().size()
	maze.chests().clear()
	assert_eq(maze.chests().size(), count, "changing the copy changes nothing")
