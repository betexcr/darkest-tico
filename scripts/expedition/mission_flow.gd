extends RefCounted

## The expedition screen's side of the mission (P9-10): the event panel of its rooms, the step from
## a fight back to the option that started it, and the end: once the objective is met the party goes
## home or keeps exploring. The rules are GameState's (scripts/state/mission_state.gd); the tracker is
## its own panel (mission_tracker.gd). `screen` = scripts/expedition/expedition_screen.gd, which owns
## the panels, the modes and the fights.

const TrackerScript := preload("res://scripts/expedition/mission_tracker.gd")
const HintCardScript := preload("res://scripts/ui/hint_card.gd")
const DescentFlowScript := preload("res://scripts/expedition/descent_flow.gd")

## Stacks offered at once in "Hacer campo".
const LEAVE_CHOICES := 6

var screen
var tracker: PanelContainer
## The landing between two floors of the descent (P9-12b).
var descent


func _init(p_screen) -> void:
	screen = p_screen
	descent = DescentFlowScript.new(screen)
	tracker = TrackerScript.new()
	tracker.name = "MissionTracker"
	GameState.guest_changed.connect(refresh)
	screen.get_node("Stage").add_child(tracker)
	screen.get_node("Stage").move_child(tracker, screen.get_node("Stage/EventPanel").get_index())


## Redraws the tracker (GameState.guest_changed too, in the middle of a fight).
func refresh() -> void:
	tracker.show_mission(GameState.mission_tracker())


# --- The mission's rooms ----------------------------------------------------------------

## A room of the mission: its text and one button per choice, plus leaving it for later.
func open_room() -> void:
	if GameState.in_descent():
		descent.open_landing()
		return
	if bool(GameState.mission.get("done", false)) or bool(GameState.mission.get("failed", false)):
		screen._narrate(screen.tr("Lo del encargo ya no hace falta aquí."))
		GameState.mark_node_cleared(GameState.current_node_id)
		screen._run.mark("idle")
		screen._refresh_all()
		return
	Sfx.play("curio")
	HintCardScript.fire(screen, "mission_room")
	var room: Dictionary = GameState.mission_room()
	screen._open_event(str(GameState.current_node().get("label", room.get("name", ""))), str(room.get("text", "")))
	for o in GameState.mission_options():
		var id: String = str(o["id"])
		_button(str(o["label"]), func(): _choose(id), str(o["reason"]))
	if GameState.mission_slots_short() > 0:
		_button(screen.tr("Hacer campo en la alforja"), _make_room)
	_button(screen.tr("Dejarlo para después"), _leave_room)


func _button(text: String, cb: Callable, blocked: String = "") -> void:
	screen._event_button(text, cb)
	if blocked != "":
		var b: Button = screen._event_actions.get_child(screen._event_actions.get_child_count() - 1)
		b.disabled = true
		b.tooltip_text = blocked


## Leaving things behind so what the mission wants fits (P9-10b): one button per stack, the cheapest first,
## as many as the panel holds.
func _make_room() -> void:
	screen._open_event(screen.tr("Hacer campo en la alforja"), screen.tr("Lo que dejen aquí, aquí se queda. Hace falta liberar %d.") % GameState.mission_slots_short())
	for s in GameState.mission_leavable().slice(0, LEAVE_CHOICES):
		var index: int = int(s["index"])
		_button(screen.tr("Dejar %d × %s") % [int(s["qty"]), str(GameState.get_item(str(s["id"])).get("name", s["id"]))], func():
			GameState.mission_leave_stack(index)
			screen._run.touch()
			screen._refresh_all()
			if GameState.mission_slots_short() > 0:
				_make_room()
			else:
				open_room())
	_button(screen.tr("Mejor no"), open_room)


## A cleared room while something follows the party (GameState.mission_chase). True if it caught them.
func caught() -> bool:
	var text: String = GameState.mission_chase()
	if text == "":
		return false
	screen._log_line(text, "e06050")
	screen._narrate(text)
	screen._start_combat_from_context(GameState.current_node_id)
	return true


## Not cleared: the room waits as it is.
func _leave_room() -> void:
	screen._close_event()
	screen._mode = screen.Mode.EXPLORE
	screen._narrate(screen.tr("Lo dejan como está. Ya saben dónde queda."))
	screen._run.mark("idle")
	screen._refresh_all()


func _choose(option_id: String) -> void:
	_show(GameState.mission_choose(option_id))


## The result of a choice: its card, then its fight when it has one.
func _show(res: Dictionary) -> void:
	if res.is_empty():
		_leave_room()
		return
	for l in res["lines"]:
		screen._log_line(l, "cc9944")
	if screen._check_wipe():
		return
	var title: String = str(GameState.current_node().get("label", ""))
	screen._close_event()
	screen._mode = screen.Mode.EXPLORE
	screen._narrate(str(res["text"]))
	screen._refresh_all()
	screen._run.show_result(title, str(res["text"]), res["lines"], "fight" if bool(res["fight"]) else "after_room")


## After the battle card: the option that started the fight does its thing.
func after_fight() -> void:
	if str(GameState.combat_context.get("mission_option", "")) != "":
		# Deferred: the battle card is still closing, and only one exclusive window may be open.
		_show.call_deferred(GameState.mission_fight_won())
	else:
		after_room()


# --- The objective ----------------------------------------------------------------------

