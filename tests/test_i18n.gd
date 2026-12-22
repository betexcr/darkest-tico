extends SceneTree

## Localization pipeline (P7-05a): the es_CR source catalog is registered and loads, Spanish
## stays as it is (msgid = text), tr() and I18n.t() both go through the TranslationServer, the
## "Idioma" setting snaps to a language with a catalog and sets the locale, and Ajustes shows it.
## P7-05b: the en stub catalog switches the title menu, the Ajustes labels and a data name
## (item, region) live; what it lacks falls back to Spanish; plurals, the article rules and the
## result tones keep the Spanish exactly as before.
## The lint for untranslated UI literals is tools/extract_strings.py (run by validate_data.py).
##   godot --headless --path . -s tests/test_i18n.gd

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var st = root.get_node("Settings")
	var I18nScript: GDScript = load("res://scripts/domain/i18n.gd")

	# The catalog.
	var files: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	_check(files.has("res://locale/es_CR.po"), "project.godot registers locale/es_CR.po")
	var po = load("res://locale/es_CR.po")
	_check(po is Translation and (po as Translation).locale == "es_CR", "es_CR.po loads as the es_CR translation")
	_check(TranslationServer.get_loaded_locales().has("es_CR"), "…and is loaded at start")
	_check(str(ProjectSettings.get_setting("internationalization/locale/fallback", "")) == "es_CR", "fallback locale is es_CR")
	_check(TranslationServer.get_locale().begins_with("es"), "the game starts in Spanish (Settings default)")

	# Spanish is the key: nothing changes.
	var s := "Necesita resolución %d."
	_check(I18nScript.t(s) == s, "I18n.t keeps the Spanish text")
	_check(root.tr(s) == s, "tr() keeps the Spanish text")
	_check(I18nScript.t(s) % 3 == "Necesita resolución 3.", "format after translating")

	# A stand-in catalog proves both helpers really go through the server.
	var fake := Translation.new()
	fake.locale = "xx"
	fake.add_message("Idioma", "Language")
	TranslationServer.add_translation(fake)
	TranslationServer.set_locale("xx")
	_check(I18nScript.t("Idioma") == "Language", "I18n.t uses the current locale's catalog")
	_check(root.tr("Idioma") == "Language", "tr() too")
	_check(I18nScript.t("Ajustes") == "Ajustes", "a string with no translation falls back to Spanish")
	TranslationServer.remove_translation(fake)

	# The setting.
	_check(str(st.get_value("language")) == "es_CR", "language defaults to es_CR")
	var langs: Array = st.available_languages()
	_check(not langs.is_empty() and str(langs[0][0]) == "es_CR" and str(langs[0][1]) == "Español", "Español is always offered")
	_check(not langs.any(func(l): return str(l[0]) == "en") or TranslationServer.get_loaded_locales().has("en"),
		"English only once its catalog exists")
	st.set_value("language", "zz")
	_check(str(st.get_value("language")) == "es_CR", "an unknown language snaps back to es_CR")
	TranslationServer.set_locale("xx")
	st._apply("language")
	_check(TranslationServer.get_locale().begins_with("es"), "applying the setting sets the locale")

	# Ajustes shows "Idioma".
	var SettingsCardScript: GDScript = load("res://scripts/ui/settings_card.gd")
	var col := VBoxContainer.new()
	root.add_child(col)
	SettingsCardScript.build_settings(col)
	var opt := col.find_child("Language", true, false) as OptionButton
	_check(opt != null and opt.item_count == langs.size(), "Ajustes has the Idioma dropdown, one entry per language")
	_check(opt != null and opt.get_item_text(0) == "Español" and opt.selected == 0, "…Español picked")
	_check(opt != null and opt.disabled == (langs.size() < 2), "…disabled while there is only one")
	col.queue_free()
	await process_frame

	await _english(st)

	print("FAILED: %d" % _fail if _fail else "All i18n checks passed.")
	quit(1 if _fail else 0)


