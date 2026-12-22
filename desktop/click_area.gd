class_name ClickArea
extends Node
## Lets the character catch clicks while everything around it passes them on to
## the window below.

var _is_wayland := DisplayServer.get_name() == "Wayland"


## Fits the click area to the next drawn frame. Reading a frame back makes the
## GPU wait, so call this when the outline has changed and not every frame.
func refresh() -> void:
	if not RenderingServer.frame_post_draw.is_connected(_fit_to_drawn_frame):
		RenderingServer.frame_post_draw.connect(_fit_to_drawn_frame, CONNECT_ONE_SHOT)


func _fit_to_drawn_frame() -> void:
	var started := Time.get_ticks_usec()
	var frame := get_window().get_texture().get_image()
	if _is_wayland:
		_set_rows(frame)
	else:
		_set_outline(frame)
	print_verbose("click area fitted in %.1f ms" % ((Time.get_ticks_usec() - started) / 1000.0))


## Godot would send the area to a Wayland desktop pixel by pixel, which stalls
## the app for up to seconds.
func _set_rows(frame: Image) -> void:
	DesktopWindow.set_click_area(
			DisplayServer.window_get_native_handle(DisplayServer.DISPLAY_HANDLE),
			DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE),
			ClickRows.of(frame, DisplayServer.screen_get_scale()))


func _set_outline(frame: Image) -> void:
	var outline := Silhouette.outline_of(frame)
	# An empty polygon would make the whole window catch clicks.
	get_window().mouse_passthrough = outline.is_empty()
	get_window().mouse_passthrough_polygon = outline
