extends VBoxContainer

## One fighter on the battle stage: sprite + HP bar (+ stress bar for heroes) + name.
## Sprites: heroes use res://assets/sprites/<id>/<state>.png for STATES; missing states fall back
## to idle, and a missing idle falls back to the portrait passed to setup(). Enemies show only
## their portrait (assets/enemies/<id>.png) in a frame (owner 2026-11-28; ENEMY_POSE_SPRITES).
## "Animations" are pose swaps plus tweens (lunge, glow, shake, collapse, breathing).
## Feedback: floating numbers on hits/heals/stress/misses, and status icons above the
## fighter (res://assets/status/<id>.png; a coloured badge if the icon is missing).

signal clicked(unit)
## Equipment dropped on this hero from the inventory (message "" = ok).
signal equipment_dropped(message: String)

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
## Draw order of a fallen fighter; living ones stay at 0.
const DEAD_Z := -1
const STATES := ["idle", "attack", "cast", "hurt", "ailment", "dead"]
## Box each fighter's art is drawn in (P4-21, 1080p pass): heroes are cut-out sprites and
## may overlap a little (the row uses negative separation); enemies without sprites keep square
## portraits, drawn as framed squares standing on the same line.
const HERO_SIZE := Vector2(160, 262)
const ENEMY_SIZE := Vector2(142, 192)
## With more than 4 enemies on the stage they stack in two lines, smaller (owner 2026-11-19).
const ENEMY_COMPACT := Vector2(118, 160)  # 4 per line fit the half-stage, a 5th never does
## Owner 2026-11-28: enemy portraits are tall frames (the square picture cropped to fill them),
## sized by the controller to the room on the stage (set_portrait_width), never overlapping.
const PORTRAIT_ASPECT := 1.35  # structural: height / width of an enemy frame
const PORTRAIT_GAP := 18.0  # structural: px between enemy pictures, room for both frames and glows
const PORTRAIT_MAX_W := 180.0  # structural: with few enemies a frame grows up to this
## Enemies with battle sprites (P4-08) stand as cut-outs the same size as the heroes (owner
## 2026-11-22); compact, two lines of them still fit the stage's height.
const ENEMY_SPRITE_SIZE := HERO_SIZE
## Owner 2026-11-28: enemies use their portrait only, no pose sprites (true restores them).
const ENEMY_POSE_SPRITES := false
const ENEMY_SPRITE_COMPACT := Vector2(104, 170)
## Highlight colours (P4-21: a glow around the fighter instead of a line under it).
const GLOW_ACTIVE := Color(1.0, 0.82, 0.38)
const GLOW_ALLY := Color(0.45, 0.95, 0.55)
const GLOW_ENEMY := Color(1.0, 0.32, 0.26)
const OUTLINE_SHADER := """
shader_type canvas_item;
uniform vec4 glow : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float width = 5.0;
uniform float on = 0.0;
void fragment() {
	vec4 c = COLOR; // in Godot 4 COLOR already holds the texture × modulate
	float a = 0.0;
	for (int i = 0; i < 16; i++) {
		float ang = 6.2831853 * float(i) / 16.0;
		a = max(a, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * TEXTURE_PIXEL_SIZE * width).a);
	}
	float edge = clamp(a - c.a, 0.0, 1.0) * on;
	COLOR = vec4(mix(c.rgb, glow.rgb, edge * (1.0 - c.a)), max(c.a, edge * glow.a));
}
"""
static var _outline: Shader = null
const StressSystemScript := preload("res://scripts/domain/stress_system.gd")
const ContrastScript := preload("res://scripts/ui/contrast.gd")

