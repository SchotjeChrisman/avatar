extends Node3D

## Holds the character still, for tests that compare places on the screen.
const STILL_ARGUMENT := "--still"
## Seconds without input before it falls asleep: --sleep-after=240
const SLEEP_ARGUMENT := "--sleep-after="
## Writes down how long the graphics card works on a frame.
const MEASURE_ARGUMENT := "--measure"
## In a window of fewer pixels a hair is thinner than one, and turns to speckles
## unless it is drawn larger first.
const SHARP_WINDOW_HEIGHT := 800
## Logical pixels, at the normal size.
const PIXELS_PER_METRE := 200.0
## It leaves without knowing where it was dragged to after so many frames, which
## is a fraction of a second.
const MOST_FRAMES_TO_WAIT := 6
const SECONDS_OF_TALK_PER_CHARACTER := 0.045

var _desktop := Desktop.of_this_computer()
var _state := AvatarState.new()
var _life := Life.new(Time.get_ticks_usec())
## Where the last video played, on the desktop.
var _video_place := Vector2.ZERO
var _watching := Watching.new(Time.get_ticks_usec())
var _reactions := Reactions.new(_life)
var _shown_reaction: StringName = &""
var _shown_message: Message
var _is_still := STILL_ARGUMENT in OS.get_cmdline_user_args()
var _stopwatch := Stopwatch.new()
var _prance := Prance.new()
## Only on a desktop that has room for one.
var _menu_bar_icon: MenuBarIcon
var _is_quitting := false
var _frames_waited := 0
## Asked for while it was still on its way.
var _next_gesture: StringName = &""

@onready var _click_area: ClickArea = $ClickArea
@onready var _tiger: PlushTiger = $Tiger
@onready var _camera: Camera3D = $Camera
@onready var _cursor: Cursor = $Cursor
@onready var _absence: Absence = $Absence
@onready var _hearing: Hearing = $Hearing
@onready var _voice: Voice = $Voice
@onready var _bubble: SpeechBubble = $Overlay/SpeechBubble
@onready var _menu: AvatarMenu = $Overlay/Menu
@onready var _touch: Touch = $Touch
@onready var _placement: Placement = $Placement
@onready var _command_server: CommandServer = $CommandServer


func _ready() -> void:
	_cursor.desktop = _desktop
	_placement.desktop = _desktop
	_hearing.desktop = _desktop
	add_child(_desktop)
	if CommandServer.is_already_running():
		printerr("the avatar is running already")
		get_tree().quit(1)
		return
	_placement.start()
	_voice.start()
	get_window().size_changed.connect(_fit_to_window)
	_fit_to_window()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(SLEEP_ARGUMENT):
			_absence.after_seconds = argument.trim_prefix(SLEEP_ARGUMENT).to_int()
	if MEASURE_ARGUMENT in OS.get_cmdline_user_args():
		add_child(GraphicsLoad.new())
	_connect_everything()
	if MenuBarIcon.is_supported():
		_add_menu_bar_icon()
	_command_server.start(_state)


func _connect_everything() -> void:
	_menu.is_muted = _voice.is_muted
	_state.fits_in_bubble = _bubble.has_room_for
	_state.gesture_requested.connect(func(gesture: StringName) -> void: _next_gesture = gesture)
	_bubble.answered.connect(_state.messages.choose)
	_bubble.dismissed.connect(_state.messages.dismiss)
	_touch.clicked.connect(_on_clicked)
	_touch.stroked.connect(_reactions.stroke)
	_touch.dragged.connect(_on_dragged)
	_touch.menu_requested.connect(_menu.open)
	_menu.size_changed.connect(_on_size_changed)
	_menu.hide_requested.connect(_on_toggle_requested)
	_menu.mute_changed.connect(_on_mute_changed)
	_menu.start_at_login_changed.connect(_on_start_at_login_changed)
	_menu.quit_requested.connect(_on_quit_requested)


func _add_menu_bar_icon() -> void:
	_menu_bar_icon = MenuBarIcon.new()
	_menu_bar_icon.toggle_requested.connect(_on_toggle_requested)
	_menu_bar_icon.size_changed.connect(_on_size_changed)
	_menu_bar_icon.mute_changed.connect(_on_mute_changed)
	_menu_bar_icon.start_at_login_changed.connect(_on_start_at_login_changed)
	_menu_bar_icon.quit_requested.connect(_on_quit_requested)
	_menu_bar_icon.show_start_at_login(LoginItem.is_on())
	_menu_bar_icon.show_muted(_voice.is_muted)
	add_child(_menu_bar_icon)


