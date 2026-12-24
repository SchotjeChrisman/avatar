extends SceneTree
## Runs every test_* method of the suites below and exits with 1 on a failure.
## Usage: godot --headless --script res://tests/run.gd

const SUITES: Array[String] = [
	"res://tests/test_click_rows.gd",
	"res://tests/test_commands.gd",
	"res://tests/test_cursor.gd",
	"res://tests/test_desktop.gd",
	"res://tests/test_hearing.gd",
	"res://tests/test_life.gd",
	"res://tests/test_menu_bar_icon.gd",
	"res://tests/test_plush_tiger.gd",
	"res://tests/test_placement.gd",
	"res://tests/test_prance.gd",
	"res://tests/test_reactions.gd",
	"res://tests/test_silhouette.gd",
	"res://tests/test_voice.gd",
	"res://tests/test_watching.gd",
	"res://tests/test_bubble.gd",
]


func _initialize() -> void:
	# Only then are nodes in the tree, and do controls know their size.
	await process_frame
	var failures := 0
	var passed := 0
	for path in SUITES:
		var script := load(path) as GDScript
		if not script.can_instantiate():
			failures += 1
			printerr("FAIL %s does not compile" % path)
			continue
		var suite: TestSuite = script.new()
		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			suite.start()
			suite.call(test_name)
			if suite.check_count == 0:
				suite.failures.append("stopped before it checked anything")
			if suite.failures.is_empty():
				passed += 1
				continue
			failures += 1
			printerr("FAIL %s %s: %s" % [path, test_name, "; ".join(suite.failures)])
	print("%d passed, %d failed" % [passed, failures])
	quit(1 if failures > 0 or passed == 0 else 0)
