class_name ClickArea
extends Node
## Lets the character catch clicks while everything around it passes them on to
## the window below.


## Fits the click area to the next drawn frame. On Wayland, Godot sends the
## area to the compositor pixel by pixel, so call this when the outline has
## really changed and not every frame.
func refresh() -> void:
	if not RenderingServer.frame_post_draw.is_connected(_fit_to_drawn_frame):
		RenderingServer.frame_post_draw.connect(_fit_to_drawn_frame, CONNECT_ONE_SHOT)


func _fit_to_drawn_frame() -> void:
	var window := get_window()
	var outline := Silhouette.outline_of(window.get_texture().get_image())
	# An empty polygon would make the whole window catch clicks.
	window.mouse_passthrough = outline.is_empty()
	window.mouse_passthrough_polygon = outline
	print_verbose("click area fitted to %d points" % outline.size())
