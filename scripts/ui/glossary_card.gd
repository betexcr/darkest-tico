extends PanelContainer

## In-game glossary (P7-03): a searchable card with a category list, the entries of the
## chosen category (or the search results) and the chosen entry's detail. Shared by the hub
## banner, the map and combat through `scripts/ui/glossary_button.gd` ("?" button, F1).
##
## Entries come from two places (data/glossary.json `_doc` has the shape):
##   - generated from data: statuses (statuses.json), elements (GameState.ELEMENT_NAMES),
##     enemy families (enemies.json), difficulties (progression.json), Luz tiers
##     (balance.json light.tiers) and buildings (town.json + upgrades.json);
##   - written by hand in data/glossary.json, where {balance.path} placeholders are read from
##     balance.json at runtime (never a number copied by hand).
## tools/validate_data.py mirrors the generated ids to check `see` links and coverage.
##
## Static helpers (`entries`, `search`, `entry`, …) need no node; `open(host)` shows the card
## in a dialog.

const C := preload("res://scripts/ui/tooltip_card.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")

const DATA_PATH := "res://data/glossary.json"
const ArenaScript := preload("res://scripts/domain/arena.gd")
const CombosScript := preload("res://scripts/domain/combos.gd")
const STATUSES_PATH := "res://data/statuses.json"
const ENEMIES_PATH := "res://data/enemies.json"
const PROGRESSION_PATH := "res://data/progression.json"
const TOWN_PATH := "res://data/town.json"
const UPGRADES_PATH := "res://data/upgrades.json"
## {balance.path} or {balance.path%} (a 0-1 chance shown as a percent).
const PLACEHOLDER := "\\{([a-z_]+(?:\\.[a-z_]+)+)(%?)\\}"
## Family examples shown on a family entry.
const FAMILY_EXAMPLES := 4
const LIST_W := 200.0
const DETAIL_W := 400.0
const BODY_H := 430.0
const DIALOG_META := "glossary_dialog"

static var _entries: Array = []
static var _by_id: Dictionary = {}
static var _data: Dictionary = {}

var _search: LineEdit
var _cat_box: VBoxContainer
var _list_box: VBoxContainer
var _list_scroll: ScrollContainer
var _detail: VBoxContainer
var _detail_scroll: ScrollContainer
var _cat_buttons: Dictionary = {}
var _category: String = ""
var _selected: String = ""
## Ids in the entry list, in order (tests and keyboard use them).
var shown_ids: Array = []


# --- Data ---------------------------------------------------------------------------------

static func data() -> Dictionary:
	if _data.is_empty():
		var d = _load(DATA_PATH)
		_data = I18n.keep(d, DATA_PATH, "glossary") if d is Dictionary else {}  # P7-05b
	return _data


static func _load(path: String):
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("glossary: cannot open %s" % path)
		return null
	return JSON.parse_string(f.get_as_text())


## A data file read for one build of the card, its texts in the current language (P7-05b).
static func _load_shown(path: String):
	return I18n.localize(_load(path), path)


## [{id, name}] in display order.
static func categories() -> Array:
	return data().get("categories", [])


static func category_name(id: String) -> String:
	for c in categories():
		if str(c.get("id", "")) == id:
			return str(c.get("name", id))
	return id


## Every entry, generated ones first in each category, then the hand-written ones. Each is
## {id, category, title, text, bullets: [String | {text, tone}], see: [id], chip?, chip_color?}.
static func entries() -> Array:
	if _entries.is_empty():
		_build_entries()
	return _entries


static func entry(id: String) -> Dictionary:
	entries()
	return _by_id.get(id, {})


static func in_category(category: String) -> Array:
	return entries().filter(func(e): return str(e["category"]) == category)


## Entries matching `query` (accents and case ignored): title starts with it, then title
## contains it, then the body does.
static func search(query: String) -> Array:
	var q: String = fold(query.strip_edges())
	if q == "":
		return []
	var starts: Array = []
	var inside: Array = []
	var body: Array = []
	for e in entries():
		var t: String = fold(str(e["title"]))
		if t.begins_with(q):
			starts.append(e)
		elif t.contains(q):
			inside.append(e)
		elif fold(_body_text(e)).contains(q):
			body.append(e)
	return starts + inside + body


