class_name PlaceholderTiger
extends Node3D
## Stand-in for the real tiger until the look proof replaces it.

const BROWN := Color("9a6a3c")
const CREAM := Color("efe6d2")
const ORANGE := Color("e0703a")
const DARK := Color("2b1d14")
const WHITE := Color("fbfaf6")

const MIDDLE := Vector3(0.0, 0.9, 0.0)
const NECK := Vector3(0.0, 1.12, 0.05)
const NECK_ASLEEP := Vector3(-0.08, 0.42, 0.45)
const TAIL_SEGMENTS := 6
const TAIL_SEGMENT_LENGTH := 0.15
const PUPIL_TRAVEL := 0.045

var _body: Node3D
var _torso: Node3D
var _head: Node3D
var _mouth: Node3D
var _tail: Array[Node3D] = []
var _arms: Dictionary[float, Node3D] = {}
var _ears: Dictionary[float, Node3D] = {}
var _eyelids: Dictionary[float, Node3D] = {}
var _pupils: Dictionary[float, Node3D] = {}
var _brows: Dictionary[float, Node3D] = {}
var _mouth_corners: Dictionary[float, Node3D] = {}


func _ready() -> void:
	_body = _add_joint(self, Vector3.ZERO)
	_torso = _add_joint(_body, Vector3.ZERO)
	_add_ball(_torso, Vector3(0.0, 0.55, 0.0), Vector3(0.95, 1.2, 0.85), BROWN)
	_add_ball(_torso, Vector3(0.0, 0.72, 0.3), Vector3(0.55, 0.7, 0.45), CREAM)
	_build_tail()
	_build_head()
	for side: float in [-1.0, 1.0]:
		_add_ball(_body, Vector3(side * 0.34, 0.12, 0.42), Vector3(0.3, 0.24, 0.5), BROWN)
		_arms[side] = _add_joint(_body, Vector3(side * 0.34, 0.82, 0.2))
		_add_ball(_arms[side], Vector3(side * 0.03, -0.28, 0.12), Vector3(0.24, 0.66, 0.26), BROWN)
		_add_ball(_arms[side], Vector3(side * 0.03, -0.54, 0.15), Vector3(0.24, 0.2, 0.26), CREAM)
	apply(Pose.new())


func _build_tail() -> void:
	var parent := _add_joint(_body, Vector3(0.36, 0.14, -0.12))
	for index in TAIL_SEGMENTS:
		_tail.append(parent)
		var color := DARK if index % 2 == 1 else BROWN
		_add_ball(parent, Vector3(TAIL_SEGMENT_LENGTH / 2.0, 0.0, 0.0), Vector3(0.24, 0.17, 0.17), color)
		parent = _add_joint(parent, Vector3(TAIL_SEGMENT_LENGTH, 0.0, 0.0))


func _build_head() -> void:
	_head = _add_joint(_body, NECK)
	_add_ball(_head, Vector3(0.0, 0.33, 0.05), Vector3(0.95, 0.85, 0.85), BROWN)
	_add_ball(_head, Vector3(0.0, 0.2, 0.4), Vector3(0.5, 0.36, 0.35), CREAM)
	_add_ball(_head, Vector3(0.0, 0.3, 0.57), Vector3(0.14, 0.1, 0.08), ORANGE)
	_mouth = _add_ball(_head, Vector3(0.0, 0.13, 0.56), Vector3.ONE, DARK)
	for side: float in [-1.0, 1.0]:
		_ears[side] = _add_joint(_head, Vector3(side * 0.33, 0.66, 0.0))
		_add_ball(_ears[side], Vector3(side * 0.03, 0.07, 0.0), Vector3(0.3, 0.32, 0.16), BROWN)
		_add_ball(_ears[side], Vector3(side * 0.03, 0.06, 0.05), Vector3(0.18, 0.2, 0.1), CREAM)
		_add_ball(_head, Vector3(side * 0.2, 0.43, 0.41), Vector3(0.16, 0.19, 0.1), WHITE)
		_pupils[side] = _add_ball(_head, Vector3(side * 0.2, 0.43, 0.45), Vector3(0.1, 0.13, 0.06), DARK)
		_eyelids[side] = _add_ball(_head, Vector3(side * 0.2, 0.43, 0.42), Vector3(0.18, 0.21, 0.14), BROWN)
		_brows[side] = _add_ball(_head, Vector3(side * 0.2, 0.59, 0.41), Vector3(0.17, 0.035, 0.05), DARK)
		_mouth_corners[side] = _add_ball(_head, Vector3(side * 0.09, 0.15, 0.55), Vector3(0.12, 0.025, 0.04), DARK)


