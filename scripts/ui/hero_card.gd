extends RefCounted

## The hero card (P4-15): portrait, name, class, resolve and state chips, stats, skills and
## quirks, in the item-card style. Used for the roster, the Terminal's candidates and the
## Clínica / dismiss dialogs. `note` is a hint at the bottom, `warning` a red line.

const C := preload("res://scripts/ui/tooltip_card.gd")
const QuirksScript := preload("res://scripts/domain/quirks.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const SkillRanksScript := preload("res://scripts/domain/skill_ranks.gd")
const ItemSetsScript := preload("res://scripts/domain/item_sets.gd")
const SpecBoxScript := preload("res://scripts/ui/spec_box.gd")
const BondsScript := preload("res://scripts/domain/bonds.gd")

const QUIRK_COLORS := {
	"positive": Color(0.45, 0.72, 0.4),
	"negative": Color(0.82, 0.38, 0.32),
	"disease": Color(0.78, 0.64, 0.3),
}
const QUIRK_TAGS := {"positive": "Bueno", "negative": "Malo", "disease": "Enfermedad"}  # i18n


## P7-10: ▲ for a good quirk, ▼ for a bad one or a disease (the chip's hue alone isn't enough).
static func quirk_mark(kind: String) -> String:
	return C.tone_mark(kind == "positive")


static func portrait_path(h: Dictionary) -> String:
	return GameState.portrait_path(h)


## Header row: framed portrait, gold name, class, then chips (resolve, Quebranto/Virtud, busy).
static func header(h: Dictionary, side: float = 56.0) -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var pic: Control = C.picture(portrait_path(h), side)
	pic.tooltip_text = "%s — %s" % [h.get("name", "?"), h.get("class_name", "")]
	head.add_child(pic)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_theme_constant_override("separation", 3)
	titles.add_child(C.title_label(str(h.get("name", "?")), 17, 0.0))
	titles.add_child(C.label(str(h.get("class_name", "")), 13, C.MUTED, false))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 3)
	var lvl: int = int(h.get("resolve_level", 0))
	chips.add_child(C.chip(I18n.t("Res. %d · %s") % [lvl, ResolveSystemScript.level_name(lvl)], Color(0.72, 0.56, 0.3)))
	var aff: String = str(h.get("affliction_id", ""))
	if aff != "":
		chips.add_child(C.chip(I18n.t("Quebranto: %s") % StressSystemScript.affliction_name(aff), Color(0.82, 0.32, 0.28)))
	elif str(h.get("virtud_id", "")) != "":
		chips.add_child(C.chip(I18n.t("Virtud: %s") % StressSystemScript.virtud_name(str(h["virtud_id"])), Color(0.45, 0.72, 0.4)))
	# P9-31: the path of their class.
	var path_chip: Control = SpecBoxScript.chip(h)
	if path_chip != null:
		chips.add_child(path_chip)
	# P9-30: their story, waiting or told (loaded here: the card itself uses the hub's parts).
	var story_chip: Control = load("res://scripts/ui/quest_card.gd").chip(h)
	if story_chip != null:
		chips.add_child(story_chip)
	# P8-06: trinket sets ("Juego: X (2/2)"), green once the bonus is on.
	for st in GameState.hero_sets(h):
		var sc: Control = C.chip(I18n.t("Juego: %s (%d/%d)") % [st["name"], int(st["worn"]), int(st["pieces"])], C.GOOD if bool(st["on"]) else C.MUTED)
		sc.tooltip_text = "%s\n%s\n%s" % [st["name"], (I18n.t("Con %d piezas: ") % int(st["pieces"])) + ", ".join(GameState.set_bonus_lines(ItemSetsScript.get_set(str(st["id"])))),
			I18n.t("Activo.") if bool(st["on"]) else I18n.tn("Falta %d pieza.", "Falta %d piezas.", int(st["pieces"]) - int(st["worn"])) % (int(st["pieces"]) - int(st["worn"]))]
		sc.mouse_filter = Control.MOUSE_FILTER_STOP
		chips.add_child(sc)
	titles.add_child(chips)
	head.add_child(titles)
	return head


