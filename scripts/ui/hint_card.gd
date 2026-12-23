extends CanvasLayer

## Tutorial hint cards (P7-02): the first time the player meets something (the town, the map,
## a trap, the first fight…), a small card in the item-card style shows in a screen corner
## with "Entendido" and, when the hint names one, "Ver en el Glosario". It never pauses the
## game or blocks the screen: only the card itself takes clicks. Several hints at once queue
## up and show one after the other.
##   HintCard.fire(self, "map")                  # corner card (one line at each trigger)
##   HintCard.inline(col, "provisions", 456.0)   # the hint inside a card being built
## Which hint a trigger shows and whether hints are on: GameState.take_hint (data/hints.json,
## scripts/domain/hints.gd, Settings "Mostrar consejos"; off in `-s` runs unless a test sets
## Settings.hints_in_script_runs). One layer lives under the root window; each card belongs to
## the node that fired it and goes away with it (a queued hint whose screen closed before it
## showed is marked unseen again).

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const GlossaryCardScript := preload("res://scripts/ui/glossary_card.gd")

const LAYER_NAME := "HintLayer"
## Over every screen (their own layers stay below 10); dialogs are windows and stay on top.
const LAYER_INDEX := 20
const WIDTH := 360.0
## (14 + 360 ends left of the expedition's centred event card, 520 wide on a 1280 screen.)
const MARGIN := 14
## Distance from the top edge: under the hub's banner and the expedition's top bar, over the
## sky of the town and the empty wall above the fight (the stage's units stand lower).
const TOP_GAP := 72
const HOST_META := "hint_host_bound"

static var _layer: CanvasLayer = null

## [{hint, host}] waiting behind the card on screen.
var _queue: Array = []
var _card: Control = null
var _card_host: Node = null
var _card_hint: Dictionary = {}


# --- Static API ---------------------------------------------------------------------------

## Fires `trigger` for `host` (the screen or node that met the thing). Returns the hint that
## will show, or {} (hints off, or every hint of that trigger already seen).
static func fire(host: Node, trigger: String) -> Dictionary:
	if host == null or not host.is_inside_tree():
		return {}
	var h: Dictionary = GameState.take_hint(trigger)
	if h.is_empty():
		return {}
	shared_layer(host.get_tree()).push(h, host)
	return h


## The shared layer under the root window (made on first use).
static func shared_layer(tree: SceneTree) -> CanvasLayer:
	if is_instance_valid(_layer) and not _layer.is_queued_for_deletion():
		return _layer
	_layer = (load("res://scripts/ui/hint_card.gd") as GDScript).new()
	_layer.name = LAYER_NAME
	tree.root.add_child.call_deferred(_layer)
	return _layer


## Adds `trigger`'s hint as a framed box inside `col` (for a dialog that is open anyway, such
## as the provisions card: a corner card would sit under the dialog). Returns the box or null.
static func inline(col: Container, trigger: String, width: float = WIDTH) -> Control:
	var h: Dictionary = GameState.take_hint(trigger)
	if h.is_empty():
		return null
	var box := PanelContainer.new()
	box.name = "HintInline"
	box.add_theme_stylebox_override("panel", CardScript.flat(Color(0.09, 0.1, 0.13), Color(CardScript.HINT, 0.6), 1, 4, 8))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	box.add_child(inner)
	inner.add_child(_head(h, width - 16.0))
	inner.add_child(CardScript.label(text_of(h), 13, CardScript.TEXT, true, width - 16.0))
	col.add_child(box)
	return box


## The hint's text with its {balance.path} numbers filled in (as the Glosario does).
static func text_of(h: Dictionary) -> String:
	return GlossaryCardScript.fill(str(h.get("text", "")))