const StatusEffectsScript := preload("res://scripts/domain/status_effects.gd")
const CampingSystemScript := preload("res://scripts/domain/camping_system.gd")
const AccountBadgeScript := preload("res://scripts/ui/account_badge.gd")
const IntentBadgeScript := preload("res://scripts/ui/intent_badge.gd")
## Status icons come from data/statuses.json (name, description, colour, letter); art in
## res://assets/status/<id>.png, or a coloured letter badge until it exists.
## Some effects share art: id -> icon file id.
const ICON_ALIAS := {"cuidando": "guardia"}
const ICON_SIZE := Vector2(24, 24)
const COLOR_SETTLED := Color(0.95, 0.9, 0.7)
const COLOR_DAMAGE := Color(1.0, 0.3, 0.25)
const COLOR_CRIT := Color(1.0, 0.85, 0.2)
const COLOR_HEAL := Color(0.45, 1.0, 0.5)
const COLOR_STRESS := Color(0.8, 0.6, 1.0)
const COLOR_MISS := Color(0.85, 0.85, 0.85)

var data: Dictionary = {}
var is_hero: bool = true
## Drawn as a cut-out sprite with a silhouette glow (heroes, and enemies that have sprites);
## otherwise a framed square portrait.
var _cutout: bool = true

var _tex: Dictionary = {}
var _holder: Control
var _sprite: TextureRect
## Enemy portrait frame (glows when highlighted); heroes glow along their silhouette.
var _frame: Panel
var _size: Vector2 = HERO_SIZE
var _active: bool = false
var _selectable: bool = false
var _targeted: bool = false
## A dragged piece of equipment could be dropped on this hero.
var _drop_hint: bool = false
## Heroes' outline material; set on the sprite only while it glows.
var _glow_mat: ShaderMaterial
var _hp_bar: ProgressBar
var _stress_bar: ProgressBar
var _name_label: Label
var _status_label: Label
var _status_row: HBoxContainer
var _status_tex: Dictionary = {}
var _idle_tween: Tween
var _dir: float = 1.0
## P7-10: the keyboard's target cursor is on this fighter (arrows / Tab pick, Enter confirms).
var _key_cursor: bool = false
## P7-10 (colour-blind safe): a shape over a fighter that can be picked: × an enemy to hit,
## + an ally to help, ▼ the keyboard cursor; the glow's colour is no longer the only sign.
var _marker: Label
const MARK_ENEMY := "×"
const MARK_ALLY := "+"
const MARK_CURSOR := "▼"


