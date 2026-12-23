extends Node3D
## Draws the character at chosen moments, faster than real time, and lays the
## pictures side by side: one sheet with all moods, one strip per gesture. Exits
## with 1 when a pose does not fit in the window.

const FRAME := 1.0 / 60.0
const PICTURE := Vector2i(250, 360)
const COLUMNS := 6
const SECONDS_TO_SETTLE := 3.0
const BACKGROUND := Color("d9dde2")
const FOLDER := "res://build/film/"

var _clipped: PackedStringArray = []

@onready var _tiger: PlaceholderTiger = $Main/Tiger


func _ready() -> void:
	$Main.set_process(false)
	await _film_moods()
	for gesture in Gesture.all:
		await _film_gesture(gesture)
	if _clipped.is_empty():
		print("ok    every pose fits in the window")
	else:
		printerr("FAIL  cut off at the edge of the window: ", ", ".join(_clipped))
	get_tree().quit(0 if _clipped.is_empty() else 1)


func _film_moods() -> void:
	var pictures: Array[Image] = []
	for mood in Mood.all:
		var life := Life.new(1)
		life.mood = mood
		pictures.append(await _picture_after(life, SECONDS_TO_SETTLE, mood))
	_save(pictures, "moods")
	print("moods, in reading order: ", ", ".join(Mood.all.keys()))


func _film_gesture(gesture: StringName) -> void:
	var life := Life.new(1)
	var pictures: Array[Image] = [await _picture_after(life, SECONDS_TO_SETTLE, gesture)]
	life.play(Gesture.all[gesture])
	for picture in COLUMNS * 2 - 1:
		pictures.append(await _picture_after(life, Gesture.all[gesture].duration / (COLUMNS * 2 - 2), gesture))
	_save(pictures, gesture)


func _picture_after(life: Life, seconds: float, what: StringName) -> Image:
	for frame in roundi(seconds / FRAME):
		_tiger.apply(life.advance(FRAME))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture := get_window().get_texture().get_image()
	if _touches_edge(picture) and what not in _clipped:
		_clipped.append(what)
	picture.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_LANCZOS)
	return picture


func _touches_edge(picture: Image) -> bool:
	var size := picture.get_size()
	for strip: Rect2i in [
		Rect2i(0, 0, size.x, 1), Rect2i(0, size.y - 1, size.x, 1),
		Rect2i(0, 0, 1, size.y), Rect2i(size.x - 1, 0, 1, size.y),
	]:
		if not picture.get_region(strip).is_invisible():
			return true
	return false


func _save(pictures: Array[Image], sheet_name: String) -> void:
	var rows := ceili(pictures.size() / float(COLUMNS))
	var sheet := Image.create_empty(PICTURE.x * COLUMNS, PICTURE.y * rows, false, pictures[0].get_format())
	sheet.fill(BACKGROUND)
	for index in pictures.size():
		var column := index % COLUMNS
		var row := floori(index / float(COLUMNS))
		sheet.blend_rect(pictures[index], Rect2i(Vector2i.ZERO, PICTURE), Vector2i(column, row) * PICTURE)
	var error := sheet.save_png(FOLDER + sheet_name + ".png")
	if error != OK:
		push_error("cannot save %s: %s" % [sheet_name, error_string(error)])
