class_name TerrainView
extends Node3D
## Builds the look of the battlefield from the grid.

const SHADER: Shader = preload("res://game/battle/terrain.gdshader")
const WATER_SHADER: Shader = preload("res://game/battle/water.gdshader")

## Colours for each map theme.
const THEMES: Dictionary[String, Dictionary] = {
	"rooftops": {
		"wall": Color("4a4a68"), "top": Color("77789a"), "line": Color("c4ccf2"),
		"windows": 1.0, "sky_top": Color("0d0b26"), "sky_low": Color("6b4a8c"),
		"sun": Color("aab4ff"), "sun_energy": 0.9, "ambient": Color("9a98c0"),
	},
	"street": {
		"wall": Color("7a5a5e"), "top": Color("a98579"), "line": Color("ffe2bd"),
		"windows": 0.8, "sky_top": Color("4b3a6e"), "sky_low": Color("ff9a62"),
		"sun": Color("ffc995"), "sun_energy": 1.2, "ambient": Color("a487a8"),
	},
	"shrine": {
		"wall": Color("6b5548"), "top": Color("8a9a6c"), "line": Color("f3e3b8"),
		"windows": 0.0, "sky_top": Color("2d5f8c"), "sky_low": Color("f6cfa0"),
		"sun": Color("fff0c8"), "sun_energy": 1.2, "ambient": Color("a9b4a4"),
	},
	"harbor": {
		"wall": Color("3f5a6e"), "top": Color("7c8f99"), "line": Color("d6f0ff"),
		"windows": 0.2, "sky_top": Color("10233f"), "sky_low": Color("4f8aa0"),
		"sun": Color("bfe0ff"), "sun_energy": 0.9, "ambient": Color("86a3b8"),
	},
	"corrupted": {
		"wall": Color("4a2f45"), "top": Color("7a5a70"), "line": Color("ff9fb8"),
		"windows": 0.3, "sky_top": Color("1c0a18"), "sky_low": Color("8c2f4a"),
		"sun": Color("ffb0b8"), "sun_energy": 0.9, "ambient": Color("a07a94"),
	},
	"sky": {
		"wall": Color("8d95a8"), "top": Color("a9c79a"), "line": Color("ffffff"),
		"windows": 0.0, "sky_top": Color("2f78cf"), "sky_low": Color("cfeeff"),
		"sun": Color("fff3da"), "sun_energy": 1.3, "ambient": Color("a8c4e6"),
	},
}

var _grid: BattleGrid
var _look: Dictionary
var _solid := MeshInstance3D.new()
var _platforms := MeshInstance3D.new()
var _water := MeshInstance3D.new()
var _hazards := CellOverlay.new()
var _solid_material := ShaderMaterial.new()
var _platform_material := StandardMaterial3D.new()


func build(grid: BattleGrid, theme: String) -> void:
	_look = THEMES[theme]
	_solid_material.shader = SHADER
	_solid_material.set_shader_parameter("wall_color", _look["wall"])
	_solid_material.set_shader_parameter("top_color", _look["top"])
	_solid_material.set_shader_parameter("line_color", _look["line"])
	_solid_material.set_shader_parameter("windows", _look["windows"])
	_platform_material.albedo_color = Color("4fb8e0", 0.6)
	_platform_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_platform_material.emission_enabled = true
	_platform_material.emission = Color("1b5f8a")
	_solid.material_override = _solid_material
	_platforms.material_override = _platform_material
	add_child(_solid)
	add_child(_platforms)
	var water_material := ShaderMaterial.new()
	water_material.shader = WATER_SHADER
	_water.material_override = water_material
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_water)
	add_child(_hazards)
	_add_light_and_sky()
	if grid.has_floor:
		_add_floor(grid.size)
		_add_distant_city(grid.size)
	refresh(grid)


