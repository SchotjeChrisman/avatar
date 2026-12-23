class_name Cursor
extends Node
## Where the cursor is as the character sees it, and how interesting that is.

const SMALLEST_MOVE := 1.0

var desktop: Desktop
## In logical pixels from the window's top left corner, at the character's normal
## size; UNKNOWN when nobody tells.
var place := Desktop.UNKNOWN
var seconds_since_moved := INF


func _process(delta: float) -> void:
	seconds_since_moved += delta
	if desktop.cursor.is_finite() and desktop.window_corner.is_finite():
		_move_to(_to_window(desktop.cursor))


func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and not desktop.cursor.is_finite():
		_move_to(motion.position)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT and not desktop.cursor.is_finite():
		place = Desktop.UNKNOWN


## Turns a place on the desktop into one in the window.
func _to_window(on_desktop: Vector2) -> Vector2:
	var size := get_window().content_scale_factor / desktop.pixels_per_logical_pixel()
	return (on_desktop - desktop.window_corner) / size


func _move_to(new_place: Vector2) -> void:
	if place.is_finite() and place.distance_to(new_place) < SMALLEST_MOVE:
		return
	# The first place it is seen at is no movement.
	if place.is_finite():
		seconds_since_moved = 0.0
	place = new_place
