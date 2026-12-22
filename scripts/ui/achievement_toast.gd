extends CanvasLayer

## The small notice of an unlocked Logro (P9-82): top middle of the window, a few seconds, never
## takes a click or the focus. Several at once share one notice. "Reducir movimiento" drops the fade.

const C := preload("res://scripts/ui/tooltip_card.gd")
const AchievementsScript := preload("res://scripts/domain/achievements.gd")

const LAYER_INDEX := 21
const WIDTH := 380.0
const TOP := 54.0
const SECONDS := 6.0
const MAX_NAMES := 3

static var _layer: CanvasLayer = null

var _queue: Array = []
var _card: Control = null


static func show_ids(tree: SceneTree, ids: Array) -> void:
	if not is_instance_valid(_layer) or _layer.is_queued_for_deletion():
		_layer = (load("res://scripts/ui/achievement_toast.gd") as GDScript).new()
		_layer.name = "AchievementLayer"
		_layer.layer = LAYER_INDEX
		_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child.call_deferred(_layer)
	_layer._queue.append(ids)
	_layer._next.call_deferred()


## The notice on screen (tests, screenshots) or null.
static func current() -> Control:
	return _layer._card if is_instance_valid(_layer) and is_instance_valid(_layer._card) else null


func _next() -> void:
	if is_instance_valid(_card) or _queue.is_empty() or not is_inside_tree():
		return
	_card = _build(_queue.pop_front())
	add_child(_card)
	_place.call_deferred()
	var tw := _card.create_tween()
	if not Settings.reduced_motion():
		_card.modulate.a = 0.0
		tw.tween_property(_card, "modulate:a", 1.0, 0.25)
	tw.tween_interval(SECONDS)
	if not Settings.reduced_motion():
		tw.tween_property(_card, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_done)


func _done() -> void:
	if is_instance_valid(_card):
		_card.queue_free()
	_card = null
	_next.call_deferred()


## Autowrapped labels report a huge height on the first pass: size to content after layout.
func _place() -> void:
	if is_instance_valid(_card):
		_card.reset_size()
		_card.position = Vector2((get_viewport().get_visible_rect().size.x - _card.size.x) / 2.0, TOP)


func _build(ids: Array) -> Control:
	var made: Array = C.new_card(true)
	var card: PanelContainer = made[0]
	card.name = "AchievementToast"
	card.custom_minimum_size = Vector2(WIDTH, 0)
	var col: VBoxContainer = made[1]
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(C.chip(I18n.tn("Logro", "%d logros", ids.size()) % ([] if ids.size() == 1 else [ids.size()]), C.GOLD))
	col.add_child(head)
	for id in ids.slice(0, MAX_NAMES):
		var a: Dictionary = AchievementsScript.by_id(id)
		var t := C.title_label("★ " + str(a.get("name", "")), 16, WIDTH - 24.0)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(t)
		if ids.size() == 1:
			var l := C.label(str(a.get("text", "")), 13, C.TEXT, true, WIDTH - 24.0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(l)
	var more: int = ids.size() - MAX_NAMES
	var foot := C.label((tr("y %d más. ") % more if more > 0 else "") + tr("Están en el Archivo Familiar."), 12, C.MUTED, true, WIDTH - 24.0)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(foot)
	_ignore_mouse(card)
	return card


static func _ignore_mouse(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		if c is Control:
			_ignore_mouse(c)
