class_name AvatarState
extends RefCounted
## What commands can change and ask about. The app shows it.

signal gesture_requested(gesture: StringName)

enum HiddenBy { NOBODY, COMMAND, PERSON }

var mood := Mood.CALM
var hidden_by := HiddenBy.NOBODY
var messages := MessageQueue.new()
## Where to look, in logical pixels on the screen; INF follows the cursor.
var look_target := Vector2.INF
## Whether the desktop tells where the window is, which look needs.
var knows_window_place := false
## Whether a message can be read in full; the bubble knows its own size.
var fits_in_bubble := func(_message: Message) -> bool: return true
var is_asleep := false
var is_fullscreen_app_in_front := false


func is_hidden() -> bool:
	return hidden_by != HiddenBy.NOBODY


## Out of the way of a film or a game too.
func is_visible() -> bool:
	return not is_hidden() and not is_fullscreen_app_in_front


## The person's own key, which wins over every other command.
func toggle_by_person() -> void:
	hidden_by = HiddenBy.NOBODY if is_hidden() else HiddenBy.PERSON
