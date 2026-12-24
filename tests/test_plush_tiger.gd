extends TestSuite

const FRAME := 1.0 / 60.0
const FRAMES_BETWEEN_LOOKS := 6
## Fluff that sinks into the ground is soft; a paw that does is not.
const DEEPEST := -0.03
const EVERY_NTH_POINT := 20
## Metres between the middles of two legs that do not touch.
const TWO_HALF_LEGS := 0.25

var _tiger: PlushTiger
var _skeleton: Skeleton3D
var _body: MeshInstance3D
var _points := PackedVector3Array()
var _binds := PackedInt32Array()
var _weights := PackedFloat32Array()
var _binds_per_point := 0
var _camera_place: Vector3
## How far aside the camera sees, for every metre away from it.
var _view_to_the_side := 0.0


func test_moods_and_gestures_stay_above_ground_and_in_the_window() -> void:
	_place_tiger()
	for mood in Mood.all:
		for gesture: StringName in [&"celebrate", &"wiggle", &"stretch", &"shrug", &"hop"]:
			var life := _settled_life(mood)
			life.play(Gesture.all[gesture])
			_watch(life, Gesture.all[gesture].duration, "%s while %s" % [gesture, mood])
	_tiger.free()


func test_pokes_stay_above_ground_and_in_the_window() -> void:
	_place_tiger()
	for mood: StringName in [Mood.CALM, &"excited", Mood.ASLEEP]:
		for spot in Gesture.when_poked:
			var life := _settled_life(mood)
			life.play(Gesture.when_poked[spot])
			_watch(life, Gesture.when_poked[spot].duration, "poked %s while %s" % [spot, mood])
	_tiger.free()


func test_music_keeps_it_above_ground_and_in_the_window() -> void:
	_place_tiger()
	for mood: StringName in [Mood.CALM, &"excited", &"cozy"]:
		for clearness: float in [0.0, 1.0]:
			var life := _settled_life(mood)
			var step := func(delta: float) -> Pose:
				life.groove.advance(delta, true, 2.0 * life._age, clearness, 1.0)
				return life.advance(delta)
			_watch_poses(step, 5.0, "music while %s, clearness %.0f" % [mood, clearness])
	_tiger.free()


func test_every_spot_that_can_be_poked_has_an_answer() -> void:
	check(PlushTiger.SPOTS.keys() == Gesture.when_poked.keys(), "the same spots")


## Places in the window as it is at the normal size.
func test_a_click_pokes_the_part_under_it() -> void:
	_place_tiger()
	_show({})
	var window := SubViewport.new()
	window.size = Vector2i(500, 720)
	_tiger.get_parent().add_child(window)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	var camera: Camera3D = main.get_node("Camera")
	camera.owner = null
	camera.reparent(window, false)
	main.free()
	for place: Array in [
		[Vector2(250, 290), &"head"], [Vector2(165, 385), &"head"], [Vector2(310, 285), &"head"], [Vector2(250, 440), &"head"],
		[Vector2(250, 500), &"belly"], [Vector2(250, 620), &"belly"],
		[Vector2(200, 560), &"left paw"], [Vector2(210, 680), &"left paw"], [Vector2(290, 680), &"right paw"],
		[Vector2(120, 675), &"left foot"], [Vector2(375, 675), &"right foot"], [Vector2(430, 660), &"tail"],
	]:
		var at: Vector2 = place[0]
		var expected: StringName = place[1]
		var spot := _tiger.spot_at(at, camera)
		check(spot == expected, "%s is the %s, got %s" % [at, expected, spot])
	window.free()
	_tiger.free()


func test_a_lifted_foot_goes_up_on_its_own_side() -> void:
	_place_tiger()
	_show({})
	var other := _place_of("hind_leg_paw_L")
	var before := _place_of("hind_leg_paw_R").y
	_show({Pose.Channel.FOOT_LEFT_UP: 1.0})
	check(_place_of("hind_leg_paw_R").y > before + 0.05, "the foot on the viewer's left goes up")
	check(_place_of("hind_leg_paw_L").is_equal_approx(other), "the other stays")
	_tiger.free()


func test_falling_asleep_and_waking_stay_above_ground_and_in_the_window() -> void:
	_place_tiger()
	for gesture in Gesture.all:
		var life := _settled_life(Mood.CALM)
		life.play(Gesture.all[gesture])
		life.mood = Mood.ASLEEP
		_watch(life, 1.8, "%s while falling asleep" % gesture)
		life = _settled_life(Mood.ASLEEP)
		life.play(Gesture.all[gesture])
		life.mood = Mood.CALM
		_watch(life, 1.8, "%s while waking" % gesture)
	_tiger.free()


