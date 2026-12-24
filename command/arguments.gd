class_name Arguments
extends RefCounted
## Splits a command line into the command, its words and its options. Knows
## which options exist, not what their values mean.

const JSON_FLAG := "json"
const FLAGS: Array[String] = [JSON_FLAG, "cursor"]
const TEXT_WITH_DASHES := "A text that starts with -- goes last: avatar say --from NAME -- \"--text\""
const REPEATABLE: Array[String] = ["option"]

## What each command takes: how to write it, fewest and most words, options.
static var known: Dictionary[String, Usage] = {
	"say": Usage.new('avatar say "TEXT"', 1, 1, ["mood", "for", "from", "lang"]),
	"ask": Usage.new('avatar ask "QUESTION" --option A --option B', 1, 1, ["option", "mood", "from", "timeout", "lang"]),
	"mood": Usage.new("avatar mood [MOOD]", 0, 1),
	"play": Usage.new("avatar play GESTURE", 1, 1),
	"look": Usage.new("avatar look X Y, or: avatar look --cursor", 0, 2, ["cursor"]),
	"clear": Usage.new("avatar clear [--from NAME]", 0, 0, ["from"]),
	"show": Usage.new("avatar show", 0, 0),
	"hide": Usage.new("avatar hide", 0, 0),
	"toggle": Usage.new("avatar toggle", 0, 0),
	"status": Usage.new("avatar status", 0, 0),
	"list": Usage.new("avatar list", 0, 0),
}

var command := ""
var words: PackedStringArray = []
var options: Dictionary[String, PackedStringArray] = {}
## Says what is wrong with the command line; empty when it can be used.
var error := ""
var _only_words_follow := false


class Usage:
	var how: String
	var fewest_words: int
	var most_words: int
	var options: Array[String]

	func _init(how_to_write_it: String, fewest: int, most: int, option_names: Array[String] = []) -> void:
		how = how_to_write_it
		fewest_words = fewest
		most_words = most
		options = option_names


func _init(command_line: PackedStringArray) -> void:
	# Found first, so that even an error comes back as JSON when asked for.
	var before_text := command_line.slice(0, command_line.find("--")) if "--" in command_line else command_line
	if "--" + JSON_FLAG in before_text:
		options[JSON_FLAG] = PackedStringArray()
	error = _read(command_line)


func has(option: String) -> bool:
	return options.has(option)


## The option's value, or the fallback when it was not given.
func value_of(option: String, fallback := "") -> String:
	return options[option][0] if has(option) else fallback


func _read(command_line: PackedStringArray) -> String:
	var index := 0
	while index < command_line.size():
		var argument := command_line[index]
		index += 1
		if _only_words_follow or not argument.begins_with("--"):
			_add_word(argument)
			continue
		if argument == "--":
			_only_words_follow = true
			continue
		var name := argument.trim_prefix("--").get_slice("=", 0)
		if name in FLAGS:
			if "=" in argument:
				return "--%s takes no value" % name
			options[name] = PackedStringArray()
			continue
		var value := ""
		if "=" in argument:
			value = argument.substr(argument.find("=") + 1)
		elif index < command_line.size():
			value = command_line[index]
			index += 1
		else:
			return "--%s needs a value" % name if " " not in name else TEXT_WITH_DASHES
		if has(name) and name not in REPEATABLE:
			return "--%s was given twice" % name
		var values: PackedStringArray = options.get(name, PackedStringArray())
		values.append(value)
		options[name] = values
	return _mismatch()


func _add_word(word: String) -> void:
	if command.is_empty():
		command = word
	else:
		words.append(word)


func _mismatch() -> String:
	if command.is_empty():
		return "no command given. Commands: %s. See: avatar --help" % ", ".join(known.keys())
	if not known.has(command):
		return "unknown command '%s'. Commands: %s" % [command, ", ".join(known.keys())]
	var usage := known[command]
	for option in options:
		if option != JSON_FLAG and option not in usage.options:
			if " " in option:
				return TEXT_WITH_DASHES
			return "%s has no option --%s. Usage: %s" % [command, option, usage.how]
	if words.size() < usage.fewest_words:
		return "something is missing. Usage: %s" % usage.how
	if words.size() > usage.most_words and _only_words_follow:
		return "options go before --, and only the text after it. Usage: %s" % usage.how
	if words.size() > usage.most_words:
		return "too many words; put a text in quotes. Usage: %s" % usage.how
	return ""
