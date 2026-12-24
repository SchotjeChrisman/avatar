class_name AvatarMenu
extends PanelContainer
## What the person can do with the avatar itself, on a right click.

signal size_changed(steps: int)
signal hide_requested
signal mute_changed(is_wanted: bool)
signal start_at_login_changed(is_wanted: bool)
signal quit_requested

const FONT_SIZE := 15
const WIDTH := 210.0
const SECONDS_UNTIL_IT_CLOSES := 8.0

## The middle of its lower edge, in logical pixels of the window.
var anchor := Vector2(244.0, 236.0)
var is_muted := false:
	set(value):
		is_muted = value
		_mute.text = "Unmute" if value else "Mute"

var _smaller := Button.new()
var _bigger := Button.new()
var _hide := Button.new()
var _mute := Button.new()
var _start_at_login := Button.new()
var _quit := Button.new()
var _seconds_open := 0.0


func _init() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.custom_minimum_size.x = WIDTH
	var sizes := HBoxContainer.new()
	sizes.add_theme_constant_override("separation", 6)
	_smaller.text = "Smaller"
	_bigger.text = "Bigger"
	_quit.text = "Quit"
	_hide.text = "Hide (%s)" % ("⌃⌥A shows it" if OS.get_name() == "macOS" else "avatar toggle shows it")
	for button: Button in [_smaller, _bigger]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sizes.add_child(button)
	rows.add_child(sizes)
	for button: Button in [_hide, _mute, _start_at_login, _quit]:
		rows.add_child(button)
	add_child(rows)
	_smaller.pressed.connect(func() -> void: size_changed.emit(-1))
	_bigger.pressed.connect(func() -> void: size_changed.emit(1))
	_hide.pressed.connect(func() -> void: hide_requested.emit())
	_mute.pressed.connect(func() -> void: mute_changed.emit(not is_muted))
	is_muted = false
	_start_at_login.pressed.connect(_toggle_start_at_login)
	_quit.pressed.connect(func() -> void: quit_requested.emit())
	visible = false


func open() -> void:
	_seconds_open = 0.0
	visible = true
	var style := PaperStyle.of_the_desktop()
	style.apply_to_panel(self)
	for button: Button in [_smaller, _bigger, _hide, _mute, _start_at_login, _quit]:
		style.apply_to_button(button, FONT_SIZE)
	_show_start_at_login()
	reset_size()
	position = anchor - Vector2(size.x / 2.0, size.y)
	print_verbose("menu opened")


func close() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_seconds_open = 0.0 if get_global_rect().has_point(get_global_mouse_position()) else _seconds_open + delta
	if _seconds_open > SECONDS_UNTIL_IT_CLOSES:
		close()


func _show_start_at_login() -> void:
	_start_at_login.visible = LoginItem.is_supported()
	_start_at_login.text = "Start at login: %s" % ("on" if LoginItem.is_on() else "off")


func _toggle_start_at_login() -> void:
	start_at_login_changed.emit(not LoginItem.is_on())
	_show_start_at_login()
