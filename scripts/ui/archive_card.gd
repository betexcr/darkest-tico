extends PanelContainer

## Archivo Familiar (P9): the hacienda's records in one dialog, one tab per book. The hub opens it
## with its "Archivo" button or F2 (scripts/ui/archive_button.gd). Tabs are TABS rows; each page
## is an archive_page.gd script, built the first time its tab is shown.

const C := preload("res://scripts/ui/tooltip_card.gd")

const TABS := [  # i18n
	["bitacora", "Bitácora", "res://scripts/ui/archive_log_page.gd"],
	["bestiario", "Bestiario", "res://scripts/ui/archive_bestiary_page.gd"],
	["cuentas", "Cuentas", "res://scripts/ui/archive_accounts_page.gd"],
	["logros", "Logros", "res://scripts/ui/archive_achievements_page.gd"],
]
const BODY_H := 440.0
const DIALOG_META := "archive_dialog"

var tab: String = ""
var _pages: Dictionary = {}
var _buttons: Dictionary = {}
var _body: MarginContainer
var _keys_hint: Label


## Shows the Archivo over `host` (a second call while it is open closes it). `start` is a tab
## id, `row` a row of that tab.
static func open(host: Node, start: String = "", row: String = "") -> AcceptDialog:
	var old = host.get_meta(DIALOG_META, null) if host.has_meta(DIALOG_META) else null
	if is_instance_valid(old) and old is AcceptDialog and not old.is_queued_for_deletion():
		old.hide()
		return null
	var dlg := AcceptDialog.new()
	dlg.name = "Archivo"
	dlg.title = I18n.t("Archivo Familiar")
	dlg.ok_button_text = I18n.t("Cerrar")
	var card = (load("res://scripts/ui/archive_card.gd") as GDScript).new()
	dlg.add_child(card)
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free()
	)
	host.set_meta(DIALOG_META, dlg)
	host.add_child(dlg)
	card.show_tab(start if start != "" else str(TABS[0][0]), row)
	dlg.popup_centered()
	card.focus_page.call_deferred()
	return dlg


func _init() -> void:
	name = "ArchiveCard"
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_to_group("pad_tabs")  # P9-81: LB / RB
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	col.add_child(head)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var id: String = TABS[i][0]
		var b := Button.new()
		b.text = "%d · %s" % [i + 1, tr(TABS[i][1])]
		b.toggle_mode = true
		b.button_group = group
		C.set_font_size(b, 15)
		b.pressed.connect(show_tab.bind(id))
		head.add_child(b)
		_buttons[id] = b
		if i in [0, TABS.size() - 1]:
			Gamepad.badge(b, "pad_tab_prev" if i == 0 else "pad_tab_next")
	var hint := C.label(tr("F2 abre y cierra · 1–%d cambian de libro · flechas, la lista") % TABS.size(), 11, C.HINT, false)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(hint)
	_keys_hint = hint
	_on_device(Gamepad.active)
	Gamepad.device_changed.connect(_on_device)
	col.add_child(C.rule())
	_body = MarginContainer.new()
	_body.custom_minimum_size = Vector2(0, BODY_H)
	col.add_child(_body)


func show_tab(id: String, row: String = "") -> void:
	if not _buttons.has(id):
		id = str(TABS[0][0])
	tab = id
	if not _pages.has(id):
		for t in TABS:
			if t[0] == id:
				_pages[id] = (load(t[2]) as GDScript).new()
				_body.add_child(_pages[id])
				_pages[id].build()
	for k in _pages:
		_pages[k].visible = k == id
	for k in _buttons:
		_buttons[k].set_pressed_no_signal(k == id)
	_pages[id].show_row(row if row != "" else str(_pages[id].selected))


func _on_device(pad: bool) -> void:
	_keys_hint.modulate.a = 0.0 if pad else 1.0


func pad_tab(step: int) -> void:
	var at: int = 0
	for i in TABS.size():
		if TABS[i][0] == tab:
			at = i
	show_tab(str(TABS[posmod(at + step, TABS.size())][0]))
	focus_page()


func page() -> Control:
	return _pages.get(tab)


func focus_page() -> void:
	if is_inside_tree() and page() != null:
		page().focus_list()


## F2 closes; 1–9 pick a tab. The dialog is its own window, so the screen behind gets neither.
func _shortcut_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_F2:
		var w := get_window()
		if w is AcceptDialog:
			w.hide()
		get_viewport().set_input_as_handled()
	elif k.keycode >= KEY_1 and k.keycode < KEY_1 + TABS.size():
		show_tab(str(TABS[k.keycode - KEY_1][0]))
		focus_page()
		get_viewport().set_input_as_handled()
