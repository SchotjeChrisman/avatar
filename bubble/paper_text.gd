class_name PaperText
extends Control
## Plain text over several lines, for text that comes from other programs.
##
## A Label would freeze the app: Godot never finishes laying out a letter drawn
## from 256 parts, and an accent on an accent on an accent gets there. So the text
## is laid out in pieces that are too short for that.

## Even characters that are drawn from six parts stay below 256 this way.
const LONGEST_PIECE := 40
const LINE_SPACING := 3.0

var text := ""

var _paragraph := TextParagraph.new()


func _init() -> void:
	_paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	_paragraph.line_spacing = LINE_SPACING


## How wide the text is when no line is wrapped.
func lay_out(font_size: int) -> float:
	_paragraph.clear()
	_paragraph.width = -1.0
	var font := get_theme_font("font")
	# Godot joins pieces again when they look the same. An unknown font feature
	# makes neighbors differ and draws nothing else.
	var fonts: Array[FontVariation] = [FontVariation.new(), FontVariation.new()]
	for index in fonts.size():
		fonts[index].base_font = font
		fonts[index].opentype_features = {TextServerManager.get_primary_interface().name_to_tag("zz0%d" % index): 1}
	var pieces := pieces_of(text)
	for index in pieces.size():
		_paragraph.add_string(pieces[index], fonts[index % fonts.size()], font_size)
	var widest := 0.0
	for line in _paragraph.get_line_count():
		widest = maxf(widest, _paragraph.get_line_width(line))
	return widest


func wrap_to(width: float) -> void:
	_paragraph.width = width
	custom_minimum_size = Vector2(width, ceilf(_paragraph.get_size().y))
	queue_redraw()


## The text in pieces, cut after a space or else between two letters if possible.
static func pieces_of(whole: String) -> PackedStringArray:
	var pieces: PackedStringArray = []
	var letter_ends := TextServerManager.get_primary_interface().string_get_character_breaks(whole)
	var start := 0
	while whole.length() - start > LONGEST_PIECE:
		var end := whole.rfind(" ", start + LONGEST_PIECE - 1) + 1
		if end <= start:
			end = start + LONGEST_PIECE
			var last_letter := letter_ends.bsearch(end, false) - 1
			if last_letter >= 0 and letter_ends[last_letter] > start:
				end = letter_ends[last_letter]
		pieces.append(whole.substr(start, end - start))
		start = end
	pieces.append(whole.substr(start))
	return pieces


func _draw() -> void:
	_paragraph.draw(get_canvas_item(), Vector2.ZERO, get_theme_color("font_color"))
