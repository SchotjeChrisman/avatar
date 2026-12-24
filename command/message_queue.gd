class_name MessageQueue
extends RefCounted
## Shows messages one at a time, in the order they arrived.

const MOST_WAITING := 20

var _messages: Array[Message] = []
var _is_front_on_screen := false


## False when too many are waiting already.
func add(message: Message) -> bool:
	if is_full():
		return false
	_messages.append(message)
	return true


func is_full() -> bool:
	return _messages.size() >= MOST_WAITING


func size() -> int:
	return _messages.size()


## The message on screen, or null.
func current() -> Message:
	return _messages[0] if _is_front_on_screen else null


## can_show is false while nothing may appear, is_watched while nobody is there.
## A message that is still being read aloud stays until the end.
func advance(delta: float, can_show: bool, is_watched: bool, is_being_read := false) -> void:
	for message in _messages:
		message.seconds_to_answer -= delta
		if message.seconds_to_answer <= 0.0:
			message.outcome = Message.Outcome.TIMED_OUT
	if _is_front_on_screen and can_show and is_watched and not _messages.is_empty():
		_messages[0].seconds_to_show -= delta
		if _messages[0].seconds_to_show <= 0.0 and not is_being_read and not _messages[0].is_over():
			_messages[0].outcome = Message.Outcome.SHOWN
	_drop_finished()
	_is_front_on_screen = can_show and not _messages.is_empty()
	if _is_front_on_screen:
		_messages[0].was_on_screen = true


## The person picked an answer. Ignored unless that very question is on screen.
func choose(message: Message, index: int) -> void:
	if message != current() or index < 0 or index >= message.options.size():
		return
	message.choice = index
	message.outcome = Message.Outcome.CHOSEN
	_drop_finished()


func dismiss(message: Message) -> void:
	if not message.is_over():
		message.outcome = Message.Outcome.DISMISSED
	_drop_finished()


## Takes away every message, or only those of one sender. Returns how many.
func clear(sender := Message.NOBODY) -> int:
	var before := _messages.size()
	for message in _messages:
		if sender == Message.NOBODY or message.sender == sender:
			message.outcome = Message.Outcome.DISMISSED
	_drop_finished()
	return before - _messages.size()


func _drop_finished() -> void:
	var front: Message = null if _messages.is_empty() else _messages[0]
	_messages.assign(_messages.filter(func(message: Message) -> bool: return not message.is_over()))
	if _messages.is_empty() or _messages[0] != front:
		_is_front_on_screen = false
