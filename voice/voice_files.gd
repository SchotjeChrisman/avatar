class_name VoiceFiles
## Where the voice is and how its programs are used, see fetch.sh
## and speaker/.

const PROGRAM := "speak"
const THREADS := 3

var _folder := _find_folder()
var _tiger_folder := _folder.path_join("tiger") if OS.has_feature("template") else ProjectSettings.globalize_path("res://voice/tiger")
var _letters := Letters.from_file(_tiger_folder.path_join("letters.json"))
var _platform := "macos" if OS.get_name() == "macOS" else "linux"


## False in a project where nobody ran fetch.sh and speaker/build.sh.
func are_there() -> bool:
	return FileAccess.file_exists(maker()) and DirAccess.dir_exists_absolute(_folder.path_join("chatterbox")) and _letters != null


func maker() -> String:
	return _folder.path_join(_platform).path_join(PROGRAM)


func maker_arguments(text: String, language: String, sound_path: String) -> PackedStringArray:
	var arguments: PackedStringArray = [_folder.path_join("chatterbox"), _tiger_folder.path_join("tiger.voice"), sound_path, str(THREADS)]
	for number in _letters.numbers_of(text, language):
		arguments.append(str(number))
	return arguments


static func player() -> String:
	return "/usr/bin/afplay" if OS.get_name() == "macOS" else "pw-play"


static func _find_folder() -> String:
	if not OS.has_feature("template"):
		return ProjectSettings.globalize_path("res://voice/bin")
	var beside_the_app := OS.get_executable_path().get_base_dir()
	return beside_the_app.path_join("../Resources/voice").simplify_path() if OS.get_name() == "macOS" else beside_the_app.path_join("voice")
