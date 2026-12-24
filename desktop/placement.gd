class_name Placement
extends Node
## Keeps the window at the size and place the person gave it, also the next time
## the app starts. Every arrangement of screens has a place of its own.

const BASE_SIZE := Vector2(500.0, 720.0)
const SIZES: Array[float] = [0.5, 0.65, 0.8, 1.0, 1.25, 1.5, 1.8]
const NORMAL_SIZE := 3
const DISTANCE_TO_EDGE := 24.0
## This much of the window has to be on a screen, or it could get lost.
const LEAST_IN_VIEW := 0.4
const SECTION := "window"
## Without an answer from the desktop by then, the window is where it is.
const LONGEST_WAIT_SECONDS := 2.0
## The system may report the last place along the way for a frame longer, and a
## hidden avatar has only ten frames a second.
const SECONDS_TO_TRUST := 0.3
## Places are rounded to pixels.
const SAME_PLACE := 1.0

var desktop: Desktop
var file_path := "user://settings.cfg"

var _size_index := NORMAL_SIZE
var _wanted_corner := Desktop.UNKNOWN
## Where the person put the feet, by arrangement of the screens. The feet stay
## where they are when the size changes.
var _chosen_places := {}
## The newest of those, which counts for screens that are new, and its screens.
var _last_chosen_place := Desktop.UNKNOWN
var _last_chosen_screens: Array[Rect2] = []
## From a version that knew only one place, until the person chooses again.
var _old_corner := Desktop.UNKNOWN
var _known_screens: Array[Rect2] = []
var _have_screens_been_gone := false
var _is_restored := false
var _seconds_waited := 0.0
var _shift := 0.0
var _seconds_to_trust := 0.0
var _settings := ConfigFile.new()


func start() -> void:
	# A missing or broken file means the normal size and place.
	_settings.load(file_path)
	var saved_size: Variant = _settings.get_value(SECTION, "size", NORMAL_SIZE)
	if saved_size is int:
		_size_index = saved_size
		_size_index = clampi(_size_index, 0, SIZES.size() - 1)
	var saved_places: Variant = _settings.get_value(SECTION, "places", {})
	if saved_places is Dictionary:
		_chosen_places = saved_places
	var last_place: Variant = _settings.get_value(SECTION, "last_place", Desktop.UNKNOWN)
	var last_screens: Variant = _settings.get_value(SECTION, "last_screens", [])
	if last_place is Vector2 and last_screens is Array:
		_last_chosen_place = last_place
		for screen: Variant in last_screens:
			if screen is Rect2:
				_last_chosen_screens.append(screen)
	var old_corner: Variant = _settings.get_value(SECTION, "corner", Desktop.UNKNOWN)
	if old_corner is Vector2:
		_old_corner = old_corner
	desktop.place_window(Desktop.UNKNOWN, window_size())


func _process(delta: float) -> void:
	_seconds_waited += delta
	_seconds_to_trust -= delta
	if desktop.screens.is_empty():
		_have_screens_been_gone = true
		return
	if not desktop.window_corner.is_finite():
		return
	if desktop.whole_screens != _known_screens or _have_screens_been_gone:
		_go_to_place_on_these_screens()
	elif _shift == 0.0 and _seconds_to_trust <= 0.0 and not _is_at_wanted_corner():
		_follow_or_put_back()


## Whether the window is where the person wants it, as far as can be known.
func is_in_place() -> bool:
	return _can_move_aside() or desktop is PlainDesktop or _seconds_waited > LONGEST_WAIT_SECONDS


## How far the character has to go to the right to be gone, or to the left when
## that is negative: to the nearest edge of its own screen and then out of the
## window, which stays on that screen. So it never shows on the next one.
func way_out() -> float:
	var room := _room_beside_window()
	return room.y + window_size().x if room.y <= -room.x else room.x - window_size().x


## Takes the window along as far as its screen goes, without forgetting its
## place. Returns the rest of the way, which is left to go inside the window.
func move_aside(shift: float) -> float:
	var room := _room_beside_window()
	var window_shift := clampf(shift, room.x, room.y)
	if window_shift != _shift:
		_shift = window_shift
		_seconds_to_trust = SECONDS_TO_TRUST
		desktop.move_window(_wanted_corner + Vector2(window_shift, 0.0))
	return shift - window_shift


func _can_move_aside() -> bool:
	return _is_restored and _wanted_corner.is_finite()


func _room_beside_window() -> Vector2:
	if not _can_move_aside():
		return Vector2.ZERO
	return room_beside(Rect2(_wanted_corner, window_size()), desktop.whole_screens)


## How far a window can go to the left, as x and not above 0, and to the right,
## as y, on the screen that shows most of it.
static func room_beside(window: Rect2, on_screens: Array[Rect2]) -> Vector2:
	var own := _screen_of(window, on_screens)
	if not own.has_area():
		return Vector2.ZERO
	return Vector2(minf(own.position.x - window.position.x, 0.0), maxf(own.end.x - window.end.x, 0.0))


## The screen that shows most of a window, or empty.
static func _screen_of(window: Rect2, on_screens: Array[Rect2]) -> Rect2:
	var own := Rect2()
	for screen in on_screens:
		if screen.intersection(window).get_area() > own.intersection(window).get_area():
			own = screen
	return own


