extends GutTest
## Balance (scripts/core/balance.gd) against GDD §9.
## Table-driven tests (UPPER_CASE constants) copy their numbers straight from the
## GDD tables. The other cases are worked out by hand from the GDD formulas; the
## arithmetic is written next to each value. If a test fails, either the code or
## the GDD is wrong: never "fix" a test by changing an expected number without
## updating docs/GDD.md first.

const W := Balance.MonsterTier.WEAK
const N := Balance.MonsterTier.NORMAL
const S := Balance.MonsterTier.STRONG


# GDD §9.4 "Normal canavar, örnek katlar": [floor, HP, M, B, zone, speed]
const NORMAL_TABLE := [
	[1, 20, 6, 5, 64, 300],
	[11, 70, 11, 15, 59, 340],
	[22, 125, 15, 26, 54, 384],
	[33, 180, 20, 37, 48, 428],
	[44, 235, 25, 48, 43, 472],
	[55, 290, 30, 59, 37, 516],
	[66, 345, 35, 70, 32, 560],
]

func test_normal_monster_table() -> void:
	for row: Array in NORMAL_TABLE:
		var k: int = row[0]
		assert_eq(Balance.monster_hp(k, N), row[1], "HP floor %d" % k)
		assert_eq(Balance.bullet_power(k, N), row[2], "M floor %d" % k)
		assert_eq(Balance.reward_base(k), row[3], "B floor %d" % k)
		assert_eq(Balance.zone_width(k, N), row[4], "zone floor %d" % k)
		assert_eq(Balance.bar_speed(k, N), row[5], "speed floor %d" % k)


# GDD §9.5 boss table: [floor, HP, M]
const BOSS_TABLE := [
	[11, 175, 12], [22, 313, 17], [33, 450, 22],
	[44, 588, 28], [55, 725, 33], [66, 863, 39],
]

func test_boss_table() -> void:
	for row: Array in BOSS_TABLE:
		assert_eq(Balance.boss_hp(row[0]), row[1], "boss HP floor %d" % row[0])
		assert_eq(Balance.boss_bullet_power(row[0]), row[2], "boss M floor %d" % row[0])


func test_attack_bar_extremes() -> void:
	# GDD §9.3: floor 1 weak = 80 px, 255 px/s; floor 66 strong = 24 px, 644 px/s.
	assert_eq(Balance.zone_width(1, W), 80)
	assert_eq(Balance.bar_speed(1, W), 255)
	assert_eq(Balance.zone_width(66, S), 24)
	assert_eq(Balance.bar_speed(66, S), 644)
	assert_almost_eq(float(Balance.ATTACK_BAR_WIDTH) / Balance.bar_speed(1, W), 1.6, 0.05)
	assert_almost_eq(float(Balance.ATTACK_BAR_WIDTH) / Balance.bar_speed(66, S), 0.6, 0.05)


func test_strong_bullet_power_rounds_once_at_the_end() -> void:
	# GDD §9: (6 + 0.45 × (k − 1)) × 1.25, rounded after multiplying.
	# Floor 11: 10.5 × 1.25 = 13.125 -> 13 (rounding 10.5 first would give 14).
	assert_eq(Balance.bullet_power(11, S), 13)
	# Floor 3: 6.9 × 0.8 = 5.52 -> 6
	assert_eq(Balance.bullet_power(3, W), 6)


func test_tier_hp_multipliers() -> void:
	assert_eq(Balance.monster_hp(1, W), 14)   # 20 × 0.7
	assert_eq(Balance.monster_hp(1, S), 30)   # 20 × 1.5
	assert_eq(Balance.monster_hp(2, W), 18)   # 25 × 0.7 = 17.5 -> 18


func test_hit_multiplier() -> void:
	# zone from 100 to 140 px
	assert_eq(Balance.hit_multiplier(120.0, 100.0, 40.0), 1.0, "inside")
	assert_eq(Balance.hit_multiplier(100.0, 100.0, 40.0), 1.0, "on the edge")
	assert_almost_eq(Balance.hit_multiplier(60.0, 100.0, 40.0), 0.75, 0.0001, "40 px left")
	assert_almost_eq(Balance.hit_multiplier(220.0, 100.0, 40.0), 0.5, 0.0001, "80 px right")
	assert_almost_eq(Balance.hit_multiplier(400.0, 0.0, 10.0), 0.1, 0.0001, "never below 0.1")


func test_damage_dealt() -> void:
	assert_eq(Balance.damage_dealt(0, 1.0), 10)
	assert_eq(Balance.damage_dealt(6, 0.75), 12)
	assert_eq(Balance.damage_dealt(6, 0.7), 12)   # 11.2 -> 12 (rounded up)
	assert_eq(Balance.damage_dealt(6, 0.0), 0, "miss")
	assert_eq(Balance.damage_dealt(0, 0.1), 1)


