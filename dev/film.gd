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

@onready var _tiger: PlushTiger = $Main/Tiger


func _ready() -> void:
	$Main.set_process(false)
	var wanted := OS.get_cmdline_user_args()
	if wanted.is_empty() or "moods" in wanted:
		await _film_moods()
	if wanted.is_empty() or "sleep" in wanted:
		await _film_sleep()
	if wanted.is_empty() or "prance" in wanted:
		await _film_prance()
	if wanted.is_empty() or "music" in wanted:
		await _film_music()
	for gesture in Gesture.all:
		if wanted.is_empty() or gesture in wanted:
			await _film_gesture(gesture, Gesture.all[gesture])
	for spot in Gesture.when_poked:
		if wanted.is_empty() or "pokes" in wanted or spot in wanted:
			await _film_gesture(spot, Gesture.when_poked[spot])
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


## The first row falls asleep, the second wakes up.
func _film_sleep() -> void:
	var life := Life.new(1)
	var pictures: Array[Image] = [await _picture_after(life, SECONDS_TO_SETTLE, &"sleep")]
	for mood: StringName in [Mood.ASLEEP, Mood.CALM]:
		life.mood = mood
		for picture in COLUMNS - 1:
			pictures.append(await _picture_after(life, 0.3, &"sleep"))
		pictures.append(await _picture_after(life, SECONDS_TO_SETTLE, &"sleep"))
	pictures.pop_back()
	_save(pictures, "sleep")


## The way out and back in, with the window going along: the tiger stays in the
## middle of the picture.
func _film_prance() -> void:
	const WAY_OUT := 2.6
	const PICTURE_SECONDS := 0.2
	var life := Life.new(1)
	var prance := Prance.new()
	prance.skip(true)
	var pictures: Array[Image] = []
	for should_be_here: bool in [false, true]:
		for picture in COLUMNS * (3 if not should_be_here else 4):
			for frame in roundi(PICTURE_SECONDS / FRAME):
				prance.advance(FRAME, should_be_here, WAY_OUT)
				var pose := life.advance(FRAME)
				prance.add_to(pose)
				_tiger.apply(pose)
			pictures.append(await _picture(&"prance"))
	_save(pictures, "prance")


## Two beats, from one to the next but one.
func _film_music() -> void:
	const BEAT_SECONDS := 0.5
	var life := Life.new(1)
	life.is_absorbed = true
	var pictures: Array[Image] = []
	var frames_per_picture := roundi(2.0 * BEAT_SECONDS / FRAME / (COLUMNS * 2))
	var frames := roundi(4.0 / FRAME)
	for frame in frames + frames_per_picture * COLUMNS * 2:
		life.groove.advance(FRAME, true, frame * FRAME / BEAT_SECONDS, 1.0, 0.8)
		_tiger.apply(life.advance(FRAME))
		if frame >= frames and (frame - frames) % frames_per_picture == 0:
			pictures.append(await _picture(&"music"))
	_save(pictures, "music")


func _film_gesture(gesture_name: StringName, gesture: Gesture) -> void:
	var life := Life.new(1)
	var pictures: Array[Image] = [await _picture_after(life, SECONDS_TO_SETTLE, gesture_name)]
	life.play(gesture)
	for picture in COLUMNS * 2 - 1:
		pictures.append(await _picture_after(life, gesture.duration / (COLUMNS * 2 - 2), gesture_name))
	_save(pictures, gesture_name)


func _picture_after(life: Life, seconds: float, what: StringName) -> Image:
	for frame in roundi(seconds / FRAME):
		_tiger.apply(life.advance(FRAME))
	return await _picture(what)


func _picture(what: StringName) -> Image:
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
