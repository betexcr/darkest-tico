extends RefCounted

## The mission board of the hub (P9-10): the button in the bottom bar says where the party goes next and
## opens a card with this week's missions side by side and, under them, the boss hunt of every region (a
## closed one says how it opens). Each shows its objective, length, pay and recommended provisions at the
## chosen difficulty. `hub` = scripts/hacienda/hacienda_hub.gd. Rules: scripts/state/mission_state.gd.

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const ItemHoverScript := preload("res://scripts/ui/item_hover.gd")
const HintCardScript := preload("res://scripts/ui/hint_card.gd")

const CARD_WIDTH := 300.0
const BOSS_COLOR := Color(0.86, 0.36, 0.3)
const MISSION_COLOR := Color(0.95, 0.86, 0.42)
const PICKED := Color(0.62, 0.86, 0.52)
## Shown at least this tall; more scrolls (720 px screens, text size 1.3).
const MAX_HEIGHT := 560.0


## The hub's button: what is picked now and where, in two lines; everything else on hover. The hub fits
## the font to the width the bar leaves it (_fit_bars).
static func label_button(b: Button) -> void:
	var info: Dictionary = GameState.mission_info(GameState.selected_offer())
	b.text = "%s\n%s" % [headline(info), info["region"]]
	var tip: PackedStringArray = PackedStringArray([I18n.t("El encargo de la próxima expedición"), "%s — %s" % [headline(info), info["region"]],
		str(info["objective"]), rewards_text(info)])
	for d in GameState.RegionHazardsScript.describe(GameState.ExpeditionLoaderScript.load_region(str(info["path"]))):
		tip.append(I18n.t("Peligro: %s") % d)
	tip.append(I18n.t("Clic para ver los encargos de la semana."))
	b.tooltip_text = "\n".join(tip)


## A region's own dangers, for the hover of its cards ("" when it has none).
static func dangers(path: String) -> String:
	var list: PackedStringArray = GameState.RegionHazardsScript.describe(GameState.ExpeditionLoaderScript.load_region(path))
	return I18n.t("Peligros de la región") + "\n" + "\n".join(list) if not list.is_empty() else ""


static func headline(info: Dictionary) -> String:
	if bool(info["clears"]):
		return I18n.t("Vencer %s") % I18n.to_name(str(info["boss"])) if str(info["boss"]) != "" else str(info["name"])
	return str(info["name"])


static func rewards_text(info: Dictionary) -> String:
	if bool(info.get("per_floor", false)):
		return I18n.t("Primer piso: %s. Cada uno paga más que el anterior.") % rewards_text(info.merged({"per_floor": false}, true))
	var parts: PackedStringArray = PackedStringArray(["%d ₡" % int(info["colones"]), I18n.t("%d XP") % int(info["xp"])])
	if int(info["reliquias"]) > 0:
		parts.append(I18n.tn("%d Reliquia", "%d Reliquias", int(info["reliquias"])) % int(info["reliquias"]))
	if int(info["fragmentos"]) > 0:
		parts.append(I18n.tn("%d Fragmento", "%d Fragmentos", int(info["fragmentos"])) % int(info["fragmentos"]))
	return " · ".join(parts)


## The kit for doing just the mission: an icon and how many of each (green once the alforja has them).
static func provisions_row(offer: Dictionary, path: String) -> Control:
	var row := HFlowContainer.new()
	row.name = "Provisions"
	row.add_theme_constant_override("h_separation", 5)
	var head := CardScript.label(I18n.t("Provisiones:"), 12, CardScript.HINT, false)
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(head)
	var kit: Dictionary = GameState.mission_provisions(offer, path, "short")
	for id in kit:
		var have: int = GameState.item_count(str(id))
		var pic: Control = CardScript.picture("res://assets/items/%s.png" % id, 22.0)
		pic.tooltip_text = I18n.t("%s\nRecomendado: %d. En la alforja: %d.") % [GameState.get_item(str(id)).get("name", id), int(kit[id]), have]
		row.add_child(pic)
		var n := CardScript.label("×%d" % int(kit[id]), 13, CardScript.GOOD if have >= int(kit[id]) else CardScript.TEXT, false)
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		n.tooltip_text = pic.tooltip_text
		n.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(n)
	return row


# --- The board --------------------------------------------------------------------------