func _process(delta: float) -> void:
	_state.knows_window_place = _desktop.window_corner.is_finite()
	_state.is_fullscreen_app_in_front = _desktop.is_fullscreen_app_in_front
	if _desktop.hide_key_presses() % 2 == 1:
		_state.toggle_by_person()
	_come_or_go(delta)
	_state.messages.advance(_stopwatch.lap(), _state.is_visible() and _prance.is_here(), not _absence.is_left_alone, _voice.is_reading())
	_present_message(_state.messages.current())
	if _desktop.is_in_call and _voice.is_reading():
		_voice.stop()
	if not _state.is_visible():
		_next_gesture = &""
	_tiger.visible = _prance.is_in_view()
	# Or it would dance to its own voice.
	_hearing.is_wanted = _prance.is_here() and not _is_still and not _voice.is_audible()
	_click_area.catches_clicks = _prance.is_here()
	_draw_only_when_visible()
	if _menu_bar_icon != null:
		_update_menu_bar_icon()
	if not _prance.is_here():
		_menu.close()
	if not _is_still and not _prance.is_away():
		_live(delta)


## The window goes along with the tiger as far as it can, and stays at the edge
## of the screen while the tiger goes on.
func _come_or_go(delta: float) -> void:
	if not _placement.is_in_place():
		return
	var should_be_here := _state.is_visible() and not _is_quitting
	if should_be_here:
		_frames_waited = 0
	var was_here := _prance.is_here()
	if _is_still:
		_prance.skip(should_be_here)
	elif _prance.is_here() and not should_be_here and not _is_ready_to_leave():
		return
	var pixels_per_metre := PIXELS_PER_METRE * _placement.size_factor()
	_prance.advance(delta, should_be_here, _placement.way_out() / pixels_per_metre)
	if _prance.is_here() and not was_here:
		print_verbose("sat down in its place")
	var rest := _placement.move_aside(_prance.shift * pixels_per_metre) / pixels_per_metre
	# Moves the whole picture, exactly as if the window had gone along.
	var picture_shift := -rest * _camera.near / _camera.position.z
	# Setting it draws a new frame, also of an avatar that is hidden.
	if not is_equal_approx(picture_shift, _camera.frustum_offset.x):
		_camera.frustum_offset.x = picture_shift
	if _is_quitting and _prance.is_away():
		get_tree().quit()


## It may have been dragged a moment ago, and has to come back to that place.
func _is_ready_to_leave() -> bool:
	if _frames_waited == 0:
		_desktop.refresh_window_corner()
	_frames_waited += 1
	if _desktop.is_refreshing_window_corner() and _frames_waited <= MOST_FRAMES_TO_WAIT:
		return false
	_frames_waited = 0
	return true


func _live(delta: float) -> void:
	var middle := _camera.unproject_position(_tiger.global_position + _tiger.MIDDLE)
	var distance_to_cursor := _cursor.place.distance_to(middle)
	_attend_to_media(delta, distance_to_cursor)
	# Someone who watches or listens is there, also without touching anything.
	_reactions.advance(delta, distance_to_cursor, _absence.is_left_alone and not _hearing.is_there_sound() and not _watching.is_watching())
	var reaction := _reactions.mood()
	if reaction != _shown_reaction:
		_shown_reaction = reaction
		print_verbose("reaction: ", reaction if reaction else &"none")
	_life.mood = _mood_to_show(reaction)
	_state.is_asleep = _life.mood == Mood.ASLEEP
	_life.look(_gaze())
	if _next_gesture and _prance.is_here():
		print_verbose("gesture: ", _next_gesture)
		_life.play(Gesture.all[_next_gesture])
		_next_gesture = &""
	if _voice.is_reading():
		_life.speak(_voice.opening())
	var pose := _life.advance(delta)
	_prance.add_to(pose)
	_tiger.apply(pose)
	FrameRate.set_lively(_life.is_lively() or _life.groove.is_going_on() or not _prance.is_here())


