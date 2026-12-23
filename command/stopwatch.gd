class_name Stopwatch
extends RefCounted
## Real time between two moments. Godot's own frame time is capped, so it falls
## behind when drawing is slow, and promises about waiting must not.

var _last := Time.get_ticks_usec()


## Seconds since the lap before this one.
func lap() -> float:
	var now := Time.get_ticks_usec()
	var seconds := (now - _last) / 1_000_000.0
	_last = now
	return seconds
