class_name PlainDesktop
extends Desktop
## A Wayland desktop without a way to ask: it places the window itself and tells
## where the cursor is only while that is over the avatar.


func pixels_per_logical_pixel() -> float:
	# Without a screen index, because Wayland rounds the scale up for one.
	return DisplayServer.screen_get_scale()


func place_window(_corner: Vector2, size: Vector2) -> void:
	_set_window_size(size)


func move_window(_corner: Vector2) -> void:
	pass
