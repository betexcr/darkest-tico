extends "res://scripts/ui/pad_host.gd"

## The town with a gamepad (P9-81): LB / RB walk from building to building (also with one open), LT / RT
## jump between the town or the building, the heroes, the alforja and the bars, Y shows the sheet of the
## hero in focus, X the choices for an item. `screen` = hacienda_hub.gd.

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const ItemMenuScript := preload("res://scripts/ui/item_menu.gd")
const InventorySlotScript := preload("res://scripts/ui/inventory_slot.gd")
const EquipSlotScript := preload("res://scripts/ui/equip_slot.gd")
const PromptBarScript := preload("res://scripts/ui/prompt_bar.gd")
const HintCardScript := preload("res://scripts/ui/hint_card.gd")


func _ready() -> void:
	Gamepad.badge(screen.get_node("Building/VBox/Head").find_child("Close", true, false), "ui_cancel")
	Gamepad.badge(screen.get_node("BottomBar/Row/BtnQuit"), "pad_menu")
	# Over the bottom bar, where the town has room.
	var back := PanelContainer.new()
	back.name = "Prompts"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := CardScript.flat(Color(0.05, 0.04, 0.035, 0.94), Color(CardScript.BORDER, 0.5), 1, 4, 2)
	box.content_margin_left = 8
	box.content_margin_right = 8
	back.add_theme_stylebox_override("panel", box)
	back.set_meta("audit_overlay", true)
	var bar := PromptBarScript.new(prompts)
	back.add_child(bar)
	screen.add_child(back)
	back.visible = false
	Gamepad.device_changed.connect(_on_device)
	bar.minimum_size_changed.connect(_place_bar.bind(back))
	bar.child_order_changed.connect(_place_bar.bind(back), CONNECT_DEFERRED)
	screen.resized.connect(_place_bar.bind(back))
	_on_device(Gamepad.active)


func _on_device(on: bool) -> void:
	var back: Control = screen.get_node("Prompts")
	back.visible = on
	back.get_child(0).visible = on
	_place_bar(back)
	if on and is_inside_tree():
		HintCardScript.fire(screen, "gamepad")


func _place_bar(back: Control) -> void:
	if not is_instance_valid(back) or not back.is_inside_tree():
		return
	var foot: Control = screen.get_node("BottomBar")
	back.size = Vector2(screen.get_node("Right").position.x - 24.0, 0.0)
	back.position = Vector2(12.0, foot.position.y - back.get_combined_minimum_size().y)


func _building_open() -> bool:
	return screen._window.visible


func _page() -> Control:
	return screen._pages.get_node_or_null(str(screen._open_building)) if _building_open() else null


func roots() -> Array:
	if _building_open():
		return [screen._window, screen.get_node("Right"), screen.get_node("BottomBar"), screen.get_node("Banner")]
	# The town, the bars and whatever a task hangs over the town (a hero's story to read).
	return screen.get_children().filter(func(c): return c is Control and c.visible)


func zones() -> Array:
	return [screen._window if _building_open() else screen._town, screen._roster_list, screen._pack_grid,
		screen.get_node("BottomBar"), screen.get_node("Banner")]


func first() -> Control:
	if not _building_open():
		return screen._buildings.get("pulperia", null)
	var c: Control = screen.first_focusable(_page())
	return c if c != null else screen.first_focusable(screen._window)


func _focus_owner() -> Control:
	return Gamepad.focus_owner(get_tree().root)


func press(action: String) -> bool:
	var cur: Control = _focus_owner()
	match action:
		"ui_cancel":
			if _building_open():
				return false  # the hub closes it
			if cur != null and not screen._town.is_ancestor_of(cur):
				Gamepad.focus(first())
			return true
		"pad_tab_prev", "pad_tab_next":
			_next_building(1 if action == "pad_tab_next" else -1, cur)
			return true
		"pad_y":
			var h: Dictionary = _hero_of(cur)
			if not h.is_empty():
				screen._show_hero_sheet(h)
			return true
		"pad_x":
			if cur is InventorySlotScript or cur is EquipSlotScript:
				return false
			Gamepad.focus(Gamepad.first_in([screen._pack_grid]))
			return true
	return false


func _next_building(step: int, cur: Control) -> void:
	var order: Array = screen._buildings.values()
	order.sort_custom(func(a, b): return float(a.get_meta("row").get("x", 0)) < float(b.get_meta("row").get("x", 0)))
	if order.is_empty():
		return
	var at: int = order.find(screen._buildings.get(screen._open_building)) if _building_open() else order.find(cur)
	var b: Control = order[posmod(at + step, order.size())] if at >= 0 else order[0]
	if _building_open():
		screen.open_building(b.id)
		screen._focus_return = b
		Gamepad.focus(first())
	else:
		Gamepad.focus(b)


## The hero whose roster row has the focus, else the chosen one.
func _hero_of(cur: Control) -> Dictionary:
	var n: Node = cur
	while n != null and n != screen:
		if n.has_meta("hero_uid"):
			for h in GameState.roster:
				if int(h.get("uid", 0)) == int(n.get_meta("hero_uid")):
					return h
		n = n.get_parent()
	return screen._selected


func accept_opens_menu(cell: Control) -> bool:
	return cell is InventorySlotScript and cell.item_id != "" and not screen._selling()


func item_options(id: String) -> Array:
	var out: Array = []
	var shop: String = screen._sell_shop()
	if shop != "" and GameState.shop_of(id) == shop:
		out.append([tr("Vender por %d ₡") % GameState.sell_price(id), func(): screen._act("sell", func(): return GameState.sell_item(id, shop)), true])
	if GameState.is_equipment(id):
		var order: Array = GameState.party + GameState.roster.filter(func(h): return not GameState.is_in_party(h))
		for h in order:
			out.append([tr("Ponérselo a %s") % h.get("name", "?"), func():
				screen._selected = h
				screen._act("equip", func(): return GameState.equip(h, id)), GameState.can_change_equipment(h)])
	return out


func slot_options(hero: Dictionary, slot: String) -> Array:
	var out: Array = []
	if str(hero.get("equipment", {}).get(slot, "")) != "":
		out.append([tr("Quitar: %s") % GameState.get_item(str(hero["equipment"][slot])).get("name", ""),
			func(): screen._act("unequip", func(): return GameState.unequip(hero, slot)), true])
	for it in GameState.inventory:
		var id: String = str(it["id"])
		if GameState.is_equipment(id) and GameState.slots_for(id).has(slot):
			out.append([tr("Poner: %s") % GameState.get_item(id).get("name", id),
				func(): screen._act("equip", func(): return GameState.equip(hero, id, slot)), GameState.can_change_equipment(hero)])
	return out if not out.is_empty() else [[tr("Nada en la alforja va aquí"), Callable(), false]]


func prompts() -> Array:
	var cur: Control = _focus_owner()
	var out: Array = []
	if cur is InventorySlotScript or cur is EquipSlotScript:
		out.append([["pad_x"], tr("Opciones")])
	else:
		out.append([["pad_x"], tr("Alforja")])
	out.append([["pad_y"], tr("Ficha")])
	out.append([["pad_tab_prev", "pad_tab_next"], tr("Edificios")])
	out.append([["pad_zone_prev", "pad_zone_next"], tr("Partes de la pantalla")])
	if _building_open():
		out.append([["ui_cancel"], tr("Volver")])
	out.append([["pad_help"], tr("Glosario")])
	return out
