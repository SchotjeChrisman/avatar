class_name MacDesktop
extends Desktop

const SECONDS_BETWEEN_LOOKS := 0.5

var _seconds_to_look := 0.0


func _ready() -> void:
	DesktopWindow.stay_above_everything(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE))
	_look_around()


func _process(delta: float) -> void:
	cursor = Vector2(DisplayServer.mouse_get_position()) / pixels_per_logical_pixel()
	window_corner = Vector2(get_window().position) / pixels_per_logical_pixel()
	_seconds_to_look -= delta
	if _seconds_to_look <= 0.0:
		_seconds_to_look = SECONDS_BETWEEN_LOOKS
		_look_around()


func pixels_per_logical_pixel() -> float:
	# Godot sizes every Mac window by the sharpest screen that is connected.
	return DisplayServer.screen_get_max_scale()


func place_window(corner: Vector2, size: Vector2) -> void:
	_set_window_size(size)
	if corner.is_finite():
		move_window(corner)


func move_window(corner: Vector2) -> void:
	get_window().position = Vector2i((corner * pixels_per_logical_pixel()).round())


func hide_key_presses() -> int:
	return DesktopWindow.hide_key_presses()


func _look_around() -> void:
	is_fullscreen_app_in_front = DesktopWindow.is_fullscreen_app_in_front() != 0
	screens.clear()
	whole_screens.clear()
	for index in DisplayServer.get_screen_count():
		var usable := Rect2(DisplayServer.screen_get_usable_rect(index))
		var whole := Rect2(DisplayServer.screen_get_position(index), DisplayServer.screen_get_size(index))
		screens.append(_in_logical_pixels(usable))
		whole_screens.append(_in_logical_pixels(whole))


func _in_logical_pixels(area: Rect2) -> Rect2:
	return Rect2(area.position / pixels_per_logical_pixel(), area.size / pixels_per_logical_pixel())
