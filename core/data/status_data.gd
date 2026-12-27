class_name StatusData
extends Resource
## A temporary effect on a unit.

@export var id: String
@export var name_key: String
## True for effects the bearer wants to have.
@export var helpful: bool = true
@export var max_stacks: int = 1
## Changes to stats in percent for each stack, such as {"speed": 20}.
@export var stat_percent: Dictionary[String, int] = {}
@export var blocks_move: bool = false
## The bearer loses her turn.
@export var blocks_turn: bool = false
## Ends as soon as the bearer is hurt.
@export var ends_when_hurt: bool = false
## Cancels the next enemy spell that hits the bearer, then ends.
@export var nullifies_spell: bool = false
## Computer-controlled opponents able to attack the bearer choose her first.
@export var draws_attacks: bool = false
## The bearer always counts as being in cover.
@export var gives_cover: bool = false
## Harmful: when an ally of the unit that applied this damages the bearer without
## defeating it, that unit strikes too, with this percent of her attack. Then it ends.
@export var follow_up_power: int = 0
## Percent of maximum HP lost at the start of each turn, for each stack.
@export var damage_percent: int = 0
