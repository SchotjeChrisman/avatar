extends TestSuite

var _bubble: SpeechBubble


func _start() -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	if _bubble != null:
		_bubble.free()
	_bubble = SpeechBubble.new()
	root.add_child(_bubble)


func _question(text: String, options: PackedStringArray) -> Message:
	var message := Message.new(text)
	message.options = options
	return message


## Several of these only freeze with fonts for their script, such as Noto.
func test_texts_that_froze_the_app_can_be_measured() -> void:
	_start()
	for letters: String in [
		char(0x30D), char(0x344), char(0xFF9E), char(0xE33), char(0x102B), char(0xDDD), char(0x94D), char(0x902),
		char(0x9CD), char(0x732), "\u0DDD\u0344", "\u200D\u109D\u109B\u0344",
	]:
		var text := letters.repeat(ceili(float(Commands.LONGEST_TEXT) / letters.length())).left(Commands.LONGEST_TEXT)
		_bubble.has_room_for(Message.new(text))
		check(true, letters.c_escape())


func test_text_is_cut_into_short_pieces_at_good_places() -> void:
	var thai := "\u0E19\u0E49\u0E33\u0E17\u0E35\u0E48".repeat(41)
	for text: String in ["", "short", "word ".repeat(50), "W".repeat(250), thai, char(0x30D).repeat(250)]:
		var pieces := PaperText.pieces_of(text)
		check("".join(pieces) == text, "nothing is lost of %d characters" % text.length())
		for piece in pieces:
			check(piece.length() <= PaperText.LONGEST_PIECE, "a piece of %d characters" % piece.length())
	check(PaperText.pieces_of("word ".repeat(50))[0].ends_with("word "), "words stay whole")
	for piece in PaperText.pieces_of(thai):
		check(piece[0] == "\u0E19" or piece[0] == "\u0E17", "a Thai vowel stays with its letter")


## Without a font for them these are boxes, which never get smaller.
func test_real_languages_and_emoji_can_be_shown() -> void:
	_start()
	var family := "\U01F468\U01F3FD\u200D\U01F469\U01F3FD\u200D\U01F467\U01F3FD\u200D\U01F466\U01F3FD"
	var texts: Dictionary[String, String] = {
		"emoji": family.repeat(20),
		"Burmese": "\u1019\u103C\u1014\u103A\u1019\u102C\u1005\u102C".repeat(30),
		"Thai": "\u0E19\u0E49\u0E33\u0E17\u0E35\u0E48".repeat(38),
		"Khmer": "\u1780\u17BE\u178F\u17C4".repeat(62),
		"Tamil": "\u0B95\u0BCA\u0BA3\u0BCD\u0B9F\u0BC1 ".repeat(35),
		"Hindi": "\u0915\u094D\u0937\u0924\u094D\u0930\u093F\u092F ".repeat(27),
		"Vietnamese": "ti\u1EBFng Vi\u1EC7t ".repeat(20),
	}
	for language in texts:
		check(_bubble.has_room_for(Message.new(texts[language])), language)


func test_a_text_that_would_run_off_the_window_has_no_room() -> void:
	_start()
	check(_bubble.has_room_for(Message.new("Done")), "a word")
	check(_bubble.has_room_for(Message.new("W".repeat(Commands.LONGEST_TEXT))), "the longest and widest text")
	check(_bubble.has_room_for(Message.new("one\ntwo\nthree\nfour\nfive")), "five lines")
	check(not _bubble.has_room_for(Message.new("a\n".repeat(30) + "b")), "31 lines")
	var wide_options: PackedStringArray = ["A" + "W".repeat(23), "B" + "W".repeat(23), "C" + "W".repeat(23), "D" + "W".repeat(23)]
	check(_bubble.has_room_for(_question("one\ntwo\nthree", wide_options)), "three lines above four rows of options")
	check(not _bubble.has_room_for(_question("a\n".repeat(9) + "b", wide_options)), "ten lines above four rows of options")
	check(not _bubble.has_room_for(_question("Delete all?" + "\n".repeat(230) + ".", ["Yes", "No"])), "a question pushed out of sight")


func test_the_bubble_is_never_wider_than_the_tiger() -> void:
	_start()
	for letter: String in ["W", "\u6F22"]:
		_bubble.present(_question("Ok?", [letter.repeat(24), "No"]))
		check(_bubble.position.x >= SpeechBubble.TIGER_LEFT and _bubble.get_rect().end.x <= SpeechBubble.TIGER_RIGHT, "%s: %s" % [letter, _bubble.get_rect()])


func test_the_bubble_is_as_large_as_its_text() -> void:
	_start()
	_bubble.present(_question("Ok?", ["A", "B"]))
	check(_bubble.size.y < 110.0, "a short question is %d high" % _bubble.size.y)
	check(_bubble._options.size.y > 0.0 or _bubble._options.get_combined_minimum_size().y > 0.0, "its options have a row")
	_bubble.present(Message.new("W".repeat(Commands.LONGEST_TEXT)))
	check(_bubble.size.y <= SpeechBubble.LARGEST.y, "a long one is %d high" % _bubble.size.y)
	_bubble.present(Message.new("Ok"))
	check(_bubble.size.y < 80.0, "short again: %d high" % _bubble.size.y)
	_bubble.free()
	_bubble = null
