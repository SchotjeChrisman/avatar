@abstract
class_name Desktop
extends Node
## What the avatar knows about the desktop around its window, and what it can do
## with that window. Every place and size is in logical pixels.

const UNKNOWN := Vector2.INF

## Places on the desktop; UNKNOWN where the desktop does not tell.
var cursor := UNKNOWN
var window_corner := UNKNOWN
## Empty where the desktop does not tell.
var screens: Array[Rect2] = []
## The same screens with the parts that a menu bar or dock takes.
var whole_screens: Array[Rect2] = []
var is_fullscreen_app_in_front := false
## The window that plays a video, or empty.
var video_area := Rect2()
## Whether it makes sense to listen: false when nothing plays, or a call goes on.
## Always true on a desktop that does not know who plays something.
var may_play_sound := true
var knows_who_plays := false
## Nobody wants to be listened to, or danced at, in a call.
var is_in_call := false


static func of_this_computer() -> Desktop:
	if OS.get_name() == "macOS":
		return MacDesktop.new()
	if not HyprlandRequest.default_socket_path().is_empty():
		return HyprlandDesktop.new()
	return PlainDesktop.new()


## How many pixels Godot counts for one logical pixel.
@abstract func pixels_per_logical_pixel() -> float


## Gives the window a new size, and a new corner unless that is UNKNOWN.
@abstract func place_window(corner: Vector2, size: Vector2) -> void


## Finds out where the window is, for a desktop that is only asked now and then.
func refresh_window_corner() -> void:
	pass


func is_refreshing_window_corner() -> bool:
	return false


## Moves the window without changing its size.
@abstract func move_window(corner: Vector2) -> void


## Lets the person drag the window along with the pointer.
func start_drag() -> void:
	get_window().start_drag()


## Whether it may be the person who moved the window, and not the system.
func may_be_moved_by_person() -> bool:
	return true


## How often the person pressed their hide key since the last call.
func hide_key_presses() -> int:
	return 0


func _set_window_size(size: Vector2) -> void:
	get_window().size = Vector2i((size * pixels_per_logical_pixel()).round())
