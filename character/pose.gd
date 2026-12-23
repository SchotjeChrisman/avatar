class_name Pose
extends RefCounted
## Everything about the character that moves, as plain numbers. Whatever body is
## on screen turns these into its own bones and face shapes.
##
## Left and right are the viewer's. Angles are in radians and zero is sitting
## still, looking straight ahead.

enum Channel {
	# Weights from 0 to 1.
	BREATH,
	BLINK_LEFT,
	BLINK_RIGHT,
	SQUINT,
	BROWS_UP,
	BROWS_DOWN,
	BROWS_SAD,
	SMILE,
	FROWN,
	MOUTH_OPEN,
	MOUTH_ROUND,
	MOUTH_WIDE,
	CHEEKS_UP,
	NOSE_WRINKLE,
	EAR_LEFT_BACK,
	EAR_RIGHT_BACK,
	CURL_UP,
	# Angles. Positive is to the right, or up.
	HEAD_YAW,
	HEAD_PITCH,
	HEAD_ROLL,
	EYES_YAW,
	EYES_PITCH,
	LEAN,
	ARM_LEFT_RAISE,
	ARM_RIGHT_RAISE,
	TAIL_SWING,
	TAIL_LIFT,
	# Squash is the part of its height the body loses, negative is a stretch.
	SQUASH,
	# Height above the ground, in units of the model.
	HOP,
}

const CHANNEL_COUNT := Channel.HOP + 1
const LAST_WEIGHT := Channel.CURL_UP

var values := PackedFloat32Array()


func _init() -> void:
	values.resize(CHANNEL_COUNT)


func add(channel: Channel, amount: float) -> void:
	values[channel] += amount


func raise_to(channel: Channel, least: float) -> void:
	values[channel] = maxf(values[channel], least)


func limit_weights() -> void:
	for channel in LAST_WEIGHT + 1:
		values[channel] = clampf(values[channel], 0.0, 1.0)
