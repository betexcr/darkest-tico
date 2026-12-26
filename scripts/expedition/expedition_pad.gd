extends "res://scripts/ui/pad_host.gd"

## The expedition with a gamepad (P9-81). On the map the d-pad walks and nothing has the focus; LT / RT go
## to the buttons and B comes back. In a fight the focus stays on the action bar, LB / RB change the target,
## X opens the alforja and Y shows the enemy; while picking whom, the d-pad moves the cursor.
## `screen` = expedition_screen.gd.

const SkillButtonScript := preload("res://scripts/ui/skill_button.gd")
const InventorySlotScript := preload("res://scripts/ui/inventory_slot.gd")
const EquipSlotScript := preload("res://scripts/ui/equip_slot.gd")
const PromptBarScript := preload("res://scripts/ui/prompt_bar.gd")
const HintCardScript := preload("res://scripts/ui/hint_card.gd")

const EXPLORE := 0
const EVENT := 1
const COMBAT := 2


func _ready() -> void:
	var bar := PromptBarScript.new(prompts)
	var actions: Control = screen.get_node("BottomPanel/Row/Actions")
	actions.add_child(bar)
	actions.move_child(bar, screen._turn_label.get_index() + 1)
	Gamepad.badge(screen._menu, "pad_menu")
	screen._combat.hero_turn_started.connect(func(_h): _start_turn.call_deferred())
	Gamepad.device_changed.connect(_on_device)
	if Gamepad.active:
		_on_device.call_deferred(true)


func _on_device(on: bool) -> void:
	screen.refresh_help()
	if on:
		HintCardScript.fire(screen, "gamepad")


func _mode() -> int:
	return int(screen._mode)


func _picking() -> bool:
	return _mode() == COMBAT and not screen._pending.is_empty()


func _focus_owner() -> Control:
	return Gamepad.focus_owner(get_tree().root)


func roots() -> Array:
	if _picking():
		return [screen]
	if screen._event_panel.visible:
		return [screen._event_panel]
	return [screen.get_node("BottomPanel"), screen.get_node("Stage/TopBar"), screen._enemy_info]


func zones() -> Array:
	if screen._event_panel.visible:
		return [screen._event_panel]
	return [screen._skills, screen.get_node("BottomPanel/Row/HeroInfo"), screen.get_node("BottomPanel/Row/SidePanel"), screen.get_node("Stage/TopBar"), screen._enemy_info]


func walks() -> bool:
	if _mode() == COMBAT:
		return _picking() or screen._combat.active_hero().is_empty()  # the enemies are playing
	return _mode() == EXPLORE and not screen._event_panel.visible


func first() -> Control:
	if screen._event_panel.visible:
		return Gamepad.first_in([screen._event_actions])
	return Gamepad.first_in([screen._skills])


## A new hero's turn: the first thing they can do, unless the focus is on a button that works.
func _start_turn() -> void:
	if not Gamepad.active or not is_inside_tree() or _mode() != COMBAT or _picking():
		return
	var cur: Control = _focus_owner()
	if cur == null or not screen._skills.is_ancestor_of(cur) or (cur is BaseButton and cur.disabled):
		Gamepad.focus(first())


func step(dir: Vector2i) -> bool:
	if _picking():
		screen._move_cursor(-1 if dir.x < 0 or dir.y < 0 else 1)
		return true
	if walks() and _focus_owner() == null:
		if _mode() == EXPLORE:
			screen._try_move(dir)
		return true
	return false


func press(action: String) -> bool:
	if action == "pad_menu":
		screen._menu.open()
		return true
	if _picking():
		return _press_picking(action)
	var cur: Control = _focus_owner()
	match action:
		"ui_accept":
			return walks() and cur == null
		"ui_cancel":
			_back(cur)
			return true
		"pad_tab_prev", "pad_tab_next":
			var by: int = 1 if action == "pad_tab_next" else -1
			if _mode() == COMBAT:
				if not screen._combat.active_hero().is_empty():
					screen._cycle_target(by)
					if screen._enemy_info.visible and not screen._inspected_is_hero:
						screen._show_enemy_info(screen._combat.current_target())
			else:
				_next_hero(by)
			return true
		"pad_y":
			_sheet()
			return true
		"pad_x":
			if cur is InventorySlotScript and not screen._skills.is_ancestor_of(cur) or cur is EquipSlotScript:
				return false
			_bag()
			return true
	return false


func _press_picking(action: String) -> bool:
	match action:
		"ui_accept":
			if screen._cursor != null and is_instance_valid(screen._cursor):
				screen._execute_pending(screen._cursor.data)
		"ui_cancel":
			screen._cancel_pending()
		"pad_tab_prev":
			screen._move_cursor(-1)
		"pad_tab_next":
			screen._move_cursor(1)
		"pad_y":
			_sheet()
		_:
			return action in ["pad_x", "pad_zone_prev", "pad_zone_next"]
	return true


func _back(cur: Control) -> void:
	if screen._enemy_info.visible:
		screen._hide_enemy_info()
	elif _mode() == EXPLORE:
		if cur != null:
			cur.release_focus()
		screen._show_page(false)
	elif _mode() == COMBAT and not screen._combat.active_hero().is_empty():
		if not screen._bar_kids().all(func(c): return c is SkillButtonScript):
			screen._on_hero_turn(screen._combat.active_hero())
		elif cur == null or not screen._skills.is_ancestor_of(cur):
			Gamepad.focus(first())


