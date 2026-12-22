extends RefCounted

## The expedition screen's side of the descent, El Pozo sin Fondo (P9-12b): the landing between two floors,
## where the party goes on down or leaves with what it has earned, and the change of floor. The rules are
## GameState's (scripts/state/descent_state.gd). mission_flow.gd (`screen._mission`) owns this one and calls it
## while GameState.in_descent(); no reference back, or the two would keep each other alive.

var screen


func _init(p_screen) -> void:
	screen = p_screen


## The stairs, the first time (the floor goes to the bank). `guardian`: who held them until a moment ago.
func open_landing(guardian: String = "") -> void:
	var lines: PackedStringArray = GameState.finish_floor()
	for l in lines:
		screen._log_line(l, "66aa66")
	if not lines.is_empty():
		Sfx.play("loot")
	screen._run.mark("landing", {"guardian": guardian})
	var n: int = GameState.descent_floor()
	var next: PackedStringArray = PackedStringArray()
	if GameState.DescentScript.has_camp(n + 1):
		next.append(screen.tr("Abajo se ve brasa: hay fogata."))
	if GameState.DescentScript.has_guardian(n + 1):
		next.append(screen.tr("Abajo alguien cuida la escalera."))
	# Short: with "Tamaño del texto" at its largest the three buttons still have to fit over the stage.
	var parts := PackedStringArray([screen.tr("%s ya no cuida esta escalera. La plaza queda vacante.") % guardian if guardian != "" else GameState.DescentScript.landing_text(n)])
	parts.append(screen.tr("Guardado: %s. Se cobra al salir; si caen o abandonan, se pierde.") % GameState.descent_bank_text())
	if not next.is_empty():
		parts.append(" ".join(next))
	screen._clear_skills()
	screen._open_event(screen.tr("Descanso del piso %d") % n, "\n".join(parts))
	screen._event_button(screen.tr("Bajar al piso %d") % (n + 1), go_down)
	screen._event_button(screen.tr("Salir del pozo"), screen._mission.go_home)
	screen._event_button(screen.tr("Quedarse"), _stay)
	screen._mission.refresh()


func _stay() -> void:
	screen._run.mark("idle")
	screen._close_event()
	screen._leave_fight()
	screen._narrate(screen.tr("La escalera no se va a ningún lado."))


func go_down() -> void:
	screen._close_event()
	var lines: PackedStringArray = GameState.descend()
	if lines.is_empty() and not GameState.mission_active:
		return
	screen._leave_fight()
	screen._combat_node_id = ""
	if screen._atmosphere != null:
		screen._atmosphere.set_region(str(GameState.mission_region_data.get("region_id", "")))
	screen.log_region_dangers()
	for l in lines:
		screen._log_line(l, "e8d7a8")
	# The floor is on the map while its card is read; the way in starts after it.
	screen._show_room()
	screen._run.show_result(screen.tr("Piso %d") % GameState.descent_floor(),
		screen.tr("La escalera da a un lugar conocido: %s. O a uno que se le parece demasiado.") % GameState.mission_region_data.get("name", ""), lines, "floor")


## On the landing, the action bar offers both ways out of the floor instead of giving up. True if it did.
func add_buttons(box: Container) -> bool:
	if not GameState.on_landing():
		return false
	_button(box, "GoDown", screen.tr("Bajar al piso %d") % (GameState.descent_floor() + 1), screen.tr("El piso que sigue es más duro. La Luz, el hambre y las heridas bajan con ustedes."), go_down)
	_button(box, "GoHome", screen.tr("Salir del pozo"), screen.tr("Vuelven a la hacienda con lo guardado (%s) y todo lo que llevan.") % GameState.descent_bank_text(), screen._mission.go_home)
	return true


func _button(box: Container, id: String, text: String, tip: String, cb: Callable) -> void:
	var b := Button.new()
	b.name = id
	b.text = text
	b.tooltip_text = text + "\n" + tip
	b.pressed.connect(func():
		if screen._mode == screen.Mode.EXPLORE:
			cb.call())
	box.add_child(b)
