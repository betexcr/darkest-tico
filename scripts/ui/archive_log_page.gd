extends "res://scripts/ui/archive_page.gd"

## Bitácora (P9-83): the last expeditions (GameState.records.log), newest first, and the
## campaign's totals as the first row.

const MissionsScript := preload("res://scripts/domain/missions.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")

const TOTALS_ROW := "totales"
const FACE := 46.0

## Region id -> name (GameState.region_name reads a file each time).
var _region_names: Dictionary = {}


func build() -> void:
	add_row(TOTALS_ROW, tr("Totales de la campaña"), C.GOLD)
	var log: Array = GameState.records["log"]
	if not log.is_empty():
		add_section(tr("Expediciones"))
	for i in range(log.size() - 1, -1, -1):
		var r: Dictionary = log[i]
		var res: String = str(r.get("result", ""))
		add_row(str(i), "%s %s · %s" % [C.tone_mark(res == "objective"), tr("Sem. %d") % int(r.get("week", 0)), place(r)],
			C.GOOD if res == "objective" else (C.BAD if res == "defeat" else C.TEXT))


func region(id: String) -> String:
	if not _region_names.has(id):
		_region_names[id] = GameState.region_name(id)
	return _region_names[id]


## Where it was: the region, or how deep in the descent (P9-12b).
func place(r: Dictionary) -> String:
	return tr("Pozo sin Fondo, piso %d") % int(r["floor"]) if r.has("floor") else region(str(r.get("region", "")))


func fill(id: String) -> void:
	if id == TOTALS_ROW:
		_totals()
	else:
		_expedition(GameState.records["log"][int(id)])


func _totals() -> void:
	var rec: Dictionary = GameState.records
	title(tr("Totales de la campaña"))
	facts(totals_pairs())
	add(C.rule())
	if int(rec.get("since_week", 1)) > 1:
		text(tr("La Bitácora se lleva desde la semana %d: de lo anterior nadie apuntó nada.") % int(rec["since_week"]), 12, C.MUTED)
	if (rec["log"] as Array).is_empty():
		text(tr("Todavía no hay expediciones apuntadas. La primera página está en blanco, esperando."), 14, C.MUTED)


static func totals_pairs() -> Array:
	var rec: Dictionary = GameState.records
	var t := func(k: String): return str(RecordsScript.total(rec, k))
	return [
		[I18n.t("Expediciones"), t.call("expeditions")], [I18n.t("Peleas ganadas"), t.call("fights")],
		[I18n.t("Cumplidas"), t.call("objective")], [I18n.t("Jefes vencidos"), t.call("bosses")],
		[I18n.t("Abandonadas"), t.call("flee")], [I18n.t("Élites vencidos"), t.call("elites")],
		[I18n.t("Derrotas"), t.call("defeat")], [I18n.t("Héroes caídos"), t.call("deaths")],
		[I18n.t("Colones traídos"), "%s ₡" % t.call("colones")], [I18n.t("Reliquias halladas"), t.call("reliquias")],
		[I18n.t("Fragmentos hallados"), t.call("fragmentos")],
	]


func _expedition(r: Dictionary) -> void:
	var res: String = str(r.get("result", ""))
	var dead: int = RecordsScript.deaths(r)
	title("%s · %s" % [tr("Semana %d") % int(r.get("week", 0)), place(r)])
	var tags: Array = [C.chip(RecordsScript.result_name(res), C.GOOD if res == "objective" else (C.BAD if res == "defeat" else C.MUTED), 11, C.tone_mark(res == "objective"))]
	if not r.has("floor"):  # the descent has no difficulty to pick
		tags.append(C.chip(tr("%s, nivel %d") % [str(ResolveSystemScript.difficulty(str(r.get("difficulty", ""))).get("name", "")), int(r.get("level", 1))], C.BORDER, 11))
	chips(tags)
	var job: Dictionary = MissionsScript.type_of(str(r.get("mission", "")))
	if not job.is_empty():
		var size_name: String = str(MissionsScript.length_of(str(r.get("length", ""))).get("name", ""))
		text(str(job.get("name", "")) + ("" if size_name == "" else " · %s" % size_name), 13, C.MUTED)
	add(C.rule())
	add(C.section(tr("La cuadrilla")))
	var faces := HFlowContainer.new()
	faces.add_theme_constant_override("h_separation", 10)
	for h in r.get("party", []):
		faces.add_child(_face(h))
	add(faces)
	if dead > 0:
		text(tr_n("No volvió %d.", "No volvieron %d.", dead) % dead, 13, C.BAD)
	elif res == "objective":
		text(tr("Volvieron todos."), 13, C.GOOD)
	add(C.section(tr("Cómo fue")))
	facts([[tr("Cuartos"), tr("%d de %d") % [int(r.get("rooms", 0)), int(r.get("rooms_total", 0))]], [tr("Peleas ganadas"), int(r.get("fights", 0))],
		[tr("Élites vencidos"), int(r.get("elites", 0))], [tr("Jefes vencidos"), int(r.get("bosses", 0))]])
	add(C.section(tr("Lo que trajeron")))
	var loot: Array = ["%d ₡" % int(r.get("colones", 0))]
	if int(r.get("reliquias", 0)) > 0:
		loot.append(tr_n("%d Reliquia", "%d Reliquias", int(r["reliquias"])) % int(r["reliquias"]))
	if int(r.get("fragmentos", 0)) > 0:
		loot.append(tr_n("%d Fragmento Infernal", "%d Fragmentos Infernales", int(r["fragmentos"])) % int(r["fragmentos"]))
	var items: Dictionary = r.get("items", {})
	for id in items:
		var nm: String = str(GameState.get_item(str(id)).get("name", id))
		loot.append(nm if int(items[id]) == 1 else "%s ×%d" % [nm, int(items[id])])
	text(" · ".join(loot), 13)


func _face(h: Dictionary) -> Control:
	var dead: bool = bool(h.get("dead", false))
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(112, 0)
	col.add_theme_constant_override("separation", 2)
	var pic: Control = C.picture(GameState.portrait_path(h), FACE)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.modulate = Color(0.45, 0.42, 0.42) if dead else Color.WHITE
	var cls: String = GameState.class_name_for(GameState.get_hero_template(str(h.get("hero_id", ""))), str(h.get("sex", "")))
	pic.tooltip_text = "%s\n%s · %s" % [h.get("name", "?"), cls, tr("Resolución %d") % int(h.get("level", 0))]
	col.add_child(pic)
	var l := C.label(("✝ " if dead else "") + str(h.get("name", "?")), 12, C.BAD if dead else C.TEXT, true, 112.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	return col