static func _body_text(e: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray([str(e.get("text", "")), str(e.get("chip", ""))])
	for b in e.get("bullets", []):
		parts.append(str(b.get("text", "")) if b is Dictionary else str(b))
	return " ".join(parts)


## Lower case without accents, for search.
static func fold(s: String) -> String:
	var out: String = s.to_lower()
	for pair in [["á", "a"], ["é", "e"], ["í", "i"], ["ó", "o"], ["ú", "u"], ["ü", "u"], ["ñ", "n"]]:
		out = out.replace(pair[0], pair[1])
	return out


## Replaces {balance.path} / {balance.path%} with the live balance.json number.
static func fill(text: String) -> String:
	var re := RegEx.new()
	re.compile(PLACEHOLDER)
	var out: String = text
	for m in re.search_all(text):
		var v: float = BalanceScript.num(m.get_string(1))
		var shown: String = ("%d%%" % int(round(v * 100.0))) if m.get_string(2) == "%" else number(v)
		out = out.replace(m.get_string(0), shown)
	return out


## 4 -> "4", 1.5 -> "1,5" (Costa Rican decimal comma).
static func number(v: float) -> String:
	if is_equal_approx(v, round(v)):
		return str(int(round(v)))
	return ("%.2f" % v).rstrip("0").replace(".", ",")


static func _build_entries() -> void:
	_entries = []
	_by_id = {}
	var gen: Dictionary = data().get("generated", {})
	var out: Array = []
	out.append_array(_status_entries(str(gen.get("statuses", ""))))
	out.append_array(_element_entries(str(gen.get("elements", ""))))
	out.append_array(_family_entries(str(gen.get("families", ""))))
	out.append_array(_difficulty_entries(str(gen.get("difficulties", ""))))
	out.append_array(_light_entries(str(gen.get("light", ""))))
	out.append_array(_building_entries(str(gen.get("buildings", ""))))
	for e in out:
		_by_id[e["id"]] = e
	# Hand entries: a generated id adds to that entry; a new id is its own entry.
	for h in data().get("entries", []):
		var id: String = str(h.get("id", ""))
		var bullets: Array = []
		for b in h.get("bullets", []):
			bullets.append(_fill_bullet(b))
		if id == "lugares":  # P9-22: every place with its rules
			for a in ArenaScript.all():
				bullets.append("%s: %s" % [a.get("name", "?"), "; ".join(ArenaScript.lines(a, func(el): return I18n.t(str(GameState.ELEMENT_NAMES.get(el, el)))))])
		if id == "combos":  # P9-20: every combo, from its data
			bullets.append_array(CombosScript.glossary_lines(func(s): return str(GameState.get_skill(s).get("name", s))))
		if _by_id.has(id):
			var e: Dictionary = _by_id[id]
			if str(h.get("text", "")) != "":
				e["text"] = (str(e["text"]) + "\n\n" + fill(str(h["text"]))).strip_edges()
			e["bullets"].append_array(bullets)
			for s in h.get("see", []):
				if not e["see"].has(s):
					e["see"].append(s)
			continue
		var made := {"id": id, "category": str(h.get("category", "")), "title": str(h.get("title", id)),
			"text": fill(str(h.get("text", ""))), "bullets": bullets, "see": (h.get("see", []) as Array).duplicate()}
		out.append(made)
		_by_id[id] = made
	# Group by category, in the order of `categories`; inside one, hand entries that explain
	# the whole category (same id as the category) come first.
	for c in categories():
		var cid: String = str(c.get("id", ""))
		var group: Array = out.filter(func(e): return str(e["category"]) == cid)
		var lead: Array = group.filter(func(e): return str(e["id"]) == cid)
		_entries.append_array(lead)
		_entries.append_array(group.filter(func(e): return str(e["id"]) != cid))


static func _fill_bullet(b):
	if b is Dictionary:
		var d: Dictionary = (b as Dictionary).duplicate()
		d["text"] = fill(str(d.get("text", "")))
		return d
	return fill(str(b))


static func _status_entries(category: String) -> Array:
	var out: Array = []
	var raw = _load_shown(STATUSES_PATH)
	if category == "" or not raw is Dictionary:
		return out
	var sts: Dictionary = raw.get("statuses", {})
	for sid in sts:
		var s: Dictionary = sts[sid]
		var good: bool = str(s.get("kind", "")) == "positive"
		var bullets: Array = []
		if bool(s.get("stacks", false)):
			bullets.append(I18n.t("Se acumula: cada aplicación nueva se suma a la anterior."))
		if bool(s.get("irresistible", false)):
			bullets.append(I18n.t("No se puede resistir."))
		var see: Array = []
		if str(s.get("resist", "")) == "movimiento":
			bullets.append(I18n.t("Se resiste con Empujones."))
			see.append("empujones")
		out.append({"id": "status_" + str(sid), "category": category, "title": str(s.get("name", sid)),
			"text": str(s.get("description", "")), "bullets": bullets, "see": see,
			"chip": I18n.t("Bueno") if good else I18n.t("Malo"), "chip_color": Color.html(str(s.get("color", "#888888")))})
	return out


static func _element_entries(category: String) -> Array:
	var out: Array = []
	if category == "":
		return out
	var texts: Dictionary = data().get("element_text", {})
	for el in GameState.ELEMENT_NAMES:
		out.append({"id": "element_" + str(el), "category": category, "title": str(I18n.t(str(GameState.ELEMENT_NAMES[el]))),
			"text": str(texts.get(el, "")), "bullets": [], "see": ["elementos", "lentes"],
			"chip": I18n.t("Elemento"), "chip_color": C.HINT})
	return out


static func _family_entries(category: String) -> Array:
	var out: Array = []
	var raw = _load_shown(ENEMIES_PATH)
	if category == "" or not raw is Dictionary:
		return out
	var texts: Dictionary = data().get("family_text", {})
	var fams: Dictionary = raw.get("families", {})
	var enemies: Dictionary = raw.get("enemies", {})
	for fid in fams:
		var names: PackedStringArray = PackedStringArray()
		for eid in enemies:
			var en: Dictionary = enemies[eid]
			# Bosses (phases / tiers) are left out of the examples.
			if str(en.get("family", "")) == fid and not en.has("phases") and not en.has("tiers") and names.size() < FAMILY_EXAMPLES:
				names.append(str(en.get("name", eid)))
		var text: String = str(texts.get(fid, ""))
		if not names.is_empty():
			text += I18n.t("\n\nPor ejemplo: %s.") % ", ".join(names)
		out.append({"id": "family_" + str(fid), "category": category, "title": str(fams[fid]),
			"text": text, "bullets": [], "see": ["elementos", "enemigos_grandes"],
			"chip": I18n.t("Familia"), "chip_color": C.BAD})
	return out


static func _difficulty_entries(category: String) -> Array:
	var out: Array = []
	var raw = _load_shown(PROGRESSION_PATH)
	if category == "" or not raw is Dictionary:
		return out
	for d in raw.get("difficulties", []):
		var lo: int = int(d.get("min_level", 0))
		var hi: int = int(d.get("max_level", 0))
		var text: String = I18n.t("Para héroes de resolución %d a %d (%s a %s), antes de sumar el nivel de la región.") % [
			lo, hi, ResolveSystemScript.level_name(lo), ResolveSystemScript.level_name(hi)]
		var bullets: Array = [
			{"text": I18n.t("Enemigos: ×%s de vida y ×%s de daño") % [number(float(d.get("enemy_hp", 1))), number(float(d.get("enemy_dmg", 1)))], "tone": "bad" if float(d.get("enemy_hp", 1)) > 1.0 else ""},
			{"text": I18n.t("Paga: ×%s") % number(float(d.get("reward", 1))), "tone": "good" if float(d.get("reward", 1)) > 1.0 else ""},
			I18n.t("Reliquias al cumplir el encargo: %d") % int(d.get("reliquias", 0)),
		]
		if int(d.get("fragmentos", 0)) > 0:
			bullets.append(I18n.t("Fragmentos Infernales del jefe: %d") % int(d["fragmentos"]))
		out.append({"id": "dificultad_" + str(d.get("id", "")), "category": category, "title": str(d.get("name", "")),
			"text": text, "bullets": bullets, "see": ["dificultad", "resolucion"],
			"chip": I18n.t("Dificultad"), "chip_color": C.BORDER})
	return out


static func _light_entries(category: String) -> Array:
	var out: Array = []
	if category == "":
		return out
	var tiers: Array = BalanceScript.arr("light.tiers")
	var top: int = BalanceScript.int_of("light.max")
	for i in tiers.size():
		var t: Dictionary = tiers[i]
		var lo: int = int(t.get("min", 0))
		var hi: int = top if i == 0 else int(tiers[i - 1].get("min", 0)) - 1
		var bullets: Array = []
		# [key, text, good when positive]
		for row in [["hero_accuracy", I18n.t("%+d de precisión de los héroes"), true],
				["enemy_dmg_pct", I18n.t("%+d%% de daño de los enemigos"), false],
				["enemy_crit", I18n.t("%+d de crítico de los enemigos"), false],
				["stress_pct", I18n.t("%+d%% de estrés en las peleas"), false],
				["loot_pct", I18n.t("%+d%% de plata en peleas y curiosidades"), true],
				["party_surprised_pct", I18n.t("%d%% de que sorprendan a la cuadrilla"), false],
				["enemies_surprised_pct", I18n.t("%d%% de sorprender a los enemigos"), true],
				["trap_pct", I18n.t("%+d para desarmar trampas"), true]]:
			var v: int = int(t.get(row[0], 0))
			if v != 0:
				bullets.append({"text": row[1] % v, "tone": "good" if (v > 0) == bool(row[2]) else "bad"})
		var ms: int = int(t.get("move_stress", 0))
		if ms > 0:
			var who: String = I18n.t("a toda la cuadrilla") if bool(t.get("move_stress_all", false)) else I18n.t("a un héroe al azar")
			bullets.append({"text": I18n.t("+%d de estrés %s en cada paso") % [ms, who], "tone": "bad"})
		if bool(t.get("low", false)):
			bullets.append({"text": I18n.t("Cuenta como poca luz para la emboscada de la fogata"), "tone": "bad"})
		var range_text: String = (I18n.t("Luz %d") % lo) if lo == hi else (I18n.t("Luz %d a %d") % [lo, hi])
		out.append({"id": "luz_" + str(t.get("id", "")), "category": category, "title": str(t.get("name", "")),
			"text": range_text + ".", "bullets": bullets, "see": ["luz"],
			"chip": I18n.t("Nivel de Luz"), "chip_color": C.GOLD})
	return out


static func _building_entries(category: String) -> Array:
	var out: Array = []
	var town = _load_shown(TOWN_PATH)
	var ups = _load_shown(UPGRADES_PATH)
	if category == "" or not town is Dictionary:
		return out
	var tracks: Dictionary = ups.get("buildings", {}) if ups is Dictionary else {}
	for b in town.get("buildings", []):
		var bid: String = str(b.get("id", ""))
		var bullets: Array = []
		for tr in tracks.get(bid, []):
			bullets.append(I18n.t("Mejora · %s: %s") % [tr.get("name", ""), tr.get("desc", "")])
		out.append({"id": "building_" + bid, "category": category, "title": str(b.get("name", bid)),
			"text": str(b.get("text", "")), "bullets": bullets, "see": ["reliquias"],
			"chip": I18n.t("Edificio"), "chip_color": C.BORDER})
	return out


# --- Card ---------------------------------------------------------------------------------

## Shows the glossary in a dialog over `host` (a second call while it is open closes it).
## `start` may be a category id or an entry id.
static func open(host: Node, start: String = "") -> AcceptDialog:
	var old = host.get_meta(DIALOG_META, null) if host.has_meta(DIALOG_META) else null
	if is_instance_valid(old) and old is AcceptDialog and not old.is_queued_for_deletion():
		old.hide()
		return null
	var dlg := AcceptDialog.new()
	dlg.name = "Glosario"
	dlg.title = I18n.t("Glosario")
	dlg.ok_button_text = I18n.t("Cerrar")
	var card = (load("res://scripts/ui/glossary_card.gd") as GDScript).new()
	dlg.add_child(card)
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free()
	)
	host.set_meta(DIALOG_META, dlg)
	host.add_child(dlg)
	card.go_to(start)
	dlg.popup_centered()
	card.focus_search.call_deferred()
	return dlg


