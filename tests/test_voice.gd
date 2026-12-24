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


func test_a_recording_is_lowered_and_opens_the_mouth() -> void:
	_write_sound()
	var recording := Recording.lowered(SOUND)
	check(FileAccess.get_file_as_bytes(SOUND).decode_u32(Recording.RATE_PLACE) == roundi(RATE * Recording.LOWER), "it plays slower")
	check(recording.opening_at(0.5) == 0.0, "closed in silence")
	check(recording.opening_at(1.5) == 1.0, "wide open when loud")
	check(recording.opening_at(10.0) == 0.0, "closed after the end")
	DirAccess.remove_absolute(SOUND)
	check(Recording.lowered(SOUND) == null, "no file is no recording")


func test_a_text_is_never_an_option() -> void:
	var arguments := VoiceFiles.new().maker_arguments("--output-filename=x", "en", "/tmp/a.wav")
	check(arguments[-2] == "--" and arguments[-1] == "--output-filename=x", "it comes after the end of the options")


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
