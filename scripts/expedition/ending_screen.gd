extends Control

## The finale of the campaign (P6-42, doc 05 §3.3): after the last act of the Portón the heir
## chooses an ending (data/story.json finale.endings, GameState.choose_ending). Page 1: the
## contract waits for a signature, one button per ending (an ending that needs every memory is
## greyed out with its hint). Page 2: the chosen ending, its picture and how the campaign went.
## Built in code; main.gd shows it whenever GameState.finale_pending() is true.

signal finished
## P9-12a: Otra vuelta, from the last page: an empty slot and the clauses signed.
signal another_round(slot: int, clauses: Array)

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const StoryScript := preload("res://scripts/domain/story.gd")
const RegionProgressScript := preload("res://scripts/domain/region_progress.gd")
const ClausesScript := preload("res://scripts/domain/clauses.gd")
const RoundCardScript := preload("res://scripts/ui/round_card.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")

const GOLD := Color(0.95, 0.82, 0.55)
const DIM := Color(0.62, 0.58, 0.52)
const TEXT := Color(0.9, 0.86, 0.8)
const BG_PATH := "res://assets/ui_bg/porton_bg.png"
const FALLBACK_BG := "res://assets/ui_bg/expedition_bg.png"
## Picture of each ending: assets/ui_bg/ending_<id>.png (tools/art_manifest.json `ending_<id>`).
const ENDING_ART := "res://assets/ui_bg/ending_%s.png"

## The ending's picture never gets shorter than this when the page has to fit (P7-08).
const PICTURE_MIN_H := 140.0
## Room kept free above and below the panel.
const SCREEN_MARGIN := 24.0

var _body: VBoxContainer
var _picture: TextureRect
var _panel: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	for path in [BG_PATH, FALLBACK_BG]:
		if ResourceLoader.exists(path):
			bg.texture = load(path) as Texture2D
			break
	add_child(bg)
	var dark := ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.color = Color(0, 0, 0, 0.78)
	add_child(dark)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	_panel = panel
	panel.custom_minimum_size = Vector2(760, 0)
	panel.add_theme_stylebox_override("panel", _box(Color(0.07, 0.05, 0.06, 0.96), Color(0.62, 0.48, 0.25), 2))
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	margin.add_child(_body)
	_show_choice()


# --- Page 1: the contract ------------------------------------------------------------

func _show_choice() -> void:
	_clear()
	var acts: Array = StoryScript.acts()
	_body.add_child(_label(tr("El contrato"), 30, GOLD))
	if not acts.is_empty():
		_body.add_child(_text(str(acts[acts.size() - 1].get("after", ""))))
	_body.add_child(_label(tr("¿Qué hace con el contrato del abuelo?"), 18, GOLD))
	for e in GameState.available_endings():
		var b := Button.new()
		b.text = str(e.get("choice", ""))
		b.custom_minimum_size = Vector2(420, 42)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		CardScript.set_font_size(b, 18)
		if bool(e.get("available", false)):
			b.tooltip_text = "%s\n%s" % [str(e.get("choice", "")), _effect_line(e)]
			b.pressed.connect(_choose.bind(str(e.get("id", ""))))
		else:
			b.disabled = true
			b.tooltip_text = "%s\n%s" % [str(e.get("choice", "")), str(e.get("hint", ""))]
		_body.add_child(b)
		if not bool(e.get("available", false)):
			_body.add_child(_label(str(e.get("hint", "")), 13, DIM))


