class_name ProtagonistData
extends Resource
## A girl who can lead a run, and how her route differs.

@export var id: String
@export var unit_id: String
@export var school: String
## Two sentences for the selection screen.
@export var about_key: String
@export var school_name_key: String
@export var route_key: String
## Position on the selection screen.
@export var order: int = 0
## Suggested to new players.
@export var is_recommended: bool = false

## How many times likelier the gacha is to give a girl of her own school than another.
@export var schoolmate_weight: int = 3
## Percent of maximum HP that everyone gets back after a won battle.
@export var recovery_percent: int = 15
## Items to choose from after a battle.
@export var reward_choices: int = 3
## How many steps ahead the kinds of places are known.
@export var map_sight: int = 3
## Battles give up to this many tickets more or fewer, by luck.
@export var ticket_luck: int = 0
@export var start_items: PackedStringArray = []
