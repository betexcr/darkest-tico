extends TextureRect

## One building of the town view (P4-17): its painted picture (a cut-out PNG), clickable
## only on its painted pixels. Hovering lights it up with a warm outline and shows its
## name plate; a building closed by the town event is drawn grey and says so.

signal chosen(id: String)

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const PLATE_GAP := 6.0  # structural: pixels between the roof and the name plate
const NEWS_SIDE := 26.0  # structural: the "something new" bubble
const HIT_ALPHA := 0.35  # structural: a pixel at least this opaque counts as the building

const OUTLINE_SHADER := """
shader_type canvas_item;
uniform vec4 glow : source_color = vec4(1.0, 0.78, 0.38, 1.0);
uniform float width = 3.0;
uniform float hover = 0.0;
uniform float grey = 0.0;
uniform sampler2D before : filter_linear;
uniform float fade = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (fade < 1.0) {
		c = mix(texture(before, UV), c, fade);
		c.rgb *= 1.0 + 0.45 * sin(3.1415926 * fade);
	}
	float a = 0.0;
	for (int i = 0; i < 16; i++) {
		float ang = 6.2831853 * float(i) / 16.0;
		a = max(a, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * TEXTURE_PIXEL_SIZE * width).a);
	}
	vec3 col = c.rgb * (1.0 + 0.3 * hover);
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(lum) * 0.7, grey);
	float edge = clamp(a - c.a, 0.0, 1.0) * hover;
	COLOR = vec4(mix(col, glow.rgb, edge), max(c.a, edge * glow.a));
}
"""

static var _shader: Shader = null

var id: String = ""
var title: String = ""
var blurb: String = ""
## A short note on the plate ("Cerrada esta semana", "No compra"), "" for none.
var note: String = ""
var closed: bool = false
## P9-41: who has something new to say here, "" for nobody.
var news: String = ""
var _news: PanelContainer = null
var _mask: Image = null
var _plate: PanelContainer = null
var _plate_label: Label = null
var _hover: bool = false


func setup(data: Dictionary, tex: Texture2D) -> void:
	id = str(data.get("id", ""))
	title = str(data.get("name", id))
	blurb = str(data.get("text", ""))
	texture = tex
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if tex != null:
		_mask = tex.get_image()
		if _mask != null and _mask.is_compressed():
			_mask.decompress()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = OUTLINE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	material = mat
	mouse_entered.connect(func(): _set_mouse(true))
	mouse_exited.connect(func(): _set_mouse(false))
	# P7-10: Tab / Shift-Tab walk the town; the focused building lights up as on hover and
	# Enter or Space opens it.
	focus_mode = Control.FOCUS_ALL
	focus_entered.connect(func(): _set_focus(true))
	focus_exited.connect(func(): _set_focus(false))
	Gamepad.device_changed.connect(func(_on): _update_plate())
	_build_plate()


## P9-42: the picture for the building's state. The clickable shape stays the first picture's,
## so every state has the same edges for the mouse. `fade`: it turns into the new one.
func set_look(tex: Texture2D, fade: bool = false) -> void:
	if tex == null or tex == texture:
		return
	var mat := material as ShaderMaterial
	var old: Texture2D = texture
	texture = tex
	if not fade or not is_inside_tree():
		mat.set_shader_parameter("fade", 1.0)
		return
	mat.set_shader_parameter("before", old)
	mat.set_shader_parameter("fade", 0.0)
	var tw: Tween = create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("fade", v), 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): mat.set_shader_parameter("before", null))


func set_closed(on: bool, p_note: String = "") -> void:
	closed = on
	note = p_note
	(material as ShaderMaterial).set_shader_parameter("grey", 0.75 if on else 0.0)
	_update_plate()


## P9-41: a speech bubble with "!" over the building, with `text` on hover; "" takes it away.
func set_news(text: String) -> void:
	news = text
	if _news == null and text != "":
		_build_news()
	if _news != null:
		_news.visible = text != ""
		_news.tooltip_text = "%s\n%s" % [title, text]
		_place_news()
	_update_plate()


