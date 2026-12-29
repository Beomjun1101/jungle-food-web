class_name Say
extends Translation
## The Korean words of the game. The rules always speak English; what they say is turned into Korean
## at the moment it is shown, by data/ko.json. A line with %s or %d in it stands for all lines of that form.

const FILE := "res://data/ko.json"
const LETTERS := "res://assets/fonts/NotoSansKR-part.ttf"
static var _ko: Say
static var _words := {}
static var _lower := {}
static var _forms: Array = []          ## [RegEx, the Korean line with {0}, {1} ...]
static var _known := {}                ## what was asked before
static var missing := {}               ## English lines without Korean, for the tests
static var _fonts: Array = []           ## held, or they would be loaded anew without the Korean letters
static var _tags: RegEx
static var _ends: RegEx

static func korean() -> bool: return TranslationServer.get_locale().begins_with("ko")

## Makes every label and button speak this language: "ko" or "en".
static func speak(language: String) -> void:
	if language == "ko" and _ko == null: _load()
	TranslationServer.set_locale(language)

## The language a newcomer most likely reads.
static func guess() -> String: return "ko" if OS.get_locale_language() == "ko" else "en"

static func _load() -> void:
	_ko = Say.new()
	_ko.locale = "ko"
	_tags = RegEx.create_from_string("\\[/?[a-z_]+(?:=[^\\]]*)?\\]|\\n| {2,}")
	_ends = RegEx.create_from_string("(.)\\[(이가|은는|을를|과와|으로로)\\]")
	_words = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var keys := _words.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var hole := RegEx.create_from_string("%(?:\\.\\d)?[sdf]")
	for k: String in keys:
		_lower[k.to_lower()] = _words[k]
		if hole.search(k) == null: continue
		var form := "^"
		var from := 0
		for m: RegExMatch in hole.search_all(k):
			form += _plain(k.substr(from, m.get_start() - from)) + ("(.+?)" if m.get_string().ends_with("s") else "(-?[\\d.]+)")
			from = m.get_end()
		_forms.append([RegEx.create_from_string(form + _plain(k.substr(from)) + "$"), _words[k]])
	TranslationServer.add_translation(_ko)
	var letters: FontFile = load(LETTERS)
	for f: String in ["res://assets/fonts/Inter-Regular.otf", "res://assets/fonts/Inter-SemiBold.otf"]:
		var font: FontFile = load(f)
		if letters not in font.fallbacks: font.fallbacks = [letters]
		_fonts.append(font)

static func _plain(t: String) -> String:
	t = t.replace("%%", "%")
	for c: String in ["\\", ".", "(", ")", "[", "]", "?", "*", "+", "^", "$", "|", "{", "}"]: t = t.replace(c, "\\" + c)
	return t

func _get_message(src: StringName, _context: StringName) -> StringName: return StringName(t(String(src)))

## The line in the language that is chosen.
static func t(s: String) -> String:
	if s == "" or _ko == null or not korean() or _done(s): return s
	if _known.has(s): return _known[s]
	if _known.size() > 4000: _known.clear()
	var out := _find(s)
	if out == "":
		out = s
		if _wordy(s): missing[s] = true
	_known[s] = out
	return out

## Already Korean.
static func _done(s: String) -> bool:
	for i in s.length(): if s.unicode_at(i) >= 0xAC00 and s.unicode_at(i) < 0xD7A4: return true
	return false

static func _wordy(s: String) -> bool:
	return s.length() > 2 and not _done(s) and s.to_lower() != s.to_upper()

## Korean for s, or "" if nobody wrote it.
static func _find(s: String) -> String:
	if _words.has(s): return _words[s]
	var low := s.to_lower()
	if _lower.has(low): return _lower[low]
	for a: String in ["a ", "an ", "the "]: if low.begins_with(a) and _lower.has(low.substr(a.length())): return _lower[low.substr(a.length())]
	var cuts := _tags.search_all(s)
	if not cuts.is_empty():                # a page of text: line by line
		var out := ""
		var from := 0
		for m: RegExMatch in cuts:
			out += t(s.substr(from, m.get_start() - from)) + m.get_string()
			from = m.get_end()
		return out + t(s.substr(from))
	if s.ends_with(".") and _words.has(s.trim_suffix(".")): return _words[s.trim_suffix(".")] + "."
	for f: Array in _forms:
		var m: RegExMatch = f[0].search(s)
		if m == null: continue
		var line: String = f[1]
		for i in range(1, m.get_group_count() + 1): line = line.replace("{%d}" % (i - 1), t(m.get_string(i)))
		return _join(line)
	if s != s.strip_edges(): return s.replace(s.strip_edges(), t(s.strip_edges()))
	for by: Array in [[", ", ", "], [": ", ": "], [" or ", " 또는 "], [" and ", " "]]:
		if by[0] not in s: continue
		var all := Array(s.split(by[0], true, 1 if by[0] == ": " else 0)).map(func(x: String) -> String: return _known.get(x, _find(x)) if _wordy(x) else x)
		if "" not in all: return (", " if by[0] == " and " and all.all(func(x: String) -> bool: return x.to_int() == 0) else by[1]).join(all)      # "1일 3시간", but "보아, 두꺼비"
	if s.ends_with("."):
		var whole := _find(s.trim_suffix("."))
		if whole != "": return whole if whole.ends_with(".") else whole + "."
	return ""

## Korean endings depend on whether the word before them ends in a consonant.
static func _join(line: String) -> String:
	while true:
		var m := _ends.search(line)
		if m == null: return line
		var c := m.get_string(1).unicode_at(0)
		var tail := (c - 0xAC00) % 28 if c >= 0xAC00 and c < 0xD7A4 else (0 if m.get_string(1).to_lower() in "aeiouy245789)" else 1)
		var pair := m.get_string(2)
		var pick := ""
		if pair == "으로로": pick = "로" if tail == 0 or tail == 8 else "으로"
		else: pick = pair[1] if tail == 0 else pair[0]
		line = line.substr(0, m.get_start()) + m.get_string(1) + pick + line.substr(m.get_end())
	return line
