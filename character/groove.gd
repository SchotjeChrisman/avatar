class_name Groove
extends RefCounted
## How the tiger listens to music: it taps a foot on the beat, and
## nods and sways from side to side over two beats. Without a clear beat it only sways.

const SECONDS_TO_GET_INTO_IT := 1.2
## Swaying to music without a beat, in sways a second.
const SLOW_SWAY := 0.22
const LEAST := 0.55

var _amount := 0.0
var _beat_amount := 0.0
var _count := 0.0
var _slow_phase := 0.0


## Without music it carries on until it has come to rest. Count is that of a
## Beat, clearness and loudness go from 0 to 1.
func advance(delta: float, is_there_music: bool, count: float, clearness: float, loudness: float) -> void:
	var step := delta / SECONDS_TO_GET_INTO_IT
	_amount = move_toward(_amount, lerpf(LEAST, 1.0, loudness) if is_there_music else 0.0, step)
	_beat_amount = move_toward(_beat_amount, clearness if is_there_music else 0.0, step)
	_count = count
	_slow_phase = fmod(_slow_phase + delta * SLOW_SWAY, 1.0)


func is_going_on() -> bool:
	return _amount > 0.0


## Added after the springs, which would make it late for the beat.
func add_to(pose: Pose) -> void:
	if not is_going_on():
		return
	var on_beat := _amount * _beat_amount
	# 1 on the beat, 0 halfway to the next.
	var down := 0.5 + 0.5 * cos(_count * TAU)
	# 1 on every other beat: a nod on each looks hectic.
	var nod := 0.5 + 0.5 * cos(_count * PI)
	var sway := lerpf(sin(_slow_phase * TAU), sin(_count * PI + PI / 2.0), _beat_amount)
	pose.add(Pose.Channel.HEAD_PITCH, -0.2 * on_beat * (nod - 0.3))
	pose.add(Pose.Channel.SQUASH, 0.03 * on_beat * (down - 0.3))
	pose.add(Pose.Channel.FOOT_RIGHT_UP, 0.5 * on_beat * (1.0 - down))
	pose.add(Pose.Channel.HEAD_ROLL, 0.14 * _amount * sway)
	pose.add(Pose.Channel.LEAN, 0.035 * _amount * sway)
	# Farther out it would leave the window.
	pose.add(Pose.Channel.TAIL_SWING, _amount * (0.3 * sway - 0.25))
	pose.add(Pose.Channel.TAIL_LIFT, 0.25 * _amount)
	pose.add(Pose.Channel.SMILE, 0.5 * _amount)
	pose.add(Pose.Channel.CHEEKS_UP, 0.35 * _amount)
	pose.add(Pose.Channel.SQUINT, 0.35 * _amount)
	pose.limit_weights()
