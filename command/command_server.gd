class_name CommandServer
extends Node
## Takes commands from the `avatar` program over a local socket that only this
## user can reach.

## Questions that wait for an answer are not counted: the message queue limits
## those, and they must not keep the person's own hide key out.
const MOST_TALKING := 800
## The part of the time that may go to messages, which have to be measured. The
## others wait for the next frame, so a flood of them stops neither the animation
## nor the hide key. On a slow computer, with long frames, more fit in one.
const SHARE_FOR_MESSAGES := 0.5
const FEWEST_SECONDS_FOR_MESSAGES := 0.03
const MOST_SECONDS_FOR_MESSAGES := 0.4
## Only a few connections fit in the system's queue, and the next ones enter as
## soon as those are taken. When many come at once it is worth waiting for them
## within a frame, or the person's hide key waits many frames for its turn.
const QUEUE_IS_LONG := 4
const LONGEST_WAIT_MICROSECONDS := 10_000
const PAUSE_MICROSECONDS := 500
## A busy avatar can refuse a connection for a moment, so one refusal does not
## prove that nobody listens.
const ATTEMPTS_TO_REACH_ANOTHER := 10
const MILLISECONDS_BETWEEN_ATTEMPTS := 100

var state: AvatarState

var _server := UDSServer.new()
var _connections: Array[ClientConnection] = []
var _stopwatch := Stopwatch.new()


## Whether another avatar of this user already answers.
static func is_already_running() -> bool:
	if not DirAccess.dir_exists_absolute(SocketPlace.folder()):
		return false
	if SocketPlace.SOCKET_NAME not in DirAccess.get_files_at(SocketPlace.folder()):
		return false
	for attempt in ATTEMPTS_TO_REACH_ANOTHER:
		if _can_connect():
			return true
		OS.delay_msec(MILLISECONDS_BETWEEN_ATTEMPTS)
	return false


static func _can_connect() -> bool:
	var peer := StreamPeerUDS.new()
	# After a crash nobody listens there, which is no error worth a message.
	Engine.print_error_messages = false
	var error := peer.connect_to_host(SocketPlace.path())
	Engine.print_error_messages = true
	if error != OK:
		return false
	peer.poll()
	return peer.get_status() == StreamPeerSocket.STATUS_CONNECTED


func start(shared_state: AvatarState) -> void:
	state = shared_state
	if not SocketPlace.prepare():
		push_error("no private folder for the avatar command, so it will not work: '%s'" % SocketPlace.folder())
		return
	# A crash leaves the old socket behind.
	DirAccess.remove_absolute(SocketPlace.path())
	var error := _server.listen(SocketPlace.path())
	if error != OK:
		push_error("the avatar command will not work: cannot listen at %s: %s" % [SocketPlace.path(), error_string(error)])
		return
	FileAccess.set_unix_permissions(SocketPlace.path(), FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)


func _process(_delta: float) -> void:
	var seconds := _stopwatch.lap()
	_take_connections()
	for connection in _connections:
		connection.advance(seconds, state)
	_run_commands(clampf(seconds * SHARE_FOR_MESSAGES, FEWEST_SECONDS_FOR_MESSAGES, MOST_SECONDS_FOR_MESSAGES))
	_connections.assign(_connections.filter(
			func(connection: ClientConnection) -> bool: return connection.stage != ClientConnection.Stage.CLOSED))
	_drop_the_slowest()


func _exit_tree() -> void:
	for connection in _connections:
		connection.close()
	if _server.is_listening():
		_server.stop()
		DirAccess.remove_absolute(SocketPlace.path())


func _take_connections() -> void:
	if not _server.is_listening():
		return
	var beginning := Time.get_ticks_usec()
	var taken := 0
	while Time.get_ticks_usec() - beginning < LONGEST_WAIT_MICROSECONDS:
		if _server.is_connection_available():
			_connections.append(ClientConnection.new(_server.take_connection()))
			taken += 1
		elif taken >= QUEUE_IS_LONG:
			OS.delay_usec(PAUSE_MICROSECONDS)
		else:
			return


func _run_commands(seconds_for_messages: float) -> void:
	var ready := _connections.filter(
			func(connection: ClientConnection) -> bool: return connection.stage == ClientConnection.Stage.READY)
	var messages: Array[ClientConnection] = []
	for connection: ClientConnection in ready:
		if connection.is_about_messages():
			messages.append(connection)
		else:
			connection.run(state)
	var beginning := Time.get_ticks_usec()
	for connection in messages:
		if Time.get_ticks_usec() - beginning > seconds_for_messages * 1e6:
			return
		connection.run(state)


func _drop_the_slowest() -> void:
	var talking := _connections.filter(
			func(connection: ClientConnection) -> bool: return connection.stage != ClientConnection.Stage.WAITING)
	for index in talking.size() - MOST_TALKING:
		var oldest: ClientConnection = talking[index]
		oldest.close()
