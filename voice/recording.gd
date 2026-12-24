class_name Recording
## A spoken sentence in a sound file, made lower and measured for the mouth.

const MOMENTS_PER_SECOND := 20.0
## Slower playback makes a voice lower.
const LOWER := 0.92
## Where a WAV file keeps these, when it holds nothing but sound.
const RATE_PLACE := 24
const BYTES_PER_SECOND_PLACE := 28
const HEADER_SIZE := 44
const BYTES_PER_SAMPLE := 2
## The mouth is wide open at this loudness.
const LOUD := 0.2

var path: String
## How far the mouth is open, from 0 to 1, for every moment.
var openings: PackedFloat32Array = []


## Null when there is no usable sound in the file.
static func lowered(sound_path: String) -> Recording:
	var sound := FileAccess.get_file_as_bytes(sound_path)
	if sound.size() <= HEADER_SIZE or sound.slice(0, 4).get_string_from_ascii() != "RIFF":
		return null
	var rate := roundi(sound.decode_u32(RATE_PLACE) * LOWER)
	sound.encode_u32(RATE_PLACE, rate)
	sound.encode_u32(BYTES_PER_SECOND_PLACE, rate * BYTES_PER_SAMPLE)
	var file := FileAccess.open(sound_path, FileAccess.WRITE)
	if file == null:
		return null
	file.store_buffer(sound)
	file.close()
	var recording := Recording.new()
	recording.path = sound_path
	recording.openings = _openings_of(sound, roundi(rate / MOMENTS_PER_SECOND) * BYTES_PER_SAMPLE)
	return recording


func seconds() -> float:
	return openings.size() / MOMENTS_PER_SECOND


func opening_at(seconds_since_start: float) -> float:
	var moment := int(seconds_since_start * MOMENTS_PER_SECOND)
	return openings[moment] if moment < openings.size() else 0.0


static func _openings_of(sound: PackedByteArray, moment_size: int) -> PackedFloat32Array:
	## Every so many samples is enough to know how loud it is.
	const STEP := 8 * BYTES_PER_SAMPLE
	var found: PackedFloat32Array = []
	for start in range(HEADER_SIZE, sound.size() - moment_size, moment_size):
		var sum := 0.0
		for place in range(start, start + moment_size, STEP):
			var sample := sound.decode_s16(place) / 32768.0
			sum += sample * sample
		found.append(clampf(sqrt(sum * STEP / moment_size) / LOUD, 0.0, 1.0))
	return found
