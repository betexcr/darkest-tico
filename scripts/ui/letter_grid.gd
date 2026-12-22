extends RefCounted

## Writing with a gamepad (P9-81): A on a text field opens this card with the letters to pick. Where the
## system brings its own on-screen keyboard Godot can call (phones), that one opens instead.
## X erases, Y puts a space, Start accepts.

const C := preload("res://scripts/ui/tooltip_card.gd")

const COLUMNS := 10
const SMALL := "abcdefghijklmnñopqrstuvwxyzáéíóúü0123456789-'"  # notr (the letters themselves)


static func open(field: LineEdit) -> AcceptDialog:
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		field.edit()
		DisplayServer.virtual_keyboard_show(field.text, field.get_global_rect())
		return null
	var card := Card.new()
	card.field = field
	var dlg := ConfirmationDialog.new()
	dlg.name = "LetterGrid"
	dlg.title = I18n.t("Escribir")
	dlg.ok_button_text = I18n.t("Listo")
	dlg.cancel_button_text = I18n.t("Cancelar")
	card.dlg = dlg
	card.build()
	dlg.add_child(card)
	dlg.confirmed.connect(card.accept)
	dlg.visibility_changed.connect(func():
		if not dlg.visible:
			dlg.queue_free())
	field.add_child(dlg)
	dlg.popup_centered()
	card.first.grab_focus()
	Gamepad.badge(dlg.get_ok_button(), "pad_menu")
	return dlg


class Card extends VBoxContainer:
	var field: LineEdit
	var dlg: ConfirmationDialog
	var text: String = ""
	var first: Button
	var _shown: Label
	var _big: bool = true
	var _keys: Array = []

	func build() -> void:
		name = "Letters"
		add_theme_constant_override("separation", 8)
		text = field.text
		_big = text == ""
		_shown = C.title_label("", 22, 0.0)
		_shown.name = "Text"
		add_child(_shown)
		add_child(C.rule())
		var grid := GridContainer.new()
		grid.columns = COLUMNS
		add_child(grid)
		for ch in SMALL:
			var b := Button.new()
			b.custom_minimum_size = Vector2(44, 38)
			b.set_meta("letter", ch)
			C.set_font_size(b, 17)
			b.pressed.connect(func(): put(b.text))
			grid.add_child(b)
			_keys.append(b)
		first = _keys[0]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		add_child(row)
		for k in [[tr("Mayúsculas"), shift, "pad_tab_next"], [tr("Espacio"), put.bind(" "), "pad_y"], [tr("Borrar"), erase, "pad_x"]]:
			var b := Button.new()
			b.text = k[0]
			b.pressed.connect(k[1])
			row.add_child(b)
			Gamepad.badge(b, k[2])
		_refresh()

	func _input(event: InputEvent) -> void:
		for a in {"pad_x": erase, "pad_y": put.bind(" "), "pad_tab_next": shift, "pad_tab_prev": shift, "pad_menu": done}:
			if event.is_action_pressed(a):
				{"pad_x": erase, "pad_y": put.bind(" "), "pad_tab_next": shift, "pad_tab_prev": shift, "pad_menu": done}[a].call()

	func put(ch: String) -> void:
		if field.max_length <= 0 or text.length() < field.max_length:
			text += ch
		_big = ch == " "
		_refresh()

	func erase() -> void:
		text = text.left(-1)
		_big = text == "" or text.ends_with(" ")
		_refresh()

	func shift() -> void:
		_big = not _big
		_refresh()

	func done() -> void:
		accept()
		dlg.hide()

	func accept() -> void:
		field.text = text
		field.text_changed.emit(text)

	func _refresh() -> void:
		_shown.text = text + "_"
		for b in _keys:
			var ch: String = b.get_meta("letter")
			b.text = ch.to_upper() if _big else ch