## "CONSEJO" chip + the hint's title.
static func _head(h: Dictionary, width: float) -> Control:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(CardScript.chip(I18n.t("Consejo"), CardScript.HINT))
	var t := CardScript.title_label(str(h.get("title", "")), 15, width - 90.0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	return head


# --- The layer ----------------------------------------------------------------------------

func _init() -> void:
	layer = LAYER_INDEX
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	Settings.changed.connect(_on_setting_changed)


## "Mostrar consejos" switched off: the card goes and waiting hints can show another time.
func _on_setting_changed(key: String, value: Variant) -> void:
	if key != "show_hints" or bool(value):
		return
	for e in _queue:
		GameState.unsee_hint(str(e["hint"].get("id", "")))
	_queue.clear()
	if _card != null:
		dismiss()


## Queues `h` for `host`; shows it now when no card is up.
func push(h: Dictionary, host: Node) -> void:
	_queue.append({"hint": h, "host": host})
	if not host.has_meta(HOST_META):
		host.set_meta(HOST_META, true)
		host.tree_exiting.connect(_on_host_gone.bind(host))
	if _card == null:
		_show_next.call_deferred()


## The card on screen (tests, screenshot tools) or null.
func current_card() -> Control:
	return _card


func current_hint() -> Dictionary:
	return _card_hint


func queued() -> int:
	return _queue.size()


## "Entendido": closes the card and shows the next one waiting.
func dismiss() -> void:
	if is_instance_valid(_card):
		_card.queue_free()
	_card = null
	_card_host = null
	_card_hint = {}
	_show_next.call_deferred()


func _show_next() -> void:
	if _card != null or not is_inside_tree():
		return
	while not _queue.is_empty():
		var e: Dictionary = _queue.pop_front()
		var host: Node = e["host"]
		if is_instance_valid(host) and host.is_inside_tree() and not host.is_queued_for_deletion():
			_card_host = host
			_card_hint = e["hint"]
			_card = _build(e["hint"], host)
			add_child(_card)
			_fit.call_deferred(_card)
			return
		GameState.unsee_hint(str(e["hint"].get("id", "")))


## A screen closed: its waiting hints can show another time; its card goes.
func _on_host_gone(host: Node) -> void:
	var keep: Array = []
	for e in _queue:
		if e["host"] == host:
			GameState.unsee_hint(str(e["hint"].get("id", "")))
		else:
			keep.append(e)
	_queue = keep
	if _card_host == host:
		dismiss()


func _build(h: Dictionary, host: Node) -> Control:
	var made: Array = CardScript.new_card(true)
	var card: PanelContainer = made[0]
	card.name = "HintCard"
	card.custom_minimum_size = Vector2(WIDTH, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var col: VBoxContainer = made[1]
	var inner: float = WIDTH - 24.0
	col.add_child(_head(h, inner))
	col.add_child(CardScript.rule())
	col.add_child(CardScript.label(text_of(h), 13, CardScript.TEXT, true, inner))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	var gid: String = str(h.get("glossary", ""))
	if gid != "":
		var g := Button.new()
		g.name = "Glossary"
		g.text = tr("Ver en el Glosario")
		g.tooltip_text = tr("Glosario\nAbre la entrada que explica esto con más detalle.")
		g.pressed.connect(func():
			GlossaryCardScript.open(_glossary_host(host), gid))
		row.add_child(g)
	var ok := Button.new()
	ok.name = "Ok"
	ok.text = tr("Entendido")
	ok.pressed.connect(dismiss)
	row.add_child(ok)
	# P9-81: the pad reaches it with LT / RT, and Vista is its "Entendido".
	Gamepad.badge(ok, "pad_help")
	card.set_meta("pad_dismiss", dismiss)
	card.add_to_group("pad_extra")
	col.add_child(row)
	# Top-left corner, growing downward.
	card.anchor_left = 0.0
	card.anchor_right = 0.0
	card.anchor_top = 0.0
	card.anchor_bottom = 0.0
	card.position = Vector2(MARGIN, TOP_GAP)
	card.modulate.a = 0.0
	var tw := card.create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.25)
	return card


## Autowrapped labels report a huge height on the first pass: size to content after layout.
func _fit(card: Control) -> void:
	if is_instance_valid(card):
		card.reset_size()
		card.position = Vector2(MARGIN, TOP_GAP)


## The Glosario dialog needs a node in the screen: the host, or its nearest Control parent.
static func _glossary_host(host: Node) -> Node:
	var n: Node = host
	while n != null and not n is Control:
		n = n.get_parent()
	return n if n != null else host
