class_name RunWidgets
extends RefCounted
## Interface parts shared by the run's screens.

const RARITY_COLORS: Dictionary[int, Color] = {
	1: Color("b9c0d0"), 2: Color("8fd18a"), 3: Color("6fb4ff"), 4: Color("c79bff"), 5: Color("ffcf4a"),
}


static func rarity_color(rarity: int) -> Color:
	return RARITY_COLORS.get(rarity, Color.WHITE)


static func button(text: String, action: Callable, smallest := Vector2(190, 60)) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = smallest
	result.pressed.connect(action)
	# Lets a finger that starts on a button still scroll the list around it.
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	return result


## A yellow button for the main thing to do.
static func main_button(text: String, action: Callable, smallest := Vector2(230, 66)) -> Button:
	var result: Button = button(text, action, smallest)
	result.add_theme_stylebox_override("normal", GameTheme.box(Color("ffe27a"), 14, Color("c78a1c"), 3))
	result.add_theme_stylebox_override("hover", GameTheme.box(Color("fff0b0"), 14, Color("c78a1c"), 4))
	return result


static func wrapped(text: String, size: int, width: float, color: Color = Color.WHITE) -> Label:
	var result: Label = GameTheme.label(text, size, false, color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.custom_minimum_size.x = width
	return result


static func picture(texture: Texture2D, size: Vector2) -> TextureRect:
	var result := TextureRect.new()
	result.texture = texture
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	result.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	result.custom_minimum_size = size
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


## A unit's battle picture without empty margins.
static func full_texture(unit: UnitData) -> AtlasTexture:
	var art: BattleArt = CharacterArt.battle(unit, false)
	var part := AtlasTexture.new()
	part.atlas = art.texture
	part.region = Rect2(art.visible_part)
	return part


static func full_picture(unit: UnitData, size: Vector2) -> TextureRect:
	return picture(full_texture(unit), size)


static func face(unit: UnitData, side: float) -> TextureRect:
	return picture(CharacterArt.icon(unit), Vector2(side, side))


static func row(gap: int = 12) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", gap)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


static func column(gap: int = 10) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation", gap)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


static func panel(child: Control, border: Color = Color("6a5fa0")) -> PanelContainer:
	var result := PanelContainer.new()
	result.add_theme_stylebox_override("panel", GameTheme.box(Color(GameTheme.NAVY, 0.86), 16, border, 2))
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	result.add_child(child)
	return result


static func scroll(child: Control) -> ScrollContainer:
	var result := ScrollContainer.new()
	result.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_child(child)
	return result


static func bar(value: int, most: int, color: Color, width: float) -> ProgressBar:
	var result := ProgressBar.new()
	result.max_value = most
	result.value = value
	result.show_percentage = false
	result.custom_minimum_size = Vector2(width, 12)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.add_theme_stylebox_override("fill", _plain(color))
	result.add_theme_stylebox_override("background", _plain(Color("0f0b22")))
	return result


static func _plain(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	return style


## A button that holds a picture and words, in the colour of a rarity.
static func card(content: Control, border: Color, size: Vector2, action: Callable) -> Button:
	var result: Button = button("", action, size)
	result.clip_contents = true
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var fill := Color(GameTheme.NAVY, 0.92)
		if state in ["hover", "pressed", "hover_pressed"]:
			fill = GameTheme.NAVY.lightened(0.14)
		if state == "disabled":
			fill = Color(GameTheme.NAVY, 0.55)
		result.add_theme_stylebox_override(state, GameTheme.box(fill, 14, border, 5 if "pressed" in state else 2))
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_ignore_mouse(content)
	result.add_child(content)
	# Long descriptions make the card taller.
	content.minimum_size_changed.connect(func() -> void:
		result.custom_minimum_size.y = maxf(size.y, content.get_combined_minimum_size().y + 18.0))
	return result


static func _ignore_mouse(control: Control) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in control.get_children():
		if child is Control:
			_ignore_mouse(child as Control)


## One girl or soldier: face, name, stars and HP.
static func member_card(member: RunMember, action: Callable, width: float = 270.0) -> Button:
	var data: UnitData = member.data()
	var line: HBoxContainer = row(8)
	line.add_child(face(data, 64))
	var words: VBoxContainer = column(1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title: Label = GameTheme.label(RunText.text(data.name_key), 17, true)
	title.clip_text = true
	words.add_child(title)
	var marks: String = RunText.stars(data.rarity) if not member.is_soldier() else ""
	if member.constellation > 0:
		marks += " +%d" % member.constellation
	words.add_child(GameTheme.label(marks, 13, true, rarity_color(data.rarity)))
	if member.retired:
		words.add_child(GameTheme.label(RunText.text("RUN_RETIRED"), 14, true, BattleColors.FOE))
	else:
		words.add_child(bar(member.hp, data.max_hp, BattleColors.ALLY, 100))
		words.add_child(GameTheme.label("%s %d / %d" % [RunText.text("UI_HP"), member.hp, data.max_hp], 13))
	line.add_child(words)
	var result: Button = card(line, rarity_color(data.rarity), Vector2(width, 96), action)
	if member.retired:
		result.modulate = Color(0.7, 0.7, 0.75)
	return result


## One kind of item.
static func item_card(item: ItemData, amount: int, action: Callable, size := Vector2(250, 118)) -> Button:
	var words: VBoxContainer = column(2)
	var title: String = RunText.text(item.name_key)
	if amount > 1:
		title += " ×%d" % amount
	var top: Label = GameTheme.label(RunText.stars(item.rarity), 14, true, rarity_color(item.rarity))
	words.add_child(top)
	var label: Label = wrapped(title, 17, size.x - 20.0)
	label.add_theme_font_override("font", GameTheme.BOLD_FONT)
	words.add_child(label)
	var details: Label = wrapped(RunText.item(item), 13, size.x - 20.0, GameTheme.SOFT)
	words.add_child(details)
	return card(words, rarity_color(item.rarity), size, action)


static func clear(parent: Node) -> void:
	for child: Node in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
