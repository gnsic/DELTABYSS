class_name MazeMapLogic
extends RefCounted
## The debug maze map (ROADMAP M2-T2, decision 0010) without its nodes: which
## maze is on show, and where its cells, walls and marks go on the screen.
## scenes/debug/maze_map.gd draws what this class says and passes its buttons on.
## - The maze is Maze.generate(floor, a new rng with seed_value() as its seed):
##   the maze the game makes for that floor and seed, so a test can make it
##   again from the two numbers on the screen.
## - new_seed() picks another seed with the rng given to new(), never the one on
##   show. next_floor() goes through band_floors() and keeps the seed.
## - Positions are game pixels (640×480). The cells are squares of whole
##   pixels, as big as AREA allows, and the map stays inside AREA with its walls.
## Tests: tests/unit/test_maze_map_logic.gd

## What a mark on the map stands for.
enum Mark { START, HOLE, CHEST }

## Where the map goes: the left of the screen, clear of the side panel, the
## bottom row (back button) and the control pad.
const AREA := Rect2(10, 10, 410, 408)
## A wall stands on a cell side, half of its width on each side of it.
const WALL_WIDTH := 4.0
## Seeds are 0 … 999 999: short enough to read out from a phone.
const SEED_COUNT := 1000000

var _seeds: RandomNumberGenerator
var _floors := band_floors()
var _floor_index := 0
var _seed := 0
var _maze: Maze
var _path: Array[Vector2i] = []
var _cell := 0.0
var _origin := Vector2.ZERO


## `seeds` picks the seed of every maze on show, the first one included.
func _init(seeds: RandomNumberGenerator) -> void:
	_seeds = seeds
	_seed = _seeds.randi_range(0, SEED_COUNT - 1)
	_build()


## The first standard floor of each band of GDD §9.10, from the top: one floor
## for each maze size and chest rule. A band may begin with a shop floor (45).
static func band_floors() -> Array[int]:
	var floors: Array[int] = []
	for band: Dictionary in Balance.MAZE_BANDS:
		var floor_number: int = band["first"]
		while Balance.floor_type(floor_number) != Balance.FloorType.STANDARD:
			floor_number += 1
		floors.append(floor_number)
	return floors


## The seed that `pick` (0 … SEED_COUNT − 2) stands for while `current` is on
## show: every seed but `current`, each for exactly one pick.
static func seed_after(current: int, pick: int) -> int:
	return pick if pick < current else pick + 1


func floor_number() -> int:
	return _floors[_floor_index]


func seed_value() -> int:
	return _seed


func maze() -> Maze:
	return _maze


## Steps from the start to the hole along the passages.
func steps_to_hole() -> int:
	return _path.size() - 1


## Another seed, never the one on show, and its maze on the same floor.
func new_seed() -> void:
	_seed = seed_after(_seed, _seeds.randi_range(0, SEED_COUNT - 2))
	_build()


## The floor of the next band (after the last band, the first), same seed.
func next_floor() -> void:
	_floor_index = (_floor_index + 1) % _floors.size()
	_build()


## The side of a cell, in whole pixels.
func cell_size() -> float:
	return _cell


## Where the cells are. The outer walls reach WALL_WIDTH / 2 beyond.
func map_rect() -> Rect2:
	return Rect2(_origin, Vector2(_maze.width(), _maze.height()) * _cell)


func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(_origin + Vector2(cell) * _cell, Vector2(_cell, _cell))


## Every mark on the map as [Mark, the rect of its cell]: the start, the hole,
## then the chests.
func marks() -> Array:
	var list := [[Mark.START, cell_rect(_maze.start())], [Mark.HOLE, cell_rect(_maze.hole())]]
	for chest in _maze.chests():
		list.append([Mark.CHEST, cell_rect(chest)])
	return list


## One rectangle for every closed side, a side between two cells once: each
## cell gives its north and west sides, the last row and column the border.
## A wall reaches half its width beyond both ends, so that corners close.
func wall_rects() -> Array[Rect2]:
	var walls: Array[Rect2] = []
	var across := Vector2(_cell + WALL_WIDTH, WALL_WIDTH)
	var down := Vector2(WALL_WIDTH, _cell + WALL_WIDTH)
	var last := Vector2i(_maze.width() - 1, _maze.height() - 1)
	for y in _maze.height():
		for x in _maze.width():
			var cell := Vector2i(x, y)
			var corner := _origin + Vector2(cell) * _cell - Vector2(WALL_WIDTH, WALL_WIDTH) / 2.0
			if not _maze.is_open(cell, Maze.Dir.NORTH):
				walls.append(Rect2(corner, across))
			if not _maze.is_open(cell, Maze.Dir.WEST):
				walls.append(Rect2(corner, down))
			if y == last.y and not _maze.is_open(cell, Maze.Dir.SOUTH):
				walls.append(Rect2(corner + Vector2(0.0, _cell), across))
			if x == last.x and not _maze.is_open(cell, Maze.Dir.EAST):
				walls.append(Rect2(corner + Vector2(_cell, 0.0), down))
	return walls


## The middle of every cell on the way from the start to the hole, in order.
func path_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	for cell in _path:
		points.append(cell_rect(cell).get_center())
	return points


## Makes the maze of the floor and seed on show and fits it into AREA.
func _build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_maze = Maze.generate(floor_number(), rng)
	_path = _maze.path_between(_maze.start(), _maze.hole())
	var grid := Vector2(_maze.width(), _maze.height())
	var room := AREA.size - Vector2(WALL_WIDTH, WALL_WIDTH)
	_cell = floorf(minf(room.x / grid.x, room.y / grid.y))
	_origin = AREA.position + ((AREA.size - grid * _cell) / 2.0).floor()
