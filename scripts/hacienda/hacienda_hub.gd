extends Control

## Hacienda hub. Since P4-17 it is a painted town (data/town.json): each building is a
## picture you can hover and click, and a click opens that building's window — Pulpería
## (items), Iglesia Vieja + Cantina (stress activities), Terminal de Buses (recruiting),
## Clínica de Espantos (quirks), Casa Comunal (skill ranks of the selected hero) and Taller
## (equipment). The roster (party, order, EBAIS) and the alforja are on the right; colones,
## region, difficulty and the start button on the bottom bar.

signal start_mission_requested
## P7-01: the pause card's "Volver al título".
signal title_requested
## P7-01: the town must be rebuilt (after the DEV reset); main.gd reopens it.
signal reload_requested

const InventorySlotScript := preload("res://scripts/ui/inventory_slot.gd")
const ShopSlotScript := preload("res://scripts/ui/shop_slot.gd")
const EquipSlotScript := preload("res://scripts/ui/equip_slot.gd")
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const ResolveSystemScript := preload("res://scripts/domain/resolve_system.gd")
const TownEventsScript := preload("res://scripts/domain/town_events.gd")
const SkillRanksScript := preload("res://scripts/domain/skill_ranks.gd")
const SkillLoadoutScript := preload("res://scripts/domain/skill_loadout.gd")
const SkillButtonScript := preload("res://scripts/ui/skill_button.gd")
const FormationScript := preload("res://scripts/domain/formation.gd")
const HubActivitiesScript := preload("res://scripts/domain/hub_activities.gd")
const QuirksScript := preload("res://scripts/domain/quirks.gd")
# P4-15: menus in the item-card style.
const CardScript := preload("res://scripts/ui/tooltip_card.gd")
## Hero sheet stats, one line each (P7-04). Keyed by the untranslated label; both are
## translated where shown.
const STAT_TIPS := {  # i18n
	"PV": "Puntos de vida. Quien llega a 0 queda Al Borde.",
	"Estrés": "A 100 se pone a prueba (Quebranto o Virtud); a 200, Colapso.",
	"Velocidad": "Quién actúa primero en cada ronda.",
	"Precisión": "Se suma a la probabilidad de acertar.",
	"Esquiva": "Se resta a la probabilidad de que lo acierten.",
	"Crítico": "Probabilidad de golpe crítico; cada crítico le quita estrés a la cuadrilla.",
	"Protección": "Parte del daño recibido que se ahorra.",
	"Daño extra": "Se suma al daño de sus ataques.",
	"Resist. estrés": "Parte del estrés que se ahorra.",
	"Arma de": "Elemento de su arma.",
}
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const StoryScript := preload("res://scripts/domain/story.gd")
const HeroCardScript := preload("res://scripts/ui/hero_card.gd")
const HeroNameRowScript := preload("res://scripts/ui/hero_name_row.gd")
const SpecBoxScript := preload("res://scripts/ui/spec_box.gd")
const SpecializationsScript := preload("res://scripts/domain/specializations.gd")
const BalanceScript := preload("res://scripts/domain/balance.gd")
const CardButtonScript := preload("res://scripts/ui/card_button.gd")
const VolumeButtonScript := preload("res://scripts/ui/volume_button.gd")
const GlossaryButtonScript := preload("res://scripts/ui/glossary_button.gd")
const SlotCardScript := preload("res://scripts/ui/slot_card.gd")
const ArchiveButtonScript := preload("res://scripts/ui/archive_button.gd")
const CemeteryPageScript := preload("res://scripts/hacienda/cemetery_page.gd")
const ResidentButtonScript := preload("res://scripts/hacienda/resident_button.gd")
const HintCardScript := preload("res://scripts/ui/hint_card.gd")
const SettingsCardScript := preload("res://scripts/ui/settings_card.gd")
const MissionBoardScript := preload("res://scripts/hacienda/mission_board.gd")
const QuestCardScript := preload("res://scripts/ui/quest_card.gd")
const QuestNoticeScript := preload("res://scripts/ui/quest_notice.gd")
const TownBuildingScript := preload("res://scripts/hacienda/town_building.gd")
const TownLookScript := preload("res://scripts/hacienda/town_look.gd")
const TownGrowthScript := preload("res://scripts/domain/town_growth.gd")
const TownWeatherScript := preload("res://scripts/hacienda/town_weather.gd")
const ItemHoverScript := preload("res://scripts/ui/item_hover.gd")
const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const UpgradesScript := preload("res://scripts/domain/building_upgrades.gd")
## Pages with a "Mejoras" section (P3-16/P3-18/P3-21) and the container it goes in.
const UPGRADE_PAGES := {"casa_comunal": "Box", "iglesia": "Box", "cantina": "Box", "guardabosques": "Box", "feria": "", "taller": "",
	"terminal": "Col", "clinica": "Box", "pulperia": ""}
const GearRanksScript := preload("res://scripts/domain/gear_ranks.gd")
const ModifiersScript := preload("res://scripts/domain/modifiers.gd")
const TOWN_PATH := "res://data/town.json"
## Pages that are about one hero show who at the top (click another hero on the right).
const HERO_PAGES := ["iglesia", "cantina", "casa_comunal", "taller", "feria", "guardabosques"]
## Pages that show the hero's equipment fold (the Taller and the Feria Nocturna, P3-05a).
const EQUIP_PAGES := ["taller", "feria"]

@onready var _bg: TextureRect = $BgTexture
@onready var _town: Control = $Town
@onready var _gold: Label = $BottomBar/Row/GoldLabel
@onready var _week: Label = $Banner/Row/WeekLabel
@onready var _btn_mission: Button = $BottomBar/Row/BtnMission
@onready var _window: PanelContainer = $Building
@onready var _pages: Control = $Building/VBox/Pages
@onready var _who: HBoxContainer = $Building/VBox/Who
## Three shops (P4-18, owner 2026-11-17; P3-05a, owner 2026-11-20): the Pulpería sells
## consumables, the Taller weapons and armor (with a filter), the Feria Nocturna this
## week's accessories. Sell mode is shared by all three.
@onready var _shop_grid: HFlowContainer = $Building/VBox/Pages/pulperia/ShopScroll/ShopGrid
@onready var _btn_sell: Button = $Building/VBox/Pages/pulperia/ShopHead/BtnSell
@onready var _taller_grid: HFlowContainer = $Building/VBox/Pages/taller/ShopScroll/ShopGrid
@onready var _btn_sell_taller: Button = $Building/VBox/Pages/taller/ShopHead/BtnSell
@onready var _shop_filters: HBoxContainer = $Building/VBox/Pages/taller/ShopFilters
@onready var _feria_grid: HFlowContainer = $Building/VBox/Pages/feria/ShopScroll/ShopGrid
@onready var _btn_sell_feria: Button = $Building/VBox/Pages/feria/ShopHead/BtnSell

const SHOP_FILTERS := [  # i18n
	["todo", "Todo"], ["weapon", "Armas"], ["armor", "Armaduras"],
]
## The Taller's filter.
var _shop_filter: String = "todo"
@onready var _equip_title: Label = $Building/VBox/Pages/taller/EquipTitle
@onready var _equip_row: HBoxContainer = $Building/VBox/Pages/taller/EquipRow
@onready var _pack_grid: GridContainer = $Right/VBox/PackGrid
@onready var _recruit_box: VBoxContainer = $Building/VBox/Pages/terminal/Col/RecruitBox
@onready var _locked_box: VBoxContainer = $Building/VBox/Pages/terminal/Col/LockedBox
@onready var _hub_status: Label = $HubStatus
@onready var _roster_title: Label = $Right/VBox/RosterTitle
@onready var _roster_list: VBoxContainer = $Right/VBox/Scroll/RosterList
@onready var _btn_start: Button = $BottomBar/Row/BtnStart
@onready var _skills_title: Label = $Building/VBox/Pages/casa_comunal/Box/SkillsTitle
@onready var _skills_row: HBoxContainer = $Building/VBox/Pages/casa_comunal/Box/SkillsRow
@onready var _clinic_box: VBoxContainer = $Building/VBox/Pages/clinica/Box
@onready var _ranger_box: VBoxContainer = $Building/VBox/Pages/guardabosques/Box

## Alforja cells in the town's right panel (owner 2026-11-19: a bit bigger), 6 per row.
const PACK_SLOT := Vector2(56, 58)

## Hero whose equipment is shown (click a name in the roster).
var _selected: Dictionary = {}
var _equip_slots: Array = []
var _difficulty_option: OptionButton
var _pura_vida: CheckBox
var _difficulty_label: Label
## P7-04: the short counters in the bottom bar ("6 R · 0 F") when the full line doesn't fit.
var _gold_compact: bool = false
## "Evento de la semana" button in the info row; opens the event card.
var _event_btn: Button
## P6-40: the Diario del abuelo button in the banner.
var _journal_btn: Button
## Iglesia Vieja + Cantina activities for the selected hero (P3-03): building id -> its page's box.
var _relief_boxes: Dictionary = {}
## The town's buildings (P4-17): id -> TownBuilding, and the data rows from data/town.json.
var _buildings: Dictionary = {}
var _town_data: Dictionary = {}
## The building whose window is open ("" = looking at the town).
var _open_building: String = ""
## The town painted as one picture (P4-19) and where each building's crop of it sits.
const PAINTED_PATH := "res://assets/town/town_painted.png"
const PAINTED_LAYOUT := "res://assets/town/painted/layout.json"
var _painted: Texture2D = null
var _resident_btn := ResidentButtonScript.new()
## Taller (owner 2026-11-19): the equipment section folds away so the shop has room. It
## starts closed; clicking a hero opens it for that hero, clicking the same hero closes it.
var _equip_open: bool = false
## Building id -> whether its "Mejoras" fold is open (closed by default, owner 2026-11-23).
var _mejoras_open: Dictionary = {}
var _equip_bar: Button
var _quest_notice: Button
const NOTICE_Y := 118.0
var _painted_rects: Dictionary = {}


func _ready() -> void:
	# P7-04: the font sizes set in the .tscn follow "Tamaño del texto".
	CardScript.rescale_fonts(self)
	Settings.changed.connect(func(k: String, _v): if k == "text_scale": _fit_bars.call_deferred())
	# The building window covers the town on purpose (tools/ui_audit_lib.gd).
	$Building.set_meta("audit_overlay", true)
	_try_optional_hub_ambient()
	_btn_mission.pressed.connect(func(): MissionBoardScript.open(self))
	_build_difficulty_picker()
	_btn_start.pressed.connect(_on_start_pressed)
	$BottomBar/Row/BtnQuit.pressed.connect(_on_quit_pressed)
	for bid in ["iglesia", "cantina"]:
		_relief_boxes[bid] = _pages.get_node("%s/Box" % bid)
	$Building/VBox/Head/Close.pressed.connect(close_building)
	var cemetery := CemeteryPageScript.new()  # P9-40
	cemetery.flowers.connect(func(uid: int): _act("stress_relief", GameState.leave_flowers.bind(uid)))
	_pages.add_child(cemetery)
	# P9-41: whoever runs the building, under the way out.
	_resident_btn.hub = self
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 2)
	$Building/VBox/Head.add_child(side)
	$Building/VBox/Head/Close.reparent(side, false)
	side.add_child(_resident_btn)
	_try_load_hub_background()
	_build_town()
	# P9-72: rain in town while the Temporada de lluvias is on.
	var weather := TownWeatherScript.new()
	weather.name = "TownWeather"
	add_child(weather)
	move_child(weather, _town.get_index() + 1)
	weather.show_season(GameState.active_modifier())
	_build_shop_filters()
	_build_shop()
	for b in [_btn_sell, _btn_sell_taller, _btn_sell_feria]:
		b.toggled.connect(_set_selling)
	# Drop an inventory item on a shop to sell one there.
	$Building/VBox/Pages/pulperia/ShopScroll.set_drag_forwarding(Callable(), _can_drop_sell, _drop_sell.bind("pulperia"))
	$Building/VBox/Pages/taller/ShopScroll.set_drag_forwarding(Callable(), _can_drop_sell, _drop_sell.bind("taller"))
	$Building/VBox/Pages/feria/ShopScroll.set_drag_forwarding(Callable(), _can_drop_sell, _drop_sell.bind("feria"))
	for slot in GameState.EQUIP_SLOTS:
		var es = EquipSlotScript.new()
		es.setup(slot)
		es.custom_minimum_size = Vector2(72, 60)
		es.changed.connect(func(msg: String): _say(msg))
		_equip_row.add_child(es)
		_equip_slots.append(es)
	if not GameState.roster.is_empty():
		_selected = GameState.roster[0]
	_hub_status.text = GameState.last_week_report
	if GameState.last_week_report != "":
		Sfx.play("week")
	_build_event_button()
	_build_journal_button()
	_quest_notice = QuestNoticeScript.new(self)  # P9-30
	add_child(_quest_notice)
	move_child(_quest_notice, $Building.get_index())
	# P9: the Archivo Familiar (Bitácora…).
	var archive := ArchiveButtonScript.new()
	archive.host = self
	$Banner/Row.add_child(archive)
	_build_season_chip()
	# P9-12a: this Otra vuelta's Condena.
	if not GameState.clauses.is_empty():
		var round_chip: Control = SlotCardScript.clauses_chip(GameState.clauses, 12)
		round_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		$Banner/Row.add_child(round_chip)
		$Banner/Row.move_child(round_chip, _event_btn.get_index())
	# P7-03: the Glosario ("?" button, F1).
	var glossary := GlossaryButtonScript.new()
	glossary.host = self
	$Banner/Row.add_child(glossary)
	# P4-04a: sound volume (speaker button).
	$Banner/Row.add_child(VolumeButtonScript.new())
	if OS.is_debug_build():
		var dev := Button.new()
		dev.text = "DEV"  # notr (debug builds only)
		dev.tooltip_text = tr("Menú de desarrollo (F12)\nPlata infinita, pasar la semana, subir resolución.")
		dev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dev.pressed.connect(_show_dev_menu)
		$Banner/Row.add_child(dev)
	_refresh()
	add_child(preload("res://scripts/hacienda/hub_pad.gd").new(self))  # P9-81: the gamepad
	if GameState.run_lost:  # P9-13
		GameState.run_lost = false
		_say(tr("La expedición guardada no se pudo recuperar. La cuadrilla está de vuelta en la hacienda."))
	if not GameState.event_seen and GameState.active_event_id != "":
		_show_event_card.call_deferred()
	# P7-02: tutorial hints (the town, a week change, the first Reliquias).
	HintCardScript.fire(self, "town")
	if GameState.last_week_report != "":
		HintCardScript.fire(self, "week")
	if GameState.reliquias > 0:
		HintCardScript.fire(self, "reliquias")
	if not GameState.active_modifier().is_empty():
		HintCardScript.fire(self, "season")
	if not GameState.clauses.is_empty():
		HintCardScript.fire(self, "clauses")
	# P9-12b: the descent opened (the campaign is won).
	if GameState.descent_open():
		HintCardScript.fire(self, "descent")
	if not GameState.resident_offers().is_empty():
		HintCardScript.fire(self, "resident")


## P9-10: the mission board opened from the bottom bar picked something.
func mission_picked() -> void:
	for i in _difficulty_option.item_count:  # a hero's story may raise it (GameState.pick_quest)
		if str(ResolveSystemScript.difficulties()[i].get("id", "")) == GameState.selected_difficulty_id:
			_difficulty_option.select(i)
	_refresh_difficulty_labels()
	_say("")


