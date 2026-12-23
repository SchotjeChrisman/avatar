class_name LoginItem
## Starts the app when the person logs in, on macOS. A Wayland desktop has its
## own place for that, see README.md.

const NAME := "io.github.schotjechrisman.avatar"


static func is_supported() -> bool:
	return OS.get_name() == "macOS"


static func is_on() -> bool:
	return is_supported() and FileAccess.file_exists(_path())


static func set_on(is_wanted: bool) -> void:
	if not is_wanted:
		DirAccess.remove_absolute(_path())
		return
	DirAccess.make_dir_recursive_absolute(_path().get_base_dir())
	var file := FileAccess.open(_path(), FileAccess.WRITE)
	if file == null:
		push_error("cannot start at login: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(agent_for(OS.get_executable_path()))


## A launch agent, which macOS reads at login.
static func agent_for(program: String) -> String:
	return """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>%s</string>
	<key>ProgramArguments</key>
	<array>
		<string>%s</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>LimitLoadToSessionType</key>
	<string>Aqua</string>
</dict>
</plist>
""" % [NAME, program.xml_escape()]


static func _path() -> String:
	return OS.get_environment("HOME").path_join("Library/LaunchAgents").path_join(NAME + ".plist")
