class_name Balance
extends RefCounted
## Every numeric rule of GDD §9 (docs/GDD.md). The single source of truth for
## numbers: gameplay code must call these functions, never repeat a formula.
##
## Rounding (GDD §9): round half up, once, at the very end of each formula.
## The damage formulas of §9.1 round UP (ceil) instead.
## Integer arithmetic with exact ratios is used wherever possible, so values like
## 312.5 or 10.5 never suffer from floating point error.
## Tests: tests/unit/test_balance.gd (expected values copied from the GDD tables).

enum MonsterTier { WEAK, NORMAL, STRONG }
enum FoodSize { SMALL, MEDIUM, LARGE }
enum FloorType { STANDARD, SHOP, BOSS }
enum ChestLoot { SWORD, ARMOR, FOOD }

# --- Run structure (GDD §8.1, §10) ---
const FLOOR_COUNT := 66
const DEMO_FLOOR_COUNT := 11
const NO_SHOP_FLOOR := 55 ## A multiple of 5, but a boss floor (Temmie).

# --- Kris (GDD §7.1, §9.2) ---
const START_LEVEL := 1
const START_MAX_HP := 100
const START_ATK := 0
const START_DEF := 0
const START_GOLD := 0
const MAX_LEVEL := 30
const HP_PER_LEVEL := 10
const ATK_PER_LEVEL := 1
const DEF_PER_LEVEL := 1

# --- Battle (GDD §5.3, §5.4, §9.1, §9.3) ---
const BASE_ATTACK := 10
const ATTACK_BAR_WIDTH := 400
const HIT_FALLOFF_PX := 160.0
const MIN_HIT_MULTIPLIER := 0.1
const ENEMY_TURN_SECONDS := 8.0
const INVINCIBILITY_SECONDS := 1.0
const BOSS_PATTERN_DENSITY := 1.1 ## Boss bullet patterns ~10% denser (§9.5).

# Ratios are [numerator, denominator] so that the math stays exact.
const TIER_HP := {MonsterTier.WEAK: [7, 10], MonsterTier.NORMAL: [1, 1], MonsterTier.STRONG: [3, 2]}
const TIER_BULLET := {MonsterTier.WEAK: [4, 5], MonsterTier.NORMAL: [1, 1], MonsterTier.STRONG: [5, 4]}
const TIER_REWARD := {MonsterTier.WEAK: [7, 10], MonsterTier.NORMAL: [1, 1], MonsterTier.STRONG: [8, 5]}
const TIER_ZONE := {MonsterTier.WEAK: [5, 4], MonsterTier.NORMAL: [1, 1], MonsterTier.STRONG: [3, 4]}
const TIER_SPEED := {MonsterTier.WEAK: [17, 20], MonsterTier.NORMAL: [1, 1], MonsterTier.STRONG: [23, 20]}
const BOSS_HP_RATIO := [5, 2] ## ×2.5
const BOSS_BULLET_RATIO := [11, 10] ## ×1.1

# --- Random tables (weights sum to 100) ---
const MONSTER_TIER_WEIGHTS := {MonsterTier.WEAK: 30, MonsterTier.NORMAL: 50, MonsterTier.STRONG: 20}
const CHEST_LOOT_WEIGHTS := {ChestLoot.SWORD: 20, ChestLoot.ARMOR: 20, ChestLoot.FOOD: 60}
const CHEST_FOOD_WEIGHTS := {FoodSize.SMALL: 60, FoodSize.MEDIUM: 30, FoodSize.LARGE: 10}

# --- Items (GDD §9.7, §9.8, §9.9) ---
const SWORD_ATK_PER_TIER := 6
const ARMOR_DEF_PER_TIER := 4
const FOOD_HEAL_PERCENT := {FoodSize.SMALL: 30, FoodSize.MEDIUM: 60, FoodSize.LARGE: 100}
const FOOD_PRICE_B := {FoodSize.SMALL: 4, FoodSize.MEDIUM: 8, FoodSize.LARGE: 16}

# --- Mazes and encounters (GDD §9.10). One row per 11-floor band. ---
const MAZE_BANDS := [
	{"first": 1, "last": 11, "width": 10, "height": 10, "steps_min": 22, "steps_max": 34, "chests_min": 2, "chests_max": 3},
	{"first": 12, "last": 22, "width": 10, "height": 11, "steps_min": 24, "steps_max": 36, "chests_min": 2, "chests_max": 2},
	{"first": 23, "last": 33, "width": 10, "height": 11, "steps_min": 26, "steps_max": 38, "chests_min": 3, "chests_max": 3},
	{"first": 34, "last": 44, "width": 11, "height": 11, "steps_min": 28, "steps_max": 40, "chests_min": 3, "chests_max": 3},
	{"first": 45, "last": 55, "width": 11, "height": 12, "steps_min": 30, "steps_max": 42, "chests_min": 4, "chests_max": 4},
	{"first": 56, "last": 66, "width": 11, "height": 12, "steps_min": 32, "steps_max": 44, "chests_min": 4, "chests_max": 4},
]


