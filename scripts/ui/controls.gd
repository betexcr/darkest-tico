extends RefCounted

## The controls of the game in one place (P9-81). The buttons themselves are in the input map
## (project.godot, [input]): `ui_*` and the `pad_*` actions below; what each one does is in ROWS, which
## the "Controles" card (scripts/ui/controls_card.gd) shows. Glosario entries "mando" and "teclado".

## Action -> how its button is drawn (scripts/ui/pad_glyph.gd): [shape, letters]. Xbox letters.
const GLYPHS := {
	"ui_accept": ["round", "A"], "ui_cancel": ["round", "B"], "pad_x": ["round", "X"], "pad_y": ["round", "Y"],
	"pad_tab_prev": ["bumper", "LB"], "pad_tab_next": ["bumper", "RB"],
	"pad_zone_prev": ["trigger", "LT"], "pad_zone_next": ["trigger", "RT"],
	"pad_menu": ["menu", ""], "pad_help": ["view", ""], "pad_tips": ["stick", "R3"],
	"move": ["cross", ""], "scroll": ["stick", "R"],
}
## The `pad_*` actions of the input map, read by the Gamepad autoload.
const PAD_ACTIONS := ["pad_x", "pad_y", "pad_tab_prev", "pad_tab_next", "pad_zone_prev", "pad_zone_next",
	"pad_menu", "pad_help", "pad_tips"]
const DIRS := {"ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN, "ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT}

const PAD_ROWS := [  # i18n
	[["move"], "Pasar de un botón a otro. En el mapa, caminar; al elegir a quién, cambiar de personaje."],
	[["ui_accept"], "Elegir, comprar, entrar, confirmar."],
	[["ui_cancel"], "Volver, cancelar o cerrar."],
	[["pad_x"], "Opciones del artículo marcado: ponérselo a un héroe, venderlo, cambiar una pieza. Si no, la alforja."],
	[["pad_y"], "La ficha del héroe o del enemigo."],
	[["pad_tab_prev", "pad_tab_next"], "En una tarjeta, otra pestaña. En el pueblo, otro edificio. En el mapa, otro héroe. En la pelea, otro objetivo."],
	[["pad_zone_prev", "pad_zone_next"], "Saltar a otra parte de la pantalla. En una tarjeta larga, pasar página."],
	[["scroll"], "Subir y bajar los textos largos."],
	[["pad_tips"], "La tarjeta de lo que está marcado: esconderla o mostrarla. En la pelea: corta, completa o ninguna."],
	[["pad_menu"], "El menú."],
	[["pad_help"], "El Glosario. Si hay un consejo en pantalla, lo cierra."],
]
const KEY_ROWS := [  # i18n
	["Tab · Mayús+Tab", "Pasar de un botón a otro."],
	["Enter · Espacio", "Elegir."],
	["Esc", "Volver o cerrar; en el pueblo, el menú."],
	["Flechas", "En el mapa, caminar. En la pelea, cambiar de objetivo."],
	["1–4", "La ficha de cada héroe; en la pelea, las habilidades."],
	["5–9", "En la pelea: Alforja, Moverse, Guardia, Retirada, Pasar."],
	["0", "En la pelea: escuchar a un ánima o saldarle la cuenta."],
	["Clic derecho · T", "En la pelea: la tarjeta completa de una acción."],
	["M · I · B", "En la expedición: mapa, alforja, Bestiario."],
	["F1 · F2", "Glosario; en el pueblo, Archivo Familiar."],
]
