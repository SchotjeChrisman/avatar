class_name Absence
extends Node
## Knows whether the computer has been left alone.

const SECONDS_BETWEEN_CHECKS := 0.5

var is_left_alone := false
var after_seconds := 240


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = SECONDS_BETWEEN_CHECKS
	timer.timeout.connect(_check)
	add_child(timer)
	timer.start()


func _check() -> void:
	# The add-on would take the display of anything else for one of Wayland.
	if DisplayServer.get_name() not in ["Wayland", "macOS"]:
		return
	var display := DisplayServer.window_get_native_handle(DisplayServer.DISPLAY_HANDLE)
	is_left_alone = DesktopWindow.is_left_alone(display, after_seconds) != 0