## Music makes it move along, a video is something to watch.
func _attend_to_media(delta: float, distance_to_cursor: float) -> void:
	var is_there_sound := _hearing.is_there_sound()
	var was_watching := _watching.is_watching()
	var is_video_playing := _prance.is_here() and _desktop.video_area.has_area() and _desktop.window_corner.is_finite()
	if is_video_playing:
		_video_place = _desktop.video_area.get_center()
	_watching.advance(delta, is_video_playing, distance_to_cursor, _cursor.seconds_since_moved)
	if _watching.is_watching() != was_watching:
		print_verbose("watching a video: ", _watching.is_watching())
	var is_there_music := is_there_sound and not is_video_playing and not _watching.is_watching() and _life.mood != Mood.ASLEEP
	var was_grooving := _life.groove.is_going_on()
	_life.groove.advance(delta, is_there_music, _hearing.beat.count, _hearing.beat.clearness, _hearing.loudness)
	if _life.groove.is_going_on() != was_grooving:
		print_verbose("listening to music: ", not was_grooving)
	_life.is_absorbed = _watching.is_watching() or is_there_music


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
	match _watching.target:
		Watching.Target.VIDEO:
			return Attention.gaze_towards(_cursor.to_window(_video_place), eyes, 0.0)
		Watching.Target.PERSON:
			return Vector2.ZERO
	return Attention.gaze_towards(_cursor.place, eyes, _cursor.seconds_since_moved)


func _present_message(message: Message) -> void:
	if message == _shown_message:
		return
	_shown_message = message
	_bubble.present(message)
	_click_area.refresh()
	print_verbose("bubble: ", message.text.c_escape() if message else "none")
	_life.speak(0.0)
	if message == null or _desktop.is_in_call:
		_voice.stop()
	else:
		_voice.read(message.text, message.language)
	if message != null and not _voice.is_reading():
		_life.talk(message.text.length() * SECONDS_OF_TALK_PER_CHARACTER)


func _update_menu_bar_icon() -> void:
	_menu_bar_icon.show_visibility(_state.is_hidden())
	_menu_bar_icon.show_sizes(
			_prance.is_here() and _placement.can_change_by(-1), _prance.is_here() and _placement.can_change_by(1))


## The window cannot be closed without ending the app, so a hidden avatar is an
## empty window that is not drawn again until something changes. Stopping the
## rendering server instead makes Godot think its Wayland window is gone.
func _draw_only_when_visible() -> void:
	OS.low_processor_usage_mode = _prance.is_away()
	if _prance.is_away():
		FrameRate.set_hidden()


## Makes one unit of the interface and the pointer a logical pixel, or more when
## the person made the avatar bigger.
func _fit_to_window() -> void:
	get_window().content_scale_factor = _desktop.pixels_per_logical_pixel() * _placement.size_factor()
	var is_sharp := get_window().size.y >= SHARP_WINDOW_HEIGHT or PlushTiger.THIN_FUR_ARGUMENT in OS.get_cmdline_user_args()
	get_viewport().scaling_3d_scale = 1.0 if is_sharp else 2.0
	_click_area.refresh()


func _on_clicked(place: Vector2) -> void:
	if _menu.visible:
		_menu.close()
		return
	var spot := _tiger.spot_at(place, _camera)
	print_verbose("poked: ", spot)
	_reactions.poke(spot)


func _on_dragged() -> void:
	if _prance.is_here():
		_desktop.start_drag()


## On its way, the window is not at the place that has to be remembered.
func _on_size_changed(steps: int) -> void:
	if _prance.is_here():
		_placement.change_size(steps)


func _on_mute_changed(is_wanted: bool) -> void:
	_voice.is_muted = is_wanted
	_menu.is_muted = is_wanted
	if _menu_bar_icon != null:
		_menu_bar_icon.show_muted(is_wanted)


func _on_start_at_login_changed(is_wanted: bool) -> void:
	LoginItem.set_on(is_wanted)
	if _menu_bar_icon != null:
		_menu_bar_icon.show_start_at_login(LoginItem.is_on())


func _on_quit_requested() -> void:
	_menu.close()
	_is_quitting = true


func _on_toggle_requested() -> void:
	_menu.close()
	_state.toggle_by_person()
