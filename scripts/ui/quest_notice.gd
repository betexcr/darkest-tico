extends Button

## The note over the town while a hero has a story nobody has read (P9-30): portrait, who, and one click to
## read it. scripts/ui/quest_card.gd is the card; it leaves once every story is read.

const C := preload("res://scripts/ui/tooltip_card.gd")
const CardScript := preload("res://scripts/ui/quest_card.gd")

var hub
var _hero: Dictionary = {}


func _init(p_hub) -> void:
	hub = p_hub
	name = "QuestNotice"
	C.set_font_size(self, 14)
	add_theme_constant_override("icon_max_width", 40)
	add_theme_color_override("font_color", C.GOLD)
	for state in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(state, C.flat(Color(0.16, 0.1, 0.1, 0.96), CardScript.HUE if state == "normal" else C.GOLD, 2, 6, 7))
	pressed.connect(func(): CardScript.open(hub, _hero))


func refresh() -> void:
	_hero = GameState.quest_news()
	visible = not _hero.is_empty()
	if not visible:
		return
	icon = GameState.load_texture(GameState.portrait_path(_hero))
	text = tr("%s tiene algo que contar") % _hero.get("name", "?")
	tooltip_text = tr("%s\nUna historia de su oficio, con un encargo propio y un recuerdo al final. Clic para leerla.") % text
	custom_minimum_size = Vector2(0, C.scaled(48))
	reset_size()