## Call before adding the unit to the tree.
func setup(unit_data: Dictionary, hero: bool, fallback_path: String) -> void:
	data = unit_data
	is_hero = hero
	# Party on the right facing left, enemies on the left facing right: lunges go toward the middle.
	_dir = -1.0 if hero else 1.0
	# Owner 2026-11-28: enemies show one picture, their portrait in its frame, with no pose
	# sprites (ENEMY_POSE_SPRITES re-enables assets/sprites/<id>/ for enemies).
	_cutout = hero
	if not hero and ENEMY_POSE_SPRITES:
		# Check the file too: *.import is git-ignored, so a fresh checkout has the PNG before Godot
		# imports it (load_texture reads it straight from disk then) and the enemy must still be a cut-out.
		var idle_path := "res://assets/sprites/%s/idle.png" % str(unit_data.get("id", ""))
		_cutout = ResourceLoader.exists(idle_path) or FileAccess.file_exists(idle_path)
	_size = HERO_SIZE if hero else _large((ENEMY_SPRITE_SIZE if _cutout else ENEMY_SIZE))
	alignment = BoxContainer.ALIGNMENT_END
	custom_minimum_size = Vector2(_size.x, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_constant_override("separation", 3)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CardScript.set_font_size(_status_label, 13)
	_status_label.add_theme_color_override("font_color", Color(0.95, 0.75, 0.45))
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_label)

	_status_row = HBoxContainer.new()
	_status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_status_row.custom_minimum_size = Vector2(0, ICON_SIZE.y)
	_status_row.add_theme_constant_override("separation", 3)
	add_child(_status_row)
	for id in StatusEffectsScript.defs():
		var path := "res://assets/status/%s.png" % str(ICON_ALIAS.get(id, id))
		if ResourceLoader.exists(path):
			_status_tex[id] = load(path)

	_holder = Control.new()
	_holder.custom_minimum_size = _size
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)

	_sprite = TextureRect.new()
	_sprite.size = _size
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Portraits fill their frame (cropped), so the frame and its glow hug the picture.
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if _cutout else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_sprite.pivot_offset = Vector2(_size.x / 2.0, _size.y)
	# Sprites are generated facing LEFT (hero attack poses: weapon in the right arm toward the
	# enemy); enemies are mirrored so they face the party on the right.
	_sprite.flip_h = not hero and _cutout  # portraits are shown as painted
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _cutout:
		if _outline == null:
			_outline = Shader.new()
			_outline.code = OUTLINE_SHADER
		_glow_mat = ShaderMaterial.new()
		_glow_mat.shader = _outline
	_holder.add_child(_sprite)
	if not _cutout:
		# The frame is the picture's child: it lunges, shakes and fades with it.
		_frame = Panel.new()
		_frame.position = Vector2(-3, -3)
		_frame.size = _size + Vector2(6, 6)
		_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frame.show_behind_parent = true  # the glow surrounds the picture, never tints it
		_sprite.add_child(_frame)
	_marker = Label.new()
	_marker.name = "TargetMark"
	_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_marker.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	CardScript.set_font_size(_marker, 26)
	_marker.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_marker.add_theme_constant_override("outline_size", 8)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.size = Vector2(_size.x, 40)
	_marker.position = Vector2(0, 2)
	_marker.z_index = 5
	_marker.visible = false
	_holder.add_child(_marker)
	_update_glow()

	_hp_bar = _make_bar(Color(0.72, 0.13, 0.13))
	add_child(_hp_bar)
	if hero:
		_stress_bar = _make_bar(Color(0.78, 0.74, 0.9))
		add_child(_stress_bar)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CardScript.set_font_size(_name_label, 13)
	_name_label.clip_text = true
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.resized.connect(_fit_name)
	add_child(_name_label)

	_load_textures(fallback_path)
	if not hero:
		# Details live in the enemy info panel (click); full data needs the Lentes del abuelo.
		tooltip_text = tr("%s — clic para ver") % data.get("name", "?")


## A hero who could take the piece of equipment being dragged glows green until the drag ends.
func _notification(what: int) -> void:
	if not is_hero:
		return
	if what == NOTIFICATION_DRAG_BEGIN:
		_drop_hint = _can_drop_data(Vector2.ZERO, get_viewport().gui_get_drag_data())
		_update_glow()
	elif what == NOTIFICATION_DRAG_END and _drop_hint:
		_drop_hint = false
		_update_glow()


func _can_drop_data(_at_position: Vector2, d: Variant) -> bool:
	return is_hero and d is Dictionary and str(d.get("kind", "")) == "item" \
		and GameState.is_equipment(str(d.get("id", ""))) and GameState.can_change_equipment(data) and not is_dead()


func _drop_data(_at_position: Vector2, d: Variant) -> void:
	var msg: String = GameState.equip(data, str(d.get("id", "")))
	Sfx.play("equip" if msg == "" else "ui_denied")
	equipment_dropped.emit(msg)
	refresh()


func _ready() -> void:
	refresh()
	rest()


func _make_bar(fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(_size.x - 20, 7)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.06, 0.06, 0.9)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	return bar


func _load_textures(fallback_path: String) -> void:
	# Heroes: the art set for their sex (GameState.sprite_id, owner 2026-11-19).
	var id: String = GameState.sprite_id(data) if is_hero else str(data.get("id", ""))
	for st in (STATES if is_hero or ENEMY_POSE_SPRITES else []):
		var p: String = "res://assets/sprites/%s/%s.png" % [id, st]
		var t: Texture2D = GameState.load_texture(p)
		if t != null:
			_tex[st] = t
	if not _tex.has("idle"):
		var fb: Texture2D = GameState.load_texture(fallback_path)
		if fb != null:
			_tex["idle"] = fb


func _show_state(state: String) -> void:
	_sprite.texture = _tex.get(state, _tex.get("idle", null))


