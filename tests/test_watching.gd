extends TestSuite

const FRAME := 1.0 / 30.0
const FAR := 2000.0
const FIREFOX := [1, 0, 1, 160, 120, 1000, 760]
const MUSIC_APP := [1, 0, 0, 0, 0, 1100, 788]
const MEETING := [1, 1, 1, 0, 0, 900, 700]
const AWAKE_BROWSER := [0, 0, 1, 50, 50, 900, 700]


func _players(rows: Array) -> Array[PackedInt64Array]:
	var players: Array[PackedInt64Array] = []
	for row: Array in rows:
		players.append(PackedInt64Array(row))
	return players


func test_a_video_is_where_sound_keeps_the_screen_on() -> void:
	check(Players.video_area(_players([MUSIC_APP, FIREFOX])) == Rect2(160, 120, 1000, 760), "Firefox")
	check(Players.video_area(_players([FIREFOX]), Vector2(300, 1440)) == Rect2(460, 1560, 1000, 760), "with a monitor above the main screen")
	for nobody: Array in [[], [MUSIC_APP], [AWAKE_BROWSER], [MEETING], [[1, 0, 1, 0, 0, 0, 0]]]:
		check(not Players.video_area(_players(nobody)).has_area(), "no video in %s" % [nobody])


func test_a_meeting_is_no_music() -> void:
	check(Players.may_be_music_or_video(_players([MUSIC_APP])), "a music app")
	check(not Players.may_be_music_or_video(_players([MUSIC_APP, MEETING])), "not during a meeting")
	check(Players.is_in_call(_players([MUSIC_APP, MEETING])) and not Players.is_in_call(_players([MUSIC_APP, FIREFOX])), "a meeting is a call")
	check(not Players.may_be_music_or_video(_players([AWAKE_BROWSER])), "nothing plays")


func test_hyprland_tells_which_window_keeps_the_screen_on() -> void:
	var own := {"pid": 7.0, "at": [0.0, 0.0], "size": [500.0, 720.0], "monitor": 0.0, "workspace": {"id": 1.0}, "inhibitingIdle": true}
	var video := {"pid": 8.0, "at": [600.0, 40.0], "size": [800.0, 450.0], "monitor": 0.0, "workspace": {"id": 1.0}, "inhibitingIdle": true}
	var screens: Array[Dictionary] = [{"id": 0.0, "activeWorkspace": {"id": 1.0}}]
	check(HyprlandAnswers.video_area(own, [own, video], screens) == Rect2(600, 40, 800, 450), "the other window")
	check(not HyprlandAnswers.video_area(own, [own], screens).has_area(), "never its own")
	video["workspace"] = {"id": 2.0}
	check(not HyprlandAnswers.video_area(own, [own, video], screens).has_area(), "not on a hidden workspace")
	video["workspace"] = {"id": 1.0}
	video["inhibitingIdle"] = false
	check(not HyprlandAnswers.video_area(own, [own, video], screens).has_area(), "not when it lets the screen sleep")


func _seconds_until(watching: Watching, is_watching: bool, is_playing: bool) -> float:
	var seconds := 0.0
	while watching.is_watching() != is_watching and seconds < 20.0:
		watching.advance(FRAME, is_playing, FAR, INF)
		seconds += FRAME
	return seconds


func test_it_notices_a_video_and_lets_go_after_a_moment() -> void:
	var watching := Watching.new(1)
	watching.advance(Watching.SECONDS_TO_NOTICE - 0.5, true, FAR, INF)
	watching.advance(FRAME, false, FAR, INF)
	check(not watching.is_watching(), "a short clip is not worth it")
	var noticed := _seconds_until(watching, true, true)
	check(absf(noticed - Watching.SECONDS_TO_NOTICE) < 0.1, "noticed after %.1f s" % noticed)
	var let_go := _seconds_until(watching, false, false)
	check(absf(let_go - Watching.SECONDS_TO_LET_GO) < 0.1, "let go after %.1f s" % let_go)


func test_it_mostly_watches_and_now_and_then_looks_at_its_person() -> void:
	var watching := Watching.new(1)
	_seconds_until(watching, true, true)
	var counts: Dictionary[Watching.Target, int] = {Watching.Target.VIDEO: 0, Watching.Target.PERSON: 0, Watching.Target.CURSOR: 0}
	for frame in roundi(120.0 / FRAME):
		watching.advance(FRAME, true, FAR, 0.0)
		counts[watching.target] += 1
	var frames := 120.0 / FRAME
	check(counts[Watching.Target.VIDEO] / frames > 0.85, "watches: %s" % counts)
	check(counts[Watching.Target.PERSON] > 0 and counts[Watching.Target.CURSOR] == 0, "glances, and ignores a cursor far away")
	watching.advance(FRAME, true, 100.0, 0.0)
	check(watching.target == Watching.Target.CURSOR, "but not one that comes close")
	watching.advance(FRAME, true, 100.0, Watching.SECONDS_OF_INTEREST + 1.0)
	check(watching.target != Watching.Target.CURSOR, "until that lies still")


func test_absorbed_it_does_not_fidget() -> void:
	for is_absorbed: bool in [false, true]:
		var life := Life.new(1)
		life.is_absorbed = is_absorbed
		var has_fidgeted := false
		for frame in roundi(40.0 / FRAME):
			life.advance(FRAME)
			has_fidgeted = has_fidgeted or life._gesture != null
		check(has_fidgeted != is_absorbed, "absorbed: %s" % is_absorbed)
