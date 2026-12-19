extends SceneTree

## Title screen, settings and credits (P7-01): the Settings autoload (defaults in `-s` runs,
## values snap to the offered choices, they apply and persist next to the Sfx volume), the
## title menu with and without a campaign, the "Nueva campaña" confirm card, the Ajustes and
## Créditos cards, the hub's pause card, and title → hub → expedition → hub → title.
##   godot --headless --path . -s tests/test_title_settings.gd

# Loaded in _run: these scripts name autoloads, which a -s script can't see at compile time.
var TitleScript: GDScript
var SettingsCardScript: GDScript
var CardScript: GDScript

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	Engine.time_scale = 20.0
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	TitleScript = load("res://scripts/bootstrap/title_screen.gd")
	SettingsCardScript = load("res://scripts/ui/settings_card.gd")
	CardScript = load("res://scripts/ui/tooltip_card.gd")
	var st = root.get_node("Settings")
	var gs = root.get_node("GameState")
	var ss = root.get_node("SaveService")

	print("Settings")
	_check(not st.persist, "a -s run never reads or writes user://settings.cfg")
	_check(st.get_value("combat_speed") == 1.0 and st.text_scale() == 1.0 and st.shake_on() and st.show_hints() and not st.fullscreen(),
		"a -s run starts from the defaults")
	_check(str(ProjectSettings.get_setting("application/config/version", "")) == "0.7.0-beta", "the game version is 0.7.0-beta")
	_check(st.set_value("combat_speed", 2.0) and is_equal_approx(st.combat_speed(), 2.0), "combat speed ×2")
	_check(not st.set_value("combat_speed", 2.0), "setting the same value again changes nothing")
	st.set_value("combat_speed", 1.7)
	_check(is_equal_approx(st.combat_speed(), 1.5), "an odd speed snaps to the nearest choice (1.7 → 1.5)")
	_check(st.choice_index("combat_speed") == 1, "…and the dropdown shows that choice")
	_check(not st.set_value("no_such_key", 1), "an unknown key is ignored")
	st.set_value("screen_shake", false)
	_check(not st.shake_on(), "screen shake off")
	st.set_value("text_scale", 1.3)
	_check(is_equal_approx(CardScript.text_scale, 1.3), "text size reaches the card labels")
	_check(CardScript.label("x", 10, Color.WHITE).get_theme_font_size("font_size") == 13, "a 10 px card label is 13 px at ×1.3")
	_check(root.theme != null and root.theme.default_font_size == 21, "the game theme's default font grows (16 → 21)")
	st.reset_to_defaults()
	_check(st.combat_speed() == 1.0 and st.shake_on() and CardScript.text_scale == 1.0 and root.theme.default_font_size == 16,
		"reset to defaults puts everything back")

	print("Settings file (scratch copy, shared with the Sfx volume)")
	var path := "user://test_title_settings.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var audio := ConfigFile.new()
	audio.set_value("audio", "sfx_volume", 0.4)
	audio.save(path)
	st.settings_path = path
	st.persist = true
	st.set_value("show_hints", false)
	st.set_value("combat_speed", 3.0)
	var back := ConfigFile.new()
	_check(back.load(path) == OK, "the file is written")
	_check(back.get_value("settings", "show_hints", true) == false and float(back.get_value("settings", "combat_speed", 0)) == 3.0, "both values are in it")
	_check(is_equal_approx(float(back.get_value("audio", "sfx_volume", 0)), 0.4), "the Sfx volume in the same file survives")
	st._values = st.DEFAULTS.duplicate()
	st.load_settings()
	_check(not st.show_hints() and st.combat_speed() == 3.0, "they load back")
	back.set_value("settings", "text_scale", 9.0)
	back.set_value("settings", "screen_shake", 0)
	back.save(path)
	st.load_settings()
	_check(st.text_scale() == 1.3 and not st.shake_on(), "a hand-edited file is sanitized (9 → 1.3, 0 → off)")
	st.persist = false
	st.settings_path = st.SETTINGS_PATH
	st.reset_to_defaults()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	print("Title menu")
	_check(TitleScript.menu_ids(true) == ["continue", "new", "settings", "credits", "quit"], "with a campaign: Continuar first")
	_check(TitleScript.menu_ids(false) == ["new", "settings", "credits", "quit"], "first run: no Continuar")
	_check(not TitleScript.menu_ids(true, false).has("quit"), "no Salir where the game can't quit (web)")
	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	title.save_override = false
	root.add_child(title)
	await _frames()
	_check(title.button("continue") == null and title.button("new") != null, "no save: no Continuar button")
	_check(str(title.get_node("Version").text) == "v0.7.0-beta", "the version shows in a corner")
	var got: Array = []
	title.new_campaign_requested.connect(func(w): got.append(w))
	title.button("new").pressed.emit()
	_check(got == [false], "Nueva campaña without a save starts right away (nothing to wipe)")
	title.queue_free()
	await _frames()

	title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	title.save_override = true
	root.add_child(title)
	await _frames()
	_check(title.button("continue") != null, "with a save: Continuar")
	var cont: Array = []
	title.continue_requested.connect(func(): cont.append(1))
	title.button("continue").pressed.emit()
	_check(cont.size() == 1, "Continuar asks main for the town")
	got.clear()
	title.new_campaign_requested.connect(func(w): got.append(w))
	title.button("new").pressed.emit()
	await _frames()
	var confirm = title.get_node_or_null("ConfirmNew")
	_check(confirm is ConfirmationDialog and confirm.visible and got.is_empty(), "with a save, Nueva campaña asks first")
	if confirm != null:
		confirm.confirmed.emit()
		confirm.hide()
	_check(got == [true], "…and confirming asks for a wiped campaign")

	print("Ajustes card")
	var sdlg: AcceptDialog = title.show_settings()
	await _frames()
	_check(sdlg.visible, "the Ajustes card opens")
	var fs: CheckBox = sdlg.find_child("Fullscreen", true, false)
	var shake: CheckBox = sdlg.find_child("ScreenShake", true, false)
	var hints: CheckBox = sdlg.find_child("ShowHints", true, false)
	var speed: OptionButton = sdlg.find_child("CombatSpeed", true, false)
	var size: OptionButton = sdlg.find_child("TextScale", true, false)
	var vol: Control = sdlg.find_child("Sound", true, false)
	_check(fs != null and shake != null and hints != null and speed != null and size != null, "every setting has its control")
	_check(vol != null and vol.find_children("*", "HSlider", true, false).size() == 1, "the volume slider is volume_button.gd's")
	_check(speed.item_count == st.COMBAT_SPEEDS.size() and speed.selected == 0, "speed dropdown lists every speed, Normal picked")
	speed.item_selected.emit(2)
	_check(is_equal_approx(st.combat_speed(), 2.0), "picking ×2 sets the combat speed")
	shake.toggled.emit(false)
	hints.toggled.emit(false)
	_check(not st.shake_on() and not st.show_hints(), "the check boxes set shake and hints")
	size.item_selected.emit(2)
	_check(is_equal_approx(st.text_scale(), 1.15), "picking Grande sets the text size")
	fs.toggled.emit(true)
	_check(st.fullscreen(), "fullscreen is stored (headless has no window to change)")
	st.reset_to_defaults()
	sdlg.hide()

	print("Créditos card")
	var secs: Array = SettingsCardScript.credits_sections()
	var heads: Array = secs.map(func(x): return str(x[0]))
	_check(heads.has("Arte") and heads.has("Sonido") and heads.has("Motor"), "credits list art, sound and engine")
	var art: String = " ".join(secs[heads.find("Arte")][1])
	_check(art.contains("Stable Diffusion") and art.contains("DreamShaper 8"), "the art line names Stable Diffusion and DreamShaper 8")
	var snd: Array = SettingsCardScript.sound_credit_lines()
	_check(snd.size() == 5 and " ".join(snd).contains("Kenney"), "every sound pack from CREDITS.md (%d)" % snd.size())
	var cdlg: AcceptDialog = title.show_credits()
	await _frames()
	_check(cdlg.visible and cdlg.find_child("CreditsScroll", true, false) is ScrollContainer, "the Créditos card opens in a scroll box")
	cdlg.hide()
	title.queue_free()
	await _frames()

	print("New campaign (no save touched in a -s run)")
	gs.week = 7
	ss.new_campaign()
	_check(gs.week == 1 and gs.roster.size() == 4, "SaveService.new_campaign starts over: week 1, four heroes")

	print("Title → hub → expedition → hub → title")
	ss.campaign_started = false
	var main = load("res://scenes/bootstrap/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	var t2 = main.get_child(0) if main.get_child_count() > 0 else null
	_check(t2 != null and t2.get_script() == TitleScript, "the game opens on the title screen")
	t2.button("new").pressed.emit()
	await _frames(4)
	var hub = main.get_child(0) if main.get_child_count() > 0 else null
	_check(hub != null and hub.has_signal("start_mission_requested"), "Nueva campaña opens the town")
	_check(ss.campaign_started, "…and from then on there is a campaign to continue")
	var pause: AcceptDialog = hub.show_pause_card()
	await _frames()
	_check(pause.find_child("Settings", true, false) is Button and pause.find_child("Title", true, false) is Button,
		"the hub's pause card has Ajustes and Volver al título")
	pause.hide()
	hub.start_mission_requested.emit()
	await _frames(4)
	var ex_screen = main.get_child(0) if main.get_child_count() > 0 else null
	_check(ex_screen != null and ex_screen.has_signal("expedition_finished"), "starting an expedition opens the expedition screen")
	ex_screen.expedition_finished.emit("abandon")
	await _frames(4)
	hub = main.get_child(0) if main.get_child_count() > 0 else null
	_check(hub != null and hub.has_signal("title_requested"), "leaving the expedition returns to the town")
	pause = hub.show_pause_card()
	await _frames()
	(pause.find_child("Title", true, false) as Button).pressed.emit()
	await _frames(4)
	var t3 = main.get_child(0) if main.get_child_count() > 0 else null
	_check(t3 != null and t3.get_script() == TitleScript, "Volver al título shows the title again")
	_check(t3 != null and t3.button("continue") != null, "…now with Continuar")
	t3.button("continue").pressed.emit()
	await _frames(4)
	hub = main.get_child(0) if main.get_child_count() > 0 else null
	_check(hub != null and hub.has_signal("title_requested"), "Continuar opens the town")
	main.queue_free()
	await _frames()

	print("FAILED: %d" % _fail if _fail else "All title/settings checks passed.")
	quit(1 if _fail else 0)
