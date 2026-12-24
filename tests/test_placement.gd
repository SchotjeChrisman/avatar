extends TestSuite

const FILE := "user://test_placement.cfg"
const LAPTOP := Rect2(0, 0, 1512, 982)
const MONITOR := Rect2(0, 0, 2560, 1440)
const PLACE := Vector2(200, 250)


## A Mac whose screens and window the test moves.
class FakeMac extends MacDesktop:
	var is_dragged := false

	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass

	func place_window(corner: Vector2, _size: Vector2) -> void:
		if corner.is_finite():
			window_corner = corner

	func move_window(corner: Vector2) -> void:
		window_corner = corner

	func may_be_moved_by_person() -> bool:
		return is_dragged

	func show_on(new_screens: Array[Rect2]) -> void:
		screens = new_screens
		whole_screens = new_screens.duplicate()


var _mac: FakeMac
var _placement: Placement


func _start(on_screens: Array[Rect2]) -> void:
	_mac = FakeMac.new()
	_mac.show_on(on_screens)
	_mac.window_corner = Vector2(500, 130)
	_placement = Placement.new()
	_placement.file_path = FILE
	_placement.desktop = _mac
	_placement.start()
	_pass(1.0)


func _stop() -> void:
	_mac.free()
	_placement.free()


func _pass(seconds: float) -> void:
	for frame in roundi(seconds * 60.0):
		_placement._process(1.0 / 60.0)


func _drag_to(corner: Vector2) -> void:
	_mac.is_dragged = true
	_mac.window_corner = corner
	_pass(0.1)
	_mac.is_dragged = false
	_pass(1.0)


func _forget() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func test_it_stays_where_the_person_puts_it() -> void:
	_forget()
	_start([LAPTOP])
	var first := _mac.window_corner
	check(first.x > 900.0, "it starts in the corner of the screen: %s" % first)
	_drag_to(PLACE)
	check(_mac.window_corner == PLACE, "dragged")
	_mac.window_corner = Vector2(506, 131)
	_pass(1.0)
	check(_mac.window_corner == PLACE, "moved by the system, it goes back: %s" % _mac.window_corner)
	_stop()
	_start([LAPTOP])
	check(_mac.window_corner == PLACE, "also the next time: %s" % _mac.window_corner)
	_stop()


func test_screens_that_go_and_come_back_do_not_move_it() -> void:
	_forget()
	var beside_monitor := Rect2(Vector2(2560, 458), LAPTOP.size)
	var on_laptop := beside_monitor.position + PLACE
	_start([MONITOR, beside_monitor])
	_drag_to(on_laptop)

	# The system moves the window before and after the screens are reported.
	_mac.window_corner = Vector2(40, 40)
	_pass(0.4)
	_mac.show_on([LAPTOP])
	_mac.window_corner = Vector2(506, 131)
	_pass(1.0)
	check(_mac.window_corner == PLACE, "the same place on the laptop's own screen: %s" % _mac.window_corner)

	_mac.show_on([] as Array[Rect2])
	_mac.window_corner = Vector2(1, 1)
	_pass(1.0)
	_mac.show_on([MONITOR, beside_monitor])
	_pass(1.0)
	check(_mac.window_corner == on_laptop, "back with the monitor: %s" % _mac.window_corner)

	_drag_to(Vector2(1500, 600))
	_mac.show_on([LAPTOP])
	_pass(1.0)
	check(Placement.is_in_view(_mac.window_corner, _placement.window_size(), [LAPTOP]), "in view without its monitor: %s" % _mac.window_corner)
	_mac.show_on([MONITOR, beside_monitor])
	_pass(1.0)
	check(_mac.window_corner == Vector2(1500, 600), "and back on the monitor: %s" % _mac.window_corner)
	_stop()


