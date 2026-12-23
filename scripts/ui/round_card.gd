extends RefCounted

## The card of an Otra vuelta (P9-12a, doc 04 §10): the notaries' clauses, ticked one by one, the
## Condena they add up to, and the best one so far. The title screen and the ending screen open it:
##   RoundCard.open(host, slot, func(ids): …)   # `slot` = the empty slot the campaign starts in
##   RoundCard.no_room(host)                    # the three slots are taken; nothing is deleted
## Each clause's CheckBox is named after its id (tests).

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const SettingsCardScript := preload("res://scripts/ui/settings_card.gd")
const ClausesScript := preload("res://scripts/domain/clauses.gd")
const StoryScript := preload("res://scripts/domain/story.gd")

const WIDTH := 860.0
const COLUMN := 416.0
## Room left on the screen for the window's title and buttons and the card's own texts.
const OTHER_PARTS := 300.0


static func open(host: Node, slot: int, on_start: Callable) -> ConfirmationDialog:
	var dlg := ConfirmationDialog.new()
	dlg.name = "RoundCard"
	dlg.title = I18n.t("Otra vuelta")
	dlg.ok_button_text = I18n.t("Empezar en la partida %d") % slot
	dlg.cancel_button_text = I18n.t("Cancelar")
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(WIDTH, 0)
	col.add_theme_constant_override("separation", 8)
	dlg.add_child(col)
	col.add_child(CardScript.label(I18n.t("Otro heredero encuentra la misma carta. Empieza de cero: sin sus héroes, sin sus colones y sin las mejoras. Los notarios proponen cláusulas nuevas; firme las que quiera, una por una. Cada una hace la campaña más dura y suma a la condena, y no se cambian después."), 14, CardScript.TEXT, true, WIDTH))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var signed: Array = []
	var total := CardScript.title_label("", 20, WIDTH)
	total.name = "Condena"
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var show_total := func(): total.text = I18n.t("Condena: %d de %d") % [ClausesScript.condena(signed), ClausesScript.max_condena()]
	for c in ClausesScript.all():
		grid.add_child(_clause(c, func(on: bool):
			signed.erase(str(c["id"]))
			if on:
				signed.append(str(c["id"]))
			show_total.call()))
	show_total.call()
	col.add_child(total)
	var best: String = best_line()
	if best != "":
		var l := CardScript.label(best, 13, CardScript.MUTED, true, WIDTH)
		l.name = "Best"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	dlg.confirmed.connect(func(): on_start.call(ClausesScript.clean(signed)))
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free())
	host.add_child(dlg)
	var screen: float = host.get_viewport().get_visible_rect().size.y
	scroll.custom_minimum_size = Vector2(WIDTH, clampf(grid.get_combined_minimum_size().y, 120.0, maxf(screen - CardScript.scaled(int(OTHER_PARTS)), 120.0)))
	SettingsCardScript.popup(dlg)
	return dlg


## One clause: its tick, name and level, and what it does; the notaries' line is the tooltip.
static func _clause(c: Dictionary, on_toggled: Callable) -> Control:
	var tip: String = "%s\n%s\n%s" % [c.get("name", ""), c.get("desc", ""), ClausesScript.effect_text(c)]
	var parts: Array = CardScript.new_card(false)
	var card: PanelContainer = parts[0]
	card.custom_minimum_size = Vector2(COLUMN, 0)
	card.tooltip_text = tip
	var box: VBoxContainer = parts[1]
	box.add_theme_constant_override("separation", 2)
	var head := HBoxContainer.new()
	box.add_child(head)
	var tick := CheckBox.new()
	tick.name = str(c.get("id", ""))
	tick.text = str(c.get("name", ""))
	tick.tooltip_text = tip
	tick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CardScript.set_font_size(tick, 16)
	tick.toggled.connect(on_toggled)
	head.add_child(tick)
	var lvl: int = int(c.get("level", 0))
	var chip: Control = CardScript.chip("+%d" % lvl, CardScript.BAD, 12)
	chip.tooltip_text = I18n.t("Condena\nLo que esta cláusula suma si la firma.")
	head.add_child(chip)
	box.add_child(CardScript.label(ClausesScript.effect_text(c), 13, CardScript.MUTED, true, COLUMN - 30.0))
	return card


## "Su condena más alta: 7 (La firma nueva, semana 54)" from the records; "" before the first win.
static func best_line() -> String:
	var best: Dictionary = ClausesScript.best_win(Records.get_record("wins", []))
	if best.is_empty():
		return ""
	var title: String = ""
	for e in StoryScript.finale().get("endings", []):
		if str(e.get("id", "")) == str(best.get("ending", "")):
			title = str(e.get("title", ""))
	return I18n.t("Su condena más alta: %d (%s, semana %d)") % [int(best.get("condena", 0)), title, int(best.get("week", 0))]


static func no_room(host: Node) -> AcceptDialog:
	var made: Array = SettingsCardScript.card_dialog(I18n.t("Las tres partidas están ocupadas"), 420.0)
	made[0].name = "SlotsFull"
	made[1].add_child(CardScript.label(I18n.t("Otra vuelta necesita una partida vacía, y no se borra ninguna sin que usted lo pida. Esta campaña ya quedó guardada: vuelva a la hacienda, salga al inicio, use Borrar en la partida que ya no quiera y escoja Otra vuelta ahí."), 14, CardScript.TEXT, true, 420.0))
	host.add_child(made[0])
	SettingsCardScript.popup(made[0])
	return made[0]
