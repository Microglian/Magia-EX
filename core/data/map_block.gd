class_name MapBlock
extends Resource
## A box of terrain. Later blocks replace earlier ones where they overlap.

@export var kind: BattleGrid.Cell = BattleGrid.Cell.SOLID
@export var from: Vector3i
## The opposite corner, included in the box.
@export var to: Vector3i
## How much damage each cell takes before breaking. -1 cannot be broken.
@export var durability: int = BattleGrid.UNBREAKABLE
