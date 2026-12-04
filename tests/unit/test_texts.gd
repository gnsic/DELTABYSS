extends GutTest
## The game's texts (ROADMAP M1-T4, decision 0008): every text on screen comes
## from text/texts.csv, a Godot CSV translation with one language, English (K6).
## - The file is the game's only translation, and every line is well formed.
## - The game shows exactly the texts of the file (the import is up to date).
## - Every key in the code has a line, and every line is used.
## - No screen shows a text written into its code. A test language wraps every
##   text of the file in [[ ]]; then each label and button must show such a
##   text, be empty, or be marked as not translated (a code name, decision 0008).
## Every test puts the language back afterwards.

const TEXT_FILE := "res://text/texts.csv"
const TRANSLATION_FILE := "res://text/texts.en.translation"
const HEADER: Array[String] = ["keys", "en"]
const CODE_DIRS: Array[String] = ["res://scenes", "res://scripts"]
## A key: upper-case words joined by "_", e.g. TITLE_PROMPT.
const KEY_FORMAT := "^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$"
## A key in the code: such a word in quotes, e.g. tr("TITLE_PROMPT").
const KEY_IN_CODE := "[\"']([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)[\"']"
## Language of the screen check. No real translation uses it.
const MARK_LOCALE := "eo"
const MARK_OPEN := "[["
const MARK_CLOSE := "]]"
const Main := preload("res://scenes/main/main.gd")

var _locale_before := ""
var _mark: Translation


func before_each() -> void:
	_locale_before = TranslationServer.get_locale()


func after_each() -> void:
	if _mark != null:
		TranslationServer.remove_translation(_mark)
		_mark = null
	TranslationServer.set_locale(_locale_before)


## The lines of the file, the header first. Empty lines (between groups) are left out.
func _lines() -> Array[PackedStringArray]:
	var lines: Array[PackedStringArray] = []
	var file := FileAccess.open(TEXT_FILE, FileAccess.READ)
	assert_not_null(file, "can read %s" % TEXT_FILE)
	if file == null:
		return lines
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() > 1 or line[0] != "":
			lines.append(line)
	return lines


## Key -> English text, as the game shows it: the import turns "\n" into a
## line break (unescape_translations in text/texts.csv.import).
func _texts() -> Dictionary:
	var texts := {}
	var lines := _lines()
	for i in range(1, lines.size()):
		var line := lines[i]
		texts[line[0]] = line[1].c_unescape() if line.size() > 1 else ""
	return texts


## Every .gd file in `dir` and below.
func _code_files(dir: String) -> PackedStringArray:
	var files := PackedStringArray()
	for file_name in DirAccess.get_files_at(dir):
		if file_name.ends_with(".gd"):
			files.append(dir.path_join(file_name))
	for dir_name in DirAccess.get_directories_at(dir):
		files.append_array(_code_files(dir.path_join(dir_name)))
	return files


func test_the_file_is_the_games_only_translation() -> void:
	var registered: PackedStringArray = ProjectSettings.get_setting(
			"internationalization/locale/translations", PackedStringArray())
	assert_eq(Array(registered), [TRANSLATION_FILE], "project.godot registers the file")
	assert_eq(Array(TranslationServer.get_loaded_locales()), ["en"], "English only (K6)")
	assert_eq(ProjectSettings.get_setting("internationalization/locale/fallback"), "en",
			"a device in any other language shows English")


func test_every_line_has_a_key_and_an_english_text() -> void:
	var lines := _lines()
	assert_gt(lines.size(), 1, "the file has texts")
	if lines.is_empty():
		return
	assert_eq(Array(lines[0]), Array(HEADER), "first line: the key column, then English")
	var key_format := RegEx.create_from_string(KEY_FORMAT)
	var seen := {}
	for i in range(1, lines.size()):
		var line := lines[i]
		var where := "line %d (%s)" % [i + 1, line[0]]
		assert_eq(line.size(), HEADER.size(), "%s: a key and a text" % where)
		assert_not_null(key_format.search(line[0]), "%s: a key like TITLE_PROMPT" % where)
		assert_false(seen.has(line[0]), "%s: the key is used once" % where)
		seen[line[0]] = true
		if line.size() == HEADER.size():
			assert_ne(line[1], "", "%s: has a text" % where)
			assert_eq(line[1], line[1].strip_edges(), "%s: no spaces at the ends" % where)


func test_the_game_shows_the_texts_of_the_file() -> void:
	# Also shows that the import (text/texts.en.translation) is up to date.
	TranslationServer.set_locale("en")
	var texts := _texts()
	assert_gt(texts.size(), 0, "the file has texts")
	for key: String in texts:
		assert_eq(tr(key), texts[key], key)


func test_every_key_in_the_code_has_a_line_and_every_line_is_used() -> void:
	var pattern := RegEx.create_from_string(KEY_IN_CODE)
	var in_code := {} # key -> file that uses it
	for dir in CODE_DIRS:
		for path in _code_files(dir):
			for found in pattern.search_all(FileAccess.get_file_as_string(path)):
				in_code[found.get_string(1)] = path
	assert_gt(in_code.size(), 0, "the code uses keys")
	var texts := _texts()
	for key: String in in_code:
		assert_true(texts.has(key), "%s (%s) has a line in %s" % [key, in_code[key], TEXT_FILE])
	for key: String in texts:
		assert_true(in_code.has(key), "%s is used in the code" % key)


func test_every_screen_shows_texts_of_the_file_only() -> void:
	# Main.SCENES lists every screen of the game, so a new screen is checked
	# too. A screen must open on its own (the dungeon makes a run if it has none).
	_mark = Translation.new()
	_mark.locale = MARK_LOCALE
	var texts := _texts()
	for key: String in texts:
		_mark.add_message(key, MARK_OPEN + texts[key] + MARK_CLOSE)
	TranslationServer.add_translation(_mark)
	TranslationServer.set_locale(MARK_LOCALE)
	var checked := 0
	for scene: PackedScene in Main.SCENES.values():
		var screen: Node = add_child_autofree(scene.instantiate())
		for node in screen.find_children("*", "", true, false):
			if not (node is Label or node is Button):
				continue
			checked += 1
			var text: String = node.get("text")
			if text == "" or node.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED:
				continue # Nothing to read, or a code name (decision 0008).
			var where := "%s/%s \"%s\"" % [screen.name, screen.get_path_to(node), text]
			assert_true(text.begins_with(MARK_OPEN) and text.ends_with(MARK_CLOSE),
					"%s comes from %s" % [where, TEXT_FILE])
			assert_false(text.contains("{") or text.contains("}"), "%s: every {value} is filled in" % where)
	assert_gt(checked, 40, "labels and buttons of every screen were checked")
