class_name Springs
extends RefCounted
## Moves every channel of a pose towards its target like a weight on a spring,
## so no change of mood, gesture or gaze can make the character snap.

const LONGEST_STEP := 1.0 / 120.0
## After a longer hiccup than this the character carries on instead of catching up.
const LONGEST_FRAME := 0.1
## A paw that drops from a wave into something else moves no faster than this.
const TOP_SPEED := 10.0
const DEFAULT_FEEL := Vector2(12.0, 1.0)
## Speed (radians per second) and damping. Damping under 1 swings past the target
## a little, which is what makes ears, tail and stuffing feel soft.
const FEEL: Dictionary[Pose.Channel, Vector2] = {
	Pose.Channel.BLINK_LEFT: Vector2(26.0, 1.0),
	Pose.Channel.BLINK_RIGHT: Vector2(26.0, 1.0),
	Pose.Channel.MOUTH_OPEN: Vector2(45.0, 1.0),
	Pose.Channel.EAR_LEFT_BACK: Vector2(16.0, 0.45),
	Pose.Channel.EAR_RIGHT_BACK: Vector2(16.0, 0.45),
	Pose.Channel.CURL_UP: Vector2(3.0, 1.0),
	Pose.Channel.HEAD_YAW: Vector2(14.0, 0.9),
	Pose.Channel.HEAD_PITCH: Vector2(14.0, 0.9),
	Pose.Channel.HEAD_ROLL: Vector2(9.0, 0.8),
	Pose.Channel.LEAN: Vector2(14.0, 0.6),
	Pose.Channel.ARM_LEFT_RAISE: Vector2(20.0, 0.7),
	Pose.Channel.ARM_RIGHT_RAISE: Vector2(20.0, 0.7),
	Pose.Channel.TAIL_SWING: Vector2(9.0, 0.55),
	Pose.Channel.TAIL_LIFT: Vector2(7.0, 0.55),
	Pose.Channel.SQUASH: Vector2(20.0, 0.4),
	Pose.Channel.BELLY_PRESS: Vector2(24.0, 0.25),
	Pose.Channel.PAWS_UP: Vector2(18.0, 0.6),
	Pose.Channel.PAWS_APART: Vector2(14.0, 0.8),
	Pose.Channel.FOOT_LEFT_UP: Vector2(22.0, 0.5),
	Pose.Channel.FOOT_RIGHT_UP: Vector2(22.0, 0.5),
	Pose.Channel.HOP: Vector2(32.0, 1.0),
}

var _positions := PackedFloat32Array()
var _velocities := PackedFloat32Array()


func _init() -> void:
	_positions.resize(Pose.CHANNEL_COUNT)
	_velocities.resize(Pose.CHANNEL_COUNT)


## Moves on by delta seconds and returns the pose reached.
func follow(target: Pose, delta: float) -> Pose:
	var frame := minf(delta, LONGEST_FRAME)
	var steps := ceili(frame / LONGEST_STEP)
	for channel in Pose.CHANNEL_COUNT:
		var feel: Vector2 = FEEL.get(channel, DEFAULT_FEEL)
		for step in steps:
			var pull := (target.values[channel] - _positions[channel]) * feel.x * feel.x
			var drag := _velocities[channel] * 2.0 * feel.y * feel.x
			_velocities[channel] = clampf(_velocities[channel] + (pull - drag) * frame / steps, -TOP_SPEED, TOP_SPEED)
			_positions[channel] += _velocities[channel] * frame / steps
	var reached := Pose.new()
	reached.values = _positions.duplicate()
	return reached


func speed_of(channel: Pose.Channel) -> float:
	return absf(_velocities[channel])
