class_name PassiveData
extends Resource
## Effects that happen by themselves when something occurs in battle.

enum Trigger {
	TURN_STARTED,
	## Another unit on the same side finished moving.
	ALLY_MOVED,
	## Any unit used a spell.
	SPELL_CAST,
	## The bearer lost HP or shield.
	WAS_HIT,
	## The bearer defeated an opponent.
	DEFEATED_OPPONENT,
}

@export var id: String
@export var name_key: String
@export var trigger: Trigger
## For triggers caused by another unit: how near it must be. 0 means any distance.
@export var within: int = 0
## "Targets" means the unit that caused the trigger.
@export var effects: Array[EffectData] = []
