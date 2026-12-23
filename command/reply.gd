class_name Reply
extends RefCounted
## What a command answers: an exit code, a line for people and data for --json.

enum Code {
	DONE = 0,
	WRONG_USAGE = 2,
	# 3 is the client's own: the app is not running.
	TIMED_OUT = 4,
	DISMISSED = 5,
	REFUSED = 6,
}

var code: Code
var text: String
var data: Dictionary[String, Variant]


func _init(exit_code: Code, line: String, details: Dictionary[String, Variant] = {}) -> void:
	code = exit_code
	text = line
	data = details


## The first line tells the client its exit code and where to print the rest.
func to_bytes(as_json: bool) -> PackedByteArray:
	var is_ok := code == Code.DONE
	if not as_json:
		return ("%d %s\n%s\n" % [code, "out" if is_ok else "err", text]).to_utf8_buffer()
	var answer: Dictionary[String, Variant] = {"ok": is_ok, "code": code}
	if not is_ok:
		answer["error"] = text
	answer.merge(data)
	return ("%d out\n%s\n" % [code, JSON.stringify(answer)]).to_utf8_buffer()
