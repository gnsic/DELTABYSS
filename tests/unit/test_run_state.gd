extends GutTest
## RunState (scripts/run/run_state.gd) against GDD §5.5, §7, §9.2, §9.7, §9.8
## and decision K1 (docs/decisions/0003-gdd-yorumlari.md): a level up spends
## the EXP it needs and the rest carries over to the next level.
## Expected values come from the GDD; the arithmetic is written next to the
## values worked out from its formulas.

const SMALL := Balance.FoodSize.SMALL
const MEDIUM := Balance.FoodSize.MEDIUM
const LARGE := Balance.FoodSize.LARGE

var run: RunState


func before_each() -> void:
	run = RunState.new()


## Levels up one level at a time until `target`, giving exactly what each level
## still needs.
func _level_to(target: int) -> void:
	while run.level() < target:
		run.add_exp(run.exp_to_next_level() - run.exp_points())


## GDD §7.1 start values; floor 1 (§5.5); EXP 0; nothing carried or equipped.
func _assert_new_run(r: RunState) -> void:
	assert_eq(r.floor_number(), 1, "floor")
	assert_eq(r.level(), 1, "LV")
	assert_eq(r.hp(), 100, "HP")
	assert_eq(r.max_hp(), 100, "max HP")
	assert_eq(r.attack(), 0, "ATK")
	assert_eq(r.defense(), 0, "DEF")
	assert_eq(r.gold(), 0, "gold")
	assert_eq(r.exp_points(), 0, "EXP")
	assert_eq(r.exp_to_next_level(), 10, "EXP for LV 2")
	assert_eq(r.inventory().size(), 0, "inventory")
	assert_null(r.sword(), "no sword")
	assert_null(r.armor(), "no armor")
	assert_false(r.is_dead(), "alive")


# ------------------------------------------------------------------ new run

func test_a_new_run_starts_with_the_values_of_gdd_7_1() -> void:
	_assert_new_run(run)


# ------------------------------------------------------------------ EXP and levels (§9.2, K1)

# GDD §9.2: [LV, EXP needed for the next level]
const EXP_TABLE := [[1, 10], [2, 40], [3, 90], [4, 160], [5, 250], [10, 1000], [15, 2250], [20, 4000]]

func test_each_level_up_needs_the_exp_of_the_gdd_table() -> void:
	for row: Array in EXP_TABLE:
		var lv: int = row[0]
		var needed: int = row[1]
		_level_to(lv)
		assert_eq(run.exp_to_next_level(), needed, "LV %d" % lv)
		run.add_exp(needed - 1)
		assert_eq(run.level(), lv, "LV %d: one EXP short" % lv)
		run.add_exp(1)
		assert_eq(run.level(), lv + 1, "LV %d: exactly enough" % lv)
		assert_eq(run.exp_points(), 0, "LV %d: nothing left over" % lv)


func test_exp_adds_up_towards_the_next_level() -> void:
	assert_eq(run.add_exp(4), 0, "no level up")
	assert_eq(run.add_exp(5), 0, "no level up")
	assert_eq(run.exp_points(), 9)
	assert_eq(run.level(), 1)
	assert_eq(run.add_exp(3), 1, "one level up")
	assert_eq(run.level(), 2)
	assert_eq(run.exp_points(), 2, "4 + 5 + 3 − 10")


func test_leftover_exp_carries_over_to_the_next_level() -> void:
	# K1: 55 EXP at LV 1 = 10 (LV 1 -> 2) + 40 (LV 2 -> 3) + 5 towards LV 4.
	assert_eq(run.add_exp(55), 2, "two levels")
	assert_eq(run.level(), 3)
	assert_eq(run.exp_points(), 5)
	assert_eq(run.exp_to_next_level(), 90)


func test_one_reward_can_give_several_levels() -> void:
	# LV 1 -> 11 needs 10 × (1² + 2² + ... + 10²) = 10 × 385 = 3850 EXP.
	assert_eq(run.add_exp(3850), 10)
	assert_eq(run.level(), 11)
	assert_eq(run.exp_points(), 0)
	assert_eq(run.exp_to_next_level(), 1210, "10 × 11²")


func test_a_level_up_raises_max_hp_hp_atk_and_def() -> void:
	# GDD §9.2: max HP +10 (HP +10 too), ATK +1, DEF +1.
	run.add_exp(10)
	assert_eq(run.level(), 2)
	assert_eq(run.max_hp(), 110)
	assert_eq(run.hp(), 110)
	assert_eq(run.attack(), 1)
	assert_eq(run.defense(), 1)


