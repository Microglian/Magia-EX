class_name EncounterData
extends Resource
## A group of enemies that can be met in a run.

enum Kind { BATTLE, ELITE, RESCUE, BOSS }

@export var id: String
@export var kind: Kind = Kind.BATTLE
## Which areas it appears in, counted from 0.
@export var areas: PackedInt32Array = []
## How often it appears compared to others.
@export var weight: int = 10
## Counted from 0. Harder groups wait for later steps of an area.
@export var first_step: int = 0
@export var enemy_ids: PackedStringArray = []
## Bosses fight on this map. The others get a generated one.
@export var map_id: String = ""
## Rescue only: how many people need protection.
@export var civilians: int = 0

@export_group("Tutorial")
## Only for the tutorial, so it appears in no area.
@export var is_tutorial: bool = false
## Percent added to the usual strength of the enemies.
@export var enemy_hp_change: int = 0
@export var enemy_attack_change: int = 0
## Every magical girl starts with at least this much EX.
@export var start_ex: int = 0
