class_name Hearing
extends Node
## Listens to what the computer plays, only while there may be something to hear.
## Nothing of the sound is kept but how loud it was in the last seconds.

## Softer than this is silence.
const SOFTEST := 0.0015
const SECONDS_TO_NOTICE := 1.0
const LONGEST_SILENCE := 2.0
## Loud, normally mastered music.
const LOUD := 0.2
const LOUDNESS_FOLLOWS := 1.5
## Players often stay ready for a while, and starting takes a moment.
const SECONDS_TO_STAY := 10.0
## Then the sound system may have been restarted, so it starts listening anew.
const LONGEST_WAIT := 30.0
## Without permission macOS gives perfect silence.
const SECONDS_TO_SUSPECT_REFUSAL := 4.0

var desktop: Desktop
## Exists once anything was heard, so there is permission: from then on silence
## is silence, also from a player that stays ready without playing.
var proof_path := "user://has_heard_sound"
## Whether anyone is there to listen.
var is_wanted := false
var beat := Beat.new()
## From 0 to 1.
var loudness := 0.0

var _is_listening := false
var _task := -1
var _seconds_to_stay := 0.0
var _seconds_since_moment := 0.0
var _seconds_of_sound := 0.0
var _seconds_of_silence := INF
var _seconds_of_nothing := 0.0
var _has_heard_anything := false


func _ready() -> void:
	_has_heard_anything = FileAccess.file_exists(proof_path)


func _process(delta: float) -> void:
	if _is_busy():
		return
	_seconds_to_stay = SECONDS_TO_STAY if is_wanted and desktop.may_play_sound else _seconds_to_stay - delta
	var should_listen := is_wanted and _seconds_to_stay > 0.0 and not desktop.is_in_call
	if should_listen != _is_listening:
		_switch(should_listen)
		return
	if _is_listening:
		_take_moments(delta)
	beat.advance(delta)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	DesktopWindow.stop_listening()


## Whether something can be heard, for longer than a beep and not long ago.
func is_there_sound() -> bool:
	if not _is_listening:
		return false
	if _is_probably_refused():
		return desktop.may_play_sound
	return _seconds_of_sound >= SECONDS_TO_NOTICE


func _is_probably_refused() -> bool:
	return desktop.knows_who_plays and not _has_heard_anything and _seconds_of_nothing >= SECONDS_TO_SUSPECT_REFUSAL


## Takes a moment, and on macOS maybe a question to the person.
func _switch(should_listen: bool) -> void:
	_is_listening = should_listen
	_seconds_of_sound = 0.0
	_seconds_of_silence = INF
	_seconds_of_nothing = 0.0
	_seconds_since_moment = 0.0
	loudness = 0.0
	beat.forget()
	print_verbose("listening: ", should_listen)
	_task = WorkerThreadPool.add_task(DesktopWindow.start_listening if should_listen else DesktopWindow.stop_listening)


func _is_busy() -> bool:
	if _task < 0:
		return false
	if not WorkerThreadPool.is_task_completed(_task):
		return true
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	return false


func _take_moments(delta: float) -> void:
	_seconds_since_moment += delta
	_seconds_of_silence += delta
	_seconds_of_nothing += delta
	var moment := DesktopWindow.next_moment()
	while moment >= 0:
		_seconds_since_moment = 0.0
		hear((moment >> 32) / 1e6, (moment & 0xffffffff) / 1e6)
		moment = DesktopWindow.next_moment()
	if _seconds_of_silence > LONGEST_SILENCE and _seconds_of_sound > 0.0:
		_seconds_of_sound = 0.0
		beat.forget()
	if _seconds_since_moment > LONGEST_WAIT:
		_switch(false)


func _keep_proof() -> void:
	if FileAccess.open(proof_path, FileAccess.WRITE) == null:
		push_error("cannot remember that sound was heard: %s" % error_string(FileAccess.get_open_error()))


## The next hundredth of a second.
func hear(all: float, bass: float) -> void:
	const SECONDS := 1.0 / Beat.MOMENTS_PER_SECOND
	if all > 0.0 and not _has_heard_anything:
		_has_heard_anything = true
		_keep_proof()
	if all > SOFTEST:
		_seconds_of_silence = 0.0
		_seconds_of_sound += SECONDS
	loudness = lerpf(loudness, clampf(sqrt(all / LOUD), 0.0, 1.0), 1.0 - exp(-LOUDNESS_FOLLOWS * SECONDS))
	beat.hear(all, bass)
