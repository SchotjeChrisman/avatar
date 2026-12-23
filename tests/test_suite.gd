class_name TestSuite
extends RefCounted

var failures: Array[String] = []
var check_count := 0


func start() -> void:
	failures.clear()
	check_count = 0


func check(is_true: bool, claim: String) -> void:
	check_count += 1
	if not is_true:
		failures.append(claim)
