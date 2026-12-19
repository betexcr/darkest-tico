extends Button

## "?" button that opens the Glosario (P7-03, `scripts/ui/glossary_card.gd`) over the screen
## it sits on; F1 does the same from anywhere on that screen and closes it again. The hub
## banner and the expedition top bar (map and combat) each add one.
## `context` (optional) returns the category or entry to open on, e.g. "estados" in a fight.

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const GlossaryCardScript := preload("res://scripts/ui/glossary_card.gd")

var context: Callable = Callable()
## The screen the dialog goes on (the hub, the expedition screen); else the current scene.
var host: Node = null


func _init() -> void:
	name = "GlossaryButton"
	text = "?"
	CardScript.set_font_size(self, 17)
	custom_minimum_size = Vector2(34, 34)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = tr("Glosario (F1)\nLas reglas, los estados, los elementos, la Luz y los edificios, explicados.")
	pressed.connect(open)


func _shortcut_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_F1 and is_visible_in_tree():
		open()
		get_viewport().set_input_as_handled()


## Opens (or closes, if it is already open) the glossary over the current scene.
func open() -> void:
	var start: String = str(context.call()) if context.is_valid() else ""
	var on: Node = host
	if on == null or not is_instance_valid(on):
		on = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
	GlossaryCardScript.open(on, start)
