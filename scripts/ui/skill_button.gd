extends Button

## Icon-only action button for the combat bar: a SkillIcon fills the button and hovering
## shows a tooltip with the action's name (bold) and what it does. In a fight (`set_brief`) that
## is a card of two lines, and the whole tooltip comes with a right click (P8-30).

const SkillIconScript := preload("res://scripts/ui/skill_icon.gd")
const TooltipCardScript := preload("res://scripts/ui/tooltip_card.gd")
const SkillRanksScript := preload("res://scripts/domain/skill_ranks.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const CombosScript := preload("res://scripts/domain/combos.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const DetailCardScript := preload("res://scripts/ui/detail_card.gd")
const SIZE := Vector2(52, 52)
## How an effects line starts (see `body_for`).
const EFFECT_PREFIXES := ["Ataque:", "Cura ", "Alivia ", "Objetivo:", "Desde posición"]  # i18n
## Effects named in the short card.
const BRIEF_EFFECTS := 3

var title: String = ""
var body: String = ""
## What a click does (the combat bar reuses its buttons from turn to turn, so it sets this
## instead of connecting `pressed` each time). Empty = only `pressed` listeners.
var action: Callable = Callable()
## P7-10: the key that presses it in a fight ("1"–"9", "" none), drawn in the top-right corner
## and named in the tooltip. The expedition screen sets it and handles the key.
var hotkey: String = ""
## P9-20: "¡Combo listo: X, contra Y!" when this skill can finish a combo now ("" none): a gold
## frame and a linked-rings mark on the button, and the first row of the tooltip.
var combo_note: String = ""
## P8-30: true = hovering shows `brief_title` and `brief_lines` only (see `set_brief`).
var compact: bool = false
var brief_title: String = ""
var brief_lines: Array = []
var details: DetailCardScript = null
var _combo_mark: Control = null
var _icon: Control = null
var _pips: Control = null
var _key_label: Label = null


func _init() -> void:
	pressed.connect(func():
		if action.is_valid() and not disabled:
			action.call()
	)
	# P9-81: the key in the corner and in the tooltip is for the keyboard.
	Gamepad.device_changed.connect(func(_on): if hotkey != "": set_hotkey(hotkey); set_combo(combo_note))


const PIP_ON := Color(0.95, 0.78, 0.35)
const PIP_OFF := Color(0.2, 0.17, 0.13, 0.9)
const PIP_EDGE := Color(0, 0, 0, 0.85)


## `icon_id` is the skill id (or "_guard"/"_pass"); `kind` picks the background colour.
## `rank` > 0 draws Casa Comunal rank pips (filled up to `rank`, out of `max_rank`) along the bottom.
## Calling it again on the same button replaces the icon, pips and texts (P4-16: the combat bar
## keeps its buttons so that an open tooltip survives the other units' turns).
func setup(icon_id: String, kind: String, p_title: String, p_body: String, rank: int = 0, max_rank: int = 5) -> void:
	title = p_title
	body = p_body
	custom_minimum_size = SIZE
	# P7-10: Tab reaches the combat bar (it was mouse-only); Enter / Space press it.
	focus_mode = Control.FOCUS_ALL
	# Godot only shows a tooltip when tooltip_text is set; the custom one replaces it.
	tooltip_text = "%s\n%s" % [p_title, p_body]
	for old in [_icon, _pips]:
		if old != null and is_instance_valid(old):
			remove_child(old)
			old.queue_free()
	_pips = null
	var ic = SkillIconScript.new()
	_icon = ic
	ic.setup(icon_id, kind, p_title)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 3
	ic.offset_top = 3
	ic.offset_right = -3
	ic.offset_bottom = -3
	add_child(ic)
	if rank > 0:
		_add_pips(rank, max_rank)
	TooltipCardScript.clear_frame(self)
	set_hotkey(hotkey)


## The key shown in the corner and the tooltip ("" hides it).
func set_hotkey(key: String) -> void:
	hotkey = key
	if _key_label == null or not is_instance_valid(_key_label):
		_key_label = Label.new()
		_key_label.name = "Hotkey"
		_key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		TooltipCardScript.set_font_size(_key_label, 11)
		_key_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
		_key_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		_key_label.add_theme_constant_override("outline_size", 4)
		_key_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_key_label.offset_left = -12
		_key_label.offset_top = 0
		_key_label.offset_right = -3
		_key_label.set_meta("audit_ok", "key hint; the button's tooltip names the key")
		add_child(_key_label)
	else:
		move_child(_key_label, -1)
	_key_label.text = key
	_key_label.visible = key != "" and not Gamepad.active
	tooltip_text = "%s\n%s" % [title, body] + (("\n" + key_hint()) if key_hint() != "" else "")


## Shows or hides the combo mark (call it after `setup`).
func set_combo(note: String) -> void:
	combo_note = note
	if _combo_mark == null:
		_combo_mark = Control.new()
		_combo_mark.name = "ComboMark"
		_combo_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_combo_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_combo_mark.draw.connect(_draw_combo_mark)
		add_child(_combo_mark)
	move_child(_combo_mark, -1)
	_combo_mark.visible = note != ""
	if note != "":
		tooltip_text = "%s\n%s" % [note, tooltip_text]


## P8-30 (owner 2026-12-26): in a fight the hover card is the name and one short line (a second one
## when it can't be used now). A right click, or T, shows the whole card. Call it after `setup`.
func set_brief(p_title: String, p_lines: Array) -> void:
	brief_title = p_title
	brief_lines = p_lines.filter(func(l): return str(l) != "")
	compact = true
	if details == null:
		details = DetailCardScript.new(self)
	details.refresh()


## Godot's own tooltip opens at the mouse, over the other buttons: the short card has its own place.
func _get_tooltip(_at_position: Vector2) -> String:
	return "" if compact else tooltip_text


func _draw_combo_mark() -> void:
	_combo_mark.draw_rect(Rect2(Vector2.ONE, _combo_mark.size - Vector2(2, 2)), PIP_ON, false, 3.0)
	# Two linked rings on a dark plate, top left.
	_combo_mark.draw_rect(Rect2(2, 2, 25, 16), Color(0.08, 0.06, 0.04, 0.95))
	for x in [10.0, 18.0]:
		_combo_mark.draw_arc(Vector2(x, 10), 5.0, 0.0, TAU, 20, PIP_ON, 2.0, true)


func _add_pips(rank: int, max_rank: int) -> void:
	var pips := Control.new()
	pips.name = "RankPips"
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pips.offset_top = -9
	pips.offset_bottom = -2
	_pips = pips
	pips.draw.connect(func():
		var r: float = 2.6
		var gap: float = 7.0
		var x0: float = (pips.size.x - gap * float(max_rank - 1)) / 2.0
		for k in max_rank:
			var c := Vector2(x0 + gap * k, pips.size.y / 2.0)
			pips.draw_circle(c, r + 1.0, PIP_EDGE)
			pips.draw_circle(c, r, PIP_ON if k < rank else PIP_OFF)
	)
	add_child(pips)


## Tooltip body for a hero skill (already at the hero's rank, see GameState.hero_skill):
## "description\neffect · effect · …". Used by the combat bar and the Casa Comunal.
static func body_for(sk: Dictionary) -> String:
	var parts: PackedStringArray = _effects(sk)
	var desc: String = str(sk.get("description", ""))
	return "%s\n%s" % [desc, " · ".join(parts)] if desc != "" else " · ".join(parts)


## The short card's line for a skill (P8-30): the numbers and the statuses, nothing else.
static func brief_for(sk: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if str(sk.get("kind", "")) == "attack":
		parts.append(I18n.t("%d–%d de daño") % [int(sk.get("damage_min", 0)), int(sk.get("damage_max", 0))])
	if sk.has("heal_min"):
		parts.append(I18n.t("Cura %d–%d PV") % [int(sk.get("heal_min", 0)), int(sk.get("heal_max", 0))])
	var rel: int = int(sk.get("stress_relief", sk.get("self_stress_relief", 0)))
	if rel > 0:
		parts.append(I18n.t("Alivia %d de estrés") % rel)
	for key in ["applies", "self_applies"]:
		for ap in SkillRanksScript.as_list(sk.get(key, null)):
			var nm: String = StatusEffectsScript.display_name(str(ap.get("status", "")))
			var chance: float = float(ap.get("chance", 1.0))
			parts.append(nm if chance >= 1.0 else "%s %d%%" % [nm, int(round(chance * 100.0))])
	if parts.is_empty():
		parts = _effects(sk).slice(0, 1)
	parts = parts.slice(0, BRIEF_EFFECTS)
	var who: String = {"self": I18n.t("a sí mismo"), "party": I18n.t("a toda la cuadrilla"), "enemies": I18n.t("a varios enemigos")}.get(str(sk.get("target", "")), "")
	if who != "":
		parts.append(who)
	return " · ".join(parts)


## One text per effect of the skill, in the order the card lists them.
static func _effects(sk: Dictionary) -> PackedStringArray:
	var parts: PackedStringArray = PackedStringArray()
	if str(sk.get("kind", "")) == "attack":
		parts.append(I18n.t("Ataque: %d–%d de daño") % [int(sk.get("damage_min", 0)), int(sk.get("damage_max", 0))])
		if int(sk.get("skill_accuracy", 0)) > 0:
			parts.append(I18n.t("Precisión +%d") % int(sk["skill_accuracy"]))
		if int(sk.get("skill_crit", 0)) > 0:
			parts.append(I18n.t("Crítico +%d%%") % int(sk["skill_crit"]))
	if sk.has("heal_min"):
		parts.append(I18n.t("Cura %d–%d PV") % [int(sk.get("heal_min", 0)), int(sk.get("heal_max", 0))])
	var rel: int = int(sk.get("stress_relief", sk.get("self_stress_relief", 0)))
	if rel > 0:
		parts.append(I18n.t("Alivia %d de estrés") % rel)
	if int(sk.get("self_stress", 0)) > 0:
		parts.append(I18n.t("Le cuesta %d de estrés") % int(sk["self_stress"]))
	for key in ["applies", "self_applies"]:
		for ap in SkillRanksScript.as_list(sk.get(key, null)):
			# One row per status: "Salado: 60%, -6 de precisión, -20 % de daño".
			var bits: PackedStringArray = PackedStringArray()
			var chance: float = float(ap.get("chance", 1.0))
			if chance < 1.0:
				bits.append("%d%%" % int(round(chance * 100.0)))
			if ap.get("mods") is Dictionary:
				for m in ap["mods"]:
					if ap["mods"][m] is float or ap["mods"][m] is int:
						bits.append(I18n.percents("%+d %s" % [int(ap["mods"][m]), I18n.t(str(SkillRanksScript.MOD_NAMES.get(str(m), str(m))))]))
			if not bits.is_empty():
				parts.append("%s: %s" % [StatusEffectsScript.display_name(str(ap.get("status", ""))), ", ".join(bits)])
	var who: String = {"self": I18n.t("a sí mismo"), "ally": I18n.t("al aliado elegido"), "party": I18n.t("a toda la cuadrilla"),
		"enemies": I18n.t("todos los enemigos a su alcance")}.get(str(sk.get("target", "")), "")
	if who != "":
		parts.append(I18n.t("Objetivo: %s") % [who])
	# Forced moves (P1-03b).
	var mt: int = int(sk.get("move_target", 0))
	if mt < 0:
		parts.append(I18n.tn("Lo jala %d posición hacia adelante", "Lo jala %d posiciones hacia adelante", -mt) % -mt)
	elif mt > 0:
		parts.append(I18n.tn("Lo empuja %d posición hacia atrás", "Lo empuja %d posiciones hacia atrás", mt) % mt)
	if bool(sk.get("shuffle_target", false)):
		parts.append(I18n.t("Lo revuelve a otra posición"))
	# P6-04 hero engine (doc 03 nos. 11-16).
	var sm: int = int(sk.get("self_move", 0))
	if sm != 0:
		parts.append((I18n.tn("Avanza %d posición", "Avanza %d posiciones", absi(sm)) if sm < 0 else I18n.tn("Retrocede %d posición", "Retrocede %d posiciones", absi(sm))) % absi(sm))
	var am = sk.get("after_move", null)
	if am is Dictionary:
		var bits: PackedStringArray = PackedStringArray()
		for k in am:
			bits.append(I18n.percents("%+d %s" % [int(am[k]), I18n.t(str(SkillRanksScript.MOD_NAMES.get(str(k), str(k))))]))
		parts.append(I18n.t("Si se movió: %s") % [", ".join(bits)])
	if int(sk.get("pierce_pct", 0)) > 0:
		parts.append(I18n.t("Ignora %d%% de protección") % int(sk["pierce_pct"]))
	if int(sk.get("vs_large_pct", 0)) > 0:
		parts.append(I18n.t("+%d%% de daño a enemigos grandes") % int(sk["vs_large_pct"]))
	var ok = sk.get("on_kill", null)
	if ok is Dictionary:
		var gain: PackedStringArray = PackedStringArray()
		if ok.has("heal_min"):
			gain.append(I18n.t("cura %d–%d PV") % [int(ok["heal_min"]), int(ok.get("heal_max", ok["heal_min"]))])
		if int(ok.get("stress_relief", 0)) > 0:
			gain.append(I18n.t("alivia %d de estrés") % int(ok["stress_relief"]))
		parts.append("%s: %s" % [I18n.t("Si mata a un fichado") if bool(ok.get("marked_only", false)) else I18n.t("Si mata"), ", ".join(gain)])
	if int(sk.get("trinket_boost_pct", 0)) > 0:
		parts.append(I18n.t("Potencia los accesorios un %d%% (%d turnos)") % [int(sk["trinket_boost_pct"]), int(sk.get("turns", 2))])
	var eb = sk.get("expedition_buff", null)
	if eb is Dictionary:
		parts.append(I18n.tn("Por %d pelea: %s", "Por %d peleas: %s", int(eb.get("fights", 1))) % [int(eb.get("fights", 1)),
			CampingSystemScript.mods_text(eb.get("mods", {}))])
	parts.append_array(CombosScript.skill_lines(str(sk.get("id", ""))))  # P9-20
	# P6-03: more damage against one enemy family.
	var vf = sk.get("vs_family", null)
	if vf is Dictionary:
		for f in vf:
			parts.append(I18n.t("+%d%% de daño a: %s") % [int(vf[f]), GameState.family_name(str(f)).to_lower()])
	# Battlefield positions (P1-03a): where it is used from and which enemy positions it reaches.
	if sk.has("use_ranks"):
		var where: String = I18n.t("Desde posición %s") % FormationScript.ranks_text(FormationScript.use_ranks(sk))
		if sk.has("target_ranks"):
			where += I18n.t(", alcanza %s") % FormationScript.ranks_text(FormationScript.target_ranks(sk))
		parts.append(where)
	return parts


## `body` is "description\neffect · effect · effect" (or just one of the two): the
## description is plain text and each effect gets its own row.
func _make_custom_tooltip(_for_text: String) -> Object:
	if compact and not details.shows_full():
		return TooltipCardScript.brief_card(brief_title, brief_lines, I18n.t("¡Combo listo!") if combo_note != "" else "")
	var lines: Array = Array(body.split("\n", false))
	var bullets: Array = []
	var last: String = str(lines[-1]) if not lines.is_empty() else ""
	if lines.size() > 1 or last.contains(" · ") or EFFECT_PREFIXES.any(func(p): return last.begins_with(I18n.t(p))):
		bullets = Array(str(lines.pop_back()).split(" · ", false))
	if combo_note != "":
		bullets.push_front(combo_note)
	# What a skill leaves on an enemy is good news, however many minus signs it has.
	var good: Array = bullets.filter(func(b): return StatusEffectsScript.names_harm(str(b).get_slice(":", 0)))
	return TooltipCardScript.text_card(title, lines, bullets, key_hint(), good)


## "Tecla: 1 (o Tab y Enter)" for the tooltip's last line; "" with no hotkey.
func key_hint() -> String:
	return I18n.t("Tecla: %s (o Tab y Enter)") % hotkey if hotkey != "" and not Gamepad.active else ""
