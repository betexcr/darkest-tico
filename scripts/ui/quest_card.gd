extends RefCounted

## A hero's own story in town (P9-30): the card that tells it (who, what they want, where, what it takes, and
## the button that picks its mission), the notice over the town while one is unread, the chip on the hero's
## card, the section of the hero sheet and the rows on the mission board. `hub` = scripts/hacienda/
## hacienda_hub.gd. Rules: scripts/domain/class_quests.gd; state: scripts/state/quest_state.gd.

const C := preload("res://scripts/ui/tooltip_card.gd")
const BoardScript := preload("res://scripts/hacienda/mission_board.gd")
const HintCardScript := preload("res://scripts/ui/hint_card.gd")
const ClassQuestsScript := preload("res://scripts/domain/class_quests.gd")

const HUE := Color(0.78, 0.55, 0.62)
const WIDTH := 600.0
const MAX_HEIGHT := 560.0


# --- What there is to say about a hero's story ------------------------------------------

## One line for a chip or a row: "" when the hero has no story yet.
static func status(h: Dictionary) -> String:
	if ClassQuestsScript.is_told(h):
		return I18n.t("Ya contó su historia")
	if not ClassQuestsScript.has_story(h):
		return ""
	var left: int = ClassQuestsScript.wait(h, GameState.week)
	return I18n.tn("Su historia espera %d semana", "Su historia espera %d semanas", left) % left if left > 0 else I18n.t("Tiene algo que contar")


static func chip(h: Dictionary) -> Control:
	var text: String = status(h)
	if text == "":
		return null
	var out: Control = C.chip(text, HUE)
	out.tooltip_text = "%s\n%s" % [str(ClassQuestsScript.of_class(str(h["hero_id"]))["mission"]["name"]), I18n.t("La historia de %s. Se lee en su ficha o en los encargos.") % h.get("name", "?")]
	out.mouse_filter = Control.MOUSE_FILTER_STOP
	return out


static func _filled(text: String, h: Dictionary) -> String:
	return ClassQuestsScript.fill(text, str(h.get("name", "?")), str(h.get("sex", "m")))


# --- The card ---------------------------------------------------------------------------

static func open(hub, h: Dictionary) -> AcceptDialog:
	var q: Dictionary = ClassQuestsScript.of_class(str(h.get("hero_id", "")))
	var st: Dictionary = ClassQuestsScript.state(h)
	st["seen"] = true
	var made: Array = hub._card_dialog(I18n.t("La historia de %s") % h.get("name", "?"), 0.0)
	var dlg: AcceptDialog = made[0]
	dlg.name = "QuestCard"
	dlg.ok_button_text = I18n.t("Volver")
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	made[1].add_child(scroll)
	var col := VBoxContainer.new()
	col.name = "Col"
	col.custom_minimum_size = Vector2(WIDTH, 0)
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	HintCardScript.inline(col, "quest", WIDTH)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.add_child(C.picture(GameState.portrait_path(h), 120.0))
	var titles := VBoxContainer.new()
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_theme_constant_override("separation", 4)
	titles.add_child(C.title_label(str(q["mission"]["name"]), 21, WIDTH - 140.0))
	titles.add_child(C.label("%s · %s" % [h.get("name", "?"), h.get("class_name", "")], 13, C.MUTED, false))
	var mark: Control = chip(h)
	if mark != null:
		mark.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		titles.add_child(mark)
	top.add_child(titles)
	col.add_child(top)
	col.add_child(C.label(_filled(str(q["text"]), h), 14, C.TEXT, true, WIDTH))
	if ClassQuestsScript.is_told(h):
		_told(col, h, q)
	else:
		_to_do(hub, dlg, col, h, q)
	hub.add_child(dlg)
	hub._popup_card(dlg)
	_fit(scroll, col, dlg)
	hub.refresh_quests()
	return dlg


static func _told(col: Control, h: Dictionary, q: Dictionary) -> void:
	var e: Dictionary = q["endings"][str(h["quest"]["ending"])]
	col.add_child(C.rule())
	col.add_child(C.section(I18n.t("Cómo terminó")))
	col.add_child(C.label(_filled(str(e["text"]), h), 13, C.MUTED.lightened(0.15), true, WIDTH))
	col.add_child(C.label(_filled(str(e["after"]), h), 14, C.TEXT, true, WIDTH))
	col.add_child(BoardScript._item_row(str(e["item"])))
	if str(h["quest"]["owed"]) != "":
		col.add_child(C.label(I18n.t("No cupo en la alforja: se le entrega la semana que haya campo."), 12, C.HINT, true, WIDTH))