func _init() -> void:
	name = "GlossaryCard"
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_to_group("pad_tabs")  # P9-81: LB / RB change the category
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(C.label(tr("Buscar"), 13, C.MUTED, false))
	_search = LineEdit.new()
	_search.name = "Search"
	_search.placeholder_text = tr("Sangrado, Luz, Reliquias…")
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for st in [["normal", C.BORDER.darkened(0.3)], ["focus", C.GOLD]]:
		var box := C.flat(Color(0.05, 0.04, 0.035), st[1], 1, 4, 6)
		box.content_margin_left = 10
		_search.add_theme_stylebox_override(st[0], box)
	_search.add_theme_color_override("font_color", C.TEXT)
	_search.add_theme_color_override("font_placeholder_color", Color(C.MUTED, 0.7))
	_search.add_theme_color_override("caret_color", C.GOLD)
	_search.text_changed.connect(func(_t: String): _refresh_list())
	_search.text_submitted.connect(func(_t: String):
		if not shown_ids.is_empty():
			show_entry(str(shown_ids[0]))
	)
	head.add_child(_search)
	var keys: Label = C.label(tr("F1 abre y cierra"), 11, C.HINT, false)
	keys.modulate.a = 0.0 if Gamepad.active else 1.0
	head.add_child(keys)
	col.add_child(head)
	col.add_child(C.rule())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.custom_minimum_size = Vector2(0, BODY_H)
	col.add_child(body)
	_cat_box = VBoxContainer.new()
	_cat_box.name = "Categories"
	_cat_box.add_theme_constant_override("separation", 4)
	_cat_box.custom_minimum_size = Vector2(150, 0)
	var group := ButtonGroup.new()
	group.allow_unpress = true
	for c in categories():
		var cid: String = str(c.get("id", ""))
		var b := Button.new()
		b.text = str(c.get("name", cid))
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		C.set_font_size(b, 13)
		b.pressed.connect(func(): _pick_category(cid))
		_cat_box.add_child(b)
		_cat_buttons[cid] = b
	body.add_child(_cat_box)
	_list_scroll = ScrollContainer.new()
	_list_scroll.custom_minimum_size = Vector2(LIST_W, 0)
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_box = VBoxContainer.new()
	_list_box.name = "Entries"
	_list_box.add_theme_constant_override("separation", 2)
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_scroll.add_child(_list_box)
	body.add_child(_list_scroll)
	body.add_child(_vrule())
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.custom_minimum_size = Vector2(DETAIL_W + 14.0, 0)
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail = VBoxContainer.new()
	_detail.name = "Detail"
	_detail.add_theme_constant_override("separation", 7)
	_detail_scroll.add_child(_detail)
	body.add_child(_detail_scroll)
	var cats: Array = categories()
	go_to(str(cats[0].get("id", "")) if not cats.is_empty() else "")


