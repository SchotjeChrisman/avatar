class_name HyprlandDesktop
extends Desktop
## Asks Hyprland what Wayland does not tell.

const SECONDS_BETWEEN_CURSOR_QUESTIONS := 1.0 / 30.0
const SECONDS_BETWEEN_WINDOW_QUESTIONS := 0.5

var _cursor_request: HyprlandRequest
var _windows_request: HyprlandRequest
var _screens_request: HyprlandRequest
var _orders: Array[HyprlandRequest] = []
## Only the newest move counts, so the next one waits for the last to be done.
var _move: HyprlandRequest
var _next_corner := UNKNOWN
var _is_refreshing := false
var _screen_entries: Array[Dictionary] = []
var _seconds_to_cursor_question := 0.0
var _seconds_to_window_question := 0.0


func _process(delta: float) -> void:
	_seconds_to_cursor_question -= delta
	_seconds_to_window_question -= delta
	_read_answers()
	_send_next_move()
	if _seconds_to_window_question <= 0.0 and _windows_request == null and _screens_request == null and _move == null:
		_seconds_to_window_question = SECONDS_BETWEEN_WINDOW_QUESTIONS
		_windows_request = HyprlandRequest.new("j/clients")
		_screens_request = HyprlandRequest.new("j/monitors")
	if _seconds_to_cursor_question <= 0.0 and _cursor_request == null:
		_seconds_to_cursor_question = SECONDS_BETWEEN_CURSOR_QUESTIONS
		_cursor_request = HyprlandRequest.new("cursorpos")


func pixels_per_logical_pixel() -> float:
	# Without a screen index, because Wayland rounds the scale up for one.
	return DisplayServer.screen_get_scale()


func place_window(corner: Vector2, size: Vector2) -> void:
	_set_window_size(size)
	_order("resize", size)
	if corner.is_finite():
		move_window(corner)


func refresh_window_corner() -> void:
	_seconds_to_window_question = 0.0
	# An answer that is on its way may be from before the last drag.
	_windows_request = null
	_screens_request = null
	_is_refreshing = true


func is_refreshing_window_corner() -> bool:
	return _is_refreshing


func move_window(corner: Vector2) -> void:
	window_corner = corner
	_next_corner = corner
	# What Hyprland is answering now is about the place before this move.
	_windows_request = null
	_send_next_move()


## Hyprland's Lua way to move or resize a window of any app.
static func order_for(action: String, numbers: Vector2, process_id: int) -> String:
	return "dispatch hl.dsp.window.%s({ x = %d, y = %d, window = \"pid:%d\" })" % [
		action, roundi(numbers.x), roundi(numbers.y), process_id]


func _order(action: String, numbers: Vector2) -> HyprlandRequest:
	var order := HyprlandRequest.new(order_for(action, numbers, OS.get_process_id()))
	_orders.append(order)
	return order


func _send_next_move() -> void:
	if _move != null and _move in _orders:
		return
	_move = null
	if _next_corner.is_finite():
		_move = _order("move", _next_corner)
		_next_corner = UNKNOWN


func _read_answers() -> void:
	if _screens_request != null and _screens_request.is_done():
		_read_screens(_screens_request.reply)
		_screens_request = null
	# Not before the screens: those tell whether Hyprland had to move the window.
	if _windows_request != null and _windows_request.is_done() and _screens_request == null:
		_read_windows(_windows_request.reply)
		_is_refreshing = false
		_windows_request = null
	if _cursor_request != null and _cursor_request.is_done():
		if not _cursor_request.reply.is_empty():
			cursor = HyprlandAnswers.cursor_from(_cursor_request.reply)
		_cursor_request = null
	for order: HyprlandRequest in _orders.duplicate():
		if not order.is_done():
			continue
		_orders.erase(order)
		if order.reply.strip_edges() != "ok":
			push_warning("Hyprland did not move the window: '%s'" % order.reply)


## An empty answer means Hyprland was too busy; what was known still holds.
func _read_screens(reply: String) -> void:
	if reply.is_empty():
		return
	_screen_entries = HyprlandAnswers.entries_of(reply)
	screens.assign(_screen_entries.map(HyprlandAnswers.area_of))
	whole_screens.assign(screens)


func _read_windows(reply: String) -> void:
	if reply.is_empty():
		return
	var windows := HyprlandAnswers.entries_of(reply)
	var own_window := HyprlandAnswers.window_of_process(windows, OS.get_process_id())
	window_corner = HyprlandAnswers.corner_of(own_window)
	video_area = HyprlandAnswers.video_area(own_window, windows, _screen_entries)
	is_fullscreen_app_in_front = HyprlandAnswers.is_covered(own_window, windows, _screen_entries)
