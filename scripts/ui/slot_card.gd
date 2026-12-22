extends RefCounted

## One save slot as a card on the title screen (P9-80), in the item-card style: "Partida 2",
## its marks (la última, arco final, campaña ganada), week, colones, regions and the day it was
## last played, with its buttons on the right. Built from SaveService.slot_info; the title
## screen connects the buttons.
##   var made: Dictionary = SlotCard.build(info, is_last)   # {card, buttons: {id -> Button}}
## Button ids: "open" and "delete" (a campaign), "why" and "delete" (from a newer build),
## "delete" (unreadable), "new" (empty).

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const ClausesScript := preload("res://scripts/domain/clauses.gd")

const WIDTH := 700.0
const BUTTON_WIDTH := 170.0


static func build(info: Dictionary, is_last: bool = false) -> Dictionary:
	var slot: int = int(info["slot"])
	var state: String = str(info["state"])
	var parts: Array = CardScript.new_card(false)
	var card: PanelContainer = parts[0]
	card.name = "Slot%d" % slot
	card.custom_minimum_size = Vector2(WIDTH, 0)
	if state == "empty":
		card.add_theme_stylebox_override("panel", _box(Color(CardScript.BG, 0.85), CardScript.BORDER.darkened(0.45)))
	elif not is_last:
		card.add_theme_stylebox_override("panel", _box(CardScript.BG, CardScript.BORDER.darkened(0.25)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parts[1].add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(CardScript.title_label(I18n.t("Partida %d") % slot, 17, 0.0))
	for c in _chips(info, is_last):
		head.add_child(c)
	col.add_child(head)
	for l in lines(info):
		var text := CardScript.label(str(l), 13, CardScript.TEXT if col.get_child_count() == 1 else CardScript.MUTED, true, 0.0)
		col.add_child(text)
	var buttons: Dictionary = {}
	var side := VBoxContainer.new()
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_theme_constant_override("separation", 5)
	row.add_child(side)
	match state:
		"ok":
			buttons["open"] = _button(side, "Open", I18n.t("Continuar"), I18n.t("Continuar la partida %d\n%s") % [slot, summary(info)])
		"newer":
			buttons["why"] = _button(side, "Why", I18n.t("¿Por qué no abre?"), I18n.t("Partida de una versión más nueva\nCómo volver a jugarla."))
		"empty":
			buttons["new"] = _button(side, "New", I18n.t("Nueva campaña"), I18n.t("Nueva campaña en la partida %d\nLa hacienda del abuelo espera a su heredero.") % slot)
	if state != "empty":
		var del: Button = _button(side, "Delete", I18n.t("Borrar…"), I18n.t("Borrar la partida %d\nPregunta antes de borrar. Las otras partidas no se tocan.") % slot)
		del.add_theme_color_override("font_color", CardScript.BAD)
		buttons["delete"] = del
	return {"card": card, "buttons": buttons}


## The card's text under the title; the first line is the important one.
static func lines(info: Dictionary) -> Array:
	match str(info["state"]):
		"empty":
			return [I18n.t("Vacía.")]
		"broken":
			return [I18n.t("El archivo y su respaldo están dañados: no se puede abrir.")]
		"newer":
			return [I18n.t("Está a salvo, pero esta versión del juego no la puede abrir."), last_played(info)]
	var out: Array = [summary(info)]
	if expedition(info) != "":
		out.append(expedition(info))
	out.append(last_played(info))
	if bool(info.get("from_backup", false)):
		out.append(I18n.t("El archivo principal está dañado: se abre su respaldo."))
	return out


## "Semana 6 · 4200 ₡ · 2 de 5 regiones limpiadas"
static func summary(info: Dictionary) -> String:
	return I18n.t("Semana %d · %d ₡ · %d de %d regiones limpiadas") % [info.get("week", 1), info.get("colones", 0),
		info.get("regions_cleared", 0), info.get("regions_total", 0)]


## "En expedición: Bosque de los Espantos", or "" in the hacienda (P9-13).
static func expedition(info: Dictionary) -> String:
	if str(info.get("expedition", "")) == "":
		return ""
	return I18n.t("En expedición: %s") % GameState.expedition_place(info)


static func last_played(info: Dictionary) -> String:
	var t: int = int(info.get("saved_at", 0))
	if t <= 0:
		return I18n.t("Jugada en esta sesión")
	return I18n.t("Última vez: %s") % date_text(t)


## Local date and time, day first: "20/12/2026, 21:05".
static func date_text(unix: int) -> String:
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(unix + bias * 60)
	return "%02d/%02d/%d, %02d:%02d" % [d["day"], d["month"], d["year"], d["hour"], d["minute"]]


static func _chips(info: Dictionary, is_last: bool) -> Array:
	var out: Array = []
	if is_last:
		out.append(CardScript.chip(I18n.t("La última"), CardScript.GOLD))
	match str(info["state"]):
		"broken":
			out.append(CardScript.chip(I18n.t("Dañada"), CardScript.BAD, 10, CardScript.MARK_BAD))
		"newer":
			out.append(CardScript.chip(I18n.t("Versión más nueva"), CardScript.HINT))
		"ok":
			if bool(info.get("won", false)):
				out.append(CardScript.chip(I18n.t("Campaña ganada"), CardScript.GOOD, 10, CardScript.MARK_GOOD))
			elif bool(info.get("final_arc", false)):
				out.append(CardScript.chip(I18n.t("Portón abierto"), CardScript.HINT))
			if ClausesScript.condena(info.get("clauses", [])) > 0:
				out.append(clauses_chip(info["clauses"], 10))
	return out


## P9-12a: "Condena 7", with the signed clauses in its tooltip (also in the hub's banner).
static func clauses_chip(ids: Array, size: int) -> Control:
	var chip: Control = CardScript.chip(I18n.t("Condena %d") % ClausesScript.condena(ids), CardScript.BAD, size)
	chip.name = "ClausesChip"
	chip.tooltip_text = ClausesScript.tooltip(ids)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	return chip


static func _button(side: Control, node_name: String, text: String, tip: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(BUTTON_WIDTH, 0)
	CardScript.set_font_size(b, 15)
	side.add_child(b)
	return b


static func _box(bg: Color, edge: Color) -> StyleBoxFlat:
	var sb := CardScript.card_box(8)
	sb.bg_color = bg
	sb.border_color = edge
	return sb