static func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


static func _vrule() -> Control:
	var r := ColorRect.new()
	r.color = Color(C.BORDER, 0.35)
	r.custom_minimum_size = Vector2(1, 0)
	return r


## F1 inside the dialog closes it (the dialog's own window gets the key, not the screen).
func _shortcut_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F1:
		var w := get_window()
		if w is AcceptDialog:
			w.hide()
			get_viewport().set_input_as_handled()


func pad_tab(step: int) -> void:
	var cids: Array = _cat_buttons.keys()
	_pick_category(str(cids[posmod(cids.find(_category) + step, cids.size())]))
	_focus_entry()


## The pad starts on the shown entry (the search field is for typing).
func _focus_entry() -> void:
	for b in _list_box.get_children():
		if b is Button and str(b.get_meta("entry_id", "")) == _selected:
			b.grab_focus()


func focus_search() -> void:
	if Gamepad.active and is_inside_tree():
		_focus_entry()
		return
	if is_instance_valid(_search) and _search.is_inside_tree():
		_search.grab_focus()


## Opens a category (its first entry) or an entry by id; "" keeps the current view.
func go_to(id: String) -> void:
	if id == "":
		return
	if _cat_buttons.has(id):
		_pick_category(id)
		return
	var e: Dictionary = entry(id)
	if not e.is_empty():
		_pick_category(str(e["category"]), id)


