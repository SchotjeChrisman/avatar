class_name Message
extends RefCounted
## Something an AI wants to say or ask, from the moment it is queued until it is
## over.

enum Outcome { WAITING, SHOWN, CHOSEN, TIMED_OUT, DISMISSED }

const NOBODY := ""
const FOREVER := INF

var text: String
var sender := NOBODY
## Empty keeps the mood it is in.
var mood: StringName = &""
## What it is read aloud in, or empty to go by the text.
var language := ""
## Answers to pick from; none for a message that is only said.
var options: PackedStringArray = []
## How long it stays on screen, not counting time nobody is there to see it.
var seconds_to_show := FOREVER
## How long the one who asked keeps waiting, on screen or not.
var seconds_to_answer := FOREVER
var outcome := Outcome.WAITING
## Whether it was ever on screen, so whoever asked knows if it could be answered.
var was_on_screen := false
var choice := -1


func _init(what_to_say: String) -> void:
	text = what_to_say


func is_question() -> bool:
	return not options.is_empty()


func is_over() -> bool:
	return outcome != Outcome.WAITING
