extends GutTest
## GameFlow (scripts/flow/game_flow.gd): the screen flow of ROADMAP M1-T3 and
## decision 0007 (title -> dungeon -> Game Over -> title, and the debug screens
## from the title: the input test and the maze map of decision 0010), and the
## run it carries. Every run from the title starts with the values of GDD §7.1
## on floor 1, and Game Over resets everything (GDD §5.5, decision 0006).

const TITLE := GameFlow.Screen.TITLE
const DUNGEON := GameFlow.Screen.DUNGEON
const GAME_OVER := GameFlow.Screen.GAME_OVER
const INPUT_TEST := GameFlow.Screen.INPUT_TEST
const MAZE_MAP := GameFlow.Screen.MAZE_MAP

## Where each request leads from each screen. A request missing here is refused.
const MOVES := {
	TITLE: {&"start_run": DUNGEON, &"open_input_test": INPUT_TEST, &"open_maze_map": MAZE_MAP},
	DUNGEON: {&"game_over": GAME_OVER},
	GAME_OVER: {&"return_to_title": TITLE},
	INPUT_TEST: {&"return_to_title": TITLE},
	MAZE_MAP: {&"return_to_title": TITLE},
}
const REQUESTS: Array[StringName] = [&"start_run", &"game_over", &"return_to_title", &"open_input_test",
		&"open_maze_map"]

var flow: GameFlow


func before_each() -> void:
	flow = GameFlow.new()


func _name(screen: int) -> String:
	return GameFlow.Screen.keys()[screen]


## A new flow that shows `screen`, reached through allowed moves only.
func _flow_on(screen: int) -> GameFlow:
	var f := GameFlow.new()
	match screen:
		DUNGEON:
			f.start_run()
		GAME_OVER:
			f.start_run()
			f.game_over()
		INPUT_TEST:
			f.open_input_test()
		MAZE_MAP:
			f.open_maze_map()
	assert_eq(f.screen(), screen, "set-up reaches %s" % _name(screen))
	return f


## Changes every part of the run, so that a reset shows everywhere.
func _play_a_while(run: RunState) -> void:
	run.descend()
	run.descend()
	run.add_gold(120)
	run.add_exp(55) # LV 1 -> 3 with 5 EXP left (decision K1)
	run.take_damage(30)
	run.add_item(Item.sword(2))
	run.equip(0)
	run.add_item(Item.armor(1))
	run.equip(0)
	run.add_item(Item.food(Balance.FoodSize.SMALL))
	# The run really changed: floor 3, LV 3, HP 120 - 30, gold, EXP, items.
	assert_eq([run.floor_number(), run.level(), run.hp(), run.gold(), run.exp_points()],
			[3, 3, 90, 120, 5], "played: floor, LV, HP, gold, EXP")
	assert_eq(run.inventory().size(), 1, "played: one food carried")
	assert_not_null(run.sword(), "played: sword equipped")
	assert_not_null(run.armor(), "played: armor equipped")


## GDD §7.1 start values on floor 1 (§5.5): nothing carried or equipped.
func _assert_new_run(run: RunState, when: String) -> void:
	assert_eq(run.floor_number(), 1, "%s: floor" % when)
	assert_eq(run.level(), 1, "%s: LV" % when)
	assert_eq(run.hp(), 100, "%s: HP" % when)
	assert_eq(run.max_hp(), 100, "%s: max HP" % when)
	assert_eq(run.attack(), 0, "%s: ATK" % when)
	assert_eq(run.defense(), 0, "%s: DEF" % when)
	assert_eq(run.gold(), 0, "%s: gold" % when)
	assert_eq(run.exp_points(), 0, "%s: EXP" % when)
	assert_eq(run.inventory().size(), 0, "%s: inventory" % when)
	assert_null(run.sword(), "%s: no sword" % when)
	assert_null(run.armor(), "%s: no armor" % when)


func test_the_game_opens_on_the_title_with_a_new_run() -> void:
	assert_eq(flow.screen(), TITLE)
	assert_not_null(flow.run())
	_assert_new_run(flow.run(), "at start")


func test_start_run_leads_from_the_title_to_the_dungeon() -> void:
	assert_true(flow.start_run())
	assert_eq(flow.screen(), DUNGEON)
	_assert_new_run(flow.run(), "in the dungeon")


func test_a_second_start_is_ignored() -> void:
	# A second tap can arrive before the title screen is gone.
	flow.start_run()
	flow.run().descend()
	assert_false(flow.start_run(), "second start")
	assert_eq(flow.screen(), DUNGEON)
	assert_eq(flow.run().floor_number(), 2, "the run goes on")


func test_game_over_resets_the_whole_run() -> void:
	flow.start_run()
	var run := flow.run()
	_play_a_while(run)
	assert_true(flow.game_over())
	assert_eq(flow.screen(), GAME_OVER)
	assert_same(flow.run(), run, "still the same RunState object")
	_assert_new_run(run, "after Game Over")


func test_after_game_over_the_title_starts_a_new_run_on_floor_1() -> void:
	flow.start_run()
	_play_a_while(flow.run())
	flow.game_over()
	assert_true(flow.return_to_title())
	assert_eq(flow.screen(), TITLE)
	assert_true(flow.start_run())
	assert_eq(flow.screen(), DUNGEON)
	_assert_new_run(flow.run(), "second run")


func test_every_run_from_the_title_starts_fresh() -> void:
	# Whatever happened to the run before (a later way back to the title may
	# skip Game Over), a start from the title gives the start values.
	_play_a_while(flow.run())
	assert_true(flow.start_run())
	_assert_new_run(flow.run(), "after start")


func test_only_the_moves_of_each_screen_are_allowed() -> void:
	for screen: int in MOVES:
		var allowed: Dictionary = MOVES[screen]
		for request in REQUESTS:
			var f := _flow_on(screen)
			var moved: bool = f.call(request)
			var what := "%s on %s" % [request, _name(screen)]
			assert_eq(moved, allowed.has(request), what)
			assert_eq(f.screen(), allowed.get(request, screen), what)


func test_a_refused_request_leaves_the_run_alone() -> void:
	for screen: int in MOVES:
		var allowed: Dictionary = MOVES[screen]
		for request in REQUESTS:
			if allowed.has(request):
				continue
			var f := _flow_on(screen)
			f.run().add_gold(7)
			f.call(request)
			assert_eq(f.run().gold(), 7, "%s on %s" % [request, _name(screen)])


func test_the_input_test_opens_from_the_title_and_returns_to_it() -> void:
	assert_true(flow.open_input_test())
	assert_eq(flow.screen(), INPUT_TEST)
	assert_false(flow.start_run(), "no run from the input test")
	assert_true(flow.return_to_title())
	assert_eq(flow.screen(), TITLE)


func test_the_maze_map_opens_from_the_title_and_returns_to_it() -> void:
	assert_true(flow.open_maze_map())
	assert_eq(flow.screen(), MAZE_MAP)
	assert_false(flow.start_run(), "no run from the maze map")
	assert_false(flow.open_input_test(), "no input test from the maze map")
	assert_true(flow.return_to_title())
	assert_eq(flow.screen(), TITLE)
	_assert_new_run(flow.run(), "after the maze map")
