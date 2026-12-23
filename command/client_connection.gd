class_name ClientConnection
extends RefCounted
## One run of the `avatar` command, from its arguments to its answer.
##
## The request is the length of the rest in bytes and a line break, then every
## argument followed by a zero byte. The answer is what Reply.to_bytes makes. For
## a question a line "waiting SECONDS" comes first.

const LARGEST_REQUEST := 4096
const LONGEST_LENGTH_LINE := 6
const SECONDS_TO_TALK := 5.0

## READY has a whole command that was not carried out yet, WAITING a question on
## the person's answer.
enum Stage { READING, READY, WAITING, WRITING, CLOSED }

var stage := Stage.READING

var _peer: StreamPeerUDS
var _received := PackedByteArray()
var _to_send := PackedByteArray()
var _seconds_talking := 0.0
var _arguments: Arguments
var _question: Message


func _init(peer: StreamPeerUDS) -> void:
	_peer = peer


## Carries on as far as possible without waiting.
func advance(delta: float, state: AvatarState) -> void:
	_peer.poll()
	if _peer.get_status() != StreamPeerSocket.STATUS_CONNECTED:
		_withdraw(state)
		return
	if stage == Stage.READING:
		_read()
	if stage == Stage.WAITING and _question.is_over():
		_answer(Commands.answer_of(_question))
	_write()
	if stage in [Stage.READY, Stage.WAITING]:
		return
	_seconds_talking += delta
	if _seconds_talking > SECONDS_TO_TALK:
		close()


func is_about_messages() -> bool:
	return Commands.is_about_messages(_arguments)


## Carries out the command it has READY.
func run(state: AvatarState) -> void:
	var commands := Commands.new(state)
	var reply := commands.run(_arguments)
	if commands.pending == null:
		_answer(reply)
	else:
		_question = commands.pending
		stage = Stage.WAITING
		_to_send.append_array(("waiting %d\n" % ceili(_question.seconds_to_answer)).to_ascii_buffer())
	_write()


func close() -> void:
	stage = Stage.CLOSED
	_peer.disconnect_from_host()


## Whoever asked has gone, so nobody needs the answer any more.
func _withdraw(state: AvatarState) -> void:
	if _question != null:
		state.messages.dismiss(_question)
	close()


func _read() -> void:
	var count := mini(_peer.get_available_bytes(), LARGEST_REQUEST + LONGEST_LENGTH_LINE)
	if count > 0:
		var result := _peer.get_data(count)
		var bytes: PackedByteArray = result[1]
		_received.append_array(bytes)
	var line_end := _received.find("\n".unicode_at(0))
	if line_end < 0:
		if _received.size() > LONGEST_LENGTH_LINE:
			_refuse("the request does not start with its length")
		return
	var length_line := _received.slice(0, line_end).get_string_from_ascii()
	if line_end > LONGEST_LENGTH_LINE or not length_line.is_valid_int() or length_line.to_int() < 0:
		_refuse("the request does not start with its length")
	elif length_line.to_int() > LARGEST_REQUEST:
		_refuse("the request is larger than %d bytes" % LARGEST_REQUEST)
	elif _received.size() - line_end - 1 >= length_line.to_int():
		_understand(_received.slice(line_end + 1, line_end + 1 + length_line.to_int()))


func _understand(request: PackedByteArray) -> void:
	var command_line: PackedStringArray = []
	var start := 0
	while start < request.size():
		var end := request.find(0, start)
		if end < 0:
			_refuse("the last argument has no end")
			return
		var argument := Utf8.decoded(request.slice(start, end))
		if argument == null:
			_refuse("an argument is not valid UTF-8 text")
			return
		command_line.append(argument.text)
		start = end + 1
	_arguments = Arguments.new(command_line)
	stage = Stage.READY


func _refuse(what: String) -> void:
	_answer(Reply.new(Reply.Code.WRONG_USAGE, what))


func _answer(reply: Reply) -> void:
	_seconds_talking = 0.0
	var answers_in_json := _arguments != null and _arguments.has(Arguments.JSON_FLAG)
	_to_send.append_array(reply.to_bytes(answers_in_json))
	stage = Stage.WRITING


func _write() -> void:
	if not _to_send.is_empty():
		var result := _peer.put_partial_data(_to_send)
		var sent: int = result[1]
		_to_send = _to_send.slice(sent)
	if stage == Stage.WRITING and _to_send.is_empty():
		close()
