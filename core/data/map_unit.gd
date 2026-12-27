class_name MapUnit
extends Resource
## A unit placed on a map.

@export var unit_id: String
@export var cell: Vector3i
## Marks the unit that "defeat the target" refers to.
@export var is_target: bool = false
## Changes to the unit, such as more HP later in a run. See UnitData.with_loadout().
@export var loadout: Dictionary = {}
