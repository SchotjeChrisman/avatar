class_name MenuBarIcon
extends StatusIndicator
## The avatar's menu in the menu bar of macOS, which also works while the avatar
## is hidden. Godot has no such icon on Linux.

signal size_changed(steps: int)
signal toggle_requested
signal mute_changed(is_wanted: bool)
signal start_at_login_changed(is_wanted: bool)
signal quit_requested

enum Item { TOGGLE, SMALLER, BIGGER, MUTE, START_AT_LOGIN, QUIT }

var _items := PopupMenu.new()


static func is_supported() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_STATUS_INDICATOR)


func _init() -> void:
	icon = preload("menu_bar_icon.svg")
	tooltip = "Avatar"
	_items.name = "Items"
	_items.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_items.add_item("Hide", Item.TOGGLE)
	_items.add_item("Smaller", Item.SMALLER)
	_items.add_item("Bigger", Item.BIGGER)
	_items.add_check_item("Mute", Item.MUTE)
	_items.add_check_item("Start at login", Item.START_AT_LOGIN)
	_items.add_item("Quit", Item.QUIT)
	_items.id_pressed.connect(_on_item_pressed)
	add_child(_items)
	menu = ^"Items"


func show_visibility(is_hidden: bool) -> void:
	_items.set_item_text(Item.TOGGLE, "Show" if is_hidden else "Hide")


func show_sizes(can_shrink: bool, can_grow: bool) -> void:
	_items.set_item_disabled(Item.SMALLER, not can_shrink)
	_items.set_item_disabled(Item.BIGGER, not can_grow)


func show_muted(is_muted: bool) -> void:
	_items.set_item_checked(Item.MUTE, is_muted)


func show_start_at_login(is_on: bool) -> void:
	_items.set_item_checked(Item.START_AT_LOGIN, is_on)


func _on_item_pressed(item: Item) -> void:
	match item:
		Item.TOGGLE: toggle_requested.emit()
		Item.SMALLER: size_changed.emit(-1)
		Item.BIGGER: size_changed.emit(1)
		Item.MUTE: mute_changed.emit(not _items.is_item_checked(Item.MUTE))
		Item.START_AT_LOGIN: start_at_login_changed.emit(not _items.is_item_checked(Item.START_AT_LOGIN))
		Item.QUIT: quit_requested.emit()