func _next_hero(by: int) -> void:
	var living: Array = screen._hero_units.filter(func(u): return is_instance_valid(u) and not u.is_dead()).map(func(u): return u.data)
	if living.is_empty():
		return
	var at: int = -1
	for i in living.size():
		if is_same(living[i], screen._viewed_hero):
			at = i
	screen._view_hero(living[posmod(at + by, living.size())])
	if screen._enemy_info.visible and screen._inspected_is_hero:
		screen._show_hero_info(screen._viewed_hero)


## Y: the one under the cursor; in a fight the target, then the hero of the turn; on the map the hero shown.
func _sheet() -> void:
	var open: bool = screen._enemy_info.visible
	if _picking():
		var u = screen._cursor
		if u == null or not is_instance_valid(u) or (open and is_same(screen._inspected, u.data)):
			screen._hide_enemy_info()
		elif u.is_hero:
			screen._show_hero_info(u.data)
		else:
			screen._show_enemy_info(u.data)
	elif _mode() == COMBAT:
		if not open:
			screen._show_enemy_info(screen._combat.current_target())
		elif not screen._inspected_is_hero and not screen._combat.active_hero().is_empty():
			screen._show_hero_info(screen._combat.active_hero())
		else:
			screen._hide_enemy_info()
	elif open:
		screen._hide_enemy_info()
	elif not screen._event_panel.visible:
		screen._show_hero_info(screen._viewed_hero)


## X: in a fight what can be used now; on the map the whole alforja, and back.
func _bag() -> void:
	if _mode() == COMBAT:
		var hero: Dictionary = screen._combat.active_hero()
		if hero.is_empty():
			return
		if screen._bar_kids().all(func(c): return c is SkillButtonScript):
			screen._show_combat_items(hero)
		else:
			screen._on_hero_turn(hero)
	elif _mode() == EXPLORE:
		screen._show_page(not screen._inventory.visible)
		if screen._inventory.visible:
			await get_tree().process_frame
			await get_tree().process_frame
			if is_inside_tree():
				Gamepad.focus(Gamepad.first_in([screen._inventory]))
		else:
			_back(_focus_owner())


func scroll_target() -> Control:
	return screen._enemy_info_body if screen._enemy_info.visible else (null if screen._event_panel.visible else screen._log)


func glossary_start() -> String:
	return "estados" if _mode() == COMBAT else ""


func item_options(id: String) -> Array:
	var out: Array = []
	var wear: bool = GameState.is_equipment(id)
	if _mode() == COMBAT:
		return [[tr("Ponérselo (gasta el turno)"), screen._on_item_pressed.bind(id), not GameState.equip_turn_hero.is_empty()]] if wear else []
	for h in GameState.party:
		if not bool(h.get("dead", false)):
			out.append([(tr("Ponérselo a %s") if wear else tr("Usarlo en %s")) % h.get("name", "?"), func():
				screen._view_hero(h)
				screen._on_item_pressed(id), true])
	return out


func slot_options(hero: Dictionary, slot: String) -> Array:
	var out: Array = []
	var ok: bool = GameState.can_change_equipment(hero)
	if str(hero.get("equipment", {}).get(slot, "")) != "":
		out.append([tr("Quitar: %s") % GameState.get_item(str(hero["equipment"][slot])).get("name", ""),
			func(): screen._on_equipment_changed(GameState.unequip(hero, slot)), ok])
	for it in GameState.inventory:
		var id: String = str(it["id"])
		if GameState.is_equipment(id) and GameState.slots_for(id).has(slot):
			out.append([tr("Poner: %s") % GameState.get_item(id).get("name", id),
				func(): screen._on_equipment_changed(GameState.equip(hero, id, slot)), ok])
	return out if not out.is_empty() else [[tr("Nada en la alforja va aquí"), Callable(), false]]


func prompts() -> Array:
	var cur: Control = _focus_owner()
	if _picking():
		return [[["move"], tr("Elegir")], [["ui_accept"], tr("Confirmar")], [["pad_y"], tr("Ficha")], [["ui_cancel"], tr("Volver")]]
	if screen._event_panel.visible:
		return [[["move"], tr("Elegir")], [["ui_accept"], tr("Confirmar")]]
	var out: Array = []
	if _mode() == COMBAT:
		out = [[["pad_tab_prev", "pad_tab_next"], tr("Objetivo")], [["pad_x"], tr("Alforja")], [["pad_y"], tr("Ficha")], [["pad_tips"], tr("Detalles")]]
	elif cur == null:
		out = [[["move"], tr("Caminar")], [["pad_x"], tr("Alforja")], [["pad_y"], tr("Ficha")], [["pad_tab_prev", "pad_tab_next"], tr("Héroe")]]
	else:
		out = [[["pad_x"], tr("Opciones") if cur is InventorySlotScript or cur is EquipSlotScript else tr("Alforja")], [["ui_cancel"], tr("Volver al mapa")]]
	out.append([["pad_zone_prev", "pad_zone_next"], tr("Botones")])
	out.append([["pad_menu"], tr("Menú")])
	return out
