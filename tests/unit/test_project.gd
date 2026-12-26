extends GutTest
## Checks project settings that every platform depends on.


func test_version_is_set() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version")
	assert_ne(version, "")


func test_title_text_is_translated() -> void:
	assert_eq(tr("TITLE_NAME"), "Magia EX")
