class_name SpeechText
## Decides how a text is read aloud: in which language, and in which parts.

const LANGUAGES: PackedStringArray = ["en", "nl"]
## Shorter parts are read together with the next one.
const SHORTEST_PART := 40
## The voice loses its way in a longer one.
const LONGEST_PART := 200
## Common words that only one of the two languages has.
const DUTCH_WORDS: PackedStringArray = [
	"aan", "achter", "al", "alle", "alles", "als", "ben", "bent", "bij", "daar", "dan", "dat", "de", "deze", "die",
	"dit", "door", "een", "en", "er", "fout", "fouten", "geen", "gelukt", "geslaagd", "goed", "goedemiddag", "goedemorgen",
	"goedenavond", "graag", "groen", "heb", "hebben", "hebt", "heeft", "het", "hoe", "hoeveel", "hoi", "ik", "ja", "je",
	"jij", "jouw", "kan", "klaar", "kun", "kunt", "maar", "met", "mijn", "mislukt", "moet", "naar", "nee", "niet", "niets",
	"nieuw", "nieuwe", "nodig", "nog", "nu", "om", "onder", "ook", "op", "over", "rood", "te", "tijd", "tot", "twee", "uit", "uur", "van",
	"vandaag", "veel", "vol", "voor", "waar", "wacht", "wat", "weer", "wel", "welke", "wil", "worden", "wordt", "zijn", "zo", "zonder", "zullen",
]
const ENGLISH_WORDS: PackedStringArray = [
	"a", "after", "all", "an", "and", "are", "at", "be", "been", "but", "by", "can", "did", "do", "does", "done", "error",
	"errors", "every", "failed", "for", "from", "good", "has", "have", "hello", "hi", "how", "i", "it", "its", "my", "new", "no",
	"not", "now", "of", "on", "or", "our", "passed", "please", "ready", "should", "that", "the", "there", "they", "this", "to",
	"was", "we", "were", "what", "when", "which", "will", "with", "yes", "you", "your",
]
## Spelling that is common in one and rare in the other, for texts of a few words.
const DUTCH_SPELLING := "aa|uu|ij|sch|oe[dfgkmnprt]|eeu|eui|eur|ieu|kt$|[a-z]{2}gd$|^(op|af|uit|aan)ge|lijk|tje$|ooi|(ge|be|ver|her|ont).*[dt]$|(at|act|ff|pt|ect)ie|ingen$|eerd$|[bdfgklmnprt]end$"
const ENGLISH_SPELLING := "th|sh|ing$|tion|[^e]ed$|ck|ough|wh|ea|ly$|ay|ry$|ty$"


## Dutch texts often have English words in them, so a tie is Dutch.
static func language_of(text: String) -> String:
	var dutch_spelling := RegEx.create_from_string(DUTCH_SPELLING)
	var english_spelling := RegEx.create_from_string(ENGLISH_SPELLING)
	var dutch := 0
	var english := 0
	for word in _words_of(text):
		dutch += 2 * int(word in DUTCH_WORDS) + int(dutch_spelling.search(word) != null)
		english += 2 * int(word in ENGLISH_WORDS) + int(english_spelling.search(word) != null)
	return "nl" if dutch > 0 and dutch >= english else "en"


## Whole sentences, so that the first one can be heard while the rest is made.
static func parts_of(text: String) -> PackedStringArray:
	var sentence_ends := RegEx.create_from_string("[.!?…]+[\"')\\]]*\\s+|\\n+")
	var parts: PackedStringArray = []
	var start := 0
	for sentence_end in sentence_ends.search_all(text):
		if sentence_end.get_end() - start >= SHORTEST_PART:
			_add(parts, text.substr(start, sentence_end.get_end() - start))
			start = sentence_end.get_end()
	_add(parts, text.substr(start))
	return parts


## Leaves out what has nothing to pronounce, such as a row of emoji.
static func _add(parts: PackedStringArray, part: String) -> void:
	var rest := part.strip_edges()
	while rest.length() > LONGEST_PART:
		var end := _pause_in(rest.left(LONGEST_PART))
		_add(parts, rest.left(end))
		rest = rest.substr(end).strip_edges()
	if not _words_of(rest).is_empty():
		parts.append(rest)


## Where a sentence that is too long can best be cut: after a comma, or else between words.
static func _pause_in(text: String) -> int:
	for pause: String in [", ", " "]:
		var place := text.rfind(pause)
		if place >= SHORTEST_PART:
			return place + 1
	return text.length()


static func _words_of(text: String) -> PackedStringArray:
	var words: PackedStringArray = []
	for word in RegEx.create_from_string("[\\p{L}\\p{N}]+").search_all(text.to_lower()):
		words.append(word.get_string())
	return words
