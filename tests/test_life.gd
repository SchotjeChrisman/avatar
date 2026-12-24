extends TestSuite

const FRAME := 1.0 / 60.0


func _run(life: Life, seconds: float) -> Array[Pose]:
	var poses: Array[Pose] = []
	for frame in roundi(seconds / FRAME):
		poses.append(life.advance(FRAME))
	return poses


func _value(pose: Pose, channel: Pose.Channel) -> float:
	return pose.values[channel]


## The largest change between two frames, blinking aside: that is meant to be fast.
func _largest_jump(poses: Array[Pose]) -> float:
	var largest := 0.0
	for index in range(1, poses.size()):
		for channel in Pose.CHANNEL_COUNT:
			if channel == Pose.Channel.BLINK_LEFT or channel == Pose.Channel.BLINK_RIGHT:
				continue
			largest = maxf(largest, absf(poses[index].values[channel] - poses[index - 1].values[channel]))
	return largest


func _count_blinks(poses: Array[Pose]) -> int:
	var blinks := 0
	var was_closed := false
	for pose in poses:
		var is_closed := _value(pose, Pose.Channel.BLINK_LEFT) > 0.5
		if is_closed and not was_closed:
			blinks += 1
		was_closed = is_closed
	return blinks


func test_it_breathes_and_blinks_by_itself() -> void:
	var poses := _run(Life.new(1), 60.0)
	var breaths := 0
	for index in range(1, poses.size()):
		if _value(poses[index - 1], Pose.Channel.BREATH) < 0.5 and _value(poses[index], Pose.Channel.BREATH) >= 0.5:
			breaths += 1
	check(breaths == 15, "15 breaths a minute, got %d" % breaths)
	var blinks := _count_blinks(poses)
	check(blinks > 8 and blinks < 32, "a natural number of blinks a minute, got %d" % blinks)


func test_a_poked_belly_gives_way_and_wobbles_back() -> void:
	var life := Life.new(1)
	life.play(Gesture.when_poked[&"belly"])
	var poses := _run(life, 3.0)
	var most_pressed := 0.0
	var least_pressed := 0.0
	for pose in poses:
		most_pressed = maxf(most_pressed, _value(pose, Pose.Channel.BELLY_PRESS))
		least_pressed = minf(least_pressed, _value(pose, Pose.Channel.BELLY_PRESS))
	check(most_pressed > 0.9, "pressed in by %.2f" % most_pressed)
	check(least_pressed < -0.1, "swings out past its shape by %.2f" % least_pressed)
	var at_last := _value(poses[-1], Pose.Channel.BELLY_PRESS)
	check(absf(at_last) < 0.01, "and is itself again: %.3f" % at_last)


func test_a_blink_closes_the_eyes_fully() -> void:
	var most_closed := 0.0
	for pose in _run(Life.new(1), 20.0):
		most_closed = maxf(most_closed, _value(pose, Pose.Channel.BLINK_LEFT))
	check(most_closed > 0.85, "closed for %.2f" % most_closed)


func test_no_change_of_mood_snaps() -> void:
	var life := Life.new(2)
	for mood in Mood.all:
		life.mood = mood
		var jump := _largest_jump(_run(life, 1.0))
		check(jump < 0.2, "%s jumps by %.2f in one frame" % [mood, jump])


func test_an_interrupted_gesture_does_not_snap() -> void:
	var life := Life.new(3)
	for gesture in Gesture.all:
		life.play(Gesture.all[gesture])
		var poses := _run(life, 0.45)
		life.play(Gesture.all[&"nod"])
		poses.append_array(_run(life, 0.45))
		var jump := _largest_jump(poses)
		check(jump < 0.2, "%s jumps by %.2f in one frame" % [gesture, jump])


func test_every_mood_holds_its_own_pose() -> void:
	var held: Dictionary[StringName, Pose] = {}
	for mood in Mood.all:
		var life := Life.new(4)
		life.mood = mood
		held[mood] = _run(life, 4.0)[-1]
	for mood in held:
		for other in held:
			if mood == other:
				continue
			var difference := 0.0
			for channel in Pose.CHANNEL_COUNT:
				difference += absf(held[mood].values[channel] - held[other].values[channel])
			check(difference > 0.5, "%s looks like %s" % [mood, other])


func test_a_gesture_moves_and_then_ends() -> void:
	for gesture in Gesture.all:
		var life := Life.new(5)
		var before := life.advance(FRAME)
		life.play(Gesture.all[gesture])
		var most_moved := 0.0
		for pose in _run(life, Gesture.all[gesture].duration + 0.1):
			for channel in Pose.CHANNEL_COUNT:
				most_moved = maxf(most_moved, absf(pose.values[channel] - before.values[channel]))
		check(most_moved > 0.1, "%s is visible" % gesture)
		check(not life.is_playing(), "%s ends" % gesture)


