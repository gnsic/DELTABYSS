extends GutTest
## Item (scripts/run/item.gd): swords, armor and food (GDD §7.2, §7.3, §7.7).
## The expected bonuses are copied from the GDD §7.7 table.


# GDD §7.7 "Kılıç ve zırhlar": [T, sword ATK, armor DEF]. Tier 14 is not in the game.
const EQUIPMENT_TABLE := [
	[1, 6, 4], [2, 12, 8], [3, 18, 12], [4, 24, 16], [5, 30, 20],
	[6, 36, 24], [7, 42, 28], [8, 48, 32], [9, 54, 36], [10, 60, 40],
	[11, 66, 44], [12, 72, 48], [13, 78, 52], [15, 90, 60], [16, 96, 64],
]

func test_equipment_bonuses_match_the_gdd_table() -> void:
	for row: Array in EQUIPMENT_TABLE:
		var t: int = row[0]
		assert_eq(Item.sword(t).attack_bonus(), row[1], "sword ATK, tier %d" % t)
		assert_eq(Item.armor(t).defense_bonus(), row[2], "armor DEF, tier %d" % t)


func test_a_sword_gives_no_def_and_an_armor_no_atk() -> void:
	# GDD §7.2: the sword raises ATK, the armor raises DEF.
	assert_eq(Item.sword(5).defense_bonus(), 0)
	assert_eq(Item.armor(5).attack_bonus(), 0)


func test_food_gives_no_bonus() -> void:
	var food := Item.food(Balance.FoodSize.LARGE)
	assert_eq(food.size, Balance.FoodSize.LARGE)
	assert_eq(food.tier, 0, "food has no equipment tier")
	assert_eq(food.attack_bonus(), 0)
	assert_eq(food.defense_bonus(), 0)


func test_kinds() -> void:
	var sword := Item.sword(2)
	var armor := Item.armor(3)
	var food := Item.food(Balance.FoodSize.SMALL)
	assert_eq(sword.kind, Item.Kind.SWORD)
	assert_eq(armor.kind, Item.Kind.ARMOR)
	assert_eq(food.kind, Item.Kind.FOOD)
	assert_eq(sword.tier, 2)
	assert_eq(armor.tier, 3)
	assert_true(sword.is_equipment())
	assert_true(armor.is_equipment())
	assert_false(food.is_equipment())
	assert_false(sword.is_food())
	assert_false(armor.is_food())
	assert_true(food.is_food())
