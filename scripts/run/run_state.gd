class_name RunState
extends RefCounted
## Everything about the current run (GDD §7): floor, level, HP, gold, EXP and
## the inventory with the equipped sword and armor. Pure logic: scenes read it
## and change it through these methods; every number comes from Balance.
##
## - Max HP, ATK and DEF are worked out from the level and the equipment, so
##   they always agree with Balance (GDD §9.2, §9.7).
## - EXP, decision K1 (docs/decisions/0003-gdd-yorumlari.md): the counter holds
##   the EXP collected towards the next level. A level up spends what it needs
##   and the rest carries over, so one reward can give several levels.
## - The equipped sword and armor are not in the inventory list (decision 0006).
## - Game Over resets everything (GDD §5.5, §7.5): reset().
## A call that breaks a rule (a negative amount, eating a sword) is a bug and
## fails an assert. A refusal the player can cause (too little gold) is a return
## value. No randomness here.
## Tests: tests/unit/test_run_state.gd

## A new run starts on floor 1 (GDD §5.5).
const FIRST_FLOOR := 1

var _floor_number: int
var _level: int
var _hp: int
var _gold: int
var _exp_points: int
var _inventory: Array[Item] = []
var _sword: Item
var _armor: Item


func _init() -> void:
	reset()


## Start values of a new run (GDD §7.1). Also what Game Over does (§5.5).
func reset() -> void:
	_floor_number = FIRST_FLOOR
	_level = Balance.START_LEVEL
	_hp = max_hp()
	_gold = Balance.START_GOLD
	_exp_points = 0
	_inventory.clear()
	_sword = null
	_armor = null


# ---------------------------------------------------------------- reading

func floor_number() -> int:
	return _floor_number


func level() -> int:
	return _level


func hp() -> int:
	return _hp


func max_hp() -> int:
	return Balance.max_hp_for_level(_level)


## ATK of the level plus the equipped sword (GDD §9.2, §9.7).
func attack() -> int:
	var bonus := _sword.attack_bonus() if _sword != null else 0
	return Balance.base_attack_for_level(_level) + bonus


## DEF of the level plus the equipped armor (GDD §9.2, §9.7).
func defense() -> int:
	var bonus := _armor.defense_bonus() if _armor != null else 0
	return Balance.base_defense_for_level(_level) + bonus


func gold() -> int:
	return _gold


## EXP collected towards the next level (decision K1).
func exp_points() -> int:
	return _exp_points


## EXP the current level needs for the next one (GDD §9.2); 0 at the max level.
func exp_to_next_level() -> int:
	return Balance.exp_to_next_level(_level)


## The carried items in the order they came in; the equipped sword and armor are
## not in it. This is a copy: change the inventory through the methods below.
func inventory() -> Array[Item]:
	return _inventory.duplicate()


## The equipped sword, or null.
func sword() -> Item:
	return _sword


## The equipped armor, or null.
func armor() -> Item:
	return _armor


func is_dead() -> bool:
	return _hp <= 0


# ---------------------------------------------------------------- changing

## One floor down through the hole (GDD §4.2). The last floor has no hole.
func descend() -> void:
	assert(_floor_number < Balance.FLOOR_COUNT, "no floor below %d" % _floor_number)
	_floor_number += 1


## Loses HP, never going below 0. 0 HP is Game Over (GDD §5.5).
func take_damage(amount: int) -> void:
	assert(amount >= 0, "negative damage: %d" % amount)
	_hp = maxi(0, _hp - amount)


## Gains HP up to the max HP. Returns the HP actually gained.
func heal(amount: int) -> int:
	assert(amount >= 0, "negative healing: %d" % amount)
	var before := _hp
	_hp = mini(max_hp(), _hp + amount)
	return _hp - before


func add_gold(amount: int) -> void:
	assert(amount >= 0, "negative gold: %d" % amount)
	_gold += amount


## Pays `amount` gold. With too little gold it returns false and changes nothing.
func spend_gold(amount: int) -> bool:
	assert(amount >= 0, "negative price: %d" % amount)
	if amount > _gold:
		return false
	_gold -= amount
	return true


## Adds EXP and levels up while the counter reaches the next level (GDD §9.2,
## decision K1). Each level up gives max HP +10 and HP +10; ATK +1 and DEF +1
## come with the level. At the max level the counter stays at 0 (decision 0006).
## Returns the number of levels gained.
func add_exp(amount: int) -> int:
	assert(amount >= 0, "negative EXP: %d" % amount)
	_exp_points += amount
	var gained := 0
	while _level < Balance.MAX_LEVEL and _exp_points >= exp_to_next_level():
		_exp_points -= exp_to_next_level()
		_level += 1
		_hp += Balance.HP_PER_LEVEL
		gained += 1
	if _level >= Balance.MAX_LEVEL:
		_exp_points = 0
	return gained


## Puts a found or bought item at the end of the inventory. New equipment is
## not equipped by itself (GDD §7.2).
func add_item(item: Item) -> void:
	assert(item != null, "no item")
	_inventory.append(item)


## Equips the sword or the armor at `index` of the inventory (GDD §7.2: one
## sword and one armor at a time). The item it replaces takes its place in the
## list, so the list does not shift; with nothing to replace, it leaves the list.
func equip(index: int) -> void:
	_check_index(index)
	var item := _inventory[index]
	assert(item.is_equipment(), "item %d is not a sword or an armor" % index)
	var previous := _sword if item.kind == Item.Kind.SWORD else _armor
	if item.kind == Item.Kind.SWORD:
		_sword = item
	else:
		_armor = item
	if previous == null:
		_inventory.remove_at(index)
	else:
		_inventory[index] = previous


## Eats the food at `index` of the inventory (GDD §7.3). It heals a part of the
## max HP (GDD §9.8) and is used up, even at full HP. Returns the HP gained.
func eat(index: int) -> int:
	_check_index(index)
	var item := _inventory[index]
	assert(item.is_food(), "item %d is not food" % index)
	_inventory.remove_at(index)
	return heal(Balance.food_heal(max_hp(), item.size))


## Negative indices would count from the end of the list: refuse them too.
func _check_index(index: int) -> void:
	assert(index >= 0 and index < _inventory.size(), "no item at %d" % index)
