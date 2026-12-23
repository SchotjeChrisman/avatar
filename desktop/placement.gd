class_name Placement
extends Node
## Keeps the window at the size and place the person gave it, also the next time
## the app starts.

const BASE_SIZE := Vector2(500.0, 720.0)
const SIZES: Array[float] = [0.5, 0.65, 0.8, 1.0, 1.25, 1.5, 1.8]
const NORMAL_SIZE := 3
const DISTANCE_TO_EDGE := 24.0
## This much of the window has to be on a screen, or it could get lost.
const LEAST_IN_VIEW := 0.4
const SECTION := "window"

var desktop: Desktop
var file_path := "user://settings.cfg"

var _size_index := NORMAL_SIZE
var _wanted_corner := Desktop.UNKNOWN
var _is_restored := false
var _settings := ConfigFile.new()


func start() -> void:
	# A missing or broken file means the normal size and place.
	_settings.load(file_path)
	var saved_size: Variant = _settings.get_value(SECTION, "size", NORMAL_SIZE)
	if saved_size is int:
		_size_index = saved_size
		_size_index = clampi(_size_index, 0, SIZES.size() - 1)
	var saved_corner: Variant = _settings.get_value(SECTION, "corner", Desktop.UNKNOWN)
	if saved_corner is Vector2:
		_wanted_corner = saved_corner
	desktop.place_window(Desktop.UNKNOWN, window_size())


func _process(_delta: float) -> void:
	if desktop.screens.is_empty() or not desktop.window_corner.is_finite():
		return
	if not _is_restored:
		_is_restored = true
		_restore_place()
	elif desktop.window_corner != _wanted_corner:
		_wanted_corner = desktop.window_corner
		_save()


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
	desktop.place_window(corner, window_size())
	_save()


func _restore_place() -> void:
	if not is_in_view(_wanted_corner, window_size(), desktop.screens):
		_wanted_corner = _default_corner()
	if _wanted_corner.is_finite():
		desktop.place_window(_wanted_corner, window_size())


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
	if _wanted_corner.is_finite():
		_settings.set_value(SECTION, "corner", _wanted_corner)
	var error := _settings.save(file_path)
	if error != OK:
		push_error("cannot remember the window's place: %s" % error_string(error))
