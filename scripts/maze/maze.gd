class_name Maze
extends RefCounted
## The grid of one floor (GDD §4.2, §9.10): width × height cells with walls
## between them. A cell is Vector2i(x, y): x grows to the east, y to the south,
## and (0, 0) is the north-west corner. Two neighbor cells are separated by a
## wall until a passage is opened; the outer border is always a wall.
##
## generate() makes the maze of a standard floor (decision 0009):
## - a perfect maze: exactly one path between any two cells. A random
##   depth-first search (the "recursive backtracker") carves it: long winding
##   corridors and few dead ends (the user's choice);
## - the start is one of the four corners;
## - the hole is on the cell farthest from the start along the passages (BFS);
## - the chests (their number comes from Balance.maze_rules) stand on dead
##   ends, never on the start or the hole, at most one per cell.
## All randomness comes from the rng passed in, so the same floor and seed give
## the same maze on every device. A maze does not change once it is made: which
## chests were opened is kept elsewhere (M4-T2).
## Tests: tests/unit/test_maze.gd

## Clockwise, so turning right is the next direction: (dir + 1) % 4.
enum Dir { NORTH, EAST, SOUTH, WEST }

## How often generate() may start over when a maze has fewer free dead ends
## than chests. It practically never needs a second try (decision 0009).
const MAX_TRIES := 100

const _DIRS: Array[Dir] = [Dir.NORTH, Dir.EAST, Dir.SOUTH, Dir.WEST]
## One step towards each direction, in the order of Dir.
const _STEPS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## The sides of a cell with exactly one open side (one bit per Dir).
const _ONE_SIDE_OPEN: Array[int] = [1, 2, 4, 8]
## Asserts in the methods below only use fixed texts: in debug builds a
## formatted text would be built on every call, even when nothing is wrong.
const _OUTSIDE := "the cell is outside the maze"

var _width: int
var _height: int
## The sides of each cell, row by row: bit `dir` is set when that side is open.
var _open := PackedByteArray()
## How far a step towards each Dir moves the index of a cell in _open.
var _index_steps := PackedInt32Array()
var _start := Vector2i.ZERO
var _hole := Vector2i.ZERO
var _chests: Array[Vector2i] = []


## A grid with a wall on every side of every cell. Its start and hole stay at
## (0, 0), and it has no chests: generate() places those.
func _init(grid_width: int, grid_height: int) -> void:
	assert(grid_width >= 1 and grid_height >= 1, "no cells: %d × %d" % [grid_width, grid_height])
	_width = grid_width
	_height = grid_height
	_open.resize(grid_width * grid_height)
	_open.fill(0)
	_index_steps = PackedInt32Array([-grid_width, 1, grid_width, -1])


## The maze of a standard floor (GDD §9.10). Shop and boss floors are not
## random mazes (GDD §4.2, §8.1), so asking for one is a bug.
static func generate(floor_number: int, rng: RandomNumberGenerator) -> Maze:
	assert(Balance.floor_type(floor_number) == Balance.FloorType.STANDARD,
			"floor %d is not a standard floor" % floor_number)
	var rules := Balance.maze_rules(floor_number)
	var chest_count := rng.randi_range(rules["chests_min"], rules["chests_max"])
	for _try in MAX_TRIES:
		var maze := Maze.new(rules["width"], rules["height"])
		var corner := maze._corners()[rng.randi_range(0, 3)]
		maze._carve(corner, rng)
		maze._start = corner
		maze._hole = maze.farthest_from(corner)
		var free_ends: Array[Vector2i] = []
		for cell in maze.dead_ends():
			if cell != maze._start and cell != maze._hole:
				free_ends.append(cell)
		if free_ends.size() >= chest_count:
			maze._chests = _pick(free_ends, chest_count, rng)
			return maze
	assert(false, "floor %d: no maze with %d free dead ends in %d tries" % [floor_number, chest_count, MAX_TRIES])
	return null


# ---------------------------------------------------------------- reading

func width() -> int:
	return _width


func height() -> int:
	return _height


## Where Kris starts the floor: a corner (GDD §9.10).
func start() -> Vector2i:
	return _start


## The way down (GDD §4.2): the cell farthest from the start.
func hole() -> Vector2i:
	return _hole


## The cells with a chest (GDD §4.3). This is a copy: the maze does not change.
func chests() -> Array[Vector2i]:
	return _chests.duplicate()


