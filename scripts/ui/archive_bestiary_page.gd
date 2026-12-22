extends "res://scripts/ui/archive_page.gd"

## Bestiario (P9-60): every enemy, by family. A page fills in as the party fights it
## (scripts/domain/bestiary.gd): portrait on sight, a skill once used, a phase once it happens,
## then elements, lore and drops after some kills. Nobody has seen it yet: "???".

const BestiaryScript := preload("res://scripts/domain/bestiary.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")

const PICTURE := Vector2(196, 150)
const UNKNOWN := "???"  # notr


func build() -> void:
	var all: Dictionary = GameState.enemy_catalog()
	var rec: Dictionary = GameState.records
	var known: int = all.keys().filter(func(id): return BestiaryScript.seen(rec, id)).size()
	add_head(C.label(tr("Vistos: %d de %d") % [known, all.size()], 13, C.GOLD, false))
	var families: Array = []
	for id in all:
		var f: String = str(all[id].get("family", ""))
		if not families.has(f):
			families.append(f)
	for f in families:
		var ids_in: Array = all.keys().filter(func(id): return str(all[id].get("family", "")) == f)
		add_section(GameState.family_name(f))
		for id in ids_in:
			var on: bool = BestiaryScript.seen(rec, id)
			var full: bool = on and BestiaryScript.complete(rec, all[id])
			add_row(id, ("%s%s" % ["★ " if full else "", all[id].get("name", id)]) if on else UNKNOWN, C.TEXT if on else C.MUTED)
	# The first one they know, or the first of the list.
	for id in ids:
		if BestiaryScript.seen(rec, id):
			selected = id
			break


func fill(id: String) -> void:
	var e: Dictionary = GameState.enemy_data(id)
	var rec: Dictionary = GameState.records
	if not BestiaryScript.seen(rec, id):
		title(UNKNOWN)
		text(tr("Todavía no se lo han topado. Cuando pase, aquí queda apuntado lo que la cuadrilla vea."), 14, C.MUTED)
		return
	var row: Dictionary = BestiaryScript.row(rec, id)
	_head_of(e, row)
	_skills(e, rec)
	_phases(e, rec)
	_elements(e, rec)
	_lore(id, rec)
	_drops(e, rec)


