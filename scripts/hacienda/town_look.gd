extends Control

## The changing part of the painted town (P9-42, doc 02 §1.1): gives every building the
## picture of its state (assets/town/painted/<id>_<state>.png; a missing one keeps the painting's
## own), puts light or shadow on the ground in front of it, and hangs the plaza's lights,
## papel picado and people. When something changes while the player is looking, it fades in with
## a line over the building; with an open window it waits until the window closes.
##   _look.setup(town, buildings, rects, load_texture)   # after the buildings are in the tree
##   _look.layout(k)                                     # with every resize
##   _look.refresh(window_open)                          # whenever the hacienda changes
## This node is the decor drawn over the buildings; the ground lights are its sibling under them.

const GrowthScript := preload("res://scripts/domain/town_growth.gd")
const DecorScript := preload("res://scripts/hacienda/town_decor.gd")
const FxTextures := preload("res://scripts/ui/fx_textures.gd")
const FxParticles := preload("res://scripts/ui/fx_particles.gd")
const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const ART_DIR := "res://assets/town/painted"
const TOAST_SEC := 4.0  # structural: how long the line stays

## What the player last saw in this session, so what changed on an expedition is shown on the
## way back: {week, states {id: state}, regions}. Not saved: a loaded game just looks as it is.
static var _seen: Dictionary = {}

var _buildings: Dictionary = {}
var _rects: Dictionary = {}
var _load: Callable
var _base: Dictionary = {}  # id -> the repaired crop
var _shown: Dictionary = {}  # id -> state drawn now
var _regions: int = -1
var _ground: Control = null
var _decor: Control = null
var _k: float = 1.0
var _toast: Control = null


func setup(town: Control, buildings: Dictionary, rects: Dictionary, load_texture: Callable) -> void:
	name = "TownLook"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_buildings = buildings
	_rects = rects
	_load = load_texture
	_ground = Control.new()
	_ground.name = "GroundLight"
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	town.add_child(_ground)
	var pic: Node = town.get_node_or_null("Painting")
	town.move_child(_ground, pic.get_index() + 1 if pic != null else 0)
	for bid in _buildings:
		_base[bid] = _buildings[bid].texture
	_decor = DecorScript.new()
	_decor.name = "Decor"
	add_child(_decor)
	town.add_child(self)
	if not _rects.is_empty() and int(_seen.get("week", 999999)) <= GameState.week and str(_seen.get("slot", "")) == _slot():  # structural
		_shown = (_seen["states"] as Dictionary).duplicate()
		_regions = int(_seen["regions"])
		for bid in _shown:
			_apply(bid, str(_shown[bid]), false)
		_decor.show_rows(GrowthScript.decor(_regions), false)


static func _slot() -> String:
	return str(SaveService.active_slot)


func layout(k: float) -> void:
	_k = k
	_decor.set_zoom(k)
	for g in _ground.get_children():
		var r: Array = g.get_meta("rect")
		g.position = Vector2(float(r[0]), float(r[1])) * k
		g.size = Vector2(float(r[2]), float(r[3])) * k


func state_shown(bid: String) -> String:
	return str(_shown.get(bid, ""))


## Draws what the hacienda has now. `wait`: a window covers the town, so what changed stays
## as it was until the window closes (the next call without `wait`).
func refresh(wait: bool = false) -> void:
	if _rects.is_empty():
		return  # the unpainted town (P4-17 cut-outs) has only one look
	var first: bool = _shown.is_empty()
	if wait and not first:
		return
	var changed: Array = []
	for bid in _buildings:
		var st: String = GrowthScript.state_of(bid, GameState.building_levels, GameState.regions_cleared)
		if _shown.get(bid, "") == st:
			continue
		# Only a step up is a moment; anything else (another save, the DEV menu) just shows.
		var up: bool = not first and GrowthScript.STATES.find(st) > GrowthScript.STATES.find(str(_shown.get(bid, "")))
		_shown[bid] = st
		_apply(bid, st, up)
		if up:
			changed.append(bid)
	var n: int = GrowthScript.regions_cleared(GameState.regions_cleared)
	if n != _regions:
		_decor.show_rows(GrowthScript.decor(n), not first and n > _regions)
		_regions = n
	_seen = {"week": GameState.week, "slot": _slot(), "states": _shown.duplicate(), "regions": _regions}
	if not changed.is_empty():
		_moment.call_deferred(changed)


