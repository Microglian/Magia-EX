class_name AiData
extends Resource
## What a computer-controlled unit cares about. Higher numbers matter more.

@export var id: String
@export var damage: float = 1.0
## Extra value for defeating a target.
@export var defeat: float = 60.0
## Value of healing, shields and helpful effects.
@export var support: float = 1.0
## Value of pushes, delays and harmful effects.
@export var disrupt: float = 1.0
## Cost of hitting its own side.
@export var friendly_fire: float = 1.5
## The distance it likes to keep from its nearest opponent, and how strongly.
@export var liked_distance: int = 1
@export var keep_distance: float = 2.0
## Stays close to its own side, to shield or surround.
@export var stay_together: float = 0.0
## How much it avoids hazards and places where opponents can attack it.
@export var caution: float = 1.0
