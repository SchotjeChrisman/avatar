class_name PlushTiger
extends Node3D
## The plush tiger: grows its fur and turns a pose into bones and face shapes.
##
## The model names its sides from the tiger's own view, a pose from the
## viewer's, so its left is the model's right.

const FUR := preload("res://character/tiger/fur.gdshader")
const FUR_LENGTH := preload("res://character/tiger/fur_length.png")
const FUR_SHELLS := 18
const FUZZ_SHELLS := 9
## One shell instead of all, for a computer without a graphics card.
const THIN_FUR_ARGUMENT := "--thin-fur"
## How the woolly knit differs from the cream fur.
const KNIT: Dictionary[String, float] = {
	"longest": 0.085, "most": 0.17, "shag_longer": 1.0, "hairs": 430.0, "shag_hairs": 430.0, "gaps": 0.3,
	"lean": 2.4, "droop": 0.1, "shades": 0.3, "tip_light": 1.28,
}

const MIDDLE := Vector3(0.0, 0.9, 0.0)
## The one pose that comes with the model: lying down with the paws tucked in.
const LYING_DOWN := &"loaf"
## Standing on four legs, as bone rotations and the place of the hips.
const STANDING_UP := preload("res://character/tiger/stand.json")

const FACE_SHAPES: Dictionary[Pose.Channel, StringName] = {
	Pose.Channel.BLINK_LEFT: &"blink_right",
	Pose.Channel.BLINK_RIGHT: &"blink_left",
	Pose.Channel.SQUINT: &"squint",
	Pose.Channel.BROWS_UP: &"brows_up",
	Pose.Channel.BROWS_DOWN: &"brows_down",
	Pose.Channel.BROWS_SAD: &"brows_sad",
	Pose.Channel.SMILE: &"smile",
	Pose.Channel.FROWN: &"frown",
	Pose.Channel.MOUTH_OPEN: &"mouth_open",
	Pose.Channel.MOUTH_ROUND: &"mouth_round",
	Pose.Channel.MOUTH_WIDE: &"mouth_wide",
	Pose.Channel.CHEEKS_UP: &"cheeks_up",
	Pose.Channel.NOSE_WRINKLE: &"nose_wrinkle",
}
## These would push the eye through a closed eyelid.
const SHAPES_FOR_OPEN_EYES: Array[Pose.Channel] = [
	Pose.Channel.SQUINT, Pose.Channel.BROWS_UP, Pose.Channel.BROWS_DOWN, Pose.Channel.BROWS_SAD,
	Pose.Channel.CHEEKS_UP,
]

## The spots that can be poked, each as a line along some bones. Not packed
## arrays: Godot 4.8 loses the names in those and crashes.
const SPOTS: Dictionary[StringName, Array] = {
	&"head": ["ear_1_L", "head", "ear_1_R"],
	&"belly": ["spine_3", "spine_1", "hips"],
	&"left paw": ["front_leg_2_R", "front_leg_3_R", "front_leg_paw_R"],
	&"right paw": ["front_leg_2_L", "front_leg_3_L", "front_leg_paw_L"],
	&"left foot": ["hind_leg_2_R", "hind_leg_3_R", "hind_leg_paw_R"],
	&"right foot": ["hind_leg_2_L", "hind_leg_3_L", "hind_leg_paw_L"],
	&"tail": ["tail_6", "tail_7", "tail_8"],
}