func has_cell(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < _width and cell.y >= 0 and cell.y < _height


## True when the side of `cell` towards `dir` is a passage, false for a wall.
func is_open(cell: Vector2i, dir: Dir) -> bool:
	assert(has_cell(cell), _OUTSIDE)
	return (_open[_index(cell)] & (1 << dir)) != 0


## The cells with exactly one open side, row by row. Chests stand on these
## (GDD §9.10).
func dead_ends() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i in _open.size():
		if _open[i] in _ONE_SIDE_OPEN:
			cells.append(_cell(i))
	return cells


## The cell with the most steps from `from` along the passages (BFS). Cells it
## cannot reach do not count. A tie goes to the first cell in row order.
func farthest_from(from: Vector2i) -> Vector2i:
	assert(has_cell(from), _OUTSIDE)
	var distances := _distances_from(_index(from))
	var best := _index(from)
	for i in distances.size():
		if distances[i] > distances[best]:
			best = i
	return _cell(best)


## The cells on the way from `from` to `to` along the passages, both ends
## included; empty when `to` cannot be reached. A perfect maze has exactly one
## such way (in a grid with loops it would be one of the shortest).
## The debug map (M2-T2) draws it from the start to the hole.
func path_between(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	assert(has_cell(from) and has_cell(to), _OUTSIDE)
	var distances := _distances_from(_index(to))
	var cells: Array[Vector2i] = []
	var i := _index(from)
	if distances[i] < 0:
		return cells
	cells.append(from)
	while distances[i] > 0:
		# Some open side always leads one step closer to `to`.
		for dir in _DIRS:
			var next := i + _index_steps[dir]
			if (_open[i] & (1 << dir)) != 0 and distances[next] == distances[i] - 1:
				i = next
				break
		cells.append(_cell(i))
	return cells


## The cell one step from `cell` towards `dir`. It may be outside the grid.
static func neighbor(cell: Vector2i, dir: Dir) -> Vector2i:
	return cell + _STEPS[dir]


static func opposite(dir: Dir) -> Dir:
	return ((dir + 2) % 4) as Dir


# ---------------------------------------------------------------- building

## Opens the wall between `cell` and its neighbor towards `dir`, from both
## sides. The outer border stays closed.
func open_passage(cell: Vector2i, dir: Dir) -> void:
	assert(has_cell(cell) and has_cell(neighbor(cell, dir)), "a passage joins two cells of the maze")
	var i := _index(cell)
	_open[i] |= 1 << dir
	_open[i + _index_steps[dir]] |= 1 << opposite(dir)


## Carves a perfect maze into a grid with every wall closed, with a random
## depth-first search (the "recursive backtracker", decision 0009): from the
## cell on top of the stack, open a passage to a random neighbor that was not
## visited yet and go on from there; when there is none, go back one cell.
## Every cell is reached exactly once, so the passages form a tree.
func _carve(from: Vector2i, rng: RandomNumberGenerator) -> void:
	var visited := PackedByteArray()
	visited.resize(_open.size())
	visited.fill(0)
	visited[_index(from)] = 1
	var stack: Array[Vector2i] = [from]
	var ways: Array[Dir] = []
	while not stack.is_empty():
		var cell: Vector2i = stack.back()
		ways.clear()
		for dir in _DIRS:
			var beside := cell + _STEPS[dir]
			if has_cell(beside) and visited[_index(beside)] == 0:
				ways.append(dir)
		if ways.is_empty():
			stack.pop_back()
			continue
		var way := ways[rng.randi_range(0, ways.size() - 1)]
		var next := cell + _STEPS[way]
		open_passage(cell, way)
		visited[_index(next)] = 1
		stack.append(next)


## Steps from the cell at index `first` to every cell along the passages, by
## index; -1 where it cannot reach. A breadth-first search.
func _distances_from(first: int) -> PackedInt32Array:
	var distances := PackedInt32Array()
	distances.resize(_open.size())
	distances.fill(-1)
	distances[first] = 0
	var queue := PackedInt32Array([first])
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		for dir in _DIRS:
			# An open side always leads to a cell inside the grid.
			var next := i + _index_steps[dir]
			if (_open[i] & (1 << dir)) != 0 and distances[next] < 0:
				distances[next] = distances[i] + 1
				queue.append(next)
	return distances


## `count` different cells of `cells`, picked with rng: a partial Fisher–Yates
## shuffle. (Array.shuffle() and pick_random() would use the global random
## state, and the same seed would no longer give the same maze.)
static func _pick(cells: Array[Vector2i], count: int, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var pool: Array[Vector2i] = cells.duplicate()
	for i in count:
		var j := rng.randi_range(i, pool.size() - 1)
		var swap := pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	pool.resize(count)
	return pool


## The four corners, clockwise from the north-west one.
func _corners() -> Array[Vector2i]:
	var corners: Array[Vector2i] = [Vector2i(0, 0), Vector2i(_width - 1, 0),
			Vector2i(_width - 1, _height - 1), Vector2i(0, _height - 1)]
	return corners


## The index of a cell in _open, row by row. The cell must be inside the grid.
func _index(cell: Vector2i) -> int:
	return cell.y * _width + cell.x


@warning_ignore("integer_division")
func _cell(index: int) -> Vector2i:
	return Vector2i(index % _width, index / _width)
