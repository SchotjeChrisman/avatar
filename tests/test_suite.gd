class_name TestSuite
extends RefCounted

var failures: Array[String] = []


func check(is_true: bool, claim: String) -> void:
	if not is_true:
		failures.append(claim)
