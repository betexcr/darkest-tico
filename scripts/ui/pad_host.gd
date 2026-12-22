extends Node

## What a screen tells the gamepad (P9-81): the hub and the expedition each add one (hub_pad.gd,
## expedition_pad.gd). A screen without one still works: the whole window takes the focus. Dialogs need
## nothing. The Gamepad autoload asks the last visible host.

var screen: Control


func _init(p_screen: Control = null) -> void:
	screen = p_screen
	name = "PadHost"
	add_to_group("pad_host")


## Parts of the screen the focus may be in now; empty = all of it.
func roots() -> Array:
	return []


## Where LT / RT jump, in order.
func zones() -> Array:
	return []


## True while the d-pad does something else (walking the map, picking a target) and nothing needs the focus.
func walks() -> bool:
	return false


## Where the focus starts.
func first() -> Control:
	return null


## The d-pad, before the focus moves; true = used.
func step(_dir: Vector2i) -> bool:
	return false


## A button (ui_accept, ui_cancel or a pad_* action), before anything else; true = used.
func press(_action: String) -> bool:
	return false


## What the right stick scrolls (null = whatever is around the focus).
func scroll_target() -> Control:
	return null


## What to write in the prompt bar: [[action, …], text] pairs.
func prompts() -> Array:
	return []


## True when A on `_cell` (an alforja cell) would do nothing here: it opens its menu too.
func accept_opens_menu(_cell: Control) -> bool:
	return false


## X on an alforja cell or a hero's equipment slot (scripts/ui/item_menu.gd): [text, Callable, enabled].
func item_options(_id: String) -> Array:
	return []


func slot_options(_hero: Dictionary, _slot: String) -> Array:
	return []
