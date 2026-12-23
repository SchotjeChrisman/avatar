extends TestSuite

const OWN_PROCESS := 42


func _windows(fullscreen: int, workspace: int, monitor: int) -> Array[Dictionary]:
	return HyprlandAnswers.entries_of(JSON.stringify([
		{"at": [2116, 896], "size": [500, 720], "pid": OWN_PROCESS, "monitor": 1, "workspace": {"id": 3}, "fullscreen": 0},
		{"at": [0, 0], "pid": 7, "monitor": monitor, "workspace": {"id": workspace}, "fullscreen": fullscreen},
	]))


func _screens() -> Array[Dictionary]:
	return HyprlandAnswers.entries_of(JSON.stringify([
		{"id": 0, "x": 0, "y": 0, "width": 1920, "height": 1080, "scale": 1.0, "activeWorkspace": {"id": 5}},
		{"id": 1, "x": 1920, "y": 0, "width": 2880, "height": 1800, "scale": 1.5, "activeWorkspace": {"id": 4}},
	]))


func _is_covered(fullscreen: int, workspace: int, monitor: int) -> bool:
	var windows := _windows(fullscreen, workspace, monitor)
	return HyprlandAnswers.is_covered(HyprlandAnswers.window_of_process(windows, OWN_PROCESS), windows, _screens())


func test_only_a_fullscreen_app_on_its_own_screen_covers_it() -> void:
	check(_is_covered(2, 4, 1), "fullscreen")
	check(_is_covered(3, 4, 1), "fullscreen and maximized")
	check(not _is_covered(1, 4, 1), "only maximized")
	check(not _is_covered(0, 4, 1), "a normal window")
	check(not _is_covered(2, 9, 1), "on a workspace that is not shown")
	check(not _is_covered(2, 5, 0), "on the other screen")


func test_the_window_is_found_by_process() -> void:
	var window := HyprlandAnswers.window_of_process(_windows(0, 4, 1), OWN_PROCESS)
	check(HyprlandAnswers.corner_of(window) == Vector2(2116, 896), "its corner")
	for nonsense: String in ["", "[]", "{}", "[1]", '[{"at": "x", "pid": 42}]', '[{"at": [1], "pid": 42}]', '[{"at": ["a", "b"], "pid": 42}]']:
		window = HyprlandAnswers.window_of_process(HyprlandAnswers.entries_of(nonsense), OWN_PROCESS)
		check(HyprlandAnswers.corner_of(window) == Desktop.UNKNOWN, "'%s' has no place" % nonsense)
		check(not HyprlandAnswers.is_covered(window, [], _screens()), "'%s' is not covered" % nonsense)


func test_screens_are_measured_in_logical_pixels() -> void:
	check(HyprlandAnswers.area_of(_screens()[1]) == Rect2(1920, 0, 1920, 1200), "a scaled screen")
	check(HyprlandAnswers.area_of({"x": 0.0, "y": 0.0, "width": 1920.0, "height": 1080.0, "scale": 1.0, "transform": 1.0}) == Rect2(0, 0, 1080, 1920), "a screen on its side")
	check(HyprlandAnswers.area_of({}) == Rect2(), "nonsense")


func test_an_order_to_hyprland() -> void:
	var order := HyprlandDesktop.order_for("move", Vector2(100.4, -20.0), OWN_PROCESS)
	check(order == 'dispatch hl.dsp.window.move({ x = 100, y = -20, window = "pid:42" })', order)


func test_a_place_off_every_screen_is_not_used() -> void:
	var size := Vector2(500, 720)
	var screens: Array[Rect2] = [Rect2(0, 0, 1920, 1080)]
	check(Placement.is_in_view(Vector2(1400, 360), size, screens), "in the corner")
	check(Placement.is_in_view(Vector2(1600, 360), size, screens), "partly off the edge")
	check(not Placement.is_in_view(Vector2(2500, 360), size, screens), "on a screen that is gone")
	check(not Placement.is_in_view(Desktop.UNKNOWN, size, screens), "nowhere")


func test_the_login_item_is_valid_for_any_folder() -> void:
	var parser := XMLParser.new()
	check(parser.open_buffer(LoginItem.agent_for("/Users/a & b/<Avatar>.app").to_utf8_buffer()) == OK, "opens")
	var texts: PackedStringArray = []
	while parser.read() == OK:
		if parser.get_node_type() == XMLParser.NODE_TEXT:
			texts.append(parser.get_node_data().strip_edges())
	check("/Users/a & b/<Avatar>.app" in texts, "the program is found again")
