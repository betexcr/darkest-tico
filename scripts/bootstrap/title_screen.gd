extends Control

## Title screen (P7-01): shown before the town. Continuar / Nueva campaña / Ajustes /
## Créditos / Salir on the left and the three save slots beside them (P9-80), the game version
## in a corner, the painted town behind. Built in code (the .tscn is just the root).
## main.gd listens to `continue_requested(slot)` and `new_campaign_requested(slot)`. The menu's
## Continuar opens the slot played last and its Nueva campaña takes the first empty one; each
## slot card has its own buttons. Nothing here overwrites a campaign: a slot is freed only by
## its Borrar, which asks first.

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const SettingsCardScript := preload("res://scripts/ui/settings_card.gd")
const ReportCardScript := preload("res://scripts/ui/report_card.gd")
const SlotCardScript := preload("res://scripts/ui/slot_card.gd")
const RoundCardScript := preload("res://scripts/ui/round_card.gd")

const BACKGROUND := "res://assets/town/town_painted.png"

signal continue_requested(slot: int)
signal new_campaign_requested(slot: int)
## P9-12a: Otra vuelta with the clauses signed on its card.
signal another_round_requested(slot: int, clauses: Array)

## Tests set this to true/false to stand in for SaveService (off in `-s` runs): the campaign in
## memory in slot 1, or no campaign at all.
var save_override: Variant = null
## Tests and screenshot tools: the three slot_info dictionaries to show (wins over save_override).
var slots_override: Array = []

## P9-80: the "de una versión más nueva" card shows by itself once per session.
static var _newer_told: bool = false

var _infos: Array = []
var _last: int = 0
var _buttons: Dictionary = {}
var _menu: VBoxContainer
var _slot_col: VBoxContainer


## The menu entries, in order, for a game with or without a campaign to continue, and with
## "Otra vuelta" once a campaign has been won (P9-12a).
## Pure, so tests check it without building the screen.
static func menu_ids(has_save: bool, can_quit: bool = true, won_once: bool = false) -> Array:
	var out: Array = []
	if has_save:
		out.append("continue")
	out.append("new")
	if won_once:
		out.append("round")
	out.append_array(["settings", "credits"])
	if can_quit:
		out.append("quit")
	return out


func has_save() -> bool:
	return _last > 0


## The three slots as SaveService.slot_info gives them.
func slot_infos() -> Array:
	if not slots_override.is_empty():
		return slots_override
	if save_override == null:
		return SaveService.slots()
	var out: Array = range(1, SaveService.SLOT_COUNT + 1).map(func(n): return {"slot": n, "state": "empty"})
	if bool(save_override):
		out[0].merge(SaveService.summary_of(GameState.to_save_dict()), true)
		out[0]["state"] = "ok"
	return out


## A menu button by id ("continue", "new"…), or a slot card's as "<id>_<slot>" ("open_2").
func button(id: String) -> Button:
	return _buttons.get(id, null)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	refresh()
	show_start_card.call_deferred()


## P8-02: the "se cerró de golpe" question once per session after an unclean exit, else, also
## once, why the campaign played last doesn't open when it is from a newer build (doc 14 §5.1).
## Returns the card shown, or null.
func show_start_card() -> Window:
	if BugReport.crash_detected:
		BugReport.crash_detected = false
		return ReportCardScript.crash_prompt(self, _infos[_last - 1] if _last > 0 else {})
	var newest: int = SaveService.last_slot(_infos, true)
	if newest > 0 and _infos[newest - 1]["state"] == "newer" and not _newer_told:
		_newer_told = true
		return show_newer_save(newest)
	return null


func show_newer_save(slot: int) -> ConfirmationDialog:
	return ReportCardScript.newer_save_card(self, slot, int(_infos[slot - 1].get("version", 0)), func(): get_tree().quit())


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
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_bottom", 20)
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
	gap.custom_minimum_size = Vector2(0, 20)
	col.add_child(gap)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	var parts: Array = CardScript.new_card(false)
	var card: Control = parts[0]
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_menu = parts[1]
	_menu.add_theme_constant_override("separation", 8)
	row.add_child(card)
	_slot_col = VBoxContainer.new()
	_slot_col.name = "Slots"
	_slot_col.add_theme_constant_override("separation", 8)
	row.add_child(_slot_col)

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


## The menu and the slot cards from what is saved now. The keyboard focus goes to `focus_id`,
## or to the menu's first button.
func refresh(focus_id: String = "") -> void:
	_infos = slot_infos()
	_last = SaveService.last_slot(_infos)
	_buttons.clear()
	for box in [_menu, _slot_col]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	for id in menu_ids(has_save(), not OS.has_feature("web"), SaveService.another_round_open(_infos)):
		var b := _menu_button(id)
		_buttons[id] = b
		_menu.add_child(b)
	for info in _infos:
		var slot: int = int(info["slot"])
		var made: Dictionary = SlotCardScript.build(info, slot == _last)
		_slot_col.add_child(made["card"])
		for id in made["buttons"]:
			var b: Button = made["buttons"][id]
			_buttons["%s_%d" % [id, slot]] = b
			b.pressed.connect(_on_slot_button.bind(id, slot))
	if SaveService.legacy_waiting:
		var note := CardScript.label(tr("Hay otra partida en save.json, de una versión anterior. Al liberar un espacio, entra ahí la próxima vez que se abra el juego."), 13, CardScript.TEXT, true, SlotCardScript.WIDTH)
		note.name = "LegacyNote"
		note.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
		note.add_theme_constant_override("outline_size", 6)
		_slot_col.add_child(note)
	var first: Button = _buttons.get(focus_id, _buttons.get("continue", _buttons["new"]))
	first.grab_focus.call_deferred()


