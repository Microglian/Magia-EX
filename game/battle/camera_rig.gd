class_name CameraRig
extends Node3D
## Looks at a point on the map. Turns in quarter steps, so that sprites are always
## seen at an angle, and tilts within limits, so that they never look flat.

const TILTS: PackedFloat32Array = [22.0, 34.0, 48.0]
const NEAREST: float = 9.0
const FARTHEST: float = 44.0
const SMOOTH: float = 9.0
## A battle starts close enough to see the characters well.
const START: float = 15.0
## From farther away than this, units are shown as pins with their faces.
const PIN_DISTANCE: float = 21.0

## Keeps the subject above the buttons at the bottom of the screen, or below a window
## at the top. Shares of the distance.
const HIGH: float = -0.045
const LOW: float = 0.03

var camera := Camera3D.new()
## Whether something covers the top of the screen.
var is_lowered: bool = false
## Quarter turns from the starting direction.
var turns: int = 0
var tilt_index: int = 1
var distance: float = 24.0
var focus: Vector3
var bounds: AABB

var _yaw: float = PI / 4.0
var _pitch: float = deg_to_rad(TILTS[1])
var _distance: float = 24.0
var _lift: float = HIGH


func _init() -> void:
	camera.fov = 30.0
	camera.near = 0.5
	camera.far = 260.0
	add_child(camera)


func start(map_size: Vector3i, at: Vector3) -> void:
	bounds = AABB(Vector3.ZERO, Vector3(map_size))
	distance = START
	_distance = distance
	focus = at
	position = at
	_update_view(1.0)


func rotate_view(steps: int) -> void:
	turns += steps


func next_tilt() -> void:
	tilt_index = (tilt_index + 1) % TILTS.size()


func zoom(factor: float) -> void:
	distance = clampf(distance * factor, NEAREST, FARTHEST)


func look(at: Vector3) -> void:
	focus = at.clamp(bounds.position, bounds.end)


## Looks at a unit, but leans towards the middle of the battlefield, where most of
## the others are.
func look_at_unit(at: Vector3) -> void:
	var middle: Vector3 = bounds.get_center()
	look(at.lerp(Vector3(middle.x, at.y, middle.z), 0.35))


## Slides the view along the ground by a movement in pixels.
func pan(pixels: Vector2) -> void:
	var height: float = get_viewport().get_visible_rect().size.y
	var world: float = 2.0 * _distance * tan(deg_to_rad(camera.fov) / 2.0) / height
	var right: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _yaw)
	var back: Vector3 = Vector3.BACK.rotated(Vector3.UP, _yaw)
	look(focus - right * pixels.x * world - back * pixels.y * world / sin(_pitch))
	position = focus


func shows_pins() -> bool:
	return _distance > PIN_DISTANCE


func yaw() -> float:
	return _yaw


func pitch() -> float:
	return _pitch


## The horizontal grid direction that looks most like this direction on the screen.
func grid_direction(on_screen: Vector2) -> Vector3i:
	# Aim a little to one side, because grid directions are diagonal on the screen.
	var world: Vector3 = Vector3(on_screen.x, 0.0, on_screen.y).rotated(
		Vector3.UP, turns * PI / 2.0
	)
	return Vector3i(world.round())


func _process(delta: float) -> void:
	_update_view(1.0 - exp(-SMOOTH * delta))


func _update_view(weight: float) -> void:
	_yaw = lerpf(_yaw, PI / 4.0 + turns * PI / 2.0, weight)
	_pitch = lerpf(_pitch, deg_to_rad(TILTS[tilt_index]), weight)
	_distance = lerpf(_distance, distance, weight)
	position = position.lerp(focus, weight)
	var direction := Vector3(0.0, sin(_pitch), cos(_pitch)).rotated(Vector3.UP, _yaw)
	camera.position = direction * _distance
	camera.basis = Basis.looking_at(-direction)
	_lift = lerpf(_lift, LOW if is_lowered else HIGH, weight)
	camera.v_offset = _distance * _lift
