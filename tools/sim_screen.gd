extends "res://scripts/expedition/expedition_screen.gd"

## The expedition screen with nothing drawn, for simulations (tools/sim_descent.gd): the rooms, the event
## panels and the fights are the game's own; the fighters are stand-ins without a picture and the panels around
## them are never redrawn. load() it at run time and set_script() it on the scene before adding it to the tree.


class StandIn extends RefCounted:
	const COLOR_STRESS := Color.WHITE
	var data: Dictionary
	var visible: bool = true

	func _init(d: Dictionary) -> void:
		data = d

	func play_action(_kind: String = "") -> void:
		pass

	func play_hurt(_amount: int = 0, _crit: bool = false) -> void:
		pass

	func play_death(_amount: int = 0, _crit: bool = false) -> void:
		pass

	func play_heal(_hp: int = 0, _stress: int = 0) -> void:
		pass

	func float_text(_text: String = "", _color: Color = Color.WHITE) -> void:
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


func _ready() -> void:
	_combat.instant = true
	super._ready()
	_combat.enemy_changed.disconnect(_refresh_all)
	_combat.hero_turn_started.disconnect(_on_hero_turn)


func _build_effects() -> void:
	pass


func _build_party() -> void:
	_hero_units = GameState.party.map(func(h): return StandIn.new(h))


func _spawn_enemies(squad: Array) -> void:
	_enemy_units = squad.map(func(e): return StandIn.new(e))


func _spawn_enemy_unit(enemy: Dictionary):
	return StandIn.new(enemy)


func _clear_enemies() -> void:
	_enemy_units = []


func _fit_layout() -> void:
	pass


func _fit_stage() -> void:
	pass


func _refresh_all() -> void:
	pass


func _view_hero(_h: Dictionary) -> void:
	pass
