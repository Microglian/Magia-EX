class_name UnitView
extends Node3D
## Shows one unit as a sprite that faces the camera, with its shadow and drop line.
## The node's origin is the middle of the underside of the unit's body.

const HOVER: float = 0.05

var unit_id: int
var data: UnitData
var side: int
var facing: Vector3i = Vector3i(0, 0, 1)
## Shown values. They change when an event is animated, not when the rules decide it.
var hp: int
var shield: int = 0
var is_gone: bool = false
## Above 0 while another layer is highlighted.
var fade: float = 0.0
var is_ghost: bool = false

var _sprite := Sprite3D.new()
var _line := MeshInstance3D.new()
var _shadow := MeshInstance3D.new()
var _pose: String = ""
var _tint := Color.WHITE
var _time: float = 0.0
var _ground: float = 0.0


func setup(unit: BattleUnit) -> void:
	unit_id = unit.id
	data = unit.data
	side = unit.side
	facing = unit.facing
	hp = unit.hp
	shield = unit.shield
	_time = unit.id * 0.7
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sprite)
	var color: Color = BattleColors.side(side)
	var line := BoxMesh.new()
	line.size = Vector3(0.035, 1.0, 0.035)
	_line.mesh = line
	_line.material_override = _flat(Color(color, 0.75))
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.34 * data.body.x
	disc.bottom_radius = disc.top_radius
	disc.height = 0.01
	_shadow.mesh = disc
	_shadow.material_override = _flat(Color(0.05, 0.03, 0.12, 0.55))
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow)


## Where a unit's view stands for a cell.
static func place(cell: Vector3i, body: Vector3i) -> Vector3:
	return Vector3(cell) + Vector3(body.x / 2.0, 0.0, body.z / 2.0)


func center() -> Vector3:
	return position + Vector3(0.0, data.body.y * 0.5, 0.0)


func head() -> Vector3:
	return position + Vector3(0.0, data.body.y * 0.98, 0.0)


func set_pose(pose: String) -> void:
	_pose = pose


## Colours the sprite for a moment, such as white when hit.
func flash(color: Color, duration: float) -> void:
	_tint = color
	create_tween().tween_property(self, "_tint", Color.WHITE, duration)


## The height of the first surface below, for the shadow and drop line.
func update_ground(grid: BattleGrid) -> void:
	var cell := Vector3i(position.floor())
	var y: int = clampi(floori(position.y + 0.05), 0, grid.size.y - 1)
	_ground = -1.0
	while y >= 0:
		var here := Vector3i(clampi(cell.x, 0, grid.size.x - 1), y, clampi(cell.z, 0, grid.size.z - 1))
		if grid.kind(here) == BattleGrid.Cell.PLATFORM or grid.is_solid(here + Vector3i.DOWN):
			_ground = y
			return
		y -= 1
	if grid.has_floor:
		_ground = 0.0


func update_view(camera: CameraRig, delta: float) -> void:
	_time += delta
	var toward: Vector3 = Vector3.BACK.rotated(Vector3.UP, camera.yaw())
	var right: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, camera.yaw())
	var is_back: bool = Vector3(facing).dot(toward) < -0.01
	var art: BattleArt = CharacterArt.battle(data, is_back, _pose)
	_sprite.texture = art.texture
	_sprite.pixel_size = art.pixel_size
	_sprite.flip_h = Vector3(facing).dot(right) > 0.0
	_sprite.offset = art.offset * Vector2(-1.0 if _sprite.flip_h else 1.0, 1.0)
	_sprite.rotation.y = camera.yaw()
	# Seen from above, upright things look shorter. Narrowing the sprite by the same
	# amount keeps her proportions, and keeps her inside her own cell.
	var height: float = data.body.y * 0.97
	_sprite.scale = Vector3(height * cos(camera.pitch()), height, 1.0)
	var is_flying: bool = data.movement == MoveMap.Mode.FLY
	_sprite.position.y = (sin(_time * 2.2) * 0.5 + 0.6) * HOVER if is_flying else 0.0
	var shown: Color = _tint
	shown.a = (0.55 if is_ghost else 1.0) * (1.0 - fade * 0.65)
	_sprite.modulate = shown
	var gap: float = position.y - _ground
	_shadow.visible = _ground >= 0.0 and not is_ghost
	_shadow.position.y = -gap + 0.03
	_line.visible = gap > 0.1
	_line.scale.y = maxf(0.01, gap)
	_line.position.y = -gap / 2.0


static func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material
