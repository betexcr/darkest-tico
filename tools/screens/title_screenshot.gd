extends SceneTree

## Renders the title screen (P7-01) and its cards, for review.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/title_screenshot.gd -- <out_dir>
## Saves title.png, title_settings.png, title_credits.png, title_settings_large.png
## (text size "Muy grande") and hub_pause.png.

func _initialize() -> void:
	_run.call_deferred()


func _snap(out_dir: String, file: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))


func _run() -> void:
	var out_dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	await process_frame
	root.size = Vector2i(1280, 720)
	var gs = root.get_node("GameState")
	var st = root.get_node("Settings")
	gs.reset_party_from_catalog()
	gs.week = 6
	gs.colones = 4200
	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	title.save_override = true
	root.add_child(title)
	await _snap(out_dir, "title.png")
	var dlg: AcceptDialog = title.show_settings()
	await _snap(out_dir, "title_settings.png")
	dlg.hide()
	dlg = title.show_credits()
	await _snap(out_dir, "title_credits.png")
	dlg.hide()
	st.set_value("text_scale", 1.3)
	dlg = title.show_settings()
	await _snap(out_dir, "title_settings_large.png")
	dlg.hide()
	st.reset_to_defaults()
	title.queue_free()
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _snap(out_dir, "hub_plain.png")
	hub.show_pause_card()
	await _snap(out_dir, "hub_pause.png")
	quit(0)