## Where the fighter's picture is on the screen (P9-70: effects are drawn over it).
func art_rect() -> Rect2:
	return _holder.get_global_rect()


## The candle's light on the picture (P9-72); self_modulate, so the flashes keep their own.
func set_ambient(c: Color) -> void:
	_sprite.self_modulate = c


func is_dead() -> bool:
	return bool(data.get("dead", false))


## Long names under a narrow portrait shrink (down to 10 pt) instead of being cut off at both ends;
## at a larger "Tamaño del texto" they start bigger (P7-04).
func _fit_name() -> void:
	if _name_label == null or _name_label.size.x <= 0.0:
		return
	CardScript.fit_font_size(_name_label, 13, 10)


func refresh() -> void:
	_hp_bar.max_value = maxi(int(data.get("hp_max", 1)), 1)
	_hp_bar.value = int(data.get("hp", 0))
	if _stress_bar != null:
		_stress_bar.max_value = 200
		_stress_bar.value = int(data.get("stress", 0))
	_name_label.text = str(data.get("name", "?"))
	_fit_name()
	_status_label.text = _status_text()
	_refresh_status_icons()


## Icons for every active status effect (with turns left / stacks) and Guard.
func _refresh_status_icons() -> void:
	for c in _status_row.get_children():
		c.queue_free()
	if is_dead():
		return
	# P9-21: the danger sign of an announced attack goes first.
	var badge: Control = IntentBadgeScript.for_enemy(data)
	if badge != null:
		_status_row.add_child(badge)
	var account: Control = null if is_hero else AccountBadgeScript.for_enemy(data)  # P10
	if account != null:
		_status_row.add_child(account)
	for e in StatusEffectsScript.entries(data):
		_status_row.add_child(_make_status_icon(str(e["id"]), int(e["turns"]), int(e["value"]), int(e["stacks"])))
	# Buffs and curses that last N fights (camp skills, curios, town events) show too, the whole
	# time they are on the hero, in and out of combat (owner 2026-11-23).
	for b in data.get("camp_buffs", []):
		if b is Dictionary:
			_status_row.add_child(_make_buff_icon(b))


## Icon for a buff/curse that lasts N fights: the Chiva art for a blessing, Salado for a curse,
## the fights left in the corner and name, origin and mods on hover.
func _make_buff_icon(b: Dictionary) -> Control:
	var mods: Dictionary = b.get("mods", {})
	var bad: bool = CampingSystemScript.is_debuff(mods)
	var n: int = int(b.get("fights", 0))
	var box: Control = _make_status_icon("salado" if bad else "chiva", 0, 0)
	var forever: bool = n >= 99  # structural: the camp's "whole expedition" marker
	box.tooltip_text = "%s — %s\n%s · %s\n%s" % [str(b.get("name", "?")), tr("maldición") if bad else tr("bendición"),
		str(b.get("from", "fogata")).capitalize(),
		tr("toda la expedición") if forever else tr_n("%d pelea más", "%d peleas más", n) % n,
		CampingSystemScript.mods_text(mods)]
	if not forever:
		var l := Label.new()
		l.text = str(n)
		l.position = Vector2(ICON_SIZE.x - 10, ICON_SIZE.y - 14)
		CardScript.set_font_size(l, 11)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)
	# A thin coloured border tells these apart from the fight statuses of the same art.
	var rim := ReferenceRect.new()
	rim.border_color = Color(0.88, 0.35, 0.3) if bad else Color(1.0, 0.82, 0.48)
	rim.border_width = 1.5
	rim.editor_only = false
	rim.size = ICON_SIZE
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rim)
	return box