func test_a_prance_stays_above_ground_and_in_the_window() -> void:
	_place_tiger()
	for mood: StringName in [Mood.CALM, Mood.ASLEEP, &"excited"]:
		for way_out: float in [2.6, -2.6]:
			var life := _settled_life(mood)
			var prance := Prance.new()
			prance.skip(true)
			for should_be_here: bool in [false, true]:
				var step := func(delta: float) -> Pose:
					prance.advance(delta, should_be_here, way_out)
					var pose := life.advance(delta)
					prance.add_to(pose)
					return pose
				_watch_poses(step, 4.5, "%s, way out %.1f, here %s" % [mood, way_out, should_be_here])
	_tiger.free()


func test_paws_on_the_ground_stay_where_they_are() -> void:
	_place_tiger()
	var life := _settled_life(Mood.CALM)
	var prance := Prance.new()
	prance.skip(true)
	var before: Dictionary[String, Vector3] = {}
	var frames_on_ground := 0
	var slid := 0.0
	for frame in 560:
		var was_in_view := prance.is_in_view()
		var pose := _prance_on(prance, life, frame > 230)
		for leg in PlushTiger.LEGS_IN_STRIDE:
			var place := _place_of(leg % "paw") + pose.values[Pose.Channel.WAY] * Vector3.RIGHT
			place.y = 0.0
			var is_on_ground := _moment_of(leg, pose) < PlushTiger.TIME_ON_GROUND
			if is_on_ground and was_in_view and prance.is_in_view() and pose.values[Pose.Channel.STANDING] > 0.0 and before.has(leg):
				var speed := place.distance_to(before[leg]) / FRAME
				frames_on_ground += 1
				slid += speed
				check(speed < 1.3, "%s slides %.2f m/s in frame %d" % [leg, speed, frame])
			before[leg] = place
	check(frames_on_ground > 500, "paws were on the ground for %d frames" % frames_on_ground)
	check(slid / frames_on_ground < 0.15, "paws slide %.2f m/s on average" % (slid / frames_on_ground))
	_tiger.free()


func test_a_prance_never_jumps() -> void:
	_place_tiger()
	for frames_before_it_turns_back: int in [20, 24, 40, 60, 90, 130, 180, 1000]:
		var life := _settled_life(Mood.CALM)
		var prance := Prance.new()
		prance.skip(true)
		var before: Dictionary[String, Vector3] = {}
		var speeds: Dictionary[String, Vector3] = {}
		for frame in 560:
			var was_in_view := prance.is_in_view()
			_prance_on(prance, life, frame > mini(frames_before_it_turns_back, 230))
			for bone: String in ["head", "hips", "front_leg_paw_L", "front_leg_paw_R", "hind_leg_paw_L", "hind_leg_paw_R"]:
				var place := _place_of(bone)
				var is_paw := bone.contains("paw")
				if was_in_view and prance.is_in_view() and before.has(bone):
					var speed := (place - before[bone]) / FRAME
					var when := "in frame %d, turned back after %d" % [frame, frames_before_it_turns_back]
					check(speed.length() < (7.5 if is_paw else 3.9), "%s at %.1f m/s %s" % [bone, speed.length(), when])
					var speed_before: Vector3 = speeds.get(bone, speed)
					var change := speed.distance_to(speed_before)
					check(is_paw or change < 0.6, "%s changes by %.1f m/s %s" % [bone, change, when])
					speeds[bone] = speed
				else:
					speeds.erase(bone)
				before[bone] = place
	_tiger.free()


func test_it_skips_and_does_not_walk() -> void:
	_place_tiger()
	_show({Pose.Channel.STANDING: 1.0})
	var front_rests_at := _place_of("front_leg_paw_L").y
	check(_place_of("head").y > _place_of("hips").y + 0.25, "its head is held high")
	var highest := 0.0
	var hips := PackedFloat32Array()
	var frames_in_the_air := 0
	var life := _settled_life(Mood.CALM)
	var prance := Prance.new()
	prance.skip(true)
	for frame in 190:
		var pose := _prance_on(prance, life, false)
		if frame < 90:
			continue
		var height := _place_of("front_leg_paw_L").y - front_rests_at
		highest = maxf(highest, height)
		hips.append(_place_of("hips").y)
		check(height < 0.6, "the paw is %.2f m up" % height)
		var is_in_the_air := PlushTiger.LEGS_IN_STRIDE.keys().all(
			func(leg: String) -> bool: return _moment_of(leg, pose) > PlushTiger.TIME_ON_GROUND
		)
		frames_in_the_air += int(is_in_the_air)
	check(highest > 0.3, "the front paws come up %.2f m" % highest)
	check(frames_in_the_air > 30, "it is in the air for %d frames" % frames_in_the_air)
	hips.sort()
	var jump := hips[-1] - hips[0]
	check(jump > 0.18 and jump < 0.35, "it jumps %.2f m" % jump)
	var halfway := PlushTiger.paw_in_stride(lerpf(PlushTiger.TIME_ON_GROUND, 1.0, 0.1))
	check(halfway.y < 0.1, "a paw leaves the ground softly")
	_tiger.free()


