class_name PictureSizes
extends Resource
## Where the head is in each girl's battle pictures, so that the game can draw every girl
## at a matching size. docs/ART_GUIDE.md explains how to measure a picture.

const FILE: String = "res://data/art/picture_sizes.tres"

## For each picture, such as "s3_hero/form_1/battle_front": the file's width and height,
## then the row of the top of her hair and the row of her chin, in pixels from the top.
## A chin of 0 means that it can't be seen, and the chin of the front picture is used.
@export var pictures: Dictionary[String, Vector4i] = {}


## Her height and head height as parts of the visible picture's height, or zero if the
## picture is not measured. Someone may have swapped the file, so its size must match.
func proportions(key: String, size: Vector2i, visible: Rect2i) -> Vector2:
	var row: Vector4i = pictures.get(key, Vector4i.ZERO)
	if row.x != size.x or row.y != size.y or not visible.has_area():
		return Vector2.ZERO
	var body: float = visible.end.y - row.z
	if body <= 0.0 or row.w <= row.z:
		return Vector2(maxf(body, 0.0), 0.0) / visible.size.y
	return Vector2(body, row.w - row.z) / visible.size.y
