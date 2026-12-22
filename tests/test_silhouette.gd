extends TestSuite


func _frame_with(shapes: Array[Rect2i], color := Color.WHITE) -> Image:
	var frame := Image.create_empty(100, 80, false, Image.FORMAT_RGBA8)
	for shape in shapes:
		frame.fill_rect(shape, color)
	return frame


func test_outline_follows_the_visible_shape() -> void:
	var outline := Silhouette.outline_of(_frame_with([Rect2i(20, 10, 40, 30)]))
	check(Geometry2D.is_point_in_polygon(Vector2(40, 25), outline), "the middle is inside")
	check(not Geometry2D.is_point_in_polygon(Vector2(15, 25), outline), "left of the shape is outside")
	check(not Geometry2D.is_point_in_polygon(Vector2(40, 45), outline), "below the shape is outside")


func test_empty_frame_has_no_outline() -> void:
	check(Silhouette.outline_of(_frame_with([])).is_empty(), "no polygon")


func test_nearly_transparent_pixels_do_not_count() -> void:
	var haze := _frame_with([Rect2i(20, 10, 40, 30)], Color(1, 1, 1, 0.05))
	check(Silhouette.outline_of(haze).is_empty(), "no polygon")


func test_largest_shape_wins() -> void:
	var outline := Silhouette.outline_of(_frame_with([Rect2i(2, 2, 8, 8), Rect2i(40, 20, 40, 40)]))
	check(Geometry2D.is_point_in_polygon(Vector2(60, 40), outline), "the large shape is inside")
	check(not Geometry2D.is_point_in_polygon(Vector2(5, 5), outline), "the small shape is outside")


func test_a_shape_touching_the_frame_edge_is_kept() -> void:
	var outline := Silhouette.outline_of(_frame_with([Rect2i(0, 0, 100, 80)]))
	check(Silhouette.area_of(outline) > 7000.0, "covers nearly the whole frame")