const NECK_SHARE_OF_TURN := 0.4
## A mood, a gesture and a look aside together never turn the head farther.
const FARTHEST_YAW := 1.1
const FARTHEST_PITCH := 0.65
## How far the head sinks onto the paws when it lies down.
const HEAD_SINKS := 0.35
## Halfway down, the folding legs would be this far under the ground.
const LEGS_FOLD_UNDER := 0.22
const CHEST_SWELL := 0.025
## Raised front legs leave a narrow waist behind, so the belly fills out.
const BELLY_WIDENS := 0.35
## Pressed in, the belly loses depth and its stuffing goes to the sides.
const BELLY_GIVES_WAY := 0.3
const STUFFING_TO_THE_SIDES := 0.22
## The model allows 60, but then the ears disappear behind the head.
const EARS_FARTHEST_BACK := deg_to_rad(42.0)
## The raise in a pose that brings a paw all the way up.
const HIGHEST_RAISE := 2.5
## At the shoulder and elbow, for a paw that is all the way up. Together they
## point it at the sky; the shoulder alone would press the leg into the cheek.
const SHOULDER_TURN := 1.2
const ELBOW_TURN := 2.0
## On its way the paw passes in front of the chest: farther out it would go
## through the hind leg first and then out of the window.
const FORWARD_SWING := 1.3
## Of the lift of both paws, the part that comes from the elbows.
const ELBOW_SHARE_OF_LIFT := 0.22
const BOTH_PAWS_FROM := 0.8
## Raised front legs have to be back down when it is this far on its way to
## lying, or they end up under the ground.
const LEGS_DOWN_BY := 0.4
## Every leg with its place in the stride, from 0 to 1. It skips: it lands on
## its front paws, the hind paws follow and push off together.
const LEGS_IN_STRIDE: Dictionary[String, float] = {
	"front_leg_%s_L": 0.0, "front_leg_%s_R": 0.93, "hind_leg_%s_R": 0.84, "hind_leg_%s_L": 0.77,
}
## The part of a stride that a paw is on the ground, and that any paw is. The
## rest of the stride the whole tiger is in the air.
const TIME_ON_GROUND := 0.36
const TIME_ANY_ON_GROUND := 0.59
const FRONT_PAW_LIFT := 0.4
const HIND_PAW_LIFT := 0.34
## The toes of a lifted paw point down, by this angle.
const FRONT_PAW_DROOPS := 1.0
const HIND_PAW_DROOPS := 0.5
const BODY_BOBS := 0.13
## With every skip its nose goes up at the start and down when it lands.
const BODY_ROCKS := 0.16
const HIGHEST_NOSE := 0.55
## The model stands like a cat that sneaks up on something. For a proud prance
## the chest and head come up, and the rump goes down a little.
const PROUD_TURNS: Dictionary[String, float] = {
	"spine_1": -0.06, "spine_2": -0.08, "neck": -0.75, "head": 1.0,
}
const RUMP_LOWERS := 0.05
const FRONT_PAWS_BACK := 0.06
## Parts of the length of a leg.
const BENDS_EASILY := 0.95
const FARTHEST_REACH := 0.99
## Turned aside it is longer than its window is wide, so it walks farther from
## the viewer, and steps back because its head is the longer end.
const FARTHER_AWAY := 1.95
const STEP_BACK := 0.22
## A part of a stride, short enough to see how fast a paw goes.
const A_MOMENT := 0.01
## So far on its way to standing, its paws are free to step.
const STEPS_FROM := 0.25
const LONGEST_STEP_IN_A_FRAME := 0.5
## On four legs it carries its tail upright, from the second bone on.
const TAIL_UPRIGHT := 1.1
const KNEE_SHARE_OF_LIFT := 0.4
const TAIL_BONES := 8
const TAIL_SWING := 0.5
const TAIL_LIFT := 0.9

var _sitting: Array[Transform3D] = []
var _lying: Array[Transform3D] = []
var _standing: Array[Transform3D] = []
var _standing_paws: Dictionary[String, Transform3D] = {}
## How far each paw is from where its step was planned, on the ground.
var _strayed: Dictionary[String, Vector3] = {}
var _paws_before: Dictionary[String, Vector3] = {}
var _between_the_eyes := Vector3.ZERO

@onready var _model: Node3D = $Model
@onready var _body: MeshInstance3D = _model.find_child("Tiger")
@onready var _skeleton: Skeleton3D = _model.find_children("*", "Skeleton3D")[0]
@onready var _meshes := _skeleton.find_children("*", "MeshInstance3D")
@onready var _neck := _skeleton.find_bone("neck")
@onready var _head := _skeleton.find_bone("head")
@onready var _belly := _skeleton.find_bone("spine_1")
@onready var _chest := _skeleton.find_bone("spine_2")
@onready var _above_chest := _skeleton.find_bone("spine_3")