## What an ending does to the hacienda, in plain words.
static func _effect_line(e: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if int(e.get("colones", 0)) != 0:
		parts.append(I18n.t("%+d ₡ para la hacienda") % int(e["colones"]))
	if int(e.get("colones_pct", 0)) != 0:
		parts.append(I18n.t("la hacienda pierde el %d%% de sus colones") % absi(int(e["colones_pct"])) if int(e["colones_pct"]) < 0 \
			else I18n.t("la hacienda gana un %d%% de colones") % int(e["colones_pct"]))
	if bool(e.get("end_mutations", false)):
		parts.append(I18n.t("se acaban las mutaciones en todas las regiones"))
	return (I18n.t("Efecto: %s.") % [", ".join(parts)]) if not parts.is_empty() else I18n.t("La historia termina aquí.")


func _choose(ending_id: String) -> void:
	var e: Dictionary = GameState.choose_ending(ending_id)
	if e.is_empty():
		return
	SaveService.save_game()
	Achievements.check("ending")
	_show_ending(e)


# --- Page 2: the ending --------------------------------------------------------------

func _show_ending(e: Dictionary) -> void:
	_clear()
	_body.add_child(_label(str(StoryScript.finale().get("epilogue_title", "")), 16, DIM))
	_body.add_child(_label(str(e.get("title", "")), 30, GOLD))
	var art: String = ENDING_ART % str(e.get("id", ""))
	if ResourceLoader.exists(art):
		_picture = TextureRect.new()
		_picture.texture = load(art) as Texture2D
		_picture.custom_minimum_size = Vector2(560, 315)
		_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_body.add_child(_picture)
	_body.add_child(_text(str(e.get("text", ""))))
	_body.add_child(_label(_effect_line(e), 14, DIM))
	_body.add_child(_label(" · ".join(stats_lines()), 14, DIM))
	_body.add_child(_label(tr("La hacienda sigue: puede seguir jugando con su cuadrilla."), 13, DIM))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_body.add_child(row)
	var b := Button.new()
	b.text = tr("Volver a la hacienda")
	b.custom_minimum_size = Vector2(260, 42)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	CardScript.set_font_size(b, 18)
	b.pressed.connect(func(): finished.emit())
	row.add_child(b)
	var again := Button.new()
	again.name = "AnotherRound"
	again.text = tr("Otra vuelta…")
	again.tooltip_text = tr("Otra vuelta\nUna campaña nueva, en otra partida, con cláusulas que la hacen más dura. Esta queda guardada.")
	again.custom_minimum_size = Vector2(200, 42)
	CardScript.set_font_size(again, 18)
	again.pressed.connect(show_round)
	row.add_child(again)
	_fit_picture.call_deferred()


## P9-12a: the clauses of an Otra vuelta, or the notice that the three slots are taken.
func show_round() -> AcceptDialog:
	var slot: int = SaveService.free_slot()
	if slot == 0:
		return RoundCardScript.no_room(self)
	return RoundCardScript.open(self, slot, func(ids): another_round.emit(slot, ids))


## P7-08 (found by tools/ui_audit.gd): at a big "Tamaño del texto" the page outgrew the screen
## and "Volver a la hacienda" fell off the bottom. The picture gives way first.
func _fit_picture() -> void:
	if _picture == null or not is_instance_valid(_picture) or _panel == null:
		return
	var spare: float = get_viewport_rect().size.y - 2.0 * SCREEN_MARGIN - _panel.get_combined_minimum_size().y
	if spare < 0.0:
		var h: float = maxf(_picture.custom_minimum_size.y + spare, PICTURE_MIN_H)
		_picture.custom_minimum_size = Vector2(h * 16.0 / 9.0, h)


## How the campaign went, for the last page.
static func stats_lines() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	out.append(I18n.t("Semanas: %d") % GameState.week)
	# P9-83: the Bitácora in brief.
	var rec: Dictionary = GameState.records
	out.append(I18n.t("Expediciones: %d, cumplidas: %d") % [RecordsScript.total(rec, "expeditions"), RecordsScript.total(rec, "objective")])
	out.append(I18n.t("Peleas ganadas: %d") % RecordsScript.total(rec, "fights"))
	out.append(I18n.t("Regiones limpiadas: %d") % RegionProgressScript.cleared_count(GameState.regions_cleared))
	out.append(I18n.t("Héroes en la hacienda: %d") % GameState.roster.filter(func(h): return not bool(h.get("dead", false))).size())
	out.append(I18n.t("Caídos: %d") % RecordsScript.dead_count(rec))
	if not GameState.clauses.is_empty():
		var wins: Array = Records.get_record("wins", [])
		var now: int = ClausesScript.condena(GameState.clauses)
		var record: bool = not wins.is_empty() and now > int(ClausesScript.best_win(wins.slice(0, -1)).get("condena", 0))
		out.append((I18n.t("Condena: %d (¡récord!)") if record else I18n.t("Condena: %d")) % now)
	return out


# --- Helpers -----------------------------------------------------------------------------

func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)  # out at once, or _fit_picture measures both pages
		c.queue_free()


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	CardScript.set_font_size(l, size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(720, 0)
	return l


func _text(text: String) -> Label:
	var l := _label(text, 16, TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb
