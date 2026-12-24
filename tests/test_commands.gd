extends TestSuite

var _state: AvatarState


func _run(command_line: PackedStringArray) -> Reply:
	return Commands.new(_state).run(Arguments.new(command_line))


## Asks, puts the question on screen and returns it.
func _ask(command_line: PackedStringArray) -> Message:
	var commands := Commands.new(_state)
	var reply := commands.run(Arguments.new(command_line))
	check(reply == null, "the question waits")
	_state.messages.advance(0.0, _state.is_visible(), true)
	return commands.pending


func _start() -> void:
	_state = AvatarState.new()


func test_the_sender_can_tell_the_language() -> void:
	_start()
	check(_ask(["ask", "Merge?", "--option", "Ja", "--option", "Nee", "--lang", "nl"]).language == "nl", "Dutch")
	_start()
	check(_ask(["ask", "Merge?", "--option", "a", "--option", "b"]).language == "", "not told")


func test_wrong_command_lines_say_what_is_right_and_change_nothing() -> void:
	_start()
	var wrong: Dictionary[String, PackedStringArray] = {
		"Commands: say": [],
		"unknown command 'dance'": ["dance"],
		"Usage: avatar say": ["say"],
		"put a text in quotes": ["say", "hello", "world"],
		"has no option --loud": ["say", "hello", "--loud", "yes"],
		"goes last": ["say", "--loud is a word here", "--from", "Test"],
		"options go before --": ["say", "--", "--loud", "--from", "Test"],
		"--mood needs a value": ["say", "hello", "--mood"],
		"--from was given twice": ["say", "hello", "--from", "a", "--from", "b"],
		"unknown mood 'odd'. Moods: calm": ["say", "hello", "--mood", "odd"],
		"unknown language 'fr'. Languages: en, nl": ["say", "a", "--lang", "fr"],
		"251 characters long, at most 250": ["say", "x".repeat(251)],
		"the text is empty": ["say", "  "],
		"the text has control characters": ["say", "a" + char(27) + "[31m"],
		"--from has control characters or line breaks": ["say", "a", "--from", "b\nc"],
		"takes a time from 1s to 1h, such as 10s or 2m, not '0s'": ["say", "a", "--for", "0s"],
		"not '2h'": ["say", "a", "--for", "2h"],
		"not '-5s'": ["say", "a", "--for", "-5s"],
		"not '10'": ["say", "a", "--for", "10"],
		"not 's'": ["say", "a", "--for", "s"],
		"needs 2 to 4 times --option, got 1": ["ask", "a", "--option", "b"],
		"got 5": ["ask", "a", "--option=b", "--option=c", "--option=d", "--option=e", "--option=f"],
		"'b' was given twice": ["ask", "a", "--option", "b", "--option", "b"],
		"--option is 25 characters": ["ask", "a", "--option", "b", "--option", "x".repeat(25)],
		"unknown gesture 'fly'. Gestures: wave": ["play", "fly"],
		"give X and Y": ["look", "5"],
		"'nan' is no whole number": ["look", "nan", "5"],
		"'999999' is no whole number": ["look", "1", "999999"],
		"--json takes no value": ["status", "--json=yes"],
	}
	for expected in wrong:
		var reply := _run(wrong[expected])
		check(reply.code == Reply.Code.WRONG_USAGE and expected in reply.text, "%s: got %d '%s'" % [wrong[expected], reply.code, reply.text])
	check(_state.messages.size() == 0 and _state.mood == Mood.CALM and not _state.is_hidden(), "nothing changed")


func test_a_text_may_look_like_an_option() -> void:
	_start()
	check(_run(["say", "--from", "Builder", "--", "--mood"]).code == Reply.Code.DONE, "after --")
	_state.messages.advance(0.0, true, true)
	check(_state.messages.current().text == "--mood", "the text is kept")
	check(_run(["say", "-5 degrees"]).code == Reply.Code.DONE, "one dash needs nothing")


func test_messages_come_one_at_a_time_in_order() -> void:
	_start()
	for text: String in ["first", "second"]:
		_run(["say", text, "--for", "5s"])
	_state.messages.advance(0.0, true, true)
	check(_state.messages.current().text == "first", "the first one")
	_state.messages.advance(4.9, true, true)
	check(_state.messages.current().text == "first", "still")
	_state.messages.advance(0.2, true, true)
	check(_state.messages.current().text == "second", "then the second one")
	_state.messages.advance(5.1, true, true)
	check(_state.messages.current() == null, "then nothing")


func test_a_message_waits_for_somebody_to_be_there() -> void:
	_start()
	_run(["say", "hello", "--for", "5s"])
	_state.messages.advance(0.0, true, false)
	_state.messages.advance(600.0, true, false)
	check(_state.messages.current() != null, "still there after ten minutes alone")


func test_messages_wait_while_hidden_or_behind_a_fullscreen_app() -> void:
	_start()
	_state.is_fullscreen_app_in_front = true
	var reply := _run(["say", "hello", "--for", "5s"])
	check(reply.code == Reply.Code.DONE and "fullscreen" in reply.text, "says why: %s" % reply.text)
	_state.messages.advance(60.0, _state.is_visible(), true)
	check(_state.messages.current() == null and _state.messages.size() == 1, "waits")
	_state.is_fullscreen_app_in_front = false
	_state.messages.advance(0.1, _state.is_visible(), true)
	check(_state.messages.current() != null, "and appears afterwards")


