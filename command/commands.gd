class_name Commands
extends RefCounted
## Checks what a command line means and carries it out on the avatar's state.

const LONGEST_TEXT := 250
const LONGEST_OPTION := 24
const LONGEST_NAME := 30
## Of what somebody typed, in an error.
const LONGEST_QUOTE := 40
const FEWEST_OPTIONS := 2
const MOST_OPTIONS := 4
const SHORTEST_SECONDS := 1.0
const LONGEST_SECONDS := 3600.0
const DEFAULT_ANSWER_SECONDS := 300.0
const DOES_NOT_FIT := "the text does not fit in the bubble; use fewer lines, a shorter text or shorter options"
const FARTHEST_PLACE := 100000

## Set when the command is a question that still waits for its answer.
var pending: Message

var _state: AvatarState
var _error := ""


func _init(state: AvatarState) -> void:
	_state = state


## Whether it changes the queue of messages. Those are carried out in the order
## they came, and measuring a message takes time, so the others go first.
static func is_about_messages(arguments: Arguments) -> bool:
	return arguments.command in ["say", "ask", "clear"]


## The answer, or null while pending has to be waited for.
func run(arguments: Arguments) -> Reply:
	if not arguments.error.is_empty():
		return _wrong(arguments.error)
	match arguments.command:
		"say": return _say(arguments)
		"ask": return _ask(arguments)
		"mood": return _set_mood(arguments)
		"play": return _play(arguments)
		"look": return _look(arguments)
		"clear": return _clear(arguments)
		"show": return _show()
		"hide": return _hide()
		"toggle": return _toggle()
		"status": return _status()
		"list": return _list()
	return _wrong("unknown command '%s'" % arguments.command)


## The answer to a question that is over.
static func answer_of(message: Message) -> Reply:
	match message.outcome:
		Message.Outcome.CHOSEN:
			var choice := message.options[message.choice]
			return Reply.new(Reply.Code.DONE, choice, {"choice": choice, "index": message.choice})
		Message.Outcome.TIMED_OUT:
			var what := "nobody answered in time" if message.was_on_screen else "the time was over before the question could be shown"
			return Reply.new(Reply.Code.TIMED_OUT, what, {"was_shown": message.was_on_screen})
	return Reply.new(Reply.Code.DISMISSED, "the question was dismissed without an answer")


func _say(arguments: Arguments) -> Reply:
	var message := _message_from(arguments)
	message.seconds_to_show = _reading_seconds(message.text)
	if arguments.has("for"):
		message.seconds_to_show = _duration(arguments, "for")
	if not _error.is_empty():
		return _wrong(_error)
	# Before measuring, which takes far longer than anything else here.
	if _state.messages.is_full():
		return _queue_is_full()
	if not _state.fits_in_bubble.call(message):
		return _wrong(DOES_NOT_FIT)
	var before_it := _state.messages.size()
	_state.messages.add(message)
	var data: Dictionary[String, Variant] = {"messages_before_it": before_it, "waits_because": _waits_because()}
	if not _state.is_visible():
		return Reply.new(Reply.Code.DONE, "waiting: %s" % _waits_because(), data)
	return Reply.new(Reply.Code.DONE, "waiting behind %d other(s)" % before_it if before_it else "shown", data)


func _ask(arguments: Arguments) -> Reply:
	var message := _message_from(arguments)
	message.options = _options(arguments)
	message.seconds_to_answer = DEFAULT_ANSWER_SECONDS
	if arguments.has("timeout"):
		message.seconds_to_answer = _duration(arguments, "timeout")
	if not _error.is_empty():
		return _wrong(_error)
	# Before measuring, which takes far longer than anything else here.
	if _state.messages.is_full():
		return _queue_is_full()
	if not _state.fits_in_bubble.call(message):
		return _wrong(DOES_NOT_FIT)
	_state.messages.add(message)
	pending = message
	return null


func _set_mood(arguments: Arguments) -> Reply:
	var mood := _known_mood(arguments.words[0]) if arguments.words else Mood.CALM
	if not _error.is_empty():
		return _wrong(_error)
	_state.mood = mood
	return Reply.new(Reply.Code.DONE, mood, {"mood": mood})


