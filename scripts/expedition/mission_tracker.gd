extends PanelContainer

## The mission's tracker on the expedition screen (P9-10): under the Luz bar, over the party's heads. What
## to do, how much is done (a bar and "7 de 12") and the mission's own notes (a clue, the neighbour's PV).
## It takes no clicks. Data: GameState.mission_tracker().

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const WIDTH := 320.0
## Large text widens it, but never into the event panel in the middle of the screen.
const MAX_WIDTH := 338.0
const DONE := Color(0.62, 0.86, 0.52)

var _shown: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := CardScript.flat(Color(0.05, 0.04, 0.035, 0.82), Color(CardScript.BORDER, 0.55), 1, 4, 8)
	box.content_margin_top = 5
	box.content_margin_bottom = 6
	add_theme_stylebox_override("panel", box)


func _ready() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_top = 48.0
	offset_right = -20.0
	offset_left = -20.0
	Settings.changed.connect(func(k: String, _v): if k == "text_scale": _rebuild())


func show_mission(t: Dictionary) -> void:
	visible = not t.is_empty()
	if t == _shown:
		return
	_shown = t.duplicate(true)
	_rebuild()


func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if _shown.is_empty():
		return
	var width: float = minf(CardScript.scaled(int(WIDTH)), MAX_WIDTH)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(width, 0)
	col.add_theme_constant_override("separation", 3)
	add_child(col)
	var done: bool = bool(_shown["done"])
	var failed: bool = bool(_shown["failed"])
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := CardScript.title_label(str(_shown["title"]), 14, 0.0)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if done or failed:
		head.add_child(CardScript.chip(tr("Cumplido") if done else tr("Perdido"), DONE if done else CardScript.BAD, 10, CardScript.tone_mark(done)))
	elif int(_shown["need"]) > 1:
		head.add_child(CardScript.label(tr("%d de %d") % [int(_shown["have"]), int(_shown["need"])], 14, CardScript.TEXT, false))
	col.add_child(head)
	if int(_shown["need"]) > 1:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 6)
		bar.max_value = int(_shown["need"])
		bar.value = int(_shown["have"])
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("background", CardScript.flat(Color(0.14, 0.11, 0.09), Color(CardScript.BORDER, 0.4), 1, 2, 0))
		bar.add_theme_stylebox_override("fill", CardScript.flat(DONE if done else CardScript.GOLD.darkened(0.15), Color.TRANSPARENT, 0, 2, 0))
		col.add_child(bar)
	if str(_shown["line"]) != "" and not done and not failed:
		col.add_child(CardScript.label(str(_shown["line"]), 12, CardScript.MUTED.lightened(0.25), true, width))
	if _shown.has("guest"):
		col.add_child(_guest_row(int(_shown["guest"][0]), int(_shown["guest"][1])))
	for n in _shown["notes"]:
		col.add_child(_note(str(n), width))
	_ignore_mouse(self)
	# Down to its content again, growing left and down from the corner under the Luz bar.
	offset_left = offset_right
	offset_bottom = offset_top


## The neighbour's PV (P9-10d): portrait when there is one, a red bar and the number.
func _guest_row(hp: int, hp_max: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var pic: String = GameState.guest_picture()
	if pic != "":
		row.add_child(CardScript.picture(pic, 36.0))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = hp_max
	bar.value = hp
	bar.add_theme_stylebox_override("background", CardScript.flat(Color(0.14, 0.11, 0.09), Color(CardScript.BORDER, 0.4), 1, 2, 0))
	bar.add_theme_stylebox_override("fill", CardScript.flat(Color(0.72, 0.16, 0.14), Color.TRANSPARENT, 0, 2, 0))
	row.add_child(bar)
	row.add_child(CardScript.label(tr("PV %d/%d") % [hp, hp_max], 13, CardScript.TEXT, false))
	return row


## A note keeps the tone its writer gave it (ResultTone): bad ones red with a ▼.
func _note(text: String, width: float) -> Label:
	var tone: int = ResultTone.of(text) if ResultTone.has(text) else 0
	return CardScript.label((CardScript.tone_mark(tone > 0) + " " if tone != 0 else "") + text.strip_edges(), 12,
		CardScript.GOOD if tone > 0 else (CardScript.BAD if tone < 0 else CardScript.TEXT), true, width)


func _ignore_mouse(n: Node) -> void:
	for c in n.get_children():
		if c is Control:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(c)
