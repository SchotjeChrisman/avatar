class_name VoiceFiles
## Where the voice is and how its programs are used, see fetch.sh.

const PROGRAM := "sherpa-onnx-offline-tts"
const THREADS := 2

var _folder := _find_folder()
var _platform := "macos" if OS.get_name() == "macOS" else "linux"


## False in a project where nobody ran fetch.sh.
func are_there() -> bool:
	return FileAccess.file_exists(maker()) and DirAccess.dir_exists_absolute(_folder.path_join("model"))


func maker() -> String:
	return _folder.path_join(_platform).path_join(PROGRAM)


func maker_arguments(text: String, language: String, sound_path: String) -> PackedStringArray:
	var model := _folder.path_join("model")
	return [
		"--supertonic-duration-predictor=" + model.path_join("duration_predictor.int8.onnx"),
		"--supertonic-text-encoder=" + model.path_join("text_encoder.int8.onnx"),
		"--supertonic-vector-estimator=" + model.path_join("vector_estimator.int8.onnx"),
		"--supertonic-vocoder=" + model.path_join("vocoder.int8.onnx"),
		"--supertonic-tts-json=" + model.path_join("tts.json"),
		"--supertonic-unicode-indexer=" + model.path_join("unicode_indexer.bin"),
		"--supertonic-voice-style=" + model.path_join("voice.bin"),
		"--sid=%d" % Voice.SPEAKER,
		"--speed=%.2f" % Voice.SPEED,
		"--num-steps=%d" % Voice.STEPS,
		"--num-threads=%d" % THREADS,
		"--lang=" + language,
		"--output-filename=" + sound_path,
		# A text that starts with a dash is not an option.
		"--",
		text,
	]


static func player() -> String:
	return "/usr/bin/afplay" if OS.get_name() == "macOS" else "pw-play"


static func _find_folder() -> String:
	if not OS.has_feature("template"):
		return ProjectSettings.globalize_path("res://voice/bin")
	var beside_the_app := OS.get_executable_path().get_base_dir()
	return beside_the_app.path_join("../Resources/voice").simplify_path() if OS.get_name() == "macOS" else beside_the_app.path_join("voice")