func _ready() -> void:
	_grow_fur()
	_learn_poses()
	_find_eyes()
	apply(Pose.new())


func _grow_fur() -> void:
	for surface in _body.mesh.get_surface_count():
		var fabric: BaseMaterial3D = _body.mesh.surface_get_material(surface).duplicate()
		var is_fur := fabric.resource_name == "CreamFur"
		fabric.cull_mode = BaseMaterial3D.CULL_BACK
		if is_fur:
			# Between the hairs it is dark.
			fabric.albedo_color = Color(0.74, 0.69, 0.6)
		fabric.next_pass = _shells(FUR_SHELLS if is_fur else FUZZ_SHELLS, is_fur, fabric.albedo_texture)
		_body.set_surface_override_material(surface, fabric)


## Every shell is a pass of the same surface, so it bends along with the body.
func _shells(count: int, is_fur: bool, base_color: Texture2D) -> ShaderMaterial:
	if THIN_FUR_ARGUMENT in OS.get_cmdline_user_args():
		count = 1
	var outer: ShaderMaterial = null
	for shell in range(count, 0, -1):
		var material := ShaderMaterial.new()
		material.shader = FUR
		material.set_shader_parameter("height", float(shell) / (count + 1))
		material.set_shader_parameter("fur_length", FUR_LENGTH)
		material.set_shader_parameter("base_color", base_color)
		if not is_fur:
			for parameter: String in KNIT:
				material.set_shader_parameter(parameter, KNIT[parameter])
		material.next_pass = outer
		outer = material
	return outer


func _learn_poses() -> void:
	var player: AnimationPlayer = _model.find_children("*", "AnimationPlayer")[0]
	player.play(LYING_DOWN)
	player.seek(0.0, true)
	player.stop(true)
	for bone in _skeleton.get_bone_count():
		_sitting.append(_skeleton.get_bone_rest(bone))
		_lying.append(_skeleton.get_bone_pose(bone))
	_skeleton.reset_bone_poses()
	_learn_standing()


func _learn_standing() -> void:
	var stand: Dictionary = STANDING_UP.data
	var rotations: Dictionary = stand["rotation"]
	var places: Dictionary = stand["translation"]
	for bone in _skeleton.get_bone_count():
		var bone_name := _skeleton.get_bone_name(bone)
		var place := _sitting[bone]
		if bone_name in rotations:
			var turn := _numbers(rotations[bone_name])
			place.basis = Basis(Quaternion(turn[0], turn[1], turn[2], turn[3]).normalized())
		if bone_name in places:
			var at := _numbers(places[bone_name])
			place.origin = Vector3(at[0], at[1], at[2])
		_skeleton.set_bone_pose(bone, place)
	_standing_paws = _paw_places()
	for leg in LEGS_IN_STRIDE:
		if leg.begins_with("front"):
			_standing_paws[leg].origin.z -= FRONT_PAWS_BACK
	for bone_name in PROUD_TURNS:
		_turn(_skeleton.find_bone(bone_name), Quaternion(Vector3.RIGHT, PROUD_TURNS[bone_name]))
	var hips := _skeleton.find_bone("hips")
	_skeleton.set_bone_pose_position(hips, _skeleton.get_bone_pose_position(hips) + RUMP_LOWERS * Vector3.DOWN)
	for bone in _skeleton.get_bone_count():
		_standing.append(_skeleton.get_bone_pose(bone))
	_skeleton.reset_bone_poses()


func _numbers(value: Variant) -> PackedFloat32Array:
	var list: Array = value
	return PackedFloat32Array(list)


func _find_eyes() -> void:
	var middle := Vector3.ZERO
	for side: String in ["L", "R"]:
		var eye: MeshInstance3D = _model.find_child("Eye?" + side)
		middle += eye.get_aabb().get_center() / 2.0
	_between_the_eyes = _skeleton.get_bone_global_rest(_head).affine_inverse() * middle


## The point between the eyes, in the world.
func eyes_place() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_head) * _between_the_eyes