func test_damage_taken() -> void:
	assert_eq(Balance.damage_taken(6, 0), 6)
	assert_eq(Balance.damage_taken(20, 100), 10, "DEF 100 halves damage (GDD §9.1)")
	assert_eq(Balance.damage_taken(11, 4), 11)    # 1100 / 104 = 10.58 -> 11
	assert_eq(Balance.damage_taken(6, 4), 6)      # 600 / 104 = 5.77 -> 6


# GDD §9.2 EXP table: [level, EXP to next]
const EXP_TABLE := [[1, 10], [2, 40], [3, 90], [4, 160], [5, 250], [10, 1000], [15, 2250], [20, 4000]]

func test_exp_curve() -> void:
	for row: Array in EXP_TABLE:
		assert_eq(Balance.exp_to_next_level(row[0]), row[1], "LV %d" % row[0])
	assert_eq(Balance.exp_to_next_level(Balance.MAX_LEVEL), 0, "no level after 30")


func test_kris_stats_per_level() -> void:
	assert_eq(Balance.max_hp_for_level(1), 100)
	assert_eq(Balance.base_attack_for_level(1), 0)
	assert_eq(Balance.base_defense_for_level(1), 0)
	assert_eq(Balance.max_hp_for_level(30), 390)
	assert_eq(Balance.base_attack_for_level(30), 29)


# GDD §9.6 examples (Normal tier): [floor, spare gold, spare exp, kill exp, kill gold]
const REWARD_EXAMPLES := [[1, 15, 10, 15, 5], [33, 111, 74, 111, 37], [66, 210, 140, 210, 70]]

func test_normal_rewards() -> void:
	for row: Array in REWARD_EXAMPLES:
		var spare := Balance.spare_reward(row[0], N)
		var kill := Balance.kill_reward(row[0], N)
		assert_eq(spare["gold"], row[1], "spare gold floor %d" % row[0])
		assert_eq(spare["exp"], row[2], "spare exp floor %d" % row[0])
		assert_eq(kill["exp"], row[3], "kill exp floor %d" % row[0])
		assert_eq(kill["gold"], row[4], "kill gold floor %d" % row[0])


func test_tier_rewards() -> void:
	# Floor 1, B = 5. Weak ×0.7: 15 -> 10.5 -> 11; 10 -> 7. Strong ×1.6: 15 -> 24.
	assert_eq(Balance.spare_reward(1, W), {"gold": 11, "exp": 7})
	assert_eq(Balance.spare_reward(1, S), {"gold": 24, "exp": 16})
	assert_eq(Balance.kill_reward(1, S), {"gold": 8, "exp": 24})


func test_boss_rewards() -> void:
	assert_eq(Balance.susie_reward(), {"gold": 75, "exp": 75}, "GDD §9.5")
	var b := Balance.reward_base(22)
	assert_eq(Balance.boss_reward(22, true), {"gold": 24 * b, "exp": 16 * b})
	assert_eq(Balance.boss_reward(22, false), {"gold": 8 * b, "exp": 24 * b})


func test_floor_types() -> void:
	var shops: Array[int] = []
	var bosses: Array[int] = []
	for k in range(1, Balance.FLOOR_COUNT + 1):
		match Balance.floor_type(k):
			Balance.FloorType.SHOP:
				shops.append(k)
			Balance.FloorType.BOSS:
				bosses.append(k)
	assert_eq(shops, [5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 60, 65] as Array[int], "GDD §8.1: 12 shop floors")
	assert_eq(bosses, [11, 22, 33, 44, 55, 66] as Array[int], "GDD §8.1")


func test_demo_floor_plan() -> void:
	# GDD §10: 1–4 standard, 5 shop, 6–9 standard, 10 shop, 11 boss.
	var expected := {
		1: Balance.FloorType.STANDARD, 4: Balance.FloorType.STANDARD,
		5: Balance.FloorType.SHOP, 6: Balance.FloorType.STANDARD,
		9: Balance.FloorType.STANDARD, 10: Balance.FloorType.SHOP,
		11: Balance.FloorType.BOSS,
	}
	for k: int in expected:
		assert_eq(Balance.floor_type(k), expected[k], "floor %d" % k)


func test_style_bands() -> void:
	assert_eq(Balance.style_band(1), 0)
	assert_eq(Balance.style_band(10), 0)
	assert_eq(Balance.style_band(11), 1, "boss floor 11 already uses band 2 (GDD §8.2)")
	assert_eq(Balance.style_band(66), 6)


func test_equipment_tiers_from_chests() -> void:
	# GDD §9.7 / §7.7
	assert_eq(Balance.chest_equipment_tier(1), 1)
	assert_eq(Balance.chest_equipment_tier(4), 1)
	assert_eq(Balance.chest_equipment_tier(6), 2)
	assert_eq(Balance.chest_equipment_tier(9), 2)
	assert_eq(Balance.chest_equipment_tier(61), 13)
	assert_eq(Balance.chest_equipment_tier(64), 13)
	assert_eq(Balance.sword_attack(1), 6)
	assert_eq(Balance.armor_defense(1), 4)
	assert_eq(Balance.sword_attack(13), 78)
	assert_eq(Balance.armor_defense(13), 52)


