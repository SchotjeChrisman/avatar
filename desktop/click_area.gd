class_name ClickArea
extends Node
## Lets the character catch clicks while everything around it passes them on to
## the window below. Follows the character as it moves.

const SECONDS_BETWEEN_FITS := 0.25

## Off while nothing is on screen: then every click passes at once, without
## waiting for a drawn frame that may not come.
var catches_clicks := true:
	set(value):
		if value == catches_clicks:
			return
		catches_clicks = value
		if value:
			refresh()
		else:
			_let_everything_through()

var _is_wayland := DisplayServer.get_name() == "Wayland"
var _is_waiting_for_frame := false
## No rows are an area too, so this starts as something no frame gives.
var _applied_rows := PackedInt32Array([-1])


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = SECONDS_BETWEEN_FITS
	timer.timeout.connect(refresh)
	add_child(timer)
	timer.start()
	refresh()


## Fits the click area to the next drawn frame.
func refresh() -> void:
	if _is_waiting_for_frame:
		return
	_is_waiting_for_frame = true
	RenderingServer.frame_post_draw.connect(_request_drawn_frame, CONNECT_ONE_SHOT)


## Copies the frame in the background, because reading it at once would make the
## GPU wait and the animation hitch.
func _request_drawn_frame() -> void:
	var texture := RenderingServer.texture_get_rd_texture(get_window().get_texture().get_rid())
	var size := get_window().size
	var device := RenderingServer.get_rendering_device()
	var error := device.texture_get_data_async(texture, 0, _fit_to_frame.bind(size))
	if error != OK:
		_is_waiting_for_frame = false
		push_error("cannot read the drawn frame: %s" % error_string(error))


func _fit_to_frame(pixels: PackedByteArray, size: Vector2i) -> void:
	_is_waiting_for_frame = false
	if not catches_clicks:
		return
	if pixels.size() != size.x * size.y * 4:
		# The window was resized in between; the next fit has the new size.
		return
	var started := Time.get_ticks_usec()
	var frame := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, pixels)
	if _is_wayland:
		_set_rows(ClickRows.of(frame, DisplayServer.screen_get_scale()))
	else:
		_set_outline(Silhouette.outline_of(frame))
	print_verbose("click area fitted in %.1f ms" % ((Time.get_ticks_usec() - started) / 1000.0))


func _let_everything_through() -> void:
	if _is_wayland:
		_set_rows(PackedInt32Array())
	else:
		_set_outline(PackedVector2Array())


## Godot would send the area to a Wayland desktop pixel by pixel, which stalls
## the app for up to seconds.
func _set_rows(rows: PackedInt32Array) -> void:
	if rows == _applied_rows:
		return
	_applied_rows = rows
	DesktopWindow.set_click_area(
			DisplayServer.window_get_native_handle(DisplayServer.DISPLAY_HANDLE),
			DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE),
			rows)


func _set_outline(outline: PackedVector2Array) -> void:
	# An empty polygon would make the whole window catch clicks.
	get_window().mouse_passthrough = outline.is_empty()
	get_window().mouse_passthrough_polygon = outline