static func _to_do(hub, dlg: AcceptDialog, col: Control, h: Dictionary, q: Dictionary) -> void:
	var offer: Dictionary = ClassQuestsScript.offer(h)
	var info: Dictionary = GameState.mission_info(offer)
	if int(h["quest"]["tries"]) > 0:
		col.add_child(C.label(_filled(str(q["again"]), h), 13, C.MUTED.lightened(0.15), true, WIDTH))
	col.add_child(C.rule())
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_child(C.chip(str(info["region"]), C.HINT))
	chips.add_child(C.chip(I18n.t("%s: %d–%d cuartos") % [info["length"], int(info["rooms"][0]), int(info["rooms"][1])], BoardScript.MISSION_COLOR))
	col.add_child(chips)
	col.add_child(C.label(str(info["objective"]), 14, C.TEXT, true, WIDTH))
	col.add_child(C.label(I18n.t("Al final hay que escoger, y cada final deja un recuerdo distinto que solo su oficio puede llevar. Si %s muere, la historia muere también; si se quedan a medias, se vuelve a intentar unas semanas después.") % h.get("name", "?"), 12, C.MUTED.lightened(0.15), true, WIDTH))
	col.add_child(C.label(BoardScript.rewards_text(info), 14, C.GOLD, true, WIDTH))
	col.add_child(BoardScript.provisions_row(offer, ""))
	var why: String = GameState.quest_block_reason(h)
	if why != "":
		col.add_child(C.label(why, 13, C.HINT, true, WIDTH))
		return
	# In the dialog's own row, so it is always in sight.
	var b: Button = dlg.add_button(I18n.t("Acompañar a %s") % h.get("name", "?"), true)
	b.name = "Pick"
	b.disabled = _picked(h)
	b.tooltip_text = I18n.t("Este es el encargo de la próxima expedición.") if b.disabled else I18n.t("Escoger este encargo para la próxima expedición.")
	b.pressed.connect(func():
		dlg.hide()
		pick(hub, h))


static func _picked(h: Dictionary) -> bool:
	return int(GameState.selected_offer().get("hero", 0)) == int(h.get("uid", -1))


static func _pick_button(h: Dictionary) -> Button:
	var b: Button = BoardScript._pick_button(_picked(h))
	if not b.disabled:
		b.text = I18n.t("Acompañar a %s") % h.get("name", "?")
	return b


## Picks the hero's mission and says in the hub what is still missing for it.
static func pick(hub, h: Dictionary) -> void:
	var why: String = GameState.pick_quest(h)
	hub.mission_picked()
	hub._say(why if why != "" else I18n.t("La próxima salida es la de %s.") % h.get("name", "?"))


static func _fit(scroll: ScrollContainer, col: Control, dlg: AcceptDialog) -> void:
	scroll.custom_minimum_size = Vector2(WIDTH + 14.0, MAX_HEIGHT)
	await scroll.get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.custom_minimum_size.y = minf(col.get_combined_minimum_size().y, MAX_HEIGHT)
		dlg.reset_size()
		dlg.popup_centered()


# --- In other screens -------------------------------------------------------------------

## The hero sheet's section, with the button that opens the card; null while there is no story.
static func sheet_section(hub, dlg: AcceptDialog, h: Dictionary) -> Control:
	var text: String = status(h)
	if text == "":
		return null
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.add_child(C.section(I18n.t("Su historia")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := C.label("%s — %s" % [ClassQuestsScript.of_class(str(h["hero_id"]))["mission"]["name"], text], 13, C.TEXT, true, 0.0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(_read_button(hub, dlg, h))
	col.add_child(row)
	return col


static func _read_button(hub, dlg: AcceptDialog, h: Dictionary) -> Button:
	var b := Button.new()
	b.name = "ReadStory"
	b.text = I18n.t("Leer")
	C.set_font_size(b, 14)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = I18n.t("La historia de %s") % h.get("name", "?")
	b.pressed.connect(func():
		dlg.hide()
		# Deferred: one exclusive window at a time.
		(func(): open(hub, h)).call_deferred())
	return b


## The mission board's rows: one per hero with a story to live, first those that can start now.
static func board_rows(hub, dlg: AcceptDialog, col: Control, width: float) -> void:
	var list: Array = GameState.roster.filter(func(h): return ClassQuestsScript.has_story(h))
	if list.is_empty():
		return
	list.sort_custom(func(a, b): return ClassQuestsScript.wait(a, GameState.week) < ClassQuestsScript.wait(b, GameState.week))
	col.add_child(C.section(I18n.t("Historias de la cuadrilla")))
	for h in list:
		var card: PanelContainer = BoardScript._frame(_picked(h))
		card.name = "Quest_%d" % int(h["uid"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var pic: Control = C.picture(GameState.portrait_path(h), 46.0)
		pic.tooltip_text = "%s — %s" % [h.get("name", "?"), h.get("class_name", "")]
		row.add_child(pic)
		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid.add_theme_constant_override("separation", 1)
		var info: Dictionary = GameState.mission_info(ClassQuestsScript.offer(h))
		mid.add_child(C.title_label("%s — %s" % [info["name"], h.get("name", "?")], 14, 0.0))
		mid.add_child(C.label("%s · %s · %s" % [info["region"], info["length"], BoardScript.rewards_text(info)], 13, C.GOLD, true, width - 320.0))
		var why: String = GameState.quest_block_reason(h)
		if why != "":
			mid.add_child(C.label(why, 12, C.HINT, true, width - 320.0))
		row.add_child(mid)
		row.add_child(_read_button(hub, dlg, h))
		if why == "":
			var b: Button = _pick_button(h)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.pressed.connect(func():
				dlg.hide()
				pick(hub, h))
			row.add_child(b)
		col.add_child(card)
	col.add_child(C.rule())
