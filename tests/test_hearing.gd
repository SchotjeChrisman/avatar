extends TestSuite

const FRAME := 1.0 / 60.0
const PROOF := "user://test_has_heard_sound"

var _random := RandomNumberGenerator.new()


## Lets a beat hear made-up drums for a while: a kick on every beat, a softer
## hit halfway, and noise. Returns how far it is off at the end, in beats.
func _play_drums(beat: Beat, beats_per_minute: float, seconds: float, noise: float) -> float:
	var length := 60.0 / beats_per_minute
	var time := 0.0
	var next_moment := 0.0
	while time < seconds:
		while next_moment <= time:
			var since_kick := fposmod(next_moment, length)
			var since_hat := fposmod(next_moment + length / 2.0, length)
			var bass := 0.3 * exp(-since_kick * 14.0) + noise * _random.randf()
			beat.hear(bass + 0.05 * exp(-since_hat * 40.0) + noise * _random.randf(), bass)
			next_moment += 0.01
		time += FRAME
		beat.advance(FRAME)
	return wrapf(beat.count - time / length, -0.5, 0.5)


func test_it_finds_the_beat_of_drums() -> void:
	_random.seed = 1
	for beats_per_minute: float in [70.0, 92.0, 100.0, 120.0, 128.0, 140.0]:
		var beat := Beat.new()
		var off := _play_drums(beat, beats_per_minute, 10.0, 0.02)
		check(absf(beat.length - 60.0 / beats_per_minute) < 0.012, "%d a minute: a beat of %.3f s" % [beats_per_minute, beat.length])
		check(beat.clearness > 0.5, "%d a minute: clear, %.2f" % [beats_per_minute, beat.clearness])
		check(absf(off) < 0.1, "%d a minute: %.2f beats off" % [beats_per_minute, off])


func test_a_fast_beat_is_counted_at_half_speed() -> void:
	var beat := Beat.new()
	_play_drums(beat, 174.0, 10.0, 0.02)
	check(absf(beat.length - 120.0 / 174.0) < 0.015, "a beat of %.3f s" % beat.length)


func test_it_follows_a_change_of_song() -> void:
	var beat := Beat.new()
	_play_drums(beat, 90.0, 10.0, 0.02)
	_play_drums(beat, 125.0, 12.0, 0.02)
	check(absf(beat.length - 60.0 / 125.0) < 0.012, "a beat of %.3f s" % beat.length)
	check(beat.clearness > 0.6, "clear, %.2f" % beat.clearness)


func test_a_change_of_song_never_makes_the_count_jump() -> void:
	var beat := Beat.new()
	for beats_per_minute: float in [90.0, 125.0, 70.0]:
		var next_moment := 0.0
		for frame in 600:
			var before := beat.count
			while next_moment <= frame * FRAME:
				var bass := 0.3 * exp(-fposmod(next_moment, 60.0 / beats_per_minute) * 14.0)
				beat.hear(bass, bass)
				next_moment += 0.01
			beat.advance(FRAME)
			var speed := (beat.count - before) / FRAME
			check(speed > 0.7 and speed < 3.2, "%.1f beats a second" % speed)


func test_noise_and_silence_have_no_beat() -> void:
	_random.seed = 2
	var beat := Beat.new()
	for moment in 1500:
		beat.hear(0.1 * _random.randf(), 0.05 * _random.randf())
	check(beat.clearness < 0.2, "noise: %.2f" % beat.clearness)
	beat = Beat.new()
	for moment in 1500:
		beat.hear(0.0, 0.0)
	check(beat.clearness == 0.0, "silence: %.2f" % beat.clearness)


## Syllables come fast and never at a steady pace.
func test_speech_has_hardly_a_beat() -> void:
	_random.seed = 3
	var beat := Beat.new()
	var total := 0.0
	var seconds_to_syllable := 0.0
	var loudness := 0.0
	for moment in 3000:
		seconds_to_syllable -= 0.01
		if seconds_to_syllable <= 0.0:
			seconds_to_syllable = _random.randf_range(0.12, 0.4) if _random.randf() < 0.85 else _random.randf_range(0.5, 1.2)
			loudness = _random.randf_range(0.05, 0.25)
		loudness *= 0.93
		beat.hear(loudness, 0.3 * loudness)
		total += beat.clearness
	check(total / 3000.0 < 0.3, "on average %.2f" % (total / 3000.0))


func test_the_groove_nods_and_lifts_its_foot_between_beats() -> void:
	var groove := Groove.new()
	for frame in 180:
		groove.advance(FRAME, true, 0.0, 1.0, 1.0)
	var on_beat := Pose.new()
	groove.add_to(on_beat)
	groove.advance(FRAME, true, 0.5, 1.0, 1.0)
	var between := Pose.new()
	groove.add_to(between)
	groove.advance(FRAME, true, 1.0, 1.0, 1.0)
	var next_beat := Pose.new()
	groove.add_to(next_beat)
	check(on_beat.values[Pose.Channel.HEAD_PITCH] < next_beat.values[Pose.Channel.HEAD_PITCH] - 0.1, "the head is down on every other beat")
	check(on_beat.values[Pose.Channel.FOOT_RIGHT_UP] < 0.01 and between.values[Pose.Channel.FOOT_RIGHT_UP] > 0.4, "the foot taps on it")


