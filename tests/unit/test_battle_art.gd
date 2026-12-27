extends GutTest
## Pictures of any size and margin must show at the same size and stand on the ground.


func _picture(canvas: Vector2i, figure: Rect2i) -> Image:
	var image: Image = Image.create_empty(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
	image.fill_rect(figure, Color.WHITE)
	return image


## Height of the figure and of her feet above the ground, in world units.
func _measure(art: BattleArt, figure: Rect2i) -> Vector2:
	var canvas_height: float = art.texture.get_height()
	var feet: float = (canvas_height / 2.0 - figure.end.y + art.offset.y) * art.pixel_size
	return Vector2(figure.size.y * art.pixel_size, feet)


func test_size_and_margins_do_not_matter() -> void:
	for example: Array in [
		[Vector2i(100, 200), Rect2i(0, 0, 100, 200)],
		[Vector2i(400, 400), Rect2i(30, 20, 90, 180)],
		[Vector2i(61, 333), Rect2i(10, 100, 40, 233)],
	]:
		var figure: Rect2i = example[1]
		var art: BattleArt = BattleArt.from_image(_picture(example[0] as Vector2i, figure))
		var measured: Vector2 = _measure(art, figure)
		assert_almost_eq(measured.x, 1.0, 0.001)
		assert_almost_eq(measured.y, 0.0, 0.001)
		var middle: float = figure.position.x + figure.size.x / 2.0 - art.texture.get_width() / 2.0
		assert_almost_eq(middle + art.offset.x, 0.0, 0.001, "centred")


func test_almost_invisible_specks_do_not_matter() -> void:
	var figure := Rect2i(120, 60, 80, 160)
	var picture: Image = _picture(Vector2i(300, 300), figure)
	for corner: Vector2i in [Vector2i.ZERO, Vector2i(299, 299), Vector2i(0, 299)]:
		picture.set_pixelv(corner, Color(1.0, 1.0, 1.0, 5.0 / 255.0))
	var art: BattleArt = BattleArt.from_image(picture)
	assert_eq(art.visible_part, figure)
	assert_almost_eq(_measure(art, figure).x, 1.0, 0.001)
	assert_almost_eq(_measure(art, figure).y, 0.0, 0.001)


func test_pose_on_the_same_canvas_keeps_its_scale() -> void:
	var base: BattleArt = BattleArt.from_image(_picture(Vector2i(200, 300), Rect2i(50, 50, 100, 200)))
	var crouch := Rect2i(50, 150, 100, 100)
	var pose: BattleArt = BattleArt.from_image(_picture(Vector2i(200, 300), crouch), base)
	assert_almost_eq(_measure(pose, crouch).x, 0.5, 0.001)
	assert_almost_eq(_measure(pose, crouch).y, 0.0, 0.001)
	var other: BattleArt = BattleArt.from_image(_picture(Vector2i(90, 90), Rect2i(0, 0, 90, 90)), base)
	assert_almost_eq(_measure(other, Rect2i(0, 0, 90, 90)).x, 1.0, 0.001)


func test_every_unit_has_an_icon() -> void:
	CharacterArt.clear_cache()
	for unit: UnitData in Content.units():
		assert_gt(CharacterArt.icon(unit).get_width(), 0, unit.id)


func test_empty_picture_does_not_crash() -> void:
	assert_not_null(BattleArt.from_image(_picture(Vector2i(10, 10), Rect2i())))


func test_every_unit_has_a_picture_or_placeholder() -> void:
	for unit: UnitData in Content.units():
		for is_back: bool in [false, true]:
			for pose: String in ["", "attack", "hit"]:
				assert_not_null(CharacterArt.battle(unit, is_back, pose).texture, unit.id)


func test_a_long_weapon_does_not_make_her_small() -> void:
	var plain: BattleArt = BattleArt.from_image(_picture(Vector2i(100, 200), Rect2i(0, 0, 100, 200)))
	plain.fit_to_girl(1.0, 1.0 / 5.8)
	var armed: BattleArt = BattleArt.from_image(_picture(Vector2i(100, 250), Rect2i(0, 0, 100, 250)))
	armed.fit_to_girl(0.8, 0.8 / 5.8)
	assert_almost_eq(plain.pixel_size, armed.pixel_size, 0.00001)
	assert_almost_eq(plain.pixel_size * 200.0, BattleArt.GIRL_HEIGHT, 0.001)


func test_a_swapped_picture_of_another_size_is_not_measured() -> void:
	var sizes := PictureSizes.new()
	sizes.pictures["girl/form_1/battle_front"] = Vector4i(100, 200, 40, 70)
	var visible := Rect2i(0, 0, 100, 190)
	assert_almost_eq(sizes.proportions("girl/form_1/battle_front", Vector2i(100, 200), visible).x, 150.0 / 190.0, 0.001)
	assert_eq(sizes.proportions("girl/form_1/battle_front", Vector2i(101, 200), visible), Vector2.ZERO)
	assert_eq(sizes.proportions("other/form_1/battle_front", Vector2i(100, 200), visible), Vector2.ZERO)


## Girls who stand side by side must not look nearer or further away than each other.
func test_girls_match_in_height_and_head_size() -> void:
	CharacterArt.clear_cache()
	var bodies: Array[float] = []
	var heads: Array[float] = []
	for unit: UnitData in Content.units():
		if unit.family != UnitData.Family.MAGICAL_GIRL:
			continue
		var front: BattleArt = CharacterArt.battle(unit, false)
		if front.is_placeholder:
			continue
		assert_gt(front.heads, 0.0, unit.id + " is not measured")
		var back: BattleArt = CharacterArt.battle(unit, true)
		assert_almost_eq(back.heads, front.heads, 0.01, unit.id)
		bodies.append(sqrt(front.heads))
		heads.append(1.0 / sqrt(front.heads))
	assert_gt(bodies.size(), 0)
	assert_lt((bodies.max() as float) / (bodies.min() as float), 1.2, "heights")
	assert_lt((heads.max() as float) / (heads.min() as float), 1.2, "heads")