func test_every_arrangement_keeps_its_own_place() -> void:
	_forget()
	_start([LAPTOP])
	_drag_to(PLACE)
	_mac.show_on([MONITOR])
	_pass(1.0)
	_drag_to(Vector2(1800, 700))
	_stop()
	_start([LAPTOP])
	check(_mac.window_corner == PLACE, "the laptop's: %s" % _mac.window_corner)
	_mac.show_on([MONITOR])
	_pass(1.0)
	check(_mac.window_corner == Vector2(1800, 700), "the monitor's: %s" % _mac.window_corner)
	_stop()


func test_the_place_saved_by_an_older_version_still_counts() -> void:
	_forget()
	var file := ConfigFile.new()
	file.set_value("window", "corner", PLACE)
	file.save(FILE)
	_start([MONITOR])
	check(_mac.window_corner == PLACE, "%s" % _mac.window_corner)
	_mac.show_on([LAPTOP])
	_pass(1.0)
	_mac.show_on([MONITOR])
	_pass(1.0)
	check(_mac.window_corner == PLACE, "also after the screens changed: %s" % _mac.window_corner)
	_stop()
	file.save(FILE)
	_start([Rect2(0, 0, 400, 300)])
	_mac.show_on([MONITOR])
	_pass(1.0)
	check(_mac.window_corner == PLACE, "also when its screen comes later: %s" % _mac.window_corner)
	_stop()


func test_of_two_equal_monitors_it_stays_on_its_own() -> void:
	_forget()
	var right := Rect2(Vector2(2560, 0), MONITOR.size)
	_start([MONITOR, right])
	_drag_to(Vector2(3000, 500))
	_mac.show_on([MONITOR, right, Rect2(Vector2(5120, 0), LAPTOP.size)])
	_pass(1.0)
	check(_mac.window_corner == Vector2(3000, 500), "a screen on the right: %s" % _mac.window_corner)
	_mac.show_on([LAPTOP, Rect2(Vector2(4072, 0), MONITOR.size), Rect2(Vector2(1512, 0), MONITOR.size)])
	_pass(1.0)
	check(_mac.window_corner == Vector2(4512, 500), "a screen on the left, which shifts all places: %s" % _mac.window_corner)
	_stop()


func test_only_places_that_were_chosen_count() -> void:
	_forget()
	var beside_monitor := Rect2(Vector2(2560, 458), LAPTOP.size)
	_start([MONITOR, beside_monitor])
	for place: Vector2 in [PLACE, Vector2(900, 100)]:
		_drag_to(beside_monitor.position + place)
		_mac.show_on([LAPTOP])
		_pass(1.0)
		check(_mac.window_corner == place, "follows the last choice, %s: %s" % [place, _mac.window_corner])
		_mac.show_on([MONITOR, beside_monitor])
		_pass(1.0)
	_stop()


func test_the_newest_choice_counts_for_new_screens_also_after_a_restart() -> void:
	_forget()
	var above := Rect2(Vector2(0, 1440), LAPTOP.size)
	_start([LAPTOP])
	_drag_to(Vector2(100, 100))
	_mac.show_on([MONITOR, above])
	_pass(1.0)
	_drag_to(above.position + Vector2(600, 120))
	_mac.show_on([LAPTOP])
	_pass(1.0)
	check(_mac.window_corner == Vector2(100, 100), "the laptop alone has its own: %s" % _mac.window_corner)
	_stop()
	var beside := Rect2(Vector2(2560, 0), LAPTOP.size)
	_start([MONITOR, beside])
	check(_mac.window_corner == beside.position + Vector2(600, 120), "the newest choice: %s" % _mac.window_corner)
	_stop()


## As on Hyprland, whose window rule decides the first place.
func test_a_place_the_desktop_chose_is_not_remembered() -> void:
	_forget()
	var file := ConfigFile.new()
	file.set_value("window", "corner", Vector2(2000, 600))
	file.save(FILE)
	_start([LAPTOP])
	_mac.is_dragged = true
	_placement._wanted_corner = Desktop.UNKNOWN
	_mac.window_corner = Vector2(960, 240)
	_pass(1.0)
	check(_mac.window_corner == Vector2(960, 240), "it stays there")
	_mac.show_on([MONITOR])
	_pass(1.0)
	check(_mac.window_corner == Vector2(2000, 600), "the older place still counts: %s" % _mac.window_corner)
	_stop()
	file.load(FILE)
	check(not file.has_section_key("window", "places"), "nothing was saved")


