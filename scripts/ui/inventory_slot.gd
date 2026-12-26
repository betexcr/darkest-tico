extends Button

## One inventory cell. Click = use (emits `used`); drag it onto an equipment slot or a
## hero on the stage to equip (P3-11).

signal used(item_id: String)

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const ItemTooltipScript := preload("res://scripts/ui/item_tooltip.gd")
const DetailCardScript := preload("res://scripts/ui/detail_card.gd")
## Effects named in the short card.
const BRIEF_EFFECTS := 2

## Extra hint at the bottom of the tooltip card ("Usarlo gasta el turno.").
var tooltip_note: String = ""

## P8-30: set in a fight's Alforja, where hovering shows only the name and what it does.
var details: DetailCardScript = null

var item_id: String = ""
var qty: int = 0


func setup(id: String, amount: int) -> void:
	item_id = id
	qty = amount
	custom_minimum_size = Vector2(44, 48)
	clip_text = true
	CardScript.set_font_size(self, 11)
	if id == "":
		disabled = true
		# Godot builds the custom tooltip even with no tooltip_text: an empty cell would show
		# an empty card (owner 2026-11-19). It takes no mouse at all.
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	var item: Dictionary = GameState.get_item(id)
	var icon_path: String = "res://assets/items/%s.png" % id
	if ResourceLoader.exists(icon_path):
		icon = load(icon_path) as Texture2D
		expand_icon = true
		text = ""
		# How many are held, in the icon's bottom-right corner (owner 2026-11-19).
		var count := Label.new()
		count.name = "Count"
		count.text = str(amount)
		CardScript.set_font_size(count, 13)
		count.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
		count.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		count.add_theme_constant_override("outline_size", 5)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		count.offset_right = -4
		count.offset_bottom = -1
		add_child(count)
	else:
		var short: String = str(item.get("name", id)).split(" ")[0].substr(0, 7)
		text = "%s\n×%d" % [short, amount] if amount > 1 else short
	# Godot only shows a tooltip when tooltip_text is set; the card replaces it.
	tooltip_text = GameState.item_tooltip(id)
	ItemTooltipScript.clear_frame(self)
	pressed.connect(func(): used.emit(item_id))


## A space taken by something that is not an item (P9-10b: the saints the party carries).
func setup_load(picture: String, tip: String) -> void:
	setup("", 0)
	icon = load(picture if ResourceLoader.exists(picture) else "res://assets/map_nodes/curio.png") as Texture2D
	expand_icon = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = tip
	add_theme_color_override("icon_disabled_color", Color(1.0, 0.95, 0.85))


## P8-30: the short card on hover; a right click, or T, shows the whole one.
func set_compact() -> void:
	details = DetailCardScript.new(self)


func _get_tooltip(_at_position: Vector2) -> String:
	return "" if details != null else tooltip_text


func _make_custom_tooltip(_for_text: String) -> Object:
	if item_id == "":
		return null
	if details != null and not details.shows_full():
		var p: Dictionary = GameState.item_tooltip_parts(item_id)
		var stats: Array = (p.get("stats", []) as Array).slice(0, BRIEF_EFFECTS)
		return CardScript.brief_card(str(p.get("name", item_id)), [" · ".join(PackedStringArray(stats))] if not stats.is_empty() else [])
	return ItemTooltipScript.build(item_id, tooltip_note, "", qty)


## P9-81: X on it with a gamepad: what dragging does (scripts/ui/item_menu.gd).
func pad_menu(host: Node) -> void:
	if item_id != "" and host != null:
		preload("res://scripts/ui/item_menu.gd").open(self, host.item_options(item_id))


func pad_hint() -> String:
	return tr("X: más opciones") if item_id != "" else ""


func _get_drag_data(_at_position: Vector2) -> Variant:
	if item_id == "":
		return null
	var preview := Label.new()
	preview.text = str(GameState.get_item(item_id).get("name", item_id))
	preview.add_theme_color_override("font_color", Color(0.95, 0.82, 0.55))
	set_drag_preview(preview)
	return {"kind": "item", "id": item_id}