func test_a_level_up_adds_10_hp_and_does_not_heal_fully() -> void:
	run.take_damage(30)
	run.add_exp(10)
	assert_eq(run.hp(), 80, "70 + 10")
	assert_eq(run.max_hp(), 110)


func test_each_of_several_level_ups_adds_10_hp() -> void:
	run.take_damage(50)
	run.add_exp(55)  # LV 1 -> 3
	assert_eq(run.hp(), 70, "50 + 2 × 10")
	assert_eq(run.max_hp(), 120)


func test_level_30_is_the_maximum() -> void:
	# LV 1 -> 30 needs 10 × (1² + ... + 29²) = 10 × 8555 = 85550 EXP.
	assert_eq(run.add_exp(85550), 29)
	assert_eq(run.level(), 30)
	assert_eq(run.exp_points(), 0)
	assert_eq(run.exp_to_next_level(), 0, "no next level")
	assert_eq(run.max_hp(), 390, "100 + 29 × 10")
	assert_eq(run.hp(), 390)
	assert_eq(run.attack(), 29)
	assert_eq(run.defense(), 29)
	assert_eq(run.add_exp(5000), 0, "no level after 30")
	assert_eq(run.level(), 30)
	assert_eq(run.exp_points(), 0, "EXP does not pile up at the max level")
	assert_eq(run.max_hp(), 390)


func test_one_exp_short_of_level_30() -> void:
	# LV 1 -> 29 needs 10 × (1² + ... + 28²) = 77140; LV 29 -> 30 needs 10 × 29² = 8410.
	assert_eq(run.add_exp(85549), 28)
	assert_eq(run.level(), 29)
	assert_eq(run.exp_points(), 8409, "85549 − 77140")
	assert_eq(run.exp_to_next_level(), 8410)


# ------------------------------------------------------------------ HP (§5.4, §5.5)

func test_damage_lowers_hp_down_to_zero() -> void:
	run.take_damage(30)
	assert_eq(run.hp(), 70)
	assert_false(run.is_dead())
	run.take_damage(70)
	assert_eq(run.hp(), 0)
	assert_true(run.is_dead(), "0 HP is Game Over (GDD §5.5)")
	run.take_damage(5)
	assert_eq(run.hp(), 0, "never below 0")


func test_damage_bigger_than_hp_stops_at_zero() -> void:
	run.take_damage(500)
	assert_eq(run.hp(), 0)
	assert_true(run.is_dead())


func test_heal_stops_at_max_hp() -> void:
	run.take_damage(50)
	assert_eq(run.heal(20), 20)
	assert_eq(run.hp(), 70)
	assert_eq(run.heal(100), 30, "only up to the max HP")
	assert_eq(run.hp(), 100)
	assert_eq(run.heal(10), 0, "already full")


# ------------------------------------------------------------------ gold (§7.6, §9.9)

func test_gold_is_earned_and_spent() -> void:
	# The floor 5 Tem Shop sells a T4 sword for 128 gold (GDD §9.9).
	run.add_gold(100)
	assert_false(run.spend_gold(128), "not enough gold")
	assert_eq(run.gold(), 100, "a refused purchase costs nothing")
	run.add_gold(28)
	assert_true(run.spend_gold(128))
	assert_eq(run.gold(), 0)


# ------------------------------------------------------------------ equipment (§7.2, §9.7)

func test_new_equipment_goes_to_the_inventory_unequipped() -> void:
	var sword := Item.sword(1)
	run.add_item(sword)
	assert_eq(run.inventory(), [sword])
	assert_null(run.sword())
	assert_eq(run.attack(), 0)


func test_equipped_sword_and_armor_raise_atk_and_def() -> void:
	# GDD §7.7: Cardboard Sword (T1) 6 ATK, Cardboard Armor (T1) 4 DEF.
	var sword := Item.sword(1)
	var armor := Item.armor(1)
	run.add_item(sword)
	run.add_item(armor)
	run.equip(0)
	run.equip(0)
	assert_same(run.sword(), sword)
	assert_same(run.armor(), armor)
	assert_eq(run.attack(), 6)
	assert_eq(run.defense(), 4)
	assert_eq(run.inventory().size(), 0, "equipped items leave the list")


func test_level_and_equipment_add_up() -> void:
	# LV 5: ATK 4, DEF 4 (GDD §9.2). Iron Sword (T3) 18 ATK, Leather Armor (T3) 12 DEF (§7.7).
	_level_to(5)
	run.add_item(Item.sword(3))
	run.add_item(Item.armor(3))
	run.equip(0)
	run.equip(0)
	assert_eq(run.attack(), 22, "4 + 18")
	assert_eq(run.defense(), 16, "4 + 12")
	assert_eq(run.max_hp(), 140, "equipment does not change max HP")