## Quirk chips, coloured by kind ("FIJADO" marks a locked one).
static func quirk_chips(h: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 3)
	for e in QuirksScript.of(h):
		var q: Dictionary = QuirksScript.get_quirk(str(e["id"]))
		var name: String = str(q.get("name", "")) + (I18n.t(" · fijado") if bool(e.get("locked", false)) else "")
		var chip: Control = C.chip(name, QUIRK_COLORS.get(str(q.get("kind", "")), C.MUTED), 10, quirk_mark(str(q.get("kind", ""))))
		chip.tooltip_text = quirk_tooltip(str(e["id"]), bool(e.get("locked", false)))
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		flow.add_child(chip)
	return flow


## Tooltip for a quirk badge (owner 2026-11-19): name, kind, flavour, then what it does.
static func quirk_tooltip(id: String, locked: bool = false) -> String:
	var q: Dictionary = QuirksScript.get_quirk(id)
	var kind: String = {"positive": I18n.t("Rasgo bueno"), "negative": I18n.t("Rasgo malo"), "disease": I18n.t("Enfermedad")}.get(str(q.get("kind", "")), "")
	var lines: PackedStringArray = PackedStringArray(["%s — %s" % [q.get("name", id), kind], str(q.get("desc", "")),
		I18n.t("Efecto: %s") % [QuirksScript.mods_text(id)]])
	if locked:
		lines.append(I18n.t("Fijado: no se pierde con rasgos nuevos."))
	elif str(q.get("kind", "")) == "disease":
		lines.append(I18n.t("Se cura en la Clínica de Espantos."))
	return "\n".join(lines)


## One bond (P9-11c): "▲ Compadres con Lalo" / "▼ Pleito con Lalo", what it does on hover.
static func bond_chip(h: Dictionary, bond: Dictionary, size: int = 10) -> Control:
	var kind: String = str(bond["kind"])
	var good: bool = kind == BondsScript.COMPADRES
	var t: String = BondsScript.title(kind, h, bond["hero"])
	var chip: Control = C.chip(t, QUIRK_COLORS["positive" if good else "negative"], size, C.tone_mark(good))
	chip.tooltip_text = "%s\n%s" % [t, bond_text(kind)]
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	return chip


## What a bond does and how it ends.
static func bond_text(kind: String) -> String:
	var bal := BondsScript.BalanceScript
	if kind == BondsScript.COMPADRES:
		return I18n.t("Peleando juntos: %s. Descansan mejor en la fogata. Si uno muere, el otro gana %d de estrés.") % [
			BondsScript.effect_text(kind), bal.int_of("bonds.grief_stress")]
	return I18n.t("Peleando juntos: %s. Duermen mal en la fogata. Se arregla en la Iglesia o la Cantina: seguro si van los dos, a veces si va uno.") % [
		BondsScript.effect_text(kind)]


static func bond_chips(h: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 3)
	for b in GameState.bonds_of(h):
		flow.add_child(bond_chip(h, b))
	return flow


static func build(h: Dictionary, note: String = "", warning: String = "", extra_lines: Array = []) -> Control:
	var made: Array = C.new_card()
	var col: VBoxContainer = made[1]
	col.add_child(header(h))
	col.add_child(C.rule())
	var stats := PackedStringArray([
		I18n.t("PV %d/%d") % [int(h.get("hp", 0)), int(h.get("hp_max", 0))],
		I18n.t("Estrés %d") % int(h.get("stress", 0)),
		I18n.t("Vel %d") % int(h.get("speed", 0)),
		I18n.t("Prot %d%%") % int(h.get("prot", 0)),
	])
	col.add_child(C.label(" · ".join(stats), 13, C.TEXT, false))
	for l in extra_lines:
		col.add_child(C.label(str(l), 12, C.MUTED, true))
	var skills: PackedStringArray = PackedStringArray()
	for sid in h.get("skill_ids", []):
		skills.append("%s %d" % [GameState.get_skill(str(sid)).get("name", sid), SkillRanksScript.rank(h, str(sid))])
	if not skills.is_empty():
		col.add_child(C.section(I18n.t("Habilidades")))
		col.add_child(C.label(", ".join(skills), 12, C.TEXT, true))
	if not QuirksScript.of(h).is_empty():
		col.add_child(C.section(I18n.t("Rasgos")))
		col.add_child(quirk_chips(h))
	if not GameState.bonds_of(h).is_empty():
		col.add_child(C.section(I18n.t("Vínculos")))
		col.add_child(bond_chips(h))
	if warning != "":
		col.add_child(C.label(warning, 12, C.BAD, true))
	if note != "":
		col.add_child(C.label(note, 12, C.HINT, true))
	return made[0]
