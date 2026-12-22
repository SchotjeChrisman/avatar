extends Node3D

const WINDOW_SIZE := Vector2(420.0, 520.0)

@onready var _click_area: ClickArea = $ClickArea


func _ready() -> void:
	var window := get_window()
	window.size = Vector2i(WINDOW_SIZE * _pixels_per_logical_pixel())
	if OS.get_name() == "macOS":
		DesktopWindow.stay_above_everything(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE))
	window.size_changed.connect(_click_area.refresh)
	_click_area.refresh()


func _pixels_per_logical_pixel() -> float:
	if OS.get_name() == "macOS":
		# Godot sizes every Mac window by the sharpest screen that is connected.
		return DisplayServer.screen_get_max_scale()
	# Without a screen index, because Wayland rounds the scale up for one.
	return DisplayServer.screen_get_scale()


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		print("clicked at ", Vector2i(click.position))
