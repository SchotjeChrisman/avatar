class_name Letters
## Turns a text into the numbers that the voice knows its letters by. Common
## groups of letters, such as "the", have a number of their own.

## The voice learned from texts with accents as signs of their own.
const ACCENTS: Dictionary[String, String] = {
	"à": "a\u0300", "á": "a\u0301", "â": "a\u0302", "ã": "a\u0303", "ä": "a\u0308", "å": "a\u030a", "ç": "c\u0327",
	"è": "e\u0300", "é": "e\u0301", "ê": "e\u0302", "ë": "e\u0308", "ì": "i\u0300", "í": "i\u0301", "î": "i\u0302", "ï": "i\u0308",
	"ñ": "n\u0303", "ò": "o\u0300", "ó": "o\u0301", "ô": "o\u0302", "õ": "o\u0303", "ö": "o\u0308",
	"ù": "u\u0300", "ú": "u\u0301", "û": "u\u0302", "ü": "u\u0308", "ý": "y\u0301", "ÿ": "y\u0308",
}
## Signs it reads badly, with what sounds the same. Square brackets name noises, such as a laugh.
const PLAINER: Dictionary[String, String] = {
	"…": ", ", ": ": ", ", ";": ", ", "—": "-", "–": "-", "“": "\"", "”": "\"", "‘": "'", "’": "'", "[": " ", "]": " ",
}
const SENTENCE_ENDS := ".!?,-"
const SPACE := "[SPACE]"

var _numbers: Dictionary = {}
## The place of a pair of letter groups in the order in which pairs are joined.
var _joins: Dictionary[String, int] = {}


## Null when the file is not there.
static func from_file(path: String) -> Letters:
	var file := JSON.new()
	if file.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	var content: Dictionary = file.data
	var model: Dictionary = content["model"]
	var letters := Letters.new()
	letters._numbers = model["vocab"]
	for pair: String in model["merges"]:
		letters._joins[pair] = letters._joins.size()
	return letters


func numbers_of(text: String, language: String) -> PackedInt32Array:
	var numbers: PackedInt32Array = [_number_of("[%s]" % language)]
	var words := _plain(text).split(" ", false)
	for index in words.size():
		if index > 0:
			numbers.append(_number_of(SPACE))
		# Letters and signs are never joined with each other.
		for piece in RegEx.create_from_string("[\\p{L}\\p{M}\\p{N}_]+|[^\\p{L}\\p{M}\\p{N}_]+").search_all(words[index]):
			for group in _groups_of(piece.get_string()):
				numbers.append(_number_of(group))
	return numbers


static func _plain(text: String) -> String:
	var plain := text
	for table: Dictionary[String, String] in [PLAINER, ACCENTS]:
		for written: String in table:
			plain = plain.replace(written, table[written]).replace(written.to_upper(), table[written].to_upper())
	plain = RegEx.create_from_string("[\\s\\h]+").sub(plain, " ", true).strip_edges()
	return plain if plain.is_empty() or plain[-1] in SENTENCE_ENDS else plain + "."


## Joins the pair that comes first in the order, until no pair is left to join.
func _groups_of(word: String) -> PackedStringArray:
	var groups: PackedStringArray = []
	for letter in word:
		# A sign without a number, such as an emoji, has no sound.
		if letter in _numbers:
			groups.append(letter)
	while true:
		var best := -1
		var best_order := _joins.size()
		for index in groups.size() - 1:
			var order: int = _joins.get(groups[index] + " " + groups[index + 1], _joins.size())
			if order < best_order:
				best = index
				best_order = order
		if best < 0:
			break
		groups[best] += groups[best + 1]
		groups.remove_at(best + 1)
	return groups


func _number_of(group: String) -> int:
	var number: float = _numbers[group]
	return int(number)
