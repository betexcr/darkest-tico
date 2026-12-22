extends Control

## Swaps between the title screen (P7-01), the hacienda hub and the expedition screen
## (exploration + combat).

const TitleScreenScene := preload("res://scenes/bootstrap/title_screen.tscn")
const HaciendaHubScene := preload("res://scenes/hacienda/hacienda_hub.tscn")
const ExpeditionScreenScene := preload("res://scenes/expedition/expedition_screen.tscn")
const VictoryScreenScript := preload("res://scripts/expedition/victory_screen.gd")
const EndingScreenScript := preload("res://scripts/expedition/ending_screen.gd")


func _ready() -> void:
	await open_title()
	# P8-01: `-- --smoke` (tools/build.sh, exported builds): boot check, then quit.
	if OS.get_cmdline_user_args().has("--smoke"):
		get_tree().root.add_child(load("res://scripts/bootstrap/smoke_check.gd").new())


## The title screen: Continuar / Nueva campaña / Ajustes / Créditos / Salir.
func open_title() -> void:
	await _clear()
	var title := TitleScreenScene.instantiate() as Control
	title.continue_requested.connect(_on_continue, CONNECT_ONE_SHOT)
	title.new_campaign_requested.connect(_on_new_campaign, CONNECT_ONE_SHOT)
	title.another_round_requested.connect(_on_another_round, CONNECT_ONE_SHOT)
	add_child(title)


## Loads the slot and saves it back at once (this build's save version, last played now). A slot
## that changed under the title screen and can't be opened shows the title again.
func _on_continue(slot: int) -> void:
	if not SaveService.open_slot(slot):
		await open_title()
		return
	SaveService.save_game()
	# P9-13: back to the expedition, or to the victory screen of the one just finished.
	if GameState.mission_active:
		await _open_expedition()
	elif not GameState.last_expedition_summary.is_empty():
		await _open_victory()
	else:
		await _open_hub()


func _on_new_campaign(slot: int) -> void:
	if not SaveService.start_slot(slot):
		await open_title()
		return
	await _open_hub()


## P9-12a: Otra vuelta, a new campaign in an empty slot with its clauses signed.
func _on_another_round(slot: int, clauses: Array) -> void:
	if not SaveService.start_slot(slot):
		await open_title()
		return
	GameState.sign_clauses(clauses)
	SaveService.save_game()
	await _open_hub()


func _clear() -> void:
	for c in get_children():
		c.queue_free()
	await get_tree().process_frame


func _open_hub() -> void:
	await _clear()
	# P6-42: after the last act of the Portón the heir chooses an ending before anything else.
	if GameState.finale_pending():
		var ending := EndingScreenScript.new()
		ending.finished.connect(_open_hub, CONNECT_ONE_SHOT)
		ending.another_round.connect(_on_another_round, CONNECT_ONE_SHOT)
		add_child(ending)
		return
	SaveService.campaign_started = true
	var hub := HaciendaHubScene.instantiate() as Control
	hub.start_mission_requested.connect(_on_start_expedition, CONNECT_ONE_SHOT)
	hub.title_requested.connect(open_title, CONNECT_ONE_SHOT)
	hub.reload_requested.connect(_open_hub, CONNECT_ONE_SHOT)
	add_child(hub)


func _on_start_expedition() -> void:
	if not GameState.start_mission():
		push_error("Main: no se pudo iniciar la misión (JSON región).")
		return
	await _open_expedition()


func _open_expedition() -> void:
	await _clear()
	SaveService.campaign_started = true
	var screen := ExpeditionScreenScene.instantiate() as Control
	screen.expedition_finished.connect(_on_expedition_finished, CONNECT_ONE_SHOT)
	screen.title_requested.connect(_leave_expedition, CONNECT_ONE_SHOT)
	add_child(screen)


## P9-13: to the title with the expedition saved where it is. The campaign in memory goes back to what
## is on disk: in the middle of a fight that is the fight's start.
func _leave_expedition() -> void:
	await _clear()
	if SaveService.active_slot > 0:
		SaveService.open_slot(SaveService.active_slot)
	await open_title()


func _on_expedition_finished(reason: String) -> void:
	# Completed expeditions show the victory screen (loot + Resolve XP) before the hub.
	if reason == "objective" and not GameState.last_expedition_summary.is_empty():
		await _open_victory()
		return
	await _back_to_hub()


func _open_victory() -> void:
	await _clear()
	var victory := VictoryScreenScript.new()
	victory.continue_pressed.connect(_back_to_hub, CONNECT_ONE_SHOT)
	add_child(victory)


func _back_to_hub() -> void:
	GameState.last_expedition_summary = {}
	GameState.end_of_expedition_week()
	# Town event of the new week (docs/02 §12); the hub shows its card.
	GameState.draw_town_event()
	SaveService.save_game()
	await _open_hub()