## The room is over: recount the goal; if this met it, the party chooses.
func after_room() -> void:
	if not GameState.mission_active or screen._mode == screen.Mode.ENDED:
		return
	var met: bool = GameState.mission_update()
	refresh()
	screen._run.mark("idle")
	if bool(GameState.mission.get("failed", false)) and not bool(GameState.mission.get("told", false)):
		open_failed()
	elif GameState.guest_needs_carrier():
		open_guest()
	if met:
		open_done(str(GameState.mission_summary().get("done_text", "")))


## "Encargo cumplido": home with the pay, or on with the exploring. Nothing is paid until they go home, so
## staying is a real bet.
func open_done(text: String) -> void:
	if GameState.in_descent():
		descent.open_landing(str(GameState.mission_region_data.get("boss_name", "")))
		return
	Sfx.play("loot")
	screen._run.mark("done", {"text": text})
	screen._clear_skills()
	var stay: bool = GameState.can_keep_exploring()
	screen._open_event(screen.tr("Encargo cumplido"), text + ("\n\n" + screen.tr("La paga, la experiencia y lo ganado se cobran al volver a la hacienda. Pueden seguir explorando, pero si la cuadrilla cae, se pierde el encargo.") if stay else ""))
	screen._mode = screen.Mode.ENDED
	screen._event_button(screen.tr("Volver a la hacienda"), go_home)
	if stay:
		screen._event_button(screen.tr("Seguir explorando"), _stay)
	refresh()


## The mission can't be met any more (P9-10d: the neighbour died): home with what they found, or on.
func open_failed() -> void:
	GameState.mission["told"] = true
	screen._run.mark("failed")
	screen._open_event(screen.tr("El encargo se perdió"), screen.tr("%s no va a volver a la hacienda. Ya no hay paga que cobrar, pero lo que encuentren sigue siendo de ustedes.") % GameState.guest_name())
	screen._mode = screen.Mode.ENDED
	screen._event_button(screen.tr("Volver a la hacienda"), func():
		GameState.log_mission_end("flee")
		GameState.end_mission_abandon()
		screen.expedition_finished.emit("flee"))
	screen._event_button(screen.tr("Seguir explorando"), func():
		screen._close_event()
		screen._run.mark("idle")
		screen._leave_fight())


# --- The neighbour (P9-10d) -------------------------------------------------------------

func add_guest_button(box: Container) -> void:
	if not GameState.guest_alive():
		return
	var b := Button.new()
	b.name = "Guest"
	b.text = screen.tr("Atender a %s") % GameState.guest_name()
	b.tooltip_text = screen.tr("Curar con una venda o cambiar quién carga.")
	b.pressed.connect(func():
		if screen._mode == screen.Mode.EXPLORE:
			open_guest())
	box.add_child(b)


## Who carries the neighbour, and their bandages. Without a decision yet there is no way out but taking one.
func open_guest() -> void:
	var g: Dictionary = GameState.mission["guest"]
	screen._open_event(GameState.guest_name(), screen.tr("PV %d de %d. No pelea, y los espantos le tiran igual. A cuestas recibe la mitad de cada golpe, pero quien carga anda más lento y esquiva menos. Un héroe en Guardia le tapa los golpes.") % [int(g["hp"]), int(g["hp_max"])])
	for h in GameState.party:
		var uid: int = int(h.get("uid", 0))
		if not bool(h.get("dead", false)) and not GameState.is_lost(h) and uid != int(g["carrier"]):
			_button(screen.tr("Que cargue %s") % str(h.get("name", "?")), func(): _set_carrier(uid))
	if int(g["carrier"]) != 0:
		_button(screen.tr("Que camine por su cuenta"), func(): _set_carrier(0))
	if int(g["hp"]) < int(g["hp_max"]):
		var item: String = str(GameState.get_item(GameState.guest_heal_item()).get("name", ""))
		_button(screen.tr("Curar (gasta %s)") % item, func():
			screen._log_line(screen.tr("%s: +%d PV.") % [GameState.guest_name(), GameState.heal_guest_with_item()], "66aa66")
			screen._run.touch()
			open_guest(), "" if GameState.guest_can_heal() else screen.tr("No llevan %s.") % item)
	if not GameState.guest_needs_carrier():
		_button(screen.tr("Seguir"), _close_guest)


func _set_carrier(uid: int) -> void:
	GameState.set_guest_carrier(uid)
	screen._run.touch()
	_close_guest()


func _close_guest() -> void:
	screen._close_event()
	screen._mode = screen.Mode.EXPLORE
	screen._show_explore_actions()
	screen._refresh_all()


func _stay() -> void:
	GameState.mission["stay"] = true
	screen._run.mark("idle")
	screen._close_event()
	screen._leave_fight()
	screen._narrate(screen.tr("El encargo está cumplido. Se quedan un rato más."))
	screen._refresh_all()


## Pays the mission and ends the expedition (the victory screen comes next).
func go_home() -> void:
	GameState.complete_mission()
	GameState.log_mission_end("objective")
	GameState.end_mission_abandon()
	SaveService.save_game()  # P9-13: paid; closing the game now comes back to the victory screen
	screen.expedition_finished.emit("objective")


## With the objective met, going home takes the place of abandoning. True if it added the button.
func add_home_button(box: Container) -> bool:
	if GameState.in_descent():
		return descent.add_buttons(box)
	if not bool(GameState.mission.get("done", false)):
		return false
	var b := Button.new()
	b.name = "GoHome"
	b.text = screen.tr("Volver a la hacienda")
	b.tooltip_text = screen.tr("El encargo está cumplido: vuelven con la paga, la experiencia y todo lo que llevan.")
	b.pressed.connect(func():
		if screen._mode == screen.Mode.EXPLORE:
			screen._mode = screen.Mode.ENDED
			go_home())
	box.add_child(b)
	return true
