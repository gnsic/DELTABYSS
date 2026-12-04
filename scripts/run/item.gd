class_name Item
extends RefCounted
## One thing Kris can carry (GDD §7.2, §7.3): a sword or an armor of an
## equipment tier T (GDD §9.7), or a food of a size (GDD §9.8). The bonuses come
## from Balance. Item names (GDD §7.7) arrive with the item data task (M8-T1).
## Tests: tests/unit/test_item.gd

enum Kind { SWORD, ARMOR, FOOD }

var kind := Kind.SWORD
## Equipment tier T of a sword or an armor; 0 for food.
var tier := 0
## Size of a food; not used by swords and armor.
var size := Balance.FoodSize.SMALL


static func sword(equipment_tier: int) -> Item:
	return _equipment(Kind.SWORD, equipment_tier)


static func armor(equipment_tier: int) -> Item:
	return _equipment(Kind.ARMOR, equipment_tier)


static func food(food_size: Balance.FoodSize) -> Item:
	var item := Item.new()
	item.kind = Kind.FOOD
	item.size = food_size
	return item


static func _equipment(equipment_kind: Kind, equipment_tier: int) -> Item:
	assert(equipment_tier >= 1, "equipment tiers start at 1: %d" % equipment_tier)
	var item := Item.new()
	item.kind = equipment_kind
	item.tier = equipment_tier
	return item


func is_equipment() -> bool:
	return kind != Kind.FOOD


func is_food() -> bool:
	return kind == Kind.FOOD


## ATK this item gives while equipped: 6 × T for a sword (GDD §9.7).
func attack_bonus() -> int:
	return Balance.sword_attack(tier) if kind == Kind.SWORD else 0


## DEF this item gives while equipped: 4 × T for an armor (GDD §9.7).
func defense_bonus() -> int:
	return Balance.armor_defense(tier) if kind == Kind.ARMOR else 0