func test_no_chest_floor_gives_tier_14() -> void:
	# GDD §7.7: tier 14 never appears in chests (floors 66 boss) nor in shops (55 boss).
	for k in range(1, Balance.FLOOR_COUNT + 1):
		if Balance.floor_type(k) == Balance.FloorType.STANDARD:
			assert_ne(Balance.chest_equipment_tier(k), 14, "floor %d" % k)
		if Balance.floor_type(k) == Balance.FloorType.SHOP:
			assert_ne(Balance.shop_equipment_tier(k), 14, "shop floor %d" % k)


# GDD §9.9 shop table: [floor, sword ATK, armor DEF, price, small, medium, large]
const SHOP_TABLE := [
	[5, 24, 16, 128, 36, 72, 144],
	[10, 30, 20, 200, 56, 112, 224],
	[15, 36, 24, 288, 76, 152, 304],
	[20, 42, 28, 392, 96, 192, 384],
	[25, 48, 32, 512, 116, 232, 464],
	[30, 54, 36, 648, 136, 272, 544],
	[35, 60, 40, 800, 156, 312, 624],
	[40, 66, 44, 968, 176, 352, 704],
	[45, 72, 48, 1152, 196, 392, 784],
	[50, 78, 52, 1352, 216, 432, 864],
	[60, 90, 60, 1800, 256, 512, 1024],
	[65, 96, 64, 2048, 276, 552, 1104],
]

func test_shop_table() -> void:
	for row: Array in SHOP_TABLE:
		var k: int = row[0]
		var t := Balance.shop_equipment_tier(k)
		assert_eq(Balance.sword_attack(t), row[1], "sword floor %d" % k)
		assert_eq(Balance.armor_defense(t), row[2], "armor floor %d" % k)
		assert_eq(Balance.equipment_price(t), row[3], "price floor %d" % k)
		assert_eq(Balance.food_price(k, Balance.FoodSize.SMALL), row[4], "small food floor %d" % k)
		assert_eq(Balance.food_price(k, Balance.FoodSize.MEDIUM), row[5], "medium food floor %d" % k)
		assert_eq(Balance.food_price(k, Balance.FoodSize.LARGE), row[6], "large food floor %d" % k)


func test_food_heal() -> void:
	assert_eq(Balance.food_heal(100, Balance.FoodSize.SMALL), 30)
	assert_eq(Balance.food_heal(100, Balance.FoodSize.MEDIUM), 60)
	assert_eq(Balance.food_heal(100, Balance.FoodSize.LARGE), 100)
	assert_eq(Balance.food_heal(115, Balance.FoodSize.SMALL), 35)  # 34.5 -> 35


# GDD §9.10: [floor, width, height, steps_min, steps_max, chests_min, chests_max]
const MAZE_TABLE := [
	[1, 10, 10, 22, 34, 2, 3], [11, 10, 10, 22, 34, 2, 3],
	[12, 10, 11, 24, 36, 2, 2], [23, 10, 11, 26, 38, 3, 3],
	[34, 11, 11, 28, 40, 3, 3], [45, 11, 12, 30, 42, 4, 4],
	[56, 11, 12, 32, 44, 4, 4], [66, 11, 12, 32, 44, 4, 4],
]

func test_maze_rules() -> void:
	for row: Array in MAZE_TABLE:
		var r := Balance.maze_rules(row[0])
		assert_eq([r["width"], r["height"], r["steps_min"], r["steps_max"], r["chests_min"], r["chests_max"]],
			row.slice(1), "floor %d" % row[0])


func test_weights_sum_to_100() -> void:
	for table: Dictionary in [Balance.MONSTER_TIER_WEIGHTS, Balance.CHEST_LOOT_WEIGHTS, Balance.CHEST_FOOD_WEIGHTS]:
		var total := 0
		for key: Variant in table:
			total += int(table[key])
		assert_eq(total, 100)


func test_pick_weighted_is_deterministic_and_roughly_fair() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var counts := {W: 0, N: 0, S: 0}
	for i in 10000:
		counts[Balance.pick_weighted(Balance.MONSTER_TIER_WEIGHTS, rng)] += 1
	assert_almost_eq(counts[W] / 10000.0, 0.30, 0.02)
	assert_almost_eq(counts[N] / 10000.0, 0.50, 0.02)
	assert_almost_eq(counts[S] / 10000.0, 0.20, 0.02)
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 7
	b.seed = 7
	for i in 20:
		assert_eq(Balance.pick_weighted(Balance.CHEST_LOOT_WEIGHTS, a), Balance.pick_weighted(Balance.CHEST_LOOT_WEIGHTS, b))