func test_the_queue_has_an_end() -> void:
	_start()
	for index in MessageQueue.MOST_WAITING:
		check(_run(["say", "hello"]).code == Reply.Code.DONE, "message %d" % index)
	check(_run(["say", "one more"]).code == Reply.Code.REFUSED, "the next one is refused")
	check(_run(["ask", "one more", "--option", "a", "--option", "b"]).code == Reply.Code.REFUSED, "a question too")


func test_a_click_answers_exactly_that_question() -> void:
	_start()
	var first := _ask(["ask", "first?", "--option", "Yes", "--option", "No \"way\""])
	var second := _ask(["ask", "second?", "--option", "Yes", "--option", "No"])
	_state.messages.choose(second, 0)
	check(not second.is_over(), "a question that is not on screen cannot be answered")
	_state.messages.choose(first, 1)
	var reply := Commands.answer_of(first)
	check(reply.code == Reply.Code.DONE and reply.text == "No \"way\"", "the option as it was given")
	check(not second.is_over(), "the other one still waits")


func test_a_question_ends_without_an_answer_in_other_ways() -> void:
	_start()
	var ignored := _ask(["ask", "ignored?", "--option", "a", "--option", "b", "--timeout", "3s"])
	_state.messages.advance(3.1, true, true)
	check(Commands.answer_of(ignored).code == Reply.Code.TIMED_OUT, "time runs out")
	_state.messages.choose(ignored, 0)
	check(Commands.answer_of(ignored).code == Reply.Code.TIMED_OUT, "a late click changes nothing")
	var hidden := _ask(["ask", "hidden?", "--option", "a", "--option", "b", "--timeout", "3s"])
	_state.toggle_by_person()
	_state.messages.advance(3.1, _state.is_visible(), true)
	check(Commands.answer_of(hidden).code == Reply.Code.TIMED_OUT, "also while hidden")
	_state.toggle_by_person()
	var dismissed := _ask(["ask", "dismissed?", "--option", "a", "--option", "b"])
	_state.messages.dismiss(dismissed)
	check(Commands.answer_of(dismissed).code == Reply.Code.DISMISSED, "dismissed")


func test_clear_takes_away_only_what_was_meant() -> void:
	_start()
	_run(["say", "one", "--from", "A"])
	_run(["say", "two", "--from", "B"])
	check(str(_run(["clear", "--from", "A"]).data["cleared"]) == "1", "one of A")
	check(_state.messages.size() == 1, "B's is kept")
	_run(["clear"])
	check(_state.messages.size() == 0, "all")


func test_the_persons_hide_key_wins() -> void:
	_start()
	_run(["toggle"])
	for command_line: PackedStringArray in [["show"], ["hide"], ["show"], ["say", "x"], ["mood", "happy"], ["clear"], ["show"], ["look", "--cursor"], ["play", "wave"], ["status"]]:
		_run(command_line)
		check(_state.is_hidden(), "still hidden after %s" % command_line)
	check(_run(["show"]).code == Reply.Code.REFUSED, "show is refused")
	_run(["toggle"])
	check(not _state.is_hidden(), "until the person wants it back")
	_run(["hide"])
	check(_run(["show"]).code == Reply.Code.DONE and not _state.is_hidden(), "a program can undo a program")


func test_answers_are_json_when_asked() -> void:
	_start()
	var error := Arguments.new(["dance", "--json"])
	check(error.has("json") and not error.error.is_empty(), "also for a wrong command")
	var bytes := _run(["dance", "--json"]).to_bytes(true).get_string_from_utf8()
	check(bytes.begins_with("2 out\n") and bytes.count("\n") == 2, "one line: %s" % bytes)
	var answer: Dictionary = JSON.parse_string(bytes.get_slice("\n", 1))
	check(str(answer["ok"]) == "false" and str(answer["code"]) == "2.0" and "dance" in str(answer["error"]), "with what went wrong")
	var listed: Dictionary = JSON.parse_string(_run(["list"]).to_bytes(true).get_string_from_utf8().get_slice("\n", 1))
	check("wave" in str(listed["gestures"]) and "calm" in str(listed["moods"]), "the list has everything")


func test_only_real_utf8_becomes_text() -> void:
	for text: String in ["", "plain", "é 漢 🐯", char(0x10FFFF)]:
		var decoded := Utf8.decoded(text.to_utf8_buffer())
		check(decoded != null and decoded.text == text, "'%s' survives" % text)
	for bytes: Array in [[0x80], [0xC3], [0xC0, 0x80], [0xE0, 0x80, 0x80], [0xED, 0xA0, 0x80], [0xF5, 0x80, 0x80, 0x80], [0xF4, 0x90, 0x80, 0x80], [0xFF], [0x61, 0xE2, 0x82]]:
		check(Utf8.decoded(PackedByteArray(bytes)) == null, "%s is refused" % [bytes])
