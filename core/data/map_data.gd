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
## Where soldiers start.
@export var helper_cells: Array[Vector3i] = []
## People on the player's side who belong to the map, such as civilians.
@export var bystanders: Array[MapUnit] = []
@export var enemies: Array[MapUnit] = []
@export var objective: BattleObjective