func size_factor() -> float:
	return SIZES[_size_index]


func window_size() -> Vector2:
	return BASE_SIZE * size_factor()


func can_change_by(steps: int) -> bool:
	return _size_index + steps >= 0 and _size_index + steps < SIZES.size()


## Grows or shrinks around the character's feet.
func change_size(steps: int) -> void:
	if not can_change_by(steps):
		return
	var old_size := window_size()
	_size_index += steps
	var corner := desktop.window_corner
	if corner.is_finite():
		corner += Vector2((old_size.x - window_size().x) / 2.0, old_size.y - window_size().y)
		_wanted_corner = corner
	desktop.place_window(corner, window_size())
	_save()


func _is_at_wanted_corner() -> bool:
	return _wanted_corner.is_finite() and desktop.window_corner.distance_to(_wanted_corner) <= SAME_PLACE


func _follow_or_put_back() -> void:
	if not _wanted_corner.is_finite():
		# Where the desktop itself put it: nobody's choice yet.
		_wanted_corner = desktop.window_corner
		return
	if desktop.may_be_moved_by_person():
		_wanted_corner = desktop.window_corner
		_remember_choice()
		return
	print_verbose("put back from ", desktop.window_corner, " to ", _wanted_corner)
	_place_at_wanted_corner()


func _remember_choice() -> void:
	_last_chosen_place = _wanted_corner + _corner_to_feet()
	_last_chosen_screens = _known_screens
	_old_corner = Desktop.UNKNOWN
	_chosen_places[_arrangement(_known_screens)] = _last_chosen_place
	_settings.set_value(SECTION, "places", _chosen_places)
	_settings.set_value(SECTION, "last_place", _last_chosen_place)
	_settings.set_value(SECTION, "last_screens", _last_chosen_screens)
	_settings.set_value(SECTION, "corner", null)
	_save()


## At the start, and when a screen comes or goes.
func _go_to_place_on_these_screens() -> void:
	_known_screens = desktop.whole_screens.duplicate()
	_have_screens_been_gone = false
	_is_restored = true
	_wanted_corner = _default_corner()
	for corner: Vector2 in [_corner_chosen_on_these_screens(), _corner_like_last_chosen(), _old_corner]:
		if is_in_view(corner, window_size(), desktop.screens):
			_wanted_corner = corner
			break
	# Halfway in or out, it goes on from its new place.
	_shift = 0.0
	if _wanted_corner.is_finite():
		_place_at_wanted_corner()


func _corner_chosen_on_these_screens() -> Vector2:
	var chosen: Variant = _chosen_places.get(_arrangement(_known_screens))
	if chosen is not Vector2:
		return Desktop.UNKNOWN
	var feet: Vector2 = chosen
	return feet - _corner_to_feet()


func _corner_like_last_chosen() -> Vector2:
	if not _last_chosen_place.is_finite():
		return Desktop.UNKNOWN
	return same_place(Rect2(_last_chosen_place - _corner_to_feet(), window_size()), _last_chosen_screens, _known_screens)


func _corner_to_feet() -> Vector2:
	return Vector2(window_size().x / 2.0, window_size().y)


func _place_at_wanted_corner() -> void:
	_seconds_to_trust = SECONDS_TO_TRUST
	desktop.place_window(_wanted_corner, window_size())


## The corner for a window that stays where it is on its own screen, when other
## screens come or go beside it. UNKNOWN when its screen is gone. Any of them may
## shift all places, so screens of the same size are told apart by their order.
static func same_place(window: Rect2, old_screens: Array[Rect2], new_screens: Array[Rect2]) -> Vector2:
	var own := _screen_of(window, old_screens)
	var is_equal := func(screen: Rect2) -> bool: return screen.size == own.size
	var old_equals := old_screens.filter(is_equal)
	var new_equals := new_screens.filter(is_equal)
	if not own.has_area() or new_equals.is_empty():
		return Desktop.UNKNOWN
	var is_before := func(one: Rect2, other: Rect2) -> bool: return one.position < other.position
	old_equals.sort_custom(is_before)
	new_equals.sort_custom(is_before)
	var order := mini(old_equals.find(own), new_equals.size() - 1)
	return window.position - own.position + new_equals[order].position


static func _arrangement(of_screens: Array[Rect2]) -> String:
	return " ".join(of_screens.map(func(screen: Rect2) -> String: return "%d,%d,%dx%d" % [
		screen.position.x, screen.position.y, screen.size.x, screen.size.y]))


## Hyprland's own window rule already put it where the person wants it first.
func _default_corner() -> Vector2:
	if desktop is not MacDesktop:
		return Desktop.UNKNOWN
	return desktop.screens[0].end - window_size() - Vector2(DISTANCE_TO_EDGE, 0.0)


static func is_in_view(corner: Vector2, size: Vector2, on_screens: Array[Rect2]) -> bool:
	if not corner.is_finite():
		return false
	for screen in on_screens:
		if screen.intersection(Rect2(corner, size)).get_area() >= LEAST_IN_VIEW * size.x * size.y:
			return true
	return false


func _save() -> void:
	_settings.set_value(SECTION, "size", _size_index)
	var error := _settings.save(file_path)
	if error != OK:
		push_error("cannot remember the window's place: %s" % error_string(error))