## The spot that is closest to a place on the screen.
func spot_at(place: Vector2, camera: Camera3D) -> StringName:
	var closest: StringName = &""
	var shortest := INF
	for spot in SPOTS:
		var joints := PackedVector2Array()
		for bone_name: String in SPOTS[spot]:
			joints.append(camera.unproject_position(_bone_place(bone_name)))
		for index in range(1, joints.size()):
			var nearest := Geometry2D.get_closest_point_to_segment(place, joints[index - 1], joints[index])
			if place.distance_to(nearest) < shortest:
				shortest = place.distance_to(nearest)
				closest = spot
	return closest


func _bone_place(bone_name: String) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone_name)).origin


func apply(pose: Pose) -> void:
	var value := pose.values
	var height := 1.0 - value[Pose.Channel.SQUASH]
	var width := 1.0 / sqrt(height)
	# The whole model and not its hips, or the paws would leave the ground.
	var lying := value[Pose.Channel.CURL_UP]
	var standing := value[Pose.Channel.STANDING]
	_model.position.y = value[Pose.Channel.HOP] + LEGS_FOLD_UNDER * sin(lying * PI)
	_model.rotation.z = -value[Pose.Channel.LEAN]
	_model.scale = Vector3(width, height, width)
	# It lies on its legs, so then they cannot be raised.
	var can_raise := 1.0 - smoothstep(0.0, LEGS_DOWN_BY, lying)
	var paws_up := can_raise * maxf(value[Pose.Channel.PAWS_UP], 0.0)
	# A paw that is up by itself joins the other one when both go up. Squared,
	# because the swing of one paw goes by the square root and would stop dead.
	var can_raise_one := can_raise * (1.0 - smoothstep(0.0, BOTH_PAWS_FROM, paws_up)) ** 2
	var left_raised := can_raise_one * clampf(value[Pose.Channel.ARM_LEFT_RAISE] / HIGHEST_RAISE, 0.0, 1.0)
	var right_raised := can_raise_one * clampf(value[Pose.Channel.ARM_RIGHT_RAISE] / HIGHEST_RAISE, 0.0, 1.0)
	_lie_down(lying)
	_stand_up(value)
	var ground := _place_on_ground(standing, value[Pose.Channel.HEADING])
	_model.position.x = ground.origin.x
	_model.position.z = ground.origin.z
	_model.rotation.y = value[Pose.Channel.HEADING]
	_fill_torso(value[Pose.Channel.BREATH], maxf(maxf(left_raised, right_raised), minf(paws_up / HIGHEST_RAISE, 1.0)), value[Pose.Channel.BELLY_PRESS])
	_turn_head(value)
	_apply_side("R", -1.0, left_raised, value[Pose.Channel.EAR_LEFT_BACK])
	_apply_side("L", 1.0, right_raised, value[Pose.Channel.EAR_RIGHT_BACK])
	_lift_both_paws(paws_up, value[Pose.Channel.PAWS_APART])
	_lift_foot("R", can_raise * value[Pose.Channel.FOOT_LEFT_UP])
	_lift_foot("L", can_raise * value[Pose.Channel.FOOT_RIGHT_UP])
	_apply_tail(value[Pose.Channel.TAIL_SWING], value[Pose.Channel.TAIL_LIFT], standing)
	_apply_face(value)


func _lie_down(amount: float) -> void:
	for bone in _sitting.size():
		_skeleton.set_bone_pose(bone, _sitting[bone].interpolate_with(_lying[bone], amount))