## Expedition difficulty (docs/01 §6): Aprendiz / Veterano / Campeón, next to the region.
func _build_difficulty_picker() -> void:
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bar: HBoxContainer = $BottomBar/Row
	bar.add_child(row)
	bar.move_child(row, _btn_mission.get_index() + 1)
	var lbl := Label.new()
	lbl.text = tr("Dificultad:")
	row.add_child(lbl)
	_difficulty_label = lbl
	_difficulty_option = OptionButton.new()
	_difficulty_option.custom_minimum_size = Vector2(160, 0)
	var diffs: Array = ResolveSystemScript.difficulties()
	for i in diffs.size():
		_difficulty_option.add_item(str(diffs[i].get("name", "?")))
		if str(diffs[i].get("id", "")) == GameState.selected_difficulty_id:
			_difficulty_option.select(i)
	_difficulty_option.item_selected.connect(func(idx: int):
		GameState.selected_difficulty_id = str(diffs[idx].get("id", "aprendiz"))
		_say("")
	)
	row.add_child(_difficulty_option)
	_pura_vida = CheckBox.new()
	_pura_vida.text = tr("Pura Vida")
	_pura_vida.tooltip_text = tr("Modo Pura Vida (como el modo Radiante): suben de resolución más rápido y aceptan expediciones de hasta 2 niveles menos.")
	_pura_vida.button_pressed = GameState.radiant_mode
	_pura_vida.toggled.connect(func(on: bool):
		GameState.set_radiant_mode(on)
		_refresh_difficulty_labels()
		_say(tr("Modo Pura Vida %s.") % (tr("activado") if on else tr("desactivado")))
	)
	row.add_child(_pura_vida)
	_refresh_difficulty_labels()


## Labels show the expedition level for the selected region (difficulty + region level).
func _refresh_difficulty_labels() -> void:
	if _difficulty_option == null:
		return
	# P9-12b: the descent gets harder on its own, floor by floor.
	_difficulty_option.disabled = GameState.descent_picked()
	_difficulty_option.tooltip_text = tr("Dificultad\nEl Pozo sin Fondo no la usa: cada piso es más duro que el anterior.") if GameState.descent_picked() \
		else tr("Dificultad\nLa de la próxima expedición: enemigos más duros, mejor paga.")
	var diffs: Array = ResolveSystemScript.difficulties()
	for i in diffs.size():
		var e: Dictionary = GameState.selected_expedition(str(diffs[i].get("id", "")))
		_difficulty_option.set_item_text(i, tr("%s (nivel %d)") % [e.get("name", "?"), int(e.get("level", 1))])
		_difficulty_option.set_item_tooltip(i, tr("Héroes de resolución %d–%d. Sobrevivientes ganan %d XP de resolución. Enemigos x%.2f PV, x%.2f daño, x%.2f estrés; paga x%.2f.") % [
			int(e.get("min_level", 0)), int(e.get("max_level", 6)), int(e.get("xp", 0)),
			float(e.get("enemy_hp", 1.0)), float(e.get("enemy_dmg", 1.0)), float(e.get("enemy_stress", 1.0)), float(e.get("reward", 1.0))])


func _try_optional_hub_ambient() -> void:
	var apath := "res://assets/audio/hub_loop.ogg"
	if not ResourceLoader.exists(apath):
		return
	var stream: AudioStream = load(apath)
	if stream == null:
		return
	var ap := AudioStreamPlayer.new()
	ap.stream = stream
	ap.volume_db = -10.0
	add_child(ap)
	ap.play()


func _try_load_hub_background() -> void:
	_town_data = _load_town()
	var p: String = str(_town_data.get("background", "res://assets/ui_bg/hub_bg.png"))
	var tex: Texture2D = _load_texture(p)
	if tex != null:
		_bg.texture = tex
		return
	var img2 := Image.create(512, 512, false, Image.FORMAT_RGB8)
	img2.fill(Color(0.11, 0.07, 0.15))
	_bg.texture = ImageTexture.create_from_image(img2)


## Runs a hub action (a GameState call that returns a message) with its sound (P4-04a):
## `sound` if the hacienda changed (money, Reliquias, roster, inventory or a hero), else "no".
func _act(sound: String, action: Callable) -> void:
	var before: String = _state_sig()
	var msg: String = str(action.call())
	Sfx.play(sound if _state_sig() != before else "ui_denied")
	_say(msg)


func _state_sig() -> String:
	return var_to_str([GameState.colones, GameState.reliquias, GameState.fragmentos, GameState.inventory, GameState.roster.map(func(h): return [
		h.get("uid"), h.get("hp"), h.get("stress"), h.get("busy"), h.get("equipment"), h.get("skill_ids"), h.get("skill_known"),
		h.get("skill_ranks"), h.get("gear_ranks"), h.get("quirks"), h.get("camp_skill_ids"), h.get("camp_known"), h.get("camp_fixed"),
		h.get("name"), h.get("spec")]),
		GameState.building_levels])


func _say(msg: String) -> void:
	_hub_status.text = msg
	SaveService.save_game()
	_refresh()


func _refresh() -> void:
	Achievements.check_soon()  # P9-82: what the town just changed may unlock one
	_gold.text = (tr("%d ₡ · %d R · %d F") if _gold_compact else tr("%d ₡ · %d Reliq. · %d Frag.")) % [GameState.colones, GameState.reliquias, GameState.fragmentos]
	_gold.tooltip_text = tr("Colones, Reliquias del Abuelo y Fragmentos Infernales\nLas Reliquias salen de los objetivos cumplidos, de las peleas de élite y de algunas curiosidades. Con colones, pagan las mejoras de los edificios.\nLos Fragmentos Infernales salen de los jefes vencidos en Veterano (1) y Campeón (2) y del mini-jefe errante cazado. Pagan el último rango del Taller, el último nivel de varias mejoras y el equipo infernal de la Fragua Infernal y el Puesto de Medianoche.")
	_week.text = tr("Semana %d") % GameState.week
	_refresh_equipment()
	_refresh_skills()
	if _feria_shown != GameState.feria_stock or _taller_shown != GameState.taller_stock:
		_build_shop()
	for g in [_shop_grid, _taller_grid, _feria_grid]:
		for b in g.get_children():
			if not b.is_queued_for_deletion() and b.has_method("refresh"):
				b.refresh()
	_refresh_relief()
	_refresh_clinic_page()
	_refresh_guardabosques()
	_refresh_upgrades()
	_refresh_town()
	_refresh_who()
	_refresh_event_button()
	_refresh_journal_button()
	refresh_quests()
	_refresh_recruits()
	_refresh_roster()
	MissionBoardScript.label_button(_btn_mission)
	var refusing: Array = GameState.party_refusals()
	_btn_start.disabled = GameState.living_party_count() <= 0 or not refusing.is_empty()
	_btn_start.text = tr("Salir de expedición")
	_btn_start.tooltip_text = tr("Salir con la cuadrilla (%d héroes).") % GameState.living_party_count()
	if not refusing.is_empty():
		_btn_start.text = tr("No quieren ir")
		_btn_start.tooltip_text = tr("%s no quiere ir a una expedición tan fácil: suba la dificultad o cambie la cuadrilla.") % ", ".join(refusing.map(func(h): return str(h.get("name", "?"))))
	elif GameState.expedition_block_reason() != "":  # P9-30: a story without its hero
		_btn_start.disabled = true
		_btn_start.tooltip_text = GameState.expedition_block_reason()
	_fit_bars()


## P9-30: the note about a story nobody has read, in the sky next to the heroes' panel.
func refresh_quests() -> void:
	_quest_notice.refresh()
	_quest_notice.position = Vector2($Right.get_global_rect().position.x - _quest_notice.size.x - 14.0, NOTICE_Y)


## P7-04: the banner and the bottom bar stay inside the screen at every text size. The
## bottom bar first drops its "Encargo:" / "Dificultad:" captions (the buttons say what they
## are on hover), then shortens the counters ("6 R · 0 F"); the banner drops its big title,
## which the town itself already says.
func _fit_bars() -> void:
	if not is_inside_tree() or _difficulty_label == null:
		return
	var row: Control = $BottomBar/Row
	var room: float = get_viewport_rect().size.x - ($BottomBar.get_combined_minimum_size().x - row.get_combined_minimum_size().x)
	var steps: Array = [[true, false, 330], [false, false, 330], [false, false, 240], [false, true, 240]]
	for st in steps:
		$BottomBar/Row/MissionLabel.visible = st[0]
		_btn_mission.custom_minimum_size.x = st[2]
		_difficulty_label.visible = st[0]
		if _gold_compact != st[1]:
			_gold_compact = st[1]
			_gold.text = (tr("%d ₡ · %d R · %d F") if _gold_compact else tr("%d ₡ · %d Reliq. · %d Frag.")) % [GameState.colones, GameState.reliquias, GameState.fragmentos]
		if row.get_combined_minimum_size().x <= room:
			break
	_btn_mission.size.x = _btn_mission.custom_minimum_size.x
	CardScript.fit_font_size(_btn_mission, 13, 10)
	var banner: Control = $Banner
	var title: Control = $Banner/Row/Title
	title.visible = true
	if _event_btn != null:
		_event_btn.custom_minimum_size.x = CardScript.scaled(250)
	var banner_room: float = $Right.get_global_rect().position.x - 8.0 - banner.position.x
	if banner.get_combined_minimum_size().x > banner_room:
		title.visible = false
	# P9-12a: a season and a Condena can be on together: the event's button gives way (its
	# tooltip has the whole name), then the gaps between the parts.
	$Banner/Row.add_theme_constant_override("separation", 16)
	var over: float = banner.get_combined_minimum_size().x - banner_room
	if over > 0.0 and _event_btn != null:
		_event_btn.custom_minimum_size.x = maxf(_event_btn.custom_minimum_size.x - over, CardScript.scaled(110))
		if banner.get_combined_minimum_size().x > banner_room:
			$Banner/Row.add_theme_constant_override("separation", 7)
	banner.size = banner.get_combined_minimum_size()


# --- Pulpería ----------------------------------------------------------------------

func _build_shop_filters() -> void:
	var group := ButtonGroup.new()
	for f in SHOP_FILTERS:
		var b := Button.new()
		b.text = tr(str(f[1]))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = f[0] == _shop_filter
		CardScript.set_font_size(b, 13)
		b.pressed.connect(func():
			_shop_filter = f[0]
			_build_shop()
			_refresh()
		)
		_shop_filters.add_child(b)


## Shop category of an item: consumable (incl. curio keys), weapon, armor or accessory.
func _category(item: Dictionary) -> String:
	if str(item.get("usable", "")) == "equip":
		return str(item.get("slot", ""))
	return "consumable"


## One icon tile per item (data/items.json), in file order: consumables at the Pulpería,
## this week's weapons and armor (GameState.taller_stock, P3-05e) in the Taller's chosen category. The tile shows the price; name, stats
## and description are in its tooltip card. The Feria Nocturna has its own (_build_feria).
func _build_shop() -> void:
	for g in [_shop_grid, _taller_grid]:
		for c in g.get_children():
			c.queue_free()
	for id in GameState.all_item_ids():
		var item: Dictionary = GameState.get_item(str(id))
		var shop: String = GameState.shop_of(str(id))
		if shop == "feria" or (shop == "taller" and not GameState.taller_stock.has(str(id))):
			continue
		if shop == "taller" and _shop_filter != "todo" and _category(item) != _shop_filter:
			continue
		var b = ShopSlotScript.new()
		b.setup(str(id))
		b.set_drag_forwarding(Callable(), _can_drop_sell, _drop_sell.bind(shop))
		b.pressed.connect(func(): _act("buy", func(): return GameState.buy_item(str(id))))
		(_taller_grid if shop == "taller" else _shop_grid).add_child(b)
	_taller_shown = GameState.taller_stock.duplicate()
	if _taller_grid.get_child_count() == 0 or _taller_grid.get_children().all(func(c): return c.is_queued_for_deletion()):
		_taller_grid.add_child(CardScript.label(tr("No queda nada de esto en el taller esta semana. La otra semana el herrero trae otras armas y armaduras."), 13, CardScript.HINT, true))
	_build_feria()


## The Taller ids the grid shows now (rebuilt when GameState.taller_stock changes).
var _taller_shown: Array = []


## The stall ids the Feria grid shows now (rebuilt when GameState.feria_stock changes).
var _feria_shown: Array = []


## The Feria Nocturna (P3-05a): this week's accessories, one tile each; a bought one leaves
## the stall until next week.
func _build_feria() -> void:
	for c in _feria_grid.get_children():
		c.queue_free()
	_feria_shown = GameState.feria_stock.duplicate()
	for id in _feria_shown:
		var b = ShopSlotScript.new()
		b.setup(str(id))
		b.set_drag_forwarding(Callable(), _can_drop_sell, _drop_sell.bind("feria"))
		b.pressed.connect(func(): _act("buy", func(): return GameState.buy_item(str(id))))
		_feria_grid.add_child(b)
	if _feria_shown.is_empty():
		_feria_grid.add_child(CardScript.label(tr("Ya se vendió todo lo del puesto. La otra semana la Feria trae otros accesorios."), 13, CardScript.HINT, true))


## Sell mode is one switch shown in every shop.
func _set_selling(on: bool) -> void:
	for b in [_btn_sell, _btn_sell_taller, _btn_sell_feria]:
		b.set_pressed_no_signal(on)
	_refresh()


func _selling() -> bool:
	return _btn_sell.button_pressed


## Where a sale happens: the shop whose window is open, else the item's own shop ("").
func _sell_shop() -> String:
	return _open_building if _open_building in ["pulperia", "taller", "feria"] else ""


# --- Iglesia Vieja + Cantina del Centro (P3-03) ---------------------------------------

## One page per building (P4-17): the selected hero can be sent to one of its activities
## for the week (pays now, skips the next expedition, stress comes off when the week ends).
func _refresh_relief() -> void:
	for b in HubActivitiesScript.buildings():
		var bid: String = str(b.get("id", ""))
		if _relief_boxes.has(bid):
			_fill_relief(_relief_boxes[bid], b)


func _fill_relief(box: VBoxContainer, b: Dictionary) -> void:
	for c in box.get_children():
		c.queue_free()
	var bid: String = str(b.get("id", ""))
	var h: Dictionary = _selected
	var head := CardScript.label("", 14, CardScript.TEXT, true, 0.0)
	box.add_child(head)
	if h.is_empty():
		head.text = tr("Elija un héroe a la derecha.")
		return
	if GameState.in_clinic(h):
		head.text = tr("%s pasa la semana en la Clínica de Espantos. No sale de expedición.") % h.get("name", "?")
		return
	if HubActivitiesScript.is_busy(h):
		var act: Dictionary = HubActivitiesScript.booked(h)
		var bname: String = HubActivitiesScript.building_name(str(h["busy"].get("building", "")))
		if HubActivitiesScript.is_pending(h):
			head.text = tr("%s pasa la semana en %s: %s. No sale de expedición.") % [h.get("name", "?"), bname, act.get("name", "?")]
			if str(h["busy"].get("building", "")) == bid:
				var cancel := Button.new()
				cancel.text = tr("Cancelar %s (+%d ₡ de vuelta)") % [act.get("name", "?"), int(h["busy"].get("cost", 0))]
				cancel.pressed.connect(func(): _act("sell", func(): return GameState.cancel_activity(h)))
				box.add_child(cancel)
		else:
			head.text = tr("%s sigue en %s una semana más (%s).") % [h.get("name", "?"), bname, act.get("name", "?")]
		return
	head.text = tr("Mandar a %s (estrés %d) una semana — no sale de expedición:") % [h.get("name", "?"), int(h.get("stress", 0))]
	var tm: float = GameState.tier_price_mult(h)
	if tm > 1.0:
		box.add_child(CardScript.label(tr("Precio para Resolución %d: ×%s (los héroes curtidos pagan más; las mejoras del edificio lo bajan).") % [int(h.get("resolve_level", 0)), str(snappedf(tm, 0.01))], 12, CardScript.MUTED, true, 0.0))
	# P9-11c: a week here can end a pleito.
	for bond in GameState.bonds_of(h):
		if str(bond["kind"]) == "pleito":
			box.add_child(CardScript.label("▼ " + tr("Pleito con %s: aquí se puede arreglar (%d%%; seguro si van los dos a la Iglesia o la Cantina).") % [
				bond["hero"].get("name", "?"), roundi(BalanceScript.num("bonds.ease_one_chance") * 100.0)], 14, CardScript.HINT))
	var closed: bool = TownEventsScript.is_closed(GameState.active_event(), bid)
	if closed:
		box.add_child(CardScript.label(tr("Cerrada esta semana: no recibe a nadie."), 14, CardScript.BAD, false))
	for a in b.get("activities", []):
		var aid: String = str(a.get("id", ""))
		var btn = CardButtonScript.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 40)
		var price: int = GameState.activity_cost(bid, aid, h)
		var rel: Array = GameState.activity_relief_range(bid, aid)
		var used: int = GameState.activity_slots_used(bid, aid)
		var cap: int = GameState.activity_slots(bid, aid)
		btn.text = tr("%s — %s · quita %d–%d de estrés · cupos %d/%d") % [a.get("name", aid),
			tr("gratis") if price == 0 else "%d ₡" % price, int(rel[0]), int(rel[1]), used, cap]
		var why: String = GameState.activity_block_reason(h, bid, aid)
		var lines: PackedStringArray = PackedStringArray([str(a.get("name", aid)), str(a.get("text", "")),
			tr("Quita %d–%d de estrés y el Quebranto al terminar la semana.") % [int(rel[0]), int(rel[1])],
			tr("Cupos ocupados: %d de %d. Puede tener efectos secundarios.") % [used, cap]])
		if why != "":
			lines.append(why)
		btn.tooltip_text = "\n".join(lines)
		btn.card = _activity_card.bind(b, a, price, rel, used, cap, why)
		btn.disabled = why != ""
		btn.pressed.connect(func(): _act("buy", func(): return GameState.send_to_activity(h, bid, aid)))
		box.add_child(btn)


