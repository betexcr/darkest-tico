extends Button

## "Archivo" button in the hub's banner (P9): opens the Archivo Familiar
## (scripts/ui/archive_card.gd) over the town; F2 does the same and closes it again.

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const ArchiveCardScript := preload("res://scripts/ui/archive_card.gd")

var host: Node = null


func _init() -> void:
	name = "ArchiveButton"
	text = tr("Archivo")
	CardScript.set_font_size(self, 14)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = tr("Archivo Familiar (F2)\nLa Bitácora de las expediciones, el Bestiario de lo que se han topado y los Logros.")
	pressed.connect(open)


func _shortcut_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F2 and is_visible_in_tree():
		open()
		get_viewport().set_input_as_handled()


func open() -> void:
	ArchiveCardScript.open(host if is_instance_valid(host) else get_tree().root)