func _stand_up(value: PackedFloat32Array) -> void:
	var standing := value[Pose.Channel.STANDING]
	if standing <= 0.0:
		_paws_before.clear()
		return
	var sitting_paws := _paw_places()
	for bone in _standing.size():
		_skeleton.set_bone_pose(bone, _skeleton.get_bone_pose(bone).interpolate_with(_standing[bone], standing))
	var phase := value[Pose.Channel.STRIDE]
	var size := value[Pose.Channel.STEP_SIZE]
	var hips := _skeleton.find_bone("hips")
	# Lowest halfway its time on the ground, highest halfway the jump.
	var bob := -BODY_BOBS * cos(phase - PI * TIME_ANY_ON_GROUND)
	_skeleton.set_bone_pose_position(hips, _skeleton.get_bone_pose_position(hips) + Vector3(0.0, size * bob, 0.0))
	var rock := -BODY_ROCKS * size * cos(phase - TAU * HIGHEST_NOSE)
	_turn(hips, Quaternion(Vector3.RIGHT, rock))
	# The paws are put where they belong and the legs follow.
	for leg in LEGS_IN_STRIDE:
		var moment := fposmod(phase / TAU + LEGS_IN_STRIDE[leg], 1.0)
		var step := paw_in_stride(moment)
		var is_front := leg.begins_with("front")
		var lift := FRONT_PAW_LIFT if is_front else HIND_PAW_LIFT
		var droop := FRONT_PAW_DROOPS if is_front else HIND_PAW_DROOPS
		var place := sitting_paws[leg].interpolate_with(_standing_paws[leg], standing)
		place.basis = Basis(Vector3.RIGHT, size * droop * step.y) * place.basis
		place.origin += step.x * _way_in_a_stride(sitting_paws[leg].origin, _standing_paws[leg].origin, value)
		place.origin = _keep_in_place(leg, moment, place.origin, value)
		place.origin.y += size * lift * step.y
		_reach_with(leg, place)


## How far the body takes a paw along in one stride, by walking, turning and
## getting up. A paw on the ground goes back by as much, so it stays in place.
func _way_in_a_stride(sitting: Vector3, standing: Vector3, value: PackedFloat32Array) -> Vector3:
	var amount := value[Pose.Channel.STANDING]
	var heading := value[Pose.Channel.HEADING]
	var now := _place_on_ground(amount, heading)
	var soon := _place_on_ground(
		amount + A_MOMENT * value[Pose.Channel.RISING], heading + A_MOMENT * value[Pose.Channel.TURNING]
	)
	var moved := soon * sitting.lerp(standing, amount + A_MOMENT * value[Pose.Channel.RISING]) - now * sitting.lerp(standing, amount)
	var way := moved / A_MOMENT + value[Pose.Channel.TRAVEL] * Vector3.RIGHT
	way.y = 0.0
	return now.basis.inverse() * way


## A step is planned for a steady pace. When the pace changes halfway, a paw on
## the ground stays where it was put, and makes up for it in the air.
func _keep_in_place(leg: String, moment: float, planned: Vector3, value: PackedFloat32Array) -> Vector3:
	var body := _place_on_ground(value[Pose.Channel.STANDING], value[Pose.Channel.HEADING])
	body.origin.x += value[Pose.Channel.WAY]
	var target := body * planned
	var before: Vector3 = _paws_before.get(leg, target)
	var strayed := before - target
	strayed.y = 0.0
	if not _strayed.has(leg) or strayed.length() > LONGEST_STEP_IN_A_FRAME:
		# It was not on screen, and starts somewhere else.
		_strayed[leg] = Vector3.ZERO
	elif moment < TIME_ON_GROUND:
		_strayed[leg] = strayed
	var swing := maxf(moment - TIME_ON_GROUND, 0.0) / (1.0 - TIME_ON_GROUND)
	var place := target + _strayed[leg] * (1.0 - smoothstep(0.0, 1.0, swing))
	_paws_before[leg] = place
	# Sitting down, it ends exactly where it always sits.
	var settled := 1.0 - smoothstep(0.0, STEPS_FROM, value[Pose.Channel.STANDING])
	return body.affine_inverse() * place.lerp(target, settled)


func _place_on_ground(standing: float, heading: float) -> Transform3D:
	var place := Vector3(-STEP_BACK * sin(heading), 0.0, -FARTHER_AWAY * (1.0 - cos(heading)))
	return Transform3D(Basis(Vector3.UP, heading), standing * place)


func _paw_places() -> Dictionary[String, Transform3D]:
	var places: Dictionary[String, Transform3D] = {}
	for leg in LEGS_IN_STRIDE:
		places[leg] = _skeleton.get_bone_global_pose(_skeleton.find_bone(leg % "paw"))
	return places


