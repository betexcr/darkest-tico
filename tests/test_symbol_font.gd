extends SceneTree

## The game brings its own symbols (P8-11): every character its texts use must have a glyph
## in Godot's default font or in assets/fonts/tico_symbols.ttf, so nothing depends on the
## fonts of the player's system.
##   godot --headless --path . -s tests/test_symbol_font.gd

const FONT_PATH := "res://assets/fonts/tico_symbols.ttf"
const LICENSE_PATH := "res://assets/fonts/LICENSE-DejaVu.txt"
const SCAN := {"res://scripts": ["gd"], "res://scenes": ["tscn"], "res://data": ["json"], "res://locale": ["po"]}

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var symbols: Font = load(FONT_PATH)
	var game: Font = ThemeDB.fallback_font
	_check(symbols != null, "the symbol font loads")
	_check(game.fallbacks.has(symbols), "the default font falls back to it")
	_check(root.get_theme_default_font() == game, "the game's theme draws with that font")

	var used: Dictionary = {}  # character -> first file that uses it
	for dir in SCAN:
		_scan(str(dir), SCAN[dir], used)
	_check(used.size() > 30, "%d characters outside ASCII found in the game's texts" % used.size())
	var missing: Array = []
	for c in used:
		if not game.has_char(str(c).unicode_at(0)):
			missing.append("%s (U+%04X, %s)" % [c, str(c).unicode_at(0), used[c]])
	_check(missing.is_empty(), "every one has a glyph in a bundled font" + ("" if missing.is_empty()
			else "; add to SYMBOLS in tools/build_symbol_font.py and run it: " + ", ".join(missing)))

	# Bold card titles are a FontVariation of the default font: the symbols must reach them too.
	var TooltipCardScript: GDScript = load("res://scripts/ui/tooltip_card.gd")
	var title: Label = TooltipCardScript.title_label("₡", 16)
	root.add_child(title)
	_check(title.get_theme_font("font").has_char("₡".unicode_at(0)), "card titles have the symbols")
	title.queue_free()

	_check(FileAccess.file_exists(LICENSE_PATH), "the licence is next to the font")
	for filter in _include_filters():
		_check(str(filter).contains("assets/fonts/LICENSE-DejaVu.txt"), "an export preset ships the licence")
	var SettingsCard: GDScript = load("res://scripts/ui/settings_card.gd")
	_check(str(SettingsCard.credits_sections()).contains("DejaVu"), "the credits name DejaVu")

	print("test_symbol_font: %d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)


## The include_filter of every export preset.
func _include_filters() -> Array:
	var out: Array = []
	var cfg := ConfigFile.new()
	_check(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg is readable")
	for s in cfg.get_sections():
		if cfg.has_section_key(s, "include_filter"):
			out.append(cfg.get_value(s, "include_filter"))
	_check(not out.is_empty(), "there are export presets")
	return out


func _scan(dir: String, extensions: Array, used: Dictionary) -> void:
	for d in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(d), extensions, used)
	for f in DirAccess.get_files_at(dir):
		if not extensions.has(f.get_extension()):
			continue
		var path: String = dir.path_join(f)
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for i in line.length():
				if line.unicode_at(i) > 0x7E and not used.has(line[i]):
					used[line[i]] = path
