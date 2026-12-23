extends RefCounted

## What dragging does, without dragging (P9-81): a menu beside an alforja cell or an equipment slot, with
## the choices the screen gives (PadHost.item_options / slot_options: [text, Callable, enabled]).

static func open(beside: Control, options: Array) -> PopupMenu:
	if options.is_empty():
		return null
	var menu := PopupMenu.new()
	menu.name = "ItemMenu"
	for i in options.size():
		menu.add_item(str(options[i][0]), i)
		menu.set_item_disabled(i, not options[i][2])
	menu.id_pressed.connect(func(i: int): options[i][1].call())
	menu.popup_hide.connect(menu.queue_free)
	beside.get_window().add_child(menu)
	var r: Rect2 = load("res://scripts/ui/focus_card.gd").screen_rect(beside)
	menu.popup(Rect2i(Vector2i(r.position.x, r.end.y + 4), Vector2i.ZERO))
	for i in options.size():
		if options[i][2]:
			menu.set_focused_item(i)
			break
	return menu