# ---------------------------------------------------------------- helpers

## round(num / den), halves rounded up. Requires num >= 0 and den > 0.
@warning_ignore("integer_division")
static func round_half_up(num: int, den: int) -> int:
	assert(num >= 0 and den > 0)
	return (2 * num + den) / (2 * den)


## ceil(num / den). Requires num >= 0 and den > 0.
@warning_ignore("integer_division")
static func ceil_div(num: int, den: int) -> int:
	assert(num >= 0 and den > 0)
	return (num + den - 1) / den


static func _check_floor(floor_number: int) -> void:
	assert(floor_number >= 1 and floor_number <= FLOOR_COUNT, "floor out of range: %d" % floor_number)


# ---------------------------------------------------------------- floors (§8.1, §8.2)

static func is_boss_floor(floor_number: int) -> bool:
	return floor_number % 11 == 0


static func is_shop_floor(floor_number: int) -> bool:
	return floor_number % 5 == 0 and floor_number != NO_SHOP_FLOOR and not is_boss_floor(floor_number)


static func floor_type(floor_number: int) -> FloorType:
	_check_floor(floor_number)
	if is_boss_floor(floor_number):
		return FloorType.BOSS
	if is_shop_floor(floor_number):
		return FloorType.SHOP
	return FloorType.STANDARD


## Visual style group: 0 for floors 1–10, 1 for 11–20, ... 6 for 61–66.
@warning_ignore("integer_division")
static func style_band(floor_number: int) -> int:
	_check_floor(floor_number)
	return (floor_number - 1) / 10


## B = k + 4 (§9.1)
static func reward_base(floor_number: int) -> int:
	return floor_number + 4


# ---------------------------------------------------------------- monsters (§9.4, §9.5)

static func monster_hp(floor_number: int, tier: MonsterTier) -> int:
	var r: Array = TIER_HP[tier]
	return round_half_up(_normal_hp(floor_number) * r[0], r[1])


## Bullet power M. Normal M = 6 + 0.45 × (k − 1), computed in hundredths.
static func bullet_power(floor_number: int, tier: MonsterTier) -> int:
	var r: Array = TIER_BULLET[tier]
	return round_half_up(_normal_m_x100(floor_number) * r[0], 100 * r[1])


static func boss_hp(floor_number: int) -> int:
	return round_half_up(_normal_hp(floor_number) * BOSS_HP_RATIO[0], BOSS_HP_RATIO[1])


static func boss_bullet_power(floor_number: int) -> int:
	return round_half_up(_normal_m_x100(floor_number) * BOSS_BULLET_RATIO[0], 100 * BOSS_BULLET_RATIO[1])


static func _normal_hp(floor_number: int) -> int:
	_check_floor(floor_number)
	return 20 + 5 * (floor_number - 1)


static func _normal_m_x100(floor_number: int) -> int:
	_check_floor(floor_number)
	return 600 + 45 * (floor_number - 1)


# ---------------------------------------------------------------- attack bar (§9.3)
# Bosses use the STRONG multipliers.

## Blue zone width in pixels: (64 − 0.5 × (k − 1)) × zone multiplier.
static func zone_width(floor_number: int, tier: MonsterTier) -> int:
	_check_floor(floor_number)
	var r: Array = TIER_ZONE[tier]
	return round_half_up((128 - (floor_number - 1)) * r[0], 2 * r[1])


## Cursor speed in pixels per second: (300 + 4 × (k − 1)) × speed multiplier.
static func bar_speed(floor_number: int, tier: MonsterTier) -> int:
	_check_floor(floor_number)
	var r: Array = TIER_SPEED[tier]
	return round_half_up((300 + 4 * (floor_number - 1)) * r[0], r[1])


## Hit multiplier Ç for a cursor stopped at cursor_x (pixels from the bar's left
## end). 1.0 inside the zone; outside 1 − d / 160, at least 0.1. A miss (cursor
## returned to the left end) is 0 and is decided by the caller.
static func hit_multiplier(cursor_x: float, zone_start: float, zone_width_px: float) -> float:
	var zone_end := zone_start + zone_width_px
	var d := 0.0
	if cursor_x < zone_start:
		d = zone_start - cursor_x
	elif cursor_x > zone_end:
		d = cursor_x - zone_end
	if d <= 0.0:
		return 1.0
	return maxf(MIN_HIT_MULTIPLIER, 1.0 - d / HIT_FALLOFF_PX)


# ---------------------------------------------------------------- damage (§9.1)

## Damage dealt = (10 + ATK) × Ç, rounded up. Ç = 0 means a miss.
static func damage_dealt(attack: int, multiplier: float) -> int:
	if multiplier <= 0.0:
		return 0
	# The small epsilon keeps 12.000000001 (float noise) from becoming 13.
	return ceili((BASE_ATTACK + attack) * multiplier - 0.000001)


