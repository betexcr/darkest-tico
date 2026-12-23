extends SceneTree

## Prints the expedition saved in a campaign file (P9-13, doc 13 §2.2): it is packed, so the file itself
## can't be read. For bug reports and for checking a new variable. Only reads.
##   godot --headless --path . -s tools/show_run.gd -- <save_1.json> [variable …]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var data = JSON.parse_string(FileAccess.get_file_as_string(args[0])) if not args.is_empty() else null
	if not data is Dictionary:
		print("Usage: -- <save.json> [variable …]")
		quit(1)
		return
	if not data.get("run", null) is Dictionary:
		print("No expedition in this save.")
		quit(0)
		return
	var gs = root.get_node("GameState")
	var state: Dictionary = gs.unpack(data["run"])
	print("region %s, mission %s, at %s, build %s" % [data["run"].get("region"), data["run"].get("mission"), data["run"].get("at"), data["run"].get("build")])
	if state.is_empty():
		print("Damaged: it doesn't match its check.")
		quit(1)
		return
	gs.clear_campaign()
	gs.apply_save_data(data)  # says what is wrong in a warning
	print("Can be resumed." if gs.mission_active else "Can't be resumed.")
	var shown: Dictionary = state["vars"].duplicate()
	shown.merge({"heroes": state["heroes"], "point": state["point"], "dice": state["dice"]})
	for k in shown:
		if args.size() == 1 or args.slice(1).has(str(k)):
			print("\n%s = %s" % [k, JSON.stringify(shown[k], "  ")])
	quit(0)