## Types into the search field (tests use it too).
func search_text(query: String) -> void:
	_search.text = query
	_refresh_list()


func _pick_category(cid: String, select: String = "") -> void:
	_category = cid
	if _search.text != "":
		_search.text = ""
	for k in _cat_buttons:
		_cat_buttons[k].set_pressed_no_signal(k == cid)
	_refresh_list(select)


func _refresh_list(select: String = "") -> void:
	_clear(_list_box)
	var q: String = _search.text.strip_edges()
	var list: Array = search(q) if q != "" else in_category(_category)
	if q != "":
		for k in _cat_buttons:
			_cat_buttons[k].set_pressed_no_signal(false)
		_list_box.add_child(C.section(tr_n("%d resultado", "%d resultados", list.size()) % list.size()))
	shown_ids = list.map(func(e): return str(e["id"]))
	var group := ButtonGroup.new()
	for e in list:
		var eid: String = str(e["id"])
		var b := Button.new()
		b.text = str(e["title"])
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.custom_minimum_size = Vector2(LIST_W - 14.0, 0)
		C.set_font_size(b, 13)
		if q != "":
			b.tooltip_text = category_name(str(e["category"]))
		b.pressed.connect(func(): show_entry(eid))
		# P9-81: with the pad, moving through the list reads it (as the Archivo does).
		b.focus_entered.connect(func(): if Gamepad.active: show_entry(eid))
		b.set_meta("entry_id", eid)
		_list_box.add_child(b)
	if list.is_empty():
		_list_box.add_child(C.label(tr("Nada con «%s».") % q if q != "" else tr("Nada aquí todavía."), 12, C.MUTED, true, LIST_W - 14.0))
		_show_detail({})
		return
	var want: String = select if shown_ids.has(select) else str(shown_ids[0])
	show_entry(want)