func _prance_on(prance: Prance, life: Life, should_be_here: bool) -> Pose:
	prance.advance(FRAME, should_be_here, 2.6)
	var pose := life.advance(FRAME)
	prance.add_to(pose)
	_tiger.apply(pose)
	return pose


func _moment_of(leg: String, pose: Pose) -> float:
	return fposmod(pose.values[Pose.Channel.STRIDE] / TAU + PlushTiger.LEGS_IN_STRIDE[leg], 1.0)


func test_a_raised_paw_goes_around_the_hind_leg() -> void:
	_place_tiger()
	for step in 26:
		_show({Pose.Channel.ARM_RIGHT_RAISE: step / 10.0})
		var distance := _front_to_hind_leg()
		check(distance > TWO_HALF_LEGS, "raised by %.1f: %.2f m" % [step / 10.0, distance])
	_tiger.free()


func test_both_paws_go_up_in_front_without_the_elbows_sticking_out() -> void:
	_place_tiger()
	_show({})
	var shoulders := _place_of("front_leg_1_L").x - _place_of("front_leg_1_R").x
	for step in range(1, 11):
		_show({Pose.Channel.PAWS_UP: step / 5.0, Pose.Channel.PAWS_APART: 0.0})
		var elbows := _place_of("front_leg_2_L").x - _place_of("front_leg_2_R").x
		check(elbows < 1.1 * shoulders, "raised by %.1f: %.2f m between the elbows" % [step / 5.0, elbows])
		check(_place_of("front_leg_paw_L").z > _place_of("front_leg_1_L").z, "raised by %.1f: in front" % (step / 5.0))
	check(_place_of("front_leg_paw_L").y > _place_of("front_leg_1_L").y, "the paws end above the shoulders")
	_tiger.free()


func test_paws_apart_go_to_their_own_sides() -> void:
	_place_tiger()
	_show({Pose.Channel.PAWS_UP: 1.5})
	var together := _place_of("front_leg_paw_L").x - _place_of("front_leg_paw_R").x
	_show({Pose.Channel.PAWS_UP: 1.5, Pose.Channel.PAWS_APART: 0.5})
	var apart := _place_of("front_leg_paw_L").x - _place_of("front_leg_paw_R").x
	check(apart > together + 0.4, "from %.2f to %.2f m apart" % [together, apart])
	_tiger.free()


func test_a_paw_that_is_up_already_joins_the_other_one() -> void:
	_place_tiger()
	_show({Pose.Channel.ARM_RIGHT_RAISE: 0.7, Pose.Channel.PAWS_UP: 1.7, Pose.Channel.PAWS_APART: 0.4})
	var left := _place_of("front_leg_paw_R")
	var right := _place_of("front_leg_paw_L")
	check(right.distance_to(Vector3(-left.x, left.y, left.z)) < 0.03, "both alike: %s and %s" % [left, right])
	_tiger.free()


func test_sent_away_halfway_a_gesture_it_stays_in_the_window() -> void:
	_place_tiger()
	for gesture: StringName in [&"celebrate", &"stretch", &"shrug"]:
		var life := _settled_life(Mood.CALM)
		life.play(Gesture.all[gesture])
		for frame in 24:
			life.advance(FRAME)
		var prance := Prance.new()
		prance.skip(true)
		var step := func(delta: float) -> Pose:
			prance.advance(delta, false, 2.6)
			var pose := life.advance(delta)
			prance.add_to(pose)
			return pose
		_watch_poses(step, 3.0, "sent away during %s" % gesture)
	_tiger.free()