## Where a paw is, for a moment in its stride from 0 to 1: how far to the front,
## as a part of the stride, and how high, from 0 to 1.
static func paw_in_stride(moment: float) -> Vector2:
	var farthest := TIME_ON_GROUND / 2.0
	if moment < TIME_ON_GROUND:
		return Vector2(farthest - moment, 0.0)
	var swing := (moment - TIME_ON_GROUND) / (1.0 - TIME_ON_GROUND)
	# It leaves and meets the ground at the speed of the ground.
	var ground_speed := TIME_ON_GROUND - 1.0
	var ahead := _between(-farthest, farthest, ground_speed, swing)
	# The knee comes up while the paw is already on its way to the front.
	return Vector2(ahead, sin(swing ** 1.2 * PI) ** 2)


## A smooth curve that starts and ends with the same slope.
static func _between(from: float, to: float, slope: float, weight: float) -> float:
	return lerpf(from, to, smoothstep(0.0, 1.0, weight)) + slope * weight * (1.0 - weight) * (1.0 - 2.0 * weight)


## Bends the elbow or knee until the paw is as far from the shoulder or hip as
## its place is, points the leg there and keeps the paw level.
func _reach_with(leg: String, paw_place: Transform3D) -> void:
	var upper := _skeleton.find_bone(leg % "1")
	var middle := _skeleton.find_bone(leg % "2")
	var paw := _skeleton.find_bone(leg % "paw")
	var from := _skeleton.get_bone_global_pose(upper).origin
	var joint := _skeleton.get_bone_global_pose(middle).origin
	var end := _skeleton.get_bone_global_pose(paw).origin
	var upper_length := from.distance_to(joint)
	var lower_length := joint.distance_to(end)
	var length := upper_length + lower_length
	var distance := maxf(_soften_reach(from.distance_to(paw_place.origin) / length) * length, absf(upper_length - lower_length) + 0.01)
	var angle_now := (from - joint).angle_to(end - joint)
	var cosine := (upper_length ** 2 + lower_length ** 2 - distance ** 2) / (2.0 * upper_length * lower_length)
	var axis := (from - joint).cross(end - joint).normalized()
	_turn(middle, Quaternion(axis, acos(clampf(cosine, -1.0, 1.0)) - angle_now))
	end = _skeleton.get_bone_global_pose(paw).origin
	_turn(upper, Quaternion((end - from).normalized(), (paw_place.origin - from).normalized()))
	var tilt := _skeleton.get_bone_global_pose(paw).basis.get_rotation_quaternion()
	_turn(paw, paw_place.basis.get_rotation_quaternion() * tilt.inverse())


## A leg that is almost straight would snap at the knee, so it never quite is.
func _soften_reach(reach: float) -> float:
	if reach <= BENDS_EASILY:
		return reach
	var room := FARTHEST_REACH - BENDS_EASILY
	return BENDS_EASILY + room * tanh((reach - BENDS_EASILY) / room)


## A scaled bone takes the next one along, which therefore undoes it.
func _fill_torso(breath: float, legs_raised: float, press: float) -> void:
	var chest := Vector3.ONE * (1.0 + CHEST_SWELL * breath)
	var belly := Vector3(1.0 + BELLY_WIDENS * legs_raised + STUFFING_TO_THE_SIDES * press, 1.0, 1.0 - BELLY_GIVES_WAY * press)
	_skeleton.set_bone_pose_scale(_belly, belly)
	_skeleton.set_bone_pose_scale(_chest, chest)
	_skeleton.set_bone_pose_scale(_above_chest, Vector3.ONE / (belly * chest))


func _turn_head(value: PackedFloat32Array) -> void:
	var pitch := value[Pose.Channel.HEAD_PITCH] - HEAD_SINKS * value[Pose.Channel.CURL_UP]
	var yaw := _soften(value[Pose.Channel.HEAD_YAW], FARTHEST_YAW)
	pitch = _soften(pitch, FARTHEST_PITCH)
	var turn := Quaternion.from_euler(Vector3(-pitch, yaw, -value[Pose.Channel.HEAD_ROLL]))
	_turn(_neck, Quaternion.IDENTITY.slerp(turn, NECK_SHARE_OF_TURN))
	_turn(_head, Quaternion.IDENTITY.slerp(turn, 1.0 - NECK_SHARE_OF_TURN))


