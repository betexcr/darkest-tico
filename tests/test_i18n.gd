extends SceneTree

## Localization pipeline (P7-05a): the es_CR source catalog is registered and loads, Spanish
## stays as it is (msgid = text), tr() and I18n.t() both go through the TranslationServer, the
## "Idioma" setting snaps to a language with a catalog and sets the locale, and Ajustes shows it.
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

	print("FAILED: %d" % _fail if _fail else "All i18n checks passed.")
	quit(1 if _fail else 0)
