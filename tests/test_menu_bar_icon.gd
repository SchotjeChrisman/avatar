extends TestSuite


func _items_of(menu_bar_icon: MenuBarIcon) -> PopupMenu:
	return menu_bar_icon.get_node(menu_bar_icon.menu)


func test_it_shows_what_the_avatar_does_now() -> void:
	var menu_bar_icon := MenuBarIcon.new()
	var items := _items_of(menu_bar_icon)
	check(items.get_item_text(MenuBarIcon.Item.TOGGLE) == "Hide", "it can be hidden")
	menu_bar_icon.show_visibility(true)
	check(items.get_item_text(MenuBarIcon.Item.TOGGLE) == "Show", "it can be brought back")
	menu_bar_icon.show_visibility(false)
	check(items.get_item_text(MenuBarIcon.Item.TOGGLE) == "Hide", "it can be hidden again")
	menu_bar_icon.show_sizes(false, true)
	check(items.is_item_disabled(MenuBarIcon.Item.SMALLER), "it cannot get smaller")
	check(not items.is_item_disabled(MenuBarIcon.Item.BIGGER), "it can get bigger")
	menu_bar_icon.show_sizes(true, false)
	check(not items.is_item_disabled(MenuBarIcon.Item.SMALLER), "it can get smaller")
	check(items.is_item_disabled(MenuBarIcon.Item.BIGGER), "it cannot get bigger")
	menu_bar_icon.free()


func test_every_item_asks_for_its_own_thing() -> void:
	var menu_bar_icon := MenuBarIcon.new()
	var items := _items_of(menu_bar_icon)
	var asked: Array[String] = []
	menu_bar_icon.toggle_requested.connect(func() -> void: asked.append("toggle"))
	menu_bar_icon.size_changed.connect(func(steps: int) -> void: asked.append("size %d" % steps))
	menu_bar_icon.start_at_login_changed.connect(func(is_wanted: bool) -> void: asked.append("login %s" % is_wanted))
	menu_bar_icon.mute_changed.connect(func(is_wanted: bool) -> void: asked.append("mute %s" % is_wanted))
	menu_bar_icon.quit_requested.connect(func() -> void: asked.append("quit"))
	for index in items.item_count:
		items.id_pressed.emit(items.get_item_id(index))
	menu_bar_icon.show_start_at_login(true)
	items.id_pressed.emit(MenuBarIcon.Item.START_AT_LOGIN)
	menu_bar_icon.show_muted(true)
	items.id_pressed.emit(MenuBarIcon.Item.MUTE)
	check(asked == ["toggle", "size -1", "size 1", "mute true", "login true", "quit", "login false", "mute false"], "got %s" % [asked])
	menu_bar_icon.free()
