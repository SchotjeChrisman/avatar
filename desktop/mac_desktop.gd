class_name MacDesktop
extends Desktop

const SECONDS_BETWEEN_LOOKS := 0.5
const SECONDS_BETWEEN_PLAYER_LOOKS := 1.0
## The last bit of a drag may be reported after the button is up.
const SECONDS_AFTER_DRAG := 0.5

var _seconds_to_look := 0.0
var _seconds_to_player_look := 0.0
var _seconds_of_drag_left := 0.0


func _ready() -> void:
	knows_who_plays = true
	may_play_sound = false
	DesktopWindow.stay_above_everything(DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE))
	_look_around()


func _process(delta: float) -> void:
	cursor = Vector2(DisplayServer.mouse_get_position()) / pixels_per_logical_pixel()
	window_corner = Vector2(get_window().position) / pixels_per_logical_pixel()
	_watch_drag(delta, DisplayServer.mouse_get_button_state() & MOUSE_BUTTON_MASK_LEFT != 0)
	_seconds_to_look -= delta
	if _seconds_to_look <= 0.0:
		_seconds_to_look = SECONDS_BETWEEN_LOOKS
		_look_around()
	_seconds_to_player_look -= delta
	if _seconds_to_player_look <= 0.0:
		_seconds_to_player_look = SECONDS_BETWEEN_PLAYER_LOOKS
		var players := Players.now()
		may_play_sound = Players.may_be_music_or_video(players)
		is_in_call = Players.is_in_call(players)
		video_area = Players.video_area(players, _main_screen_corner())


func pixels_per_logical_pixel() -> float:
	# Godot sizes every Mac window by the sharpest screen that is connected.
	return DisplayServer.screen_get_max_scale()


func place_window(corner: Vector2, size: Vector2) -> void:
	_set_window_size(size)
	if corner.is_finite():
		move_window(corner)


func move_window(corner: Vector2) -> void:
	get_window().position = Vector2i((corner * pixels_per_logical_pixel()).round())


func start_drag() -> void:
	super()
	_seconds_of_drag_left = SECONDS_AFTER_DRAG


## macOS moves windows itself when screens come and go, as they do around
## locking and sleeping.
func may_be_moved_by_person() -> bool:
	return _seconds_of_drag_left > 0.0


## A drag lasts until the button is up, also when the hand rests.
func _watch_drag(delta: float, is_button_down: bool) -> void:
	if may_be_moved_by_person() and is_button_down:
		_seconds_of_drag_left = SECONDS_AFTER_DRAG
	else:
		_seconds_of_drag_left -= delta


func hide_key_presses() -> int:
	return DesktopWindow.hide_key_presses()


func _look_around() -> void:
	is_fullscreen_app_in_front = DesktopWindow.is_fullscreen_app_in_front() != 0
	screens.clear()
	whole_screens.clear()
	for index in DisplayServer.get_screen_count():
		var usable := Rect2(DisplayServer.screen_get_usable_rect(index))
		var whole := Rect2(DisplayServer.screen_get_position(index), DisplayServer.screen_get_size(index))
		screens.append(_in_logical_pixels(usable))
		whole_screens.append(_in_logical_pixels(whole))


## Godot counts places from the corner of the box around all screens.
func _main_screen_corner() -> Vector2:
	return Vector2(DisplayServer.screen_get_position(DisplayServer.get_primary_screen())) / pixels_per_logical_pixel()


func _in_logical_pixels(area: Rect2) -> Rect2:
	return Rect2(area.position / pixels_per_logical_pixel(), area.size / pixels_per_logical_pixel())
