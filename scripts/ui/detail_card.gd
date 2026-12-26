extends RefCounted

## P8-30 (owner 2026-12-26: the fight's tooltips took too much room): the two hover cards of a button in a
## fight. Hovering shows the short one under the button, where only the log is; a right click, or T, turns
## it into the whole card over the button until the mouse leaves. With the gamepad R3 does it
## (`Gamepad.tips_full`) and the Gamepad autoload draws the card.
##
## The button keeps it in `details`, builds the card that `shows_full()` asks for in `_make_custom_tooltip`,
## and answers "" in `_get_tooltip` so Godot's own tooltip stays away.

const FocusCardScript := preload("res://scripts/ui/focus_card.gd")

var hovered: bool = false
var _full: bool = false
var _of: Control = null
var _card := FocusCardScript.new()
## Counts the times the mouse came in, so an old wait shows nothing.
var _visit: int = 0


func _init(of: Control) -> void:
	_of = of
	of.mouse_entered.connect(_on_enter)
	of.mouse_exited.connect(_on_leave)
	of.focus_exited.connect(func(): if not hovered: close())
	of.gui_input.connect(_on_input)
	of.tree_exiting.connect(close)
	of.visibility_changed.connect(func(): if not _of.is_visible_in_tree(): close())
	# (A method, not a lambda: a lambda would keep this object alive in the autoload for good.)
	Gamepad.device_changed.connect(_on_device)


func _on_device(pad: bool) -> void:
	if pad:
		close()


func shows_full() -> bool:
	return _full or (Gamepad.active and Gamepad.tips_full)


func is_open() -> bool:
	return is_instance_valid(_card.window)


func window() -> Window:
	return _card.window if is_open() else null


## The whole card, or back to the short one (which only stays while the mouse is on the button).
func toggle() -> void:
	_full = not _full
	if _full or hovered:
		_show()
	else:
		close()


func close() -> void:
	_full = false
	_card.close()


## The button says something else now (the next hero's turn): so does its open card.
func refresh() -> void:
	if is_open():
		_show()


func _on_enter() -> void:
	hovered = true
	_visit += 1
	if Gamepad.active or not _of.is_inside_tree():
		return
	var delay: float = float(ProjectSettings.get_setting("gui/timers/tooltip_delay_sec", 0.15))
	_of.get_tree().create_timer(delay).timeout.connect(_after_wait.bind(_visit))


func _after_wait(visit: int) -> void:
	if hovered and visit == _visit and not is_open() and not Gamepad.active:
		_show()


func _on_leave() -> void:
	hovered = false
	close()


func _on_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		toggle()
		_of.accept_event()
	elif click.button_index == MOUSE_BUTTON_LEFT and _full:
		_full = false
		_show()


func _show() -> void:
	_card.close()
	if not is_instance_valid(_of) or not _of.is_inside_tree() or _of.is_queued_for_deletion():
		return
	_card._open(_of)
	# Wrapped texts know their height one frame later.
	await _of.get_tree().process_frame
	if is_open() and is_instance_valid(_of) and _of.is_inside_tree():
		_card._place(_of)
