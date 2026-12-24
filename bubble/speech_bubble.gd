class_name SpeechBubble
extends PanelContainer
## Shows one message above the character, with buttons when it is a question.
## Labels and buttons show plain text only: no formatting and no links.

signal answered(message: Message, option: int)
signal dismissed(message: Message)

## How far the tiger reaches to the left and right, in logical pixels of the
## window. The bubble stays between, so it is on screen wherever the tiger is.
const TIGER_LEFT := 88.0
const TIGER_RIGHT := 434.0
const LARGEST := Vector2(TIGER_RIGHT - TIGER_LEFT, 216.0)
const SMALLEST_WIDTH := 120.0
const TAIL := Vector2(22.0, 14.0)
const LARGEST_FONT := 17
const SMALLEST_FONT := 10
## More never fit, whatever the size.
const MOST_LINES := 15
const SECONDS_TO_APPEAR := 0.16
## A click meant for the bubble before this one must not answer this one.
const SECONDS_BEFORE_CLICKS := 0.4

## Where the tail points, in logical pixels of the window.
var anchor := Vector2(244.0, 236.0)

var _message: Message
var _age := 0.0
var _style := PaperStyle.new()
var _sender := Label.new()
var _text := PaperText.new()
var _options := HFlowContainer.new()
var _close := Button.new()


func _init() -> void:
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var rows := VBoxContainer.new()
	var heading := HBoxContainer.new()
	_sender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sender.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_close.text = "×"
	_close.pressed.connect(func() -> void: dismissed.emit(_message))
	heading.add_child(_sender)
	heading.add_child(_close)
	rows.add_theme_constant_override("separation", 6)
	_options.add_theme_constant_override("h_separation", 8)
	_options.add_theme_constant_override("v_separation", 6)
	rows.add_child(heading)
	rows.add_child(_text)
	rows.add_child(_options)
	add_child(rows)
	visible = false


## Whether the whole message fits, at the smallest size if need be.
func has_room_for(message: Message) -> bool:
	if message.text.count("\n") >= MOST_LINES:
		return false
	var trial := SpeechBubble.new()
	add_sibling(trial)
	# Hidden rows would not count. It is gone before anything is drawn.
	trial.visible = true
	trial._fill(message)
	trial._apply_size(SMALLEST_FONT)
	var has_room := trial._is_small_enough()
	trial.free()
	return has_room


## Shows this message, or nothing for null. Cheap when nothing changed.
func present(message: Message) -> void:
	if message == _message:
		return
	_message = message
	visible = message != null
	if message == null:
		return
	_age = 0.0
	_fill(message)
	for font_size in range(LARGEST_FONT, SMALLEST_FONT - 1, -1):
		_apply_size(font_size)
		if _is_small_enough():
			break
	reset_size()
	position = Vector2(clampf(anchor.x - size.x / 2.0, TIGER_LEFT, TIGER_RIGHT - size.x), anchor.y - TAIL.y - size.y)
	queue_redraw()


func _fill(message: Message) -> void:
	_style = PaperStyle.of_the_desktop()
	_sender.text = message.sender
	_text.text = message.text
	_fill_options(message)


func _apply_size(font_size: int) -> void:
	_apply_style(font_size)
	_fit_width(font_size)


func _is_small_enough() -> bool:
	var needed := get_combined_minimum_size()
	return needed.x <= LARGEST.x and needed.y <= LARGEST.y


func _process(delta: float) -> void:
	if _message == null:
		return
	if _age < SECONDS_BEFORE_CLICKS and _age + delta >= SECONDS_BEFORE_CLICKS:
		print_verbose("bubble can be clicked")
	_age += delta
	var shown := clampf(_age / SECONDS_TO_APPEAR, 0.0, 1.0)
	modulate.a = shown
	pivot_offset = Vector2(anchor.x - position.x, size.y)
	scale = Vector2.ONE * lerpf(0.85, 1.0, ease(shown, 0.3))
	for button: Button in _options.get_children():
		button.disabled = _age < SECONDS_BEFORE_CLICKS


func _draw() -> void:
	var middle := anchor.x - position.x
	draw_colored_polygon(PackedVector2Array([
		Vector2(middle - TAIL.x / 2.0, size.y - 1.0), Vector2(middle + TAIL.x / 2.0, size.y - 1.0),
		Vector2(middle - 3.0, size.y + TAIL.y),
	]), _style.paper)


func _fill_options(message: Message) -> void:
	for button in _options.get_children():
		_options.remove_child(button)
		button.queue_free()
	_options.visible = message.is_question()
	for index in message.options.size():
		var button := Button.new()
		button.text = message.options[index]
		button.disabled = true
		button.pressed.connect(func() -> void: answered.emit(message, index))
		_options.add_child(button)


func _fit_width(font_size: int) -> void:
	var font := _text.get_theme_font("font")
	var widest := _text.lay_out(font_size) + 2.0
	for button: Button in _options.get_children():
		widest = maxf(widest, button.get_combined_minimum_size().x)
	var sender_width := font.get_string_size(_sender.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 3).x + 40.0
	var padding := get_theme_stylebox("panel").get_minimum_size().x
	var width := clampf(maxf(widest, sender_width), SMALLEST_WIDTH, LARGEST.x - padding)
	_text.wrap_to(width)
	# The options do not know their rows until they are laid out.
	_options.size = Vector2(width, 0.0)
	_options.notification(Container.NOTIFICATION_SORT_CHILDREN)


func _apply_style(font_size: int) -> void:
	_style.apply_to_panel(self)
	_style.apply_to_text(_sender, font_size - 3, PaperStyle.Ink.QUIET)
	_style.apply_to_text(_text, font_size)
	_style.apply_to_quiet_button(_close, font_size)
	for button: Button in _options.get_children():
		_style.apply_to_button(button, font_size - 1)