# --- Clínica de Espantos (P3-06) -----------------------------------------------------

## The Clínica page (P4-17): every hero with their quirks; a click opens that hero's card.
## Guardabosques del Arenal (P3-13): the selected hero's 6 class camp skills (known or not,
## the fixed one) and their 2 shared ones. Learn, fix or let go, swap a shared one.
func _refresh_guardabosques() -> void:
	for c in _ranger_box.get_children():
		c.queue_free()
	var h: Dictionary = _selected
	if h.is_empty():
		return
	var per: int = GameState.camp_class_skills_per_camp()
	var closed: String = GameState.camp_closed_reason()
	if closed != "":
		_ranger_box.add_child(CardScript.label(closed, 13, CardScript.BAD, true, 0.0))
	_ranger_box.add_child(CardScript.label(tr("En cada fogata, %s lleva sus 2 habilidades compartidas y %d de las de su oficio que conozca, al azar. Una fija sale siempre.") % [h.get("name", "?"), per],
		13, CardScript.MUTED, true, 0.0))
	_ranger_box.add_child(CardScript.section(tr("De su oficio — conoce %d de %d") % [CampingSystemScript.known_ids(h).size(), CampingSystemScript.class_pool(h).size()]))
	var fixed: String = CampingSystemScript.fixed_id(h)
	for sk in CampingSystemScript.class_pool(h):
		var sid: String = str(sk["id"])
		var known: bool = CampingSystemScript.knows(h, sid)
		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 0)
		if not known:
			b.text = tr("Aprender — %d ₡") % GameState.camp_price("learn")
			var why: String = GameState.camp_learn_block_reason(h, sid)
			b.disabled = why != ""
			b.tooltip_text = tr("Aprender %s\n%s") % [sk.get("name", sid), why if why != "" else tr("Desde ahora puede salirle en las fogatas.")]
			b.pressed.connect(func(): _act("skill_learn", func(): return GameState.learn_camp_skill(h, sid)))
		elif sid == fixed:
			b.text = tr("Soltar (gratis)")
			b.tooltip_text = tr("Soltar %s\nVuelve a salir al azar, como las demás.") % sk.get("name", sid)
			b.pressed.connect(func(): _act("ui_page", func(): return GameState.fix_camp_skill(h, "")))
		else:
			b.text = tr("Fijar — %d ₡") % GameState.camp_price("fix")
			var why2: String = GameState.camp_fix_block_reason(h, sid)
			b.disabled = why2 != ""
			b.tooltip_text = tr("Fijar %s\n%s") % [sk.get("name", sid), why2 if why2 != "" else tr("Le sale en cada fogata%s.") % (tr(" (en vez de %s)") % CampingSystemScript.skill(fixed).get("name", "") if fixed != "" else "")]
			b.pressed.connect(func(): _act("skill_learn", func(): return GameState.fix_camp_skill(h, sid)))
		var tag: String = tr("Fija") if sid == fixed else (tr("La conoce") if known else tr("No la conoce"))
		var tag_col: Color = CardScript.GOOD if sid == fixed else (CardScript.TEXT if known else CardScript.MUTED)
		_ranger_box.add_child(_ranger_row(sk, tag, tag_col, [b], known))
	_ranger_box.add_child(CardScript.section(tr("Compartidas — lleva 2 de 3")))
	var others: Array = GameState.camp_shared_options(h)
	for sk in CampingSystemScript.shared_skills(h):
		var btns: Array = []
		for nid in others:
			var b := Button.new()
			b.text = tr("Cambiar por %s — %d ₡") % [CampingSystemScript.skill(nid).get("name", nid), GameState.camp_price("shared_swap")]
			var why3: String = GameState.camp_swap_block_reason(h, str(sk["id"]), nid)
			b.disabled = why3 != ""
			b.tooltip_text = "%s\n%s" % [CampingSystemScript.skill(nid).get("name", nid), why3 if why3 != "" else str(CampingSystemScript.skill(nid).get("desc", ""))]
			b.pressed.connect(func(): _act("skill_learn", func(): return GameState.swap_shared_camp_skill(h, str(sk["id"]), nid)))
			btns.append(b)
		_ranger_box.add_child(_ranger_row(sk, tr("La lleva"), CardScript.TEXT, btns, true))


