class_name RunRules
extends Resource
## The numbers that decide how a run feels. Change them in data/run/rules.tres.

@export var id: String = "rules"
@export var areas: int = 3
## Steps in each area, including the camp before the boss and the boss.
@export var steps: int = 7
@export var start_tickets: int = 10
@export var start_money: int = 60
@export var team_size: int = 5
@export var soldiers_in_battle: int = 2

## For each EncounterData.Kind, in order: battle, elite, rescue, boss.
@export var tickets: PackedInt32Array = [2, 4, 2, 6]
@export var money: PackedInt32Array = [30, 60, 30, 100]
## Chance of a 1, 2 and 3 star item in rewards, in percent, for each kind of battle.
@export var reward_rarity: Array[Vector3i] = [
	Vector3i(60, 33, 7), Vector3i(0, 70, 30), Vector3i(50, 40, 10), Vector3i(0, 30, 70),
]
## Tickets for each civilian who is safe at the end of a rescue.
@export var ticket_per_civilian: int = 1
## Everyone gets this much HP back after a boss.
@export var boss_recovery_percent: int = 40

## Percent changes to enemies in each area, and for each step within it.
@export var enemy_hp: PackedInt32Array = [-15, 15, 45]
@export var enemy_attack: PackedInt32Array = [-15, 5, 25]
@export var enemy_hp_per_step: int = 3
@export var enemy_attack_per_step: int = 2

@export var camp_rest_percent: int = 45
@export var camp_training: int = 8

@export var ticket_price: int = 30
@export var tickets_in_shop: int = 3
## Prices of 1, 2 and 3 star items.
@export var item_prices: PackedInt32Array = [35, 70, 140]
@export var items_in_shop: int = 5
@export var heal_price: int = 40
@export var heal_percent: int = 35
@export var revive_price: int = 110
@export var revive_percent: int = 50

## Each duplicate of a girl raises her main stats by this percentage, up to the limit.
@export var constellation_percent: int = 8
@export var most_constellations: int = 6
## Each step of a soldier's training.
@export var soldier_rank_percent: int = 20
