extends SceneTree
## Marks where the eyelids are, so their fur can shorten while the eyes close;
## under long fur nobody sees that they are closed. Needed once for a new model:
## dev/run.sh godot --headless --script res://dev/mark_eyelids.gd -- FUR_LENGTH_IN FUR_LENGTH_OUT
##
## The model's fur_length.png holds the same length in red, green and blue. Out
## comes the length in red, the model's left eyelid in green, its right in blue.

## Metres from the eye to the end of the eyelid.
const EYELID_ENDS := 0.045

var _marked: Image
var _pixels_marked := 0


func _initialize() -> void:
	var files := OS.get_cmdline_user_args()
	_marked = Image.load_from_file(files[0])
	_marked.convert(Image.FORMAT_RGB8)
	for y in _marked.get_height():
		for x in _marked.get_width():
			_marked.set_pixel(x, y, Color(_marked.get_pixel(x, y).r, 0.0, 0.0))
	var model: Node = (load("res://character/tiger/tiger.gltf") as PackedScene).instantiate()
	var body: MeshInstance3D = model.find_child("Tiger")
	for side: String in ["L", "R"]:
		var eye: MeshInstance3D = model.find_child("Eye?" + side)
		var eye_points := _points_by_cell(eye.mesh.surface_get_arrays(0))
		for surface in body.mesh.get_surface_count():
			_mark_surface(body.mesh.surface_get_arrays(surface), eye_points, 1 if side == "L" else 2)
	model.free()
	var error := _marked.save_png(files[1])
	print("pixels marked: ", _pixels_marked, ", saved: ", error_string(error))
	quit(0 if error == OK and _pixels_marked > 0 else 1)


func _points_by_cell(arrays: Array) -> Dictionary[Vector3i, PackedVector3Array]:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var by_cell: Dictionary[Vector3i, PackedVector3Array] = {}
	for point in points:
		var cell := _cell_of(point)
		if not by_cell.has(cell):
			by_cell[cell] = PackedVector3Array()
		by_cell[cell].append(point)
	return by_cell


func _mark_surface(arrays: Array, eye: Dictionary[Vector3i, PackedVector3Array], color_channel: int) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var places: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for first in range(0, corners.size(), 3):
		var a := corners[first]
		var b := corners[first + 1]
		var c := corners[first + 2]
		if _distance((points[a] + points[b] + points[c]) / 3.0, eye) < INF:
			_mark_triangle([points[a], points[b], points[c]], [places[a], places[b], places[c]], eye, color_channel)


func _mark_triangle(
		points: PackedVector3Array, places: PackedVector2Array,
		eye: Dictionary[Vector3i, PackedVector3Array], color_channel: int) -> void:
	var size := Vector2(_marked.get_size())
	var origin := places[0] * size
	var along_b := places[1] * size - origin
	var along_c := places[2] * size - origin
	var area := along_b.cross(along_c)
	if is_zero_approx(area):
		return
	# One pixel more on every side, so no seam is left between triangles.
	var box := Rect2(origin, Vector2.ZERO).expand(origin + along_b).expand(origin + along_c).grow(1.0)
	for y in range(floori(box.position.y), ceili(box.end.y)):
		for x in range(floori(box.position.x), ceili(box.end.x)):
			var offset := Vector2(x + 0.5, y + 0.5) - origin
			var share_b := offset.cross(along_c) / area
			var share_c := along_b.cross(offset) / area
			if minf(minf(share_b, share_c), 1.0 - share_b - share_c) < -0.1:
				continue
			var point := points[0] + (points[1] - points[0]) * share_b + (points[2] - points[0]) * share_c
			_mark_pixel(x, y, 1.0 - smoothstep(0.0, EYELID_ENDS, _distance(point, eye)), color_channel)


func _mark_pixel(x: int, y: int, amount: float, color_channel: int) -> void:
	var color := _marked.get_pixel(x, y)
	if amount > color[color_channel]:
		color[color_channel] = amount
		_marked.set_pixel(x, y, color)
		_pixels_marked += 1


## INF when no point of the eye is near.
func _distance(point: Vector3, eye: Dictionary[Vector3i, PackedVector3Array]) -> float:
	var nearest := INF
	var middle := _cell_of(point)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				var cell := middle + Vector3i(x, y, z)
				if not eye.has(cell):
					continue
				for eye_point in eye[cell]:
					nearest = minf(nearest, point.distance_squared_to(eye_point))
	return sqrt(nearest)


func _cell_of(point: Vector3) -> Vector3i:
	return Vector3i((point / EYELID_ENDS).floor())
