class_name EffectData
extends Resource
## One thing that an ability does. Abilities combine several.

enum Kind {
	DAMAGE, HEAL, SHIELD, STATUS,
	## Forced movement of the target, or a leap by the caster. See Push.
	MOVE,
	## Changes when the target acts. See Shift.
	TIMELINE,
	## Changes the cells in the area. See Terrain.
	TERRAIN,
	SUMMON,
	## Gives or takes mana or EX. See Gauge.
	RESOURCE,
	## Removes harmful statuses.
	CLEANSE,
	## Brings back the ally defeated most recently, in the target cell.
	REVIVE,
	## Puts the caster's whole side back as it was before the previous turn.
	REWIND,
}
enum To {
	TARGETS,
	SELF,
	## For abilities that touch everyone: only the caster's opponents, or only her side.
	ENEMIES,
	ALLIES,
}
enum Stat { ATTACK, MAGIC, DEFENCE, MAX_HP }
enum Push {
	## Away from the caster, sideways.
	AWAY,
	## Towards the caster, sideways.
	TOWARDS,
	UP,
	DOWN,
	## The caster flies to a free cell beside the target.
	CASTER_TO_TARGET,
	## The caster appears in the target cell, whatever is in between.
	CASTER_TO_CELL,
}
enum Shift { ADVANCE, DELAY, IMMEDIATE, EXTRA_TURN }
enum Terrain { DAMAGE, MAKE_PLATFORM, MAKE_WALL }
enum Gauge { MANA, EX }
enum When {
	ALWAYS,
	CASTER_IS_ABOVE,
	CASTER_IS_BELOW,
	## The target is grounded, but has been knocked into the air.
	TARGET_IS_AIRBORNE,
	TARGET_BELOW_HALF_HP,
	TARGET_HAS_STATUS,
	TARGET_IS_GROUNDED,
	## In the air for any reason.
	TARGET_IS_IN_THE_AIR,
}

@export var kind: Kind = Kind.DAMAGE
@export var to: To = To.TARGETS
@export var when: When = When.ALWAYS
@export var when_status: String = ""

## Damage, healing and shields: percent of this stat of the caster.
## Terrain and resources: a plain amount. Revival: percent of maximum HP. Advance and delay: percent of a full gauge.
@export var power: int = 100
@export var stat: Stat = Stat.ATTACK
## Damage only: extra power for each cell the caster is above the target.
@export var power_per_height: int = 0

@export var status_id: String = ""
@export var turns: int = 1

@export var push: Push = Push.AWAY
@export var distance: int = 1

@export var shift: Shift = Shift.ADVANCE
@export var terrain: Terrain = Terrain.DAMAGE
@export var gauge: Gauge = Gauge.MANA
@export var summon_id: String = ""
