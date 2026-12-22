extends HBoxContainer

## Cementerio (P9-40): the hub page `cementerio`. One gravestone per fallen hero on the left
## (GameState.records.fallen, newest first), the picked one's story and epitaph on the right,
## and the week's flowers. Moving the focus through the stones shows each one.

signal flowers(uid: int)

const C := preload("res://scripts/ui/tooltip_card.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")
const EpitaphsScript := preload("res://scripts/domain/epitaphs.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const RegionHazardsScript := preload("res://scripts/domain/region_hazards.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const ExpeditionLoaderScript := preload("res://scripts/domain/expedition_loader.gd")
const MissionsScript := preload("res://scripts/domain/missions.gd")
const TrapRulesScript := preload("res://scripts/domain/trap_rules.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")

const STONE := Vector2(98, 104)
const DETAIL_W := 370.0

var selected: int = -1
var _count: Label
var _stones: HFlowContainer
var _detail: VBoxContainer
var _group := ButtonGroup.new()
var _buttons: Dictionary = {}
var _btn_flowers: Button


func _init() -> void:
	name = "cementerio"
	visible = false
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	visibility_changed.connect(func(): if is_visible_in_tree(): refresh())


## Built the first time the page is shown, so the town costs nothing extra.
func _build() -> void:
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	add_child(left)
	_count = C.label("", 13, C.MUTED, true, 420.0)
	left.add_child(_count)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	left.add_child(scroll)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 4)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pad)
	_stones = HFlowContainer.new()
	_stones.add_theme_constant_override("h_separation", 8)
	_stones.add_theme_constant_override("v_separation", 8)
	pad.add_child(_stones)
	var line := ColorRect.new()
	line.color = Color(C.BORDER, 0.35)
	line.custom_minimum_size = Vector2(1, 0)
	add_child(line)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(DETAIL_W, 0)
	right.add_theme_constant_override("separation", 8)
	add_child(right)
	var dscroll := ScrollContainer.new()
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(dscroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 7)
	dscroll.add_child(_detail)
	_btn_flowers = Button.new()
	_btn_flowers.name = "Flowers"
	C.set_font_size(_btn_flowers, 15)
	_btn_flowers.pressed.connect(func():
		flowers.emit(selected)
		refresh()
	)
	right.add_child(_btn_flowers)


func refresh() -> void:
	if _stones == null:
		_build()
	var had: bool = _buttons.has(selected) and _buttons[selected].has_focus()
	for c in _stones.get_children():
		_stones.remove_child(c)
		c.queue_free()
	_buttons.clear()
	var fallen: Array = GameState.records["fallen"]
	var dead: int = RecordsScript.dead_count(GameState.records)
	_count.text = tr_n("Descansa aquí %d de la cuadrilla.", "Descansan aquí %d de la cuadrilla.", dead) % dead if dead > 0 else tr("Nadie de la cuadrilla descansa aquí todavía. El zacate está recién cortado, por si acaso.")
	for i in range(fallen.size() - 1, -1, -1):
		_stones.add_child(_stone(fallen[i]))
	if not _buttons.has(selected):
		selected = int(fallen[-1].get("uid", 0)) if not fallen.is_empty() else -1
	show_grave(selected)
	if had and _buttons.has(selected):
		_buttons[selected].grab_focus()


func _stone(g: Dictionary) -> Button:
	var uid: int = int(g.get("uid", 0))
	var back: bool = int(g.get("back", 0)) > 0
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = _group
	b.custom_minimum_size = STONE
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var week: int = int(g.get("week", 0))
	b.text = "%s\n%s\n%s" % ["✝" if not back else "·", g.get("name", "?"), tr("Sem. %d") % week if week > 0 else "—"]
	if int(g.get("flowers", 0)) == GameState.week:
		b.text += " ✿"
	b.tooltip_text = "%s\n%s" % [g.get("name", "?"), _class(g)]
	C.fit_font_size.call_deferred(b, 13, 10)
	var hue: Color = Color(0.2, 0.19, 0.175) if not back else Color(0.12, 0.115, 0.11)
	for st in [["normal", hue, Color(0.42, 0.4, 0.36)], ["hover", hue.lightened(0.08), C.BORDER], ["pressed", hue.lightened(0.1), C.GOLD],
			["hover_pressed", hue.lightened(0.14), C.GOLD]]:
		b.add_theme_stylebox_override(st[0], _slab(st[1], st[2]))
	b.add_theme_color_override("font_color", C.TEXT if not back else C.MUTED)
	b.pressed.connect(show_grave.bind(uid))
	b.focus_entered.connect(show_grave.bind(uid))
	_buttons[uid] = b
	return b


## A gravestone: round on top, flat where it stands.
static func _slab(bg: Color, border: Color) -> StyleBoxFlat:
	var s := C.flat(bg, border, 2, 4, 6)
	s.corner_radius_top_left = 34
	s.corner_radius_top_right = 34
	s.border_width_bottom = 5
	return s