## The point between the eyes, in the world.
func eyes_place() -> Vector3:
	return _head.to_global(Vector3(0.0, 0.43, 0.45))


func apply(pose: Pose) -> void:
	var value := pose.values
	var curl := value[Pose.Channel.CURL_UP]
	var height := (1.0 - value[Pose.Channel.SQUASH]) * lerpf(1.0, 0.72, curl)
	var width := 1.0 / sqrt(height)
	_body.position.y = value[Pose.Channel.HOP]
	_body.rotation.z = -value[Pose.Channel.LEAN]
	_body.scale = Vector3(width, height, width)
	_torso.scale = Vector3.ONE * (1.0 + 0.025 * value[Pose.Channel.BREATH])

	_head.position = NECK.lerp(NECK_ASLEEP, curl) + Vector3(0.0, 0.015 * value[Pose.Channel.BREATH], 0.0)
	_head.rotation = Vector3(
			-value[Pose.Channel.HEAD_PITCH] + 0.3 * curl,
			value[Pose.Channel.HEAD_YAW],
			-value[Pose.Channel.HEAD_ROLL] - 0.75 * curl)
	_apply_tail(value, curl)
	_apply_face(value)
	_apply_side(-1.0, value[Pose.Channel.ARM_LEFT_RAISE], value[Pose.Channel.EAR_LEFT_BACK])
	_apply_side(1.0, value[Pose.Channel.ARM_RIGHT_RAISE], value[Pose.Channel.EAR_RIGHT_BACK])


func _apply_tail(value: PackedFloat32Array, curl: float) -> void:
	var lift := 0.24 + 0.2 * value[Pose.Channel.TAIL_LIFT]
	for index in _tail.size():
		var bend := lerpf(lift, 0.0, curl) if index > 0 else 0.0
		var swing := value[Pose.Channel.TAIL_SWING] * 0.35
		_tail[index].rotation = Vector3(0.0, swing - 0.42 * curl, bend + 0.4 * swing)


func _apply_face(value: PackedFloat32Array) -> void:
	var open := value[Pose.Channel.MOUTH_OPEN]
	var wide := 0.1 + 0.08 * value[Pose.Channel.MOUTH_WIDE] - 0.03 * value[Pose.Channel.MOUTH_ROUND]
	_mouth.scale = Vector3(wide, 0.02 + 0.16 * open + 0.07 * value[Pose.Channel.MOUTH_ROUND], 0.05)
	var squint := 0.35 * value[Pose.Channel.SQUINT]
	var smile := value[Pose.Channel.SMILE] - value[Pose.Channel.FROWN]
	var brow_height := 0.05 * value[Pose.Channel.BROWS_UP] - 0.04 * value[Pose.Channel.BROWS_DOWN]
	var brow_tilt := 0.4 * (value[Pose.Channel.BROWS_DOWN] - value[Pose.Channel.BROWS_SAD])
	var gaze := Vector3(value[Pose.Channel.EYES_YAW], value[Pose.Channel.EYES_PITCH], 0.0) * PUPIL_TRAVEL
	for side in _pupils:
		_pupils[side].position = Vector3(side * 0.2, 0.43, 0.45) + gaze * 2.0
		_brows[side].position.y = 0.59 + brow_height
		_brows[side].rotation.z = side * brow_tilt
		_mouth_corners[side].position.y = 0.15 + 0.025 * smile
		_mouth_corners[side].rotation.z = side * 0.55 * smile
	_close_eyelid(-1.0, maxf(value[Pose.Channel.BLINK_LEFT], squint))
	_close_eyelid(1.0, maxf(value[Pose.Channel.BLINK_RIGHT], squint))


## The eyelid slides down over the eye from behind the brow.
func _close_eyelid(side: float, closed: float) -> void:
	_eyelids[side].visible = closed > 0.02
	_eyelids[side].position = Vector3(side * 0.2, 0.43 + 0.1 * (1.0 - closed), lerpf(0.36, 0.44, closed))


func _apply_side(side: float, arm_raise: float, ear_back: float) -> void:
	_arms[side].rotation.z = side * arm_raise
	_ears[side].rotation = Vector3(-0.5 * ear_back, 0.0, -side * 0.9 * ear_back)


func _add_joint(parent: Node3D, place: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = place
	parent.add_child(joint)
	return joint


func _add_ball(parent: Node3D, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.material_override = material
	ball.position = center
	ball.scale = size
	parent.add_child(ball)
	return ball
