extends TestSuite

const FRAME := 1.0 / 30.0
const FAR := 2000.0

var _life: Life
var _reactions: Reactions


func _start() -> void:
	_life = Life.new(1)
	_reactions = Reactions.new(_life)


func _wait(seconds: float, distance := FAR, is_left_alone := false) -> void:
	for frame in roundi(seconds / FRAME):
		_reactions.advance(FRAME, distance, is_left_alone)
		_life.advance(FRAME)


func test_nothing_happens_by_itself() -> void:
	_start()
	_wait(60.0)
	check(_reactions.mood() == &"" and not _life.is_playing(), "keeps its own mood")


func test_it_greets_a_cursor_that_comes_near_but_not_every_time() -> void:
	_start()
	_wait(0.1, 100.0)
	check(_life.is_playing(), "perks up")
	_wait(3.0, 100.0)
	check(not _life.is_playing(), "once")
	_wait(1.0)
	_wait(0.1, 100.0)
	check(not _life.is_playing(), "not again so soon")
	_wait(21.0)
	_wait(0.1, 100.0)
	check(_life.is_playing(), "again after a while")


func test_a_poke_gets_a_reply() -> void:
	_start()
	_reactions.poke(&"belly")
	check(_life.is_playing(), "a gesture")
	check(_reactions.mood() == &"", "and no bad mood")


func test_every_spot_moves_its_own_part() -> void:
	var parts: Dictionary[StringName, Pose.Channel] = {
		&"head": Pose.Channel.EAR_LEFT_BACK, &"belly": Pose.Channel.BELLY_PRESS,
		&"left paw": Pose.Channel.ARM_LEFT_RAISE, &"right paw": Pose.Channel.ARM_RIGHT_RAISE,
		&"left foot": Pose.Channel.FOOT_LEFT_UP, &"right foot": Pose.Channel.FOOT_RIGHT_UP,
		&"tail": Pose.Channel.TAIL_LIFT,
	}
	for spot in parts:
		_start()
		_reactions.poke(spot)
		var pose := _pose_after(0.25)
		for other in parts:
			var is_moved := pose.values[parts[other]] > 0.4
			check(is_moved == (other == spot), "poked %s: moves %s is %s" % [spot, other, is_moved])


func test_annoyed_it_turns_away_with_its_eyes_shut_and_peeks_back() -> void:
	_start()
	for poke in 5:
		_reactions.poke(&"belly")
	var away := _pose_after(1.8).values
	check(away[Pose.Channel.HEAD_YAW] > 0.6 and away[Pose.Channel.BLINK_LEFT] > 0.9, "turned away, eyes shut")
	var peeking := _pose_after(1.1).values
	check(peeking[Pose.Channel.BLINK_LEFT] < 0.2 and peeking[Pose.Channel.BLINK_RIGHT] > 0.9, "peeks with one eye")


func _pose_after(seconds: float) -> Pose:
	var pose: Pose
	for frame in roundi(seconds / FRAME):
		_reactions.advance(FRAME, FAR, false)
		pose = _life.advance(FRAME)
	return pose


func test_too_many_pokes_make_it_grumpy_for_a_while() -> void:
	_start()
	for poke in 5:
		_reactions.poke(&"belly")
		_wait(0.2)
	check(_reactions.mood() == &"grumpy", "grumpy, got '%s'" % _reactions.mood())
	check(_life.is_playing(), "and shows it")
	_wait(5.0)
	check(_reactions.mood() == &"", "and over it")


func test_slow_pokes_do_not_annoy_it() -> void:
	_start()
	for poke in 12:
		_reactions.poke(&"belly")
		_wait(1.0)
	check(_reactions.mood() == &"", "still friendly")


func test_stroking_is_enjoyed_until_it_stops() -> void:
	for pixels_per_second: float in [80.0, 200.0, 1000.0]:
		_start()
		var seconds := 0.0
		while seconds < 4.0:
			var direction := 1.0 if fmod(seconds, 1.0) < 0.5 else -1.0
			_reactions.stroke(Vector2(direction * pixels_per_second * FRAME, 0.0))
			_wait(FRAME)
			seconds += FRAME
		check(_reactions.mood() == &"cozy", "enjoys %d pixels a second" % pixels_per_second)
		_wait(2.0)
		check(_reactions.mood() == &"", "until it stops")


func test_passing_over_it_is_no_stroke() -> void:
	_start()
	for direction: Vector2 in [Vector2(0.0, 30.0), Vector2(30.0, 0.0), Vector2(-25.0, 40.0)]:
		for motion in 25:
			_reactions.stroke(direction)
			_reactions.stroke(-direction.normalized())
			_wait(FRAME / 2.0)
			check(_reactions.mood() == &"", "one pass by %s is not enough" % direction)
		_wait(4.0)


func test_left_alone_it_falls_asleep_and_wakes_when_someone_returns() -> void:
	_start()
	_wait(1.0, FAR, true)
	check(_reactions.mood() == &"sleepy" and _life.is_playing(), "yawns first")
	_wait(15.0, FAR, true)
	check(_reactions.mood() == Mood.ASLEEP, "sleeps, got '%s'" % _reactions.mood())
	_wait(0.1)
	check(_reactions.mood() == &"" and _life.is_playing(), "wakes with a stretch")


func test_grumpy_it_does_not_play_along() -> void:
	_start()
	for poke in 5:
		_reactions.poke(&"belly")
	_life.play(Gesture.all[&"nod"])
	_wait(Gesture.all[&"nod"].duration + 0.1)
	_reactions.poke(&"belly")
	check(not _life.is_playing(), "no reply to a poke")


func test_a_greeting_does_not_interrupt() -> void:
	_start()
	_life.play(Gesture.all[&"stretch"])
	_wait(0.1, 100.0)
	_wait(Gesture.all[&"perk-up"].duration + 0.2, 100.0)
	check(_life.is_playing(), "the longer gesture is still playing")
