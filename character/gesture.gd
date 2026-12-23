class_name Gesture
extends RefCounted
## A short movement that plays once on top of the mood. Each channel has keys of
## (seconds, amount added to the mood's pose) and is zero before and after them.

static var all: Dictionary[StringName, Gesture] = {
	&"wave": Gesture.new("Raises a paw and waves hello or goodbye.", {
		Pose.Channel.ARM_RIGHT_RAISE: _keys([0.0, 0.0, 0.35, 2.3, 0.6, 1.8, 0.85, 2.4, 1.1, 1.8, 1.35, 2.4, 1.6, 1.9, 2.1, 0.0]),
		Pose.Channel.HEAD_ROLL: _keys([0.0, 0.0, 0.5, 0.14, 1.6, 0.14, 2.1, 0.0]),
		Pose.Channel.SMILE: _keys([0.0, 0.0, 0.3, 0.7, 1.7, 0.7, 2.2, 0.0]),
	}),
	&"nod": Gesture.new("Nods yes.", {
		Pose.Channel.HEAD_PITCH: _keys([0.0, 0.0, 0.15, 0.08, 0.4, -0.38, 0.65, 0.06, 0.9, -0.3, 1.2, 0.0]),
	}),
	&"shake": Gesture.new("Shakes its head no.", {
		Pose.Channel.HEAD_YAW: _keys([0.0, 0.0, 0.25, -0.5, 0.55, 0.5, 0.85, -0.42, 1.15, 0.3, 1.45, 0.0]),
	}),
	&"hop": Gesture.new("Crouches and jumps for joy.", {
		Pose.Channel.SQUASH: _keys([0.0, 0.0, 0.2, 0.2, 0.36, -0.12, 0.6, -0.04, 0.72, 0.18, 0.95, 0.0]),
		Pose.Channel.HOP: _keys([0.25, 0.0, 0.48, 0.3, 0.7, 0.0]),
		Pose.Channel.ARM_LEFT_RAISE: _keys([0.2, 0.0, 0.45, 1.6, 0.8, 0.0]),
		Pose.Channel.ARM_RIGHT_RAISE: _keys([0.2, 0.0, 0.45, 1.6, 0.8, 0.0]),
		Pose.Channel.SMILE: _keys([0.0, 0.0, 0.3, 0.8, 0.9, 0.8, 1.3, 0.0]),
	}),
	&"celebrate": Gesture.new("Both paws up, bouncing: it worked.", {
		Pose.Channel.ARM_LEFT_RAISE: _keys([0.0, 0.0, 0.3, 2.5, 0.6, 2.0, 0.9, 2.5, 1.2, 2.0, 1.5, 2.5, 2.1, 0.0]),
		Pose.Channel.ARM_RIGHT_RAISE: _keys([0.0, 0.0, 0.3, 2.5, 0.6, 2.0, 0.9, 2.5, 1.2, 2.0, 1.5, 2.5, 2.1, 0.0]),
		Pose.Channel.HOP: _keys([0.2, 0.0, 0.4, 0.16, 0.6, 0.0, 0.8, 0.16, 1.0, 0.0, 1.2, 0.16, 1.4, 0.0]),
		Pose.Channel.SQUASH: _keys([0.0, 0.0, 0.15, 0.12, 0.4, -0.08, 0.62, 0.12, 0.8, -0.08, 1.02, 0.12, 1.2, -0.08, 1.42, 0.14, 1.8, 0.0]),
		Pose.Channel.SMILE: _keys([0.0, 0.0, 0.2, 1.0, 1.8, 1.0, 2.3, 0.0]),
		Pose.Channel.MOUTH_OPEN: _keys([0.0, 0.0, 0.3, 0.6, 1.7, 0.6, 2.1, 0.0]),
	}),
	&"stretch": Gesture.new("Stretches tall with its eyes shut.", {
		Pose.Channel.SQUASH: _keys([0.0, 0.0, 0.4, 0.06, 1.2, -0.14, 2.0, -0.14, 2.5, 0.05, 2.9, 0.0]),
		Pose.Channel.ARM_LEFT_RAISE: _keys([0.3, 0.0, 1.2, 2.4, 2.0, 2.5, 2.7, 0.0]),
		Pose.Channel.ARM_RIGHT_RAISE: _keys([0.3, 0.0, 1.2, 2.4, 2.0, 2.5, 2.7, 0.0]),
		Pose.Channel.HEAD_PITCH: _keys([0.3, 0.0, 1.2, 0.3, 2.0, 0.3, 2.6, 0.0]),
		Pose.Channel.BLINK_LEFT: _keys([0.4, 0.0, 0.9, 1.0, 2.1, 1.0, 2.6, 0.0]),
		Pose.Channel.BLINK_RIGHT: _keys([0.4, 0.0, 0.9, 1.0, 2.1, 1.0, 2.6, 0.0]),
	}),
	&"yawn": Gesture.new("A long yawn.", {
		Pose.Channel.MOUTH_OPEN: _keys([0.0, 0.0, 0.7, 1.0, 1.6, 1.0, 2.1, 0.0]),
		Pose.Channel.MOUTH_ROUND: _keys([0.0, 0.0, 0.7, 0.6, 1.6, 0.6, 2.1, 0.0]),
		Pose.Channel.HEAD_PITCH: _keys([0.0, 0.0, 0.8, 0.24, 1.6, 0.2, 2.2, 0.0]),
		Pose.Channel.BLINK_LEFT: _keys([0.2, 0.0, 0.7, 1.0, 1.8, 1.0, 2.3, 0.0]),
		Pose.Channel.BLINK_RIGHT: _keys([0.2, 0.0, 0.7, 1.0, 1.8, 1.0, 2.3, 0.0]),
		Pose.Channel.EAR_LEFT_BACK: _keys([0.2, 0.0, 0.8, 0.8, 1.6, 0.8, 2.2, 0.0]),
		Pose.Channel.EAR_RIGHT_BACK: _keys([0.2, 0.0, 0.8, 0.8, 1.6, 0.8, 2.2, 0.0]),
	}),
	&"shrug": Gesture.new("Paws out, no idea.", {
		Pose.Channel.ARM_LEFT_RAISE: _keys([0.0, 0.0, 0.35, 1.1, 1.0, 1.1, 1.5, 0.0]),
		Pose.Channel.ARM_RIGHT_RAISE: _keys([0.0, 0.0, 0.35, 1.1, 1.0, 1.1, 1.5, 0.0]),
		Pose.Channel.HEAD_ROLL: _keys([0.0, 0.0, 0.4, -0.22, 1.0, -0.22, 1.5, 0.0]),
		Pose.Channel.BROWS_UP: _keys([0.0, 0.0, 0.3, 0.9, 1.0, 0.9, 1.5, 0.0]),
		Pose.Channel.FROWN: _keys([0.0, 0.0, 0.3, 0.4, 1.0, 0.4, 1.4, 0.0]),
	}),
	&"wink": Gesture.new("Winks with one eye.", {
		Pose.Channel.BLINK_RIGHT: _keys([0.0, 0.0, 0.15, 1.0, 0.45, 1.0, 0.65, 0.0]),
		Pose.Channel.HEAD_ROLL: _keys([0.0, 0.0, 0.25, 0.16, 0.6, 0.16, 1.0, 0.0]),
		Pose.Channel.SMILE: _keys([0.0, 0.0, 0.2, 0.6, 0.7, 0.6, 1.1, 0.0]),
	}),
	&"perk-up": Gesture.new("Sits up and takes notice.", {
		Pose.Channel.SQUASH: _keys([0.0, 0.0, 0.2, -0.07, 0.8, -0.04, 1.2, 0.0]),
		Pose.Channel.BROWS_UP: _keys([0.0, 0.0, 0.15, 0.9, 0.8, 0.7, 1.3, 0.0]),
		Pose.Channel.SMILE: _keys([0.1, 0.0, 0.4, 0.6, 1.0, 0.6, 1.5, 0.0]),
		Pose.Channel.TAIL_LIFT: _keys([0.0, 0.0, 0.3, 0.7, 0.9, 0.5, 1.5, 0.0]),
	}),
	&"giggle": Gesture.new("Giggles as if tickled.", {
		Pose.Channel.SQUASH: _keys([0.0, 0.0, 0.12, 0.07, 0.27, -0.02, 0.42, 0.07, 0.57, -0.02, 0.72, 0.07, 1.0, 0.0]),
		Pose.Channel.SQUINT: _keys([0.0, 0.0, 0.15, 1.0, 0.9, 1.0, 1.2, 0.0]),
		Pose.Channel.SMILE: _keys([0.0, 0.0, 0.15, 0.8, 0.9, 0.8, 1.3, 0.0]),
		Pose.Channel.MOUTH_OPEN: _keys([0.0, 0.0, 0.15, 0.4, 0.8, 0.4, 1.1, 0.0]),
		Pose.Channel.ARM_LEFT_RAISE: _keys([0.0, 0.0, 0.2, 0.35, 0.8, 0.35, 1.2, 0.0]),
		Pose.Channel.ARM_RIGHT_RAISE: _keys([0.0, 0.0, 0.2, 0.35, 0.8, 0.35, 1.2, 0.0]),
	}),
	&"look-around": Gesture.new("Looks left, then right.", {
		Pose.Channel.HEAD_YAW: _keys([0.0, 0.0, 0.6, -0.55, 1.3, -0.55, 2.1, 0.55, 2.8, 0.55, 3.4, 0.0]),
		Pose.Channel.EYES_YAW: _keys([0.0, 0.0, 0.3, -0.4, 1.3, -0.3, 1.7, 0.4, 2.8, 0.3, 3.2, 0.0]),
	}),
	&"tilt-head": Gesture.new("Tilts its head, puzzled.", {
		Pose.Channel.HEAD_ROLL: _keys([0.0, 0.0, 0.5, 0.3, 1.6, 0.3, 2.2, 0.0]),
		Pose.Channel.BROWS_UP: _keys([0.0, 0.0, 0.4, 0.5, 1.6, 0.5, 2.1, 0.0]),
	}),
	&"settle": Gesture.new("Shuffles and sinks into a comfortable seat.", {
		Pose.Channel.SQUASH: _keys([0.0, 0.0, 0.35, -0.06, 0.8, 0.12, 1.2, 0.05, 1.8, 0.0]),
		Pose.Channel.LEAN: _keys([0.0, 0.0, 0.35, 0.07, 0.8, -0.07, 1.2, 0.0]),
	}),
	&"wiggle": Gesture.new("Wiggles happily from side to side.", {
		Pose.Channel.LEAN: _keys([0.0, 0.0, 0.2, 0.13, 0.5, -0.13, 0.8, 0.13, 1.1, -0.13, 1.4, 0.0]),
		Pose.Channel.TAIL_SWING: _keys([0.0, 0.0, 0.2, -0.5, 0.5, 0.5, 0.8, -0.5, 1.1, 0.5, 1.4, 0.0]),
		Pose.Channel.SMILE: _keys([0.0, 0.0, 0.2, 0.7, 1.2, 0.7, 1.6, 0.0]),
		Pose.Channel.SQUINT: _keys([0.0, 0.0, 0.2, 0.6, 1.2, 0.6, 1.6, 0.0]),
	}),
}

var description: String
var duration := 0.0
var _tracks: Dictionary[Pose.Channel, PackedVector2Array]


func _init(what_it_shows: String, tracks: Dictionary[Pose.Channel, PackedVector2Array]) -> void:
	description = what_it_shows
	_tracks = tracks
	for keys: PackedVector2Array in tracks.values():
		duration = maxf(duration, keys[-1].x)


func add_to(pose: Pose, seconds: float) -> void:
	for channel in _tracks:
		pose.add(channel, _amount_at(_tracks[channel], seconds))


static func _amount_at(keys: PackedVector2Array, seconds: float) -> float:
	if seconds <= keys[0].x or seconds >= keys[-1].x:
		return 0.0
	var next := 1
	while keys[next].x < seconds:
		next += 1
	var from := keys[next - 1]
	var to := keys[next]
	return lerpf(from.y, to.y, smoothstep(from.x, to.x, seconds))


static func _keys(seconds_and_amounts: Array[float]) -> PackedVector2Array:
	var keys := PackedVector2Array()
	for index in range(0, seconds_and_amounts.size(), 2):
		keys.append(Vector2(seconds_and_amounts[index], seconds_and_amounts[index + 1]))
	return keys
