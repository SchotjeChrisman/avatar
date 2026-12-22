class_name ClickRows
## Covers what is visible in a drawn frame with thin rectangles, for desktops
## that want the click area as rectangles.

const VISIBLE_ALPHA := 26
const ROW_HEIGHT := 4


## Rectangles as x, y, width, height in logical pixels, one or more per row.
static func of(frame: Image, screen_scale: float) -> PackedInt32Array:
	var columns := floori(frame.get_width() / screen_scale / ROW_HEIGHT)
	var rows := floori(frame.get_height() / screen_scale / ROW_HEIGHT)
	var small := frame.duplicate() as Image
	small.convert(Image.FORMAT_RGBA8)
	small.resize(columns, rows, Image.INTERPOLATE_NEAREST)
	var pixels := small.get_data()
	var rectangles := PackedInt32Array()
	for row in rows:
		var start := -1
		for column in columns + 1:
			var is_visible := column < columns and pixels[(row * columns + column) * 4 + 3] >= VISIBLE_ALPHA
			if is_visible and start < 0:
				start = column
			elif not is_visible and start >= 0:
				rectangles.append_array([start * ROW_HEIGHT, row * ROW_HEIGHT, (column - start) * ROW_HEIGHT, ROW_HEIGHT])
				start = -1
	return rectangles
