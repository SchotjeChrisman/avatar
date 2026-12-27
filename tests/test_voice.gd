extends TestSuite

const SOUND := "user://test_voice.wav"
const RATE := 1000


## A second of silence and then a second that is loud.
func _write_sound() -> void:
	var sound := PackedByteArray()
	sound.resize(Recording.HEADER_SIZE + 2 * RATE * Recording.BYTES_PER_SAMPLE)
	for index in 4:
		sound[index] = "RIFF".unicode_at(index)
	sound.encode_u32(Recording.RATE_PLACE, RATE)
	for sample in range(RATE, 2 * RATE):
		sound.encode_s16(Recording.HEADER_SIZE + sample * Recording.BYTES_PER_SAMPLE, 16000)
	FileAccess.open(SOUND, FileAccess.WRITE).store_buffer(sound)


func test_it_knows_dutch_from_english() -> void:
	for text: String in [
		"The build is finished", "Done", "Deploy v2 to production?", "I am in the park", "42", "", "Build failed", "Tests passed",
		"Pull request 12 opened by Jan van den Berg", "Backup complete", "Coffee is ready", "Server restarted", "Meeting in ten minutes",
		"Merge conflict in main.gd", "Disk almost full", "Migration finished without errors", "Continue?", "Update available", "Warning: low battery",
	]:
		check(SpeechText.language_of(text) == "en", "English: %s" % text)
	for text: String in [
		"De app is klaar", "Klaar!", "Wil je de build in productie zetten?", "Het is gelukt, alle tests zijn groen", "Goedemorgen",
		"Tests mislukt.", "Build is mislukt", "Deployment succesvol afgerond.", "Backup voltooid zonder fouten", "Koffie is warm",
		"Vergadering over tien minuten", "Server opnieuw gestart", "Schijf bijna vol", "Doorgaan?", "Update beschikbaar", "Migratie uitgevoerd",
		"Let op: batterij bijna leeg", "Merge conflict opgelost", "Bestanden opgeslagen", "Release gepubliceerd", "Rebase nodig",
	]:
		check(SpeechText.language_of(text) == "nl", "Dutch: %s" % text)


func test_mute_lasts_until_the_next_time() -> void:
	var normal_path := Voice.muted_path
	Voice.muted_path = "user://test_is_muted"
	for is_wanted: bool in [true, false]:
		var voice := Voice.new()
		voice.is_muted = is_wanted
		voice.free()
		var next_time := Voice.new()
		check(next_time.is_muted == is_wanted, "muted: %s" % is_wanted)
		next_time.free()
	Voice.muted_path = normal_path


func test_a_text_is_read_in_whole_sentences() -> void:
	var text := "Good morning. The build has finished without any error at all. Shall I go on?\nThere is one more thing to look at."
	var parts := SpeechText.parts_of(text)
	check(parts == PackedStringArray([
		"Good morning. The build has finished without any error at all.", "Shall I go on?\nThere is one more thing to look at.",
	]), "got %s" % [parts])
	check(SpeechText.parts_of("Version 1.2.3 of example.com is out") == PackedStringArray(["Version 1.2.3 of example.com is out"]), "dots inside words")


func test_what_cannot_be_pronounced_is_left_out() -> void:
	for text: String in ["", "  ", "...", "🎉🎉🎉"]:
		check(SpeechText.parts_of(text).is_empty(), "nothing to say in '%s'" % text)


func test_a_long_sentence_is_cut_at_a_pause() -> void:
	var half := "word ".repeat(30).strip_edges()
	check(SpeechText.parts_of("%s, %s." % [half, half]) == PackedStringArray([half + ",", half + "."]), "after the comma")
	for text: String in ["word ".repeat(200), "x".repeat(1000)]:
		var parts := SpeechText.parts_of(text)
		check("".join(parts).replace(" ", "") == text.replace(" ", ""), "nothing is lost")
		for part in parts:
			check(part.length() <= SpeechText.LONGEST_PART, "%d letters" % part.length())


