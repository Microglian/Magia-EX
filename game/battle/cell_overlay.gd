class_name CellOverlay
extends MultiMeshInstance3D
## Coloured marks on cells: flat tiles, or whole cubes for areas.

enum Pattern { PLAIN, STRIPES, CROSS, DOTS }

const SHADER: Shader = preload("res://game/battle/overlay.gdshader")

var _is_cube: bool


func _init(is_cube: bool = false, priority: int = 0) -> void:
	_is_cube = is_cube
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _cube() if is_cube else _tile()
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.render_priority = priority
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `marks` maps each cell to [Color, Pattern].
func show_marks(marks: Dictionary[Vector3i, Array]) -> void:
	multimesh.instance_count = marks.size()
	var i: int = 0
	for cell: Vector3i in marks:
		var origin: Vector3 = Vector3(cell) + Vector3(0.5, 0.5 if _is_cube else 0.04, 0.5)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, origin))
		var color: Color = marks[cell][0]
		var pattern: Pattern = marks[cell][1]
		multimesh.set_instance_color(i, color)
		var shared: int = _shared_sides(cell, marks) if _is_cube else 0
		multimesh.set_instance_custom_data(i, Color(pattern, shared, 1.0 if _is_cube else 0.0))
		i += 1


func clear() -> void:
	multimesh.instance_count = 0


## One bit for each side that touches another marked cell. Those sides are not
## drawn, so that a large area stays see-through.
static func _shared_sides(cell: Vector3i, marks: Dictionary[Vector3i, Array]) -> int:
	var shared: int = 0
	for side: int in BattleGrid.DIRECTIONS.size():
		if marks.has(cell + BattleGrid.DIRECTIONS[side]):
			shared |= 1 << side
	return shared


static func _tile() -> Mesh:
	var tile := PlaneMesh.new()
	tile.size = Vector2(0.94, 0.94)
	return tile


## A cube with a full square of UV on every side, which BoxMesh does not have.
static func _cube() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in BattleGrid.DIRECTIONS.size():
		var direction: Vector3i = BattleGrid.DIRECTIONS[index]
		var out: Vector3 = Vector3(direction) * 0.49
		var side: Vector3 = Vector3(direction.y, direction.z, direction.x) * 0.49
		var up: Vector3 = out.cross(side).normalized() * 0.49
		var corners: Array[Vector3] = [out - side - up, out + side - up, out + side + up, out - side + up]
		var uvs: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_uv(uvs[i])
			tool.set_uv2(Vector2(index, 0.0))
			tool.add_vertex(corners[i])
	return tool.commit()