func test_broken_settings_do_no_harm() -> void:
	for nonsense: Variant in ["x", 3, [1, "x"], {"0,0,1512x982": "x"}, Vector2.INF]:
		_forget()
		var file := ConfigFile.new()
		for key: String in ["size", "places", "last_place", "last_screens", "corner"]:
			file.set_value("window", key, nonsense)
		file.save(FILE)
		_start([LAPTOP])
		check(Placement.is_in_view(_mac.window_corner, _placement.window_size(), [LAPTOP]), "%s: %s" % [nonsense, _mac.window_corner])
		_stop()


func test_its_feet_stay_when_it_grew_on_other_screens() -> void:
	_forget()
	_start([LAPTOP])
	_drag_to(PLACE)
	_mac.show_on([MONITOR])
	_pass(1.0)
	_placement.change_size(2)
	_mac.show_on([LAPTOP])
	_pass(1.0)
	var size := _placement.window_size()
	check(_mac.window_corner + Vector2(size.x / 2.0, size.y) == PLACE + Vector2(250, 720), "%s" % _mac.window_corner)
	_stop()


## As on Hyprland, where the app cannot tell who moved the window.
func test_the_same_screens_back_after_none_do_not_move_it() -> void:
	_forget()
	_start([LAPTOP])
	_drag_to(PLACE)
	_mac.is_dragged = true
	_mac.show_on([] as Array[Rect2])
	_pass(0.5)
	_mac.window_corner = Vector2(40, 40)
	_mac.show_on([LAPTOP])
	_pass(1.0)
	check(_mac.window_corner == PLACE, "%s" % _mac.window_corner)
	_stop()


func test_a_drag_lasts_as_long_as_the_button_is_down() -> void:
	var mac := MacDesktop.new()
	mac._watch_drag(1.0, true)
	check(not mac.may_be_moved_by_person(), "a button pressed elsewhere is no drag")
	mac._seconds_of_drag_left = MacDesktop.SECONDS_AFTER_DRAG
	for second in 5:
		mac._watch_drag(1.0, true)
	check(mac.may_be_moved_by_person(), "the hand rests")
	mac._watch_drag(0.1, false)
	check(mac.may_be_moved_by_person(), "just released")
	mac._watch_drag(1.0, false)
	check(not mac.may_be_moved_by_person(), "over")
	mac.free()


func test_a_size_from_the_menu_stays_too() -> void:
	_forget()
	_start([LAPTOP])
	_drag_to(PLACE)
	_placement.change_size(-1)
	var corner := _mac.window_corner
	check(corner != PLACE, "its feet stay, so the corner moves")
	_pass(1.0)
	check(_mac.window_corner == corner, "%s" % _mac.window_corner)
	_stop()
	_forget()


func test_screens_that_change_on_its_way_in_do_not_strand_it() -> void:
	_forget()
	_start([LAPTOP])
	_drag_to(PLACE)
	_placement.move_aside(-100.0)
	_mac.show_on([MONITOR])
	_pass(0.1)
	var corner := _mac.window_corner
	_placement.move_aside(-100.0)
	check(_mac.window_corner.x < corner.x, "it goes on from its new place")
	_placement.move_aside(0.0)
	_pass(1.0)
	check(Placement.is_in_view(_mac.window_corner, _placement.window_size(), [MONITOR]), "in view: %s" % _mac.window_corner)
	_mac.show_on([LAPTOP])
	_pass(1.0)
	check(_mac.window_corner == PLACE, "and back: %s" % _mac.window_corner)
	_stop()
	_forget()
