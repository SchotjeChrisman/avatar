class_name FrameRate
## Full speed only while something visibly moves.

const LIVELY := 60
const IDLE := 30
## Only commands are answered then.
const HIDDEN := 10


static func set_lively(is_lively: bool) -> void:
	_set_most(LIVELY if is_lively else IDLE)


static func set_hidden() -> void:
	_set_most(HIDDEN)


static func _set_most(frames: int) -> void:
	if frames == Engine.max_fps:
		return
	Engine.max_fps = frames
	print_verbose("at most %d frames a second, %d drawn so far" % [frames, Engine.get_frames_drawn()])
