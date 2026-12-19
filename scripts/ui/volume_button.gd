extends Button

## Speaker button (P4-04a): opens a small card with the "Efectos" volume slider (sound
## effects and UI sounds together) and a mute box, kept in user://settings.cfg by the Sfx
## autoload. Music and voices get their own sliders here later (P4-04b/c).

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const ICON := Color(0.95, 0.85, 0.62)

var _popup: PopupPanel = null
var slider: HSlider = null
var mute_box: CheckBox = null


func _init() -> void:
	custom_minimum_size = Vector2(38, 34)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = tr("Sonido\nVolumen de los efectos y los sonidos de los menús.")
	pressed.connect(_open)


## A speaker (and its waves, or a cross when muted), drawn so no font glyph is needed.
func _draw() -> void:
	var c: Vector2 = size * 0.5
	var u: float = minf(size.x, size.y) / 34.0
	var body := PackedVector2Array([c + Vector2(-9, -4) * u, c + Vector2(-5, -4) * u, c + Vector2(1, -9) * u,
		c + Vector2(1, 9) * u, c + Vector2(-5, 4) * u, c + Vector2(-9, 4) * u])
	draw_colored_polygon(body, ICON)
	if Sfx.muted or Sfx.volume < Sfx.MIN_LINEAR:
		draw_line(c + Vector2(4, -4) * u, c + Vector2(11, 4) * u, ICON, 2.0 * u)
		draw_line(c + Vector2(4, 4) * u, c + Vector2(11, -4) * u, ICON, 2.0 * u)
		return
	var waves: int = 1 + int(Sfx.volume > 0.35) + int(Sfx.volume > 0.7)
	for k in waves:
		draw_arc(c + Vector2(1, 0) * u, (5.0 + 4.0 * k) * u, -0.9, 0.9, 12, ICON, 1.6 * u)


func _open() -> void:
	if _popup == null:
		_popup = PopupPanel.new()
		_popup.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var parts: Array = CardScript.new_card(false)
		var col: VBoxContainer = parts[1]
		col.add_child(CardScript.title_label(tr("Sonido"), 18, 240.0))
		var made: Array = add_volume_controls(col, queue_redraw)
		slider = made[0]
		mute_box = made[1]
		_popup.add_child(parts[0])
		add_child(_popup)
	slider.set_value_no_signal(roundf(Sfx.volume * 100.0))
	mute_box.set_pressed_no_signal(Sfx.muted)
	_popup.reset_size()
	var at: Vector2 = get_screen_position() + Vector2(size.x - _popup.size.x, size.y + 4)
	_popup.popup(Rect2i(Vector2i(at.round()), _popup.size))


## The "Efectos" slider and mute box, wired to the Sfx autoload (which keeps them in
## user://settings.cfg). Shared by this button's card and the Ajustes card (P7-01), so the
## two never drift apart. `on_change` runs after every change. Returns [slider, mute_box].
static func add_volume_controls(col: VBoxContainer, on_change: Callable = Callable()) -> Array:
	col.add_child(CardScript.section(I18n.t("Efectos")))
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 1
	s.custom_minimum_size = Vector2(220, 24)
	s.tooltip_text = I18n.t("Efectos\nVolumen de los golpes, los pasos y los sonidos de los menús.")
	col.add_child(s)
	var m := CheckBox.new()
	m.text = I18n.t("Silenciar")
	col.add_child(m)
	col.add_child(CardScript.label(I18n.t("La música y las voces vienen después."), 12, CardScript.MUTED, true, 230.0))
	s.set_value_no_signal(roundf(Sfx.volume * 100.0))
	m.set_pressed_no_signal(Sfx.muted)
	s.value_changed.connect(func(v: float):
		Sfx.set_volume(v / 100.0, m.button_pressed)
		Sfx.play("ui_click")
		if on_change.is_valid():
			on_change.call())
	m.toggled.connect(func(on: bool):
		Sfx.set_volume(s.value / 100.0, on)
		if on_change.is_valid():
			on_change.call())
	return [s, m]
