class_name MapData
extends Resource
## A battle: terrain, starting places, enemies and the objective.

@export var id: String
@export var name_key: String
@export var size: Vector3i = Vector3i(10, 6, 10)
@export var has_floor: bool = true
## Decides how the terrain looks, such as "rooftops".
@export var theme: String = "street"
@export var blocks: Array[MapBlock] = []
## One for each deployed magical girl.
@export var player_cells: Array[Vector3i] = []
@export var enemies: Array[MapUnit] = []
@export var objective: BattleObjective
