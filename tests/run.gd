extends SceneTree
## Runs every test_* method of the suites below and exits with 1 on a failure.
## Usage: godot --headless --script res://tests/run.gd

const SUITES: Array[String] = [
	"res://tests/test_click_rows.gd",
	"res://tests/test_silhouette.gd",
]


func _init() -> void:
	var failures := 0
	var passed := 0
	for path in SUITES:
		var script := load(path) as GDScript
		var suite: TestSuite = script.new()
		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			suite.failures.clear()
			suite.call(test_name)
			if suite.failures.is_empty():
				passed += 1
				continue
			failures += 1
			printerr("FAIL %s %s: %s" % [path, test_name, "; ".join(suite.failures)])
	print("%d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 or passed == 0 else 0)