## Damage taken per bullet = M × 100 / (100 + DEF), rounded up.
static func damage_taken(bullet_power_m: int, defense: int) -> int:
	return ceil_div(bullet_power_m * 100, 100 + defense)


# ---------------------------------------------------------------- Kris (§7.1, §9.2)

## The GDD §9.2 value for `level` -> level + 1 (10 × LV²). Returns 0 at MAX_LEVEL.
## Whether this is spent per level (counter resets) or is a total threshold is
## decision K1 in docs/decisions/0003-gdd-yorumlari.md; RunState applies it.
static func exp_to_next_level(level: int) -> int:
	assert(level >= 1 and level <= MAX_LEVEL)
	if level >= MAX_LEVEL:
		return 0
	return 10 * level * level


static func max_hp_for_level(level: int) -> int:
	return START_MAX_HP + HP_PER_LEVEL * (level - 1)


static func base_attack_for_level(level: int) -> int:
	return START_ATK + ATK_PER_LEVEL * (level - 1)


static func base_defense_for_level(level: int) -> int:
	return START_DEF + DEF_PER_LEVEL * (level - 1)


# ---------------------------------------------------------------- rewards (§9.5, §9.6)

## Spare: 3B gold + 2B EXP, × tier multiplier. Returns {"gold": int, "exp": int}.
static func spare_reward(floor_number: int, tier: MonsterTier) -> Dictionary:
	var b := reward_base(floor_number)
	return {"gold": _tier_reward(3 * b, tier), "exp": _tier_reward(2 * b, tier)}


## Kill: 3B EXP + 1B gold, × tier multiplier. Returns {"gold": int, "exp": int}.
static func kill_reward(floor_number: int, tier: MonsterTier) -> Dictionary:
	var b := reward_base(floor_number)
	return {"gold": _tier_reward(b, tier), "exp": _tier_reward(3 * b, tier)}


## Boss with a spare/kill choice: 8 × the normal reward of the chosen option.
static func boss_reward(floor_number: int, spared: bool) -> Dictionary:
	var b := reward_base(floor_number)
	if spared:
		return {"gold": 24 * b, "exp": 16 * b}
	return {"gold": 8 * b, "exp": 24 * b}


## Susie (floor 11, no choice): 5B gold + 5B EXP.
static func susie_reward() -> Dictionary:
	var b := reward_base(11)
	return {"gold": 5 * b, "exp": 5 * b}


static func _tier_reward(amount: int, tier: MonsterTier) -> int:
	var r: Array = TIER_REWARD[tier]
	return round_half_up(amount * r[0], r[1])


# ---------------------------------------------------------------- equipment (§9.7, §9.9)

static func sword_attack(equipment_tier: int) -> int:
	return SWORD_ATK_PER_TIER * equipment_tier


static func armor_defense(equipment_tier: int) -> int:
	return ARMOR_DEF_PER_TIER * equipment_tier


## Tier of swords/armor found in chests: ceil(k / 5).
static func chest_equipment_tier(floor_number: int) -> int:
	_check_floor(floor_number)
	return ceil_div(floor_number, 5)


## Tier sold in the Tem Shop on a shop floor: k / 5 + 3.
@warning_ignore("integer_division")
static func shop_equipment_tier(floor_number: int) -> int:
	assert(is_shop_floor(floor_number), "not a shop floor: %d" % floor_number)
	return floor_number / 5 + 3


## Price of one sword or one armor: 8 × T².
static func equipment_price(equipment_tier: int) -> int:
	return 8 * equipment_tier * equipment_tier


# ---------------------------------------------------------------- food (§9.8)

## HP restored by food (never above max HP; the caller clamps).
static func food_heal(max_hp: int, size: FoodSize) -> int:
	return round_half_up(max_hp * FOOD_HEAL_PERCENT[size], 100)


## Tem Shop price: 4B / 8B / 16B where B is the shop floor's reward base.
static func food_price(floor_number: int, size: FoodSize) -> int:
	return FOOD_PRICE_B[size] * reward_base(floor_number)


# ---------------------------------------------------------------- mazes (§9.10)

## Maze and encounter rules of the floor's band: width, height, steps_min,
## steps_max, chests_min, chests_max (all inclusive ranges).
static func maze_rules(floor_number: int) -> Dictionary:
	_check_floor(floor_number)
	for band: Dictionary in MAZE_BANDS:
		if floor_number >= band["first"] and floor_number <= band["last"]:
			return band.duplicate()
	return {}


# ---------------------------------------------------------------- random picks

## Picks a key of `weights` ({key: int weight}) using rng. Deterministic for a
## seeded RandomNumberGenerator, which makes it testable.
static func pick_weighted(weights: Dictionary, rng: RandomNumberGenerator) -> Variant:
	var total := 0
	for key: Variant in weights:
		total += int(weights[key])
	var roll := rng.randi_range(1, total)
	for key: Variant in weights:
		roll -= int(weights[key])
		if roll <= 0:
			return key
	return weights.keys().back()
