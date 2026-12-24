extends TestSuite

const FRAME := 1.0 / 60.0
const NEAR_EDGE := 2.6
const HALF_A_WIDE_SCREEN := -8.5


func test_it_leaves_calmly_and_all_the_way() -> void:
	for way_out: float in [NEAR_EDGE, HALF_A_WIDE_SCREEN]:
		for frame: float in [FRAME, 0.1]:
			var prance := _sitting()
			var seconds := _seconds_until(prance.is_away, prance, frame, false, way_out)
			check(seconds > 3.0 and seconds < 7.0, "%.1f m in %.2f s" % [way_out, seconds])
			check(prance.shift == way_out, "all the way out: %.2f of %.2f" % [prance.shift, way_out])
			prance.advance(0.5, false, way_out)
			check(prance.shift == 0.0, "the empty window goes back to its place")


func test_it_starts_to_leave_at_once() -> void:
	var prance := _sitting()
	prance.advance(0.3, false, NEAR_EDGE)
	var pose := Pose.new()
	prance.add_to(pose)
	check(pose.values[Pose.Channel.STANDING] > 0.1, "it gets up")


func test_it_comes_back_and_sits_down_where_it_was() -> void:
	for way_out: float in [NEAR_EDGE, HALF_A_WIDE_SCREEN]:
		var prance := Prance.new()
		prance.advance(FRAME, true, way_out)
		check(prance.shift == way_out and not prance.is_in_view(), "it waits until the window is there")
		var seconds := _seconds_until(prance.is_here, prance, FRAME, true, way_out)
		check(seconds > 3.0 and seconds < 7.5, "back after %.2f s" % seconds)
		check(prance.shift == 0.0, "in its place")
		var pose := Pose.new()
		prance.add_to(pose)
		check(pose.values == Pose.new().values, "sitting as always")


func test_it_never_jerks() -> void:
	for frames_before_it_turns_back: int in [20, 60, 150, 1000]:
		var prance := _sitting()
		var shift := 0.0
		var speed := 0.0
		for frame in 700:
			prance.advance(FRAME, frame > frames_before_it_turns_back, NEAR_EDGE)
			if prance.is_away() or not prance.is_in_view():
				break
			var new_speed := (prance.shift - shift) / FRAME
			check(absf(new_speed - speed) < 0.2, "%.2f to %.2f m/s in one frame" % [speed, new_speed])
			shift = prance.shift
			speed = new_speed


func test_it_turns_around_halfway_without_a_jump() -> void:
	for first_wish: bool in [true, false]:
		for frames_before: int in [5, 20, 45, 70, 100]:
			var prance := Prance.new() if first_wish else _sitting()
			for frame in frames_before:
				prance.advance(FRAME, first_wish, NEAR_EDGE)
			var was_in_view := prance.is_in_view()
			var largest_jump := 0.0
			for frame in 600:
				var before := prance.shift
				prance.advance(FRAME, not first_wish, NEAR_EDGE)
				if was_in_view and prance.is_in_view():
					largest_jump = maxf(largest_jump, absf(prance.shift - before))
				was_in_view = prance.is_in_view()
			check(largest_jump < 0.12, "%.2f m in one frame after %d frames" % [largest_jump, frames_before])
			check(prance.is_here() != first_wish and prance.is_away() == first_wish, "it ends where it should")


func test_it_faces_where_it_goes() -> void:
	for way_out: float in [NEAR_EDGE, -NEAR_EDGE]:
		var prance := _sitting()
		for should_be_here: bool in [false, true]:
			for frame in 400:
				prance.advance(FRAME, should_be_here, way_out)
				if frame == 100:
					var pose := Pose.new()
					prance.add_to(pose)
					var goes_to := way_out if not should_be_here else -way_out
					check(signf(pose.values[Pose.Channel.HEADING]) == signf(goes_to), "way out %.1f" % way_out)


func _seconds_until(is_done: Callable, prance: Prance, frame: float, should_be_here: bool, way_out: float) -> float:
	var seconds := 0.0
	while not is_done.call() and seconds < 20.0:
		prance.advance(frame, should_be_here, way_out)
		seconds += frame
	return seconds


func _sitting() -> Prance:
	var prance := Prance.new()
	prance.skip(true)
	return prance
