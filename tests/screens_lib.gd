extends RefCounted

## Helpers for the per-screen UI smoke tests (P7-08, tests/test_screens_*.gd): find the
## buttons a player could press on a screen or in a dialog, press them one by one, close what
## they opened, and count orphan nodes. Not a test itself (tests/run_tests.gd runs only
## test_*.gd). No autoloads are named here, so a `-s` script may load() it.
##   var ui = load("res://tests/screens_lib.gd").new(self)   # self: the test's SceneTree
##   await ui.click_all(page, "Pulpería")                     # presses, returns how many
##   ui.orphans()                                             # Performance orphan-node count
## A SCRIPT ERROR anywhere fails the test through tests/run_tests.gd, so the tests print the
## step they are on before each one: the error lands under its name.

## Buttons never pressed by click_all: they quit the game, open the OS file manager or a web
## page, write a report zip to the desktop, or reset the campaign (dev menu).
const DENY := ["Salir del juego", "Abrir carpeta", "Abrir página", "Reportar problema", "Guardar reporte",
	"Reiniciar campaña", "DEV"]
## Texts never pressed when they are the whole caption (the title screen's quit button).
const DENY_EXACT := ["Salir"]
## Node names never pressed (same reasons, for icon buttons with no text).
const DENY_NAMES := ["Quit", "DevButton", "DevReset", "ReportButton"]

var tree: SceneTree
## Print every press (key) as it happens.
var verbose: bool = false
## Called after every press with the button's key (e.g. to print the hub's status line).
var after_press: Callable = Callable()


func _init(t: SceneTree) -> void:
	tree = t


func settle(frames: int = 4) -> void:
	for i in frames:
		await tree.process_frame


func orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


## Whether `n` is drawn: itself and every parent visible, up to (and including) its window.
static func shown(n: Node) -> bool:
	var p: Node = n
	while p != null:
		if p is Window:
			if not (p as Window).visible:
				return false
			if p.get_parent() == null:
				return true
		elif p is CanvasItem and not (p as CanvasItem).visible:
			return false
		elif p is CanvasLayer and not (p as CanvasLayer).visible:
			return false
		p = p.get_parent()
	return true


static func denied(b: BaseButton) -> bool:
	if b.has_meta("qa_skip") or DENY_NAMES.has(str(b.name)):
		return true
	var t: String = str(b.get("text")) if b is Button else ""
	if DENY_EXACT.has(t.strip_edges()):
		return true
	for d in DENY:
		if t.begins_with(d):
			return true
	return false


## The buttons a player could press under `scope`, in tree order: shown, enabled, not on the
## deny list, not inside a nested Window (a dialog is its own scope) unless `scope` is it.
static func buttons(scope: Node) -> Array:
	var out: Array = []
	_collect(scope, scope, out)
	return out


static func _collect(n: Node, scope: Node, out: Array) -> void:
	if n != scope and n is Window:
		return
	if n is BaseButton and not (n as BaseButton).disabled and not n.is_queued_for_deletion() and shown(n) and not denied(n):
		out.append(n)
	for c in n.get_children():
		_collect(c, scope, out)


## A press as the player makes it: a toggle flips (and says so), every button emits pressed.
## A dropdown (OptionButton) picks its next item instead; a MenuButton is left alone.
static func press(b: BaseButton) -> void:
	if b is MenuButton:
		return
	if b is OptionButton:
		var o := b as OptionButton
		if o.item_count > 1:
			o.select((o.selected + 1) % o.item_count)
			o.item_selected.emit(o.selected)
		return
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	b.pressed.emit()


## A name for a button that survives its page being rebuilt (generated node names change).
static func key(b: BaseButton) -> String:
	var t: String = str(b.get("text")) if b is Button else ""
	var nm: String = str(b.name)
	if nm.begins_with("@"):
		nm = b.get_class()
	var parent: String = str(b.get_parent().name) if b.get_parent() != null else ""
	if parent.begins_with("@"):
		parent = b.get_parent().get_class()
	# A fold's arrow (▸ / ▾) and close mark change when it is pressed: the same button.
	for mark in ["▸", "▾", "✕"]:
		t = t.replace(mark, "")
	return "%s/%s|%s|%s" % [parent, nm, t.strip_edges(), str(b.tooltip_text).get_slice("\n", 0).left(40)]


## Visible dialogs (Windows) anywhere under `n`, not counting `n` itself.
static func windows(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		if c is Window and (c as Window).visible and not c.is_queued_for_deletion():
			out.append(c)
		out.append_array(windows(c))
	return out


## Closes every dialog under `n` the way the player does (hiding it; the cards free
## themselves or are freed here). Returns how many were open.
func close_windows(n: Node) -> int:
	var open: Array = windows(n)
	for w in open:
		if is_instance_valid(w) and (w as Window).visible:
			(w as Window).hide()
			if is_instance_valid(w) and not w.is_queued_for_deletion() and w.get_meta("qa_keep", false) == false:
				w.queue_free()
	await settle(3)
	return open.size()


## Presses every button under `scope` once (by key), re-reading the buttons after each press
## since pages rebuild themselves. A dialog a press opens gets its own buttons pressed too
## (`depth` levels deep), then it is closed. `reopen` runs after each press (e.g. to open the
## building page again if a press closed it). Returns the number of presses.
func click_all(scope: Node, what: String, depth: int = 1, reopen: Callable = Callable(), max_presses: int = 60) -> int:
	var done: Dictionary = {}
	var n: int = 0
	var host: Node = tree.root
	while n < max_presses:
		if not is_instance_valid(scope):
			break
		var todo: Array = buttons(scope).filter(func(b): return not done.has(key(b)))
		if todo.is_empty():
			break
		var b: BaseButton = todo[0]
		done[key(b)] = true
		var before: Array = windows(host)
		var k: String = key(b)
		if verbose:
			print("      press %s › %s" % [what, k])
		press(b)
		n += 1
		await settle(3)
		if after_press.is_valid():
			after_press.call(k)
		if depth > 0:
			for w in windows(host):
				if not before.has(w) and is_instance_valid(w):
					n += await click_all(w, "%s › %s" % [what, (w as Window).title], depth - 1)
		for w in windows(host):
			if not before.has(w) and is_instance_valid(w):
				(w as Window).hide()
				if is_instance_valid(w) and not w.is_queued_for_deletion():
					w.queue_free()
		await settle(2)
		if reopen.is_valid():
			reopen.call()
			await settle(2)
	return n
