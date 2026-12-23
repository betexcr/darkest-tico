extends RefCounted

## The expedition screen's side of the saved expedition (P9-13, doc 13 §2.2). The screen tells it where the
## party is (`mark`), which saves; opening the screen again goes back to that place (`resume`). What a choice
## brought is marked before it is shown, so closing the game can't undo it. `screen` =
## scripts/expedition/expedition_screen.gd.
##
## Points (GameState.run_point, `at` and what goes with it):
##   enter    just walked in: hazards of the way, hunger, then what the room holds
##   entered  the same without the hazards; also after eating
##   idle     nothing pending: the map is theirs
##   result   {title, text, lines, then}: an event's card is open; `then` is the step after it
##   fight    the fight in GameState.combat_context, from its first round
##   battle   {pay, drops, start, then}: a won fight's card is open
##   camp     {phase, respite, used, watch, hands}: at the fogata
##   landing  {guardian}: the stairs of a floor of the descent (P9-12b)
##   done     {text}: "Encargo cumplido", home or stay;  failed: "El encargo se perdió"
##   end      {reason, text}: "Fin de la expedición"; with `unlogged`, saved with the last blow, before
##            the Bitácora had its row (GameState.log_mission_end)

var screen


func _init(p_screen) -> void:
	screen = p_screen


## The party is here now: remember it and save.
func mark(at: String, info: Dictionary = {}) -> void:
	if not GameState.mission_active:
		return
	GameState.saves_held = false
	GameState.run_point = info.duplicate(true)
	GameState.run_point["at"] = at
	SaveService.save_game()
	GameState.saves_held = at == "fight"


## Something changed where they stand (an item used, gear or formation changed): save it.
func touch() -> void:
	if GameState.mission_active:
		SaveService.save_game()


## Saves an event's result, then shows its card; `then` is the step that follows (go).
func show_result(title: String, text: String, lines: PackedStringArray, then: String) -> void:
	mark("result", {"title": title, "text": text, "lines": lines, "then": then})
	screen._show_result(title, text, lines, go.bind(then))


## Saves a won fight's spoils, then shows its card after `wait` seconds.
func show_battle(info: Dictionary, wait: float = 0.0) -> void:
	mark("battle", info)
	if wait > 0.0:
		await screen.get_tree().create_timer(wait).timeout
	screen._leave_fight()
	screen._show_battle_result(screen.tr("¡Victoria!"), int(info["pay"]), info["drops"], go.bind(str(info["then"])))


## The step after a card.
func go(step: String) -> void:
	match step:
		"fight":
			screen._start_combat_from_context(str(GameState.combat_context.get("node_id", GameState.current_node_id)))
		"room":
			# A roaming fight in a curio or trap room: the room's own event is still there.
			mark("entered")
			screen._resolve_room()
		"floor":
			# The next floor of the descent, once its card is read.
			mark("enter")
			screen._enter_room()
		"after_fight":
			screen._mission.after_fight()
		_:
			screen._mission.after_room()


## Back to where the save left them.
func resume() -> void:
	var p: Dictionary = GameState.run_point
	screen._show_room()
	match str(p.get("at", "")):
		"enter":
			screen._enter_room()
		"entered":
			screen._after_room_entry()
		"result":
			screen._narrate(str(p["text"]))
			screen._show_result(str(p["title"]), str(p["text"]), p["lines"], go.bind(str(p["then"])))
		"fight":
			go("fight")
		"battle":
			screen._battle_start = p["start"]
			show_battle(p)
		"camp":
			screen._camp_resume(p)
		"landing":
			screen._mission.descent.open_landing(str(p["guardian"]))
		"done":
			screen._mission.open_done(str(p["text"]))
		"failed":
			screen._mission.open_failed()
		"end":
			if p.has("unlogged"):
				screen._end_expedition(str(p["reason"]), str(p["text"]))
			else:
				screen._show_end(str(p["reason"]), str(p["text"]))
		_:
			if GameState.guest_needs_carrier():
				screen._mission.open_guest()