## Shows one entry in the detail column and marks it in the list.
func show_entry(id: String) -> void:
	_selected = id
	for b in _list_box.get_children():
		if b is Button:
			b.set_pressed_no_signal(str(b.get_meta("entry_id", "")) == id)
	_show_detail(entry(id))


func selected_id() -> String:
	return _selected


func _show_detail(e: Dictionary) -> void:
	_clear(_detail)
	if e.is_empty():
		return
	_detail.add_child(C.title_label(str(e["title"]), 19, DETAIL_W))
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	if str(e.get("chip", "")) != "":
		chips.add_child(C.chip(str(e["chip"]), e.get("chip_color", C.BORDER)))
	chips.add_child(C.chip(category_name(str(e["category"])), C.MUTED))
	_detail.add_child(chips)
	_detail.add_child(C.rule())
	for para in str(e.get("text", "")).split("\n\n", false):
		_detail.add_child(C.label(para, 14, C.TEXT, true, DETAIL_W))
	var bullets: Array = e.get("bullets", [])
	if not bullets.is_empty():
		_detail.add_child(_bullets(bullets))
	var see: Array = (e.get("see", []) as Array).filter(func(s): return not entry(str(s)).is_empty())
	if not see.is_empty():
		_detail.add_child(C.section(tr("Ver también")))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 4)
		for s in see:
			var sid: String = str(s)
			var b := Button.new()
			b.text = str(entry(sid)["title"])
			C.set_font_size(b, 12)
			b.pressed.connect(func(): go_to(sid))
			flow.add_child(b)
		_detail.add_child(flow)
	_detail_scroll.scroll_vertical = 0


## One row per bullet: plain text is neutral; {text, tone: good|bad} is coloured.
static func _bullets(items: Array) -> Control:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 3)
	for it in items:
		var text: String = str(it.get("text", "")) if it is Dictionary else str(it)
		var tone: String = str(it.get("tone", "")) if it is Dictionary else ""
		var hue: Color = C.GOOD if tone == "good" else (C.BAD if tone == "bad" else C.GOLD)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		# P7-10: good / bad news by shape too (▲ / ▼), not only by colour.
		var dot := C.label(C.MARK_GOOD if tone == "good" else (C.MARK_BAD if tone == "bad" else "◆"), 9, hue, false)
		dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(dot)
		row.add_child(C.label(text, 13, C.BAD.lightened(0.2) if tone == "bad" else C.TEXT, true, DETAIL_W - 20.0))
		list.add_child(row)
	return list