func show_grave(uid: int) -> void:
	selected = uid
	for k in _buttons:
		_buttons[k].set_pressed_no_signal(k == uid)
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var g: Dictionary = RecordsScript.grave(GameState.records, uid)
	_refresh_flowers(g)
	if g.is_empty():
		_detail.add_child(C.label(tr("Cuando alguien no vuelva de una expedición, aquí se le pone su lápida."), 14, C.MUTED, true, DETAIL_W - 14.0))
		return
	var back: int = int(g.get("back", 0))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var pic: Control = C.picture(GameState.portrait_path(g), 64.0)
	pic.modulate = Color(0.6, 0.58, 0.56)
	pic.tooltip_text = "%s\n%s" % [g.get("name", "?"), _class(g)]
	head.add_child(pic)
	var names := VBoxContainer.new()
	names.add_child(C.title_label(str(g.get("name", "?")), 20, DETAIL_W - 90.0))
	names.add_child(C.label("%s · %s" % [_class(g), tr("Resolución %d") % int(g.get("level", 0))], 13, C.MUTED, true, DETAIL_W - 90.0))
	head.add_child(names)
	_detail.add_child(head)
	_detail.add_child(C.rule())
	for l in EpitaphsScript.of(g, _family(g)):
		var e := C.label("«%s»" % l, 15, C.GOLD, true, DETAIL_W - 14.0)
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_detail.add_child(e)
	_detail.add_child(C.rule())
	for l in facts(g):
		_detail.add_child(C.label(l, 13, C.TEXT, true, DETAIL_W - 14.0))
	if back > 0:
		_detail.add_child(C.label(EpitaphsScript.gendered(tr("La tumba está vacía: volvió del más allá en la semana %d. La lápida se queda, para que no se confíe."), str(g.get("sex", "m"))) % back, 13, C.GOOD, true, DETAIL_W - 14.0))
	if int(g.get("flowers", 0)) > 0:
		_detail.add_child(C.label(tr("Últimas flores: semana %d.") % int(g["flowers"]), 12, C.MUTED, true, DETAIL_W - 14.0))


func _refresh_flowers(g: Dictionary) -> void:
	var can: bool = RecordsScript.can_flower(GameState.records, GameState.week)
	_btn_flowers.visible = not g.is_empty()
	_btn_flowers.disabled = not can
	_btn_flowers.text = tr("Dejar flores (estrés -%d a todos)") % BalanceScript.int_of("cemetery.flowers_stress") if can else tr("Ya hay flores esta semana")
	_btn_flowers.tooltip_text = tr("Dejar flores\nUna vez por semana, gratis. Cada héroe de la hacienda pierde %d de estrés.") % BalanceScript.int_of("cemetery.flowers_stress")


static func _class(g: Dictionary) -> String:
	return GameState.class_name_for(GameState.get_hero_template(str(g.get("hero_id", ""))), str(g.get("sex", "")))


static func _family(g: Dictionary) -> String:
	return str(GameState.enemy_data(str((g.get("cause", {}) as Dictionary).get("id", ""))).get("family", ""))


## Where, when and of what, one line each. Older graves say what is known.
static func facts(g: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var region: String = str(g.get("region", ""))
	if int(g.get("week", 0)) <= 0:
		out.append(I18n.t("Cayó antes de que alguien llevara estas cuentas."))
	elif g.has("floor"):
		out.append(I18n.t("Semana %d, Pozo sin Fondo, piso %d") % [int(g["week"]), int(g["floor"])])
	elif region == "":
		out.append(I18n.t("Semana %d") % int(g["week"]))
	else:
		out.append(I18n.t("Semana %d, %s (%s)") % [int(g["week"]), GameState.region_name(region), str(ResolveSystemScript.difficulty(str(g.get("difficulty", ""))).get("name", ""))])
	var cause: String = cause_text(g)
	if cause != "":
		out.append(EpitaphsScript.gendered(I18n.t("Qué {lo|la} mató: %s"), str(g.get("sex", "m"))) % cause)
	return out


## What killed them ("" when nobody knows).
static func cause_text(g: Dictionary) -> String:
	var c: Dictionary = g.get("cause", {})
	var id: String = str(c.get("id", ""))
	match str(c.get("kind", "")):
		"enemy":
			var e: Dictionary = GameState.enemy_data(id)
			for s in e.get("skills", []):
				if str(s.get("id", "")) == str(c.get("skill", "")):
					return "%s · %s" % [e.get("name", id), s.get("name", "")]
			return str(e.get("name", id))
		"status":
			return StatusEffectsScript.display_name(id)
		"trap":
			return str(TrapRulesScript.get_trap(id).get("name", I18n.t("Una trampa")))
		"curio":
			return str(GameState.get_curio(id).get("name", I18n.t("Lo que no había que tocar")))
		"mission":  # a choice in one of the mission's rooms (P9-10)
			return str(MissionsScript.room(MissionsScript.type_of(id), str(c.get("skill", ""))).get("name", I18n.t("El encargo")))
		"hazard":
			var entry: Dictionary = RegionProgressScript.entry_by_id(str(g.get("region", "")))
			for h in ExpeditionLoaderScript.load_region(str(entry.get("path", ""))).get("hazards", []) if not entry.is_empty() else []:
				if str(h.get("id", "")) == id:
					return str(h.get("name", ""))
			return I18n.t("El lugar mismo")
		"ally":
			return I18n.t("La ira ciega de un compañero")
		"colapso":
			var by: Dictionary = GameState.enemy_data(str(c.get("by", "")))
			return I18n.t("Un colapso mental") if by.is_empty() else I18n.t("Un colapso mental, frente a: %s") % by.get("name", "?")
	return ""