## The picture for a state; the painting's own crop if that one doesn't exist.
static func art_path(bid: String, state: String) -> String:
	return "" if state == GrowthScript.REPAIRED else "%s/%s_%s.png" % [ART_DIR, bid, state]


func _apply(bid: String, state: String, fade: bool) -> void:
	var b = _buildings.get(bid)
	if b == null or not _base.has(bid):
		return
	var tex: Texture2D = _base[bid]
	var path: String = art_path(bid, state)
	var has_art: bool = path != "" and (ResourceLoader.exists(path) or FileAccess.file_exists(path))
	if has_art:
		var t: Texture2D = _load.call(path)
		if t != null:
			tex = t
	b.set_look(tex, fade and not Settings.reduced_motion())
	_light_ground(bid, state if has_art else GrowthScript.REPAIRED)


## The painting's plaza is lit by the repaired town: in front of a dark building it goes dark,
## in front of a thriving one it catches more light.
func _light_ground(bid: String, state: String) -> void:
	var old: Node = _ground.get_node_or_null(bid)
	if old != null:
		_ground.remove_child(old)
		old.queue_free()
	var row: Dictionary = GrowthScript.data().get("ground", {}).get(bid, {})
	if row.is_empty() or state == GrowthScript.REPAIRED:
		return
	var g := TextureRect.new()
	g.name = bid
	g.texture = FxTextures.get_tex("soft")
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.modulate = Color.html(str(row[state]))
	if state == GrowthScript.THRIVING:
		g.material = FxParticles.additive()
	g.set_meta("rect", row["rect"])
	_ground.add_child(g)
	var r: Array = row["rect"]
	g.position = Vector2(float(r[0]), float(r[1])) * _k
	g.size = Vector2(float(r[2]), float(r[3])) * _k


## A few motes of light rise from the building, and a line over it says what happened.
func _moment(changed: Array) -> void:
	if not is_inside_tree():
		return
	var bid: String = str(changed[0])
	var b: Control = _buildings[bid]
	if not Settings.reduced_motion():
		for id in changed:
			var t: Control = _buildings[id]
			var p: CPUParticles2D = FxParticles.make({"tex": "soft", "n": 26, "life": 2.2, "vary": 0.4, "burst": 0.35, "dir": -90, "spread": 24,
				"speed": [14, 46], "size": [3, 8], "area": [t.size.x * 0.8, t.size.y * 0.5], "grow": "shrink", "add": true, "colors": ["#ffd98ac0", "#ffb54a00"]}, Color.WHITE, "town_moment")
			p.position = t.position + t.size * Vector2(0.5, 0.65)
			p.one_shot = true
			p.emitting = true
			add_child(p)
			p.finished.connect(p.queue_free)
	if _toast != null and is_instance_valid(_toast):
		_toast.queue_free()
	var panel := PanelContainer.new()
	_toast = panel
	panel.name = "Toast"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", CardScript.flat(Color(0.07, 0.05, 0.04, 0.94), Color(0.78, 0.6, 0.32), 1, 4, 9))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	panel.add_child(col)
	var names: Array = changed.map(func(id): return str(_buildings[id].title))
	var head: Label = CardScript.title_label(", ".join(names), 15, 0.0)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var line: Label = CardScript.label(GrowthScript.change_line(str(_shown[bid])), 13, CardScript.TEXT, false)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(line)
	add_child(panel)
	panel.reset_size()
	var w: Vector2 = panel.get_combined_minimum_size()
	# (right of the town's 900 design pixels stands the roster)
	var right: float = 900.0 * _k  # structural
	var at := Vector2(b.position.x + (b.size.x - w.x) / 2.0, b.position.y - w.y - 8.0)
	panel.position = at.clamp(Vector2(6, 48), Vector2(maxf(right - w.x - 6.0, 6.0), maxf(size.y - w.y - 6.0, 48.0)))
	if not Settings.reduced_motion():
		panel.modulate.a = 0.0
		var tw: Tween = panel.create_tween()
		tw.tween_property(panel, "modulate:a", 1.0, 0.35)
		tw.tween_interval(TOAST_SEC)
		tw.tween_property(panel, "modulate:a", 0.0, 0.6)
		tw.tween_callback(panel.queue_free)
	else:
		panel.create_tween().tween_callback(panel.queue_free).set_delay(TOAST_SEC)


func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.queue_free()
