extends Node3D

## Holds the character still, for tests that compare places on the screen.
const STILL_ARGUMENT := "--still"
## Seconds without input before it falls asleep: --sleep-after=240
const SLEEP_ARGUMENT := "--sleep-after="
const SECONDS_OF_TALK_PER_CHARACTER := 0.045

var _desktop := Desktop.of_this_computer()
var _state := AvatarState.new()
var _life := Life.new(Time.get_ticks_usec())
var _reactions := Reactions.new(_life, Time.get_ticks_usec())
var _shown_reaction: StringName = &""
var _shown_message: Message
var _is_still := STILL_ARGUMENT in OS.get_cmdline_user_args()
var _stopwatch := Stopwatch.new()

@onready var _click_area: ClickArea = $ClickArea
@onready var _tiger: PlaceholderTiger = $Tiger
@onready var _camera: Camera3D = $Camera
@onready var _cursor: Cursor = $Cursor
@onready var _absence: Absence = $Absence
@onready var _bubble: SpeechBubble = $Overlay/SpeechBubble
@onready var _menu: AvatarMenu = $Overlay/Menu
@onready var _touch: Touch = $Touch
@onready var _placement: Placement = $Placement
@onready var _command_server: CommandServer = $CommandServer


func _ready() -> void:
	_cursor.desktop = _desktop
	_placement.desktop = _desktop
	add_child(_desktop)
	if CommandServer.is_already_running():
		printerr("the avatar is running already")
		get_tree().quit(1)
		return
	_placement.start()
	get_window().size_changed.connect(_fit_to_window)
	_fit_to_window()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(SLEEP_ARGUMENT):
			_absence.after_seconds = argument.trim_prefix(SLEEP_ARGUMENT).to_int()
	_connect_everything()
	_command_server.start(_state)


func _connect_everything() -> void:
	_state.fits_in_bubble = _bubble.has_room_for
	_state.gesture_requested.connect(func(gesture: StringName) -> void: _life.play(Gesture.all[gesture]))
	_bubble.answered.connect(_state.messages.choose)
	_bubble.dismissed.connect(_state.messages.dismiss)
	_touch.clicked.connect(_on_clicked)
	_touch.stroked.connect(_reactions.stroke)
	_touch.dragged.connect(func() -> void: DisplayServer.window_start_drag())
	_touch.menu_requested.connect(_menu.open)
	_menu.size_changed.connect(_placement.change_size)
	_menu.hide_requested.connect(_on_hide_requested)
	_menu.start_at_login_changed.connect(LoginItem.set_on)
	_menu.quit_requested.connect(func() -> void: get_tree().quit())


func _process(delta: float) -> void:
	_state.knows_window_place = _desktop.window_corner.is_finite()
	_state.is_fullscreen_app_in_front = _desktop.is_fullscreen_app_in_front
	if _desktop.hide_key_presses() % 2 == 1:
		_state.toggle_by_person()
	_state.messages.advance(_stopwatch.lap(), _state.is_visible(), not _absence.is_left_alone)
	_present_message(_state.messages.current())
	_tiger.visible = _state.is_visible()
	_click_area.catches_clicks = _state.is_visible()
	_draw_only_when_visible()
	if not _state.is_visible():
		_menu.close()
		return
	if not _is_still:
		_live(delta)


func _live(delta: float) -> void:
	var middle := _camera.unproject_position(_tiger.global_position + _tiger.MIDDLE)
	_reactions.advance(delta, _cursor.place.distance_to(middle), _absence.is_left_alone)
	var reaction := _reactions.mood()
	if reaction != _shown_reaction:
		_shown_reaction = reaction
		print_verbose("reaction: ", reaction if reaction else &"none")
	_life.mood = _mood_to_show(reaction)
	_state.is_asleep = _life.mood == Mood.ASLEEP
	_life.look(_gaze())
	_tiger.apply(_life.advance(delta))
	FrameRate.set_lively(_life.is_lively())


## A message wakes it up: nobody talks in their sleep.
func _mood_to_show(reaction: StringName) -> StringName:
	if _shown_message != null and _shown_message.mood:
		return _shown_message.mood
	if _shown_message != null and reaction in [&"sleepy", Mood.ASLEEP]:
		return _state.mood
	return reaction if reaction else _state.mood


func _gaze() -> Vector2:
	var eyes := _camera.unproject_position(_tiger.eyes_place())
	if _state.look_target.is_finite() and _desktop.window_corner.is_finite():
		return Attention.gaze_towards(_state.look_target - _desktop.window_corner, eyes, 0.0)
	return Attention.gaze_towards(_cursor.place, eyes, _cursor.seconds_since_moved)


func _present_message(message: Message) -> void:
	if message == _shown_message:
		return
	_shown_message = message
	_bubble.present(message)
	_click_area.refresh()
	print_verbose("bubble: ", message.text.c_escape() if message else "none")
	if message != null:
		_life.talk(message.text.length() * SECONDS_OF_TALK_PER_CHARACTER)


## The window cannot be closed without ending the app, so a hidden avatar is an
## empty window that is not drawn again until something changes. Stopping the
## rendering server instead makes Godot think its Wayland window is gone.
func _draw_only_when_visible() -> void:
	OS.low_processor_usage_mode = not _state.is_visible()
	if _state.is_visible():
		return
	FrameRate.set_hidden()


## Makes one unit of the interface and the pointer a logical pixel, or more when
## the person made the avatar bigger.
func _fit_to_window() -> void:
	get_window().content_scale_factor = _desktop.pixels_per_logical_pixel() * _placement.size_factor()
	_click_area.refresh()


func _on_clicked() -> void:
	if _menu.visible:
		_menu.close()
	else:
		_reactions.click()


func _on_hide_requested() -> void:
	_menu.close()
	_state.toggle_by_person()
