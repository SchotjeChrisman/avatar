extends Node3D

const WINDOW_SIZE := Vector2(420.0, 520.0)

@onready var _click_area: ClickArea = $ClickArea


func _ready() -> void:
	var window := get_window()
	# Without a screen index, because Wayland rounds the scale up for one.
	window.size = Vector2i(WINDOW_SIZE * DisplayServer.screen_get_scale())
	window.size_changed.connect(_click_area.refresh)
	_click_area.refresh()


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		print("clicked at ", Vector2i(click.position))
