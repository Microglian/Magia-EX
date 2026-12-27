class_name MapPieceData
extends Resource
## A square of terrain, 4 by 4 cells, from which battle maps are put together.

const SIDE: int = 4

@export var id: String
## Themes it suits. Empty means all.
@export var themes: PackedStringArray = []
@export var weight: int = 10
## Four rows of four signs, seen from above:
##   0 to 4  ground or a building of this height
##   c       a crate, which can be broken
##   C       a stack of two crates
##   p       a platform at altitude 2, with open space below
##   h       a hazard on the ground
@export var rows: PackedStringArray = []