func _make_status_icon(id: String, turns: int, value: int, stacks: int = 1) -> Control:
	var d: Dictionary = StatusEffectsScript.def(id)
	var box := Control.new()
	box.custom_minimum_size = ICON_SIZE
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var tip: String = str(d.get("name", id))
	match id:
		"sangrado", "veneno", "quemado":
			tip += tr(" (%d PV por turno)") % value
		"sobado":
			tip += tr(" (+%d PV por turno)") % value
		"susto":
			tip += tr(" (+%d estrés por turno)") % value
		"santiguado":
			tip += tr_n(" (%d golpe)", " (%d golpes)", value) % value
	if stacks > 1:
		tip += " ×%d" % stacks
	if turns > 0 and turns < 90:
		tip += tr_n(" — %d turno", " — %d turnos", turns) % turns
	tip += "\n" + str(d.get("description", ""))
	box.tooltip_text = tip
	if _status_tex.has(id):
		var tr := TextureRect.new()
		tr.texture = _status_tex[id]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = ICON_SIZE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(tr)
	else:
		var badge := ColorRect.new()
		badge.color = Color.html(str(d.get("color", "#777777")))
		badge.size = ICON_SIZE
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(badge)
		var l := Label.new()
		l.text = str(d.get("letter", id.substr(0, 1).to_upper()))
		l.size = ICON_SIZE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		CardScript.set_font_size(l, 14)
		l.add_theme_color_override("font_color", ContrastScript.ink(badge.color))
		l.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.6) if ContrastScript.ink(badge.color) == Color.BLACK else Color.BLACK)
		l.add_theme_constant_override("outline_size", 4)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(l)
	# P7-10 (colour-blind safe): good or bad by shape too, ▲ / ▼ in the top-left corner.
	var tone := Label.new()
	tone.name = "Tone"
	tone.text = CardScript.tone_mark(not StatusEffectsScript.is_negative(id))
	tone.position = Vector2(-3, -6)
	CardScript.set_font_size(tone, 10)
	tone.add_theme_color_override("font_color", CardScript.BAD if StatusEffectsScript.is_negative(id) else CardScript.GOOD)
	tone.add_theme_color_override("font_outline_color", Color.BLACK)
	tone.add_theme_constant_override("outline_size", 4)
	tone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tone)
	var corner: String = ""
	if id == "santiguado":
		corner = str(value)
	elif stacks > 1:
		corner = "×%d" % stacks
	elif turns > 0 and turns < 90:
		corner = str(turns)
	if corner != "":
		var n := Label.new()
		n.text = corner
		n.position = Vector2(ICON_SIZE.x - 10, ICON_SIZE.y - 14)
		CardScript.set_font_size(n, 11)
		n.add_theme_color_override("font_outline_color", Color.BLACK)
		n.add_theme_constant_override("outline_size", 4)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(n)
	return box


## Floating text over the sprite that rises and fades (does not block the caller).
func float_text(text: String, color: Color, big: bool = false) -> void:
	if _holder == null or not is_inside_tree():
		return
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CardScript.set_font_size(l, 30 if big else 22)
	l.set_meta("audit_ok", "floating combat number: shows for about a second over the fighter it hit")
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(_size.x, 36)
	# Stack popups that arrive together so they don't overlap.
	var stacked: int = 0
	for c in _holder.get_children():
		if c.has_meta("popup"):
			stacked += 1
	l.set_meta("popup", true)
	l.position = Vector2(0, _size.y * 0.25 - stacked * 26)
	l.z_index = 1  # above the combat effects (P9-70)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(1.4, 1.4) if big and not Settings.reduced_motion() else Vector2.ONE
	_holder.add_child(l)
	var t := l.create_tween().set_parallel(true)
	t.tween_property(l, "position:y", l.position.y - 46.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "scale", Vector2.ONE, 0.25)
	t.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.75)
	t.chain().tween_callback(l.queue_free)


func _status_text() -> String:
	if is_dead():
		return tr("Caído")
	var parts: PackedStringArray = PackedStringArray()
	var aff: String = str(data.get("affliction_id", ""))
	if aff != "":
		parts.append(StressSystemScript.affliction_name(aff))
	var vir: String = str(data.get("virtud_id", ""))
	if vir != "":
		parts.append(StressSystemScript.virtud_name(vir))
	# Ailments and Guard are shown as icons (_refresh_status_icons).
	return " · ".join(parts)


