extends SceneTree

## Screens of the time after the ending (P9-12): the title menu with "Otra vuelta", the clauses
## card, the slot card and the hub with a Condena, the ending page.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 \
##     -s tools/screens/after_screenshot.gd -- [--out build/after] [--scale 1.3] [--lang en]
## [--only card,hub] saves just those.

const TitleScene := "res://scenes/bootstrap/title_screen.tscn"
const HubScene := "res://scenes/hacienda/hacienda_hub.tscn"

var _out: String = "res://build/after"
var _only: PackedStringArray = PackedStringArray()
var _gs


func _initialize() -> void:
	_run.call_deferred()


func _shot(name: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	if not _only.is_empty() and not _only.has(name):
		return
	root.get_viewport().get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("  ", name)


func _clear() -> void:
	for c in root.get_children():
		if c is Control:
			c.queue_free()
	for i in 3:
		await process_frame


func _run() -> void:
	await process_frame
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var st = root.get_node("Settings")
	st.reset_to_defaults()
	st.set_value("reduced_motion", true)
	for i in a.size() - 1:
		match a[i]:
			"--out": _out = a[i + 1]
			"--scale": st.set_value("text_scale", float(a[i + 1]))
			"--lang": st.set_value("language", a[i + 1])
			"--only": _only = a[i + 1].split(",")
	_out = ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1280, 720)
	seed(1)
	_gs = root.get_node("GameState")
	_gs.reset_party_from_catalog()
	var svc = root.get_node("SaveService")
	var rec = root.get_node("Records")
	rec.set_record("wins", [{"ending": "romper", "condena": 5, "clauses": [], "week": 47, "at": 0}])
	var three: Array = ["precio_de_turista", "vigencia_prolongada", "sin_apelacion"]
	_gs.week = 12
	_gs.colones = 4200
	_gs.clauses = three
	var one: Dictionary = svc.summary_of(_gs.to_save_dict())
	one.merge({"slot": 1, "state": "ok", "saved_at": 1797000000, "opened": 2})
	var two: Dictionary = one.duplicate()
	two.merge({"slot": 2, "won": true, "clauses": [], "week": 47, "regions_cleared": 5, "opened": 1}, true)
	var title = load(TitleScene).instantiate()
	title.slots_override = [one, two, {"slot": 3, "state": "empty"}]
	root.add_child(title)
	await _shot("title")
	var card = title.show_round()
	for id in three:
		card.find_child(id, true, false).button_pressed = true
	await _shot("card")
	card.hide()
	await _clear()
	root.add_child(load(HubScene).instantiate())
	await _shot("hub")
	await _clear()
	_gs.story_flags = {"finale_pending": true, "porton_acto_notarios": true, "porton_acto_corazon": true, "porton_acto_pacto": true}
	var ending = load("res://scripts/expedition/ending_screen.gd").new()
	root.add_child(ending)
	await process_frame
	ending._choose("romper")
	await _shot("ending")
	quit()