func _ranger_row(sk: Dictionary, tag: String, tag_col: Color, buttons: Array, lit: bool) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CardScript.flat(Color(0.1, 0.075, 0.06), Color(0.5, 0.38, 0.22, 0.7 if lit else 0.3), 1, 4, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(CardScript.label(tr("%s (%d pts.)") % [sk.get("name", "?"), int(sk.get("cost", 0))], 13, CardScript.TEXT if lit else CardScript.MUTED, false))
	info.add_child(CardScript.label(str(sk.get("desc", "")), 12, CardScript.MUTED, true, 0.0))
	row.add_child(info)
	var chip: Control = CardScript.chip(tag, tag_col, 11)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	for b in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	return panel


# --- Building upgrades (P3-16 / P3-18 / P3-21) -------------------------------------------

## A "Mejoras" section at the bottom of each upgradeable building's page.
func _refresh_upgrades() -> void:
	for bid in UPGRADE_PAGES:
		var page: Node = _pages.get_node_or_null(bid)
		if page == null:
			continue
		var holder: Node = page if str(UPGRADE_PAGES[bid]) == "" else page.get_node_or_null(str(UPGRADE_PAGES[bid]))
		if holder == null:
			continue
		# The Iglesia/Cantina/Guardabosques refreshes free their whole box, so look the
		# section up by meta and skip one that is on its way out.
		var box: VBoxContainer = null
		for c in holder.get_children():
			if c.has_meta("mejoras") and not c.is_queued_for_deletion():
				box = c
		if box == null:
			box = VBoxContainer.new()
			box.set_meta("mejoras", true)
			box.add_theme_constant_override("separation", 4)
			holder.add_child(box)
		holder.move_child(box, -1)
		for c in box.get_children():
			c.queue_free()
		# A fold bar, closed by default (owner 2026-11-23: the rows hid the shops' inventory).
		var open: bool = bool(_mejoras_open.get(bid, false))
		var lv_sum: int = 0
		var lv_top: int = 0
		for t in UpgradesScript.tracks(bid):
			lv_sum += GameState.upgrade_level(bid, str(t.get("id", "")))
			lv_top += UpgradesScript.max_level(t)
		var bar := Button.new()
		bar.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bar.set_meta("mejoras_bar", true)
		bar.text = tr_n("%s Mejoras del edificio (%d/%d) — %d Reliquia del Abuelo", "%s Mejoras del edificio (%d/%d) — %d Reliquias del Abuelo",
			GameState.reliquias) % ["▾" if open else "▸", lv_sum, lv_top, GameState.reliquias]
		bar.tooltip_text = tr("Mejoras del edificio\nClic para %s la lista.") % (tr("cerrar") if open else tr("abrir")) \
			+ "\n" + TownGrowthScript.progress_line(bid, GameState.building_levels, GameState.regions_cleared)
		bar.pressed.connect(func():
			_mejoras_open[bid] = not bool(_mejoras_open.get(bid, false))
			_refresh_upgrades()
		)
		box.add_child(bar)
		if open:
			for t in UpgradesScript.tracks(bid):
				box.add_child(_upgrade_row(bid, t))
	_fit_taller_page()


## The Taller's page can't show the hero's slots and ranks, the shop and its Mejoras at once
## (P3-05d): while the equipment fold is open there, the Mejoras step aside.
func _fit_taller_page() -> void:
	var page: Node = _pages.get_node_or_null("taller")
	if page == null:
		return
	for c in page.get_children():
		if c.has_meta("mejoras") and not c.is_queued_for_deletion():
			c.visible = not (_equip_open and _open_building == "taller")


func _upgrade_row(bid: String, t: Dictionary) -> Control:
	var tid: String = str(t.get("id", ""))
	var eff: String = str(t.get("effect", ""))
	var lv: int = GameState.upgrade_level(bid, tid)
	var top: int = UpgradesScript.max_level(t)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CardScript.flat(Color(0.1, 0.075, 0.06), Color(0.5, 0.38, 0.22, 0.7), 1, 4, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(CardScript.label("%s  %s" % [t.get("name", tid), "●".repeat(lv) + "○".repeat(top - lv)], 13, CardScript.TEXT, false))
	var now: String = UpgradesScript.effect_text(eff, UpgradesScript.value_at(t, lv)) if lv > 0 or eff == "rank_cap" else tr("sin mejora")
	var line: String = tr("%s Ahora: %s.") % [t.get("desc", ""), now]
	if lv < top:
		line += tr(" Siguiente: %s.") % UpgradesScript.effect_text(eff, UpgradesScript.value_at(t, lv + 1))
	info.add_child(CardScript.label(line, 12, CardScript.MUTED, true, 0.0))
	row.add_child(info)
	var b := Button.new()
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var cost: Dictionary = UpgradesScript.next_cost(GameState.building_levels, bid, tid)
	if cost.is_empty():
		b.text = tr("Al máximo")
		b.disabled = true
	else:
		b.text = tr("Mejorar — %d Reliq.%s + %d ₡") % [int(cost["reliquias"]), (tr(" + %d Frag.") % int(cost["fragmentos"])) if int(cost["fragmentos"]) > 0 else "", int(cost["colones"])]
		var why: String = GameState.upgrade_block_reason(bid, tid)
		b.disabled = why != ""
		b.tooltip_text = tr("%s, nivel %d\n%s") % [t.get("name", tid), lv + 1, why if why != "" else tr("Pasa a: %s.") % UpgradesScript.effect_text(eff, UpgradesScript.value_at(t, lv + 1))]
		b.pressed.connect(func(): _act("upgrade", func(): return GameState.buy_upgrade(bid, tid)))
	row.add_child(b)
	return panel


func _refresh_clinic_page() -> void:
	for c in _clinic_box.get_children():
		c.queue_free()
	var closed: bool = TownEventsScript.is_closed(GameState.active_event(), "clinica")
	_clinic_box.add_child(CardScript.label(tr("Cerrada esta semana.") if closed else
		(tr("Un rasgo malo y uno bueno por semana") if int(GameState.upgrade_effect("clinica", "extra_treatments")) == 0 else
			tr("Hasta %d rasgos malos y %d buenos por semana (Sala de Pacientes)") % [1 + int(GameState.upgrade_effect("clinica", "extra_treatments")), 1 + int(GameState.upgrade_effect("clinica", "extra_treatments"))])
			+ tr("; las enfermedades, cuando sea. Cada tratamiento deja al héroe aquí el resto de la semana."),
		13, CardScript.BAD if closed else CardScript.MUTED, true, 0.0))
	for h in GameState.roster:
		_add_clinic_button(h, closed)


## One card row per hero, like the Terminal's (owner 2026-11-19): portrait, name, class
## and resolve; PV and stress; the quirk badges (hover: what each does); "Tratar" opens
## the hero's Clínica card.
func _add_clinic_button(h: Dictionary, closed: bool = false) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CardScript.flat(Color(0.1, 0.075, 0.06), Color(0.5, 0.38, 0.22, 0.7), 1, 4, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var head: Control = HeroCardScript.header(h, 56.0)
	head.custom_minimum_size = Vector2(230, 0)
	row.add_child(head)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	var qs: Array = QuirksScript.of(h)
	var stay: String = tr(" · en la Clínica esta semana") if GameState.in_clinic(h) else ""
	info.add_child(CardScript.label(tr("PV %d/%d · Estrés %d%s") % [int(h.get("hp", 0)), int(h.get("hp_max", 0)), int(h.get("stress", 0)), stay], 13, CardScript.TEXT, false))
	if qs.is_empty():
		info.add_child(CardScript.label(tr("Sin rasgos ni enfermedades."), 12, CardScript.MUTED, false))
	else:
		info.add_child(HeroCardScript.quirk_chips(h))
	row.add_child(info)
	var b := Button.new()
	b.text = tr("Tratar\n(%d)") % qs.size()
	b.custom_minimum_size = Vector2(110, 0)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = qs.is_empty() or closed
	b.tooltip_text = tr("Clínica de Espantos — cerrada esta semana") if closed else (tr("Clínica de Espantos\nQuitar rasgos malos, fijar o quitar los buenos y curar enfermedades de %s.") % h.get("name", "?"))
	b.pressed.connect(_show_clinic.bind(h))
	row.add_child(b)
	panel.set_meta("treat", b)
	_clinic_box.add_child(panel)


## The Clínica card for one hero (P3-06, restyled P4-15): hero header, then one row per
## quirk grouped by kind, each with its effects and the treatments it allows.
func _show_clinic(h: Dictionary) -> void:
	var made: Array = _card_dialog(tr("Clínica de Espantos — %s") % h.get("name", "?"), 600.0)
	var dlg: AcceptDialog = made[0]
	var col: VBoxContainer = made[1]
	dlg.ok_button_text = tr("Cerrar")
	col.add_child(HeroCardScript.header(h, 64.0))
	var stay: String = tr("%s pasa esta semana en la Clínica.") % h.get("name", "?") if GameState.in_clinic(h) else \
		tr("Cada tratamiento deja a %s en la Clínica el resto de la semana (no sale de expedición).") % h.get("name", "?")
	col.add_child(CardScript.label(stay, 12, CardScript.HINT, true, 576.0))
	col.add_child(CardScript.label(tr("Por semana: un tratamiento de rasgos malos y uno de rasgos buenos; las enfermedades, cuando sea. Precios según la resolución."), 12, CardScript.MUTED, true, 576.0))
	var opts: Array = GameState.clinic_options(h)
	if opts.is_empty():
		col.add_child(CardScript.rule())
		col.add_child(CardScript.label(tr("%s no tiene rasgos ni enfermedades.") % h.get("name", "?"), 14, CardScript.TEXT, false))
	# Long lists scroll inside the card so the dialog always fits the screen.
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if opts.size() > 3:
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(600, 400)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		list.custom_minimum_size = Vector2(584, 0)
		scroll.add_child(list)
		col.add_child(scroll)
	else:
		col.add_child(list)
	for kind in ["disease", "negative", "positive"]:
		var group: Array = opts.filter(func(o): return str(o["kind"]) == kind)
		if group.is_empty():
			continue
		list.add_child(CardScript.rule())
		list.add_child(CardScript.section({"disease": tr("Enfermedades"), "negative": tr("Rasgos malos"), "positive": tr("Rasgos buenos")}[kind]))
		for o in group:
			list.add_child(_clinic_row(dlg, h, o))
	add_child(dlg)
	_popup_card(dlg)


## One quirk in the Clínica: coloured edge, name + tag, description, effects, buttons.
func _clinic_row(dlg: AcceptDialog, h: Dictionary, o: Dictionary) -> Control:
	var hue: Color = HeroCardScript.QUIRK_COLORS.get(str(o["kind"]), CardScript.MUTED)
	var panel := PanelContainer.new()
	var box := CardScript.flat(Color(0.11, 0.085, 0.07), Color(hue, 0.5), 1, 4, 8)
	box.border_width_left = 4
	box.border_color = hue
	panel.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	var nm := CardScript.title_label(str(o["name"]), 15, 0.0)
	nm.add_theme_color_override("font_color", hue.lightened(0.35))
	name_row.add_child(nm)
	name_row.add_child(CardScript.chip(I18n.t(str(HeroCardScript.QUIRK_TAGS.get(str(o["kind"]), ""))), hue, 10, HeroCardScript.quirk_mark(str(o["kind"]))))
	if bool(o["locked"]):
		name_row.add_child(CardScript.chip(tr("Fijado"), CardScript.GOLD.darkened(0.2)))
	info.add_child(name_row)
	info.add_child(CardScript.label(str(o["desc"]), 12, CardScript.MUTED, true, 340.0))
	info.add_child(CardScript.bullet_list(str(o["effects"]).split(", "), true))
	row.add_child(info)
	var acts := VBoxContainer.new()
	acts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	acts.add_theme_constant_override("separation", 4)
	for a in o["actions"]:
		var b := Button.new()
		b.text = str(a["label"])
		b.custom_minimum_size = Vector2(150, 0)
		b.disabled = not bool(a["enabled"])
		b.tooltip_text = str(a["reason"]) if not bool(a["enabled"]) else "%s\n%s" % [a["label"], tr("Se queda la semana en la Clínica.")]
		var qid: String = str(o["id"])
		var act: String = str(a["action"])
		b.pressed.connect(func():
			dlg.hide()
			_act("heal_town", func(): return GameState.clinic_treat(h, qid, act))
		)
		acts.add_child(b)
		if not bool(a["enabled"]):
			acts.add_child(CardScript.label(str(a["reason"]), 11, CardScript.BAD, true, 150.0))
	row.add_child(acts)
	return panel


## A themed dialog with a card column inside (P4-15). Returns [dialog, column].
func _card_dialog(title: String, width: float = 520.0, confirm: bool = false) -> Array:
	var dlg: AcceptDialog = ConfirmationDialog.new() if confirm else AcceptDialog.new()
	dlg.title = title
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(width, 0)
	col.add_theme_constant_override("separation", 8)
	dlg.add_child(col)
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free()
	)
	return [dlg, col]


## A click anywhere outside the dialog closes it (owner 2026-11-21: hero sheets). A popup
## window sends close_requested on an outside click, which an AcceptDialog answers by hiding.
func _close_on_outside_click(dlg: AcceptDialog) -> void:
	dlg.exclusive = false
	dlg.popup_window = true


## Autowrapped labels report a huge height on the first pass: size to content after layout.
func _popup_card(dlg: AcceptDialog) -> void:
	dlg.popup_centered()
	await get_tree().process_frame
	if is_instance_valid(dlg):
		dlg.reset_size()
		dlg.popup_centered()


## Card shown when hovering an Iglesia/Cantina activity.
func _activity_card(b: Dictionary, a: Dictionary, price: int, rel: Array, used: int, cap: int, why: String) -> Control:
	var made: Array = CardScript.new_card()
	var col: VBoxContainer = made[1]
	var hue: Color = Color(0.45, 0.58, 0.78) if str(b.get("id", "")) == "iglesia" else Color(0.82, 0.6, 0.3)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var t := CardScript.title_label(str(a.get("name", "")), 17, 0.0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(CardScript.chip(str(b.get("name", "")), hue))
	col.add_child(head)
	col.add_child(CardScript.label(str(a.get("text", "")), 13, CardScript.MUTED))
	col.add_child(CardScript.rule())
	col.add_child(CardScript.bullet_list([
		tr("Quita %d–%d de estrés al terminar la semana") % [int(rel[0]), int(rel[1])],
		tr("Le quita el Quebranto"),
		tr("No sale de expedición esta semana"),
		tr("Cupos: %d de %d ocupados") % [used, cap],
	]))
	var fx: Array = a.get("side_effects", [])
	if not fx.is_empty():
		col.add_child(CardScript.section(tr("Puede pasar (%d%%)") % int(round(float(a.get("side_chance", 0)) * 100.0))))
		var names: PackedStringArray = PackedStringArray()
		for s in fx:
			names.append(_side_effect_name(s))
		col.add_child(CardScript.label(", ".join(names), 12, CardScript.TEXT))
	col.add_child(CardScript.rule())
	col.add_child(CardScript.label(tr("Cuesta %s") % (tr("gratis") if price == 0 else "%d ₡" % price), 14, CardScript.GOLD, false))
	if why != "":
		col.add_child(CardScript.label(why, 12, CardScript.BAD))
	else:
		col.add_child(CardScript.label(tr("Clic para mandarlo esta semana."), 12, CardScript.HINT))
	return made[0]


static func _side_effect_name(s: Dictionary) -> String:
	match str(s.get("kind", "")):
		"buff":
			return I18n.t("%s (bueno)") % s.get("name", "")
		"debuff":
			return I18n.t("%s (malo)") % s.get("name", "")
		"lose_colones":
			return I18n.t("pierde plata")
		"gain_colones":
			return I18n.t("gana plata")
		"lose_item":
			return I18n.t("empeña algo")
		"extra_week":
			return I18n.t("una semana más")
		"stress":
			return I18n.t("más estrés")
	return str(s.get("kind", ""))

# --- Equipment (drag from the alforja onto a slot; click a slot to unequip) ---------

func _refresh_equipment() -> void:
	if _selected.is_empty() or not GameState.roster.has(_selected):
		_selected = GameState.roster[0] if not GameState.roster.is_empty() else {}
	_equip_title.text = Gamepad.say(tr("Arrastre armas, armaduras y accesorios desde la alforja (a la derecha) hasta un espacio, o haga clic en la pieza en la alforja. Clic en un espacio para quitarla. En expedición no se cambia el equipo en plena pelea."),
		tr("A en un espacio vacío escoge de la alforja lo que le sirve; A en una pieza la quita, y X deja cambiarla. En expedición no se cambia el equipo en plena pelea."))
	var pack_title: Label = $Right/VBox/PackTitle
	if _selling():
		pack_title.text = Gamepad.say(tr("Vendiendo: clic en un artículo (mitad de precio)"), tr("Vendiendo: A en un artículo (mitad de precio)"))
		pack_title.add_theme_color_override("font_color", Color(1, 0.7, 0.45))
	else:
		pack_title.text = tr("Alforja (%d/%d espacios)") % [GameState.inventory.size(), GameState.inventory_slots()]
		pack_title.remove_theme_color_override("font_color")
	for es in _equip_slots:
		es.show_hero(_selected)
	for c in _pack_grid.get_children():
		c.queue_free()
	for k in GameState.inventory_slots():
		var b = InventorySlotScript.new()
		if k < GameState.inventory.size():
			b.setup(str(GameState.inventory[k]["id"]), int(GameState.inventory[k]["qty"]))
			b.used.connect(func(id: String):
				if _selling():
					_act("sell", func(): return GameState.sell_item(id, _sell_shop()))
				elif GameState.is_equipment(id) and not _selected.is_empty():
					_act("equip", func(): return GameState.equip(_selected, id))
			)
			if _selling():
				b.modulate = Color(1, 0.85, 0.6)
		else:
			b.setup("", 0)
		b.custom_minimum_size = PACK_SLOT
		_pack_grid.add_child(b)


# --- Casa Comunal de Oficios (skill ranks) -------------------------------------------

## The selected hero's 4 skills brought (P3-17: slot 1 is the class's basic attack), each with
## "Rango N — X ₡" to train the next rank; below, the class's other skills: "Aprender — X ₡"
## (learned once) or, once known, "Llevar…" to swap it in for free and its own rank button.
func _refresh_skills() -> void:
	for c in _skills_row.get_children():
		c.queue_free()
	var more: VBoxContainer = _skills_more_box()
	for c in more.get_children():
		c.name = "Gone%d" % c.get_index()  # so the new box can take its name this frame
		c.queue_free()
	if _selected.is_empty():
		_skills_title.text = tr("Casa Comunal de Oficios")
		return
	_skills_title.text = tr("Las 4 habilidades que lleva")
	var h: Dictionary = _selected
	var ids: Array = h.get("skill_ids", [])
	for k in ids.size():
		var col: VBoxContainer = _skill_column(h, str(ids[k]), true)
		if col == null:
			continue
		col.add_child(_skill_rank_button(h, str(ids[k])))
		_skills_row.add_child(col)
	var t: Dictionary = GameState.hero_template(h)
	var others: Array = SkillLoadoutScript.class_skills(t).filter(func(sid): return not ids.has(sid))
	_add_spec_box(more, h)
	if others.is_empty():
		return
	more.add_child(CardScript.section(tr("Otras habilidades del oficio — lleva 4; cambiarlas es gratis en el pueblo")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	more.add_child(row)
	for sid in others:
		var known: bool = SkillLoadoutScript.knows(h, str(sid))
		var col: VBoxContainer = _skill_column(h, str(sid), known)
		if col == null:
			continue
		if known:
			col.add_child(_skill_bring_button(h, str(sid)))
			col.add_child(_skill_rank_button(h, str(sid)))
		else:
			col.add_child(_skill_learn_button(h, str(sid)))
		row.add_child(col)


## P9-31: the class's two paths, under the skills; choosing one asks first.
func _add_spec_box(more: VBoxContainer, h: Dictionary) -> void:
	var box = SpecBoxScript.new()
	box.name = "SpecBox"
	more.add_child(box)
	box.show_hero(h)
	box.picked.connect(func(p: Dictionary):
		var made: Array = _card_dialog(tr("El camino de %s") % h.get("name", "?"), 460.0, true)
		var dlg: ConfirmationDialog = made[0]
		made[1].add_child(SpecBoxScript.confirm_body(h, p))
		dlg.name = "SpecConfirm"
		dlg.ok_button_text = tr("Tomar este camino")
		dlg.cancel_button_text = tr("Cancelar")
		dlg.confirmed.connect(func(): _act("skill_learn", func(): return GameState.choose_spec(h, str(p["id"]))))
		add_child(dlg)
		_popup_card(dlg)
	)


## The Casa Comunal box under the 4 brought skills (made once, kept above the Mejoras).
func _skills_more_box() -> VBoxContainer:
	var page: Node = _skills_row.get_parent()
	var box: VBoxContainer = page.get_node_or_null("SkillsMore")
	if box == null:
		box = VBoxContainer.new()
		box.name = "SkillsMore"
		box.add_theme_constant_override("separation", 4)
		page.add_child(box)
		page.move_child(box, _skills_row.get_index() + 1)
	return box


## Icon (rank pips; dimmed while not learned), name, and the slot it is in.
func _skill_column(h: Dictionary, sid: String, known: bool) -> VBoxContainer:
	var sk: Dictionary = GameState.hero_skill(h, sid)
	if sk.is_empty():
		return null
	var rank: int = int(sk.get("rank", 1))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	col.set_meta("skill_id", sid)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	var icon = SkillButtonScript.new()
	icon.setup(sid, SkillButtonScript.SkillIconScript.kind_of(sk), tr("%s (rango %d)") % [sk.get("name", sid), rank],
		SkillButtonScript.body_for(sk), rank if known else 0, SkillRanksScript.max_rank())
	if not known:
		icon.modulate = Color(1, 1, 1, 0.45)
	top.add_child(icon)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # a name on three lines must not stretch it
	var nm := Label.new()
	var slot: int = (h.get("skill_ids", []) as Array).find(sid)
	nm.text = str(sk.get("name", sid)) + (tr("\n(básico, siempre va)") if slot == 0 else "")
	CardScript.set_font_size(nm, 12)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.custom_minimum_size = Vector2(60, 0)
	if not known:
		nm.add_theme_color_override("font_color", CardScript.MUTED)
	top.add_child(nm)
	col.add_child(top)
	return col


func _skill_rank_button(h: Dictionary, sid: String) -> Button:
	var sk: Dictionary = GameState.hero_skill(h, sid)
	var rank: int = int(sk.get("rank", 1))
	var buy := Button.new()
	CardScript.set_font_size(buy, 12)
	buy.clip_text = true
	var why: String = GameState.skill_rank_block_reason(h, sid)
	if rank >= SkillRanksScript.max_rank():
		buy.text = tr("Rango máx.")
		buy.disabled = true
		buy.tooltip_text = tr("%s ya está en el rango más alto.") % sk.get("name", sid)
		return buy
	var cost: int = GameState.skill_rank_cost(h, sid)
	var need: int = SkillRanksScript.min_resolve_for(rank + 1)
	# Disabled buttons may not show a tooltip, so the resolve gate is in the label itself.
	if int(h.get("resolve_level", 0)) < need:
		buy.text = tr("Rango %d: Resolución %d") % [rank + 1, need]
	elif rank >= GameState.skill_rank_cap():
		buy.text = tr("Rango %d: Maestría") % (rank + 1)
	else:
		buy.text = tr("Rango %d — %s") % [rank + 1, tr("gratis") if cost == 0 else "%d ₡" % cost]
	buy.disabled = why != ""
	var gain: PackedStringArray = SkillRanksScript.preview_lines(GameState.base_skill(h, sid), rank)
	var lines: PackedStringArray = PackedStringArray([tr("Entrenar %s al rango %d") % [sk.get("name", sid), rank + 1]])
	if not gain.is_empty():
		lines.append(tr("Al subir: %s") % [", ".join(gain)])
	if why != "":
		lines.append(why)
	buy.tooltip_text = "\n".join(lines)
	buy.pressed.connect(func(): _act("skill_learn", func(): return GameState.buy_skill_rank(h, sid)))
	return buy


## "Aprender — X ₡" for a class skill the hero doesn't know yet (P3-17).
func _skill_learn_button(h: Dictionary, sid: String) -> Button:
	var sk: Dictionary = GameState.get_skill(sid)
	var b := Button.new()
	CardScript.set_font_size(b, 12)
	b.clip_text = true
	b.set_meta("learn", sid)
	var cost: int = GameState.skill_learn_cost(h)
	var why: String = GameState.skill_learn_block_reason(h, sid)
	b.text = tr("Aprender — %d ₡") % cost
	b.disabled = why != ""
	b.tooltip_text = tr("Aprender %s\n%s%s") % [sk.get("name", sid), tr("Una sola vez: después la puede llevar en vez de otra, gratis."),
		("\n" + why) if why != "" else ""]
	b.pressed.connect(func(): _act("skill_learn", func(): return GameState.learn_skill(h, sid)))
	return b


## "Llevar…": a menu of the 3 skills it could replace (the basic attack stays) (P3-17).
func _skill_bring_button(h: Dictionary, sid: String) -> Button:
	var b := MenuButton.new()
	b.flat = false
	CardScript.set_font_size(b, 12)
	b.text = tr("Llevar…")
	b.set_meta("bring", sid)
	b.tooltip_text = tr("Llevar %s en vez de otra habilidad (gratis, solo en el pueblo).") % GameState.get_skill(sid).get("name", sid)
	var menu: PopupMenu = b.get_popup()
	var ids: Array = h.get("skill_ids", [])
	for slot in range(1, ids.size()):
		var why: String = GameState.skill_slot_block_reason(h, slot, sid)
		menu.add_item(tr("En vez de %s") % GameState.get_skill(str(ids[slot])).get("name", ids[slot]), slot)
		var idx: int = menu.get_item_count() - 1
		menu.set_item_disabled(idx, why != "")
		if why != "":
			menu.set_item_tooltip(idx, why)
	b.disabled = range(1, ids.size()).all(func(sl): return GameState.skill_slot_block_reason(h, sl, sid) != "")
	menu.id_pressed.connect(func(slot): _act("ui_page", func(): return GameState.set_skill_slot(h, int(slot), sid)))
	return b


func _can_drop_sell(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and str(data.get("kind", "")) == "item"


func _drop_sell(_at: Vector2, data: Variant, shop: String = "pulperia") -> void:
	_act("sell", func(): return GameState.sell_item(str(data.get("id", "")), shop))


# --- Terminal de Buses ------------------------------------------------------------

## One card row per candidate (owner 2026-11-19: the info in the row, not in a tooltip):
## portrait, name, class and resolve; stats and ideal positions; skill icons (hover for each
## skill); quirks; and the hire button on the right.
func _refresh_recruits() -> void:
	for c in _recruit_box.get_children():
		c.queue_free()
	if GameState.recruit_pool.is_empty():
		var l := Label.new()
		l.text = tr("No hay más candidatos esta semana.")
		_recruit_box.add_child(l)
	var closed: bool = TownEventsScript.is_closed(GameState.active_event(), "terminal")
	for i in GameState.recruit_pool.size():
		_recruit_box.add_child(_recruit_row(i, GameState.recruit_pool[i], closed))
	_refresh_locked_classes()


## P6-24: the classes that don't come to the terminal yet, and what brings each one.
func _refresh_locked_classes() -> void:
	var v: VBoxContainer = _locked_box
	for c in v.get_children():
		c.queue_free()
	var locked: Array = GameState.locked_classes()
	if locked.is_empty():
		return
	v.add_child(CardScript.rule())
	v.add_child(CardScript.section(tr("Todavía no llegan en el bus (%d)") % locked.size()))
	for c in locked:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(CardScript.label(str(c["name"]), 14, CardScript.GOLD, false))
		var why := CardScript.label(str(c["reason"]), 14, CardScript.MUTED, false)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(why)
		v.add_child(row)


func _recruit_row(i: int, h: Dictionary, closed: bool) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CardScript.flat(Color(0.1, 0.075, 0.06), Color(0.5, 0.38, 0.22, 0.7), 1, 4, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var head: Control = HeroCardScript.header(h, 56.0)
	head.custom_minimum_size = Vector2(230, 0)
	row.add_child(head)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	var ideal: Array = GameState.get_hero_template(str(h.get("hero_id", ""))).get("ranks", [])
	info.add_child(CardScript.label(tr("PV %d · Vel %d · Prot %d%% · Posiciones %s") % [int(h.get("hp_max", 0)), int(h.get("speed", 0)),
		int(h.get("prot", 0)), FormationScript.ranks_text(ideal) if not ideal.is_empty() else "1–4"], 13, CardScript.TEXT, false))
	var skills := HBoxContainer.new()
	skills.add_theme_constant_override("separation", 4)
	var names: PackedStringArray = PackedStringArray()
	for sid in h.get("skill_ids", []):
		var sk: Dictionary = GameState.hero_skill(h, str(sid))
		if sk.is_empty():
			continue
		var icon = SkillButtonScript.new()
		icon.setup(str(sid), SkillButtonScript.SkillIconScript.kind_of(sk), tr("%s (rango %d)") % [sk.get("name", sid), int(sk.get("rank", 1))],
			SkillButtonScript.body_for(sk), int(sk.get("rank", 1)), SkillRanksScript.max_rank())
		icon.custom_minimum_size = Vector2(36, 36)
		skills.add_child(icon)
		names.append(str(sk.get("name", sid)))
	info.add_child(skills)
	info.add_child(CardScript.label(" · ".join(names), 12, CardScript.MUTED, true, 0.0))
	if not QuirksScript.of(h).is_empty():
		info.add_child(HeroCardScript.quirk_chips(h))
	row.add_child(info)
	var price: int = GameState.hire_cost(h)
	var full: bool = GameState.roster.size() >= GameState.roster_cap()
	var hire := Button.new()
	hire.text = tr("Contratar\n%s") % (tr("gratis") if price == 0 else "%d ₡" % price)
	hire.custom_minimum_size = Vector2(120, 0)
	hire.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hire.disabled = GameState.colones < price or full or closed
	hire.tooltip_text = "" if not hire.disabled else (tr("La terminal está cerrada esta semana.") if closed
		else (tr("No hay más camas en la hacienda.") if full else tr("No alcanza la plata.")))
	hire.pressed.connect(func(): _act("hire", func(): return GameState.hire_recruit(i)))
	row.add_child(hire)
	panel.set_meta("hire", hire)
	return panel


# --- Roster, party and EBAIS --------------------------------------------------------

func _refresh_roster() -> void:
	for c in _roster_list.get_children():
		c.queue_free()
	_roster_title.text = tr("Héroes %d/%d · cuadrilla %d/%d") % [
		GameState.roster.size(), GameState.roster_cap(), GameState.party.size(), GameState.PARTY_SIZE]
	_roster_title.tooltip_text = tr("Cuadrilla en orden de posición: 1 = adelante. Use ↑ ↓ para cambiar el orden.")
	_roster_title.mouse_filter = Control.MOUSE_FILTER_PASS
	# Party first (rank order), then the rest.
	var ordered: Array = GameState.party.duplicate()
	for h in GameState.roster:
		if not GameState.is_in_party(h):
			ordered.append(h)
	for h in ordered:
		_roster_list.add_child(_roster_row(h))


## Two lines (P4-17, the roster panel is narrow): portrait + name and numbers, then the
## buttons (EBAIS, order, party, dismiss). The card on hover has everything else.
## What a click on a roster row does: the full sheet in the town view, else pick the hero
## for the open building.
func _roster_click_hint() -> String:
	return Gamepad.say(tr("Clic para ver su ficha completa."), tr("A para ver su ficha completa.")) if _open_building == "" else tr("Clic para elegirlo en este edificio.")


## Resistances in the hero sheet: icon + name + % per category, with a tooltip saying what
## each one protects against (desc in data/statuses.json resist_categories).
func _resist_grid(h: Dictionary) -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	for cat in StatusEffectsScript.resist_categories():
		var id: String = str(cat.get("id", ""))
		var v: int = StatusEffectsScript.resist_value(h, id)
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 6)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.tooltip_text = "%s — %s\n%s" % [cat.get("name", id), tr("Inmune") if v >= 100 else "%d%%" % v, cat.get("desc", "")]
		var tex: Texture2D = GameState.load_texture("res://assets/status/%s.png" % str(cat.get("icon", id)))
		if tex != null:
			var icon := TextureRect.new()
			icon.texture = tex
			icon.custom_minimum_size = Vector2(20, 20)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(icon)
		else:
			var d: Dictionary = StatusEffectsScript.def(id)
			var badge := CardScript.chip(str(cat.get("letter", d.get("letter", "?"))), Color(str(cat.get("color", d.get("color", "#777777")))))
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(badge)
		cell.add_child(CardScript.label(str(cat.get("name", id)), 12, CardScript.MUTED, false))
		cell.add_child(CardScript.label(tr("Inmune") if v >= 100 else "%d%%" % v, 12, Color(0.53, 0.67, 1.0) if v >= 100 else CardScript.TEXT, false))
		grid.add_child(cell)
	return grid


## The hero's full sheet (owner 2026-11-19), opened by clicking a roster row while no building
## is open: big portrait, state, every stat, resistances, equipment (item cards on hover),
## the four skills with their rank (skill cards on hover), quirks with what they do, and the
## expedition record.
func _show_hero_sheet(h: Dictionary) -> void:
	var made: Array = _card_dialog(tr("Ficha de %s") % h.get("name", "?"), 620.0)
	var dlg: AcceptDialog = made[0]
	var outer: VBoxContainer = made[1]
	dlg.ok_button_text = tr("Cerrar")
	_close_on_outside_click(dlg)
	var scroll := ScrollContainer.new()
	scroll.name = "SheetScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(620, 560)
	outer.add_child(scroll)
	var col := VBoxContainer.new()
	col.name = "Sheet"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)
	var CW: float = 590.0
	# Portrait, name, class, resolve and state.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.add_child(CardScript.picture(HeroCardScript.portrait_path(h), 150.0))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 4)
	var nm = HeroNameRowScript.new()  # P9-32: the name, with a pencil to change it
	nm.setup(h, 22)
	nm.name_changed.connect(func(msg: String):
		dlg.title = tr("Ficha de %s") % h.get("name", "?")
		_say(msg)
	)
	titles.add_child(nm)
	titles.add_child(CardScript.label(str(h.get("class_name", "")), 15, CardScript.MUTED, false))
	var lvl: int = int(h.get("resolve_level", 0))
	var pr: Dictionary = ResolveSystemScript.progress(h)
	var xp: String = tr("máxima") if lvl >= ResolveSystemScript.MAX_LEVEL else tr("%d/%d XP para la siguiente") % [int(pr["current"]), int(pr["needed"])]
	titles.add_child(CardScript.label(tr("Resolución %d · %s (%s)") % [lvl, ResolveSystemScript.level_name(lvl), xp], 13, CardScript.TEXT, false))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 3)
	var aff: String = str(h.get("affliction_id", ""))
	if aff != "":
		chips.add_child(CardScript.chip(tr("Quebranto: %s") % StressSystemScript.affliction_name(aff), Color(0.82, 0.32, 0.28), 11))
	elif str(h.get("virtud_id", "")) != "":
		chips.add_child(CardScript.chip(tr("Virtud: %s") % StressSystemScript.virtud_name(str(h["virtud_id"])), Color(0.45, 0.72, 0.4), 11))
	if GameState.is_in_party(h):
		chips.add_child(CardScript.chip(tr("Cuadrilla · posición %d") % (GameState.party.find(h) + 1), Color(0.72, 0.56, 0.3), 11))
	for extra_chip in [SpecBoxScript.chip(h), QuestCardScript.chip(h)]:
		if extra_chip != null:
			chips.add_child(extra_chip)
	if GameState.busy_place(h) != "":
		chips.add_child(CardScript.chip(tr("Esta semana en %s") % GameState.busy_place(h), Color(0.5, 0.55, 0.7), 11))
	titles.add_child(chips)
	var ideal: Array = GameState.get_hero_template(str(h.get("hero_id", ""))).get("ranks", [])
	titles.add_child(CardScript.label(tr("Posiciones ideales en combate: %s") % (FormationScript.ranks_text(ideal) if not ideal.is_empty() else "1–4"), 12, CardScript.MUTED, false))
	top.add_child(titles)
	col.add_child(top)
	col.add_child(CardScript.rule())
	var story: Control = QuestCardScript.sheet_section(self, dlg, h)  # P9-30
	if story != null:
		col.add_child(story)
		col.add_child(CardScript.rule())
	# Stats.
	col.add_child(CardScript.section(tr("Estadísticas")))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	var stat_rows: Array = [  # i18n (labels; translated below)
		["PV", "%d/%d" % [int(h.get("hp", 0)), int(h.get("hp_max", 0))]],
		["Estrés", "%d/200" % int(h.get("stress", 0))],
		["Velocidad", str(int(h.get("speed", 0)))],
		["Precisión", str(int(h.get("accuracy", 0)))],
		["Esquiva", str(int(h.get("dodge", 0)))],
		["Crítico", "%d%%" % int(h.get("crit", 0))],
		["Protección", "%d%%" % int(h.get("prot", 0))],
		["Daño extra", "%+d" % int(h.get("dmg_bonus", 0))],
		["Resist. estrés", "%d%%" % int(h.get("stress_resist", 0))],
	]
	if str(h.get("element", "")) != "":
		stat_rows.append(["Arma de", I18n.t(str(GameState.ELEMENT_NAMES.get(str(h["element"]), h["element"])))])  # i18n
	for r in stat_rows:
		# P7-04: name and number both explain the stat on hover.
		for cell in [CardScript.label(tr(str(r[0])), 13, CardScript.MUTED, false), CardScript.label(str(r[1]), 13, CardScript.TEXT, false)]:
			cell.tooltip_text = "%s\n%s" % [tr(str(r[0])), tr(str(STAT_TIPS.get(str(r[0]), "")))]
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
			grid.add_child(cell)
	col.add_child(grid)
	# Resistances (status) and elements from equipment.
	col.add_child(CardScript.section(tr("Resistencias")))
	col.add_child(_resist_grid(h))
	var el: PackedStringArray = PackedStringArray()
	var rs = h.get("resist", {})
	if rs is Dictionary:
		for e in rs:
			el.append("%s ×%s" % [I18n.t(str(GameState.ELEMENT_NAMES.get(str(e), e))), String.num(float(rs[e]), 2)])
	if not el.is_empty():
		col.add_child(CardScript.label(tr("Elementos: %s") % [" · ".join(el)], 12, CardScript.TEXT, true, CW))
	col.add_child(CardScript.rule())
	# Equipment.
	col.add_child(CardScript.section(tr("Equipo")))
	var eq_row := HBoxContainer.new()
	eq_row.add_theme_constant_override("separation", 8)
	var eq = h.get("equipment", {})
	var slot_names := {"weapon": tr("Arma"), "armor": tr("Armadura"), "accessory1": tr("Accesorio"), "accessory2": tr("Accesorio")}
	for slot in GameState.EQUIP_SLOTS:
		var id: String = str(eq.get(slot, "")) if eq is Dictionary else ""
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(138, 0)
		box.add_theme_constant_override("separation", 2)
		box.add_child(CardScript.label(str(slot_names.get(slot, slot)), 11, CardScript.HINT, false))
		if id == "":
			box.add_child(CardScript.label(tr("— vacío —"), 12, CardScript.MUTED, false))
		else:
			var tile = ItemHoverScript.new()
			tile.setup(id)
			var tr := HBoxContainer.new()
			tr.add_theme_constant_override("separation", 6)
			tr.add_child(CardScript.picture("res://assets/items/%s.png" % id, 40.0))
			tr.add_child(CardScript.label(str(GameState.get_item(id).get("name", id)), 12, CardScript.TEXT, true, 84.0))
			tile.add_child(tr)
			box.add_child(tile)
		eq_row.add_child(box)
	col.add_child(eq_row)
	col.add_child(CardScript.rule())
	# Skills: icon (card on hover) with rank pips, then name and what it does.
	col.add_child(CardScript.section(tr("Habilidades")))
	for sid in h.get("skill_ids", []):
		var sk: Dictionary = GameState.hero_skill(h, str(sid))
		if sk.is_empty():
			continue
		var rank: int = int(sk.get("rank", 1))
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 10)
		var icon = SkillButtonScript.new()
		icon.setup(str(sid), SkillButtonScript.SkillIconScript.kind_of(sk), tr("%s (rango %d)") % [sk.get("name", sid), rank],
			SkillButtonScript.body_for(sk), rank, SkillRanksScript.max_rank())
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		srow.add_child(icon)
		var stext := VBoxContainer.new()
		stext.add_theme_constant_override("separation", 1)
		stext.add_child(CardScript.label(tr("%s · rango %d/%d") % [sk.get("name", sid), rank, SkillRanksScript.max_rank()], 14, CardScript.GOLD, false))
		var body: PackedStringArray = SkillButtonScript.body_for(sk).split("\n")
		for line in body:
			stext.add_child(CardScript.label(line, 12, CardScript.TEXT if line == body[body.size() - 1] else CardScript.MUTED, true, 520.0))
		srow.add_child(stext)
		col.add_child(srow)
	# P3-17: the class's other skills, known (left at home) and still to learn.
	var tmpl: Dictionary = GameState.hero_template(h)
	var home: Array = SkillLoadoutScript.benched(h, tmpl).map(func(id): return str(GameState.get_skill(str(id)).get("name", id)))
	var to_learn: Array = SkillLoadoutScript.learnable(h, tmpl).map(func(id): return str(GameState.get_skill(str(id)).get("name", id)))
	if not home.is_empty():
		col.add_child(CardScript.label(tr("También sabe (no la lleva): %s") % ", ".join(home), 12, CardScript.TEXT, true, 560.0))
	if not to_learn.is_empty():
		col.add_child(CardScript.label(tr("Se aprende en la Casa Comunal: %s") % ", ".join(to_learn), 12, CardScript.MUTED, true, 560.0))
	# P9-31: the path of their class.
	var spec: Dictionary = SpecializationsScript.of(h)
	if not spec.is_empty():
		col.add_child(CardScript.section(tr("Camino del oficio")))
		col.add_child(SpecBoxScript.path_card(h, spec))
	col.add_child(CardScript.rule())
	# Quirks: badge (tooltip) and the flavour + effect written out.
	col.add_child(CardScript.section(tr("Rasgos y enfermedades")))
	var qs: Array = QuirksScript.of(h)
	if qs.is_empty():
		col.add_child(CardScript.label(tr("Ninguno."), 12, CardScript.MUTED, false))
	for e in qs:
		var q: Dictionary = QuirksScript.get_quirk(str(e["id"]))
		var qrow := HBoxContainer.new()
		qrow.add_theme_constant_override("separation", 8)
		var chip: Control = CardScript.chip(str(q.get("name", "")) + (tr(" · fijado") if bool(e.get("locked", false)) else ""),
			HeroCardScript.QUIRK_COLORS.get(str(q.get("kind", "")), CardScript.MUTED), 11, HeroCardScript.quirk_mark(str(q.get("kind", ""))))
		chip.tooltip_text = HeroCardScript.quirk_tooltip(str(e["id"]), bool(e.get("locked", false)))
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		qrow.add_child(chip)
		qrow.add_child(CardScript.label("%s — %s" % [q.get("desc", ""), QuirksScript.mods_text(str(e["id"]))], 12, CardScript.TEXT, true, 400.0))
		col.add_child(qrow)
	# P9-11c: compadres and pleitos, with what each one does.
	col.add_child(CardScript.rule())
	col.add_child(CardScript.section(tr("Vínculos")))
	var bonds: Array = GameState.bonds_of(h)
	if bonds.is_empty():
		col.add_child(CardScript.label(tr("Ninguno todavía: nacen peleando y acampando juntos."), 12, CardScript.MUTED, true, CW))
	for b in bonds:
		col.add_child(HeroCardScript.bond_chip(h, b, 11))
		col.add_child(CardScript.label(HeroCardScript.bond_text(str(b["kind"])), 12, CardScript.TEXT, true, CW))
	# Camp skills (fogata).
	var camp: Array = CampingSystemScript.hero_skills(h)
	if not camp.is_empty():
		col.add_child(CardScript.rule())
		col.add_child(CardScript.section(tr("Habilidades de fogata")))
		for cs in CampingSystemScript.shared_skills(h):
			col.add_child(CardScript.label(tr("◆ %s (%d pts.) — %s") % [cs.get("name", "?"), int(cs.get("cost", 0)), cs.get("desc", "")], 12, CardScript.TEXT, true, CW))
		col.add_child(CardScript.label(tr("De su oficio (en cada fogata le salen %d de las que conoce, al azar):") % GameState.camp_class_skills_per_camp(), 12, CardScript.MUTED, true, CW))
		var fx: String = CampingSystemScript.fixed_id(h)
		for cs in CampingSystemScript.class_pool(h):
			var k: bool = CampingSystemScript.knows(h, str(cs["id"]))
			var mark: String = tr(" · fija") if str(cs["id"]) == fx else ("" if k else tr(" · no la conoce (Guardabosques)"))
			col.add_child(CardScript.label(tr("%s %s (%d pts.)%s — %s") % ["◇" if k else "·", cs.get("name", "?"), int(cs.get("cost", 0)), mark, cs.get("desc", "")], 12, CardScript.TEXT if k else CardScript.MUTED, true, CW))
	if int(h.get("borde_checks", 0)) > 0:
		col.add_child(CardScript.label(tr("Ya sobrevivió %d golpe(s) de gracia en esta expedición.") % int(h["borde_checks"]), 12, CardScript.BAD, true, CW))
	add_child(dlg)
	_popup_card(dlg)


func _roster_row(h: Dictionary) -> Control:
	var outer := VBoxContainer.new()
	outer.set_meta("hero_uid", int(h.get("uid", 0)))
	outer.add_theme_constant_override("separation", 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	# Portrait | name and numbers over a small button line | ↑↓ stacked on the right (owner
	# 2026-11-19: the four party heroes fit the panel without scrolling).
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 0)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 4)
	var arrows := VBoxContainer.new()
	arrows.add_theme_constant_override("separation", 2)
	arrows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(44, 44)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var p: String = GameState.portrait_path(h)
	pic.texture = GameState.load_texture(p)
	CardScript.small_picture(pic)  # P7-10: no shimmer at 44 px
	pic.tooltip_text = "%s — %s" % [h.get("name", "?"), h.get("class_name", "")]
	row.add_child(pic)
	var info = CardButtonScript.new()
	info.flat = true
	info.alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CardScript.set_font_size(info, 13)
	if is_same(h, _selected):
		info.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	info.pressed.connect(func():
		# With no building open, a click opens the hero's full sheet (owner 2026-11-19).
		if _open_building == "":
			_selected = h
			_refresh()
			_show_hero_sheet(h)
			return
		if _open_building in EQUIP_PAGES:
			_equip_open = not (_equip_open and is_same(_selected, h))
		_selected = h
		_refresh()
	)
	var extra: String = ""
	var aff: String = str(h.get("affliction_id", ""))
	if aff != "":
		extra = tr(" · Quebranto: %s") % StressSystemScript.affliction_name(aff)
	elif str(h.get("virtud_id", "")) != "":
		extra = tr(" · Virtud: %s") % StressSystemScript.virtud_name(str(h["virtud_id"]))
	if GameState.quest_heroes().has(h):  # P9-30
		extra += tr(" · Tiene algo que contar")
	if GameState.in_clinic(h):
		extra += tr(" · En la Clínica esta semana")
	elif HubActivitiesScript.is_busy(h):
		extra += tr(" · En %s (%s)") % [HubActivitiesScript.building_name(str(h["busy"].get("building", ""))),
			HubActivitiesScript.booked(h).get("name", "?")]
	var in_party: bool = GameState.is_in_party(h)
	var rank: String = ""
	if in_party:
		rank = "%d. " % (GameState.party.find(h) + 1)
	var lvl: int = int(h.get("resolve_level", 0))
	var pr: Dictionary = ResolveSystemScript.progress(h)
	var xp: String = tr("máx.") if lvl >= ResolveSystemScript.MAX_LEVEL else tr("%d/%d XP") % [int(pr["current"]), int(pr["needed"])]
	var diff: Dictionary = GameState.selected_expedition()
	var warn: String = ""
	if ResolveSystemScript.refuses(h, diff):
		warn = tr(" ⚠ no va a %s") % diff.get("name", "")
	elif ResolveSystemScript.underlevel(h, diff) > 0:
		warn = tr(" ⚠ le falta resolución")
	# Formation (P1-03a): party order = battlefield position; warn outside the class's positions.
	var ideal: Array = GameState.get_hero_template(str(h.get("hero_id", ""))).get("ranks", [])
	var ideal_txt: String = FormationScript.ranks_text(ideal) if not ideal.is_empty() else "1–4"
	if in_party and not ideal.is_empty() and not ideal.map(func(x): return int(x)).has(GameState.party.find(h) + 1):
		warn += tr(" ⚠ fuera de posición (ideal %s)") % ideal_txt
	info.text = tr("%s%s — %s%s\nPV %d/%d · Estrés %d · Res. %d%s") % [
		rank, h.get("name", "?"), h.get("class_name", ""), extra,
		int(h.get("hp", 0)), int(h.get("hp_max", 0)), int(h.get("stress", 0)), lvl, warn]
	if warn != "":
		info.add_theme_color_override("font_color", Color(1, 0.9, 0.55) if is_same(h, _selected) else Color(0.95, 0.7, 0.5))
	# Long lines clip instead of pushing the buttons off-screen; the tooltip has everything.
	info.clip_text = true
	# P7-04: at a large text size the lines shrink a little to fit the column first.
	# P9-32: down to 9 for the longest name next to the longest class, which only "Muy grande"
	# needs; a line with a Quebranto, a booking or a warning clips instead of getting tiny.
	var smallest: int = 9 if extra == "" and warn == "" else 11  # structural: font sizes
	info.resized.connect(func(): CardScript.fit_font_size(info, 13, smallest))
	var ranks: PackedStringArray = PackedStringArray()
	for sid in h.get("skill_ids", []):
		ranks.append("%s %d" % [GameState.get_skill(str(sid)).get("name", sid), SkillRanksScript.rank(h, str(sid))])
	info.tooltip_text = tr("%s\nResolución %d: %s (%s)\nPosiciones ideales en combate: %s (el orden de la cuadrilla es la posición: 1 = adelante)\nHabilidades (rango): %s\n%s") % [
		info.text, lvl, ResolveSystemScript.level_name(lvl), xp, ideal_txt, ", ".join(ranks), _roster_click_hint()]
	var quirk_names: Array = QuirksScript.of(h).map(func(e): return "%s%s" % [QuirksScript.get_quirk(str(e["id"])).get("name", ""), tr(" (fijado)") if e.get("locked", false) else ""])
	if not quirk_names.is_empty():
		info.tooltip_text += tr("\nRasgos: %s") % [", ".join(quirk_names)]
	var card_lines: Array = [tr("Posiciones ideales: %s") % ideal_txt]
	if GameState.busy_place(h) != "":
		card_lines.append(tr("Esta semana en %s.") % GameState.busy_place(h))
	info.card = HeroCardScript.build.bind(h, _roster_click_hint(), warn.strip_edges().trim_prefix("⚠ "), card_lines)
	mid.add_child(info)
	row.add_child(mid)
	var cost: int = GameState.heal_cost(h)
	if int(h.get("hp", 0)) < int(h.get("hp_max", 0)) and not h.get("dead", false):
		var heal := Button.new()
		var ebais_closed: bool = TownEventsScript.is_closed(GameState.active_event(), "ebais")
		heal.text = tr("EBAIS cerrado") if ebais_closed else (tr("EBAIS gratis") if cost == 0 else tr("EBAIS %d ₡") % cost)
		heal.tooltip_text = tr("Curar todos los PV en el EBAIS del pueblo.%s") % ("" if GameState.tier_price_mult(h) <= 1.0 else
			tr("\nPrecio ×%s por la Resolución %d: los héroes curtidos pagan más.") % [str(snappedf(GameState.tier_price_mult(h), 0.01)), int(h.get("resolve_level", 0))])
		heal.disabled = ebais_closed or GameState.colones < cost
		heal.pressed.connect(func(): _act("heal_town", func(): return GameState.heal_hero(h)))
		btns.add_child(heal)
	if in_party:
		var up := Button.new()
		up.text = "↑"
		up.tooltip_text = tr("Subir de rango (más adelante)")
		up.pressed.connect(func():
			GameState.move_in_party(h, -1)
			_say("")
		)
		arrows.add_child(up)
		var down := Button.new()
		down.text = "↓"
		down.tooltip_text = tr("Bajar de rango (más atrás)")
		down.pressed.connect(func():
			GameState.move_in_party(h, 1)
			_say("")
		)
		arrows.add_child(down)
	var fire := Button.new()
	fire.text = tr("Despedir")
	fire.tooltip_text = tr("Despedir a este héroe para siempre. Su equipo vuelve a la alforja.")
	fire.add_theme_color_override("font_color", Color(0.95, 0.55, 0.5))
	fire.disabled = GameState.roster.size() <= 1
	fire.pressed.connect(_confirm_dismiss.bind(h))
	btns.add_child(fire)
	var cb := CheckBox.new()
	cb.text = tr("Cuadrilla")
	cb.set_meta("no_ui_sfx", true)  # owner 2026-11-25: silent
	cb.button_pressed = in_party
	cb.disabled = GameState.hero_busy(h) and not in_party
	cb.toggled.connect(func(on: bool): _say(GameState.set_in_party(h, on)))
	btns.add_child(cb)
	for c in btns.get_children() + arrows.get_children():
		if c is Button:
			CardScript.set_font_size(c, 12)
			c.custom_minimum_size.y = 24
	for c in arrows.get_children():
		c.custom_minimum_size = Vector2(28, 26)
	mid.add_child(btns)
	row.add_child(arrows)
	outer.add_child(row)
	outer.add_child(HSeparator.new())
	return outer


func _confirm_dismiss(h: Dictionary) -> void:
	var made: Array = _card_dialog(tr("Despedir a %s") % h.get("name", "?"), 460.0, true)
	var dlg: ConfirmationDialog = made[0]
	var col: VBoxContainer = made[1]
	col.add_child(HeroCardScript.header(h))
	col.add_child(CardScript.rule())
	col.add_child(CardScript.label(tr("Se va de la hacienda y no vuelve."), 14, CardScript.BAD, false))
	col.add_child(CardScript.label(tr("Su equipo regresa a la alforja."), 12, CardScript.MUTED, false))
	dlg.ok_button_text = tr("Despedir")
	dlg.cancel_button_text = tr("Cancelar")
	dlg.confirmed.connect(func():
		if is_same(_selected, h):
			_selected = {}
		_act("dismiss", func(): return GameState.dismiss_hero(h))
	)
	add_child(dlg)
	_popup_card(dlg)


func _on_start_pressed() -> void:
	if GameState.living_party_count() <= 0:
		_hub_status.text = tr("Elige al menos un héroe para la cuadrilla.")
		return
	if not GameState.party_refusals().is_empty():
		_hub_status.text = tr("Héroes de mucha resolución no salen a expediciones fáciles: sube la dificultad o cambia la cuadrilla.")
		return
	if GameState.expedition_block_reason() != "":
		_hub_status.text = GameState.expedition_block_reason()
		return
	# Covered for exploring every room: nothing to ask.
	if GameState.missing_provisions("", "full").is_empty():
		start_mission_requested.emit()
		return
	_confirm_provisions()


## DD-style provisioning (P1-18, P5-02e; card P4-15): before leaving, show the region's two
## recommended kits (a run straight to the boss, or exploring every room) against the
## alforja, and offer to buy what either one lacks at the Pulpería.
func _confirm_provisions() -> void:
	var made: Array = _card_dialog(tr("Provisiones"), 480.0, true)
	var dlg: ConfirmationDialog = made[0]
	var col: VBoxContainer = made[1]
	col.add_child(CardScript.label(tr("Provisiones recomendadas para esta expedición:"), 14, CardScript.TEXT, false))
	var totals: Dictionary = {}
	# P9-10: a mission has its own kits; the boss hunt keeps the region's.
	var just: String = tr("Vuelta corta (directo al jefe)") if GameState.selected_offer().is_empty() else tr("Lo justo para el encargo")
	var all: String = tr("Explorar todo")
	if GameState.descent_picked():
		just = tr("Para los primeros pisos")
		all = tr("Para bajar hondo")
	for kit in ["short", "full"]:
		var missing: Array = GameState.missing_provisions("", kit)
		var total: int = 0
		col.add_child(CardScript.rule())
		col.add_child(CardScript.section(just if kit == "short" else all))
		if missing.is_empty():
			col.add_child(CardScript.label(tr("Ya está completa."), 13, CardScript.GOOD, false))
		for m in missing:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var pic: Control = CardScript.picture("res://assets/items/%s.png" % str(m["id"]), 30.0)
			pic.tooltip_text = GameState.item_tooltip(str(m["id"]))
			row.add_child(pic)
			var nm := CardScript.label("%d × %s" % [int(m["missing"]), m["name"]], 14, CardScript.TEXT, false)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(nm)
			var pr := CardScript.label("%d ₡" % int(m["price"]), 14, CardScript.GOLD, false)
			pr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(pr)
			col.add_child(row)
			total += int(m["price"])
		# P6-52: a full alforja takes no more provisions; say so before the player pays.
		var short_slots: int = GameState.provisions_slots_short("", kit)
		if short_slots > 0:
			var warn := CardScript.label(tr_n("No cabe en la alforja: falta %d espacio. Vende botín en las tiendas antes de salir.", "No cabe en la alforja: faltan %d espacios. Vende botín en las tiendas antes de salir.", short_slots) % short_slots,
				12, CardScript.BAD, true, 456.0)
			col.add_child(warn)
		totals[kit] = total
	if HintCardScript.inline(col, "provisions", 456.0) == null:  # P7-02
		col.add_child(CardScript.label(tr("Sin comida, la cuadrilla pasa hambre; sin candelas, camina a oscuras."), 12, CardScript.HINT, true, 456.0))
	dlg.ok_button_text = tr("Salir así")
	dlg.cancel_button_text = tr("Volver")
	if int(totals["short"]) > 0:
		dlg.add_button((tr("Vuelta corta (%d ₡)") if GameState.selected_offer().is_empty() else tr("Lo justo (%d ₡)")) % int(totals["short"]), true, "short")
	dlg.add_button((tr("Bajar hondo (%d ₡)") if GameState.descent_picked() else tr("Explorar todo (%d ₡)")) % int(totals["full"]), true, "full")
	dlg.confirmed.connect(func(): start_mission_requested.emit())
	dlg.custom_action.connect(func(action: StringName):
		dlg.hide()
		_act("buy", func(): return GameState.buy_missing_provisions("", str(action)))
	)
	add_child(dlg)
	_popup_card(dlg)


func _on_quit_pressed() -> void:
	show_pause_card()


# --- Pause card (P7-01) -------------------------------------------------------------------

## Esc in the town (or the "Menú" button): Ajustes / Volver al título / Salir del juego.
func show_pause_card() -> AcceptDialog:
	var made: Array = _card_dialog(tr("Menú"), 300.0)
	var dlg: AcceptDialog = made[0]
	var col: VBoxContainer = made[1]
	dlg.name = "PauseCard"
	dlg.ok_button_text = tr("Seguir jugando")
	col.add_child(CardScript.label(tr("La partida se guarda sola."), 13, CardScript.MUTED, true, 300.0))
	var entries: Array = [
		["Settings", tr("Ajustes"), tr("Ajustes\nSonido, pantalla, tamaño del texto, velocidad de combate y consejos."), func():
			dlg.hide()
			_show_settings_card.call_deferred()],
		["Title", tr("Volver al título"), tr("Volver al título\nGuarda la partida y vuelve a la pantalla de inicio."), func():
			dlg.hide()
			SaveService.save_game()
			title_requested.emit.call_deferred()],
	]
	if not OS.has_feature("web"):
		entries.append(["Quit", tr("Salir del juego"), tr("Salir del juego\nGuarda la partida y cierra el juego."), func():
			SaveService.save_game()
			get_tree().quit()])
	for e in entries:
		var b := Button.new()
		b.name = str(e[0])
		b.text = str(e[1])
		b.tooltip_text = str(e[2])
		b.custom_minimum_size = Vector2(300, 38)
		b.pressed.connect(e[3])
		col.add_child(b)
	add_child(dlg)
	_popup_card(dlg)
	return dlg


func _show_settings_card() -> void:
	var made: Array = _card_dialog(tr("Ajustes"), 420.0)
	made[0].ok_button_text = tr("Listo")
	SettingsCardScript.build_settings(made[1])
	add_child(made[0])
	_popup_card(made[0])


# --- Town view (P4-17) ------------------------------------------------------------------

## Loads a picture. *.import files are not in git, so right after a pull the editor may not
## have imported new art yet: then the PNG is read straight from disk.
static func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			return tex
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	push_warning("Town art missing: %s" % path)
	return null


static func _load_town() -> Dictionary:
	var f := FileAccess.open(TOWN_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed = I18n.localize(JSON.parse_string(f.get_as_text()), TOWN_PATH)  # P7-05b
	return parsed if parsed is Dictionary else {}


## One TownBuilding per data/town.json row, drawn back to front (by where it stands).
func _build_town() -> void:
	# P4-19: the town painted as one picture (tools/town_paint.py). Each building is then its
	# crop of that painting, at the exact rect the tool wrote, so the town reads as one place.
	_painted = _load_texture(PAINTED_PATH) if ResourceLoader.exists(PAINTED_PATH) or FileAccess.file_exists(PAINTED_PATH) else null
	_painted_rects = {}
	if _painted != null:
		var f := FileAccess.open(PAINTED_LAYOUT, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		if parsed is Dictionary:
			_painted_rects = parsed.get("rects", {})
		var pic := TextureRect.new()
		pic.name = "Painting"
		pic.texture = _painted
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		_town.add_child(pic)
		_bg.texture = _painted
		_bg.modulate = Color(0.55, 0.5, 0.55)
	# The plaza: dirt fading in under the buildings, so they stand on something.
	var grad := Gradient.new()
	grad.set_color(0, Color(0.09, 0.06, 0.05, 0.0))
	grad.set_color(1, Color(0.075, 0.05, 0.04, 0.97))
	grad.add_point(0.35, Color(0.1, 0.07, 0.055, 0.75))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var ground := TextureRect.new()
	ground.name = "Ground"
	ground.texture = gt
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ground.stretch_mode = TextureRect.STRETCH_SCALE
	if _painted == null:
		_town.add_child(ground)
	else:
		ground.free()  # P7-06: never parented, so nothing else would free it (one leaked per town)
	var rows: Array = _town_data.get("buildings", []).duplicate()
	rows.sort_custom(func(a, b): return float(a.get("bottom", 0)) < float(b.get("bottom", 0)))
	for row in rows:
		var art: String = str(row.get("art", ""))
		var bid: String = str(row.get("id", ""))
		var tex: Texture2D = null
		if _painted_rects.has(bid):
			tex = _load_texture("%s/%s.png" % [PAINTED_PATH.get_base_dir().path_join("painted"), bid])
		if tex == null:
			# P9-40: a building whose picture isn't painted yet shows its drawn stand-in.
			var drawn: String = str(row.get("art_fallback", ""))
			tex = _load_texture(drawn if drawn != "" and not (ResourceLoader.exists(art) or FileAccess.file_exists(art)) else art)
		if tex == null:
			continue
		var b = TownBuildingScript.new()
		b.setup(row, tex)
		b.set_meta("row", row)
		b.chosen.connect(open_building)
		_town.add_child(b)
		_buildings[str(row.get("id", ""))] = b
	_chain_building_focus()
	# P9-42: run-down, repaired or thriving; lights and people as regions are cleared.
	_look = TownLookScript.new()
	_look.setup(_town, _buildings, _painted_rects, _load_texture)
	_town.resized.connect(_layout_town)
	_layout_town()


## P7-10: Tab walks the town left to right (the tree is in drawing order, back to front), and
## Tab from the last building goes on to the rest of the screen.
func _chain_building_focus() -> void:
	var order: Array = _buildings.values()
	order.sort_custom(func(a, b): return float(a.get_meta("row").get("x", 0)) < float(b.get_meta("row").get("x", 0)))
	for i in order.size():
		var b: Control = order[i]
		if i + 1 < order.size():
			b.focus_next = b.get_path_to(order[i + 1])
		if i > 0:
			b.focus_previous = b.get_path_to(order[i - 1])


var _look: Control = null

## The building to come back to when its window closes (P7-10: it was opened with the keyboard).
var _focus_return: Control = null


## Places the buildings: design coordinates scaled to the screen, keeping the art's aspect.
func _layout_town() -> void:
	var design: Array = _town_data.get("design_size", [1280, 720])
	var k: float = minf(_town.size.x / float(design[0]), _town.size.y / float(design[1]))
	if k <= 0.0:
		k = 1.0
	var pic: Control = _town.get_node_or_null("Painting")
	if pic != null:
		pic.position = Vector2.ZERO
		pic.size = Vector2(float(design[0]), float(design[1])) * k
	if _look != null:
		_look.layout(k)
	var ground: Control = _town.get_node_or_null("Ground")
	if ground != null:
		var top: float = float(_town_data.get("ground_top", 360)) * k
		ground.position = Vector2(0, top)
		ground.size = Vector2(_town.size.x, _town.size.y - top)
	for bid in _buildings:
		var b = _buildings[bid]
		var row: Dictionary = b.get_meta("row")
		if _painted_rects.has(bid):
			var r: Array = _painted_rects[bid]
			b.position = Vector2(float(r[0]), float(r[1])) * k
			b.size = Vector2(float(r[2]), float(r[3])) * k
			continue
		var tex: Texture2D = b.texture
		var h: float = float(row.get("height", 200)) * k
		var w: float = h * float(tex.get_width()) / float(maxi(tex.get_height(), 1))
		b.size = Vector2(w, h)
		b.position = Vector2(float(row.get("x", 0)) * k - w / 2.0, float(row.get("bottom", 0)) * k - h)


## Greys out what a town event closed and notes partial closures on the name plate.
func _refresh_town() -> void:
	var ev: Dictionary = GameState.active_event()
	for bid in _buildings:
		var b = _buildings[bid]
		var row: Dictionary = b.get_meta("row")
		var closed: bool = false
		for c in row.get("closed_by", []):
			closed = closed or TownEventsScript.is_closed(ev, str(c))
		var notes: PackedStringArray = PackedStringArray()
		if closed:
			notes.append(tr("Cerrada esta semana"))
		var note_by: Dictionary = row.get("note_by", {})
		for c in note_by:
			if TownEventsScript.is_closed(ev, str(c)):
				notes.append(str(note_by[c]))
		var sale: int = GameState.ResidentsScript.sale_pct(GameState.residents, bid, GameState.week)
		if sale != 0:
			notes.append(tr("Rebaja esta semana: %d%%") % sale)
		b.set_closed(closed, " · ".join(notes))
		b.set_news(ResidentButtonScript.news_at(bid))
	_resident_btn.show_for(_open_building)
	_look.refresh(_window.visible)


## Opens a building's window (its page of the hub). Clicking the same one again closes it.
func open_building(bid: String) -> void:
	if not _buildings.has(bid) and _pages.get_node_or_null(bid) == null:
		return
	_open_building = bid
	Sfx.play("ui_open")
	var row: Dictionary = _buildings[bid].get_meta("row") if _buildings.has(bid) else {}
	$Building/VBox/Head/Texts/Name.text = str(row.get("name", bid))
	$Building/VBox/Head/Texts/Blurb.text = str(row.get("text", ""))
	$Building/VBox/Head/Picture.texture = _buildings[bid].texture if _buildings.has(bid) else null
	$Building/VBox/Head/Picture.tooltip_text = "%s\n%s" % [row.get("name", bid), row.get("text", "")]
	for page in _pages.get_children():
		page.visible = page.name == bid
	_window.visible = true
	_resident_btn.show_for(bid)
	if bid in EQUIP_PAGES:
		_equip_open = false
		_move_equip_to(bid)
	_refresh_who()
	HintCardScript.fire(self, "building_" + bid)  # P7-02
	# P7-10: opened from the keyboard (its building had the focus), the focus moves into the
	# window so Tab starts on its first button; Esc closes it and gives the focus back.
	var owner_focus: Control = get_viewport().gui_get_focus_owner()
	if _buildings.has(bid) and owner_focus == _buildings[bid]:
		_focus_return = owner_focus
		var first: Control = first_focusable(_pages.get_node_or_null(bid))
		if first == null:
			first = first_focusable(_window)
		if first != null:
			first.grab_focus()


## The first visible, enabled button, slider or field under `node` that the keyboard can focus.
static func first_focusable(node: Node) -> Control:
	if node == null:
		return null
	for c in node.get_children():
		var ctl := c as Control
		if ctl != null and not ctl.is_visible_in_tree():
			continue
		if ctl != null and ctl.focus_mode == Control.FOCUS_ALL and (ctl is BaseButton or ctl is Slider or ctl is LineEdit) \
				and not (ctl is BaseButton and ctl.disabled):
			return ctl
		var deeper: Control = first_focusable(c)
		if deeper != null:
			return deeper
	return null


func close_building() -> void:
	if _window.visible:
		Sfx.play("ui_close")
	_open_building = ""
	_window.visible = false
	_look.refresh()  # P9-42: what was bought in there shows now
	if _focus_return != null and is_instance_valid(_focus_return):
		_focus_return.grab_focus()
	_focus_return = null


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		_show_dev_menu()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if _window.visible:
			close_building()
		else:
			show_pause_card()
		get_viewport().set_input_as_handled()


## "Para: <hero>" strip on the pages that work on the selected hero.
func _refresh_who() -> void:
	if _who == null:
		return
	for c in _who.get_children():
		c.queue_free()
	_refresh_equip_fold()
	_who.visible = _window.visible and _open_building in HERO_PAGES and not _selected.is_empty() \
		and (not _open_building in EQUIP_PAGES or _equip_open)
	if not _who.visible:
		return
	var head: Control = HeroCardScript.header(_selected, 44.0)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_who.add_child(head)
	_who.add_child(CardScript.label(Gamepad.say(tr("Clic en otro héroe a la derecha para cambiar."), tr("A en otro héroe a la derecha para cambiar.")), 12, CardScript.HINT, false))
	_who.get_child(1).size_flags_vertical = Control.SIZE_SHRINK_CENTER


## Taller (P3-05d): "Afilar el arma" / "Reforzar la armadura" for the selected hero, under
## their equipment slots while the fold is open on the Taller's page.
var _gear_box: VBoxContainer = null


func _refresh_gear_ranks() -> void:
	var page: Control = _pages.get_node_or_null("taller")
	if page == null:
		return
	if _gear_box == null:
		_gear_box = VBoxContainer.new()
		_gear_box.add_theme_constant_override("separation", 4)
		page.add_child(_gear_box)
	for c in _gear_box.get_children():
		c.queue_free()
	_gear_box.visible = _equip_open and _open_building == "taller" and not _selected.is_empty()
	_fit_taller_page()
	var at: int = _equip_row.get_index() + 1 if _equip_row.get_parent() == page else 0
	page.move_child(_gear_box, at)
	if not _gear_box.visible:
		return
	var h: Dictionary = _selected
	for kind in GearRanksScript.KINDS:
		var r: int = GearRanksScript.rank(h, kind)
		var top: int = GearRanksScript.max_rank()
		var worn: bool = str(h.get("equipment", {}).get(kind, "")) != ""
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var text: String = tr("%s de %s: rango %d %s — %s") % [tr("Arma") if kind == "weapon" else tr("Armadura"), h.get("name", "?"), r,
			"●".repeat(r) + "○".repeat(top - r), GearRanksScript.bonus_text(kind, r)]
		if not worn and r > 1:
			text += tr(" (cuenta cuando lleve %s)") % (tr("un arma") if kind == "weapon" else tr("una armadura"))
		var l := CardScript.label(text, 13, CardScript.TEXT, true, 0.0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := Button.new()
		var why: String = GameState.gear_rank_block_reason(h, kind)
		if r >= top:
			b.text = tr("Rango máximo")
			b.disabled = true
		else:
			var frag: int = GearRanksScript.fragmentos_for(r + 1)
			b.text = "%s — %d ₡%s" % [tr("Afilar") if kind == "weapon" else tr("Reforzar"), GameState.gear_rank_cost(h, kind), (tr(" + %d Frag.") % frag) if frag > 0 else ""]
			b.disabled = why != ""
			b.tooltip_text = tr("Rango %d: %s%s") % [r + 1, GearRanksScript.bonus_text(kind, r + 1), ("\n" + why) if why != "" else ""]
			b.pressed.connect(func(): _act("upgrade", func(): return GameState.buy_gear_rank(h, kind)))
		row.add_child(b)
		_gear_box.add_child(row)


## The equipment fold lives on the Taller's page and moves to the Feria Nocturna's while
## that one is open (P3-05a), so accessories can be put on right where they are bought.
func _move_equip_to(bid: String) -> void:
	var page: Control = _pages.get_node_or_null(bid)
	if page == null:
		return
	var k: int = 0
	for n in [_equip_bar, _equip_title, _equip_row]:
		if n == null:
			continue
		if n.get_parent() != page:
			n.reparent(page, false)
		page.move_child(n, k)
		k += 1


## The Taller's fold bar: "▸ Equipo de X" (closed) / "▾ Equipo de X ✕" (open), and the
## slots and their help shown only while it is open.
func _refresh_equip_fold() -> void:
	if _equip_bar == null:
		_equip_bar = Button.new()
		_equip_bar.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_equip_bar.tooltip_text = tr("Equipo del héroe\nClic aquí o en un héroe a la derecha para abrirlo; clic en el mismo héroe para cerrarlo.")
		_equip_bar.pressed.connect(func():
			_equip_open = not _equip_open
			_refresh_who()
		)
		var page: Control = _pages.get_node("taller")
		page.add_child(_equip_bar)
		page.move_child(_equip_bar, 0)
		_move_equip_to(_open_building if _open_building in EQUIP_PAGES else "taller")
	var who: String = str(_selected.get("name", "—"))
	_equip_bar.text = (tr("▾ Equipo de %s  ✕") % who) if _equip_open else (Gamepad.say(tr("▸ Equipo de %s (clic en un héroe para ponerle o quitarle equipo)"), tr("▸ Equipo de %s (A para ponerle o quitarle equipo)")) % who)
	_equip_title.visible = _equip_open
	_equip_row.visible = _equip_open
	_refresh_gear_ranks()


# --- Dev menu (debug builds only, owner 2026-11-19) -------------------------------------

## Plata infinita, the next week right away (the same week change as coming back from an
## expedition, without one) and +1 resolución per hero. Debug builds only (DEV button, F12).
func _show_dev_menu() -> void:
	if not OS.is_debug_build():
		return
	var made: Array = _card_dialog(tr("Menú de desarrollo"), 480.0)
	var dlg: AcceptDialog = made[0]
	var col: VBoxContainer = made[1]
	dlg.ok_button_text = tr("Cerrar")
	var reopen := func():
		dlg.hide()
		_show_dev_menu.call_deferred()
	var money := CheckBox.new()
	money.text = tr("Plata infinita (%d ₡ siempre)") % GameState.DEV_MONEY
	money.button_pressed = GameState.dev_infinite_money
	money.toggled.connect(func(on: bool):
		GameState.dev_set_infinite_money(on)
		_say(tr("Plata infinita %s.") % (tr("activada") if on else tr("desactivada")))
	)
	col.add_child(money)
	var cash_row := HBoxContainer.new()
	cash_row.add_theme_constant_override("separation", 10)
	var cash_lbl := Label.new()
	cash_lbl.text = tr("Colones en la bolsa:")
	cash_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cash_row.add_child(cash_lbl)
	var cash := SpinBox.new()
	cash.name = "DevColones"
	cash.max_value = GameState.DEV_MONEY
	cash.step = 1
	cash.value = GameState.colones
	cash.suffix = "₡"
	cash.custom_minimum_size = Vector2(150, 0)
	cash_row.add_child(cash)
	var set_cash := Button.new()
	set_cash.text = tr("Poner")
	set_cash.tooltip_text = tr("Deja exactamente esa cantidad de colones (apaga la plata infinita).")
	set_cash.pressed.connect(func():
		cash.apply()
		GameState.dev_set_colones(int(cash.value))
		SaveService.save_game()
		_say(tr("Ahora hay %d ₡ en la bolsa.") % GameState.colones)
		_refresh()
		reopen.call()
	)
	cash_row.add_child(set_cash)
	col.add_child(cash_row)
	var week := Button.new()
	week.text = tr("Pasar a la semana %d ya (sin expedición)") % (GameState.week + 1)
	week.tooltip_text = tr("Todo lo de un cambio de semana: descanso en la hacienda, fin de la Iglesia/Cantina y la Clínica, candidatos nuevos y el evento del pueblo.")
	week.pressed.connect(func():
		GameState.dev_skip_week()
		SaveService.save_game()
		_hub_status.text = GameState.last_week_report
		_build_shop()
		_refresh()
		reopen.call()
		if GameState.active_event_id != "" and not GameState.event_seen:
			_show_event_card.call_deferred()
	)
	col.add_child(week)
	col.add_child(CardScript.rule())
	col.add_child(CardScript.section(tr("Resolución")))
	# The hero list scrolls (up to 30 beds), so the dialog never runs off the screen.
	var hero_scroll := ScrollContainer.new()
	hero_scroll.name = "DevHeroes"
	hero_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hero_scroll.custom_minimum_size = Vector2(0, minf(300.0, 52.0 * GameState.roster.size()))
	var hero_col := VBoxContainer.new()
	hero_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_col.add_theme_constant_override("separation", 6)
	hero_scroll.add_child(hero_col)
	col.add_child(hero_scroll)
	for h in GameState.roster:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var head: Control = HeroCardScript.header(h, 40.0)
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(head)
		var up := Button.new()
		up.text = tr("+1 Resolución")
		up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		up.disabled = int(h.get("resolve_level", 0)) >= ResolveSystemScript.MAX_LEVEL
		up.pressed.connect(func():
			_say(GameState.dev_add_resolve(h))
			reopen.call()
		)
		row.add_child(up)
		hero_col.add_child(row)
	col.add_child(CardScript.rule())
	var wipe := Button.new()
	wipe.text = tr("Reiniciar el juego desde cero…")
	wipe.tooltip_text = tr("Borra la partida guardada y empieza como la primera vez: semana 1, los cuatro héroes iniciales, la alforja y la plata de inicio.")
	wipe.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	wipe.pressed.connect(func():
		dlg.hide()
		_confirm_dev_reset.call_deferred()
	)
	col.add_child(wipe)
	add_child(dlg)
	_popup_card(dlg)


## Asks before wiping the campaign; then the save is deleted and the town reloads fresh.
func _confirm_dev_reset() -> void:
	var made: Array = _card_dialog(tr("¿Reiniciar todo?"), 420.0)
	var dlg: AcceptDialog = made[0]
	var col: VBoxContainer = made[1]
	col.add_child(CardScript.label(tr("Se borra la partida guardada (y su respaldo) y el juego empieza como la primera vez. No se puede deshacer."), 14, CardScript.TEXT, true))
	dlg.ok_button_text = tr("Reiniciar")
	dlg.add_cancel_button(tr("Cancelar"))
	dlg.confirmed.connect(dev_reset_game)
	add_child(dlg)
	_popup_card(dlg)


## The dev reset itself (tests call it directly).
func dev_reset_game() -> void:
	SaveService.new_campaign()
	if not is_inside_tree():
		return
	# Run on its own the hub reloads; inside main.tscn main reopens a fresh town (P7-01).
	if get_tree().current_scene == self:
		get_tree().reload_current_scene.call_deferred()
	else:
		reload_requested.emit()


# --- Town event of the week (docs/02 §12) -----------------------------------------------

func _build_event_button() -> void:
	_event_btn = Button.new()
	CardScript.set_font_size(_event_btn, 14)
	_event_btn.custom_minimum_size = Vector2(250, 0)
	_event_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_event_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_event_btn.pressed.connect(_show_event_card)
	$Banner/Row.add_child(_event_btn)


# --- Live-ops season (P8-06, data/modifiers.json) -------------------------------------

## A chip in the banner while a season is on; the tooltip says what it changes.
func _build_season_chip() -> void:
	var tip: String = ModifiersScript.tooltip(GameState.week)
	if tip == "":
		return
	var chip: Control = CardScript.chip(str(GameState.active_modifier().get("name", "")), CardScript.HINT, 12)
	chip.name = "SeasonChip"
	chip.tooltip_text = tip
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	$Banner/Row.add_child(chip)


# --- Diario del abuelo (P6-40) ----------------------------------------------------------

func _build_journal_button() -> void:
	_journal_btn = Button.new()
	CardScript.set_font_size(_journal_btn, 14)
	_journal_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_journal_btn.pressed.connect(_show_journal)
	$Banner/Row.add_child(_journal_btn)


func _refresh_journal_button() -> void:
	if _journal_btn == null:
		return
	var unread: int = GameState.journal_unread_count()
	_journal_btn.text = tr("Diario") + ((tr_n(" (%d nuevo)", " (%d nuevos)", unread) % unread) if unread > 0 else "")
	_journal_btn.add_theme_color_override("font_color", CardScript.GOLD if unread > 0 else CardScript.TEXT)
	_journal_btn.tooltip_text = tr("Diario del abuelo\n%s") % str(GameState.current_chapter().get("title", ""))


## The chapter, then the letter and one memory per boss beaten; the rest stay as "???".
## Opening it marks every found entry as read.
func _show_journal() -> void:
	var made: Array = _card_dialog(tr("Diario del abuelo"), 620.0)
	var dlg: AcceptDialog = made[0]
	var col: VBoxContainer = made[1]
	var ch: Dictionary = GameState.current_chapter()
	col.add_child(CardScript.title_label(str(ch.get("title", "")), 20, 600.0))
	col.add_child(CardScript.label(str(ch.get("text", "")), 14, CardScript.MUTED, true, 600.0))
	# The entries scroll; the window stays inside the screen.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(620, mini(460, int(get_viewport().get_visible_rect().size.y) - 240))
	col.add_child(scroll)
	var outer: VBoxContainer = col
	col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	for e in GameState.journal_entries():
		col.add_child(CardScript.rule())
		if not bool(e["found"]):
			col.add_child(CardScript.label("??? — %s" % _journal_hint(str(e.get("region", ""))), 14, CardScript.MUTED, true, 600.0))
			continue
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		head.add_child(CardScript.title_label(str(e.get("title", "")), 16, 0.0))
		if not bool(e["read"]):
			head.add_child(CardScript.chip(tr("NUEVO"), CardScript.GOOD))
		col.add_child(head)
		col.add_child(CardScript.label(str(e.get("date", "")), 12, CardScript.HINT, true, 600.0))
		col.add_child(CardScript.label(str(e.get("text", "")), 14, CardScript.TEXT, true, 600.0))
	# P6-41: the Llave del Portón and its three ritual components.
	var portal: Dictionary = StoryScript.portal()
	if not portal.is_empty():
		col.add_child(CardScript.rule())
		col.add_child(CardScript.section(str(portal.get("key_name", tr("Llave del Portón")))))
		for c in GameState.portal_components():
			if bool(c["found"]):
				col.add_child(CardScript.label("✔ %s — %s" % [c.get("name", ""), c.get("text", "")], 14, CardScript.GOOD, true, 600.0))
			else:
				col.add_child(CardScript.label("✗ %s — %s" % [c.get("name", ""), _component_hint(c)], 14, CardScript.MUTED, true, 600.0))
		if GameState.final_arc_open():
			col.add_child(CardScript.label(str(portal.get("ready_text", "")), 15, CardScript.GOLD, true, 600.0))
		elif GameState.portal_key_complete():
			col.add_child(CardScript.label(tr("La llave está completa. Falta vencer a %d jefes de región (van %d).") % [
				int(portal.get("clears_needed", 0)), RegionProgressScript.cleared_count(GameState.regions_cleared)], 14, CardScript.HINT, true, 600.0))
	var muts: Array = []
	for r in RegionProgressScript.entries():
		var m: Dictionary = StoryScript.mutation_for_region(str(r.get("id", "")))
		if not m.is_empty() and GameState.story_flags.get(StoryScript.fragment_flag(str(r.get("id", ""))), false):
			muts.append("%s: %s" % [m.get("name", ""), m.get("text", "")])
	if not muts.is_empty():
		col.add_child(CardScript.rule())
		col.add_child(CardScript.section(tr("Mutaciones en las regiones ya limpiadas")))
		col.add_child(CardScript.bullet_list(muts))
	outer.custom_minimum_size.x = 640.0
	GameState.mark_journal_read()
	_refresh_journal_button()
	add_child(dlg)
	_close_on_outside_click(dlg)
	_popup_card(dlg)


## Where a missing ritual component is: "la guarda la Campanera Sin Rostro, en Veterano o más difícil".
func _component_hint(c: Dictionary) -> String:
	var who: PackedStringArray = PackedStringArray()
	for rid in c.get("regions", []):
		who.append("%s (%s)" % [_lower_article(GameState.region_boss_name(str(rid))), GameState.region_name(str(rid))])
	var diff: String = str(ResolveSystemScript.difficulty(str(c.get("min_difficulty", ""))).get("name", ""))
	return tr("la tiene %s; sale al vencer a ese jefe en %s o más difícil.") % [tr(" o ").join(who), diff]


func _journal_hint(region_id: String) -> String:
	return tr("una libreta que guarda %s (%s)") % [_lower_article(GameState.region_boss_name(region_id)), GameState.region_name(region_id)]


## "El Herrero del Cráter" -> "el Herrero del Cráter", for the middle of a sentence (P7-05b:
## the article list is in the catalog, I18n.mid_sentence).
func _lower_article(boss_name: String) -> String:
	return I18n.mid_sentence(boss_name)


func _refresh_event_button() -> void:
	if _event_btn == null:
		return
	var ev: Dictionary = GameState.active_event()
	_event_btn.disabled = ev.is_empty()
	_event_btn.text = tr("Sin novedades esta semana") if ev.is_empty() else tr("Evento: %s") % ev.get("name", "")
	var col := Color(0.6, 0.85, 0.55) if str(ev.get("kind", "")) == "positive" else (Color(0.95, 0.55, 0.5) if str(ev.get("kind", "")) == "negative" else Color(0.95, 0.82, 0.55))
	_event_btn.add_theme_color_override("font_color", col)
	_event_btn.tooltip_text = "" if ev.is_empty() else str(ev.get("name", "")) + "\n" + "\n".join(TownEventsScript.effect_lines(ev))


## Event card (Darkest Dungeon town-event scroll): title, picture, flavour text, then what
## already happened and what lasts the week in a darker box; choices below.
func _show_event_card() -> void:
	var ev: Dictionary = GameState.active_event()
	if ev.is_empty():
		return
	GameState.event_seen = true
	SaveService.save_game()
	const W := 560.0
	var made: Array = _card_dialog(TownEventsScript.kind_label(ev), W)
	var dlg: AcceptDialog = made[0]
	var col: VBoxContainer = made[1]
	dlg.set_meta("event_id", str(ev.get("id", "")))
	dlg.ok_button_text = tr("Entendido")
	col.add_theme_constant_override("separation", 10)
	var hue: Color = {"positive": Color(0.45, 0.72, 0.4), "negative": Color(0.82, 0.38, 0.32)}.get(str(ev.get("kind", "")), Color(0.78, 0.64, 0.3))
	var title := CardScript.title_label(str(ev.get("name", "")), 24, W)
	title.name = "EventTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	col.add_child(CardScript.banner(TownEventsScript.image_path(ev), Vector2(W, W * 9.0 / 16.0), hue))
	var flavour := CardScript.label(str(ev.get("text", "")), 16, CardScript.TEXT, true, W)
	flavour.name = "EventText"
	flavour.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(flavour)
	# What happened right away (if we still have the report) + what lasts the week.
	var lines: PackedStringArray = GameState.event_report.duplicate()
	lines.append_array(TownEventsScript.effect_lines(ev, GameState.event_report.is_empty()))
	if not lines.is_empty():
		var box := PanelContainer.new()
		box.name = "EventEffects"
		var sb := CardScript.flat(Color(0.035, 0.028, 0.024), Color(hue, 0.6), 1, 4, 10)
		box.add_theme_stylebox_override("panel", sb)
		var fx := VBoxContainer.new()
		fx.add_theme_constant_override("separation", 4)
		box.add_child(fx)
		for line in lines:
			var l := CardScript.label(str(line), 14, CardScript.BAD if CardScript.is_bad_line(str(line)) else CardScript.GOLD.lerp(CardScript.TEXT, 0.5), true, W - 24.0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			fx.add_child(l)
		col.add_child(box)
	var back: Array = GameState.resurrect_candidates()
	if not back.is_empty():
		col.add_child(CardScript.rule())
		col.add_child(CardScript.section(tr("Traer de vuelta a uno")))
	for h in back:
		var b = CardButtonScript.new()
		b.text = tr("Traer de vuelta a %s — %s, Resolución %d") % [h.get("name", "?"), h.get("class_name", ""), int(h.get("resolve_level", 0))]
		b.tooltip_text = b.text
		b.card = HeroCardScript.build.bind(h, tr("Vuelve con su resolución, pero sin equipo."))
		b.pressed.connect(func():
			dlg.hide()
			_act("virtud", func(): return GameState.resurrect(int(h.get("uid", 0))))
		)
		col.add_child(b)
	var offer: Dictionary = GameState.event_offer()
	if not offer.is_empty():
		col.add_child(CardScript.rule())
		var ob := Button.new()
		ob.text = "%s — %d ₡" % [offer.get("label", ""), int(offer.get("cost", 0))]
		ob.disabled = GameState.colones < int(offer.get("cost", 0))
		ob.pressed.connect(func():
			dlg.hide()
			_say(GameState.take_event_offer())
		)
		col.add_child(ob)
	add_child(dlg)
	_popup_card(dlg)
