extends RefCounted

## Ajustes and Créditos cards (P7-01), shared by the title screen and the hub's pause card.
##   var made: Array = SettingsCard.card_dialog(self, "Ajustes", 420.0)
##   SettingsCard.build_settings(made[1]); add_child(made[0]); SettingsCard.popup(made[0])
## Settings live in the Settings autoload (user://settings.cfg); the sound slider is
## volume_button.gd's own, so both places drive the same Sfx volume.

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const VolumeButtonScript := preload("res://scripts/ui/volume_button.gd")

const CREDITS_PATH := "res://assets/audio/CREDITS.md"


## A dialog in the item-card style (as the hub's `_card_dialog`): [dialog, column]. It frees
## itself when closed.
static func card_dialog(title: String, width: float = 420.0) -> Array:
	var dlg := AcceptDialog.new()
	dlg.title = title
	dlg.ok_button_text = I18n.t("Listo")
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(width, 0)
	col.add_theme_constant_override("separation", 8)
	dlg.add_child(col)
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free())
	return [dlg, col]


## Autowrapped labels report a huge height on the first pass: size to content after layout.
static func popup(dlg: AcceptDialog) -> void:
	dlg.popup_centered()
	await dlg.get_tree().process_frame
	if is_instance_valid(dlg):
		dlg.reset_size()
		dlg.popup_centered()


# --- Ajustes ------------------------------------------------------------------------------

## Fills `col` with every setting. Each control is named (tests find them by name).
static func build_settings(col: VBoxContainer) -> void:
	# P7-10: tighter rows than other cards, so the whole card (with "Reducir movimiento") fits a
	# 720 px screen at text size "Muy grande" (tools/ui_audit.gd).
	col.add_theme_constant_override("separation", 4)
	col.add_child(CardScript.section(I18n.t("Sonido")))
	var vol := VBoxContainer.new()
	vol.name = "Sound"
	VolumeButtonScript.add_volume_controls(vol)
	col.add_child(vol)
	col.add_child(CardScript.rule())

	col.add_child(CardScript.section(I18n.t("Pantalla")))
	col.add_child(_check("Fullscreen",  # notr (node name)
		I18n.t("Pantalla completa"), "fullscreen",
		I18n.t("Pantalla completa\nEl juego ocupa toda la pantalla; si no, va en una ventana.")))
	col.add_child(_choice("TextScale", I18n.t("Tamaño del texto"), "text_scale", Settings.TEXT_SCALES,
		I18n.t("Tamaño del texto\nLetra más grande o más pequeña en los menús y las tarjetas. Lo que ya está abierto cambia al volver a abrirlo.")))
	# P7-05a: the language. Spanish is the game's own; a language shows up here once its
	# catalog is in locale/ and registered in project.godot.
	col.add_child(_language_choice())
	col.add_child(CardScript.rule())

	col.add_child(CardScript.section(I18n.t("Combate")))
	col.add_child(_choice("CombatSpeed", I18n.t("Velocidad"), "combat_speed", Settings.COMBAT_SPEEDS,
		I18n.t("Velocidad de combate\nQué tan rápido van los golpes, las pausas y las animaciones de las peleas.")))
	col.add_child(_check("ScreenShake", I18n.t("Sacudir al recibir golpes"), "screen_shake",
		I18n.t("Sacudida\nEl personaje golpeado tiembla. Apáguelo si le marea.")))
	# P7-10: also turns the shake off, the breathing of the fighters and the long flashes.
	var reduced: CheckBox = _check("ReducedMotion", I18n.t("Reducir movimiento"), "reduced_motion",
		I18n.t("Reducir movimiento\nSin sacudidas ni respiración de los personajes; los destellos y los movimientos de la pelea son más cortos."))
	col.add_child(reduced)
	var shake: CheckBox = col.get_node("ScreenShake")
	shake.disabled = reduced.button_pressed
	reduced.toggled.connect(func(on: bool): shake.disabled = on)
	# P9-11: the speech bubbles over the heroes (text only).
	col.add_child(_check("HeroBarks", I18n.t("Frases de los héroes"), "hero_barks",
		I18n.t("Frases de los héroes\nLo que dicen en la expedición, en globos sobre su cabeza y en el registro. Nunca detienen la pelea.")))
	col.add_child(CardScript.rule())

	col.add_child(CardScript.section(I18n.t("Ayuda")))
	# P9-11: "Reiniciar consejos" shares the row, so the card still fits at the largest text.
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 10)
	col.add_child(hints)
	hints.add_child(_check("ShowHints", I18n.t("Mostrar consejos"), "show_hints",
		I18n.t("Consejos\nTarjetas de ayuda la primera vez que aparece algo nuevo (el pueblo, el mapa, la primera pelea…).")))
	# P7-02: every hint shows again (the seen list is in the campaign save).
	var reset := Button.new()
	reset.name = "ResetHints"
	reset.text = I18n.t("Reiniciar consejos")
	reset.tooltip_text = I18n.t("Reiniciar consejos\nLas tarjetas de ayuda vuelven a salir, una vez cada una, como en la primera semana.")
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reset.disabled = GameState.hints_seen.is_empty()
	reset.pressed.connect(func():
		GameState.reset_hints()
		SaveService.save_game()
		reset.text = I18n.t("Consejos reiniciados")
		reset.disabled = true)
	hints.add_child(reset)

	# P9-81: what every key and gamepad button does. It shares its row with the report, so the card
	# still fits at the largest text.
	var more := HBoxContainer.new()
	more.add_theme_constant_override("separation", 10)
	col.add_child(more)
	var controls := Button.new()
	controls.name = "Controls"
	controls.text = I18n.t("Controles")
	controls.tooltip_text = I18n.t("Controles\nQué hace cada tecla y cada botón del mando.")
	controls.pressed.connect(func(): load("res://scripts/ui/controls_card.gd").open(col))
	more.add_child(controls)

	# P8-02: the report zip (save, logs, telemetry, version); nothing is sent by itself.
	var report := Button.new()
	report.name = "ReportProblem"
	report.text = I18n.t("Reportar problema")
	report.tooltip_text = I18n.t("Reportar problema\nGuarda un .zip con la partida, el registro del juego y la versión, para adjuntarlo en la página de reportes. No se envía nada solo.")
	report.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# load(): report_card.gd preloads this script.
	report.pressed.connect(func(): load("res://scripts/ui/report_card.gd").save_report(col))
	more.add_child(report)


