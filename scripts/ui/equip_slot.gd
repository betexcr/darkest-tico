extends Button

## One of a hero's 4 equipment slots (weapon, armor, accessory1, accessory2).
## Drop an equipment item here to equip it; click to send it back to the inventory.

signal changed(message: String)

const LABELS := {"weapon": "Arma", "armor": "Armadura", "accessory1": "Accesorio", "accessory2": "Accesorio"}  # i18n
## What an empty cell shows (P7-04: short enough to stay readable in a 44 px cell).
const SHORT := {"weapon": "Arma", "armor": "Armad.", "accessory1": "Acces.", "accessory2": "Acces."}  # i18n

const ItemTooltipScript := preload("res://scripts/ui/item_tooltip.gd")
const TooltipCardScript := preload("res://scripts/ui/tooltip_card.gd")
const UiThemeScript := preload("res://scripts/ui/ui_theme.gd")

var hero: Dictionary = {}
var slot: String = ""
var _item_id: String = ""


func setup(slot_id: String) -> void:
	slot = slot_id
	custom_minimum_size = Vector2(44, 48)
	clip_text = true
	# P7-04: thin side padding (the caption "Accesorio" shrinks to fit the cell); the theme
	# also blanks Godot's tooltip frame, as ItemTooltip.clear_frame does.
	theme = _slot_theme()
	TooltipCardScript.fit_font_size(self, 10, 9)
	pressed.connect(_on_pressed)


static var _theme_cache: Theme = null


## The game's button look with 2 px side padding, and no frame around the item card.
static func _slot_theme() -> Theme:
	if _theme_cache != null:
		return _theme_cache
	var th := Theme.new()
	var looks := {"normal": [UiThemeScript.FILL, UiThemeScript.EDGE, 1],
		"hover": [UiThemeScript.FILL_HOVER, TooltipCardScript.GOLD, 1],
		"pressed": [UiThemeScript.FILL_PRESSED, TooltipCardScript.GOLD, 2],
		"hover_pressed": [UiThemeScript.FILL_PRESSED, TooltipCardScript.GOLD, 2],
		"disabled": [UiThemeScript.FILL_DISABLED, UiThemeScript.EDGE_DISABLED, 1]}
	for st in looks:
		var sb: StyleBoxFlat = UiThemeScript.button_box(looks[st][0], looks[st][1], looks[st][2])
		sb.content_margin_left = 0  # (P9-91: "Armad." keeps capitals of 9 px on the Deck)
		sb.content_margin_right = 0
		th.set_stylebox(st, "Button", sb)
	th.set_stylebox("panel", "TooltipPanel", StyleBoxEmpty.new())
	_theme_cache = th
	return th


func show_hero(h: Dictionary) -> void:
	hero = h
	icon = null
	var id: String = str(h.get("equipment", {}).get(slot, "")) if not h.is_empty() else ""
	_item_id = id
	if id == "":
		text = tr(str(SHORT.get(slot, slot)))
		tooltip_text = Gamepad.say(tr("%s\nVacío. Arrastra aquí un artículo de la alforja."), tr("%s\nVacío.")) % tr(str(LABELS.get(slot, slot)))
		modulate = Color(1, 1, 1, 0.6)
		TooltipCardScript.fit_font_size(self, 10, 9)
		return
	modulate = Color.WHITE
	var icon_path: String = "res://assets/items/%s.png" % id
	if ResourceLoader.exists(icon_path):
		icon = load(icon_path) as Texture2D
		expand_icon = true
		text = ""
	else:
		text = str(GameState.get_item(id).get("name", id)).split(" ")[0].substr(0, 8)
	TooltipCardScript.fit_font_size(self, 10, 9)
	tooltip_text = tr("%s\nClic para quitarlo.") % [GameState.item_tooltip(id)]


## Item card for a worn item; an empty slot gets the standard text card.
func _make_custom_tooltip(for_text: String) -> Object:
	if _item_id != "":
		return ItemTooltipScript.build(_item_id, tr("Clic para quitarlo."))
	return TooltipCardScript.from_text(for_text)


## P9-81: X with a gamepad (and A on an empty slot) picks from the alforja what fits here.
func pad_menu(host: Node) -> void:
	if host != null and not hero.is_empty():
		preload("res://scripts/ui/item_menu.gd").open(self, host.slot_options(hero, slot))


func pad_hint() -> String:
	return tr("X: ponerle algo de la alforja")


func _on_pressed() -> void:
	if hero.is_empty():
		return
	if Gamepad.active and _item_id == "":
		pad_menu(Gamepad.host(get_tree().root))
		return
	var had: bool = str(hero.get("equipment", {}).get(slot, "")) != ""
	var msg: String = GameState.unequip(hero, slot)
	if had:
		Sfx.play("unequip" if str(hero.get("equipment", {}).get(slot, "")) == "" else "ui_denied")
	changed.emit(msg)


## While a piece of equipment is dragged, the slots it can go into light up (owner
## 2026-11-19); Godot tells every control when a drag begins and ends.
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_set_drop_hint(_can_drop_data(Vector2.ZERO, get_viewport().gui_get_drag_data()))
	elif what == NOTIFICATION_DRAG_END:
		_set_drop_hint(false)


var drop_hint: bool = false


func _set_drop_hint(on: bool) -> void:
	drop_hint = on
	if not on:
		for st in ["normal", "hover", "disabled"]:
			remove_theme_stylebox_override(st)
		show_hero(hero)
		return
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.3, 0.24, 0.1, 0.95)
	box.border_color = Color(1.0, 0.82, 0.38)
	box.set_border_width_all(3)
	box.set_corner_radius_all(4)
	box.shadow_color = Color(1.0, 0.82, 0.38, 0.55)
	box.shadow_size = 8
	for st in ["normal", "hover", "disabled"]:
		add_theme_stylebox_override(st, box)
	modulate = Color.WHITE


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and str(data.get("kind", "")) == "item" and not hero.is_empty() \
		and GameState.can_change_equipment(hero) and GameState.slots_for(str(data.get("id", ""))).has(slot)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var msg: String = GameState.equip(hero, str(data.get("id", "")), slot)
	Sfx.play("equip" if msg == "" else "ui_denied")
	changed.emit(msg)
