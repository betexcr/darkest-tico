extends SceneTree

## Performance and memory budget, short form (P7-06): runs tools/perf_probe.gd in its own
## process with 2 expeditions (the leak check compares the town after the 1st and the 2nd)
## and checks that every number it measures is within data/perf_budget.json: load times,
## the 4-vs-4 fight's frame time, node / object / orphan counts per screen, growth (leaks),
## the late-campaign save. The imported-pictures check is left out (a fresh checkout's
## .import files come from Godot's defaults until tools/texture_import.py runs); the full
## probe and tools/build.sh cover it. About 30 s.
##   godot --headless --path . -s tests/test_perf_budget.gd

const EXPEDITIONS := 2

var _fail: int = 0


func _check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	if not cond:
		_fail += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var json_path: String = OS.get_user_data_dir().path_join("test_perf_budget.json")
	if FileAccess.file_exists(json_path):
		DirAccess.remove_absolute(json_path)
	var out: Array = []
	var args: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tools/perf_probe.gd", "--",
		"--expeditions", str(EXPEDITIONS), "--warmup", "1", "--skip-imports", "--json", json_path]
	var code: int = OS.execute(OS.get_executable_path(), args, out, true)
	var text: String = "\n".join(out)
	var failed_lines: Array = []
	for line in text.split("\n"):
		if line.contains("OVER ") or line.contains("FAIL") or line.contains("SCRIPT ERROR"):
			failed_lines.append(line.strip_edges())
	_check(code == 0, "perf_probe exits 0 (%d)%s" % [code, ("; " + " | ".join(failed_lines.slice(0, 6))) if not failed_lines.is_empty() else ""])
	_check(not text.contains("SCRIPT ERROR"), "the probe printed no script errors")
	var f := FileAccess.open(json_path, FileAccess.READ)
	var res = JSON.parse_string(f.get_as_text()) if f != null else null
	_check(res is Dictionary, "the probe wrote its results")
	if res is Dictionary:
		var loads: Dictionary = res.get("load_ms", {})
		_check(loads.has("title") and loads.has("hub") and loads.has("map") and loads.has("fight"), "title, town, map and fight were timed: %s" % JSON.stringify(loads))
		_check(int(res.get("counts", {}).get("fight", {}).get("enemies", 0)) == 4 and int(res["counts"]["fight"].get("heroes", 0)) == 4, "the timed fight is 4 vs 4")
		_check(res.get("expeditions", []).size() == EXPEDITIONS and res["expeditions"].all(func(r): return str(r.get("result", "")) in ["objective", "defeat"]),
			"%d expeditions played to their end" % EXPEDITIONS)
		_check(res.get("leak", {}).has("nodes_growth"), "the leak check ran: %s" % JSON.stringify(res.get("leak", {})))
		_check(int(res.get("leak", {}).get("max_orphans", 99)) == 0, "no orphan nodes at the town")
		_check(bool(res.get("save", {}).get("ok", false)) and int(res["save"].get("roster", 0)) >= 40, "the late-campaign save round-trips (%s KB)" % str(res.get("save", {}).get("kb", "?")))
		DirAccess.remove_absolute(json_path)
	if _fail > 0:
		print(text)
	print("%d failure(s)" % _fail)
	quit(1 if _fail > 0 else 0)
