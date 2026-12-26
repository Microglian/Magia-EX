class_name BattleObjective
extends Resource
## How a battle is won. It is always lost when every magical girl is defeated.

enum Kind { DEFEAT_ALL, DEFEAT_TARGET, SURVIVE }

@export var kind: Kind = Kind.DEFEAT_ALL
## For SURVIVE: the battle is won when this many rounds have passed.
@export var rounds: int = 0
