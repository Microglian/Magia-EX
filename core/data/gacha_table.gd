class_name GachaTable
extends Resource
## Rates and guarantees of a gacha.

@export var id: String
## Rarity to its chance, in tenths of a percent. They add up to 1000.
@export var rates: Dictionary[int, int] = {}
## A magical girl comes at the latest with this pull.
@export var girl_within: int = 12