func _on_slot_button(id: String, slot: int) -> void:
	match id:
		"open":
			continue_requested.emit(slot)
		"new":
			new_campaign_requested.emit(slot)
		"why":
			show_newer_save(slot)
		"delete":
			confirm_delete(slot)


func _menu_button(id: String) -> Button:
	var b := Button.new()
	b.name = id.capitalize()
	b.custom_minimum_size = Vector2(300, 44)
	CardScript.set_font_size(b, 18)
	match id:
		"continue":
			b.text = tr("Continuar")
			b.tooltip_text = tr("Continuar la partida %d\n%s") % [_last, "\n".join([SlotCardScript.summary(_infos[_last - 1]), SlotCardScript.expedition(_infos[_last - 1])]).strip_edges()]
			b.pressed.connect(func(): continue_requested.emit(_last))
		"new":
			b.text = tr("Nueva campaña")
			b.tooltip_text = tr("Nueva campaña\n") + (tr("Empieza de cero en la partida %d.") % free_slot() if free_slot() > 0 else tr("Las tres partidas están ocupadas."))
			b.pressed.connect(_on_new)
		"round":
			b.text = tr("Otra vuelta")
			b.tooltip_text = tr("Otra vuelta\nUna campaña nueva con cláusulas que la hacen más dura. Para quien ya ganó una.")
			b.pressed.connect(show_round)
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


## The first empty slot, or 0.
func free_slot() -> int:
	for info in _infos:
		if info["state"] == "empty":
			return int(info["slot"])
	return 0


func _on_new() -> void:
	if free_slot() > 0:
		new_campaign_requested.emit(free_slot())
	else:
		show_slots_full()


## P9-12a: the clauses of an Otra vuelta, or why there is no room for it. Returns the card.
func show_round() -> AcceptDialog:
	if free_slot() == 0:
		return show_slots_full()
	return RoundCardScript.open(self, free_slot(), func(ids): another_round_requested.emit(free_slot(), ids))


## "Las tres partidas están ocupadas": nothing is overwritten; a slot has to be freed first.
func show_slots_full() -> AcceptDialog:
	var made: Array = SettingsCardScript.card_dialog(tr("Las tres partidas están ocupadas"), 400.0)
	made[0].name = "SlotsFull"
	made[1].add_child(CardScript.label(tr("Para empezar otra campaña hay que liberar un espacio: use Borrar en la partida que ya no quiera."), 14, CardScript.TEXT, true, 400.0))
	add_child(made[0])
	SettingsCardScript.popup(made[0])
	return made[0]


## "¿Borrar la partida 2?" card, with Cancelar focused; returns the dialog (tests confirm it).
func confirm_delete(slot: int) -> ConfirmationDialog:
	var info: Dictionary = _infos[slot - 1]
	var dlg := ConfirmationDialog.new()
	dlg.name = "ConfirmDelete"
	dlg.title = tr("¿Borrar la partida %d?") % slot
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(420, 0)
	col.add_theme_constant_override("separation", 8)
	var text: String = tr("No se puede abrir, pero los archivos dañados se guardan aparte en la carpeta del juego, por si se pueden rescatar.")
	match str(info["state"]):
		"ok":
			col.add_child(CardScript.label("\n".join([SlotCardScript.summary(info), SlotCardScript.expedition(info)]).strip_edges(), 15, CardScript.GOLD, true, 420.0))
			text = tr("Se borran la campaña y su respaldo. No se puede deshacer. Las otras partidas no se tocan.")
		"newer":
			text = tr("Deja libre este espacio. La partida se guarda aparte (save_%d.newer-v%d.json), por si instala la versión más nueva.") % [slot, info.get("version", 0)]
	col.add_child(CardScript.label(text, 14, CardScript.TEXT, true, 420.0))
	dlg.add_child(col)
	dlg.ok_button_text = tr("Borrar")
	dlg.cancel_button_text = tr("Cancelar")
	dlg.confirmed.connect(_delete.bind(slot))
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free())
	add_child(dlg)
	_popup_safe(dlg)
	return dlg


## Opens a card whose safe answer is Cancelar: Enter right away must not delete anything.
func _popup_safe(dlg: ConfirmationDialog) -> void:
	await SettingsCardScript.popup(dlg)
	if is_instance_valid(dlg) and dlg.visible:
		dlg.get_cancel_button().grab_focus()


func _delete(slot: int) -> void:
	if not slots_override.is_empty():
		slots_override[slot - 1] = {"slot": slot, "state": "empty"}
	elif not SaveService.delete_slot(slot):
		show_delete_failed(slot)
	refresh("new_%d" % slot)


func show_delete_failed(slot: int) -> AcceptDialog:
	var made: Array = SettingsCardScript.card_dialog(tr("No se pudo borrar"), 400.0)
	made[0].name = "DeleteFailed"
	made[1].add_child(CardScript.label(tr("Los archivos de la partida %d no se pudieron borrar o guardar aparte. Revise que haya espacio en el disco y que ningún otro programa los esté usando.") % slot, 14, CardScript.TEXT, true, 400.0))
	add_child(made[0])
	SettingsCardScript.popup(made[0])
	return made[0]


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