func test_the_belly_fills_out_when_the_paws_are_up() -> void:
	_place_tiger()
	_show({})
	var sitting := _skeleton.get_bone_global_pose(_skeleton.find_bone("spine_1")).basis.x.length()
	_show({Pose.Channel.ARM_LEFT_RAISE: 2.5, Pose.Channel.ARM_RIGHT_RAISE: 2.5})
	var raised := _skeleton.get_bone_global_pose(_skeleton.find_bone("spine_1")).basis.x.length()
	check(raised > 1.2 * sitting, "the belly is wider")
	_show({Pose.Channel.PAWS_UP: 2.0})
	raised = _skeleton.get_bone_global_pose(_skeleton.find_bone("spine_1")).basis.x.length()
	check(raised > 1.2 * sitting, "also when they go up in front")
	var head := _skeleton.get_bone_global_pose(_skeleton.find_bone("head")).basis.get_scale()
	check(head.is_equal_approx(Vector3.ONE), "the head keeps its size: %s" % head)
	_tiger.free()


func test_a_pressed_belly_gets_flatter_and_wider() -> void:
	_place_tiger()
	_show({})
	var before := _skeleton.get_bone_pose_scale(_skeleton.find_bone("spine_1"))
	_show({Pose.Channel.BELLY_PRESS: 1.0})
	var pressed := _skeleton.get_bone_pose_scale(_skeleton.find_bone("spine_1"))
	check(pressed.z < 0.8 * before.z and pressed.x > 1.1 * before.x, "from %s to %s" % [before, pressed])
	_tiger.free()


func test_left_and_right_are_the_viewers() -> void:
	_place_tiger()
	_show({})
	var left_ear_up := _ear_tip("R")
	var right_ear_up := _ear_tip("L")
	_show({Pose.Channel.BLINK_LEFT: 1.0, Pose.Channel.ARM_LEFT_RAISE: 2.5, Pose.Channel.EAR_LEFT_BACK: 1.0})
	check(_shape(&"blink_right") == 1.0 and _shape(&"blink_left") == 0.0, "the eye on the viewer's left closes")
	var eyes_closed: Vector2 = _body.get_instance_shader_parameter(&"eyes_closed")
	check(eyes_closed == Vector2(0.0, 1.0), "and only the fur of that eyelid shortens")
	check(_place_of("front_leg_paw_R").y > 0.8, "the paw on the viewer's left goes up")
	check(_place_of("front_leg_paw_R").x < 0.0, "that paw is on the left of the picture")
	check(_place_of("front_leg_paw_L").y < 0.3, "the other paw stays down")
	check(_ear_tip("R").z < left_ear_up.z - 0.03, "the ear on the viewer's left folds back")
	check(_ear_tip("L").is_equal_approx(right_ear_up), "the other ear does not")
	_show({Pose.Channel.HEAD_YAW: 0.5})
	check(_tiger.eyes_place().x > 0.1, "it looks to the viewer's right")
	_tiger.free()


func test_ears_and_head_keep_to_what_the_model_can_do() -> void:
	_place_tiger()
	_show({})
	var ear := _skeleton.find_bone("ear_1_L")
	var up := _skeleton.get_bone_pose_rotation(ear)
	_show({Pose.Channel.EAR_RIGHT_BACK: 1.0})
	check(up.angle_to(_skeleton.get_bone_pose_rotation(ear)) <= deg_to_rad(60.0), "the ear stays out of the head")
	_show({})
	var head := _skeleton.find_bone("head")
	var ahead := _skeleton.get_bone_global_pose(head).basis.get_rotation_quaternion()
	for channel: Pose.Channel in [Pose.Channel.HEAD_YAW, Pose.Channel.HEAD_PITCH]:
		_show({channel: -1.6})
		var turned := ahead.angle_to(_skeleton.get_bone_global_pose(head).basis.get_rotation_quaternion())
		check(turned > 0.5 and turned < 1.1, "the head turned by %.2f" % turned)
	_tiger.free()


func test_closed_eyes_stay_closed() -> void:
	_place_tiger()
	var pushing: Array[Pose.Channel] = [
		Pose.Channel.SQUINT, Pose.Channel.BROWS_UP, Pose.Channel.BROWS_DOWN, Pose.Channel.BROWS_SAD, Pose.Channel.CHEEKS_UP,
	]
	for channel in pushing:
		var shape := PlushTiger.FACE_SHAPES[channel]
		_show({channel: 1.0})
		check(_shape(shape) == 1.0, "%s shows with open eyes" % shape)
		_show({channel: 1.0, Pose.Channel.BLINK_RIGHT: 1.0})
		check(_shape(shape) == 0.0, "%s does not push the eye through the lid" % shape)
	_show({Pose.Channel.SMILE: 1.0, Pose.Channel.BLINK_RIGHT: 1.0})
	check(_shape(&"smile") == 1.0, "the mouth still smiles")
	_tiger.free()