func _resting_state() -> String:
	if is_dead():
		return "dead"
	if bool(data.get("al_borde", false)) or str(data.get("affliction_id", "")) != "" or StatusEffectsScript.any(data):
		return "ailment"
	return "idle"


## Go back to the resting pose (idle, ailment or dead) and breathe if alive.
func rest() -> void:
	refresh()
	_sprite.position = Vector2.ZERO
	_sprite.modulate = Color.WHITE
	var st: String = _resting_state()
	if st == "dead":
		_apply_dead_look()
		return
	_sprite.rotation_degrees = 0.0
	z_index = 0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_show_state(st)
	_start_idle()


func _start_idle() -> void:
	_stop_idle()
	_sprite.scale = Vector2.ONE
	# P7-10 "Reducir movimiento": the fighters stand still.
	if not Settings.idle_motion():
		return
	var dur: float = randf_range(1.1, 1.5)
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(_sprite, "scale", Vector2(1.0, 1.025), dur).set_trans(Tween.TRANS_SINE)
	_idle_tween.tween_property(_sprite, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_SINE)


func _stop_idle() -> void:
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	_idle_tween = null
	_sprite.scale = Vector2.ONE


## Enemy portraits shrink while more than 4 share the stage (they stack in two lines).
## A large enemy (size 2, P6-03) stands on two positions: a wider, somewhat taller box.
func _large(box: Vector2) -> Vector2:
	if is_hero or int(data.get("size", 1)) != 2:
		return box
	if not _cutout:
		return Vector2(box.x * 2.0 + PORTRAIT_GAP, box.y)  # two positions wide, same height
	return Vector2(box.x * 1.7, box.y * 1.15)


## Enemy portraits: a frame `w` px wide per position (CombatController.layout_enemy_row).
func set_portrait_width(w: float) -> void:
	if is_hero or _cutout:
		return
	_set_box(_large(Vector2(roundf(w), roundf(w * PORTRAIT_ASPECT))))


## P7-04: at a large text size the stage is shorter; a hero's sprite box shrinks (never
## below 200 px, the sprite keeps its aspect) so the name under it stays clear of the
## narration line. `room` is the height the hero row offers.
func fit_height(room: float) -> void:
	if not is_hero:
		return
	var others: float = get_combined_minimum_size().y - _holder.custom_minimum_size.y
	var h: float = clampf(floorf(room - others), 200.0, HERO_SIZE.y)
	if absf(h - _size.y) > 0.5:
		_set_box(Vector2(HERO_SIZE.x, h))


func _set_box(want: Vector2) -> void:
	if want == _size:
		return
	_size = want
	custom_minimum_size = Vector2(_size.x, 0)
	_holder.custom_minimum_size = _size
	_sprite.size = _size
	_sprite.pivot_offset = Vector2(_size.x / 2.0, _size.y)
	if _frame != null:
		_frame.size = _size + Vector2(6, 6)
	for bar in [_hp_bar, _stress_bar]:
		if bar != null:
			bar.custom_minimum_size.x = _size.x - 20


func set_compact(on: bool) -> void:
	if is_hero:
		return
	_set_box(_large((ENEMY_SPRITE_COMPACT if on else ENEMY_SPRITE_SIZE) if _cutout else (ENEMY_COMPACT if on else ENEMY_SIZE)))


func set_active(on: bool) -> void:
	_active = on
	_update_glow()
	_name_label.add_theme_color_override("font_color", Color(1, 0.9, 0.55) if on else Color(0.9, 0.9, 0.9))


## Highlight as a valid pick while the player chooses a target (green for allies,
## red for enemies).
func set_selectable(on: bool) -> void:
	_selectable = on
	_update_glow()
	_name_label.add_theme_color_override("font_color", Color(0.75, 1, 0.75) if (on and is_hero) else (Color(1, 0.7, 0.65) if on else Color(0.9, 0.9, 0.9)))