## Like the plate, it lives on the parent: over every picture, and not part of the clickable one.
func _build_news() -> void:
	_news = PanelContainer.new()
	_news.name = "News_" + id
	_news.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var box := CardScript.flat(Color(0.98, 0.93, 0.8), Color(0.16, 0.1, 0.06), 2, 11, 0)
	box.corner_radius_bottom_left = 0
	_news.add_theme_stylebox_override("panel", box)
	var l := CardScript.title_label("!", 17, 0.0)
	l.add_theme_color_override("font_color", Color(0.16, 0.1, 0.06))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(NEWS_SIDE, NEWS_SIDE)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.add_child(l)
	_news.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			chosen.emit(id))
	if is_inside_tree():
		get_parent().add_child.call_deferred(_news)
	else:
		ready.connect(func(): get_parent().add_child.call_deferred(_news))
	item_rect_changed.connect(_place_news)


## On the picture's upper right, off the middle where the name plate goes.
func _place_news() -> void:
	if _news != null:
		_news.position = Vector2(position.x + size.x * 0.62, maxf(position.y + size.y * 0.12 - NEWS_SIDE / 2.0, 2.0))  # structural


## Only the painted pixels are the building: the corners of the picture let clicks through
## to whatever stands behind.
func _has_point(point: Vector2) -> bool:
	if _mask == null or size.x <= 0.0 or size.y <= 0.0:
		return Rect2(Vector2.ZERO, size).has_point(point)
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	var px := Vector2i(int(point.x / size.x * _mask.get_width()), int(point.y / size.y * _mask.get_height()))
	px = px.clamp(Vector2i.ZERO, Vector2i(_mask.get_width() - 1, _mask.get_height() - 1))
	return _mask.get_pixelv(px).a >= HIT_ALPHA


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit(id)
	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		accept_event()
		chosen.emit(id)


var _mouse_in: bool = false
var _focused: bool = false


func _set_mouse(on: bool) -> void:
	_mouse_in = on
	_set_hover(_mouse_in or _focused)


func _set_focus(on: bool) -> void:
	_focused = on
	_set_hover(_mouse_in or _focused)


func _set_hover(on: bool) -> void:
	_hover = on
	(material as ShaderMaterial).set_shader_parameter("hover", 1.0 if on else 0.0)
	_update_plate()


func is_hovered() -> bool:
	return _hover


## The name plate floats over the roof, outside the picture, so it lives on the parent.
func _build_plate() -> void:
	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.05, 0.04, 0.92)
	box.border_color = Color(0.78, 0.6, 0.32)
	box.set_border_width_all(1)
	box.set_corner_radius_all(3)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 3
	box.content_margin_bottom = 4
	_plate.add_theme_stylebox_override("panel", box)
	_plate_label = Label.new()
	_plate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CardScript.set_font_size(_plate_label, 15)
	_plate_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.58))
	_plate.add_child(_plate_label)
	_plate.visible = false
	_plate.z_index = 10
	ready.connect(func(): get_parent().add_child.call_deferred(_plate))
	resized.connect(_place_plate)
	item_rect_changed.connect(_place_plate)


func _update_plate() -> void:
	if _plate == null:
		return
	_plate_label.text = title
	for extra in [note, news]:
		if extra != "":
			_plate_label.text += "\n" + extra
	# P7-10: reached with Tab, the plate says how to go in.
	if _focused and not _mouse_in:
		_plate_label.text += "\n" + Gamepad.say(tr("Enter para entrar · Tab, el siguiente"), tr("A para entrar"))
	_plate.visible = _hover
	_plate.reset_size()
	_place_plate()


func _place_plate() -> void:
	if _plate == null:
		return
	var w: float = _plate.get_combined_minimum_size().x
	var h: float = _plate.get_combined_minimum_size().y
	_plate.position = Vector2(position.x + (size.x - w) / 2.0, maxf(position.y - h - PLATE_GAP, 2.0))


func _exit_tree() -> void:
	for n in [_plate, _news]:
		if is_instance_valid(n):
			n.queue_free()