static func open(hub) -> AcceptDialog:
	var made: Array = hub._card_dialog(I18n.t("Encargos"), 0.0)
	var dlg: AcceptDialog = made[0]
	dlg.name = "MissionBoard"
	dlg.ok_button_text = I18n.t("Volver")
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	made[1].add_child(scroll)
	var col := VBoxContainer.new()
	col.name = "Col"
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	var width: float = CARD_WIDTH * 3 + 20.0
	col.custom_minimum_size = Vector2(width, 0)
	var pick := func(offer_id: String, path: String):
		GameState.select_mission(offer_id, path)
		dlg.hide()
		hub.mission_picked()
	HintCardScript.inline(col, "missions", width)
	# P9-12b: only once the campaign is won.
	if GameState.descent_open():
		col.add_child(CardScript.section(I18n.t("Debajo de todo")))
		col.add_child(_descent_row(pick, width))
		col.add_child(CardScript.rule())
	col.add_child(CardScript.section(I18n.t("Encargos de esta semana")))
	var row := HBoxContainer.new()
	row.name = "Offers"
	row.add_theme_constant_override("separation", 10)
	for o in GameState.mission_offers:
		row.add_child(_offer_card(o, pick))
	col.add_child(row)
	col.add_child(CardScript.rule())
	hub.QuestCardScript.board_rows(hub, dlg, col, width)  # P9-30
	col.add_child(CardScript.section(I18n.t("Jefes de región")))
	col.add_child(CardScript.label(I18n.t("Solo al vencer a su jefe se limpia una región, se abren las que siguen y aparecen los recuerdos del abuelo."), 12, CardScript.MUTED, true, width))
	for r in GameState.region_rows():
		col.add_child(_boss_row(r, pick, width))
	hub.add_child(dlg)
	hub._popup_card(dlg)
	_fit(scroll, col, dlg)
	return dlg


## Wrapped labels settle after a layout pass; then the board takes its height, up to what the screen has.
static func _fit(scroll: ScrollContainer, col: Control, dlg: AcceptDialog) -> void:
	scroll.custom_minimum_size = Vector2(col.custom_minimum_size.x + 14.0, MAX_HEIGHT)
	await scroll.get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.custom_minimum_size.y = minf(col.get_combined_minimum_size().y, MAX_HEIGHT)
		dlg.reset_size()
		dlg.popup_centered()


static func _frame(picked: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", CardScript.flat(Color(0.1, 0.08, 0.065), PICKED if picked else Color(CardScript.BORDER, 0.6), 2 if picked else 1, 5, 9))
	return card


static func _offer_card(o: Dictionary, pick: Callable) -> Control:
	var info: Dictionary = GameState.mission_info(o)
	var picked: bool = GameState.selected_offer() == o
	var card := _frame(picked)
	card.name = "Offer_" + str(o["id"])
	card.custom_minimum_size = Vector2(CARD_WIDTH, 0)
	card.tooltip_text = dangers(str(info["path"]))
	var inner: float = CARD_WIDTH - 20.0
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	card.add_child(col)
	col.add_child(CardScript.banner(str(info["picture"]), Vector2(inner, 68), MISSION_COLOR))
	col.add_child(CardScript.title_label(str(info["name"]), 17, inner))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 4)
	chips.add_child(CardScript.chip(str(info["region"]), CardScript.HINT))
	chips.add_child(CardScript.chip(I18n.t("%s: %d–%d cuartos") % [info["length"], int(info["rooms"][0]), int(info["rooms"][1])], MISSION_COLOR))
	col.add_child(chips)
	col.add_child(CardScript.label(str(info["text"]), 12, CardScript.MUTED.lightened(0.15), true, inner))
	col.add_child(CardScript.label(str(info["objective"]), 13, CardScript.TEXT, true, inner))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	col.add_child(CardScript.rule())
	col.add_child(CardScript.label(rewards_text(info), 14, CardScript.GOLD, true, inner))
	if str(info["reward_item"]) != "":
		col.add_child(_item_row(str(info["reward_item"])))
	col.add_child(provisions_row(o, ""))
	var b := _pick_button(picked)
	b.pressed.connect(func(): pick.call(str(o["id"]), ""))
	col.add_child(b)
	return card


## The piece that comes with the pay; hover for its card.
static func _item_row(id: String) -> Control:
	var hover = ItemHoverScript.new()
	hover.setup(id)
	hover.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hover.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(CardScript.picture("res://assets/items/%s.png" % id, 30.0))
	var nm := CardScript.label("+ " + str(GameState.get_item(id).get("name", id)), 13, CardScript.GOOD, false)
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nm)
	hover.add_child(row)
	return hover


static func _pick_button(picked: bool) -> Button:
	var b := Button.new()
	b.name = "Pick"
	b.text = I18n.t("Elegido") if picked else I18n.t("Escoger")
	b.disabled = picked
	CardScript.set_font_size(b, 14)
	b.tooltip_text = I18n.t("Este es el encargo de la próxima expedición.") if picked else I18n.t("Escoger este encargo para la próxima expedición.")
	return b