func _play(arguments: Arguments) -> Reply:
	var gesture := StringName(arguments.words[0])
	if not Gesture.all.has(gesture):
		return _wrong("unknown gesture '%s'. Gestures: %s" % [_shortened(gesture), ", ".join(Gesture.all.keys())])
	if not _state.is_visible():
		return Reply.new(Reply.Code.REFUSED, "not played: %s" % _waits_because())
	_state.gesture_requested.emit(gesture)
	return Reply.new(Reply.Code.DONE, "playing %s" % gesture, {"gesture": gesture})


func _look(arguments: Arguments) -> Reply:
	if arguments.has("cursor") and arguments.words.is_empty():
		_state.look_target = Vector2.INF
		return Reply.new(Reply.Code.DONE, "following the cursor")
	if arguments.has("cursor") or arguments.words.size() != 2:
		return _wrong("give X and Y, or --cursor. Usage: %s" % Arguments.known["look"].how)
	for word in arguments.words:
		if not word.is_valid_int() or word.length() > 7 or absi(word.to_int()) > FARTHEST_PLACE:
			return _wrong("'%s' is no whole number of pixels between -%d and %d" % [_shortened(word), FARTHEST_PLACE, FARTHEST_PLACE])
	if not _state.knows_window_place:
		return Reply.new(Reply.Code.REFUSED, "this desktop does not tell where the avatar is, so it cannot look at a place")
	_state.look_target = Vector2(arguments.words[0].to_int(), arguments.words[1].to_int())
	return Reply.new(Reply.Code.DONE, "looking at %d, %d" % [_state.look_target.x, _state.look_target.y])


func _clear(arguments: Arguments) -> Reply:
	var sender := _name(arguments)
	if not _error.is_empty():
		return _wrong(_error)
	var count := _state.messages.clear(sender)
	return Reply.new(Reply.Code.DONE, "%d message(s) cleared" % count, {"cleared": count})


func _show() -> Reply:
	if _state.hidden_by == AvatarState.HiddenBy.PERSON:
		return Reply.new(Reply.Code.REFUSED, "the person hid the avatar, and only they can bring it back")
	_state.hidden_by = AvatarState.HiddenBy.NOBODY
	return Reply.new(Reply.Code.DONE, "visible")


func _hide() -> Reply:
	if not _state.is_hidden():
		_state.hidden_by = AvatarState.HiddenBy.COMMAND
	return Reply.new(Reply.Code.DONE, "hidden")


func _toggle() -> Reply:
	_state.toggle_by_person()
	return Reply.new(Reply.Code.DONE, "hidden" if _state.is_hidden() else "visible")


func _status() -> Reply:
	var message := _state.messages.current()
	var doing := "nothing special"
	if _state.is_hidden():
		doing = "hidden"
	elif message != null:
		doing = "asking" if message.is_question() else "talking"
	elif _state.is_asleep:
		doing = "sleeping"
	var hidden_by: Variant = null
	if _state.is_hidden():
		hidden_by = "person" if _state.hidden_by == AvatarState.HiddenBy.PERSON else "command"
	var waiting := _state.messages.size() - (1 if message != null else 0)
	var text := "%s, mood %s, %d message(s) waiting" % [doing, _state.mood, waiting]
	if hidden_by != null:
		text += ", hidden by a %s" % hidden_by
	return Reply.new(Reply.Code.DONE, text, {
		"doing": doing, "mood": _state.mood, "waiting": waiting, "hidden_by": hidden_by,
		"waits_because": _waits_because(),
	})


func _list() -> Reply:
	var moods: Dictionary[String, String] = {}
	for mood in Mood.all:
		moods[mood] = Mood.all[mood].description
	var gestures: Dictionary[String, String] = {}
	for gesture in Gesture.all:
		gestures[gesture] = Gesture.all[gesture].description
	var lines: PackedStringArray = ["Moods, for: avatar mood MOOD, and --mood MOOD"]
	for mood in moods:
		lines.append("  %-12s %s" % [mood, moods[mood]])
	lines.append("Gestures, for: avatar play GESTURE")
	for gesture in gestures:
		lines.append("  %-12s %s" % [gesture, gestures[gesture]])
	return Reply.new(Reply.Code.DONE, "\n".join(lines), {"moods": moods, "gestures": gestures})


