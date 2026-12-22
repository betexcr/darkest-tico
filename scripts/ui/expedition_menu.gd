extends Button

## "Menú" on the expedition's top bar (P9-13): back to the title or out of the game, with the expedition
## saved where it is. Esc opens it too (expedition_screen._keyboard).

const CardScript := preload("res://scripts/ui/tooltip_card.gd")
const SettingsCardScript := preload("res://scripts/ui/settings_card.gd")

const WIDTH := 320.0

## scripts/expedition/expedition_screen.gd
var screen: Control = null


func _init(p_screen: Control) -> void:
	screen = p_screen
	name = "MenuButton"
	text = tr("Menú")
	CardScript.set_font_size(self, 14)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = tr("Menú (Esc)\nVolver al título o salir. La expedición queda guardada donde está.")
	pressed.connect(open)


func open() -> AcceptDialog:
	var made: Array = SettingsCardScript.card_dialog(tr("Menú"), WIDTH)
	var dlg: AcceptDialog = made[0]
	dlg.name = "ExpeditionMenu"
	dlg.exclusive = true
	dlg.ok_button_text = tr("Seguir jugando")
	made[1].add_child(CardScript.label(tr("La expedición se guarda sola. Al continuar la partida, la cuadrilla sigue donde quedó."), 14, CardScript.TEXT, true, WIDTH))
	if GameState.saves_held:
		made[1].add_child(CardScript.label(tr("Si salen en media pelea, la pelea vuelve a empezar desde la primera ronda, con la misma suerte."), 14, CardScript.HINT, true, WIDTH))
	_entry(made[1], "Title", tr("Volver al título"), tr("Volver al título\nLa expedición queda guardada."), func():
		dlg.hide()
		_to_title())
	if not OS.has_feature("web"):
		_entry(made[1], "Quit", tr("Salir del juego"), tr("Salir del juego\nLa expedición queda guardada."), func(): get_tree().quit())
	screen.add_child(dlg)
	SettingsCardScript.popup(dlg)
	return dlg


func _entry(col: Control, id: String, caption: String, tip: String, on_press: Callable) -> void:
	var b := Button.new()
	b.name = id
	b.text = caption
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(WIDTH, 38)
	b.pressed.connect(on_press)
	col.add_child(b)


## In a fight the screen goes only when it waits for the player: an attack half-way through its animation
## still needs its units.
func _to_title() -> void:
	while screen._mode == screen.Mode.COMBAT and screen._combat.active_hero().is_empty():
		await get_tree().process_frame
	for _k in 3:  # a card that has just opened settles its size
		await get_tree().process_frame
	screen.title_requested.emit()
