class_name GameTheme
extends RefCounted
## The look shared by every screen. Text is a rounded Japanese font, which covers
## English, kana and kanji.

const TEXT_FONT: Font = preload("res://assets/fonts/MPLUSRounded1c-Medium.ttf")
const BOLD_FONT: Font = preload("res://assets/fonts/MPLUSRounded1c-ExtraBold.ttf")

const INK := Color("2b2145")
const PAPER := Color("fffdf8")
const PINK := Color("ff7fb2")
const NAVY := Color("1d1838")
const SOFT := Color("d9d2ee")

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme:
		return _theme
	_theme = Theme.new()
	_theme.default_font = TEXT_FONT
	_theme.default_font_size = 18
	_theme.set_font("font", "Button", BOLD_FONT)
	_theme.set_stylebox("normal", "Button", box(PAPER, 14, Color("cbbfe8"), 2))
	_theme.set_stylebox("hover", "Button", box(Color("fff0f7"), 14, PINK, 3))
	_theme.set_stylebox("pressed", "Button", box(PINK, 14, Color("c94a83"), 3))
	_theme.set_stylebox("hover_pressed", "Button", box(PINK, 14, Color("c94a83"), 3))
	_theme.set_stylebox("disabled", "Button", box(Color("8d86a8", 0.75), 14, Color("6f688a"), 2))
	_theme.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 14, PINK, 4))
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		_theme.set_color(state, "Button", INK)
	_theme.set_color("font_pressed_color", "Button", Color.WHITE)
	_theme.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	_theme.set_color("font_disabled_color", "Button", Color("3f3958"))
	_theme.set_stylebox("panel", "PanelContainer", box(Color(NAVY, 0.86), 16, Color("6a5fa0"), 2))
	_theme.set_color("font_color", "Label", Color.WHITE)
	return _theme


static func box(fill: Color, radius: int, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(width)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


static func label(text: String, size: int, is_bold: bool = false, color: Color = Color.WHITE) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	if is_bold:
		result.add_theme_font_override("font", BOLD_FONT)
	return result


## Keeps a full-screen control clear of cameras and rounded corners on phones.
static func apply_safe_area(control: Control) -> void:
	var window: Vector2 = DisplayServer.window_get_size()
	var safe: Rect2 = DisplayServer.get_display_safe_area()
	if not OS.has_feature("mobile") or window.x <= 0.0 or safe.size.x <= 0.0:
		return
	var scale: Vector2 = control.get_viewport_rect().size / window
	control.offset_left = safe.position.x * scale.x
	control.offset_top = safe.position.y * scale.y
	control.offset_right = -(window.x - safe.end.x) * scale.x
	control.offset_bottom = -(window.y - safe.end.y) * scale.y
