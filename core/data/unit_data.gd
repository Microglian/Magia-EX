class_name UnitData
extends Resource
## The playable version of one magical girl form, or an enemy or soldier.

enum Element { NONE, FLAME, WATER, WIND, THUNDER, LIGHT, DARK }
enum Family { MAGICAL_GIRL, SOLDIER, GHOUL, DEMON, WITCH }

@export var id: String
@export var name_key: String
@export var family: Family = Family.MAGICAL_GIRL
## Units with the same character ID are forms of the same girl.
@export var character_id: String
@export var form_id: String = "form_1"
@export var rarity: int = 4
@export var element: Element = Element.NONE
## FLY means that the unit can fly by spending mana. It walks otherwise.
@export var movement: MoveMap.Mode = MoveMap.Mode.FLY
## Mana to leave the ground. Usually 12 to 18, and lower for girls at home in the air.
@export var take_off_cost: int = 15
## Cells filled: width, height, depth.
@export var body: Vector3i = Vector3i.ONE
## Cells of the body, counted from its lowest corner, where attacks hurt far more.
@export var weak_spot: Array[Vector3i] = []

@export var max_hp: int = 100
@export var attack: int = 20
@export var magic: int = 20
@export var defence: int = 20
@export var resistance: int = 20
@export var speed: int = 100
@export var move: int = 5
@export var max_mana: int = 60
@export var mana_regen: int = 15

## In the order shown to the player. The first is the basic attack.
@export var ability_ids: PackedStringArray = []
@export var passive_ids: PackedStringArray = []
@export var ai_id: String = "ranged"
