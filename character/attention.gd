class_name Attention
## Turns a place on the screen into the angles of a gaze.

## How far behind the screen the character sits, in logical pixels: a smaller
## number makes it turn its head further for the same distance.
const DEPTH := 700.0
const SECONDS_OF_INTEREST := 4.0


## Straight ahead once nothing has moved for a while.
static func gaze_towards(place: Vector2, eyes: Vector2, seconds_since_moved: float) -> Vector2:
	if not place.is_finite() or seconds_since_moved > SECONDS_OF_INTEREST:
		return Vector2.ZERO
	var offset := place - eyes
	return Vector2(atan(offset.x / DEPTH), atan(-offset.y / DEPTH))
