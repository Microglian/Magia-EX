class_name AbilityData
extends Resource
## An ability: how it is aimed, what it costs and what it does.

enum Aim {
	SELF,
	## One unit that the ability can affect.
	UNIT,
	## Any cell that is not solid.
	CELL,
	## One of the six directions from the caster.
	DIRECTION,
}
enum Affects { ENEMIES, ALLIES, EVERYONE }

@export var id: String
@export var name_key: String
@export var aim: Aim = Aim.UNIT
@export var affects: Affects = Affects.ENEMIES
## Steps to the target cell. Lines, beams and cones use `reach` instead.
@export var attack_range: int = 1
@export var needs_sight: bool = true
@export var shape: GridShapes.Shape = GridShapes.Shape.SINGLE
## Length or radius of the shape. For chains, the longest jump.
@export var reach: int = 1
@export var chain_count: int = 3
## Columns only: extra cells on every side.
@export var width: int = 0
@export var mana_cost: int = 0
## EX techniques use the whole EX gauge instead of mana.
@export var is_ex: bool = false
## The unit's turns before it can be used again.
@export var cooldown: int = 0
@export var once_per_battle: bool = false
## The caster marks the area now, and it strikes when her next turn starts, so that
## everyone can see it coming.
@export var winds_up: bool = false
## Leaves the unit free to use another ability in the same turn.
@export var is_quick: bool = false
## Spells use magical damage and can be nullified. Other abilities are physical.
@export var is_spell: bool = false
@export var effects: Array[EffectData] = []


## True if the ability is meant to hurt or hinder opponents.
func is_hostile() -> bool:
	return affects != Affects.ALLIES
