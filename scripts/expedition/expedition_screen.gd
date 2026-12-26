extends Control

## One screen for the whole expedition (P4-09): explore rooms, resolve events and fight
## in place. Top: stage with the party (enemies join during fights). Bottom left: the
## hero card (active hero in combat, or whoever was clicked). Bottom right: room map or
## inventory, switched with the side tabs.

signal expedition_finished(reason: String)
## P9-13: "Volver al título" from the menu; the expedition stays saved where it is.
signal title_requested

## The action row holds this many full-size icons; with more they shrink to ACTION_ICON_SMALL.
const ACTION_ROW_FULL := 9
const ACTION_ICON_SMALL := Vector2(44, 44)
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const BattleUnitScript := preload("res://scripts/combat/battle_unit.gd")
const VolumeButtonScript := preload("res://scripts/ui/volume_button.gd")
const GlossaryButtonScript := preload("res://scripts/ui/glossary_button.gd")
const ArchiveCardScript := preload("res://scripts/ui/archive_card.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const ItemEffectsScript := preload("res://scripts/domain/item_effects.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const InventorySlotScript := preload("res://scripts/ui/inventory_slot.gd")
const EquipSlotScript := preload("res://scripts/ui/equip_slot.gd")
const SkillButtonScript := preload("res://scripts/ui/skill_button.gd")
const SkillRanksScript := preload("res://scripts/domain/skill_ranks.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const LightSystemScript := preload("res://scripts/domain/light_system.gd")
const HintCardScript := preload("res://scripts/ui/hint_card.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const TrapRulesScript := preload("res://scripts/domain/trap_rules.gd")
const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const CombatControllerScript := preload("res://scripts/combat/combat_controller.gd")
const ArenaChipScript := preload("res://scripts/ui/arena_chip.gd")
const CombosScript := preload("res://scripts/domain/combos.gd")
const AccountsScript := preload("res://scripts/domain/accounts.gd")
const TelegraphScript := preload("res://scripts/domain/telegraph.gd")
const ItemHoverScript := preload("res://scripts/ui/item_hover.gd")
const ModifiersScript := preload("res://scripts/domain/modifiers.gd")
const ContrastScript := preload("res://scripts/ui/contrast.gd")
const CurseRulesScript := preload("res://scripts/domain/curse_rules.gd")
const MissionFlowScript := preload("res://scripts/expedition/mission_flow.gd")
const ExpeditionMenuScript := preload("res://scripts/ui/expedition_menu.gd")
const RunKeeperScript := preload("res://scripts/expedition/run_keeper.gd")
const CombatFxScript := preload("res://scripts/combat/combat_fx.gd")
const AtmosphereScript := preload("res://scripts/ui/atmosphere.gd")
const CombatCameraScript := preload("res://scripts/combat/combat_camera.gd")
const BarkLayerScript := preload("res://scripts/ui/bark_layer.gd")
const BondsScript := preload("res://scripts/domain/bonds.gd")
const HeroCardScript := preload("res://scripts/ui/hero_card.gd")

## Characters from which an event's text counts as long (P9-30).
const LONG_EVENT_TEXT := 180
## The picture of a trap or a curio (P8-15), beside the event's text.
const EVENT_PICTURE := Vector2(380, 214)
const BG_EXPLORE := "res://assets/ui_bg/expedition_bg.png"
const BG_COMBAT := "res://assets/ui_bg/combat_bg.png"

enum Mode { EXPLORE, EVENT, COMBAT, ENDED }

## Event results (curios, traps) show in a card dialog (owner 2026-11-19), not only in the
## log. Off for headless -s runs (tests, bots), which press the event buttons themselves.
var results_modal: bool = not SaveService.is_script_run()
var _result_dialog: AcceptDialog = null
## Each hero (by uid: a Dictionary key would hash by content and miss once PV changes) as the
## fight began: hp, stress, dead, affliction, virtud.
var _battle_start: Dictionary = {}

@onready var _bg: TextureRect = $BgTexture
@onready var _room_label: Label = $Stage/TopBar/RoomLabel
@onready var _actor_label: Label = $Stage/TopBar/ActorLabel
@onready var _light_label: Label = $Stage/TopBar/LightLabel
@onready var _light_bar: ProgressBar = $Stage/TopBar/LightBar
@onready var _hero_row: HBoxContainer = $Stage/HeroRow
@onready var _enemy_row: HFlowContainer = $Stage/EnemyRow
@onready var _narration: Label = $Stage/Narration
@onready var _event_panel: PanelContainer = $Stage/EventPanel
@onready var _event_row: HBoxContainer = $Stage/EventPanel/Margin/Row
@onready var _event_title: Label = $Stage/EventPanel/Margin/Row/VBox/EventTitle
@onready var _event_text: Label = $Stage/EventPanel/Margin/Row/VBox/EventText
@onready var _event_actions: HFlowContainer = $Stage/EventPanel/Margin/Row/VBox/EventActions
@onready var _hero_portrait: TextureRect = $BottomPanel/Row/HeroCard/HeroPortrait
@onready var _hero_name: Label = $BottomPanel/Row/HeroInfo/HeroName
@onready var _hero_stats: Label = $BottomPanel/Row/HeroInfo/HeroStats
@onready var _turn_label: Label = $BottomPanel/Row/Actions/TurnLabel
## An HFlowContainer (P7-04): the map actions wrap at large text instead of widening the panel.
@onready var _skills: HFlowContainer = $BottomPanel/Row/Actions/Skills
@onready var _log: RichTextLabel = $BottomPanel/Row/Actions/Log
@onready var _map_view = $BottomPanel/Row/SidePanel/Pages/MapView
@onready var _inventory: GridContainer = $BottomPanel/Row/SidePanel/Pages/Inventory
@onready var _btn_map: Button = $BottomPanel/Row/SidePanel/Tabs/BtnMap
@onready var _btn_inventory: Button = $BottomPanel/Row/SidePanel/Tabs/BtnInventory
@onready var _combat = $Combat
@onready var _enemy_info: PanelContainer = $Stage/EnemyInfo
@onready var _enemy_info_name: Label = $Stage/EnemyInfo/VBox/Head/Name
@onready var _enemy_info_portrait: TextureRect = $Stage/EnemyInfo/VBox/Head/Portrait
@onready var _enemy_info_health: ProgressBar = $Stage/EnemyInfo/VBox/Health
@onready var _enemy_info_body: RichTextLabel = $Stage/EnemyInfo/VBox/Body

var _mode: int = Mode.EXPLORE
## P9-10: the mission's rooms, tracker and end (scripts/expedition/mission_flow.gd).
var _mission: MissionFlowScript = null
## P9-13: saves where the party is and comes back to it (scripts/expedition/run_keeper.gd).
var _run: RunKeeperScript = null
var _menu: ExpeditionMenuScript = null
## P9-72: the light and the weather over the backdrop (scripts/ui/atmosphere.gd).
var _atmosphere
## P9-11: what the heroes say, in bubbles over them.
var _barks
var _hero_units: Array = []
var _enemy_units: Array = []
var _viewed_hero: Dictionary = {}
## "← Adelante" / "Atrás →" on the hero card: fix the formation between fights (P1-03b).
var _formation_row: HBoxContainer
var _combat_node_id: String = ""
## While choosing a target after pressing a skill/item: {"side": "enemy"|"ally",
## "skill": Dictionary} or {"side": ..., "item": String}. Empty when not choosing.
var _pending: Dictionary = {}
var _equip_slots: Array = []
## Enemy shown in the info panel (click an enemy outside target-picking).
var _inspected: Dictionary = {}
var _inspected_is_hero: bool = false
## Camp phase (P3-07): respite left, skills used ("uid:skill"), whether someone keeps watch.
var _camp_respite: int = 0
var _camp_used: Array = []
var _camp_watch: bool = false
## Camp skills each hero got at this fogata (uid -> ids): shared + a random draw of class skills.
var _camp_hands: Dictionary = {}
## P7-02: the Luz tier the expedition started in (its min); falling below it fires a hint.
var _start_light_min: int = 0
var _combat_is_ambush: bool = false
## P6-12: the heroes in the current fight (lost heroes left out); empty outside fights.
var _fight_party: Array = []
## Enemy the player clicked during a fight: single-target attacks/items go straight to it.
var _selected_enemy: Dictionary = {}
var _btn_bestiary: Button
## Active hero's equipment when their turn began; a change spends the turn.
var _turn_equipment: Dictionary = {}


func _ready() -> void:
	# P7-04: the font sizes set in the .tscn follow "Tamaño del texto".
	CardScript.rescale_fonts(self)
	_set_background(_region_bg("background", BG_EXPLORE))
	# P9-03: with a season chip in the bar, a long title (the Portón's acts) gives way first.
	_room_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_room_label.size_flags_stretch_ratio = 3.0
	_room_label.mouse_filter = Control.MOUSE_FILTER_STOP
	# P8-06: the live-ops season, as on the town banner.
	var season_tip: String = ModifiersScript.tooltip(GameState.week)
	if season_tip != "":
		var sc: Control = CardScript.chip(str(GameState.active_modifier().get("name", "")), CardScript.HINT, 11)
		sc.name = "SeasonChip"
		sc.tooltip_text = season_tip
		sc.mouse_filter = Control.MOUSE_FILTER_STOP
		$Stage/TopBar.add_child(sc)
	# P4-04a: sound volume (speaker button) at the end of the top bar.
	# P7-03: the Glosario ("?" button, F1); in a fight it opens on the statuses.
	var glossary := GlossaryButtonScript.new()
	glossary.host = self
	glossary.context = func(): return "estados" if _mode == Mode.COMBAT else ""
	$Stage/TopBar.add_child(glossary)
	$Stage/TopBar.add_child(VolumeButtonScript.new())
	_menu = ExpeditionMenuScript.new(self)
	$Stage/TopBar.add_child(_menu)
	_mission = MissionFlowScript.new(self)
	_run = RunKeeperScript.new(self)
	_build_party()
	_map_view.room_clicked.connect(_on_room_clicked)
	_btn_map.pressed.connect(_show_page.bind(false))
	_btn_inventory.pressed.connect(_show_page.bind(true))
	$BottomPanel/Row/SidePanel/Tabs/Pad/BtnUp.pressed.connect(_try_move.bind(Vector2i.UP))
	$BottomPanel/Row/SidePanel/Tabs/Pad/BtnDown.pressed.connect(_try_move.bind(Vector2i.DOWN))
	$BottomPanel/Row/SidePanel/Tabs/Pad/BtnLeft.pressed.connect(_try_move.bind(Vector2i.LEFT))
	$BottomPanel/Row/SidePanel/Tabs/Pad/BtnRight.pressed.connect(_try_move.bind(Vector2i.RIGHT))
	_combat.hero_turn_started.connect(_on_hero_turn)
	_combat.actor_changed.connect(func(t: String): _actor_label.text = t)
	_combat.logged.connect(_log_line)
	_combat.enemy_changed.connect(_refresh_all)
	_combat.combat_over.connect(_on_combat_over)
	_combat.combat_decided.connect(func(victory: bool):
		if not victory:
			_rejoin_lost()
			_run.mark("end", {"reason": "defeat", "text": tr("La cuadrilla ha caído. La hacienda guarda silencio."), "unlogged": true}))
	_combat.combat_fled.connect(_on_combat_fled)
	_build_effects()
	_barks = BarkLayerScript.attach($Stage, func(): return _hero_units, _combat, _log, [_event_panel, _enemy_info])
	_combat.barked.connect(_barks.say)
	_build_equip_row()
	_build_formation_row()
	$Stage/EnemyInfo/VBox/Head/Close.pressed.connect(_hide_enemy_info)
	_btn_bestiary = Button.new()  # P9-60
	_btn_bestiary.name = "Bestiary"
	_btn_bestiary.text = tr("Bestiario (B)")
	_btn_bestiary.tooltip_text = tr("Bestiario (B)\nLo que la hacienda sabe de este enemigo hasta hoy.")
	CardScript.set_font_size(_btn_bestiary, 13)
	_btn_bestiary.pressed.connect(_open_bestiary)
	$Stage/EnemyInfo/VBox.add_child(_btn_bestiary)
	$Stage/EnemyInfo/VBox.move_child(_btn_bestiary, _enemy_info_body.get_index())
	_enemy_info_body.custom_minimum_size.y = 180.0  # it scrolls; the panel gives it the rest
	_fit_layout()
	_show_page(false)
	_view_hero(_first_living_hero())
	_start_light_min = int(LightSystemScript.tier(mini(int(GameState.mission_region_data.get("initial_light", GameState.light_max())), GameState.light_max())).get("min", 0))
	add_child(preload("res://scripts/expedition/expedition_pad.gd").new(self))  # P9-81: the gamepad
	if GameState.run_resumed:
		_log_line(tr("La cuadrilla sigue donde quedó: %s (%s).") % ([GameState.mission_info(GameState.mission)["name"], tr("piso %d") % GameState.descent_floor()] if GameState.in_descent()
			else [GameState.mission_region_data.get("name", tr("la oscuridad")), GameState.mission_difficulty.get("name", "")]), "dddddd")
		_run.resume.call_deferred()
		return
	if GameState.in_descent():
		_log_line(tr("La cuadrilla baja al pozo. Piso %d: %s.") % [GameState.descent_floor(), GameState.mission_region_data.get("name", "")], "dddddd")
	else:
		_log_line(tr("La cuadrilla entra a %s (%s).") % [GameState.mission_region_data.get("name", tr("la oscuridad")),
			GameState.mission_difficulty.get("name", "")], "dddddd")
	log_region_dangers()
	for l in GameState.mission_start_logs:
		_log_line(l, "cc7744")
	GameState.mission_start_logs = PackedStringArray()
	HintCardScript.fire(self, "map")  # P7-02
	_run.mark("enter")
	_enter_room()


## P6-02: the region's own dangers, on the way in (and on every floor of the descent).
func log_region_dangers() -> void:
	for l in GameState.RegionHazardsScript.describe(GameState.mission_region_data):
		_log_line(tr("Peligro de la región — %s") % [l], "cc9966")


## "Region — room"; on the descent the floor goes first.
func _room_title(label: String) -> String:
	var where: String = str(GameState.mission_region_data.get("name", ""))
	return "%s — %s" % [tr("Piso %d · %s") % [GameState.descent_floor(), where] if GameState.in_descent() else where, label]


## The region and the room in the top bar; the tooltip has the whole of a title cut short.
func _set_room_text(text: String) -> void:
	_room_label.text = text
	_room_label.tooltip_text = text


## The hero/enemy details panel closes on a click anywhere but a fighter or the panel itself
## (owner 2026-11-19). Seen before the GUI, so the click still does whatever it was for.
## P7-10: the keyboard is read here too, before the GUI, so a focused button never eats the
## arrows the map and the target cursor use (see `_keyboard`).
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if is_visible_in_tree() and _keyboard(key):
			get_viewport().set_input_as_handled()
		return
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or not _enemy_info.visible:
		return
	if _enemy_info.get_global_rect().has_point(mb.position):
		return
	# The painted part of each fighter (a hero's unit box spans the whole stage height).
	for u in _hero_units + _enemy_units:
		if is_instance_valid(u) and u.is_visible_in_tree() and u._holder.get_global_rect().grow(12.0).has_point(mb.position):
			return
	_hide_enemy_info()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.keycode == KEY_M:
			_show_page(false)
		elif key.keycode == KEY_I:
			_show_page(true)
		elif key.keycode == KEY_B:
			_open_bestiary()


# --- Keyboard (P7-10) ---------------------------------------------------------------
## Map: the arrows walk, 1–4 show that hero's card. Fight, a hero's turn: 1–4 the skills, 5
## Alforja, 6 Moverse, 7 Guardia, 8 Retirada, 9 Pasar, 0 Escuchar / Saldar (BAR_KEYS; each button shows its key);
## ← → change the target. Picking a target: the arrows or Tab move the cursor, Enter or Space
## confirm, Esc cancels. Alforja: 1–9 the items, Esc back. Tab / Enter reach every button.
const BAR_KEYS := {"_items": "5", "_move": "6", "_guard": "7", "_retreat": "8", "_pass": "9", "_listen": "0", "_settle": "0"}
## Units the target cursor moves over (left to right on the stage) and the one it is on.
var _cursor_units: Array = []
var _cursor = null


## Handles one key press; true if it was used.
func _keyboard(key: InputEventKey) -> bool:
	var digit: int = _digit(key)
	match _mode:
		Mode.EXPLORE:
			var dir: Vector2i = {KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT,
				KEY_RIGHT: Vector2i.RIGHT}.get(key.keycode, Vector2i.ZERO)
			if dir != Vector2i.ZERO:
				_try_move(dir)
				return true
			if digit >= 1 and digit <= _hero_units.size():
				var u = _hero_units[digit - 1]
				if is_instance_valid(u) and not u.is_dead():
					_view_hero(u.data)
					return true
		Mode.COMBAT:
			# P8-30: T = the whole card of the action under the mouse, or of the one with the focus.
			if key.keycode == KEY_T and _toggle_details():
				return true
			if not _pending.is_empty():
				match key.keycode:
					KEY_LEFT, KEY_UP:
						_move_cursor(-1)
						return true
					KEY_RIGHT, KEY_DOWN:
						_move_cursor(1)
						return true
					KEY_TAB:
						_move_cursor(-1 if key.shift_pressed else 1)
						return true
					KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
						if _cursor != null and is_instance_valid(_cursor):
							_execute_pending(_cursor.data)
						return true
					KEY_ESCAPE:
						_cancel_pending()
						return true
				return false
			if _combat.active_hero().is_empty():
				return false
			var kids: Array = _bar_kids()
			var skill_bar: bool = not kids.is_empty() and kids.all(func(c): return c is SkillButtonScript)
			if key.keycode in [KEY_0, KEY_KP_0] and skill_bar:
				digit = 0
			elif digit == 0:
				digit = -1
			if digit >= 0:
				if skill_bar:
					for b in kids:
						if b.hotkey == str(digit):
							if not b.disabled:
								b.pressed.emit()
							return true
					return true
				var items: Array = kids.filter(func(c): return c is InventorySlotScript)
				if digit <= items.size() and not items[digit - 1].disabled:
					items[digit - 1].pressed.emit()
				return true
			if key.keycode == KEY_ESCAPE and not skill_bar:
				_on_hero_turn(_combat.active_hero())
				return true
			if skill_bar and key.keycode in [KEY_LEFT, KEY_RIGHT]:
				_cycle_target(-1 if key.keycode == KEY_LEFT else 1)
				return true
	if key.keycode == KEY_ESCAPE:
		_menu.open()
		return true
	return false


func _toggle_details() -> bool:
	var cards: Array = _bar_kids().filter(func(c): return "details" in c and c.details != null)
	for on in [cards.filter(func(c): return c.details.hovered), cards.filter(func(c): return c.has_focus())]:
		if not on.is_empty():
			on[0].details.toggle()
			return true
	return false


## 1–9 from the number row or the keypad; 0 for any other key.
static func _digit(key: InputEventKey) -> int:
	var k: int = key.keycode
	if k >= KEY_1 and k <= KEY_9:
		return k - KEY_1 + 1
	if k >= KEY_KP_1 and k <= KEY_KP_9:
		return k - KEY_KP_1 + 1
	return 0


## ← / → in a hero's turn: the next enemy a single-target attack can reach becomes the target.
func _cycle_target(step: int) -> void:
	var open: Array = _combat.targetable_enemies()
	var units: Array = _enemy_units.filter(func(u): return is_instance_valid(u) and not u.is_dead() and open.has(u.data))
	if units.is_empty():
		return
	units.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var at: int = -1
	var tgt: Dictionary = _combat.current_target()
	for i in units.size():
		if is_same(units[i].data, tgt):
			at = i
	var nxt = units[posmod(at + step, units.size())] if at >= 0 else units[units.size() - 1]
	_select_enemy(nxt.data)
	_narration.text = tr("Objetivo: %s") % str(nxt.data.get("name", "?"))


## Puts the target cursor on the pickable `options` (P7-10): on the chosen enemy, else the one
## nearest the middle; on the acting hero for an ally pick, else the first.
func _start_cursor(options: Array, side: String) -> void:
	_cursor_units = options.duplicate()
	_cursor_units.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	var start = null
	for u in _cursor_units:
		if (side == "enemy" and is_same(u.data, _combat.current_target())) or (side == "ally" and is_same(u.data, _combat.active_hero())):
			start = u
	if start == null and not _cursor_units.is_empty():
		# Enemies stand on the left with position 1 nearest the middle (the rightmost one).
		start = _cursor_units[_cursor_units.size() - 1] if side == "enemy" else _cursor_units[0]
	_set_cursor(start)


func _move_cursor(step: int) -> void:
	if _cursor_units.is_empty():
		return
	var at: int = _cursor_units.find(_cursor)
	_set_cursor(_cursor_units[posmod(at + step, _cursor_units.size())] if at >= 0 else _cursor_units[0])


func _set_cursor(u) -> void:
	if _cursor != null and is_instance_valid(_cursor):
		_cursor.set_key_cursor(false)
	_cursor = u
	if u != null and is_instance_valid(u):
		u.set_key_cursor(true)
		_narration.text = Gamepad.say(tr("Elegido: %s (Enter para confirmar)"), tr("Elegido: %s")) % str(u.data.get("name", "?"))


func _end_cursor() -> void:
	_set_cursor(null)
	_cursor_units = []


# --- Stage ------------------------------------------------------------------------

## P9-70: the combat effects are drawn over both rows and under the text and the cards.
func _build_effects() -> void:
	_combat.fx = CombatFxScript.new()
	_combat.fx.name = "CombatFx"
	$Stage.add_child(_combat.fx)
	$Stage.move_child(_combat.fx, _enemy_row.get_index() + 1)
	# P9-72: candlelight, mist and weather.
	_atmosphere = AtmosphereScript.new()
	add_child(_atmosphere)
	_atmosphere.setup(self, _bg, $Darken, $Stage, _enemy_row, func(): return _hero_units + _enemy_units,
		func(): return $Stage.size.y)
	_atmosphere.set_region(str(GameState.mission_region_data.get("region_id", "")))
	# P9-71: the camera on crits, Al Borde and phase changes.
	_combat.camera = CombatCameraScript.new()
	add_child(_combat.camera)
	_combat.camera.setup(self, [_bg] + _atmosphere.scenery(), func(): return _hero_units + _enemy_units,
		func(): return Rect2(0, 0, size.x, $Stage.size.y))


func _build_party() -> void:
	# Party order = ranks 1..4. The party stands on the RIGHT half facing left (owner 2026-11-08:
	# attack sprites face left so the weapon is in the right arm); rank 1 nearest the middle = first child.
	for h in GameState.party:
		var u = BattleUnitScript.new()
		u.setup(h, true, GameState.portrait_path(h))
		u.clicked.connect(_on_unit_clicked)
		u.equipment_dropped.connect(_on_equipment_changed)
		_hero_units.append(u)
	for u in _hero_units:
		_hero_row.add_child(u)
	_fit_stage.call_deferred()


## Squad order = ranks 1..4. Enemies stand on the LEFT half; rank 1 nearest the middle (last child of EnemyRow).
func _spawn_enemies(squad: Array) -> void:
	_clear_enemies()
	for enemy in squad:
		var u = BattleUnitScript.new()
		u.setup(enemy, false, "res://assets/enemies/%s.png" % str(enemy.get("id", "")))
		u.clicked.connect(_on_unit_clicked)
		_enemy_units.append(u)
	for u in _enemy_units:
		_enemy_row.add_child(u)
	CombatControllerScript.layout_enemy_row(_enemy_units)


## Combat's enemy_spawner (P2-04): the stage unit for an enemy that joins mid-fight. The
## controller appends it to the shared unit array and lines up the row.
func _spawn_enemy_unit(enemy: Dictionary):
	var u = BattleUnitScript.new()
	u.setup(enemy, false, "res://assets/enemies/%s.png" % str(enemy.get("id", "")))
	u.clicked.connect(_on_unit_clicked)
	_enemy_row.add_child(u)
	return u


func _clear_enemies() -> void:
	for u in _enemy_units:
		u.queue_free()
	_enemy_units.clear()


func _on_unit_clicked(unit) -> void:
	# Defeated enemies can't be selected or inspected.
	if not unit.is_hero and unit.is_dead():
		return
	if not _pending.is_empty():
		var side: String = "ally" if unit.is_hero else "enemy"
		if side == str(_pending["side"]) and _living_units(unit.is_hero).has(unit):
			_execute_pending(unit.data)
		return
	if unit.is_hero:
		_view_hero(unit.data)
		_show_hero_info(unit.data)
	else:
		_show_enemy_info(unit.data)
		_select_enemy(unit.data)


## In a fight, clicking an enemy makes it the target: attacks skip the target prompt.
func _select_enemy(e: Dictionary) -> void:
	if _mode != Mode.COMBAT or e.get("dead", false) or not _combat.targetable_enemies().has(e):
		return
	_selected_enemy = e
	_combat.set_target(e)
	if _pending.is_empty() and not _combat.active_hero().is_empty() and _bar_kids().all(func(c): return c is SkillButtonScript):
		_account_button(e)


## The region's own background (P6-01: `background` / `combat_background` in its file), else `fallback`.
func _region_bg(key: String, fallback: String) -> String:
	var p: String = str(GameState.mission_region_data.get(key, ""))
	return p if p != "" and ResourceLoader.exists(p) else fallback


func _set_background(path: String) -> void:
	if ResourceLoader.exists(path):
		_bg.texture = load(path) as Texture2D


## The Luz bar burns warm gold when bright and dims to a dull ember as the light fails
## (Godot's default bar is a flat grey that reads as empty).
func _style_light_bar(lux: int) -> void:
	var fill := _light_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill == null or not _light_bar.has_theme_stylebox_override("fill"):
		fill = StyleBoxFlat.new()
		fill.set_corner_radius_all(3)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.08, 0.06, 0.05, 0.85)
		bg.border_color = Color(0.45, 0.36, 0.22)
		bg.set_border_width_all(1)
		bg.set_corner_radius_all(3)
		_light_bar.add_theme_stylebox_override("background", bg)
		_light_bar.add_theme_stylebox_override("fill", fill)
	fill.bg_color = Color(0.45, 0.12, 0.06).lerp(Color(0.98, 0.78, 0.35), clampf(lux / 100.0, 0.0, 1.0))


func _refresh_all() -> void:
	for u in _hero_units:
		u.refresh()
	for u in _enemy_units:
		u.refresh()
	_light_bar.value = GameState.mission_light
	var lux: int = GameState.mission_light
	_style_light_bar(lux)
	_atmosphere.set_luz(lux)
	_atmosphere.set_fight(_mode == Mode.COMBAT)
	_light_label.text = tr("Luz %d · %s") % [lux, LightSystemScript.tier_name(lux)]
	var light_tip: String = tr("Luz %d · %s
%s") % [lux, LightSystemScript.tier_name(lux), LightSystemScript.effects_text(lux)]
	_light_label.tooltip_text = light_tip
	# Labels ignore the mouse by default; the Luz tooltip needs hover.
	_light_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_light_bar.tooltip_text = light_tip
	_state_hints()
	_barks.watch(_mode == Mode.COMBAT)
	_view_hero(_viewed_hero)
	_refresh_inventory()
	_map_view.refresh()
	_mission.refresh()
	if _enemy_info.visible:
		if _inspected_is_hero:
			_show_hero_info(_inspected)
		else:
			_show_enemy_info(_inspected)


## P7-02: hints for what the party's state shows: Luz fell below the starting tier, a hero
## Al Borde or quebrado (a trap or a curio; in a fight the controller fires them as they happen).
func _state_hints() -> void:
	if int(LightSystemScript.tier(GameState.mission_light).get("min", 0)) < _start_light_min:
		HintCardScript.fire(self, "light_drop")
	for h in GameState.party:
		if h is Dictionary and not bool(h.get("dead", false)):
			if bool(h.get("al_borde", false)):
				HintCardScript.fire(self, "al_borde")
			if str(h.get("affliction_id", "")) != "":
				HintCardScript.fire(self, "quebranto")


## P9-60: the Bestiario at the enemy being looked at, else at the current target.
func _open_bestiary() -> void:
	var e: Dictionary = _inspected if _enemy_info.visible and not _inspected_is_hero else _selected_enemy
	ArchiveCardScript.open(self, "bestiario", str(e.get("id", "")) if _mode == Mode.COMBAT else "")


# --- Enemy info (click an enemy): health %, or everything with the Lentes del abuelo --

func _hide_enemy_info() -> void:
	_enemy_info.visible = false
	_inspected = {}


## The info panel opens on the side away from the clicked unit (party right, enemies left).
func _place_info_panel(on_left: bool) -> void:
	_enemy_info.offset_top = 36.0
	_enemy_info.offset_bottom = minf(462.0, $Stage.size.y - 4.0)  # inside the stage at every text size
	_enemy_info.anchor_left = 0.0 if on_left else 1.0
	_enemy_info.anchor_right = 0.0 if on_left else 1.0
	_enemy_info.offset_left = 12.0 if on_left else -342.0
	_enemy_info.offset_right = 342.0 if on_left else -12.0
	_enemy_info.grow_horizontal = Control.GROW_DIRECTION_END if on_left else Control.GROW_DIRECTION_BEGIN


func _show_enemy_info(e: Dictionary) -> void:
	if e.is_empty():
		_hide_enemy_info()
		return
	_inspected = e
	_inspected_is_hero = false
	_enemy_info.visible = true
	_place_info_panel(false)
	var hp: int = int(e.get("hp", 0))
	var hp_max: int = maxi(int(e.get("hp_max", 1)), 1)
	var pct: int = int(round(100.0 * hp / hp_max))
	_btn_bestiary.visible = true
	_enemy_info_name.text = str(e.get("name", "?"))
	_set_info_portrait("res://assets/enemies/%s.png" % str(e.get("id", "")))
	_enemy_info_health.max_value = 100
	_enemy_info_health.value = pct
	var lines: PackedStringArray = PackedStringArray()
	# P6-03: family, size and mirror images are visible without the Lentes.
	var kind: PackedStringArray = PackedStringArray()
	if GameState.family_name(str(e.get("family", ""))) != "":
		kind.append(GameState.family_name(str(e["family"])))
	if int(e.get("size", 1)) == 2:
		kind.append(tr("grande: ocupa dos posiciones"))
	if bool(e.get("illusion", false)):
		kind.append(tr("reflejo: si lo golpean, asusta"))
	if str(e.get("tier_label", "")) != "":
		kind.append(tr("variante %s") % e["tier_label"])
	# P6-40: mutations from bosses beaten elsewhere (regions already cleared).
	for mname in e.get("mutations", []):
		kind.append(tr("mutación: %s") % mname)
	if not kind.is_empty():
		lines.append("[color=#c9b98f]%s[/color]" % " · ".join(kind))
	# P9-21: what it announced, with the ways out.
	var intent: PackedStringArray = TelegraphScript.lines(e)
	if not intent.is_empty():
		lines.append("[color=#ffb050][b]! %s[/b][/color]\n%s" % [TelegraphScript.title(e["_prepared"]), "\n".join(intent)])
	# P10: its account, and what it wants.
	if AccountsScript.has_account(e):
		lines.append("[color=#d8c0ea][b]%s[/b][/color]\n%s" % [AccountsScript.title(e, GameState.party), "\n".join(AccountsScript.lines(e, GameState.party, GameState.account_known(e)))])
	if bool(e.get("dead", false)):
		lines.append(tr("Derrotado."))
	elif not GameState.party_can_scout():
		lines.append(tr("Salud: [b]%d%%[/b]") % pct)
		lines.append(tr("[color=#999999]Con los Lentes del abuelo verías su vida exacta, sus ataques y sus debilidades.[/color]"))
	else:
		lines.append(tr("PV [b]%d/%d[/b] (%d%%) · Vel %d · Esq %d · Prec %d") % [
			hp, hp_max, pct, int(e.get("speed", 0)), int(e.get("dodge", 0)), int(e.get("accuracy", 0))])
		lines.append(tr("[color=#e8d7a8]Ataques[/color]"))
		for sk in e.get("skills", []):
			lines.append("• [b]%s[/b] — %s" % [sk.get("name", "?"), _enemy_skill_summary(sk)])
		lines.append(tr("[color=#e8d7a8]Afinidades[/color]"))
		lines.append(_affinity_summary(e.get("elements", {})))
	if not bool(e.get("dead", false)):
		lines.append(_effects_bbcode(e))
		if GameState.party_can_scout():
			lines.append(_resist_bbcode(e, false))
		else:
			lines.append(tr("[color=#e8d7a8]Resistencias[/color]\n[color=#999999]Con los Lentes del abuelo verías sus resistencias.[/color]"))
	_enemy_info_body.text = "\n".join(lines)


## Hero view in the same panel: health, stats, active effects and resistances.
func _show_hero_info(h: Dictionary) -> void:
	if h.is_empty():
		_hide_enemy_info()
		return
	_inspected = h
	_inspected_is_hero = true
	_enemy_info.visible = true
	_place_info_panel(true)
	var hp: int = int(h.get("hp", 0))
	var hp_max: int = maxi(int(h.get("hp_max", 1)), 1)
	_btn_bestiary.visible = false
	_enemy_info_name.text = "%s — %s" % [h.get("name", "?"), h.get("class_name", "")]
	_set_info_portrait(GameState.portrait_path(h))
	_enemy_info_health.max_value = 100
	_enemy_info_health.value = int(round(100.0 * hp / hp_max))
	var lines: PackedStringArray = PackedStringArray()
	lines.append(tr("PV [b]%d/%d[/b] · Estrés [b]%d[/b]/200") % [hp, hp_max, int(h.get("stress", 0))])
	lines.append(_resolve_line(h))
	var se = StatusEffectsScript
	lines.append(tr("Prec %d · Esq %d · Vel %d · Crít %d%% · Prot %d%%") % [
		int(h.get("accuracy", 0)) + se.stat(h, "accuracy"), int(h.get("dodge", 0)) + se.stat(h, "dodge"),
		int(h.get("speed", 0)) + se.stat(h, "speed"), int(h.get("crit", 0)) + se.stat(h, "crit"),
		clampi(int(h.get("prot", 0)) + se.stat(h, "prot"), 0, 80)])
	if bool(h.get("dead", false)):
		lines.append(tr("Caído."))
	else:
		if bool(h.get("al_borde", false)):
			# Doc 01 §2.4: the odds of surviving the next hit (drop with each roll and high stress).
			lines.append(tr("[color=#dd8844]Al Borde: sobrevive al próximo golpe con [b]%d%%[/b].[/color]") % int(round(CombatResolver.death_save_chance(h) * 100)))
		lines.append(_effects_bbcode(h))
		# P9-11c: bonds with the others of this party.
		for b in BondsScript.of(GameState.bonds, h, GameState.party):
			var good: bool = str(b["kind"]) == BondsScript.COMPADRES
			lines.append("[color=#%s]%s %s[/color] (%s)" % ["88bb88" if good else "dd8844", CardScript.tone_mark(good),
				BondsScript.title(str(b["kind"]), h, b["hero"]), BondsScript.effect_text(str(b["kind"]))])
		lines.append(_resist_bbcode(h, true))
	_enemy_info_body.text = "\n".join(lines)


func _set_info_portrait(path: String) -> void:
	_enemy_info_portrait.texture = GameState.load_texture(path)
	CardScript.small_picture(_enemy_info_portrait)
	_enemy_info_portrait.visible = _enemy_info_portrait.texture != null
	_enemy_info_portrait.tooltip_text = _enemy_info_name.text


## P7-04 (readability at every text size): the stats wrap instead of widening the bottom
## panel past the screen, and the stage ends where the bottom panel starts, so a taller
## panel (large text) never covers the fighters' names. The info and event cards cover the
## stage on purpose (tools/ui_audit_lib.gd "audit_overlay").
func _fit_layout() -> void:
	_hero_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$BottomPanel/Row.add_theme_constant_override("separation", 10)
	_enemy_info.set_meta("audit_overlay", true)
	_event_panel.set_meta("audit_overlay", true)
	$Stage/EnemyInfo/VBox/Head/Close.tooltip_text = tr("Cerrar\nCierra esta ficha.")
	$BottomPanel.resized.connect(_fit_stage)
	_narration.resized.connect(_fit_stage)
	_fit_stage()


## The stage ends at the bottom panel; the fighters stand above the narration line and the
## heroes' sprites shrink a little when that leaves them less room (large text).
func _fit_stage() -> void:
	var panel_h: float = $BottomPanel.size.y
	$Stage.offset_bottom = -panel_h
	var gap: float = maxf(30.0, _narration.get_combined_minimum_size().y + 6.0)
	_hero_row.offset_bottom = -gap
	_enemy_row.offset_bottom = -gap
	var room: float = get_viewport_rect().size.y - panel_h - _hero_row.offset_top - gap
	for u in _hero_units:
		if is_instance_valid(u):
			u.fit_height(room)


## Icon for a status id as bbcode: the art if it exists, else a coloured letter badge.
func _status_icon_bb(id: String) -> String:
	var file: String = {"cuidando": "guardia"}.get(id, id)
	var path := "res://assets/status/%s.png" % file
	if ResourceLoader.exists(path):
		return "[img=18x18]%s[/img]" % path
	var d: Dictionary = StatusEffectsScript.def(id)
	var bg: Color = Color.html(str(d.get("color", "#777777")))
	# P7-10: black or white letter, whichever reads on the badge.
	return "[bgcolor=%s][color=#%s] %s [/color][/bgcolor]" % [str(d.get("color", "#777777")), ContrastScript.ink(bg).to_html(false), str(d.get("letter", "?"))]


## "Resolución 2 · Baquiano (9/14 XP)".
func _resolve_line(h: Dictionary) -> String:
	var lvl: int = int(h.get("resolve_level", 0))
	var pr: Dictionary = ResolveSystemScript.progress(h)
	var xp: String = tr("máximo") if lvl >= ResolveSystemScript.MAX_LEVEL else tr("%d/%d XP") % [int(pr["current"]), int(pr["needed"])]
	return tr("Resolución [b]%d[/b] · %s (%s)") % [lvl, ResolveSystemScript.level_name(lvl), xp]


## Active buffs/debuffs: one line each with icon, name, turns/stacks and what it does.
func _effects_bbcode(u: Dictionary) -> String:
	var out: PackedStringArray = PackedStringArray([tr("[color=#e8d7a8]Efectos[/color]")])
	var list: Array = StatusEffectsScript.entries(u)
	var camp: Array = u.get("camp_buffs", [])
	if list.is_empty() and camp.is_empty():
		out.append(tr("[color=#999999]Ninguno.[/color]"))
	for b in camp:
		var n: int = int(b.get("fights", 0))
		var when: String = tr("toda la expedición") if n >= 99 else tr_n("%d pelea", "%d peleas", n) % n
		var bad: bool = CampingSystemScript.is_debuff(b.get("mods", {}))
		# P7-10: ▲ / ▼ say blessing or curse without the colour.
		out.append("[color=#%s][b]%s %s[/b][/color] [color=#bbbbbb](%s, %s)[/color] [%s]" % [
			"e07a6a" if bad else "ffd27a", CardScript.tone_mark(not bad), str(b.get("name", "?")), str(b.get("from", "fogata")), when,
			CampingSystemScript.mods_text(b.get("mods", {}))])
	for e in list:
		var id: String = str(e["id"])
		var d: Dictionary = StatusEffectsScript.def(id)
		var extra: PackedStringArray = PackedStringArray()
		match id:
			"sangrado", "veneno":
				extra.append(tr("%d PV/turno") % int(e["value"]))
			"sobado":
				extra.append(tr("+%d PV/turno") % int(e["value"]))
			"susto":
				extra.append(tr("+%d estrés/turno") % int(e["value"]))
			"santiguado":
				extra.append(tr_n("%d golpe", "%d golpes", int(e["value"])) % int(e["value"]))
		if int(e["stacks"]) > 1:
			extra.append("×%d" % int(e["stacks"]))
		if int(e["turns"]) > 0 and int(e["turns"]) < 90:
			extra.append(tr_n("%d turno", "%d turnos", int(e["turns"])) % int(e["turns"]))
		var mods: String = _mods_text(u, id)
		var col: String = "#ff8a7a" if StatusEffectsScript.is_negative(id) else "#9fd4ff"
		# Hover the name for the full description; the pad can't hover, so it gets it written out.
		if Gamepad.active:
			mods += "\n    [color=#bbbbbb]%s[/color]" % str(d.get("description", ""))
		out.append("%s [hint=%s][color=%s][b]%s %s[/b][/color][/hint]%s %s" % [
			_status_icon_bb(id), str(d.get("description", "")).replace("]", ")"), col,
			CardScript.tone_mark(not StatusEffectsScript.is_negative(id)), str(d.get("name", id)),
			(" [color=#bbbbbb](" + ", ".join(extra) + ")[/color]") if not extra.is_empty() else "", mods])
	return "\n".join(out)


## Stat changes of a salado/chiva effect, e.g. "[Prec -5, Daño -15%]".
func _mods_text(u: Dictionary, id: String) -> String:
	if not id in ["salado", "chiva"]:
		return ""
	var tot: Dictionary = {}
	for s in u["statuses"][id]["stacks"]:
		for k in s.get("mods", {}):
			tot[k] = int(tot.get(k, 0)) + int(s["mods"][k])
	var names := {"accuracy": tr("Prec"), "dodge": tr("Esq"), "speed": tr("Vel"), "crit": tr("Crít"), "prot": tr("Prot"), "dmg_pct": tr("Daño"), "stress_pct": tr("Estrés")}
	var parts: PackedStringArray = PackedStringArray()
	for k in tot:
		var pct: String = "%" if k in ["dmg_pct", "stress_pct", "prot", "crit"] else ""
		parts.append("%s %+d%s" % [names.get(k, k), int(tot[k]), pct])
	return "[" + ", ".join(parts) + "] " if not parts.is_empty() else ""


## Resistances as a two-column % table (Darkest Dungeon style).
func _resist_bbcode(u: Dictionary, hero: bool) -> String:
	var cats: Array = StatusEffectsScript.resist_categories().filter(func(c): return hero or not bool(c.get("heroes_only", false)))
	var t: String = tr("[color=#e8d7a8]Resistencias[/color]\n[table=6]")
	for c in cats:
		var v: int = StatusEffectsScript.resist_value(u, str(c["id"]))
		var col: String = "#ffffff" if v < 100 else "#88aaff"
		t += "[cell]%s[/cell][cell] %s [/cell][cell][color=%s]%s[/color]   [/cell]" % [
			_status_icon_bb(str(c.get("icon", c["id"]))), str(c["name"]), col, (tr("Inmune") if v >= 100 else "%d%%" % v)]
	if cats.size() % 2 == 1:
		t += "[cell][/cell][cell][/cell][cell][/cell]"
	return t + "[/table]"


func _enemy_skill_summary(sk: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var kind: String = tr("mágico") if str(sk.get("type", "")) == "magical" else tr("físico")
	var el: String = str(sk.get("element", ""))
	if el != "":
		kind += tr(" de %s") % I18n.t(str(GameState.ELEMENT_NAMES.get(el, el)))
	parts.append(kind)
	var dmg: Array = sk.get("damage", [0, 0])
	if int(dmg[1]) > 0:
		parts.append(tr("%d–%d daño") % [int(dmg[0]), int(dmg[1])])
	if str(sk.get("target", "")) == "party":
		parts.append(tr("a toda la cuadrilla"))
	if int(sk.get("stress", 0)) > 0:
		parts.append(tr("+%d estrés") % int(sk["stress"]))
	for ap in _applies_of(sk.get("applies", null)):
		var c: int = int(round(float(ap.get("chance", 1.0)) * 100))
		parts.append(("%d%% " % c if c < 100 else "") + StatusEffectsScript.display_name(str(ap.get("status", ""))).to_lower())
	for ap in _applies_of(sk.get("self_applies", null)):
		parts.append(tr("se vuelve %s") % [StatusEffectsScript.display_name(str(ap.get("status", ""))).to_lower()])
	if int(sk.get("vs_marked_pct", 0)) > 0:
		parts.append(tr("+%d%% a fichados") % int(sk["vs_marked_pct"]))
	if bool(sk.get("ignores_guard", false)):
		parts.append(tr("ignora la guardia"))
	# Reach (P1-03a) and forced moves (P1-03b).
	if str(sk.get("target", "single")) != "party":
		parts.append(tr("alcanza %s") % FormationScript.ranks_text(FormationScript.target_ranks(sk)))
	var mt: int = int(sk.get("move_target", 0))
	if mt != 0:
		parts.append(tr("jala %d adelante") % -mt if mt < 0 else tr("empuja %d atrás") % mt)
	if bool(sk.get("shuffle_target", false)):
		parts.append(tr("revuelve la posición"))
	if int(sk.get("light", 0)) != 0:
		parts.append(tr("luz %+d") % int(sk["light"]))
	if int(sk.get("steal_colones", 0)) > 0:
		parts.append(tr("roba colones"))
	if bool(sk.get("basic", false)):
		parts.append(tr("ataque básico"))
	return ", ".join(parts)


func _applies_of(v) -> Array:
	if v is Dictionary:
		return [v]
	return v if v is Array else []


func _affinity_summary(els) -> String:
	var weak: PackedStringArray = PackedStringArray()
	var res: PackedStringArray = PackedStringArray()
	var imm: PackedStringArray = PackedStringArray()
	if els is Dictionary:
		for k in els:
			var n: String = str(I18n.t(str(GameState.ELEMENT_NAMES.get(str(k), k))))
			var m: float = float(els[k])
			if m == 0.0:
				imm.append(n)
			elif m > 1.0:
				weak.append("%s ×%s" % [n, str(m)])
			elif m < 1.0:
				res.append("%s ×%s" % [n, str(m)])
	var out: PackedStringArray = PackedStringArray()
	if not weak.is_empty():
		out.append(tr("[color=#ffcc55]Débil:[/color] %s") % [", ".join(weak)])
	if not res.is_empty():
		out.append(tr("[color=#aaaaaa]Resiste:[/color] %s") % [", ".join(res)])
	if not imm.is_empty():
		out.append(tr("[color=#88aaff]Inmune:[/color] %s") % [", ".join(imm)])
	return "\n".join(out) if not out.is_empty() else tr("Ninguna")


# --- Hero card --------------------------------------------------------------------

func _build_equip_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	for slot in GameState.EQUIP_SLOTS:
		var es = EquipSlotScript.new()
		es.setup(slot)
		es.changed.connect(_on_equipment_changed)
		row.add_child(es)
		_equip_slots.append(es)
	$BottomPanel/Row/HeroInfo.add_child(row)


## Between fights the player can fix the formation (fights, Moverse and enemy shoves leave it
## changed). In combat the card hides these: "Moverse" on the action bar does it there.
func _build_formation_row() -> void:
	_formation_row = HBoxContainer.new()
	_formation_row.add_theme_constant_override("separation", 4)
	for spec in [[-1, tr("← Adelante"), tr("Pasar una posición hacia adelante (más cerca de los enemigos).")],
			[1, tr("Atrás →"), tr("Pasar una posición hacia atrás.")]]:
		var b := Button.new()
		b.text = spec[1]
		b.tooltip_text = spec[2]
		CardScript.set_font_size(b, 12)
		var delta: int = spec[0]
		b.pressed.connect(func(): _reorder_party(_viewed_hero, delta))
		_formation_row.add_child(b)
	$BottomPanel/Row/HeroInfo.add_child(_formation_row)


## Moves a hero one position in the formation outside combat (data, units and stage row).
func _reorder_party(hero: Dictionary, delta: int) -> void:
	if _mode == Mode.COMBAT or hero.is_empty() or hero.get("dead", false):
		return
	var before: int = FormationScript.position_of(hero, GameState.party)
	var order: Array = FormationScript.move_by(GameState.party, hero, delta)
	var units: Array = []
	for h in order:
		for u in _hero_units:
			if is_same(u.data, h):
				units.append(u)
	if units.size() != order.size():
		return
	for k in order.size():
		GameState.party[k] = order[k]
		_hero_units[k] = units[k]
		_hero_row.move_child(units[k], k)
	var after: int = FormationScript.position_of(hero, GameState.party)
	if after != before:
		_log_line(tr("%s pasa a la posición %d.") % [hero.get("name", "?"), after], "88aacc")
		_run.touch()
	_refresh_all()


func _on_equipment_changed(message: String) -> void:
	if message != "":
		_log_line(message, "aaaaaa")
	var hero: Dictionary = GameState.equip_turn_hero
	if _mode == Mode.COMBAT and not hero.is_empty() and _equipment_of(hero) != _turn_equipment:
		# The swap already happened; it costs the hero's turn.
		GameState.equip_turn_hero = {}
		_lock_skills()
		_refresh_all()
		_combat.spend_turn_on_equipment()
		return
	_run.touch()
	_refresh_all()


func _equipment_of(hero: Dictionary) -> Dictionary:
	var eq = hero.get("equipment", {})
	return (eq as Dictionary).duplicate() if eq is Dictionary else {}


func _first_living_hero() -> Dictionary:
	for h in GameState.party:
		if h is Dictionary and not h.get("dead", false):
			return h
	return GameState.party[0] if not GameState.party.is_empty() else {}


func _view_hero(hero: Dictionary) -> void:
	_viewed_hero = hero
	for k in _hero_units.size():
		var u = _hero_units[k]
		if _mode != Mode.COMBAT:
			u.set_active(is_same(u.data, hero))
	if _formation_row != null:
		var pos: int = FormationScript.position_of(hero, GameState.party) if not hero.is_empty() else 0
		var n: int = FormationScript.living(GameState.party).size()
		_formation_row.visible = _mode != Mode.COMBAT and pos > 0
		if _formation_row.get_child_count() == 2:
			_formation_row.get_child(0).disabled = pos <= 1
			_formation_row.get_child(1).disabled = pos >= n
	if hero.is_empty():
		return
	var p: String = GameState.portrait_path(hero)
	_hero_portrait.texture = GameState.load_texture(p)
	CardScript.small_picture(_hero_portrait)  # P7-10: a 512 px portrait at 69 px, no shimmer
	_hero_name.text = "%s\n%s" % [hero.get("name", "?"), hero.get("class_name", "")]
	var lines: PackedStringArray = PackedStringArray()
	# P7-10: a stat and its number never split across lines ("Resolución" used to land on a line
	# of its own and its number on the next); a line that is too long wraps between stats.
	# PV on its own line: with stress and resolve it never fit the 200 px column.
	lines.append(stat_line([tr("PV %d/%d") % [int(hero.get("hp", 0)), int(hero.get("hp_max", 0))]]))
	lines.append(stat_line([tr("Estrés %d") % int(hero.get("stress", 0)), tr("Resolución %d") % int(hero.get("resolve_level", 0))]))
	lines.append(stat_line([tr("Prec %d") % int(hero.get("accuracy", 0)), tr("Crít %d%%") % int(hero.get("crit", 0)),
		tr("Esq %d") % int(hero.get("dodge", 0))]))
	lines.append(stat_line([tr("Vel %d") % int(hero.get("speed", 0)), tr("Prot %d%%") % int(hero.get("prot", 0)),
		tr("Daño %+d") % int(hero.get("dmg_bonus", 0))]))
	# Battlefield position (P1-03a) and the class's preferred ones.
	var pos: int = FormationScript.position_of(hero, GameState.party)
	if pos > 0:
		var ideal: Array = GameState.get_hero_template(str(hero.get("hero_id", ""))).get("ranks", [])
		lines.append(tr("Posición %d%s") % [pos, tr(" (ideal %s)") % FormationScript.ranks_text(ideal) if not ideal.is_empty() else ""])
	if str(hero.get("element", "")) != "":
		lines.append(tr("Arma de %s") % I18n.t(str(GameState.ELEMENT_NAMES.get(str(hero["element"]), hero["element"]))))
	if bool(hero.get("dead", false)):
		lines.append(tr("Caído"))
	elif bool(hero.get("al_borde", false)):
		lines.append(tr("Al Borde"))
	var aff: String = str(hero.get("affliction_id", ""))
	if aff != "":
		lines.append(tr("Quebranto: %s") % StressSystemScript.affliction_name(aff))
	var vir: String = str(hero.get("virtud_id", ""))
	if vir != "":
		lines.append(tr("Virtud: %s") % StressSystemScript.virtud_name(vir))
	_hero_stats.text = "\n".join(lines)
	for es in _equip_slots:
		es.show_hero(hero)


## Stats joined by " · ", each glued to its number with no-break spaces (P7-10), so a narrow
## panel wraps between two stats, never inside one (the dot goes down with the next stat).
static func stat_line(stats: Array) -> String:
	return " ·\u00a0".join(PackedStringArray(stats.map(func(t): return str(t).replace(" ", "\u00a0"))))


# --- Side panel: map / inventory ----------------------------------------------------

func _show_page(inventory: bool) -> void:
	_map_view.visible = not inventory
	_inventory.visible = inventory
	_btn_map.set_pressed_no_signal(not inventory)
	_btn_inventory.set_pressed_no_signal(inventory)
	if inventory:
		_refresh_inventory()
	else:
		_map_view.refresh()


func _refresh_inventory() -> void:
	for c in _inventory.get_children():
		c.queue_free()
	for k in GameState.inventory_slots():
		var b = InventorySlotScript.new()
		if k < GameState.inventory.size():
			var slot: Dictionary = GameState.inventory[k]
			b.setup(str(slot["id"]), int(slot["qty"]))
			b.used.connect(_on_item_pressed)
			var sid: String = str(slot["id"])
			if _mode == Mode.COMBAT and not GameState.is_equipment(sid) and not ItemEffectsScript.is_usable(GameState.get_item(sid), true):
				b.modulate = Color(1, 1, 1, 0.35)
		else:
			b.setup("", 0)
		_inventory.add_child(b)
	for _k in GameState.mission_carry_slots():  # P9-10b: spaces the mission's load takes
		var load_cell = InventorySlotScript.new()
		load_cell.setup_load("res://assets/map_nodes/santo.png", tr("Santo de madera\nCada uno ocupa 2 espacios. Se entrega al volver a la hacienda."))
		_inventory.add_child(load_cell)


func _on_item_pressed(item_id: String) -> void:
	if GameState.is_equipment(item_id):
		# Click = equip on the selected hero (or drag it onto a slot / a hero). In a fight
		# only the hero whose turn it is can change gear, and it spends the turn.
		var target: Dictionary = _viewed_hero if not _viewed_hero.is_empty() else _first_living_hero()
		if _mode == Mode.COMBAT:
			if not _pending.is_empty():
				return
			target = GameState.equip_turn_hero
			if target.is_empty():
				_log_line(tr("Ahora no: espera el turno del héroe que se va a cambiar."), "888888")
				return
		_on_equipment_changed(GameState.equip(target, item_id))
		return
	match _mode:
		Mode.COMBAT:
			if _combat.active_hero().is_empty() or not _pending.is_empty():
				return
			var item: Dictionary = GameState.get_item(item_id)
			if not ItemEffectsScript.is_usable(item, true):
				_log_line(tr("%s no se usa en combate.") % item.get("name", item_id), "aaaaaa")
				return
			var t: String = str(item.get("target", "ally"))
			_begin_pending({"side": "enemy" if t == "enemy" else ("ally" if t == "ally" else ""), "item": item_id})
		Mode.EXPLORE:
			var target: Dictionary = _viewed_hero
			if target.is_empty() or target.get("dead", false):
				target = _first_living_hero()
			Sfx.play("item_use")
			for l in GameState.use_item_outside_combat(item_id, target):
				_log_line(l, "")
			_run.touch()
			_refresh_all()
		_:
			_log_line(tr("Ahora no."), "888888")


# --- Exploration ------------------------------------------------------------------

func _try_move(dir: Vector2i) -> void:
	if _mode != Mode.EXPLORE:
		return
	var nid: String = GameState.neighbor_in_direction(dir)
	if nid == "":
		return
	_on_room_clicked(nid)


func _on_room_clicked(node_id: String) -> void:
	if _mode != Mode.EXPLORE:
		return
	if not GameState.move_to_node(node_id):
		return
	Sfx.play("footstep")
	_run.mark("enter")
	_enter_room()


## The room the party stands in, with the map's actions and nothing pending.
func _show_room() -> void:
	_set_background(_region_bg("background", BG_EXPLORE))
	_close_event()
	_clear_skills()
	_actor_label.text = ""
	var nd: Dictionary = GameState.current_node()
	var nid: String = GameState.current_node_id
	_set_room_text(_room_title(nd.get("label", nid)))
	_mode = Mode.EXPLORE
	_refresh_all()
	_show_explore_actions()


func _enter_room() -> void:
	_show_room()
	if GameState.pending_scout_note != "":
		_log_line(GameState.pending_scout_note, "88aacc")
		GameState.pending_scout_note = ""
	# P6-02: a region hazard hit on the way in (poison flora, falling rocks, a false exit…).
	if not GameState.pending_hazards.is_empty():
		var hzs: Array = GameState.pending_hazards
		var lines: PackedStringArray = PackedStringArray()
		for hz in hzs:
			_log_line("%s: %s" % [hz["name"], hz["text"]], "cc7744")
			for l in hz["lines"]:
				_log_line(l, "cc7744")
				lines.append(l)
		Sfx.play("trap")
		var first: Dictionary = hzs[0]
		_show_result(str(first["name"]), str(first["text"]), lines, func():
			GameState.pending_hazards.clear()  # only once seen (P9-13)
			_refresh_all()
			if not _check_wipe():
				_run.mark("entered")
				_after_room_entry())
		return
	_after_room_entry()


## Hunger stop, then what the room holds.
func _after_room_entry() -> void:
	if GameState.hunger_due():
		_open_hunger()
		return
	_resolve_room()


## What the room holds, after any hunger stop.
func _resolve_room() -> void:
	var nd: Dictionary = GameState.current_node()
	var nid: String = GameState.current_node_id
	# The roaming mini-boss (P2-05) is waiting here, cleared room or not.
	if GameState.roaming_here():
		_narrate(GameState.roaming_text())
		GameState.build_roaming_context(nid)
		_start_combat_from_context(nid)
		return
	if GameState.is_node_cleared(nid):
		_narrate(tr("%s (despejado).") % nd.get("label", nid))
		if not _mission.caught():
			_mission.after_room()
		return
	Sfx.play("door")
	match str(nd.get("type", "")):
		"combat", "boss":
			_start_combat(nid)
		"trap":
			_open_trap()
		"curio":
			_open_curio()
		"camp":
			_open_camp()
		"mission":
			_mission.open_room()
		"safe":
			_narrate(tr("%s. Por ahora, silencio.") % nd.get("label", ""))
			GameState.mark_node_cleared(nid)
			_mission.after_room()
		_:
			_narrate("%s." % nd.get("label", ""))
			GameState.mark_node_cleared(nid)
			_mission.after_room()


func _show_explore_actions() -> void:
	_clear_skills()
	_help = func(): return Gamepad.say(tr("Explorando: flechas o clic en una sala vecina. Clic en un héroe para verlo."), "")
	refresh_help()
	if _mission.add_home_button(_skills):
		_add_snuff_button()
		return
	var flee := Button.new()
	flee.text = tr("Abandonar expedición")
	flee.tooltip_text = tr("Volver a la hacienda sin completar el objetivo. La cuadrilla se lleva los colones y artículos que ya encontró; no hay paga del objetivo ni experiencia de resolución.")
	if GameState.mission_leave_warning() != "":
		flee.tooltip_text += " " + GameState.mission_leave_warning()
	flee.pressed.connect(_on_flee_pressed)
	_skills.add_child(flee)
	_mission.add_guest_button(_skills)
	_add_snuff_button()


func _add_snuff_button() -> void:
	var snuff := Button.new()
	snuff.text = tr("Apagar la candela (-%d Luz)") % BalanceScript.int_of("light.snuff")
	snuff.tooltip_text = tr("Bajar la Luz a propósito: más botín, pero más peligro y más estrés.")
	snuff.disabled = GameState.mission_light <= 0
	snuff.pressed.connect(_on_snuff_pressed)
	_skills.add_child(snuff)


func _on_snuff_pressed() -> void:
	if _mode != Mode.EXPLORE:
		return
	var lost: int = GameState.snuff_light()
	if lost > 0:
		Sfx.play("light")
		_narrate(tr("Bajan la mecha de la candela (-%d Luz). Ahora: %s.") % [lost, LightSystemScript.tier_name(GameState.mission_light)])
		_run.touch()
	_refresh_all()
	_show_explore_actions()


func _on_flee_pressed() -> void:
	if _mode != Mode.EXPLORE:
		return
	for l in GameState.mission_abandoned():
		_log_line(l, "cc7744")
	_end_expedition("flee", tr("La cuadrilla vuelve a la hacienda sin terminar el trabajo. Se llevan lo que ya habían encontrado; la paga del objetivo y la experiencia se quedan en el sótano."))


# --- Travel hunger (P1-18) -------------------------------------------------------------

## DD hunger check: time to eat, one gallo pinto per living hero; then the room resolves.
func _open_hunger() -> void:
	HintCardScript.fire(self, "hunger")  # P7-02
	_barks.say("hunger")
	var need: int = CampingSystemScript.travel_meal_cost(GameState.party)
	var food: int = GameState.item_count("gallo_pinto")
	var hungry_text: String = tr("La cuadrilla tiene hambre. Comer cuesta %d gallo pinto (uno por héroe); llevan %d. Quien no come lo va a sentir.")
	if need > CampingSystemScript.living(GameState.party).size():  # P9-51: a cursed eater
		hungry_text = tr("La cuadrilla tiene hambre. Comer cuesta %d gallo pinto (hay quien come por varios); llevan %d. Quien no come lo va a sentir.")
	_open_event(tr("Hambre"), hungry_text % [need, food])
	if food >= need:
		_event_button(tr("Comer (%d gallo pinto)") % need, _hunger_meal.bind(need))
	elif food > 0:
		_event_button(tr("Repartir lo que hay (%d de %d gallo pinto)") % [food, need], _hunger_meal.bind(food))
	_event_button(tr("Aguantar el hambre"), _hunger_meal.bind(0))


func _hunger_meal(fed: int) -> void:
	if fed > 0:
		Sfx.play("eat")
	for l in GameState.travel_meal(fed):
		_log_line(l, "cc7744" if fed < CampingSystemScript.travel_meal_cost(GameState.party) else "ffd27a")
	_run.mark("entered")
	_close_event()
	_mode = Mode.EXPLORE
	_refresh_all()
	_resolve_room()


# --- Events (trap / curio / camp) -----------------------------------------------------

## `picture`: the art of a trap or a curio (P8-15), at the left of the text; the panel then grows
## toward the empty side of the stage. "" or a missing file: text only.
func _open_event(title: String, text: String, picture: String = "") -> void:
	_mode = Mode.EVENT
	_event_title.text = title
	_event_text.text = text
	# P9-30: a long text gets a wider panel (toward the empty side of the stage) and smaller letters.
	var long: bool = text.length() > LONG_EVENT_TEXT
	CardScript.set_font_size(_event_text, 14 if long else 16)
	_event_panel.offset_left = -400.0 if long else -260.0
	_event_panel.offset_right = 250.0 if long else 260.0
	_event_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_drop_event_picture()
	if picture != "" and ResourceLoader.exists(picture):
		var art: Control = CardScript.banner(picture, EVENT_PICTURE)
		art.name = "EventPicture"
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_event_row.add_child(art)
		_event_row.move_child(art, 0)
		_event_panel.offset_left = -620.0
		# The text column widens with the text size, so a long text doesn't outgrow the stage.
		_event_panel.offset_right = -190.0 + CardScript.scaled(360)
		_event_panel.grow_horizontal = Control.GROW_DIRECTION_END  # large text: never past the left edge
	for c in _event_actions.get_children():
		c.queue_free()
	_event_panel.visible = true


func _drop_event_picture() -> void:
	var old: Node = _event_row.get_node_or_null("EventPicture")
	if old != null:
		_event_row.remove_child(old)
		old.queue_free()


func _event_button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func():
		if b.disabled:
			return
		b.disabled = true
		cb.call()
	)
	_event_actions.add_child(b)
	if _event_actions.get_children().filter(func(c): return not c.is_queued_for_deletion()).size() == 1:
		_focus_first_choice.call_deferred()


## P7-10: the first choice that can be taken gets the keyboard focus (hidden until Tab is used), so Enter
## answers it and the arrows / Tab move between the choices. Deferred: a choice that asks for something
## the party doesn't carry is disabled right after it is added (P8-17).
func _focus_first_choice() -> void:
	for c in _event_actions.get_children():
		if c is Button and not c.disabled and not c.is_queued_for_deletion():
			c.grab_focus(true)
			return


func _close_event() -> void:
	_event_panel.visible = false
	for c in _event_actions.get_children():
		c.queue_free()


func _resolve_event(text: String, lines: PackedStringArray = PackedStringArray()) -> void:
	var title: String = _event_title.text
	GameState.mark_node_cleared(GameState.current_node_id)
	_close_event()
	_mode = Mode.EXPLORE
	_narrate(text)
	_refresh_all()
	if not _check_wipe():
		_run.show_result(title, text, lines, "after_room")


## Good (1), bad (-1) or neutral (0) for one result line: what the code that wrote it said
## (ResultTone, P7-05b). A buff or curse for N fights lists its mods in parentheses ("Maldición
## del altar (-5 precisión, +10 % estrés recibido) por 3 peleas."): judged by those mods, each
## read like a card bullet (is_bad_line), not by the "+" signs in it.
static func _result_tone(line: String) -> int:
	if ResultTone.has(line):
		return ResultTone.of(line)
	var mods_re := RegEx.create_from_string("\\(([^()]*[+-]\\d[^()]*)\\)")
	var mm := mods_re.search(line)
	if mm != null:
		var bad: int = 0
		var parts: PackedStringArray = mm.get_string(1).split(",")
		for p in parts:
			if CardScript.is_bad_line(p):
				bad += 1
		if bad == parts.size():
			return -1
		return 1 if bad == 0 else 0
	return 0


## The result of an event as a card dialog: what happened, then each effect (bad ones in
## red). Exploring waits until it is closed; `then` runs after (an ambush starts its fight).
func _show_result(title: String, text: String, lines: PackedStringArray, then: Callable = Callable()) -> void:
	_card_dialog(title if title != "" else tr("Resultado"), func(col: VBoxContainer):
		col.add_child(CardScript.label(text, 15, CardScript.TEXT, true, 460.0))
		if not lines.is_empty():
			col.add_child(CardScript.rule())
			col.add_child(CardScript.section(tr("Resultado")))
			for l in lines:
				col.add_child(_tone_label(l))
	, then)


## One result line, green ▲ / red ▼ / neutral by what it means (_result_tone).
func _tone_label(l: String) -> Label:
	var tone: int = _result_tone(l)
	return CardScript.label(("▲ " if tone > 0 else ("▼ " if tone < 0 else "• ")) + l.strip_edges(), 14,
		CardScript.GOOD if tone > 0 else (CardScript.BAD if tone < 0 else CardScript.TEXT), true, 460.0)


## A card dialog in the game's style (title, `fill` builds the column). Exploring waits until
## it is closed; `then` runs after. Off in headless -s runs (results_modal).
func _card_dialog(title: String, fill: Callable, then: Callable = Callable()) -> void:
	if not results_modal:
		if then.is_valid():
			then.call()
		return
	var dlg := AcceptDialog.new()
	dlg.title = title
	dlg.ok_button_text = tr("Continuar")
	dlg.exclusive = true
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(460, 0)
	col.add_theme_constant_override("separation", 8)
	dlg.add_child(col)
	fill.call(col)
	var was: int = _mode
	_mode = Mode.EVENT
	_result_dialog = dlg
	dlg.visibility_changed.connect(func():
		if dlg.visible:
			return
		_result_dialog = null
		dlg.queue_free()
		if _mode == Mode.EVENT:
			_mode = was
		if then.is_valid():
			then.call()
	)
	add_child(dlg)
	dlg.popup_centered()
	await get_tree().process_frame
	if is_instance_valid(dlg) and dlg.visible:  # not closed in that same frame
		dlg.reset_size()
		dlg.popup_centered()


## After a won fight (P5-10, owner 2026-11-19): the loot (colones, drops, what did not fit)
## and how each hero came out of it (PV, stress, fallen, new Quebranto / Virtud).
func _show_battle_result(title: String, pay: int, drops: Dictionary, then: Callable = Callable()) -> void:
	_card_dialog(title, func(col: VBoxContainer):
		col.add_child(CardScript.section(tr("Botín")))
		var any: bool = false
		if pay > 0:
			col.add_child(_tone_label(tr("+%d colones") % pay))
			any = true
			Sfx.play("loot")
		if int(drops.get("reliquias", 0)) > 0:
			col.add_child(_tone_label(tr("+%d Reliquia del Abuelo") % int(drops["reliquias"])))
			any = true
		for id in drops.get("got", []):
			# Hover the row for the item's card, as in the alforja (owner 2026-11-19).
			var hover = ItemHoverScript.new()
			hover.setup(str(id))
			hover.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			hover.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(CardScript.picture("res://assets/items/%s.png" % id, 40.0))
			var nm := CardScript.label(str(GameState.get_item(str(id)).get("name", id)), 15, CardScript.GOOD, false)
			nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(nm)
			hover.add_child(row)
			col.add_child(hover)
			any = true
		for id in drops.get("lost", []):
			col.add_child(_tone_label(tr("%s: no cabe en la alforja") % GameState.get_item(str(id)).get("name", id)))
			any = true
		if not any:
			col.add_child(CardScript.label(tr("Nada esta vez."), 13, CardScript.MUTED, false))
		for who in drops.get("settled", []):
			col.add_child(_tone_label(ResultTone.good(tr("Cuenta saldada: %s") % who)))
		col.add_child(CardScript.rule())
		col.add_child(CardScript.section(tr("La cuadrilla")))
		for h in GameState.party:
			var b: Dictionary = _battle_start.get(int(h.get("uid", 0)), {})
			if b.is_empty() or bool(b.get("dead", false)):
				continue
			var who: String = str(h.get("name", "?"))
			if bool(h.get("dead", false)):
				col.add_child(_tone_label(tr("%s cae en la pelea") % who))
				continue
			var parts: PackedStringArray = PackedStringArray()
			var dhp: int = int(h.get("hp", 0)) - int(b["hp"])
			var dst: int = int(h.get("stress", 0)) - int(b["stress"])
			if dhp != 0:
				parts.append(tr("PV %d → %d") % [int(b["hp"]), int(h.get("hp", 0))])
			if dst != 0:
				parts.append(tr("estrés %+d") % dst)
			var line: String = "%s: %s" % [who, ", ".join(parts) if not parts.is_empty() else tr("sin un rasguño")]
			var lbl := CardScript.label(line, 14, CardScript.BAD if (dhp < 0 or dst > 0) else (CardScript.GOOD if parts.is_empty() or dhp > 0 or dst < 0 else CardScript.TEXT), true, 460.0)
			col.add_child(lbl)
			var aff: String = str(h.get("affliction_id", ""))
			if aff != "" and aff != str(b["aff"]):
				col.add_child(_tone_label(tr("%s: Quebranto — %s") % [who, StressSystemScript.affliction_name(aff)]))
			var vir: String = str(h.get("virtud_id", ""))
			if vir != "" and vir != str(b["vir"]):
				col.add_child(_tone_label(tr("%s: +Virtud — %s") % [who, StressSystemScript.virtud_name(vir)]))
		if str(drops.get("bond", "")) != "":
			col.add_child(_tone_label(str(drops["bond"])))
	, then)


## A trap or curio can kill (P1-16): with nobody left standing the expedition is lost.
func _check_wipe() -> bool:
	if GameState.living_party_count() > 0:
		return false
	_end_expedition("defeat", tr("La cuadrilla ha caído. La hacienda guarda silencio."))
	return true


## Trap rooms (P2-01, doc 07 §4; data/traps.json): disarm it, or cross carefully and spend Luz.
func _open_trap() -> void:
	HintCardScript.fire(self, "trap")  # P7-02
	var trap: Dictionary = TrapRulesScript.get_trap(str(GameState.current_node().get("trap_id", "")))
	if trap.is_empty():
		trap = TrapRulesScript.get_trap(str(TrapRulesScript.data().get("traps", [{}])[0].get("id", "")))
	var chance: int = TrapRulesScript.disarm_chance(trap, GameState.party, GameState.mission_light)
	var spotter: Dictionary = TrapRulesScript.spotter(GameState.party)
	var careful_light: int = TrapRulesScript.num("careful_light")
	var careful_pct: int = TrapRulesScript.num("careful_trigger_pct")
	# Owner 2026-11-22: event choices never show odds or outcomes; the result shows after the pick.
	_open_event(str(trap.get("name", tr("Trampa"))), tr("%s\n\n%s la vio primero.") % [trap.get("text", ""), spotter.get("name", tr("Alguien"))], TrapRulesScript.image_path(trap))
	_event_button(tr("Desarmar"), func():
		if Dice.randi() % 100 < chance:
			var relief: int = TrapRulesScript.num("disarm_relief")
			var got: PackedStringArray = PackedStringArray([ResultTone.good(tr("%s: -%d estrés") % [spotter.get("name", tr("Alguien")), relief])])
			for l in StressSystemScript.add_stress(spotter, -relief):
				_log_line(l, "88bb88")
				got.append(l)
			Sfx.play("disarm")
			_resolve_event(tr("%s desarma la trampa. ¡Qué nivel!") % spotter.get("name", tr("Alguien")), got)
		else:
			_spring_trap(trap)
	)
	_event_button(tr("Pasar con cuidado"), func():
		GameState.mission_light = maxi(GameState.mission_light - careful_light, 0)
		if Dice.randi() % 100 < careful_pct:
			_spring_trap(trap)
		else:
			_resolve_event(tr("Pasan despacio, tanteando cada paso. La trampa no salta."), PackedStringArray([ResultTone.bad(tr("Luz -%d") % careful_light)]))
	)


func _spring_trap(trap: Dictionary) -> void:
	Sfx.play("trap")
	RecordsScript.blame("trap", str(trap.get("id", "")))
	_apply_outcome(str(trap.get("fail_text", tr("¡La trampa salta!"))), trap.get("effects", {}))


func _open_curio() -> void:
	Sfx.play("curio")
	HintCardScript.fire(self, "curio")  # P7-02
	# P2-10: a choice event out of its moment turns into its fallback curio.
	var rc: Dictionary = GameState.room_curio()
	var curio: Dictionary = rc["curio"]
	if str(rc["note"]) != "":
		_narrate(str(rc["note"]))
		_set_room_text(_room_title(str(GameState.current_node().get("label", ""))))
	if curio.is_empty():
		_open_event(tr("Lugar extraño"), tr("%s. Algo te llama.") % GameState.current_node().get("label", ""))
		_event_button(tr("Dejarlo"), func(): _resolve_event(tr("Siguen adelante sin mirar atrás.")))
		return
	_open_event(str(curio.get("name", tr("Lugar extraño"))), str(curio.get("text", "")), GameState.curio_image_path(curio))
	for opt in GameState.curio_options(curio):
		_event_button(str(opt["label"]), func():
			var o: Dictionary = GameState.pick_curio_option(opt)
			if o.is_empty():
				_resolve_event(tr("No pasa nada."))
			else:
				_curio_result(str(o.get("text", "")), o)
		)
		if not bool(opt["enabled"]):
			var b: Button = _event_actions.get_child(_event_actions.get_child_count() - 1)
			b.disabled = true
			b.tooltip_text = str(opt["reason"])
	if GameState.curio_can_leave(curio):
		_event_button(tr("Dejarlo"), func(): _resolve_event(tr("Siguen adelante sin mirar atrás.")))


func _curio_result(text: String, outcome: Dictionary) -> void:
	_apply_outcome(text, outcome)


## An event outcome (curio or trap): effects, then either an ambush fight or the room clears.
func _apply_outcome(text: String, outcome: Dictionary) -> void:
	var lines: PackedStringArray = GameState.apply_event_outcome(outcome)
	lines.append_array(BondsScript.mourn(GameState.bonds, GameState.party))  # P9-11c
	for l in lines:
		_log_line(l, "cc9944")
	if _check_wipe():
		return
	var amb = outcome.get("ambush", null)
	if amb is Array or (amb is bool and amb):
		var title: String = _event_title.text
		_close_event()
		_narrate(text)
		GameState.ledger_add("ambushes")
		GameState.build_ambush_context(GameState.current_node_id, amb if amb is Array else [])
		lines.append(ResultTone.bad(tr("¡Emboscada!")))
		_run.show_result(title, text, lines, "fight")
		return
	_resolve_event(text, lines)


func _open_camp() -> void:
	Sfx.play("camp")
	HintCardScript.fire(self, "camp")  # P7-02
	var nid: String = GameState.current_node_id
	if not GameState.can_camp_at(nid):
		_open_event(tr("Fogata de trocha"), tr("No queda leña para acampar. Solo pueden calentarse las manos."))
		var warm: int = int(BalanceScript.req(CampingSystemScript.data(), "no_firewood_relief", "camp_skills.json"))
		_event_button(tr("Calentarse"), func():
			_party_stress(-warm)
			_resolve_event(tr("Un respiro corto. -%d estrés.") % warm)
		)
		return
	_open_event(tr("Fogata de trocha"), tr("Leña: %d. Acampar gasta una: comen, usan habilidades de campamento (%d puntos de respiro) y duermen. La Luz vuelve a %d, pero la noche puede traer una emboscada.") % [
		GameState.mission_firewood, CampingSystemScript.respite_points(), GameState.light_max()])
	_event_button(tr("Acampar"), _camp_begin)
	_event_button(tr("Seguir sin acampar"), func():
		# Not cleared: the fogata stays available if they come back.
		_close_event()
		_mode = Mode.EXPLORE
		_narrate(tr("Guardan la leña para más adelante."))
		_refresh_all()
		_mission.after_room()
	)


func _camp_begin() -> void:
	GameState.mission_firewood -= 1
	GameState.camped_node_ids.append(GameState.current_node_id)
	GameState.ledger_add("camps")
	_camp_respite = CampingSystemScript.respite_points()
	_camp_used = []
	_camp_watch = false
	_camp_hands = {}
	for h in CampingSystemScript.living(GameState.party):
		_camp_hands[int(h.get("uid", 0))] = CampingSystemScript.deal_hand(h, GameState.camp_extra_class_skills())
	_mark_camp("meal")
	_log_line(tr("Encienden la fogata (-1 leña)."), "ffd27a")
	_barks.say("camp")
	_camp_meal()


## P9-13: the camp as it is, in the save.
func _mark_camp(phase: String) -> void:
	_run.mark("camp", {"phase": phase, "respite": _camp_respite, "used": _camp_used, "watch": _camp_watch, "hands": _camp_hands})


func _camp_resume(p: Dictionary) -> void:
	_camp_respite = int(p["respite"])
	_camp_used = p["used"].duplicate()
	_camp_watch = bool(p["watch"])
	_camp_hands = p["hands"].duplicate(true)
	if str(p["phase"]) == "meal":
		_camp_meal()
	else:
		_camp_respite_menu()


func _camp_meal() -> void:
	var food: int = GameState.item_count("gallo_pinto")
	_open_event(tr("Fogata — la comida"), tr("¿Cuánto comen? Tienen %d gallo pinto. La cuenta es para 4 héroes; baja si son menos.") % food)
	for meal in CampingSystemScript.meals():
		var cost: int = CampingSystemScript.meal_cost(meal, GameState.party)
		_event_button(tr("%s (%d gallo pinto): %s") % [meal.get("name", "?"), cost, CampingSystemScript.meal_summary(meal)], func():
			if GameState.item_count("gallo_pinto") < cost:
				_camp_meal()
				return
			if cost > 0:
				GameState.remove_item("gallo_pinto", cost)
				Sfx.play("eat")
			# Any camp meal (even a fast) is the party's meal: the hunger count restarts.
			GameState.moves_since_meal = 0
			_log_line("%s. %s" % [meal.get("name", ""), meal.get("text", "")], "ffd27a")
			for l in CampingSystemScript.apply_meal(meal, GameState.party):
				_log_line(l, "cc7744")
			_mark_camp("respite")
			_refresh_all()
			_camp_respite_menu()
		)
		# The new button is the last child (old ones are only queued for deletion).
		_event_actions.get_child(_event_actions.get_child_count() - 1).disabled = cost > food


## Respite: every living hero's camp skills; ally skills then ask for a companion.
func _camp_respite_menu() -> void:
	_open_event(tr("Fogata — respiro: %d puntos") % _camp_respite,
		Gamepad.say(tr("Cada héroe puede usar cada una de sus habilidades una vez. Las de su oficio cambian en cada fogata.%s Pasa el mouse por una habilidad para ver qué hace."),
			tr("Cada héroe puede usar cada una de sus habilidades una vez. Las de su oficio cambian en cada fogata.%s")) % (
			tr(" Alguien hace guardia: no habrá emboscada.") if _camp_watch else ""))
	var rest := Button.new()
	rest.text = tr("Dormir")
	rest.tooltip_text = tr("Terminar el campamento (los puntos que sobren se pierden).")
	rest.pressed.connect(_camp_sleep)
	_event_actions.add_child(rest)
	# One row per hero: name, then tonight's camp skills (cost in brackets; hover for the effect).
	for h in CampingSystemScript.living(GameState.party):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var who := Label.new()
		who.text = str(h.get("name", "?"))
		who.custom_minimum_size = Vector2(96, 0)
		CardScript.set_font_size(who, 13)
		who.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
		row.add_child(who)
		for sk in camp_hand(h):
			var b := Button.new()
			b.text = "%s (%d)" % [sk.get("name", "?"), int(sk.get("cost", 0))]
			CardScript.set_font_size(b, 13)
			b.tooltip_text = "%s — %s" % [h.get("name", "?"), sk.get("desc", "")]
			b.disabled = not CampingSystemScript.can_use(h, sk, GameState.party, _camp_respite, _camp_used)
			b.pressed.connect(_camp_pick.bind(h, sk))
			row.add_child(b)
		_event_actions.add_child(row)


## Tonight's camp skills for this hero (dealt when the fogata is lit).
func camp_hand(h: Dictionary) -> Array:
	var uid: int = int(h.get("uid", 0))
	if not _camp_hands.has(uid):
		_camp_hands[uid] = CampingSystemScript.deal_hand(h, GameState.camp_extra_class_skills())
	return CampingSystemScript.hand_skills(_camp_hands[uid])


func _camp_pick(user: Dictionary, sk: Dictionary) -> void:
	if str(sk.get("target", "")) != "ally":
		_camp_use(user, sk, {})
		return
	_open_event(tr("Fogata — %s") % sk.get("name", "?"), tr("%s: ¿a quién? %s") % [user.get("name", "?"), sk.get("desc", "")])
	for h in CampingSystemScript.living(GameState.party):
		if is_same(h, user):
			continue
		_event_button(tr("%s (PV %d/%d, estrés %d)") % [h.get("name", "?"), int(h.get("hp", 0)), int(h.get("hp_max", 0)), int(h.get("stress", 0))],
			_camp_use.bind(user, sk, h))
	_event_button(tr("Cancelar"), _camp_respite_menu)


func _camp_use(user: Dictionary, sk: Dictionary, ally: Dictionary) -> void:
	if not CampingSystemScript.can_use(user, sk, GameState.party, _camp_respite, _camp_used):
		_camp_respite_menu()
		return
	_camp_respite -= int(sk.get("cost", 0))
	CampingSystemScript.mark_used(user, sk, _camp_used)
	var res: Dictionary = CampingSystemScript.use_skill(user, sk, GameState.party, ally)
	for l in res["logs"]:
		_log_line(l, "ffd27a")
	_camp_watch = _camp_watch or bool(res["prevent_ambush"])
	var peace: String = BondsScript.care(GameState.bonds, user, ally)  # P9-11c
	if peace != "":
		_log_line(peace, "66aa66")
	_mark_camp("respite")
	_refresh_all()
	_camp_respite_menu()


func _camp_sleep() -> void:
	var chance: int = CampingSystemScript.ambush_chance(GameState.mission_light, _camp_watch, GameState.party, GameState.region_ambush_bonus())
	GameState.mission_light = GameState.light_max()
	GameState.mark_node_cleared(GameState.current_node_id)
	var rested: String = GameState.mission_camped()  # P9-10d
	if rested != "":
		_log_line(rested, "66aa66")
	if Dice.randi() % 100 < chance:
		_close_event()
		_log_line(tr("¡Emboscada nocturna! Algo sale de la oscuridad."), "e06050")
		GameState.ledger_add("ambushes")
		GameState.build_ambush_context(GameState.current_node_id)
		_start_combat_from_context(GameState.current_node_id)
		return
	# P9-11c: how compadres and rivals slept, and maybe a new bond.
	var lines: PackedStringArray = BondsScript.night(GameState.bonds, GameState.party)
	for l in lines:
		_log_line(l, "ffd27a")
	var bond_line: String = _maybe_bond("camp")
	if bond_line != "":
		lines.append(bond_line)
	_resolve_event(tr("La noche pasa tranquila. Amanece y la Luz vuelve a %d.") % GameState.light_max(), lines)


## P9-11c: after a won fight ("fight") or a quiet night ("camp") two heroes may become
## compadres or start a pleito. The line for the result card, or "".
func _maybe_bond(where: String) -> String:
	var made: Dictionary = BondsScript.form(GameState.bonds, GameState.party, where)
	if made.is_empty():
		return ""
	var good: bool = str(made["kind"]) == BondsScript.COMPADRES
	_log_line(str(made["line"]), "66aa66" if good else "cc7744")
	if good:
		_barks.say("bond_compadres", made["a"], made["b"])
	else:
		_barks.say("bond_pleito", made["a"], made["b"])
	HintCardScript.fire(self, "bond")
	return str(made["line"])


func _party_stress(delta: int) -> void:
	for h in GameState.party:
		if h is Dictionary and not h.get("dead", false):
			for l in StressSystemScript.add_stress(h, delta):
				_log_line(l, "cc7744")


# --- Combat -----------------------------------------------------------------------

func _start_combat(node_id: String) -> void:
	GameState.build_combat_context_for_node(node_id)
	_start_combat_from_context(node_id)


func _start_combat_from_context(node_id: String) -> void:
	var ctx: Dictionary = GameState.combat_context
	var squad: Array = ctx.get("enemies", [])
	if squad.is_empty():
		return
	_run.mark("fight")  # P9-13: closing the game starts this fight over, with the same dice
	_mode = Mode.COMBAT
	_combat_node_id = node_id
	# For the battle result card (P5-10): how each hero walked in.
	_battle_start = {}
	for h in GameState.party:
		_battle_start[int(h.get("uid", 0))] = {"hp": int(h.get("hp", 0)), "stress": int(h.get("stress", 0)), "dead": bool(h.get("dead", false)),
			"aff": str(h.get("affliction_id", "")), "vir": str(h.get("virtud_id", ""))}
	_set_background(_region_bg("combat_background", BG_COMBAT))
	_clear_skills()
	_turn_label.text = ""
	_spawn_enemies(squad)
	_selected_enemy = {}
	GameState.equip_locked = true
	_combat_is_ambush = bool(ctx.get("is_ambush", false))
	GameState.equip_turn_hero = {}
	# Luz tiers (P1-17): in the dark the party may be caught off guard; in good light they
	# may catch the enemies instead.
	var surprise: String = str(ctx.get("surprise", ""))
	var note: String = ""
	if surprise == "party":
		note = tr("¡Los agarraron desprevenidos en la %s!") % LightSystemScript.tier_name(GameState.mission_light).to_lower()
	elif surprise == "enemies":
		note = tr("¡La cuadrilla los agarra desprevenidos!")
	_combat.enemy_spawner = _spawn_enemy_unit
	# P6-12 party split: a hero lost in the fog sits this fight out (off the stage).
	_fight_party = GameState.fight_party()
	var fight_units: Array = []
	for u in _hero_units:
		var lost: bool = GameState.is_lost(u.data)
		u.visible = not lost
		if not lost:
			fight_units.append(u)
	if fight_units.size() == _hero_units.size():
		fight_units = _hero_units  # nobody lost: share the row so formation changes stay in step
	for h in GameState.party:
		if GameState.is_lost(h):
			note = tr("%s%s no está: se perdió en la niebla.") % [("%s " % note if note != "" else ""), h.get("name", "?")]
	_combat.start(_fight_party, squad, fight_units, _enemy_units,
		bool(ctx.get("is_elite", false)), bool(ctx.get("is_boss", false)), _combat_is_ambush or surprise == "party",
		surprise == "enemies", note)
	ArenaChipScript.show_on($Stage, _combat.arena)


func _update_turn_label() -> void:
	var hero: Dictionary = _combat.active_hero()
	if hero.is_empty():
		return
	_help = func(): return Gamepad.say(tr("Turno de %s: habilidad, artículo o equipo. Clic derecho o T: detalles."), tr("Turno de %s.")) % hero.get("name", "?")
	refresh_help()


## P9-81: the line over the action bar, for whoever is playing: the keyboard's keys, or (with the pad,
## whose buttons the prompt bar shows) only what is going on. Asked again when the device changes.
var _help: Callable


func refresh_help() -> void:
	if not _help.is_valid():
		return
	_turn_label.text = _help.call()
	_turn_label.visible = _turn_label.text != ""


# --- Choosing a target after pressing a skill or item -----------------------------

## Units the player may click for `action` (default: the pending one): enemies in the
## skill's reach (target_ranks; hidden ones only if nobody else is), any living hero for
## ally skills/items, or the acting hero's neighbours for "Moverse".
func _living_units(heroes: bool, action: Dictionary = {}) -> Array:
	if action.is_empty():
		action = _pending
	if heroes:
		if bool(action.get("move", false)):
			var near: Array = _combat.move_options(_combat.active_hero())
			return _hero_units.filter(func(u): return near.has(u.data))
		# A heal can't land on an Embargado ally (P2-04), so they are not a choice (owner 2026-11-19).
		var heals: bool = _action_heals(action)
		return _hero_units.filter(func(u): return not u.is_dead() and not (heals and StatusEffectsScript.has(u.data, "embargado")))
	var open: Array = _combat.targets_for(action["skill"]) if action.has("skill") else _combat.targetable_enemies()
	return _enemy_units.filter(func(u): return not u.is_dead() and open.has(u.data))


## The skill or item heals PV (Embargado allies can't be picked for it).
static func _action_heals(action: Dictionary) -> bool:
	if action.has("skill"):
		return int(action["skill"].get("heal_min", 0)) > 0
	if action.has("item"):
		return int(GameState.get_item(str(action["item"])).get("effects", {}).get("heal", 0)) > 0
	return false


## Single-target skills/items ask for a click on an enemy (or ally); with one valid
## choice they go straight through. Self/party ones run at once.
func _begin_pending(action: Dictionary) -> void:
	GameState.equip_turn_hero = {}
	var side: String = str(action.get("side", ""))
	if side == "":
		_execute_pending({}, action)
		return
	var options: Array = _living_units(side == "ally", action)
	if options.is_empty() and side == "ally" and _action_heals(action):
		_log_line(tr("Nadie se puede curar: los heridos están embargados."), "c0a060")
		return
	if options.size() <= 1 and not bool(action.get("move", false)):
		_execute_pending(options[0].data if not options.is_empty() else {}, action)
		return
	if side == "enemy" and not _selected_enemy.is_empty():
		for u in options:
			if is_same(u.data, _selected_enemy):
				_execute_pending(_selected_enemy, action)
				return
	_pending = action
	_clear_skills()
	if bool(action.get("move", false)):
		_help = func(): return Gamepad.say(tr("Moverse: elige con quién cambiar de lugar (clic en un héroe al lado, o flechas y Enter; Esc o Cancelar para volver)."),
			tr("Moverse: elige con quién cambiar de lugar."))
	else:
		var what: String = str(action["skill"].get("name", "")) if action.has("skill") else str(GameState.get_item(str(action["item"])).get("name", ""))
		var verb: String = tr("atacar") if side == "enemy" else tr("ayudar")
		_help = func(): return Gamepad.say(tr("%s: elige a quién %s (clic en %s, o flechas y Enter; Esc o Cancelar para volver).") % [
			what, verb, tr("un enemigo") if side == "enemy" else tr("un héroe")], tr("%s: elige a quién %s.") % [what, verb])
	refresh_help()
	for u in options:
		u.set_selectable(true)
	_start_cursor(options, side)
	# Only what this skill can reach glows: the current-target marker steps aside meanwhile.
	for u in _enemy_units:
		if not options.has(u):
			u.set_targeted(false)
	var cancel := Button.new()
	cancel.text = tr("Cancelar")
	cancel.tooltip_text = Gamepad.say(tr("Cancelar\nVuelve a elegir acción. Tecla: Esc"), tr("Cancelar\nVuelve a elegir acción."))
	cancel.pressed.connect(_cancel_pending)
	Gamepad.badge(cancel, "ui_cancel")
	_skills.add_child(cancel)


func _clear_selectable() -> void:
	_end_cursor()
	for u in _hero_units + _enemy_units:
		u.set_selectable(false)
	if _mode == Mode.COMBAT and _combat.is_running():
		_combat._refresh_markers()


func _cancel_pending() -> void:
	_pending = {}
	_clear_selectable()
	var hero: Dictionary = _combat.active_hero()
	if not hero.is_empty():
		_on_hero_turn(hero)


func _execute_pending(target: Dictionary, action: Dictionary = {}) -> void:
	if action.is_empty():
		action = _pending
	_pending = {}
	_clear_selectable()
	_lock_skills()
	var side: String = str(action.get("side", ""))
	if side == "enemy" and not target.is_empty():
		_selected_enemy = target
		_combat.set_target(target)
	var ally: Dictionary = target if side == "ally" else {}
	if bool(action.get("move", false)):
		_combat.move_hero(target)
	elif action.has("skill"):
		_combat.use_skill(action["skill"], ally)
	else:
		_combat.use_item(str(action["item"]), ally)


func _on_hero_turn(hero: Dictionary) -> void:
	_view_hero(hero)
	_pending = {}
	_clear_selectable()
	_bar_begin()
	_update_turn_label()
	GameState.equip_turn_hero = hero
	_turn_equipment = _equipment_of(hero)
	# One row of icons: the hero's skills, then Alforja, Moverse, Guardia, Retirada and Pasar.
	# Hover = name + description. Skills out of reach from this position are greyed out.
	# The buttons are reused from turn to turn (P4-16): an open tooltip stays up while the
	# other units act.
	var blocked: int = 0
	for sid in hero.get("skill_ids", []):
		var sk: Dictionary = GameState.hero_skill(hero, str(sid))
		if sk.is_empty():
			continue
		var rank: int = int(sk.get("rank", 1))
		var side: String = {"enemy": "enemy", "ally": "ally"}.get(str(sk.get("target", "enemy" if str(sk.get("kind", "")) == "attack" else "self")), "")
		var usable: bool = _combat.skill_usable(hero, sk)
		var cursed: bool = CurseRulesScript.blocks_skill(hero, sk)  # P9-51
		_bar_button(str(sid), SkillButtonScript.SkillIconScript.kind_of(sk), tr("%s (rango %d)") % [sk.get("name", sid), rank],
			(tr("Maldición: en pelea solo puede usar habilidades de ataque") + "\n" if cursed else "") + _skill_tooltip(sk),
			func(): _begin_pending({"side": side, "skill": sk}), usable, rank, SkillRanksScript.max_rank(), str(_bar_slot + 1),
			CombosScript.ready_note(hero, sk, _combat.targets_for(sk)) if usable and str(sk.get("kind", "")) == "attack" else "",
			str(sk.get("name", sid)), [SkillButtonScript.brief_for(sk),
				tr("Maldición: solo ataques") if cursed else ("" if usable else tr("Desde la posición %d no alcanza") % _combat.position_of(hero))])
		if not usable and not cursed:
			blocked += 1
	_bar_button("_items", "item", tr("Alforja"), tr("Usar un artículo (agua de pipa, venda, café...). Usarlo gasta el turno."),
		_show_combat_items.bind(hero), true, 0, 5, "", "", tr("Alforja"), [tr("Usar un artículo")])
	_bar_button("_move", "guard", tr("Moverse"), tr("Cambia de lugar con el héroe de al lado (adelante o atrás). Gasta el turno."),
		func(): _begin_pending({"side": "ally", "move": true}), not _combat.move_options(hero).is_empty(),
		0, 5, "", "", tr("Moverse"), [tr("Cambiar de lugar")])
	var act := func(what: Callable) -> Callable:
		return func():
			GameState.equip_turn_hero = {}
			_lock_skills()
			what.call()
	_bar_button("_guard", "guard", tr("Guardia"), tr("Se cubre: recibe la mitad del daño físico hasta su próximo turno.") if CurseRulesScript.can_guard(hero)
			else tr("Maldición: no puede ponerse en guardia"),
		act.call(_combat.guard), CurseRulesScript.can_guard(hero), 0, 5, "", "", tr("Guardia"),
		[tr("Mitad del daño físico") if CurseRulesScript.can_guard(hero) else tr("Maldición: no puede ponerse en guardia")])
	_bar_button("_retreat", "pass", tr("Retirada"), tr("Sacar a la cuadrilla de la pelea: %d%% de salir (si falla, se pierde el turno). Todos ganan %d de estrés y vuelven a la sala anterior; los enemigos se quedan esperando.%s") % [
		int(round(BalanceScript.num("combat.retreat_chance") * 100.0)), BalanceScript.int_of("combat.retreat_stress"),
		_no_retreat_text()],
		act.call(_combat.retreat), _combat.can_retreat(), 0, 5, "", "", tr("Retirada"),
		[tr("%d%% de salir · +%d de estrés a todos") % [int(round(BalanceScript.num("combat.retreat_chance") * 100.0)), BalanceScript.int_of("combat.retreat_stress")]
			if _combat.can_retreat() else _no_retreat_text().strip_edges()])
	_bar_button("_pass", "pass", tr("Pasar"), tr("No hace nada este turno."), act.call(_combat.pass_turn),
		true, 0, 5, "", "", tr("Pasar"), [])
	_account_at = _bar_slot
	_account_button()
	if blocked > 0:
		var base: Callable = _help
		_help = func(): return base.call() + tr(" Desde la posición %d, %s.") % [_combat.position_of(hero),
			tr("una habilidad no alcanza") if blocked == 1 else tr("%d habilidades no alcanzan") % blocked]
		refresh_help()
	_refresh_all()


## P10: the tenth button, only with a ghost that has an account in the fight. It is about one ghost, by name:
## `picked` when the player just chose it as the target.
var _account_at: int = 0


func _account_button(picked: Dictionary = {}) -> void:
	_bar_slot = _account_at
	var ghost: Dictionary = _combat.account_target(picked)
	if not ghost.is_empty():
		var o: Dictionary = _combat.account_option(ghost)
		var settling: bool = str(o["action"]) == "settle"
		var who: String = str(ghost.get("name", "?"))
		var known: bool = GameState.account_known(ghost)
		var body: PackedStringArray = []
		if known:
			body.append(tr("Quiere: %s") % AccountsScript.kind(str(ghost["account"])).get("hint", ""))
		if settling:
			body.append(tr("Se va en paz y no vuelve. No deja botín. Gasta el turno.") if not bool(AccountsScript.kind(str(ghost["account"])).get("per_difficulty", false))
				else tr("Se va en paz por hoy: cobra una vez en cada dificultad. No deja botín. Gasta el turno."))
		else:
			body.append(tr("Cuenta qué quiere. Si nada lo hiere, este mismo héroe le puede saldar la cuenta en otro turno. Gasta el turno."))
		var free: bool = settling and AccountsScript.price(ghost, _combat.account_shortcut(ghost)).is_empty()
		var facts: Array = [str(o["price"][0]) if free else tr("Cuesta: %s") % ", ".join(PackedStringArray(o["price"]))]
		facts.append_array(o["missing"].map(func(m): return tr("Falta: %s") % m))
		body.append(" · ".join(PackedStringArray(facts)))
		_bar_button("_settle" if settling else "_listen", "account", (tr("Saldar la cuenta de %s") if settling else tr("Escuchar a %s")) % who,
			"\n".join(body), func():
				GameState.equip_turn_hero = {}
				_lock_skills()
				if settling:
					_combat.settle(ghost)
				else:
					_combat.listen(ghost), bool(o["ok"]), 0, 5, "", "",
			(tr("Saldar: %s") if settling else tr("Escuchar: %s")) % who,
			[", ".join(PackedStringArray(o["price"])) if o["ok"] else str(o["missing"][0])])
	_bar_end()


## Why the Retirada button is off ("" when it works).
func _no_retreat_text() -> String:
	var h: Dictionary = CurseRulesScript.retreat_blocker(GameState.party)
	if not h.is_empty():
		return tr(" La maldición de %s no los deja salir.") % h.get("name", "?")
	return "" if _combat.can_retreat() else tr(" De una emboscada no hay retirada.")


## The combat action bar (P4-16) keeps its SkillButtons between turns so that the tooltip
## under the mouse is never freed: `_bar_begin` starts a fill, `_bar_button` reconfigures
## the next button in place (or adds one), `_bar_end` drops the extras. Anything else in
## the row (Cancelar, the alforja's items, exploring buttons) makes it start from scratch.
var _bar_slot: int = 0


func _bar_kids() -> Array:
	return _skills.get_children().filter(func(c): return not c.is_queued_for_deletion())


func _bar_begin() -> void:
	_bar_slot = 0
	if _bar_kids().any(func(c): return not (c is SkillButtonScript)):
		_clear_skills()


func _bar_button(icon_id: String, kind: String, title: String, body: String, action: Callable,
		enabled: bool = true, rank: int = 0, max_rank: int = 5, key: String = "", combo: String = "",
		brief_title: String = "", brief: Array = []) -> void:
	var kids: Array = _bar_kids()
	var b
	if _bar_slot < kids.size():
		b = kids[_bar_slot]
	else:
		b = SkillButtonScript.new()
		_skills.add_child(b)
	_bar_slot += 1
	b.setup(icon_id, kind, title, body, rank, max_rank)
	b.set_hotkey(key if key != "" else str(BAR_KEYS.get(icon_id, "")))
	b.set_combo(combo)
	b.set_brief(brief_title, brief)
	b.action = action
	b.disabled = not enabled
	b.modulate = Color.WHITE if enabled else Color(1, 1, 1, 0.35)


func _bar_end() -> void:
	var kids: Array = _bar_kids()
	for i in range(_bar_slot, kids.size()):
		kids[i].queue_free()
	# Nine icons don't fit the row at full size (P5-04 added Retirada): make them a bit smaller.
	if _bar_slot > ACTION_ROW_FULL:
		for i in _bar_slot:
			kids[i].custom_minimum_size = ACTION_ICON_SMALL


## A hero has acted: the bar stays (so its tooltips do) but nothing can be pressed until the
## next hero's turn. A bar that isn't the skill row (Cancelar, the alforja) is cleared.
func _lock_skills() -> void:
	if _bar_kids().any(func(c): return not (c is SkillButtonScript)):
		_clear_skills()
		return
	for c in _bar_kids():
		c.disabled = true
		if c.modulate.a > 0.6:
			c.modulate = Color(1, 1, 1, 0.6)


## Action bar → Alforja: the consumables usable in combat, as icons with counts.
## Picking one asks for a target (if it needs one) and spends the hero's turn.
func _show_combat_items(hero: Dictionary) -> void:
	if _combat.active_hero().is_empty() or not _pending.is_empty():
		return
	_clear_skills()
	var shown: int = 0
	for slot in GameState.inventory:
		var id: String = str(slot["id"])
		var it: Dictionary = GameState.get_item(id)
		if GameState.is_equipment(id) or not ItemEffectsScript.is_usable(it, true):
			continue
		var b = InventorySlotScript.new()
		b.setup(id, int(slot["qty"]))
		b.custom_minimum_size = Vector2(52, 52)
		b.set_compact()
		b.tooltip_note = tr("Usarlo gasta el turno. Tecla: %d") % (shown + 1) if shown < 9 and not Gamepad.active else tr("Usarlo gasta el turno.")
		b.used.connect(_on_item_pressed)
		_skills.add_child(b)
		shown += 1
	if shown == 0:
		_log_line(tr("La alforja no tiene nada que sirva en combate."), "999999")
	var back := Button.new()
	back.text = tr("Volver")
	back.tooltip_text = Gamepad.say(tr("Volver\nA las habilidades. Tecla: Esc"), tr("Volver\nA las habilidades."))
	back.pressed.connect(func(): _on_hero_turn(hero))
	Gamepad.badge(back, "ui_cancel")
	_skills.add_child(back)
	_help = func(): return tr("Alforja de %s: elige un artículo (gasta el turno).") % hero.get("name", "?")
	refresh_help()


func _skill_tooltip(sk: Dictionary) -> String:
	return SkillButtonScript.body_for(sk)


func _clear_skills() -> void:
	for c in _skills.get_children():
		c.queue_free()


## The party left the fight (P5-04): back to the room they came from. The room they fled
## stays as it was, so walking in again starts the fight over.
## P6-12: after any fight, lost heroes rejoin (back of the formation) once their fight is over.
func _rejoin_lost() -> void:
	if _fight_party.is_empty():
		return
	for l in GameState.rejoin_lost_heroes(_fight_party):
		_log_line(l, "9fb4d0")
	_fight_party = []
	var by_uid: Dictionary = {}
	for u in _hero_units:
		by_uid[int(u.data.get("uid", 0))] = u
	var k: int = 0
	for h in GameState.party:
		var u = by_uid.get(int(h.get("uid", 0)), null)
		if u != null:
			u.visible = not GameState.is_lost(h)
			if u.get_parent() != null:
				u.get_parent().move_child(u, k)
			k += 1


func _on_combat_fled() -> void:
	_rejoin_lost()
	GameState.equip_locked = false
	GameState.equip_turn_hero = {}
	_selected_enemy = {}
	_hide_enemy_info()
	_pending = {}
	_clear_selectable()
	GameState.retreat_to_previous_room()
	_clear_enemies()
	for u in _hero_units:
		u.set_active(false)
	_set_background(_region_bg("background", BG_EXPLORE))
	_mode = Mode.EXPLORE
	_actor_label.text = ""
	var nd: Dictionary = GameState.current_node()
	_set_room_text(_room_title(nd.get("label", GameState.current_node_id)))
	_show_explore_actions()
	_narrate(tr("La cuadrilla retrocede a %s. Lo que dejaron atrás sigue ahí.") % nd.get("label", tr("la sala anterior")))
	_view_hero(_viewed_hero if not _viewed_hero.get("dead", false) else _first_living_hero())
	_run.mark("idle")
	_refresh_all()


func _on_combat_over(victory: bool) -> void:
	_rejoin_lost()
	GameState.equip_locked = false
	GameState.equip_turn_hero = {}
	_selected_enemy = {}
	_hide_enemy_info()
	ArenaChipScript.show_on($Stage, {})
	_pending = {}
	_clear_selectable()
	var nd: Dictionary = GameState.mission_nodes_index.get(_combat_node_id, {})
	if not victory:
		_end_expedition("defeat", tr("La cuadrilla ha caído. La hacienda guarda silencio."))
		return
	var roaming: bool = bool(GameState.combat_context.get("is_roaming", false))
	if not roaming or GameState.roaming_clears_room(_combat_node_id):
		GameState.mark_node_cleared(_combat_node_id)
	GameState.ledger_add("fights")
	GameState.note_fight_won()
	Achievements.check("fight", Achievements.fight_facts(_combat, GameState.mission_light,
		roaming and not _combat.enemies.any(func(e): return bool(e.get("fled", false)))))
	var bond_line: String = _maybe_bond("fight")
	var won_pay: int = 0
	var won_rel: int = 0
	if roaming:
		# Roaming mini-boss (P2-05): a bounty if it died, nothing if it ran off.
		var fled: bool = GameState.combat_context.get("enemies", []).any(func(e): return bool(e.get("fled", false)))
		for l in GameState.finish_roaming(not fled):
			_log_line(l, "66aa66" if not fled else "cc9944")
	elif _combat_is_ambush:
		var at_camp: bool = str(nd.get("type", "")) == "camp"
		_log_line(tr("Repelieron la emboscada.%s") % (tr(" Amanece.") if at_camp else ""), "66aa66")
	else:
		var pay: int = GameState.combat_reward(_combat_node_id)
		won_pay = pay
		GameState.colones += pay
		GameState.ledger_add("loot_colones", pay)
		if bool(nd.get("is_boss", false)):
			GameState.ledger_add("bosses")
		elif bool(nd.get("is_elite", false)):
			GameState.ledger_add("elites")
		_log_line(tr("Botín: +%d colones.") % pay, "66aa66")
		if bool(nd.get("is_elite", false)) and not bool(nd.get("is_boss", false)):
			var rel: String = GameState.roll_elite_reliquia()
			if rel != "":
				won_rel = 1
				_log_line(rel, "66aa66")
	# Enemy drops (P5-10): logged; the boss's go to the expedition's victory screen.
	var drops: Dictionary = GameState.roll_drops(_combat.enemies)
	drops["reliquias"] = won_rel
	drops["bond"] = bond_line
	drops["settled"] = _combat.enemies.filter(func(e): return bool(e.get("settled", false))).map(func(e): return str(e.get("name", "?")))
	for id in drops["got"]:
		_log_line(tr("Botín: %s.") % GameState.get_item(str(id)).get("name", id), "66aa66")
	for id in drops["lost"]:
		_log_line(tr("%s no cabe en la alforja.") % GameState.get_item(str(id)).get("name", id), "cc9944")
	if not _combat_is_ambush and (bool(nd.get("is_boss", false)) or _combat_node_id == GameState.objective_node_id):
		GameState.mission_boss_down()
		_mission.open_done((tr("%s se fue con su cuenta saldada. El sótano queda en silencio… por ahora.") if bool(GameState.combat_context.get("enemies", [{}])[0].get("settled", false))
			else tr("%s ha caído. La corrupción del sótano retrocede… por ahora.")) % GameState.combat_context.get("enemies", [{}])[0].get("name", tr("El jefe")))
		return
	# The battle card (P5-10); after a roaming mini-boss in a curio or trap room, the room's
	# own event is still there once it is closed.
	_run.show_battle({"pay": won_pay, "drops": drops, "start": _battle_start,
		"then": "room" if roaming and not GameState.is_node_cleared(_combat_node_id) else "after_fight"}, 0.6)


## The stage after a won fight: the enemies gone, the party exploring again.
func _leave_fight() -> void:
	_clear_enemies()
	for u in _hero_units:
		u.set_active(false)
	_set_background(_region_bg("background", BG_EXPLORE))
	_mode = Mode.EXPLORE
	_actor_label.text = ""
	_show_explore_actions()
	_narrate(tr("La sala queda en silencio."))
	_view_hero(_viewed_hero if not _viewed_hero.get("dead", false) else _first_living_hero())
	_refresh_all()


func _end_expedition(reason: String, text: String) -> void:
	GameState.log_mission_end(reason)
	_run.mark("end", {"reason": reason, "text": text})
	_show_end(reason, text)


func _show_end(reason: String, text: String) -> void:
	_mode = Mode.ENDED
	_mission.refresh()
	_clear_skills()
	_open_event(tr("Fin de la expedición"), text)
	_mode = Mode.ENDED
	_event_button(tr("Volver a la hacienda"), func():
		GameState.end_mission_abandon()
		expedition_finished.emit(reason)
	)


# --- Log --------------------------------------------------------------------------

func _log_line(text: String, color: String) -> void:
	if color == "":
		_log.append_text(text + "\n")
	else:
		_log.append_text("[color=#%s]%s[/color]\n" % [color, text])
	_narration.text = text


func _narrate(text: String) -> void:
	_log_line(text, "e8d7a8")
