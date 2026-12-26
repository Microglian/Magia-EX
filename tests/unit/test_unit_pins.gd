extends GutTest
## Units turn into map pins when the camera is far away, and can still be pressed.

var scene: BattleScene


func before_each() -> void:
	BattleScene.map_id = "rooftops"
	scene = (load("res://game/battle/battle_scene.tscn") as PackedScene).instantiate()
	add_child_autofree(scene)


func _zoom(distance: float) -> void:
	scene.camera.distance = distance
	scene.camera._update_view(1.0)
	for view: UnitView in scene.player.views.values():
		view.update_view(scene.camera, 1.0)
	var views: Array[UnitView] = scene.player.views.values()
	scene.badges._spread_pins(views)


func test_battle_starts_with_full_pictures() -> void:
	_zoom(CameraRig.START)
	for view: UnitView in scene.player.views.values():
		assert_eq(view.pin, 0.0)


func test_zooming_out_shows_pins_and_zooming_in_removes_them() -> void:
	_zoom(CameraRig.FARTHEST)
	for view: UnitView in scene.player.views.values():
		assert_eq(view.pin, 1.0)
	_zoom(CameraRig.NEAREST)
	for view: UnitView in scene.player.views.values():
		assert_eq(view.pin, 0.0)


func test_every_pin_can_be_pressed() -> void:
	_zoom(CameraRig.FARTHEST)
	for view: UnitView in scene.player.views.values():
		var middle: Vector2 = scene.badges.screen_rect(view).get_center()
		assert_eq(scene.unit_under(middle), view.unit_id, view.data.id)