## P7-05b: the en stub catalog, data texts, plurals, articles and tones.
func _english(st) -> void:
	var gs = root.get_node("GameState")
	var files: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	_check(files.has("res://locale/en.po") and TranslationServer.get_loaded_locales().has("en"), "locale/en.po is registered and loaded")
	_check(str(ProjectSettings.get_setting("internationalization/locale/fallback", "")) == "es_CR" and str(st.get_value("language")) == "es_CR",
		"es_CR is still the default and the fallback")
	_check(st.available_languages().any(func(l): return str(l[0]) == "en" and str(l[1]) == "English"), "Idioma offers English")

	# Spanish first: the data texts as they are in data/.
	_check(str(gs.get_item("agua_bendita").get("name")) == "Agua bendita", "an item name is the Spanish of items.json")
	_check(gs.region_name("sotanos") == "Sótanos de la Hacienda", "a region name too")
	var gallo_es: String = str(gs.get_item("gallo_pinto").get("name"))
	# Plurals: one whole sentence per form, Spanish as before.
	_check(I18n.tn("%d pelea", "%d peleas", 1) % 1 == "1 pelea" and I18n.tn("%d pelea", "%d peleas", 3) % 3 == "3 peleas", "plural forms (I18n.tn)")
	_check(root.tr_n("+%d Reliquia del Abuelo.", "+%d Reliquias del Abuelo.", 2) % 2 == "+2 Reliquias del Abuelo.", "…and tr_n")
	# The articles (a translatable rule now): the Spanish output is the same.
	_check(I18n.mid_sentence("El Herrero del Cráter") == "el Herrero del Cráter" and I18n.mid_sentence("Los Notarios") == "los Notarios"
		and I18n.mid_sentence("Segua") == "Segua", "mid_sentence lower-cases a leading article")
	_check(I18n.to_name("El Mayordomo Hundido") == "al Mayordomo Hundido" and I18n.to_name("La Segua de Niebla") == "a La Segua de Niebla",
		"to_name contracts 'a El' to 'al' and leaves the rest")
	_check(load("res://scripts/domain/camping_system.gd").mods_text({"dmg_pct": 5}) == "+5 % daño", "percent texts keep the Spanish space")
	# Tones come from the code that made the line, not from its words.
	gs.reset_party_from_catalog()
	gs.start_mission()
	var lines: PackedStringArray = gs.apply_event_outcome({"stress_party": -5, "damage_party": 1})
	_check(ResultTone.of(lines[lines.size() - 1]) == -1 or lines[lines.size() - 1].contains("Al Borde"), "a PV loss is tagged bad")
	_check(lines.size() > 0 and Array(lines).any(func(l): return l.begins_with("Estrés") and ResultTone.of(l) == 1), "less stress is tagged good")
	gs.end_mission_abandon()

	# English: the title menu, Ajustes, a data name.
	st.set_value("language", "en")
	_check(TranslationServer.get_locale() == "en", "Idioma = English sets the locale")
	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	title.save_override = false
	root.add_child(title)
	await process_frame
	await process_frame
	_check(title.button("new") != null and title.button("new").text == "New campaign" and title.button("settings").text == "Settings"
		and title.button("quit").text == "Quit", "the title menu is in English")
	title.queue_free()
	await process_frame
	var col := VBoxContainer.new()
	root.add_child(col)
	load("res://scripts/ui/settings_card.gd").build_settings(col)
	var labels: Array = col.find_children("*", "Label", true, false).map(func(l): return str(l.text))
	_check(labels.has("Language") and labels.has("Text size"), "Ajustes labels are in English")
	var opt := col.find_child("Language", true, false) as OptionButton
	_check(opt != null and not opt.disabled and opt.get_item_text(opt.selected) == "English", "…with English picked in Idioma")
	col.queue_free()
	await process_frame
	_check(str(gs.get_item("agua_bendita").get("name")) == "Holy Water", "a data name with an English entry shows in English (cached data, live)")
	_check(gs.region_name("sotanos") == "Hacienda Cellars", "…a region name too (read from its file)")
	_check(I18n.data("items", "items.agua_bendita", "name", "Agua bendita") == "Holy Water", "I18n.data finds it by its id (msgctxt)")
	_check(I18n.data("items", "items.no_existe", "name", gallo_es) == gallo_es, "a data text with no English entry stays in Spanish")
	_check(root.tr("Frase sin traducir") == "Frase sin traducir", "a UI string with no English entry stays in Spanish")
	_check(root.tr("Diario") == "Journal", "UI strings are translated (P9-90a)")
	_check(I18n.mid_sentence("The Butler") == "the Butler" and I18n.to_name("The Butler") == "the Butler", "the article rules are the catalog's")
	# P9-90a: resolve level names, the map's letters and the percent sign.
	_check(load("res://scripts/domain/resolve_system.gd").level_name(0) == "Greenhorn", "resolve levels have a name in English")
	_check(load("res://scripts/domain/camping_system.gd").mods_text({"dmg_pct": 5}) == "+5% damage", "no space before the percent sign")
	var letters: Array = ["combat", "trap", "curio", "camp", "boss"].map(func(t): return load("res://scripts/expedition/map_view.gd").type_letter(t))
	_check("".join(PackedStringArray(letters)) == "FTCRB", "each room type has its own letter")

	# Back to Spanish: everything as it was.
	st.set_value("language", "es_CR")
	_check(str(gs.get_item("agua_bendita").get("name")) == "Agua bendita" and root.tr("Continuar") == "Continuar", "back in Spanish")
