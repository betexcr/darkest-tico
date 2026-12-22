extends VBoxContainer

## The hero's name on the sheet in town, with a pencil to change it (P9-32). The pencil swaps
## the title for a text field with Guardar / Cancelar; the rules are GameState's
## (rename_block_reason, rename_hero) and the reason of a refused name shows under the field.
## `name_changed(message)` fires after the change, with the line for the hub.

signal name_changed(message: String)

const C := preload("res://scripts/ui/tooltip_card.gd")
const HeroNamesScript := preload("res://scripts/domain/hero_names.gd")

var hero: Dictionary = {}
var _row: HBoxContainer
var _title: Label
var _pencil: Button
var _edit_row: HBoxContainer
var _field: LineEdit
var _save: Button
var _why: Label


func setup(h: Dictionary, title_size: int = 22) -> void:
	hero = h
	add_theme_constant_override("separation", 3)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 8)
	_title = C.title_label(str(h.get("name", "?")), title_size, 0.0)
	_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	_row.add_child(_title)
	_pencil = Button.new()
	_pencil.name = "Rename"
	_pencil.text = "✎"
	C.set_font_size(_pencil, 15)
	_pencil.custom_minimum_size = Vector2(30, 28)
	_pencil.tooltip_text = tr("Cambiar el nombre\nMáximo %d letras. Se ve en todas partes: la cuadrilla, las peleas y los avisos.") % HeroNamesScript.max_length()
	_pencil.pressed.connect(_open)
	_row.add_child(_pencil)
	add_child(_row)
	_edit_row = HBoxContainer.new()
	_edit_row.add_theme_constant_override("separation", 6)
	_edit_row.visible = false
	_field = LineEdit.new()
	_field.name = "Name"
	_field.max_length = HeroNamesScript.max_length()
	_field.custom_minimum_size = Vector2(190, 0)
	_field.tooltip_text = tr("Nombre nuevo\nLetras, números, espacios, guion y apóstrofo.")
	C.set_font_size(_field, 15)
	_field.text_changed.connect(func(_t): _check())
	_field.text_submitted.connect(func(_t): _apply())
	_edit_row.add_child(_field)
	_save = Button.new()
	_save.name = "Save"
	_save.text = tr("Guardar")
	C.set_font_size(_save, 13)
	_save.pressed.connect(_apply)
	_edit_row.add_child(_save)
	var cancel := Button.new()
	cancel.name = "Cancel"
	cancel.text = tr("Cancelar")
	C.set_font_size(cancel, 13)
	cancel.pressed.connect(_close)
	_edit_row.add_child(cancel)
	add_child(_edit_row)
	_why = C.label("", 12, C.BAD, false)
	_why.visible = false
	add_child(_why)


func _open() -> void:
	_row.visible = false
	_edit_row.visible = true
	_field.text = str(hero.get("name", ""))
	_check()
	_field.grab_focus()
	_field.select_all()


func _close() -> void:
	_row.visible = true
	_edit_row.visible = false
	_why.visible = false
	_pencil.grab_focus()


func _check() -> void:
	var why: String = GameState.rename_block_reason(hero, _field.text)
	_why.text = why
	_why.visible = why != ""
	_save.disabled = why != ""


func _apply() -> void:
	if GameState.rename_block_reason(hero, _field.text) != "":
		_check()
		return
	var msg: String = GameState.rename_hero(hero, _field.text)
	_title.text = str(hero.get("name", "?"))
	_close()
	name_changed.emit(msg)
