extends SceneTree

## Renders the title screen (P7-01) with its save slots (P9-80) and its cards, for review.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s tools/screens/title_screenshot.gd -- <out_dir>
## Saves, at text size 1.0 and again ("_large") at "Muy grande" (1.3): title.png (three campaigns),
## title_first.png (first run), title_problems.png (a newer build's save, a damaged one and one
## opened from its .bak), title_delete.png, title_newer.png, title_full.png, title_settings.png,
## title_credits.png; and hub_plain.png and hub_pause.png once.

const FULL := [
	{"slot": 1, "state": "ok", "week": 61, "colones": 38250, "regions_cleared": 5, "regions_total": 5, "final_arc": true, "won": true, "opened": 4, "saved_at": 1766200000},
	{"slot": 2, "state": "ok", "week": 6, "colones": 4200, "regions_cleared": 2, "regions_total": 5, "opened": 7, "saved_at": 1766300000},
	{"slot": 3, "state": "ok", "week": 44, "colones": 12100, "regions_cleared": 5, "regions_total": 5, "final_arc": true, "opened": 2, "saved_at": 1765000000}]
const PROBLEMS := [
	{"slot": 1, "state": "newer", "version": 31, "week": 9, "opened": 1, "saved_at": 1766300000},
	{"slot": 2, "state": "broken"},
	{"slot": 3, "state": "ok", "week": 6, "colones": 4200, "regions_cleared": 2, "regions_total": 5, "opened": 7, "saved_at": 1766300000, "from_backup": true}]

var _out: String = "user://"
var _tag: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _snap(file: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(_out.path_join(file + _tag + ".png"))


func _title(infos: Array) -> Control:
	var title = load("res://scenes/bootstrap/title_screen.tscn").instantiate()
	title.save_override = false
	title.slots_override = infos.duplicate(true)
	root.add_child(title)
	return title


func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_out = OS.get_cmdline_user_args()[0]
	await process_frame
	root.size = Vector2i(1280, 720)
	var st = root.get_node("Settings")
	root.get_node("GameState").reset_party_from_catalog()
	for scale in [1.0, 1.3]:
		st.set_value("text_scale", scale)
		_tag = "" if scale == 1.0 else "_large"
		var title: Control = _title([])
		await _snap("title_first")
		title.queue_free()
		root.get_node("SaveService").legacy_waiting = true
		title = _title(PROBLEMS)
		await _snap("title_problems")
		root.get_node("SaveService").legacy_waiting = false
		var dlg: AcceptDialog = title.show_newer_save(1)
		await _snap("title_newer")
		dlg.hide()
		title.queue_free()
		title = _title(FULL)
		await _snap("title")
		dlg = title.confirm_delete(1)
		await _snap("title_delete")
		dlg.hide()
		dlg = title.show_slots_full()
		await _snap("title_full")
		dlg.hide()
		dlg = title.show_settings()
		await _snap("title_settings")
		dlg.hide()
		dlg = title.show_credits()
		await _snap("title_credits")
		dlg.hide()
		title.queue_free()
	st.reset_to_defaults()
	_tag = ""
	var hub = load("res://scenes/hacienda/hacienda_hub.tscn").instantiate()
	root.add_child(hub)
	await _snap("hub_plain")
	hub.show_pause_card()
	await _snap("hub_pause")
	quit(0)
