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
	LEAN,
	ARM_LEFT_RAISE,
	ARM_RIGHT_RAISE,
	# Both front paws together, in front of the chest: how high the legs swing
	# forward, and how far apart.
	PAWS_UP,
	PAWS_APART,
	FOOT_LEFT_UP,
	FOOT_RIGHT_UP,
	TAIL_SWING,
	TAIL_LIFT,
	# Squash is the part of its height the body loses, negative is a stretch.
	SQUASH,
	# How far the belly is pressed in, from 0 to 1; negative bulges out.
	BELLY_PRESS,
	# Height above the ground, in units of the model.
	HOP,
	# On its way over the screen, which is not sprung: from sitting to standing
	# on four legs, the angle it is turned to the right, where the legs are in a
	# stride and how high they step, from 0 to 1.
	STANDING,
	HEADING,
	STRIDE,
	STEP_SIZE,
	# How many metres to the right of its place it is on the ground.
	WAY,
	# How much it changes in one stride: metres to the right, heading, standing.
	TRAVEL,
	TURNING,
	RISING,
}

const CHANNEL_COUNT := Channel.RISING + 1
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