## El Pozo sin Fondo (P9-12b): what it is, what the first floor pays, the provisions and the mark to beat.
static func _descent_row(pick: Callable, width: float) -> Control:
	var offer: Dictionary = GameState.descent_offer()
	var info: Dictionary = GameState.mission_info(offer)
	var picked: bool = GameState.descent_picked()
	var card := _frame(picked)
	card.name = "Descent"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var pic: Control = CardScript.picture(str(info["picture"]), 84.0)
	pic.tooltip_text = "%s\n%s" % [info["name"], info["objective"]]
	row.add_child(pic)
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 2)
	row.add_child(mid)
	var inner: float = width - 268.0
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(CardScript.title_label(str(info["name"]), 17, 0.0))
	var best: Dictionary = GameState.descent_best()
	var mark: Control = CardScript.chip(I18n.t("Marca: piso %d") % int(best["floor"]) if not best.is_empty() else I18n.t("Sin marca"), MISSION_COLOR)
	mark.name = "Mark"
	mark.mouse_filter = Control.MOUSE_FILTER_STOP
	mark.tooltip_text = best_text(best)
	head.add_child(mark)
	mid.add_child(head)
	mid.add_child(CardScript.label(str(info["text"]), 12, CardScript.MUTED.lightened(0.15), true, inner))
	mid.add_child(CardScript.label(str(info["objective"]), 13, CardScript.TEXT, true, inner))
	mid.add_child(CardScript.label(rewards_text(info), 13, CardScript.GOLD, true, inner))
	mid.add_child(provisions_row(offer, ""))
	var b := _pick_button(picked)
	b.custom_minimum_size.x = 110.0
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func(): pick.call(str(offer["id"]), ""))
	row.add_child(b)
	return card


## Who holds the mark of the descent, for its chip's hover.
static func best_text(best: Dictionary) -> String:
	if best.is_empty():
		return I18n.t("Sin marca\nNadie ha llegado todavía a la escalera del primer piso.")
	var who: Array = (best.get("heroes", []) as Array).map(func(h): return str(h.get("name", "?")))
	return I18n.t("La marca: piso %d\nLa puso esta cuadrilla: %s. Se guarda aparte de las partidas.") % [int(best["floor"]), ", ".join(who)]


static func _boss_row(r: Dictionary, pick: Callable, width: float) -> Control:
	var open_region: bool = bool(r["unlocked"])
	var info: Dictionary = GameState.mission_info({}, str(r["path"]))
	var picked: bool = GameState.selected_offer().is_empty() and str(r["path"]) == GameState.selected_mission_region_path
	var card := _frame(picked)
	card.name = "Boss_" + str(r["id"])
	card.tooltip_text = dangers(str(r["path"])) if open_region else ""
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var pic: Control = CardScript.picture(str(info["picture"]) if open_region else "", 46.0)
	pic.tooltip_text = headline(info) if open_region else str(r["reason"])
	row.add_child(pic)
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 1)
	row.add_child(mid)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(CardScript.title_label((headline(info) + " — " if open_region else "") + str(r["name"]), 14, 0.0))
	if not open_region:
		head.add_child(CardScript.chip(I18n.t("Bloqueada"), Color(0.6, 0.57, 0.5)))
	elif bool(r["wip"]):
		head.add_child(CardScript.chip(I18n.t("En construcción"), Color(0.6, 0.57, 0.5)))
	elif GameState.is_region_cleared(str(r["id"])):
		head.add_child(CardScript.chip(I18n.t("Ya cayó"), PICKED))
	mid.add_child(head)
	var inner: float = width - 230.0
	if open_region:
		mid.add_child(CardScript.label(I18n.t("%d–%d cuartos · nivel %d · %s") % [int(info["rooms"][0]), int(info["rooms"][1]), int(info["level"]), rewards_text(info)], 13, CardScript.GOLD, true, inner))
		if str(r.get("act_intro", "")) != "":
			mid.add_child(CardScript.label(str(r["act_intro"]), 12, CardScript.MUTED.lightened(0.15), true, inner))
		mid.add_child(provisions_row({}, str(r["path"])))
		var b := _pick_button(picked)
		b.custom_minimum_size.x = 110.0
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): pick.call("", str(r["path"])))
		row.add_child(b)
	else:
		mid.add_child(CardScript.label(str(r["reason"]), 12, CardScript.MUTED.lightened(0.15), true, inner))
	return card
