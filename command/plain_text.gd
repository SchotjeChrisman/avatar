class_name PlainText
## Tells text a person can read from characters that act on the reader: control
## codes, and marks that reorder text so it reads differently than it is.


static func has_unprintable(text: String, may_have_lines: bool) -> bool:
	for index in text.length():
		var code := text.unicode_at(index)
		if may_have_lines and code == 0x0A:
			continue
		if _is_unprintable(code):
			return true
	return false


static func without_unprintable(text: String) -> String:
	var kept := ""
	for index in text.length():
		if not _is_unprintable(text.unicode_at(index)):
			kept += text[index]
	return kept


static func _is_unprintable(code: int) -> bool:
	return (code < 0x20 or (code >= 0x7F and code < 0xA0)
			or (code >= 0x202A and code <= 0x202E) or (code >= 0x2066 and code <= 0x2069)
			or code == 0x2028 or code == 0x2029)
