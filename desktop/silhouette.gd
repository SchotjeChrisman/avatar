class_name Silhouette
## Turns a drawn frame into the outline of what is visible in it.

const VISIBLE_ALPHA := 0.1
const OUTLINE_TOLERANCE_PIXELS := 2.0
## Smaller shapes are specks nobody aims at.
const SMALLEST_AREA := 16.0


## One outline around all visible shapes, in image pixels. Empty when nothing is
## visible. macOS takes a single polygon, so the way to each further shape and
## back is part of it: a line there and back encloses nothing.
static func outline_of(frame: Image) -> PackedVector2Array:
	var visible_pixels := BitMap.new()
	visible_pixels.create_from_image_alpha(frame, VISIBLE_ALPHA)
	var whole_frame := Rect2i(Vector2i.ZERO, frame.get_size())
	var outline := PackedVector2Array()
	for polygon: PackedVector2Array in visible_pixels.opaque_to_polygons(whole_frame, OUTLINE_TOLERANCE_PIXELS):
		if area_of(polygon) < SMALLEST_AREA:
			continue
		outline.append_array(polygon)
		outline.append(polygon[0])
		outline.append(outline[0])
	return outline


static func area_of(polygon: PackedVector2Array) -> float:
	var doubled_area := 0.0
	for index in polygon.size():
		doubled_area += polygon[index].cross(polygon[(index + 1) % polygon.size()])
	return absf(doubled_area) / 2.0