func _head_of(e: Dictionary, row: Dictionary) -> void:
	var id: String = str(e.get("id", ""))
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var pic: Control = C.banner("res://assets/enemies/%s.png" % id, PICTURE)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pic.tooltip_text = "%s\n%s" % [e.get("name", id), GameState.family_name(str(e.get("family", "")))]
	box.add_child(pic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var w: float = DETAIL_W - PICTURE.x - 12.0
	col.add_child(C.title_label(str(e.get("name", id)), 19, w))
	var tags := HFlowContainer.new()
	tags.add_child(C.chip(GameState.family_name(str(e.get("family", ""))), C.BORDER, 11))
	if BestiaryScript.is_rare(id):
		tags.add_child(C.chip(tr("Jefe"), C.GOLD, 11))
	if int(e.get("size", 1)) > 1:
		tags.add_child(C.chip(tr("Grande"), C.MUTED, 11))
	col.add_child(tags)
	col.add_child(C.label(tr("Vistos: %d · Vencidos: %d") % [int(row.get("seen", 0)), int(row.get("killed", 0))], 13, C.TEXT, true, w))
	var where: Array = (row.get("regions", []) as Array).map(func(r): return GameState.region_name(str(r)))
	if not where.is_empty():
		col.add_child(C.label(tr("Visto en: %s") % ", ".join(where), 13, C.MUTED, true, w))
	box.add_child(col)
	add(box)


## "Se sabrá al vencer 5 (van 2)": what a closed part still needs.
func _closed(id: String, part: String) -> bool:
	var rec: Dictionary = GameState.records
	if BestiaryScript.shows(rec, id, part):
		return false
	text(tr("Se sabrá al vencer %d (van %d).") % [BestiaryScript.needed(id, part), BestiaryScript.killed(rec, id)], 13, C.MUTED)
	return true


func _skills(e: Dictionary, rec: Dictionary) -> void:
	add(C.section(tr("Habilidades")))
	var hidden: int = 0
	for s in BestiaryScript.skills(rec, e):
		if not bool(s["known"]):
			hidden += 1
			continue
		var sk: Dictionary = s["skill"]
		text("%s (%s)" % [sk.get("name", "?"), _kind(sk)], 14, C.TEXT)
		if str(sk.get("description", "")) != "":
			text(str(sk["description"]), 12, C.MUTED)
	if hidden > 0:
		text(tr_n("Falta %d por ver: se apunta cuando la use.", "Faltan %d por ver: se apuntan cuando las use.", hidden) % hidden, 13, C.MUTED)


func _kind(sk: Dictionary) -> String:
	var out := PackedStringArray()
	var el: String = str(sk.get("element", ""))
	if str(sk.get("type", "")) == "magical":
		out.append(tr("mágica de %s") % _element(el) if el != "" else tr("mágica"))
	else:
		out.append(tr("física de %s") % _element(el) if el != "" else tr("física"))
	if str(sk.get("target", "")) == "party":
		out.append(tr("a toda la cuadrilla"))
	elif str(sk.get("target", "")) == "allies":
		out.append(tr("para los suyos"))
	var ap = sk.get("applies", null)
	for a in ([ap] if ap is Dictionary else (ap if ap is Array else [])):
		out.append(StatusEffectsScript.display_name(str(a.get("status", ""))).to_lower())
	return ", ".join(out)


func _element(el: String) -> String:
	return str(I18n.t(str(GameState.ELEMENT_NAMES.get(el, el)))).to_lower()


func _phases(e: Dictionary, rec: Dictionary) -> void:
	var list: Array = BestiaryScript.phases(rec, e)
	if list.is_empty():
		return
	add(C.section(tr("Mañas a media pelea")))
	var hidden: int = 0
	for p in list:
		if bool(p["known"]):
			text(tr("Al %d%% de PV: %s") % [int(p["at"]), p["text"]], 13)
		else:
			hidden += 1
	if hidden > 0:
		text(tr_n("Se guarda %d que la cuadrilla no ha visto.", "Se guarda %d que la cuadrilla no ha visto.", hidden) % hidden, 13, C.MUTED)


func _elements(e: Dictionary, rec: Dictionary) -> void:
	add(C.section(tr("Elementos y resistencias")))
	if _closed(str(e.get("id", "")), "elements"):
		return
	var weak := PackedStringArray()
	var strong := PackedStringArray()
	var none := PackedStringArray()
	var els: Dictionary = e.get("elements", {})
	for k in els:
		var m: float = float(els[k])
		if m == 0.0:
			none.append(_element(str(k)))
		elif m > 1.0:
			weak.append("%s ×%s" % [_element(str(k)), String.num(m, 2)])
		elif m < 1.0:
			strong.append("%s ×%s" % [_element(str(k)), String.num(m, 2)])
	if not weak.is_empty():
		text("%s %s" % [C.tone_mark(true), tr("Débil a: %s") % ", ".join(weak)], 13, C.GOOD)
	if not strong.is_empty():
		text("%s %s" % [C.tone_mark(false), tr("Resiste: %s") % ", ".join(strong)], 13, C.BAD)
	if not none.is_empty():
		text("%s %s" % [C.tone_mark(false), tr("Inmune a: %s") % ", ".join(none)], 13, C.BAD)
	var res := PackedStringArray()
	for c in StatusEffectsScript.resist_categories():
		var v: int = StatusEffectsScript.resist_value(e, str(c["id"]))
		if v > 0 and str(c["id"]) != "golpe_de_gracia":
			res.append("%s %d%%" % [c["name"], v])
	if not res.is_empty():
		text(tr("Aguanta: %s") % ", ".join(res), 13)


func _lore(id: String, rec: Dictionary) -> void:
	add(C.section(tr("Lo que se cuenta")))
	if _closed(id, "lore"):
		return
	var l: String = BestiaryScript.lore(id)
	text(l if l != "" else tr("De este nadie cuenta nada todavía."), 14, C.GOLD if l != "" else C.MUTED)


func _drops(e: Dictionary, rec: Dictionary) -> void:
	add(C.section(tr("Lo que suelta")))
	if _closed(str(e.get("id", "")), "drops"):
		return
	text(" · ".join((e.get("drops", []) as Array).map(func(d): return str(GameState.get_item(str(d.get("item", ""))).get("name", d.get("item", ""))))), 13)
