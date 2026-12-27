extends TestSuite

const SOCKET_PATH := "/tmp/avatar-test-hyprland.sock"


## Plays Hyprland: answers one request and closes the connection.
func _ask_stand_in(command: String, answer: String) -> Array[String]:
	DirAccess.remove_absolute(SOCKET_PATH)
	var server := UDSServer.new()
	check(server.listen(SOCKET_PATH) == OK, "the stand-in listens")
	var request := HyprlandRequest.new(command, SOCKET_PATH)
	var connection: StreamPeerUDS = null
	var heard := ""
	var give_up_at := Time.get_ticks_msec() + 3000
	while not request.is_done() and Time.get_ticks_msec() < give_up_at:
		if connection == null:
			connection = server.take_connection()
			continue
		connection.poll()
		if heard.is_empty() and connection.get_available_bytes() > 0:
			heard = connection.get_utf8_string(connection.get_available_bytes())
			connection.put_data(answer.to_utf8_buffer())
			connection.disconnect_from_host()
	server.stop()
	DirAccess.remove_absolute(SOCKET_PATH)
	return [heard, request.reply]


func test_a_question_gets_hyprlands_whole_answer() -> void:
	var long_answer := "x".repeat(50000)
	check(_ask_stand_in("cursorpos", "1234, 567") == ["cursorpos", "1234, 567"], "a short answer")
	var heard_and_reply := _ask_stand_in("j/clients", long_answer)
	check(heard_and_reply[1].length() == 50000, "a long answer, got %d" % heard_and_reply[1].length())


## The whole desktop stands still between the connection and the question.
func test_hyprland_never_waits_for_the_question() -> void:
	DirAccess.remove_absolute(SOCKET_PATH)
	var server := UDSServer.new()
	check(server.listen(SOCKET_PATH) == OK, "the stand-in listens")
	var _request := HyprlandRequest.new("cursorpos", SOCKET_PATH)
	var connection := server.take_connection()
	check(connection != null and connection.get_available_bytes() == "cursorpos".length(), "it is there with the connection")
	server.stop()
	DirAccess.remove_absolute(SOCKET_PATH)


func test_a_missing_hyprland_gives_an_empty_answer() -> void:
	var request := HyprlandRequest.new("cursorpos", "/tmp/avatar-test-nobody.sock")
	var give_up_at := Time.get_ticks_msec() + 3000
	while not request.is_done() and Time.get_ticks_msec() < give_up_at:
		pass
	check(request.is_done() and request.reply.is_empty(), "done, with nothing")


func test_the_cursor_is_read_from_the_answer() -> void:
	check(HyprlandAnswers.cursor_from("1234, 567") == Vector2(1234, 567), "a place")
	check(HyprlandAnswers.cursor_from("-20, 7") == Vector2(-20, 7), "on a screen to the left")
	for nonsense: String in ["", "unknown request", "1", "1,2,3", "a, b"]:
		check(HyprlandAnswers.cursor_from(nonsense) == Vector2.INF, "'%s' is no place" % nonsense)


func test_the_gaze_points_at_the_cursor() -> void:
	var eyes := Vector2(200, 160)
	var gaze := Attention.gaze_towards(Vector2(900, -300), eyes, 0.0)
	check(gaze.x > 0.5 and gaze.y > 0.3, "right and up, got %s" % gaze)
	check(Attention.gaze_towards(Vector2(900, 0), eyes, 60.0) == Vector2.ZERO, "loses interest")
	check(Attention.gaze_towards(Vector2.INF, eyes, 0.0) == Vector2.ZERO, "unknown cursor")