func _settled_life(mood: StringName) -> Life:
	var life := Life.new(1)
	life.mood = mood
	for frame in 150:
		life.advance(FRAME)
	return life


func _watch(life: Life, seconds: float, what: String) -> void:
	_watch_poses(life.advance, seconds, what)


func _watch_poses(next_pose: Callable, seconds: float, what: String) -> void:
	var lowest := INF
	var farthest_aside := 0.0
	for look in ceili(seconds / FRAME / FRAMES_BETWEEN_LOOKS):
		var pose: Pose
		for frame in FRAMES_BETWEEN_LOOKS:
			pose = next_pose.call(FRAME)
		# Leaning tips the whole toy onto one side, and on purpose.
		var lean := pose.values[Pose.Channel.LEAN]
		_tiger.apply(pose)
		for point in _bent_points():
			if absf(lean) < 0.02:
				lowest = minf(lowest, point.y)
			var from_camera := (point - _camera_place).abs()
			farthest_aside = maxf(farthest_aside, from_camera.x / from_camera.z / _view_to_the_side)
	check(lowest > DEEPEST, "%s: %.3f m under the ground" % [what, -lowest])
	check(farthest_aside < 1.0, "%s: reaches %.0f%% of the way to the window's edge" % [what, farthest_aside * 100.0])


func _place_tiger() -> void:
	_tiger = (load("res://character/tiger/plush_tiger.tscn") as PackedScene).instantiate()
	(Engine.get_main_loop() as SceneTree).root.add_child(_tiger)
	_skeleton = _tiger.find_children("*", "Skeleton3D", true, false)[0]
	_body = _tiger.find_child("Tiger", true, false)
	_read_points()
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	var camera: Camera3D = main.get_node("Camera")
	_camera_place = camera.position
	var width: float = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: float = ProjectSettings.get_setting("display/window/size/viewport_height")
	_view_to_the_side = camera.size / 2.0 * width / height / camera.near
	main.free()


func _show(values: Dictionary[Pose.Channel, float]) -> void:
	var pose := Pose.new()
	for channel in values:
		pose.values[channel] = values[channel]
	_tiger.apply(pose)


func _shape(shape: StringName) -> float:
	return _body.get_blend_shape_value(_body.find_blend_shape_by_name(shape))


func _place_of(bone: String, along: float = 0.0) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)) * Vector3(0.0, along, 0.0)


func _ear_tip(side: String) -> Vector3:
	return _place_of("ear_2_" + side, 0.1)


## Between the middles of the legs, from the elbow down and from the hip down.
func _front_to_hind_leg() -> float:
	var front: Array[Vector3] = [_place_of("front_leg_2_L"), _place_of("front_leg_paw_L"), _place_of("front_leg_paw_L", 0.12)]
	var hind: Array[Vector3] = [_place_of("hind_leg_1_L"), _place_of("hind_leg_2_L"), _place_of("hind_leg_3_L"), _place_of("hind_leg_paw_L", 0.12)]
	var closest := INF
	for front_part in front.size() - 1:
		for hind_part in hind.size() - 1:
			var ends := Geometry3D.get_closest_points_between_segments(
					front[front_part], front[front_part + 1],
					hind[hind_part], hind[hind_part + 1])
			closest = minf(closest, ends[0].distance_to(ends[1]))
	return closest


func _read_points() -> void:
	_points.clear()
	_binds.clear()
	_weights.clear()
	for surface in _body.mesh.get_surface_count():
		var arrays := _body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		_binds_per_point = floori(binds.size() / float(points.size()))
		for point in range(0, points.size(), EVERY_NTH_POINT):
			_points.append(points[point])
			_binds.append_array(binds.slice(point * _binds_per_point, (point + 1) * _binds_per_point))
			_weights.append_array(weights.slice(point * _binds_per_point, (point + 1) * _binds_per_point))


## Bends the mesh the way the graphics card does, for some of its points.
func _bent_points() -> PackedVector3Array:
	var skin := _body.skin
	var bends: Array[Transform3D] = []
	for bind in skin.get_bind_count():
		var bone := _skeleton.find_bone(skin.get_bind_name(bind))
		bends.append(_skeleton.global_transform * _skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(bind))
	var bent := PackedVector3Array()
	for point in _points.size():
		var place := Vector3.ZERO
		for index in range(point * _binds_per_point, (point + 1) * _binds_per_point):
			if _weights[index] > 0.0:
				place += _weights[index] * (bends[_binds[index]] * _points[point])
		bent.append(place)
	return bent