## Rebuilds the terrain. Call after cells change.
func refresh(grid: BattleGrid) -> void:
	_grid = grid
	var solid := SurfaceTool.new()
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var platforms := SurfaceTool.new()
	platforms.begin(Mesh.PRIMITIVE_TRIANGLES)
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hazards: Dictionary[Vector3i, Array] = {}
	for i: int in grid.kinds.size():
		var cell: Vector3i = grid.cell_at(i)
		match grid.kinds[i]:
			BattleGrid.Cell.SOLID:
				var shade: float = 0.92 + 0.08 * ((cell.x + cell.y + cell.z) % 2)
				var is_breakable: bool = grid.durability[i] != BattleGrid.UNBREAKABLE
				var color := Color(shade, shade, shade, 1.0 if is_breakable else 0.0)
				for direction: Vector3i in BattleGrid.DIRECTIONS:
					if not grid.is_solid(cell + direction):
						_add_side(solid, Vector3(cell), Vector3.ONE, direction, color)
			BattleGrid.Cell.PLATFORM:
				for direction: Vector3i in BattleGrid.DIRECTIONS:
					_add_side(
						platforms, Vector3(cell) + Vector3(0.03, -0.06, 0.03),
						Vector3(0.94, 0.08, 0.94), direction, Color.WHITE
					)
			BattleGrid.Cell.WATER:
				_add_side(water, Vector3(cell), Vector3(1.0, 0.02, 1.0), Vector3i.UP, Color.WHITE)
			BattleGrid.Cell.HAZARD:
				hazards[cell] = [Color("ff4a2a"), CellOverlay.Pattern.CROSS]
	_solid.mesh = solid.commit()
	_platforms.mesh = platforms.commit()
	_water.mesh = water.commit()
	_hazards.show_marks(hazards)


## Cuts away terrain that hides either point from the camera.
func reveal(point: Vector3, second: Vector3) -> void:
	_solid_material.set_shader_parameter("focus_point", point)
	_solid_material.set_shader_parameter("second_point", second)


static func _add_side(
	tool: SurfaceTool, corner: Vector3, box: Vector3, direction: Vector3i, color: Color
) -> void:
	var out := Vector3(direction)
	var side := Vector3(direction.y, direction.z, direction.x).abs()
	var up := Vector3(direction.z, direction.x, direction.y).abs()
	var start: Vector3 = corner + box * out.max(Vector3.ZERO)
	var points: Array[Vector3] = [
		start, start + box * side, start + box * (side + up), start + box * up,
	]
	# Front faces are clockwise in Godot.
	var is_clockwise: bool = side.cross(up).dot(out) < 0.0
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if not is_clockwise:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		tool.set_normal(out)
		tool.set_color(color)
		tool.add_vertex(points[i])


func _add_light_and_sky() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58.0, 24.0, 0.0)
	sun.light_color = _look["sun"]
	sun.light_energy = _look["sun_energy"]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = _look["sky_top"]
	sky_material.sky_horizon_color = _look["sky_low"]
	sky_material.ground_horizon_color = _look["sky_low"]
	sky_material.ground_bottom_color = Color(_look["sky_low"]).lerp(_look["sky_top"], 0.6)
	sky_material.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _look["ambient"]
	environment.ambient_light_energy = 0.9
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _add_floor(size: Vector3i) -> void:
	var floor_mesh := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_side(
		tool, Vector3(0.0, -0.5, 0.0), Vector3(size.x, 0.5, size.z), Vector3i.UP,
		Color(0.55, 0.55, 0.6, 0.0)
	)
	floor_mesh.mesh = tool.commit()
	floor_mesh.material_override = _solid_material
	add_child(floor_mesh)
	var around := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400.0, 400.0)
	around.mesh = plane
	around.position = Vector3(size.x / 2.0, -0.52, size.z / 2.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(_look["wall"]).darkened(0.45)
	around.material_override = material
	add_child(around)


## Plain buildings outside the battlefield, always in the same places.
func _add_distant_city(size: Vector3i) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var center := Vector3(size.x / 2.0, 0.0, size.z / 2.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 90:
		var angle: float = random.randf() * TAU
		var away: float = random.randf_range(30.0, 95.0)
		var box := Vector3(
			random.randi_range(3, 8), random.randi_range(2, 5 + int(away / 6.0)), random.randi_range(3, 8)
		)
		var corner: Vector3 = (center + Vector3(cos(angle), 0.0, sin(angle)) * away).floor()
		corner.y = -0.5
		for direction: Vector3i in BattleGrid.DIRECTIONS:
			if direction != Vector3i.DOWN:
				_add_side(tool, corner, box, direction, Color(0.6, 0.6, 0.7, 0.0))
	var city := MeshInstance3D.new()
	city.mesh = tool.commit()
	city.material_override = _solid_material
	city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(city)
