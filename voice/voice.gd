class_name Voice
extends Node
## Reads texts aloud. One program makes the sound of a sentence and another
## plays it, so the voice takes no memory while there is nothing to say.

const FOLDER := "user://speech"
## The one of the ten voices that sounds like a calm, warm storyteller.
const SPEAKER := 6
## Playing it lower makes it slower too, which this makes up for in part.
const SPEED := 0.96
## More steps sound better and take longer.
const STEPS := 8
## Then something is wrong, and it is better to stay silent.
const LONGEST_MAKING_SECONDS := 60.0
## Starting to play and playing the last bit take a moment.
const SECONDS_TO_PLAY_LONGER := 5.0

var is_muted := FileAccess.file_exists(muted_path):
	set(value):
		if value == is_muted:
			return
		is_muted = value
		_remember_muted()
		if value:
			stop()
## Exists while the person wants silence.
static var muted_path := "user://is_muted"

var _files := VoiceFiles.new()
var _parts: PackedStringArray = []
var _language := "en"
var _made_count := 0
var _maker: Dictionary = {}
var _making_path := ""
var _seconds_making := 0.0
var _ready_to_play: Array[Recording] = []
var _player: Dictionary = {}
var _playing: Recording
var _seconds_playing := 0.0


## Only for the one avatar that runs: it clears what a crash left behind.
func start() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))


func _exit_tree() -> void:
	stop()


func read(text: String, language: String) -> void:
	stop()
	if is_muted or not _files.are_there():
		return
	_language = language if language else SpeechText.language_of(text)
	_parts = SpeechText.parts_of(text)


func stop() -> void:
	for process: Dictionary in [_maker, _player]:
		if _is_running(process):
			OS.kill(_pid_of(process))
	if not _maker.is_empty():
		DirAccess.remove_absolute(_making_path)
	if is_audible():
		_ready_to_play.append(_playing)
	for recording in _ready_to_play:
		DirAccess.remove_absolute(recording.path)
	_parts.clear()
	_ready_to_play.clear()
	_maker = {}
	_player = {}
	_playing = null


## From the first text it gets until the last sound of it.
func is_reading() -> bool:
	return not _parts.is_empty() or not _maker.is_empty() or not _ready_to_play.is_empty() or is_audible()


func is_audible() -> bool:
	return _playing != null


## How far the mouth is open right now, from 0 to 1.
func opening() -> float:
	return _playing.opening_at(_seconds_playing) if is_audible() else 0.0


func _process(delta: float) -> void:
	_seconds_playing += delta
	_seconds_making += delta
	if not _maker.is_empty():
		_wait_for_maker()
	elif not _parts.is_empty():
		_make_next_part()
	if is_audible() and not _is_running(_player):
		_finish_playing()
	elif is_audible() and _seconds_playing > _playing.seconds() + SECONDS_TO_PLAY_LONGER:
		_give_up("%s does not get to the end" % VoiceFiles.player())
	if not is_audible() and not _ready_to_play.is_empty():
		var next: Recording = _ready_to_play.pop_front()
		_play(next)


func _make_next_part() -> void:
	_made_count += 1
	_making_path = ProjectSettings.globalize_path(FOLDER.path_join("%d.wav" % _made_count))
	_seconds_making = 0.0
	# The pipes keep the text out of the log.
	_maker = OS.execute_with_pipe(_files.maker(), _files.maker_arguments(_parts[0], _language, _making_path), false)
	_parts.remove_at(0)
	if _maker.is_empty():
		_give_up("cannot start the voice")


func _wait_for_maker() -> void:
	if _is_running(_maker):
		if _seconds_making > LONGEST_MAKING_SECONDS:
			_give_up("the voice takes too long")
		return
	var recording := Recording.lowered(_making_path)
	if recording == null:
		var errors: FileAccess = _maker["stderr"]
		_give_up("the voice made no sound, exit code %d: %s" % [OS.get_process_exit_code(_pid_of(_maker)), errors.get_as_text().right(300)])
		return
	_maker = {}
	print_verbose("made a sentence in %.1f s, language %s" % [_seconds_making, _language])
	_ready_to_play.append(recording)


func _play(recording: Recording) -> void:
	_player = OS.execute_with_pipe(VoiceFiles.player(), [recording.path], false)
	if _player.is_empty():
		_give_up("cannot play sound with %s" % VoiceFiles.player())
		return
	_playing = recording
	_seconds_playing = 0.0
	print_verbose("reading aloud")


func _finish_playing() -> void:
	var exit_code := OS.get_process_exit_code(_pid_of(_player))
	if exit_code != 0:
		push_warning("%s ended with %d" % [VoiceFiles.player(), exit_code])
	DirAccess.remove_absolute(_playing.path)
	_playing = null
	_player = {}
	if not is_reading():
		print_verbose("read to the end")


func _give_up(why: String) -> void:
	push_warning(why)
	stop()


func _remember_muted() -> void:
	if not is_muted:
		DirAccess.remove_absolute(muted_path)
	elif FileAccess.open(muted_path, FileAccess.WRITE) == null:
		push_error("cannot remember to be silent: %s" % error_string(FileAccess.get_open_error()))


static func _is_running(process: Dictionary) -> bool:
	return not process.is_empty() and OS.is_process_running(_pid_of(process))


static func _pid_of(process: Dictionary) -> int:
	return process["pid"]
