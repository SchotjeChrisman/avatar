class_name Utf8
extends RefCounted
## Text decoded from bytes that a program sent, which may be anything.

var text := ""


## Null when the bytes are no valid UTF-8. Checked here because Godot would
## replace what is wrong, log an error for every byte of it, and carry on.
static func decoded(bytes: PackedByteArray) -> Utf8:
	var index := 0
	while index < bytes.size():
		var length := _length_of_character(bytes, index)
		if length == 0:
			return null
		index += length
	var result := Utf8.new()
	result.text = bytes.get_string_from_utf8()
	return result


## Bytes in the character that starts at index, 0 when it is not valid.
static func _length_of_character(bytes: PackedByteArray, index: int) -> int:
	var first := bytes[index]
	if first < 0x80:
		return 1
	var length := 2 if first >= 0xC2 and first < 0xE0 else 3 if first >= 0xE0 and first < 0xF0 else 4 if first >= 0xF0 and first < 0xF5 else 0
	if length == 0 or index + length > bytes.size():
		return 0
	var code := first & (0x7F >> length)
	for offset in range(1, length):
		if bytes[index + offset] & 0xC0 != 0x80:
			return 0
		code = code << 6 | bytes[index + offset] & 0x3F
	var is_overlong := (length == 3 and code < 0x800) or (length == 4 and code < 0x10000)
	var is_surrogate := code >= 0xD800 and code < 0xE000
	return 0 if is_overlong or is_surrogate or code > 0x10FFFF else length
