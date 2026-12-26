extends VBoxContainer

## The two paths of a hero's class at the Casa Comunal (P9-31, scripts/domain/specializations.gd):
## a card each with what it changes, side by side, with "Tomar este camino" from the resolve
## that opens them; once chosen, only that one. `picked(path)` asks the hub to confirm.
## `path_card`, `confirm_body` and `chip` are also used by the hero sheet and the hero card.

signal picked(path: Dictionary)

const C := preload("res://scripts/ui/tooltip_card.gd")
const SkillButtonScript := preload("res://scripts/ui/skill_button.gd")
const SkillRanksScript := preload("res://scripts/domain/skill_ranks.gd")
const SpecializationsScript := preload("res://scripts/domain/specializations.gd")

const HUE := Color(0.55, 0.62, 0.36)


func show_hero(h: Dictionary) -> void:
	for c in get_children():
		c.queue_free()
	add_theme_constant_override("separation", 4)
	var paths: Array = SpecializationsScript.paths_for(str(h.get("hero_id", "")))
	visible = not paths.is_empty()
	if paths.is_empty():
		return
	var mine: Dictionary = SpecializationsScript.of(h)
	add_child(C.section(tr("Camino del oficio") if not mine.is_empty()
		else tr("Caminos del oficio — con Resolución %d escoge uno, para siempre") % SpecializationsScript.min_level()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for p in (paths if mine.is_empty() else [mine]):
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", C.flat(Color(0.1, 0.075, 0.06), Color(HUE, 0.75), 1, 4, 8))
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var body: VBoxContainer = path_card(h, p, true)
		if mine.is_empty():
			body.add_child(_button(h, p))
		panel.add_child(body)
		row.add_child(panel)


func _button(h: Dictionary, p: Dictionary) -> Button:
	var b := Button.new()
	b.set_meta("path", str(p["id"]))
	C.set_font_size(b, 13)
	b.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	var why: String = GameState.spec_block_reason(h, str(p["id"]))
	b.disabled = why != ""
	b.text = tr("Tomar este camino") if int(h.get("resolve_level", 0)) >= SpecializationsScript.min_level() \
		else tr("Con Resolución %d") % SpecializationsScript.min_level()
	b.tooltip_text = tr("Tomar el camino: %s\n%s\n%s") % [p.get("name", ""), p.get("desc", ""), why if why != "" else tr("Gratis y para siempre: el otro camino se cierra.")]
	b.pressed.connect(func(): picked.emit(p))
	return b


## Name, flavour, the stats it gives, and the skills it changes (icon with the full card of the
## changed skill on hover). `compact` (the Casa Comunal page) leaves out what each skill does:
## the hover card and the confirmation have it.
static func path_card(h: Dictionary, p: Dictionary, compact: bool = false) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	col.add_child(C.label(str(p.get("name", "")), 15, C.GOLD, false))
	if not compact or Settings.text_scale() <= 1.0:  # with bigger text the page has no room for it
		col.add_child(_wrapped(str(p.get("desc", "")), C.MUTED))
	col.add_child(_wrapped(" · ".join(GameState.set_bonus_lines(p)), C.GOOD))
	var side := HBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	if compact:
		col.add_child(side)
	for sid in SpecializationsScript.skill_ids(p):
		var sk: Dictionary = SkillRanksScript.ranked(SpecializationsScript.changed(GameState.get_skill(str(sid)), p), SkillRanksScript.rank(h, str(sid)))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var icon = SkillButtonScript.new()
		icon.setup(str(sid), SkillButtonScript.SkillIconScript.kind_of(sk), I18n.t("%s (rango %d)") % [sk.get("name", sid), int(sk.get("rank", 1))],
			SkillButtonScript.body_for(sk))
		icon.custom_minimum_size = Vector2(34, 34)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var txt := VBoxContainer.new()
		txt.add_theme_constant_override("separation", 0)
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.add_child(C.label(str(sk.get("name", sid)), 12, C.TEXT, false))
		row.add_child(txt)
		if compact:
			txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			txt.add_child(C.label(I18n.t("cambia"), 11, C.HINT, false))
			side.add_child(row)
		else:
			txt.add_child(_wrapped(str(sk.get("description", "")), C.MUTED))
			col.add_child(row)
	if not compact:
		side.free()
	return col


static func _wrapped(text: String, color: Color) -> Label:
	var l: Label = C.label(text, 12, color, true, 0.0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 120.0
	return l


## The confirmation's text: what they become, and that there is no way back.
static func confirm_body(h: Dictionary, p: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.add_child(path_card(h, p))
	col.add_child(C.label(I18n.t("Es para siempre: %s no podrá cambiar de camino.") % h.get("name", "?"), 14, C.BAD, true, 0.0))
	return col


## The path as a chip ("Camino: La olla grande"), or that one can be chosen now; null when
## there is nothing to say.
static func chip(h: Dictionary) -> Control:
	var p: Dictionary = SpecializationsScript.of(h)
	if p.is_empty() and not SpecializationsScript.can_choose(h):
		return null
	var out: Control = C.chip(I18n.t("Puede escoger camino") if p.is_empty() else I18n.t("Camino: %s") % p.get("name", ""), HUE)
	out.tooltip_text = I18n.t("Caminos del oficio\nEn la Casa Comunal puede escoger uno de los dos caminos de su oficio.") if p.is_empty() \
		else "%s\n%s\n%s" % [p.get("name", ""), p.get("desc", ""), ", ".join(GameState.set_bonus_lines(p))]
	out.mouse_filter = Control.MOUSE_FILTER_STOP
	return out
