extends TestSuite


func _frame_with(shapes: Array[Rect2i], size := Vector2i(100, 80)) -> Image:
	var frame := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for shape in shapes:
		frame.fill_rect(shape, Color.WHITE)
	return frame


func _covers(rectangles: PackedInt32Array, point: Vector2i) -> bool:
	for index in range(0, rectangles.size(), 4):
		var rectangle := Rect2i(rectangles[index], rectangles[index + 1], rectangles[index + 2], rectangles[index + 3])
		if rectangle.has_point(point):
			return true
	return false


func test_rows_cover_only_the_visible_shape() -> void:
	var rows := ClickRows.of(_frame_with([Rect2i(20, 12, 40, 32)]), 1.0)
	check(rows.size() == 8 * 4, "one rectangle per 4-pixel row, got %d numbers" % rows.size())
	check(_covers(rows, Vector2i(40, 25)), "the middle is covered")
	check(not _covers(rows, Vector2i(10, 25)), "left of the shape is free")
	check(not _covers(rows, Vector2i(40, 60)), "below the shape is free")


func test_a_gap_between_two_shapes_stays_free() -> void:
	var rows := ClickRows.of(_frame_with([Rect2i(0, 0, 20, 80), Rect2i(60, 0, 40, 80)]), 1.0)
	check(_covers(rows, Vector2i(8, 40)) and _covers(rows, Vector2i(99, 40)), "both shapes are covered")
	check(not _covers(rows, Vector2i(40, 40)), "the gap is free")


func test_rows_are_in_logical_pixels() -> void:
	var rows := ClickRows.of(_frame_with([Rect2i(30, 30, 60, 60)], Vector2i(150, 120)), 1.5)
	check(_covers(rows, Vector2i(40, 40)), "the middle of the shape at logical size")
	check(not _covers(rows, Vector2i(70, 40)), "its physical position is free")


func test_an_empty_frame_has_no_rows() -> void:
	check(ClickRows.of(_frame_with([]), 1.0).is_empty(), "nothing to click")