func test_music_without_a_beat_makes_it_sway_only_and_the_end_stops_it() -> void:
	var groove := Groove.new()
	var farthest := 0.0
	for frame in 600:
		groove.advance(FRAME, true, frame * FRAME, 0.0, 0.5)
		var pose := Pose.new()
		groove.add_to(pose)
		check(pose.values[Pose.Channel.FOOT_RIGHT_UP] == 0.0, "no tapping")
		farthest = maxf(farthest, absf(pose.values[Pose.Channel.HEAD_ROLL]))
	check(farthest > 0.06, "it sways by %.2f" % farthest)
	for frame in 120:
		groove.advance(FRAME, false, 0.0, 0.0, 0.0)
	check(not groove.is_going_on(), "and stops")


func _hearing(knows_who_plays: bool, may_play_sound: bool) -> Hearing:
	var hearing := Hearing.new()
	hearing.proof_path = PROOF
	hearing.desktop = PlainDesktop.new()
	hearing.desktop.knows_who_plays = knows_who_plays
	hearing.desktop.may_play_sound = may_play_sound
	hearing._is_listening = true
	return hearing


func _free(hearing: Hearing) -> void:
	hearing.desktop.free()
	hearing.free()


func test_a_beep_is_no_music_and_a_song_is() -> void:
	var hearing := _hearing(false, true)
	for moment in 40:
		hearing.hear(0.1, 0.1)
	check(not hearing.is_there_sound(), "a beep")
	for moment in 100:
		hearing.hear(0.1, 0.1)
	check(hearing.is_there_sound() and hearing.loudness > 0.3, "a song, loudness %.2f" % hearing.loudness)
	hearing._take_moments(Hearing.LONGEST_SILENCE + 0.1)
	check(not hearing.is_there_sound(), "over after a silence")
	_free(hearing)


## Lets time pass, and the starting and stopping it leads to.
func _pass(hearing: Hearing, seconds: float) -> void:
	for step in roundi(seconds / 0.1):
		hearing._process(0.1)
		if hearing._task >= 0:
			WorkerThreadPool.wait_for_task_completion(hearing._task)
			hearing._task = -1


func test_it_stays_a_moment_after_the_music_but_not_in_a_call() -> void:
	for is_in_call: bool in [false, true]:
		var hearing := _hearing(true, true)
		hearing._is_listening = false
		hearing.is_wanted = true
		_pass(hearing, 1.0)
		check(hearing._is_listening, "it listens")
		hearing.desktop.may_play_sound = false
		hearing.desktop.is_in_call = is_in_call
		_pass(hearing, 1.0)
		check(hearing._is_listening != is_in_call, "a second later, in a call: %s" % is_in_call)
		_pass(hearing, Hearing.SECONDS_TO_STAY)
		check(not hearing._is_listening, "then it stops")
		_free(hearing)


func test_it_starts_anew_when_nothing_comes_for_long() -> void:
	var hearing := _hearing(false, true)
	hearing.is_wanted = true
	_pass(hearing, Hearing.LONGEST_WAIT - 1.0)
	check(hearing._is_listening, "it waits")
	var has_stopped := false
	for step in 20:
		_pass(hearing, 0.1)
		has_stopped = has_stopped or not hearing._is_listening
	check(has_stopped and hearing._is_listening, "stopped and started again")
	DesktopWindow.stop_listening()
	_free(hearing)


func test_refused_on_a_mac_it_believes_the_players() -> void:
	for knows_who_plays: bool in [true, false]:
		var hearing := _hearing(knows_who_plays, true)
		for moment in 500:
			hearing.hear(0.0, 0.0)
		hearing._take_moments(Hearing.SECONDS_TO_SUSPECT_REFUSAL + 0.1)
		check(hearing.is_there_sound() == knows_who_plays, "knows who plays: %s" % knows_who_plays)
		hearing.desktop.may_play_sound = false
		check(not hearing.is_there_sound(), "nobody plays")
		_free(hearing)
	var silent := _hearing(true, true)
	silent.hear(0.1, 0.1)
	silent._take_moments(Hearing.SECONDS_TO_SUSPECT_REFUSAL + 0.1)
	check(not silent.is_there_sound(), "once it has heard something, silence is silence")
	_free(silent)
	var next_time := _hearing(true, true)
	next_time._ready()
	next_time._take_moments(Hearing.SECONDS_TO_SUSPECT_REFUSAL + 0.1)
	check(not next_time.is_there_sound(), "also the next time it starts")
	_free(next_time)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PROOF))
