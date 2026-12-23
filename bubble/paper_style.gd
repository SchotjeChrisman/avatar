class_name PaperStyle
extends RefCounted
## The look that the speech bubble and the menu share, light or dark like the
## rest of the desktop.

enum Ink { NORMAL, QUIET }

const RADIUS := 16
const BUTTON_RADIUS := 9
const TEXT_COLORS: Array[String] = [
	"font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color",
]

var paper := Color("fffdf8")
var _ink := Color("2a211b")
var _quiet_ink := Color("7d6f64")
var _button := Color("f1e7d9")
var _hovered_button := Color("e6d5bf")


static func of_the_desktop() -> PaperStyle:
	var style := PaperStyle.new()
	if DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode():
		style.paper = Color("2b2623")
		style._ink = Color("f5eee6")
		style._quiet_ink = Color("b3a79c")
		style._button = Color("433b35")
		style._hovered_button = Color("5a4f46")
	return style


func apply_to_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", _box(paper, RADIUS, Vector2(14.0, 8.0)))


func apply_to_text(control: Control, font_size: int, ink := Ink.NORMAL) -> void:
	var color := _ink if ink == Ink.NORMAL else _quiet_ink
	control.add_theme_font_size_override("font_size", font_size)
	for color_name in TEXT_COLORS:
		control.add_theme_color_override(color_name, color)


func apply_to_button(button: Button, font_size: int) -> void:
	apply_to_text(button, font_size)
	button.add_theme_color_override("font_disabled_color", _ink)
	for state: String in ["normal", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, _box(_button, BUTTON_RADIUS, Vector2(12.0, 4.0)))
	for state: String in ["hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, _box(_hovered_button, BUTTON_RADIUS, Vector2(12.0, 4.0)))


## A button without a box of its own, for something that should not stand out.
func apply_to_quiet_button(button: Button, font_size: int) -> void:
	apply_to_text(button, font_size, Ink.QUIET)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _box(color: Color, radius: int, margin: Vector2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = margin.x
	box.content_margin_right = margin.x
	box.content_margin_top = margin.y
	box.content_margin_bottom = margin.y
	return box
