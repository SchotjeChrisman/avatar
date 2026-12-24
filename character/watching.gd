class_name Watching
extends RefCounted
## What the tiger looks at while a video plays: mostly the video, the cursor
## when that comes close, and its person now and then.

enum Target { CURSOR, VIDEO, PERSON }

## A video has to play and be gone for a while, or it would turn its head at
## every short clip and every pause.
const SECONDS_TO_NOTICE := 2.0
const SECONDS_TO_LET_GO := 1.5
const CLOSE := 260.0
const SECONDS_OF_INTEREST := 1.5
const SECONDS_BETWEEN_GLANCES := Vector2(14.0, 30.0)
const GLANCE_SECONDS := 1.8

var target := Target.CURSOR

var _random := RandomNumberGenerator.new()
var _is_watching := false
var _seconds_changed := 0.0
var _seconds_to_glance := 0.0


func _init(random_seed: int) -> void:
	_random.seed = random_seed


func advance(delta: float, is_video_playing: bool, distance_to_cursor: float, seconds_since_cursor_moved: float) -> void:
	_seconds_changed = _seconds_changed + delta if is_video_playing != _is_watching else 0.0
	if _seconds_changed >= (SECONDS_TO_LET_GO if _is_watching else SECONDS_TO_NOTICE):
		_is_watching = not _is_watching
		_seconds_changed = 0.0
		_plan_glance()
	target = _choose(delta, distance_to_cursor < CLOSE and seconds_since_cursor_moved < SECONDS_OF_INTEREST)


func is_watching() -> bool:
	return _is_watching


func _choose(delta: float, is_cursor_close: bool) -> Target:
	if not _is_watching or is_cursor_close:
		return Target.CURSOR
	_seconds_to_glance -= delta
	if _seconds_to_glance > 0.0:
		return Target.VIDEO
	if _seconds_to_glance <= -GLANCE_SECONDS:
		_plan_glance()
	return Target.PERSON


func _plan_glance() -> void:
	_seconds_to_glance = _random.randf_range(SECONDS_BETWEEN_GLANCES.x, SECONDS_BETWEEN_GLANCES.y)