func _message_from(arguments: Arguments) -> Message:
	var message := Message.new(_readable(arguments.words[0], LONGEST_TEXT, "the text"))
	message.sender = _name(arguments)
	if arguments.has("mood"):
		message.mood = _known_mood(arguments.value_of("mood"))
	if arguments.has("lang"):
		message.language = _known_language(arguments.value_of("lang"))
	return message


func _known_language(word: String) -> String:
	if word not in SpeechText.LANGUAGES:
		_error = "unknown language '%s'. Languages: %s" % [_shortened(word), ", ".join(SpeechText.LANGUAGES)]
	return word


func _name(arguments: Arguments) -> String:
	if not arguments.has("from"):
		return Message.NOBODY
	return _readable(arguments.value_of("from"), LONGEST_NAME, "--from", false)


func _options(arguments: Arguments) -> PackedStringArray:
	var options: PackedStringArray = []
	for value: String in arguments.options.get("option", PackedStringArray()):
		var option := _readable(value, LONGEST_OPTION, "--option", false)
		if option in options:
			_error = "the option '%s' was given twice" % option
		options.append(option)
	if options.size() < FEWEST_OPTIONS or options.size() > MOST_OPTIONS:
		_error = "a question needs %d to %d times --option, got %d" % [FEWEST_OPTIONS, MOST_OPTIONS, options.size()]
	return options


func _known_mood(word: String) -> StringName:
	if not Mood.all.has(StringName(word)):
		_error = "unknown mood '%s'. Moods: %s" % [_shortened(word), ", ".join(Mood.all.keys())]
	return StringName(word)


## Text that is safe to show. An answer must come back exactly as it was given,
## so what cannot be shown is an error and not silently changed.
func _readable(text: String, longest: int, what: String, may_have_lines := true) -> String:
	if text.length() > longest:
		_error = "%s is %d characters long, at most %d fit" % [what, text.length(), longest]
	elif text.strip_edges().is_empty():
		_error = "%s is empty" % what
	elif PlainText.has_unprintable(text, may_have_lines):
		_error = "%s has control characters%s" % [what, "" if may_have_lines else " or line breaks"]
	return text


func _duration(arguments: Arguments, option: String) -> float:
	var text := arguments.value_of(option)
	var number := text.left(-1)
	var unit: float = {"s": 1.0, "m": 60.0, "h": 3600.0}.get(text.right(1), 0.0)
	var seconds := number.to_float() * unit if number.is_valid_int() and number.length() <= 4 else 0.0
	if seconds < SHORTEST_SECONDS or seconds > LONGEST_SECONDS:
		_error = "--%s takes a time from 1s to 1h, such as 10s or 2m, not '%s'" % [option, _shortened(text)]
	return seconds


func _reading_seconds(text: String) -> float:
	return clampf(2.5 + text.length() * 0.06, 4.0, 20.0)


## Why messages do not appear now, or null when they do.
func _waits_because() -> Variant:
	if _state.hidden_by == AvatarState.HiddenBy.PERSON:
		return "the person hid the avatar"
	if _state.is_hidden():
		return "the avatar is hidden, see: avatar show"
	if _state.is_fullscreen_app_in_front:
		return "a fullscreen app is in front"
	return null


func _queue_is_full() -> Reply:
	return Reply.new(Reply.Code.REFUSED, "%d messages are waiting already" % MessageQueue.MOST_WAITING)


func _wrong(what: String) -> Reply:
	return Reply.new(Reply.Code.WRONG_USAGE, what)


static func _shortened(text: String) -> String:
	# Cut first: looking at every character of a long text takes milliseconds.
	var shown := PlainText.without_unprintable(text.left(LONGEST_QUOTE))
	return shown if text.length() <= LONGEST_QUOTE else shown + "..."
