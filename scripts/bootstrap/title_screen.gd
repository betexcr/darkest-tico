extends Control

## Title screen (P7-01): shown before the town. Continuar / Nueva campaña / Ajustes /
## Créditos / Salir, the game version in a corner, the painted town behind.
## main.gd listens to `continue_requested` and `new_campaign_requested`; "Nueva campaña"
## asks first when there is a campaign to lose. Built in code (the .tscn is just the root).

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const SettingsCardScript := preload("res://scripts/ui/settings_card.gd")
const ReportCardScript := preload("res://scripts/ui/report_card.gd")

const BACKGROUND := "res://assets/town/town_painted.png"

signal continue_requested
## `wipe`: true when an existing campaign must be thrown away first.
signal new_campaign_requested(wipe: bool)

## Tests set this to true/false to stand in for SaveService (off in `-s` runs).
var save_override: Variant = null

var _buttons: Dictionary = {}


## The menu entries, in order, for a game with or without a campaign to continue.
## Pure, so tests check it without building the screen.
static func menu_ids(has_save: bool, can_quit: bool = true) -> Array:
	var out: Array = []
	if has_save:
		out.append("continue")
	out.append_array(["new", "settings", "credits"])
	if can_quit:
		out.append("quit")
	return out


func has_save() -> bool:
	if save_override != null:
		return bool(save_override)
	return SaveService.campaign_started


func button(id: String) -> Button:
	return _buttons.get(id, null)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	show_start_card.call_deferred()


## P8-02: a save from a newer build first (doc 14 §5.1), else, once per session, the
## "se cerró de golpe" question after an unclean exit. Returns the card shown, or null.
func show_start_card() -> Window:
	if SaveService.newer_save_version > 0:
		return show_newer_save(SaveService.newer_save_version)
	if BugReport.crash_detected:
		BugReport.crash_detected = false
		return ReportCardScript.crash_prompt(self)
	return null


func show_newer_save(save_version: int) -> ConfirmationDialog:
	return ReportCardScript.newer_save_card(self, save_version, func(): get_tree().quit(), func():
		SaveService.set_aside_newer()
		new_campaign_requested.emit(true))


func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = GameState.load_texture(BACKGROUND)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# Dark on the left, where the menu sits, fading out to the right.
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.02, 0.015, 0.012, 0.92))
	grad.set_color(1, Color(0.02, 0.015, 0.012, 0.1))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.0, 0.5)
	gt.fill_to = Vector2(0.75, 0.5)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 90)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_bottom", 50)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	margin.add_child(col)

	var title := CardScript.title_label(tr("DARKEST TICO"), 64, 0.0)
	title.name = "Title"
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	title.add_theme_constant_override("outline_size", 10)
	col.add_child(title)
	var sub := CardScript.label(tr("La hacienda del abuelo, los espantos de los cuentos y una deuda que no se paga sola."), 16, CardScript.TEXT, true, 460.0)
	sub.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
	sub.add_theme_constant_override("outline_size", 6)
	col.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 28)
	col.add_child(gap)

	var parts: Array = CardScript.new_card(false)
	var card: Control = parts[0]
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var menu: VBoxContainer = parts[1]
	menu.add_theme_constant_override("separation", 8)
	col.add_child(card)
	var saved: bool = has_save()
	for id in menu_ids(saved, not OS.has_feature("web")):
		var b := _menu_button(id, saved)
		_buttons[id] = b
		menu.add_child(b)

	var ver := CardScript.label("v%s" % SettingsCardScript.version(), 13, CardScript.MUTED, false)
	ver.name = "Version"
	ver.tooltip_text = tr("Versión del juego\nBeta: el contenido está completo; falta pulir y balancear.")
	ver.mouse_filter = Control.MOUSE_FILTER_PASS
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ver.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ver.offset_left = -140
	ver.offset_top = -34
	ver.offset_right = -16
	ver.offset_bottom = -10
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(ver)
	if saved:
		_buttons["continue"].grab_focus.call_deferred()
	elif _buttons.has("new"):
		_buttons["new"].grab_focus.call_deferred()


func _menu_button(id: String, saved: bool) -> Button:
	var b := Button.new()
	b.name = id.capitalize()
	b.custom_minimum_size = Vector2(300, 44)
	CardScript.set_font_size(b, 18)
	match id:
		"continue":
			b.text = tr("Continuar")
			b.tooltip_text = tr("Continuar\n%s") % _campaign_summary()
			b.pressed.connect(func(): continue_requested.emit())
		"new":
			b.text = tr("Nueva campaña")
			b.tooltip_text = tr("Nueva campaña\n") + (tr("Empieza de cero. La partida guardada se pierde.") if saved else tr("La hacienda del abuelo espera a su heredero."))
			b.pressed.connect(_on_new)
		"settings":
			b.text = tr("Ajustes")
			b.tooltip_text = tr("Ajustes\nSonido, pantalla, tamaño del texto, velocidad de combate y consejos.")
			b.pressed.connect(show_settings)
		"credits":
			b.text = tr("Créditos")
			b.tooltip_text = tr("Créditos\nQuién y qué hizo este juego.")
			b.pressed.connect(show_credits)
		"quit":
			b.text = tr("Salir")
			b.tooltip_text = tr("Salir\nCierra el juego.")
			b.pressed.connect(func(): get_tree().quit())
	return b


func _campaign_summary() -> String:
	var alive: int = 0
	for h in GameState.roster:
		if h is Dictionary and not bool(h.get("dead", false)):
			alive += 1
	return tr("Semana %d · %d héroes en la cuadrilla · %d ₡") % [GameState.week, alive, GameState.colones]


func _on_new() -> void:
	if SaveService.newer_save_version > 0:
		show_newer_save(SaveService.newer_save_version)
		return
	if not has_save():
		new_campaign_requested.emit(false)
		return
	confirm_new_campaign()


## "¿Empezar de cero?" card; returns the dialog (tests confirm it).
func confirm_new_campaign() -> ConfirmationDialog:
	var dlg := ConfirmationDialog.new()
	dlg.name = "ConfirmNew"
	dlg.title = tr("¿Nueva campaña?")
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(400, 0)
	col.add_child(CardScript.label(tr("Se borra la partida guardada (%s) y la hacienda empieza como la primera vez. No se puede deshacer.") % _campaign_summary(), 14, CardScript.TEXT, true, 400.0))
	dlg.add_child(col)
	dlg.ok_button_text = tr("Empezar de cero")
	dlg.cancel_button_text = tr("Cancelar")
	dlg.confirmed.connect(func(): new_campaign_requested.emit(true))
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free())
	add_child(dlg)
	SettingsCardScript.popup(dlg)
	return dlg


func show_settings() -> AcceptDialog:
	var made: Array = SettingsCardScript.card_dialog(tr("Ajustes"), 420.0)
	made[0].name = "SettingsCard"
	SettingsCardScript.build_settings(made[1])
	add_child(made[0])
	SettingsCardScript.popup(made[0])
	return made[0]


func show_credits() -> AcceptDialog:
	var made: Array = SettingsCardScript.card_dialog(tr("Créditos"), 480.0)
	made[0].name = "CreditsCard"
	SettingsCardScript.build_credits(made[1])
	add_child(made[0])
	SettingsCardScript.popup(made[0])
	return made[0]