func set_targeted(on: bool) -> void:
	_name_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	_targeted = on
	_update_glow()


## P7-10: the keyboard's target cursor (expedition_screen moves it with the arrows / Tab).
func set_key_cursor(on: bool) -> void:
	_key_cursor = on
	_update_glow()


func has_key_cursor() -> bool:
	return _key_cursor


## The shape over the fighter (P7-10): ▼ under the keyboard cursor, × for an enemy that can be
## hit (or the current target), + for an ally that can be helped; nothing otherwise.
func marker_text() -> String:
	if _key_cursor:
		return MARK_CURSOR
	if _selectable or _drop_hint:
		return MARK_ALLY if is_hero else MARK_ENEMY
	if _targeted:
		return MARK_ENEMY
	return ""


func _update_marker(col: Color) -> void:
	if _marker == null:
		return
	var t: String = marker_text()
	_marker.text = t
	_marker.visible = t != ""
	_marker.size = Vector2(_size.x, 40)
	_marker.add_theme_color_override("font_color", GLOW_ACTIVE if _key_cursor else col.lightened(0.25))


## One glow at a time: a valid pick (green ally / red enemy) over the current target (red)
## over the fighter whose turn it is (gold). Heroes glow along their silhouette, enemy
## portraits in their frame.
func _update_glow() -> void:
	var on: bool = _selectable or _targeted or _active or _drop_hint or _key_cursor
	var col: Color = GLOW_ACTIVE
	if _drop_hint:
		col = GLOW_ALLY
	elif _selectable:
		col = GLOW_ALLY if is_hero else GLOW_ENEMY
	elif _targeted:
		col = GLOW_ENEMY
	_update_marker(col)
	if _cutout:
		if _sprite != null and _glow_mat != null:
			_glow_mat.set_shader_parameter("glow", col)
			_glow_mat.set_shader_parameter("on", 1.0)
			_glow_mat.set_shader_parameter("width", 9.0 if _key_cursor else (7.0 if (_selectable or _drop_hint) else 5.0))
			_sprite.material = _glow_mat if on else null
		return
	if _frame == null:
		return
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0)
	box.set_corner_radius_all(3)
	box.set_border_width_all((5 if _key_cursor else 3) if on else 2)
	box.border_color = col if on else Color(0.32, 0.24, 0.15, 0.95)
	if on:
		box.shadow_color = Color(col, 0.55)
		box.shadow_size = 14 if _selectable else 9
	_frame.add_theme_stylebox_override("panel", box)


## A tween for an action / hurt / heal / death motion, sped up by "Velocidad de combate"
## (P7-01, Settings).
func _fx_tween() -> Tween:
	# P7-10 "Reducir movimiento": the motions and flashes run faster (shorter) too.
	return create_tween().set_speed_scale(Settings.combat_speed() * Settings.motion_speed())


## Attack (lunge toward the other side) or cast (glow). Returns after the motion.
func play_action(state: String) -> void:
	_stop_idle()
	_show_state(state)
	Sfx.play("attack" if state == "attack" else "cast")
	var t := _fx_tween()
	if state == "attack":
		t.tween_property(_sprite, "position:x", 45.0 * _dir, 0.12).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(0.35)
		t.tween_property(_sprite, "position:x", 0.0, 0.2)
	else:
		t.tween_property(_sprite, "modulate", Color(1.5, 1.35, 1.0), 0.15)
		t.tween_interval(0.45)
		t.tween_property(_sprite, "modulate", Color.WHITE, 0.2)
	await t.finished
	rest()


## P9-71: frozen in the blow while the camera holds; play_hurt / play_death go on from here.
func hold_hit() -> void:
	_stop_idle()
	_show_state("hurt")
	_sprite.modulate = Color(1.6, 1.5, 1.35)


