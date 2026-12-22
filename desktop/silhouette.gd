class_name Silhouette
## Turns a drawn frame into the outline of what is visible in it.

const VISIBLE_ALPHA := 0.1
const OUTLINE_TOLERANCE_PIXELS := 2.0


## The outline of the largest visible shape, in image pixels. Empty when
## nothing is visible.
static func outline_of(frame: Image) -> PackedVector2Array:
	var visible_pixels := BitMap.new()
	visible_pixels.create_from_image_alpha(frame, VISIBLE_ALPHA)
	var whole_frame := Rect2i(Vector2i.ZERO, frame.get_size())
	var largest := PackedVector2Array()
	var largest_area := 0.0
	for polygon: PackedVector2Array in visible_pixels.opaque_to_polygons(whole_frame, OUTLINE_TOLERANCE_PIXELS):
		var area := area_of(polygon)
		if area > largest_area:
			largest = polygon
			largest_area = area
	return largest


static func area_of(polygon: PackedVector2Array) -> float:
	var doubled_area := 0.0
	for index in polygon.size():
		doubled_area += polygon[index].cross(polygon[(index + 1) % polygon.size()])
	return absf(doubled_area) / 2.0