static func _check(node_name: String, text: String, key: String, tip: String) -> CheckBox:
	var b := CheckBox.new()
	b.name = node_name
	b.text = text
	b.tooltip_text = tip
	b.set_pressed_no_signal(bool(Settings.get_value(key)))
	b.toggled.connect(func(on: bool): Settings.set_value(key, on))
	return b


static func _choice(node_name: String, text: String, key: String, choices: Array, tip: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := CardScript.label(text, 14, CardScript.TEXT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var o := OptionButton.new()
	o.name = node_name
	o.tooltip_text = tip
	o.custom_minimum_size = Vector2(190, 0)
	for c in choices:
		o.add_item(I18n.t(str(c[1])))
	o.select(Settings.choice_index(key))
	o.item_selected.connect(func(i: int): Settings.set_value(key, float(choices[i][0])))
	row.add_child(o)
	return row


## "Idioma": one entry per language with a catalog, each written in its own language.
static func _language_choice() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := CardScript.label(I18n.t("Idioma"), 14, CardScript.TEXT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var o := OptionButton.new()
	o.name = "Language"
	o.custom_minimum_size = Vector2(190, 0)
	var langs: Array = Settings.available_languages()
	for lang in langs:
		o.add_item(str(lang[1]))
	o.select(Settings.choice_index("language"))
	o.disabled = langs.size() < 2
	o.tooltip_text = I18n.t("Idioma\nEl idioma de los textos del juego. Lo que ya está abierto cambia al volver a abrirlo.") \
		if langs.size() > 1 else I18n.t("Idioma\nPor ahora el juego está solo en español.")
	o.item_selected.connect(func(i: int): Settings.set_value("language", str(langs[i][0])))
	row.add_child(o)
	return row


# --- Créditos -----------------------------------------------------------------------------

## The credits as [heading, [lines]] pairs. Sound packs come from assets/audio/CREDITS.md
## (its table); the rest is written here.
static func credits_sections() -> Array:
	var out: Array = []
	out.append([I18n.t("Darkest Tico"), [
		I18n.t("Un roguelike de horror gótico tico: la hacienda del abuelo, los espantos de los cuentos y una deuda que no se paga sola."),
		I18n.t("Versión %s") % version(),
	]])
	out.append([I18n.t("Arte"), [
		I18n.t("Ilustraciones, retratos, poses y el pueblo generados en una computadora local con Stable Diffusion 1.5 (modelo DreamShaper 8, de Lykon), ControlNet e IP-Adapter, con las herramientas del proyecto (tools/)."),
	]])
	var sounds: Array = sound_credit_lines()
	if sounds.is_empty():
		sounds = [I18n.t("Efectos de sonido de paquetes CC0 (dominio público) de OpenGameArt.")]
	out.append([I18n.t("Sonido"), sounds])
	out.append([I18n.t("Motor"), [I18n.t("Godot Engine 4.7 (licencia MIT), godotengine.org.")]])
	out.append([I18n.t("Letra"), [I18n.t("Símbolos recortados de DejaVu Sans, de Bitstream y el proyecto DejaVu (licencia Bitstream Vera), dejavu-fonts.github.io.")]])
	out.append([I18n.t("Herramientas"), [I18n.t("Programado con ayuda de Claude Code (Anthropic).")]])
	return out


## One line per sound pack in CREDITS.md: "Pack — Author (License)". Empty if the file is
## missing (an export that left the .md out).
static func sound_credit_lines() -> Array:
	var out: Array = []
	var f := FileAccess.open(CREDITS_PATH, FileAccess.READ)
	if f == null:
		return out
	for line in f.get_as_text().split("\n"):
		var t: String = line.strip_edges()
		if not t.begins_with("| `"):
			continue
		var cells: PackedStringArray = t.trim_prefix("|").trim_suffix("|").split("|")
		if cells.size() < 5:
			continue
		out.append(I18n.t("%s — %s (%s, OpenGameArt)") % [cells[1].strip_edges(), cells[2].strip_edges(), cells[4].strip_edges()])
	return out


static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## Fills `col` with the credits in a scroll box.
static func build_credits(col: VBoxContainer) -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "CreditsScroll"
	scroll.custom_minimum_size = Vector2(0, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	var w: float = col.custom_minimum_size.x - 24.0
	for sec in credits_sections():
		body.add_child(CardScript.section(str(sec[0])))
		for line in sec[1]:
			body.add_child(CardScript.label(str(line), 14, CardScript.TEXT, true, w))
		body.add_child(CardScript.rule())
	col.add_child(scroll)