## Slows down towards the limit instead of stopping dead at it.
func _soften(angle: float, farthest: float) -> float:
	return farthest * tanh(angle / farthest)


func _apply_side(side: String, outwards: float, raised: float, ear_back: float) -> void:
	# The elbow bends and the leg swings forward before the shoulder lifts it.
	var ahead := sqrt(raised)
	var forward := Quaternion(Vector3.UP, -outwards * FORWARD_SWING * sin(ahead * PI))
	_turn(_skeleton.find_bone("front_leg_1_" + side), forward * Quaternion(Vector3.BACK, outwards * SHOULDER_TURN * raised))
	_turn(_skeleton.find_bone("front_leg_2_" + side), Quaternion(forward * Vector3.BACK, outwards * ELBOW_TURN * sin(ahead * PI / 2.0)))
	var ear := _skeleton.find_bone("ear_1_" + side)
	var fold := Quaternion(Vector3.RIGHT, -EARS_FARTHEST_BACK * ear_back)
	_skeleton.set_bone_pose_rotation(ear, _skeleton.get_bone_pose_rotation(ear) * fold)


## The legs swing forward and up like those of a stuffed toy, nearly straight.
func _lift_both_paws(lift: float, apart: float) -> void:
	for side: String in ["L", "R"]:
		var outwards := 1.0 if side == "L" else -1.0
		var swing := Quaternion(Vector3.LEFT, (1.0 - ELBOW_SHARE_OF_LIFT) * lift)
		var spread := Quaternion(Vector3.UP, outwards * apart)
		_turn(_skeleton.find_bone("front_leg_1_" + side), spread * swing)
		_turn(_skeleton.find_bone("front_leg_2_" + side), Quaternion(spread * Vector3.LEFT, ELBOW_SHARE_OF_LIFT * lift))


func _lift_foot(side: String, angle: float) -> void:
	var lift := maxf(angle, 0.0)
	_turn(_skeleton.find_bone("hind_leg_2_" + side), Quaternion(Vector3.LEFT, KNEE_SHARE_OF_LIFT * lift))
	_turn(_skeleton.find_bone("hind_leg_paw_" + side), Quaternion(Vector3.LEFT, (1.0 - KNEE_SHARE_OF_LIFT) * lift))


## Each bone bends a little, the tip ends up turned by all of them together.
func _apply_tail(swing: float, lift: float, standing: float) -> void:
	for number in range(2, TAIL_BONES + 1):
		var bone := _skeleton.find_bone("tail_%d" % number)
		var direction := _skeleton.get_bone_global_pose(bone).basis.y
		var upwards := direction.cross(Vector3.UP).normalized()
		# It lies on the ground, so it cannot go lower.
		var raise := Quaternion(upwards, TAIL_LIFT * maxf(lift, 0.0) / TAIL_BONES + (TAIL_UPRIGHT * standing ** 0.25 if number == 2 else 0.0))
		_turn(bone, raise * Quaternion(Vector3.UP, TAIL_SWING * swing / TAIL_BONES))


## Turns a bone around its joint, by axes that stand still with the model.
func _turn(bone: int, turn: Quaternion) -> void:
	var above := _skeleton.get_bone_parent(bone)
	var parent := Quaternion.IDENTITY if above < 0 else _skeleton.get_bone_global_pose(above).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(bone, parent.inverse() * turn * parent * _skeleton.get_bone_pose_rotation(bone))


func _apply_face(value: PackedFloat32Array) -> void:
	_body.set_instance_shader_parameter(&"eyes_closed", Vector2(value[Pose.Channel.BLINK_RIGHT], value[Pose.Channel.BLINK_LEFT]))
	var open := 1.0 - maxf(value[Pose.Channel.BLINK_LEFT], value[Pose.Channel.BLINK_RIGHT])
	for mesh: MeshInstance3D in _meshes:
		for channel in FACE_SHAPES:
			var shape := mesh.find_blend_shape_by_name(FACE_SHAPES[channel])
			if shape >= 0:
				mesh.set_blend_shape_value(shape, value[channel] * (open if channel in SHAPES_FOR_OPEN_EYES else 1.0))
