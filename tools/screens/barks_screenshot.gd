extends SceneTree

## The heroes' speech bubbles (P9-11) in a real fight, at text sizes 1.0 and 1.3, for review.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/barks_screenshot.gd -- <out_dir>
## Saves <out_dir>/barks_<what>_<100|130>.png: hero1 / hero4 (a bubble over each end of the
## party on a hero's turn), target (while choosing a target), info (beside an enemy's card),
## camp (beside the fogata card), hunger, and settings (Ajustes with "Frases de los héroes").

var _out: String = "user://"
var _screen


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(what: String, scale: float) -> void:
	await _frames(20)
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join("barks_%s_%d.png" % [what, roundi(scale * 100)]))


## Puts one given line in `hero`'s mouth.
func _line(hero: Dictionary, text: String) -> void:
	_screen._barks._hide_line()
	_screen._barks._show_line({"hero": hero, "trigger": "boss", "id": "shot", "priority": 99, "text": text})
	_screen._barks._left = 60.0


func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	await process_frame
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")
	for scale in [1.0, 1.3]:
		st.set_value("text_scale", scale)
		gs.reset_party_from_catalog()
		gs.reset_inventory_to_starter()
		gs.start_mission()
		_screen = load("res://scenes/expedition/expedition_screen.tscn").instantiate()
		root.add_child(_screen)
		await _frames(10)
		for id in gs.mission_nodes_index:
			if str(gs.mission_nodes_index[id].get("type", "")) == "combat":
				_screen._start_combat(str(id))
				break
		for i in 3000:
			await process_frame
			if not _screen._combat.active_hero().is_empty():
				break
		await _frames(30)
		_line(gs.party[0], "Agua, vendaje y a dormir. Hoy sí me entendieron la letra.")
		await _shot("hero1", scale)
		_line(gs.party[3], "Al que nace pa' tamal, del cielo le caen las hojas.")
		await _shot("hero4", scale)
		var act: Dictionary = _screen._combat.active_hero()
		for sk in act.get("skills", []):
			if str(sk.get("kind", "")) == "attack" and _screen._combat.skill_usable(act, sk):
				_screen._begin_pending({"side": "enemy", "skill": sk})
				break
		_line(gs.party[1], "¡Achará costillas! Estaban casi nuevas.")
		await _shot("target", scale)
		_screen._cancel_pending()
		_screen._show_enemy_info(_screen._combat.enemies[0])
		_line(gs.party[3], "¡Tome, pa' que lleve!")
		await _shot("info", scale)
		_screen._hide_enemy_info()
		_screen._combat._ended = true
		_screen._clear_enemies()
		_screen._mode = _screen.Mode.EXPLORE
		_screen._camp_respite = 12
		_screen._camp_respite_menu()
		_line(gs.party[0], "Un rato de paz. No lo digan muy duro.")
		await _shot("camp", scale)
		_screen._close_event()
		_screen._open_hunger()
		_line(gs.party[2], "Un pinto, o empiezo a ver tamales en las paredes.")
		await _shot("hunger", scale)
		_screen._close_event()
		_screen.queue_free()
		await _frames(3)
		var card = load("res://scripts/ui/settings_card.gd")
		var made: Array = card.card_dialog("Ajustes", 420.0)
		card.build_settings(made[1])
		root.add_child(made[0])
		card.popup(made[0])
		await _shot("settings", scale)
		made[0].queue_free()
		await _frames(3)
	print("saved to ", _out)
	quit(0)