## The numbers come from Hugging Face's tokenizers library, which the makers of the voice use.
func test_letters_become_the_numbers_the_voice_knows() -> void:
	var letters := Letters.from_file("res://voice/tiger/letters.json")
	var expected: Dictionary[String, Array] = {
		"en Good morning, Chris.": [708, 283, 28, 207, 2, 26, 57, 27, 52, 7, 2, 279, 21, 31, 54, 9],
		"nl Eén update: “geüpload”!": [709, 281, 18, 764, 27, 2, 152, 17, 186, 7, 2, 256, 112, 34, 762, 29, 99, 68, 256, 3],
		"en It's 5% of a_b [laughter]…": [708, 285, 33, 4, 32, 2, 268, 259, 2, 58, 2, 14, 307, 15, 2, 25, 14, 34, 104, 44, 2, 7],
		"nl Haal even\nrustig  adem": [709, 284, 14, 56, 2, 18, 200, 2, 31, 163, 22, 20, 2, 68, 225, 9],
		"en Path /home/x-1.txt (ok)?!": [708, 292, 14, 40, 2, 10, 21, 129, 10, 37, 8, 264, 9, 33, 37, 33, 2, 5, 166, 6, 13, 3],
		"nl Één ÜBER-Ç": [709, 281, 764, 18, 764, 27, 2, 297, 762, 278, 281, 294, 8, 279, 766, 9],
		"en Version 1.2.3, isn't it": [708, 298, 173, 107, 2, 264, 9, 265, 9, 266, 7, 2, 54, 27, 4, 33, 2, 60, 9],
	}
	for text: String in expected:
		var language: String = text.left(2)
		check(letters.numbers_of(text.substr(3), language) == PackedInt32Array(expected[text]), "%s gives %s" % [text, letters.numbers_of(text.substr(3), language)])

	check(letters.numbers_of("a\u00a0b\u2003c", "en") == letters.numbers_of("a b c", "en"), "every kind of space")


func test_a_recording_opens_the_mouth() -> void:
	_write_sound()
	var recording := Recording.from_file(SOUND)
	check(recording.opening_at(0.5) == 0.0, "closed in silence")
	check(recording.opening_at(1.5) == 1.0, "wide open when loud")
	check(recording.opening_at(10.0) == 0.0, "closed after the end")
	DirAccess.remove_absolute(SOUND)
	check(Recording.from_file(SOUND) == null, "no file is no recording")


func test_a_text_is_never_an_option() -> void:
	var arguments := VoiceFiles.new().maker_arguments("--help", "en", "/tmp/a.wav")
	check(arguments[2] == "/tmp/a.wav", "the sound file")
	for index in range(3, arguments.size()):
		check(arguments[index].is_valid_int(), "only numbers, not %s" % arguments[index])


func test_the_mouth_follows_the_voice_and_closes_after_it() -> void:
	var life := Life.new(1)
	var widest := 0.0
	for frame in 30:
		life.speak(1.0)
		widest = maxf(widest, life.advance(1.0 / 60.0).values[Pose.Channel.MOUTH_OPEN])
	check(widest > 0.4, "open: %.2f" % widest)
	var last := 1.0
	for frame in 60:
		last = life.advance(1.0 / 60.0).values[Pose.Channel.MOUTH_OPEN]
	check(last < 0.05, "closed: %.2f" % last)


func test_a_message_stays_until_it_is_read() -> void:
	var queue := MessageQueue.new()
	var message := Message.new("Hello")
	message.seconds_to_show = 1.0
	queue.add(message)
	queue.advance(0.0, true, true, true)
	queue.advance(2.0, true, true, true)
	check(queue.current() == message, "still there while it is read")
	queue.advance(0.1, true, true, false)
	check(queue.current() == null, "gone afterwards")
