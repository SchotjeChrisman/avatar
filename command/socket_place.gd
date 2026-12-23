class_name SocketPlace
## Where the app and the `avatar` command meet: a folder only this user can open.
## client/src/main.rs has the same path.

const FOLDER_NAME := "avatar"
const SOCKET_NAME := "avatar.sock"
const ONLY_THE_OWNER := (FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER
		| FileAccess.UNIX_EXECUTE_OWNER)
const ANYBODY_ELSE := (FileAccess.UNIX_READ_GROUP | FileAccess.UNIX_WRITE_GROUP
		| FileAccess.UNIX_EXECUTE_GROUP | FileAccess.UNIX_READ_OTHER
		| FileAccess.UNIX_WRITE_OTHER | FileAccess.UNIX_EXECUTE_OTHER)


## Empty when there is no private folder to use.
static func folder() -> String:
	if OS.get_name() == "macOS":
		return OS.get_environment("HOME").path_join("Library/Application Support").path_join(FOLDER_NAME)
	var runtime_folder := OS.get_environment("XDG_RUNTIME_DIR")
	return "" if runtime_folder.is_empty() else runtime_folder.path_join(FOLDER_NAME)


static func path() -> String:
	return folder().path_join(SOCKET_NAME)


## Creates the folder and closes it to others; false when that did not work.
static func prepare() -> bool:
	var place := folder()
	if place.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(place)
	FileAccess.set_unix_permissions(place, ONLY_THE_OWNER)
	return DirAccess.dir_exists_absolute(place) and FileAccess.get_unix_permissions(place) & ANYBODY_ELSE == 0
