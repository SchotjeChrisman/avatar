class_name HyprlandAnswers
## Finds things in Hyprland's answers.

## In a window's "fullscreen" number; 1 only means maximized.
const COVERS_THE_SCREEN := 2


## Reads "1234, 567"; Desktop.UNKNOWN when it is anything else.
static func cursor_from(reply: String) -> Vector2:
	var parts := reply.split(",")
	if parts.size() != 2 or not parts[0].strip_edges().is_valid_int() or not parts[1].strip_edges().is_valid_int():
		return Desktop.UNKNOWN
	return Vector2(parts[0].to_int(), parts[1].to_int())


## The windows of "j/clients" or the screens of "j/monitors".
static func entries_of(reply: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var parser := JSON.new()
	if parser.parse(reply) != OK or parser.data is not Array:
		return entries
	var list: Array = parser.data
	for entry: Variant in list:
		if entry is Dictionary:
			var known: Dictionary = entry
			entries.append(known)
	return entries


static func window_of_process(windows: Array[Dictionary], process_id: int) -> Dictionary:
	for window in windows:
		if _number(window, "pid") == process_id:
			return window
	return {}


static func corner_of(window: Dictionary) -> Vector2:
	return _pair_of(window, "at")


static func _pair_of(window: Dictionary, key: String) -> Vector2:
	var pair: Variant = window.get(key)
	if pair is not Array:
		return Desktop.UNKNOWN
	var numbers: Array = pair
	if numbers.size() != 2 or numbers[0] is not float or numbers[1] is not float:
		return Desktop.UNKNOWN
	var x: float = numbers[0]
	var y: float = numbers[1]
	return Vector2(x, y)


## The part of the desktop a screen shows, in logical pixels.
static func area_of(screen: Dictionary) -> Rect2:
	var scale := _number(screen, "scale")
	if scale <= 0.0:
		return Rect2()
	var size := Vector2(_number(screen, "width"), _number(screen, "height")) / scale
	# An odd transform is a screen on its side.
	if int(_number(screen, "transform")) % 2 == 1:
		size = Vector2(size.y, size.x)
	return Rect2(Vector2(_number(screen, "x"), _number(screen, "y")), size)


## Whether another window covers the screen that this window is on.
static func is_covered(window: Dictionary, windows: Array[Dictionary], screens: Array[Dictionary]) -> bool:
	for screen in screens:
		if _number(screen, "id") != _number(window, "monitor"):
			continue
		for other in windows:
			if (other != window and int(_number(other, "fullscreen")) & COVERS_THE_SCREEN != 0
					and _workspace(other, "workspace") == _workspace(screen, "activeWorkspace")
					and _number(other, "monitor") == _number(screen, "id")):
				return true
	return false


## The visible window that keeps the screen on, as a video player does. Empty when
## there is none.
static func video_area(own_window: Dictionary, windows: Array[Dictionary], screens: Array[Dictionary]) -> Rect2:
	for window in windows:
		if window == own_window or window.get("inhibitingIdle") != true or not _is_on_screen(window, screens):
			continue
		var corner := corner_of(window)
		var size := _pair_of(window, "size")
		if corner.is_finite() and size.is_finite():
			return Rect2(corner, size)
	return Rect2()


static func _is_on_screen(window: Dictionary, screens: Array[Dictionary]) -> bool:
	for screen in screens:
		if _number(screen, "id") == _number(window, "monitor") and _workspace(screen, "activeWorkspace") == _workspace(window, "workspace"):
			return true
	return false


static func _workspace(entry: Dictionary, key: String) -> float:
	var workspace: Variant = entry.get(key)
	if workspace is not Dictionary:
		return NAN
	var known: Dictionary = workspace
	return _number(known, "id")


static func _number(entry: Dictionary, key: String) -> float:
	var value: Variant = entry.get(key)
	if value is not float:
		return 0.0
	var number: float = value
	return number
