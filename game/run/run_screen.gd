class_name RunScreen
extends VBoxContainer
## One screen of a run. Screens read the run, call its functions, and then ask RunScene
## to save and show whatever comes next.

## Something in the run changed.
signal changed
signal leave_requested

var run: Run


func _init() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


## Builds the screen. Called once, when `run` is set.
func build() -> void:
	pass


## Parts of the screen that the tutorial can point at.
func find_parts(_id: String) -> Array[Control]:
	return []


func heading(text: String, details: String = "") -> void:
	var title: Label = GameTheme.label(text, 30, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	if details != "":
		var more: Label = GameTheme.label(details, 17, false, GameTheme.SOFT)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		more.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(more)


func spacer() -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(gap)


## Lets the player choose a girl. Calls `action` with her.
func pick_member(title: String, is_offered: Callable, action: Callable) -> void:
	var picker := MemberPicker.new()
	picker.open(title, run.members.filter(is_offered), action)
	get_tree().root.add_child(picker)
	tree_exiting.connect(picker.queue_free)
