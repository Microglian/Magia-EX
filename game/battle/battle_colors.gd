class_name BattleColors
extends RefCounted
## Colours with a fixed meaning in battle. Each is always paired with a shape,
## pattern or word.

const ALLY := Color("5cc8ff")
const FOE := Color("ff5a6e")
const MOVE := Color("6fe0ff")
const FLIGHT := Color("b79cff")
const DANGER := Color("ffab3d")
const WARNING := Color("ff3d3d")
const TARGET := Color("ffe066")
const AREA := Color("ff7ab8")
const HEAL := Color("7dffa0")
const SHIELD := Color("bfe4ff")
const MANA := Color("7a8cff")
const EX := Color("ffcf4a")


static func side(battle_side: int) -> Color:
	return ALLY if battle_side == Battle.PLAYER else FOE
