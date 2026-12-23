extends "res://scripts/expedition/expedition_screen.gd"

## The expedition screen without its picture, for bot campaigns (P9-10e). tools/playtest_campaign.gd puts
## this script on the real scene: every rule, room, event button and fight runs through the real screen's
## code; only what nobody looks at is left out (fighters, bars, skill buttons, the log, the light, the
## camera) and fights run `instant`. About 50 times faster. `--real-ui` plays with the whole screen.


## A fighter nobody draws (the calls combat_controller.gd and the screen make on battle_unit.gd).
class GhostUnit extends RefCounted:
	const COLOR_STRESS := Color.WHITE
	const COLOR_HEAL := Color.WHITE
	var data: Dictionary
	var is_hero: bool
	var visible: bool = true

	func _init(d: Dictionary, hero: bool) -> void:
		data = d
		is_hero = hero

	func play_action(_kind: String = "") -> void:
		pass

	func hold_hit() -> void:
		pass

	func play_hurt(_amount: int = 0, _crit: bool = false) -> void:
		pass

	func play_death(_amount: int = 0, _crit: bool = false) -> void:
		pass

	func play_heal(_hp: int = 0, _stress: int = 0) -> void:
		pass

	func float_text(_text: String = "", _color: Color = Color.WHITE, _big: bool = false) -> void:
		pass

	func refresh() -> void:
		pass

	func set_active(_on: bool = false) -> void:
		pass

	func set_targeted(_on: bool = false) -> void:
		pass

	func set_selectable(_on: bool = false) -> void:
		pass

	func is_dead() -> bool:
		return bool(data.get("dead", false))

	func get_parent():
		return null

	func queue_free() -> void:
		pass


func _ready() -> void:
	super._ready()
	_combat.instant = true


func _build_effects() -> void:
	pass


func _build_party() -> void:
	for h in GameState.party:
		_hero_units.append(GhostUnit.new(h, true))


func _spawn_enemies(squad: Array) -> void:
	_clear_enemies()
	for e in squad:
		_enemy_units.append(GhostUnit.new(e, false))


func _spawn_enemy_unit(enemy: Dictionary):
	return GhostUnit.new(enemy, false)


func _view_hero(hero: Dictionary) -> void:
	_viewed_hero = hero


## Only the state of the turn; the bot calls the controller itself.
func _on_hero_turn(hero: Dictionary) -> void:
	_viewed_hero = hero
	_pending = {}
	GameState.equip_turn_hero = hero
	_turn_equipment = _equipment_of(hero)


func _refresh_all() -> void:
	pass


func _refresh_inventory() -> void:
	pass


func _show_page(_inventory: bool) -> void:
	pass


func _show_explore_actions() -> void:
	pass


func _set_background(_path: String) -> void:
	pass


func _fit_layout() -> void:
	pass


func _fit_stage() -> void:
	pass


func _clear_skills() -> void:
	pass


func _lock_skills() -> void:
	pass


func _clear_selectable() -> void:
	pass


func _log_line(_text: String, _color: String) -> void:
	pass
