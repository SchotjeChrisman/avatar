class_name Touch
extends Node
## Tells apart what the pointer does to the character: a click, a stroke, a drag
## or asking for the menu. Clicks on the bubble never get here.

signal clicked(place: Vector2)
signal stroked(movement: Vector2)
signal dragged
signal menu_requested

## A hand is not quite steady when it clicks.
const SHORTEST_DRAG := 6.0

var _is_pressed := false
var _pressed_at := Vector2.ZERO


func _ready() -> void:
	# Merged movements would cancel out when a stroke goes back and forth.
	Input.use_accumulated_input = false


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		_press_or_release(button)
	var motion := event as InputEventMouseMotion
	if motion != null:
		_move(motion)


func _press_or_release(button: InputEventMouseButton) -> void:
	if button.pressed:
		print_verbose("clicked at ", Vector2i(button.position))
	if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
		menu_requested.emit()
	if button.button_index != MOUSE_BUTTON_LEFT:
		return
	if _is_pressed and not button.pressed:
		clicked.emit(_pressed_at)
	_is_pressed = button.pressed
	_pressed_at = button.position


func _move(motion: InputEventMouseMotion) -> void:
	# The desktop keeps the release to itself after a drag.
	_is_pressed = _is_pressed and motion.button_mask & MOUSE_BUTTON_MASK_LEFT != 0
	if not _is_pressed:
		stroked.emit(motion.relative)
	elif motion.position.distance_to(_pressed_at) >= SHORTEST_DRAG:
		_is_pressed = false
		dragged.emit()
