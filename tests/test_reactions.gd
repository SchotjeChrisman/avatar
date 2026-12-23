extends TestSuite

const FRAME := 1.0 / 30.0
const FAR := 2000.0

var _life: Life
var _reactions: Reactions


func _start() -> void:
	_life = Life.new(1)
	_reactions = Reactions.new(_life, 1)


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


func test_a_click_gets_a_reply() -> void:
	_start()
	_reactions.click()
	check(_life.is_playing(), "a gesture")
	check(_reactions.mood() == &"", "and no bad mood")


func test_too_many_clicks_make_it_grumpy_for_a_while() -> void:
	_start()
	for click in 5:
		_reactions.click()
		_wait(0.2)
	check(_reactions.mood() == &"grumpy", "grumpy, got '%s'" % _reactions.mood())
	_wait(5.0)
	check(_reactions.mood() == &"", "and over it")


func test_slow_clicks_do_not_annoy_it() -> void:
	_start()
	for click in 12:
		_reactions.click()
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
	for click in 5:
		_reactions.click()
	_wait(2.0)
	_reactions.click()
	check(not _life.is_playing(), "no reply to a click")


func test_a_greeting_does_not_interrupt() -> void:
	_start()
	_life.play(Gesture.all[&"stretch"])
	_wait(0.1, 100.0)
	_wait(Gesture.all[&"perk-up"].duration + 0.2, 100.0)
	check(_life.is_playing(), "the longer gesture is still playing")