func test_the_head_turns_calmly_to_a_new_place() -> void:
	var life := Life.new(6)
	_run(life, 1.0)
	life.look(Vector2(0.6, 0.0))
	var soon := _run(life, 0.1)[-1]
	check(_value(soon, Pose.Channel.HEAD_YAW) < 0.3, "the head is still on its way")
	var later := _run(life, 2.0)[-1]
	check(_value(later, Pose.Channel.HEAD_YAW) > 0.45, "the head looks straight at it")


func test_the_gaze_stays_within_what_a_neck_can_do() -> void:
	var life := Life.new(7)
	life.look(Vector2(50.0, -50.0))
	for pose in _run(life, 3.0):
		check(absf(_value(pose, Pose.Channel.HEAD_YAW)) < 0.9, "the head stays on")


func test_a_long_hiccup_keeps_the_pose_sane() -> void:
	var life := Life.new(8)
	life.play(Gesture.all[&"celebrate"])
	for delta: float in [0.016, 3.0, 0.0, 0.5, 60.0, 0.016]:
		for value in life.advance(delta).values:
			check(is_finite(value) and absf(value) < 4.0, "value %f after %f seconds" % [value, delta])


func _range_of(poses: Array[Pose], channel: Pose.Channel) -> float:
	var lowest := INF
	var highest := -INF
	for pose in poses:
		lowest = minf(lowest, _value(pose, channel))
		highest = maxf(highest, _value(pose, channel))
	return highest - lowest


func test_left_to_itself_every_part_moves() -> void:
	var poses := _run(Life.new(10), 90.0)
	check(_range_of(poses, Pose.Channel.EAR_LEFT_BACK) > 0.3, "the left ear twitches")
	check(_range_of(poses, Pose.Channel.EAR_RIGHT_BACK) > 0.3, "the right ear twitches")
	check(_range_of(poses, Pose.Channel.TAIL_SWING) > 0.3, "the tail swishes")
	check(_range_of(poses, Pose.Channel.HEAD_ROLL) > 0.25, "the head tilts")
	check(_range_of(poses, Pose.Channel.LEAN) < 0.01, "but it does not rock from side to side")
	check(_range_of(poses.slice(0, 600), Pose.Channel.HEAD_ROLL) > 0.03, "the head sways between gestures")


func test_following_the_cursor_gets_the_full_frame_rate() -> void:
	var life := Life.new(11)
	_run(life, 1.0)
	var lively_frames := 0
	for frame in 180:
		life.look(Vector2(0.7 * sin(frame * FRAME * 1.2), 0.0))
		life.advance(FRAME)
		if life.is_lively():
			lively_frames += 1
	check(lively_frames > 140, "%d of 180 frames" % lively_frames)


func test_dropping_a_raised_paw_does_not_snap() -> void:
	var life := Life.new(12)
	life.play(Gesture.all[&"stretch"])
	var poses := _run(life, 1.9)
	life.play(Gesture.all[&"nod"])
	poses.append_array(_run(life, 0.5))
	var jump := _largest_jump(poses)
	check(jump < 0.2, "%.2f in one frame" % jump)


func test_sitting_still_does_not_need_the_full_frame_rate() -> void:
	var life := Life.new(9)
	var lively_frames := 0
	for frame in 3600:
		life.advance(FRAME)
		if life.is_lively():
			lively_frames += 1
	check(lively_frames < 1500, "%d of 3600 frames ask for the full rate" % lively_frames)
	life.mood = Mood.ASLEEP
	_run(life, 5.0)
	lively_frames = 0
	for frame in 1800:
		life.advance(FRAME)
		lively_frames += 1 if life.is_lively() else 0
	check(lively_frames < 120, "%d of 1800 frames asleep ask for the full rate" % lively_frames)
	life.mood = Mood.CALM
	life.play(Gesture.all[&"wave"])
	life.advance(FRAME)
	check(life.is_lively(), "a gesture does")


func test_after_a_long_hiccup_it_carries_on_where_it_was() -> void:
	var life := Life.new(13)
	_run(life, 1.0)
	life.mood = &"sad"
	var before := life.advance(FRAME)
	var after := life.advance(30.0)
	var frown := _value(after, Pose.Channel.FROWN) - _value(before, Pose.Channel.FROWN)
	check(frown < 0.45, "does not jump to the end, moved %.2f" % frown)
