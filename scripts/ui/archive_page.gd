extends HBoxContainer

## One tab of the Archivo Familiar (scripts/ui/archive_card.gd): a scrolling list on the left,
## the picked row's detail on the right. Moving the focus through the list (arrows, Tab) shows
## each row, so the keyboard reads the whole page without pressing anything.
## A page fills the list in `build()` with `add_row` / `add_head` and the detail in `fill(id)`.

const C := preload("res://scripts/ui/tooltip_card.gd")

const LIST_W := 300.0
const DETAIL_W := 520.0

## Row ids in list order (tests and links use them).
var ids: Array = []
var selected: String = ""

var _head: VBoxContainer
var _list: VBoxContainer
var _detail: VBoxContainer
var _detail_scroll: ScrollContainer
var _group := ButtonGroup.new()
var _rows: Dictionary = {}


func _init() -> void:
	add_theme_constant_override("separation", 10)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(LIST_W, 0)
	add_child(left)
	_head = VBoxContainer.new()
	_head.add_theme_constant_override("separation", 4)
	left.add_child(_head)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	left.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Room for the focus ring, which draws outside the row.
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 3)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(_list)
	scroll.add_child(pad)
	var line := ColorRect.new()
	line.color = Color(C.BORDER, 0.35)
	line.custom_minimum_size = Vector2(1, 0)
	add_child(line)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.custom_minimum_size = Vector2(DETAIL_W + 14.0, 0)
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_detail_scroll)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 7)
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.add_child(_detail)


# --- For each page ------------------------------------------------------------------------

## Fills the list. Called once, when the tab is first shown.
func build() -> void:
	pass


## Fills the detail column (already empty) with row `id`.
func fill(_id: String) -> void:
	pass


# --- List ---------------------------------------------------------------------------------

func add_head(c: Control) -> void:
	_head.add_child(c)


func add_section(text: String) -> void:
	_list.add_child(C.section(text))


func add_row(id: String, text: String, color: Color = C.TEXT) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = _group
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size = Vector2(LIST_W - 20.0, 0)
	b.tooltip_text = text
	C.set_font_size(b, 13)
	b.add_theme_color_override("font_color", color)
	b.pressed.connect(show_row.bind(id))
	b.focus_entered.connect(show_row.bind(id))
	_list.add_child(b)
	_rows[id] = b
	ids.append(id)
	return b


func clear_rows() -> void:
	ids.clear()
	_rows.clear()
	_clear(_list)


## Shows row `id` ("" or an unknown one = the first).
func show_row(id: String = "") -> void:
	if not _rows.has(id):
		id = str(ids[0]) if not ids.is_empty() else ""
	if id == selected and _detail.get_child_count() > 0:
		return
	selected = id
	for k in _rows:
		_rows[k].set_pressed_no_signal(k == id)
	_clear(_detail)
	if id == "":
		return
	fill(id)
	_detail_scroll.scroll_vertical = 0


## The keyboard starts on the shown row.
func focus_list() -> void:
	if _rows.has(selected):
		_rows[selected].grab_focus()


# --- Detail parts -------------------------------------------------------------------------

func add(c: Control) -> Control:
	_detail.add_child(c)
	return c


func text(s: String, size: int = 14, color: Color = C.TEXT) -> void:
	add(C.label(s, size, color, true, DETAIL_W))


func title(s: String) -> void:
	add(C.title_label(s, 19, DETAIL_W))


func chips(list: Array) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 4)
	for c in list:
		row.add_child(c)
	add(row)


## Two columns of "name: value" pairs.
func facts(pairs: Array, columns: int = 2) -> void:
	add(facts_grid(pairs, DETAIL_W, columns))


static func facts_grid(pairs: Array, width: float, columns: int) -> Control:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 3)
	for p in pairs:
		var l := C.label("%s: %s" % [p[0], p[1]], 13, C.TEXT, true, (width - 12.0 * (columns - 1)) / columns)
		grid.add_child(l)
	return grid


static func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
