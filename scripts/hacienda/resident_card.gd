extends RefCounted

## A conversation with a resident of the town (P9-41, doc 02 §12.3): portrait on the left, what they
## say on the right and one button per answer, each with what it does written on it. With nothing new,
## a line about how the campaign goes. Closing without answering leaves it for later. Rules:
## scripts/domain/residents.gd; state and effects: GameState.resident_*.

const C := preload("res://scripts/ui/tooltip_card.gd")
const EpitaphsScript := preload("res://scripts/domain/epitaphs.gd")
const RecordsScript := preload("res://scripts/domain/records.gd")

const FACE := 200.0
## The words scroll past this height (720 px screens, text size 1.3).
const MAX_TEXT := 330.0


## Wider with a bigger text size, so the words take about the same lines.
static func text_w() -> float:
	return 480.0 * C.text_scale  # structural


static func open(hub, resident_id: String) -> AcceptDialog:
	var r: Dictionary = GameState.ResidentsScript.get_resident(resident_id)
	var step: Dictionary = GameState.resident_step(resident_id)
	var made: Array = hub._card_dialog(str(r["name"]), FACE + text_w() + 24.0)
	var dlg: AcceptDialog = made[0]
	dlg.name = "ResidentCard"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	made[1].add_child(row)
	row.add_child(_who(r))
	var right := VBoxContainer.new()
	right.name = "Talk"
	right.custom_minimum_size = Vector2(text_w(), 0)
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	if step.is_empty():
		dlg.ok_button_text = I18n.t("Volver")
		_say(right, "", PackedStringArray([GameState.ResidentsScript.idle_line(r, GameState.residents, GameState.resident_ctx())]))
	else:
		dlg.ok_button_text = I18n.t("Otro día")
		_say(right, str(step["title"]), GameState.ResidentsScript.lines(step["lines"], GameState.residents, GameState.resident_ctx()))
		for c in step["choices"]:
			right.add_child(_choice(hub, dlg, right, resident_id, c))
	hub.add_child(dlg)
	hub._popup_card(dlg)
	return dlg


static func portrait_path(r: Dictionary) -> String:
	var path: String = "res://assets/portraits/%s.png" % r["id"]
	return path if GameState.texture_exists(path) else str(r["art_fallback"])


static func _who(r: Dictionary) -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(FACE, 0)
	col.add_theme_constant_override("separation", 4)
	var pic: Control = C.picture(portrait_path(r), FACE - 6.0)
	pic.name = "Portrait"
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	col.add_child(pic)
	col.add_child(C.title_label(str(r["name"]), 18, FACE))
	col.add_child(C.label(str(r["label"]), 13, C.MUTED, true, FACE))
	return col


## The words, in a box that scrolls when they don't fit.
static func _say(right: VBoxContainer, title: String, lines: PackedStringArray) -> void:
	if title != "":
		right.add_child(C.title_label(title, 20, text_w()))
		right.add_child(C.rule())
	var scroll := ScrollContainer.new()
	scroll.name = "Words"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	scroll.add_child(col)
	for l in lines:
		if l != "":
			col.add_child(C.label(with_fallen(l), 15, C.TEXT, true, text_w() - 14.0))
	_fit.call_deferred(scroll, col)


## The words are as tall as they need, up to MAX_TEXT.
static func _fit(scroll: ScrollContainer, col: Control) -> void:
	scroll.custom_minimum_size.y = MAX_TEXT
	await scroll.get_tree().process_frame
	if is_instance_valid(scroll):
		var tall: float = col.get_combined_minimum_size().y
		scroll.custom_minimum_size.y = minf(tall, MAX_TEXT)
		scroll.focus_mode = Control.FOCUS_ALL if tall > MAX_TEXT else Control.FOCUS_NONE
		var dlg := scroll.get_window() as AcceptDialog
		if dlg != null:
			dlg.reset_size()
			dlg.popup_centered()


## "{fallen}" is the last one of the cuadrilla who died; "{m|f}" the word for a man or a woman.
static func with_fallen(s: String) -> String:
	var fallen: Array = GameState.records["fallen"]
	if s.contains("{") and not fallen.is_empty():
		s = EpitaphsScript.gendered(s, str(fallen[-1].get("sex", "m"))).replace("{fallen}", str(fallen[-1].get("name", "?")))
	return s


static func _choice(hub, dlg: AcceptDialog, right: VBoxContainer, resident_id: String, c: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Choice_" + str(c["id"])
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(text_w(), 0)
	C.set_font_size(b, 15)
	var why: String = GameState.resident_choice_block(c)
	var does: String = " · ".join(GameState.resident_effect_lines(c))
	b.text = str(c["choice"])
	for extra in [does, why]:
		if extra != "":
			b.text += "\n" + extra
	b.disabled = why != ""
	b.pressed.connect(func(): _answer(hub, dlg, right, resident_id, c))
	return b


static func _answer(hub, dlg: AcceptDialog, right: VBoxContainer, resident_id: String, c: Dictionary) -> void:
	var does: PackedStringArray = GameState.resident_effect_lines(c)
	var why: String = GameState.resident_answer(resident_id, str(c["id"]))
	for n in right.get_children():
		right.remove_child(n)
		n.queue_free()
	_say(right, str(c["choice"]), PackedStringArray([why if why != "" else str(c["after"])]))
	if why == "" and not does.is_empty():
		right.add_child(C.label(" · ".join(does), 14, C.GOLD, true, text_w()))
	dlg.ok_button_text = I18n.t("Volver")
	dlg.get_ok_button().grab_focus()
	hub._say(I18n.t("Conversó con %s.") % GameState.ResidentsScript.get_resident(resident_id)["name"])