func play_hurt(amount: int = 0, crit: bool = false) -> void:
	_stop_idle()
	_show_state("hurt")
	Sfx.play("crit" if crit else "hit")
	if not is_hero:
		Sfx.play("enemy_hurt")
	if amount > 0:
		float_text(("¡-%d!" if crit else "-%d") % amount, COLOR_CRIT if crit else COLOR_DAMAGE, crit)
	# Impact: a white flash, then red, with a shake ("Reducir movimiento": a softer flash).
	_sprite.modulate = Color(1.4, 1.4, 1.4) if Settings.reduced_motion() else Color(2.2, 2.2, 2.2)
	var t := _fx_tween()
	t.tween_property(_sprite, "modulate", Color(1.7, 0.45, 0.45), 0.06)
	# "Sacudir al recibir golpes" off (P7-01): the flash only, no shake.
	if Settings.shake_on():
		for i in 3:
			t.tween_property(_sprite, "position:x", 7.0, 0.04)
			t.tween_property(_sprite, "position:x", -7.0, 0.04)
		t.tween_property(_sprite, "position:x", 0.0, 0.04)
	t.tween_property(_sprite, "modulate", Color.WHITE, 0.25)
	await t.finished
	rest()


func play_heal(hp_gain: int = 0, stress_relief: int = 0) -> void:
	Sfx.play("heal" if hp_gain > 0 else "stress_relief")
	if hp_gain > 0:
		float_text("+%d" % hp_gain, COLOR_HEAL)
	if stress_relief > 0:
		float_text(tr("-%d estrés") % stress_relief, COLOR_STRESS)
	var t := _fx_tween()
	t.tween_property(_sprite, "modulate", Color(0.7, 1.5, 0.8), 0.15)
	t.tween_property(_sprite, "modulate", Color.WHITE, 0.35)
	await t.finished
	refresh()


func play_death(amount: int = 0, crit: bool = false) -> void:
	_stop_idle()
	_show_state("hurt")
	Sfx.play("hit")
	Sfx.play("hero_death" if is_hero else "enemy_death")
	if amount > 0:
		float_text(("¡-%d!" if crit else "-%d") % amount, COLOR_CRIT if crit else COLOR_DAMAGE, crit)
	_sprite.modulate = Color(1.7, 0.45, 0.45)
	var t := _fx_tween()
	t.tween_property(_sprite, "modulate", Color.WHITE, 0.2)
	await t.finished
	_apply_dead_look()
	var t2 := _fx_tween()
	_sprite.modulate = Color(1, 1, 1, 0.0)
	t2.tween_property(_sprite, "modulate", Color(0.6, 0.55, 0.55, 0.9), 0.5)
	await t2.finished
	refresh()


## P10: its account is closed. It goes up and fades, with no blow and no body.
func play_settled() -> void:
	_stop_idle()
	Sfx.play("heal")
	float_text(tr("Cuenta saldada"), COLOR_SETTLED, true)
	var t := _fx_tween()
	t.tween_property(_sprite, "modulate", Color(1.25, 1.2, 1.0, 1.0), 0.35)
	await t.finished
	var t2 := _fx_tween().set_parallel(true)
	t2.tween_property(_sprite, "modulate", Color(1.25, 1.2, 1.0, 0.0), 0.9)
	t2.tween_property(_sprite, "position:y", _sprite.position.y - 40.0, 0.9)
	await t2.finished
	refresh()


func _apply_dead_look() -> void:
	_stop_idle()
	if bool(data.get("settled", false)):  # gone in peace: nothing lies there
		_sprite.modulate = Color(1, 1, 1, 0)
		z_index = DEAD_Z
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tooltip_text = ""
		return
	_show_state("dead")
	if not _tex.has("dead"):
		# No corpse sprite yet: tip the idle pose over.
		_sprite.rotation_degrees = -80.0 * _dir
	_sprite.modulate = Color(0.6, 0.55, 0.55, 0.9)
	# The fallen lie behind the living (the stage background sits at z -2), and a defeated
	# enemy is scenery: clicks go through it to whoever stands next to it.
	z_index = DEAD_Z
	if not is_hero:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tooltip_text = ""


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and (is_hero or not is_dead()):
		clicked.emit(self)
