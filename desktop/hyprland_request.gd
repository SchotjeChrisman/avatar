class_name HyprlandRequest
extends RefCounted
## One question to Hyprland over its local socket. Wayland has no way to ask
## where the cursor or the window is, but Hyprland tells.

const LONGEST_WAIT_SECONDS := 1.0

## Hyprland's whole answer, empty while waiting and when it failed.
var reply := ""

var _socket := StreamPeerUDS.new()
var _command: String
var _is_sent := false
var _is_done := false
var _bytes := PackedByteArray()
var _give_up_at := Time.get_ticks_msec() + LONGEST_WAIT_SECONDS * 1000.0


func _init(command: String, socket_path := default_socket_path()) -> void:
	_command = command
	_is_done = _socket.connect_to_host(socket_path) != OK
	# Hyprland stops the whole desktop from the connection until the question.
	_ask()


## Empty when the desktop is not Hyprland.
static func default_socket_path() -> String:
	var instance := OS.get_environment("HYPRLAND_INSTANCE_SIGNATURE")
	if instance.is_empty():
		return ""
	return OS.get_environment("XDG_RUNTIME_DIR").path_join("hypr").path_join(instance).path_join(".socket.sock")


## Carries the conversation on without waiting; true once it is over.
func is_done() -> bool:
	if _is_done:
		return true
	_socket.poll()
	var status := _socket.get_status()
	if status == StreamPeerSocket.STATUS_CONNECTED:
		_ask()
		_read_available()
	elif status != StreamPeerSocket.STATUS_CONNECTING:
		# Hyprland closes the connection after its answer.
		_finish()
	if Time.get_ticks_msec() > _give_up_at:
		_finish()
	return _is_done


func _ask() -> void:
	if not _is_sent and _socket.get_status() == StreamPeerSocket.STATUS_CONNECTED:
		_is_sent = _socket.put_data(_command.to_utf8_buffer()) == OK


func _read_available() -> void:
	var count := _socket.get_available_bytes()
	if count <= 0:
		return
	var result := _socket.get_data(count)
	if result[0] == OK:
		var received: PackedByteArray = result[1]
		_bytes.append_array(received)


func _finish() -> void:
	_is_done = true
	reply = _bytes.get_string_from_utf8()
	_socket.disconnect_from_host()
