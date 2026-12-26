extends GutTest
## Checks the content files.


func test_content_has_no_mistakes() -> void:
	assert_eq("\n".join(ContentValidator.problems()), "")


func test_validator_notices_mistakes() -> void:
	var unit := UnitData.new()
	unit.id = "t_broken"
	unit.name_key = "NO_SUCH_TEXT"
	unit.ability_ids = ["no_such_ability"]
	assert_eq(ContentValidator.unit_problems(unit).size(), 3)
	var ability := AbilityData.new()
	ability.id = "t_broken"
	ability.name_key = "TITLE_NAME"
	ability.shape = GridShapes.Shape.LINE
	assert_eq(ContentValidator.ability_problems(ability).size(), 2)