func test_equipping_puts_the_old_item_in_the_new_ones_place() -> void:
	var cardboard := Item.sword(1)
	var rusty := Item.sword(2)
	var cookie := Item.food(SMALL)
	run.add_item(cardboard)
	run.add_item(rusty)
	run.add_item(cookie)
	run.equip(0)
	assert_same(run.sword(), cardboard)
	assert_eq(run.inventory(), [rusty, cookie])
	run.equip(0)
	assert_same(run.sword(), rusty)
	assert_eq(run.inventory(), [cardboard, cookie], "the list does not shift")
	assert_eq(run.attack(), 12, "Rusty Blade (T2)")


func test_one_sword_and_one_armor_at_a_time() -> void:
	var sword := Item.sword(2)
	var armor := Item.armor(1)
	var better_armor := Item.armor(2)
	run.add_item(sword)
	run.add_item(armor)
	run.add_item(better_armor)
	run.equip(0)
	run.equip(0)
	assert_same(run.sword(), sword)
	assert_same(run.armor(), armor)
	run.equip(0)
	assert_same(run.armor(), better_armor, "the new armor replaces the old one")
	assert_same(run.sword(), sword, "the sword stays")
	assert_eq(run.inventory(), [armor])
	assert_eq(run.attack(), 12)
	assert_eq(run.defense(), 8)


# ------------------------------------------------------------------ food and inventory (§7.3, §7.4, §9.8)

func test_food_heals_a_part_of_the_max_hp() -> void:
	# LV 2: max HP 110. Small 30 % = 33, medium 60 % = 66, large 100 % = 110.
	run.add_exp(10)
	run.take_damage(100)
	run.add_item(Item.food(SMALL))
	run.add_item(Item.food(MEDIUM))
	run.add_item(Item.food(LARGE))
	assert_eq(run.eat(0), 33)
	assert_eq(run.hp(), 43, "10 + 33")
	assert_eq(run.eat(0), 66)
	assert_eq(run.hp(), 109, "43 + 66")
	assert_eq(run.eat(0), 1, "never above the max HP")
	assert_eq(run.hp(), 110)
	assert_eq(run.inventory().size(), 0, "eaten food is gone")


func test_eating_keeps_the_order_of_the_other_items() -> void:
	var sword := Item.sword(1)
	var cookie := Item.food(SMALL)
	var stew := Item.food(MEDIUM)
	run.add_item(sword)
	run.add_item(cookie)
	run.add_item(stew)
	run.take_damage(50)
	run.eat(1)
	assert_eq(run.inventory(), [sword, stew])


func test_eating_at_full_hp_uses_up_the_food() -> void:
	run.add_item(Item.food(LARGE))
	assert_eq(run.eat(0), 0)
	assert_eq(run.hp(), 100)
	assert_eq(run.inventory().size(), 0)


func test_the_inventory_has_no_limit() -> void:
	for i in 200:
		run.add_item(Item.food(SMALL))
	assert_eq(run.inventory().size(), 200)


func test_inventory_gives_a_copy() -> void:
	run.add_item(Item.food(SMALL))
	var copy := run.inventory()
	copy.clear()
	assert_eq(run.inventory().size(), 1, "changing the copy changes nothing")


# ------------------------------------------------------------------ floors (§8.1)

func test_descend_goes_one_floor_down() -> void:
	for expected in range(2, 67):
		run.descend()
		assert_eq(run.floor_number(), expected)
	assert_eq(run.floor_number(), 66, "the last floor (GDD §8.1)")


# ------------------------------------------------------------------ Game Over (§5.5, §7.5)

func test_game_over_resets_everything() -> void:
	for i in 6:
		run.descend()
	run.add_exp(300)  # 10 + 40 + 90 + 160 = 300 -> LV 5
	run.add_exp(7)
	run.add_gold(250)
	run.add_item(Item.sword(2))
	run.add_item(Item.armor(2))
	run.add_item(Item.food(MEDIUM))
	run.equip(0)
	run.equip(0)
	run.take_damage(60)
	# The run really changed before the reset.
	assert_eq([run.floor_number(), run.level(), run.exp_points(), run.gold(), run.hp()], [7, 5, 7, 250, 80])
	assert_eq(run.inventory().size(), 1)
	run.reset()
	_assert_new_run(run)


func test_runs_do_not_share_their_inventory() -> void:
	var other := RunState.new()
	run.add_item(Item.food(SMALL))
	assert_eq(other.inventory().size(), 0)
