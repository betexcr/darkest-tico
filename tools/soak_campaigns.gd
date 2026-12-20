extends SceneTree

## Crash soak (P6-51, for P6-53): plays whole bot campaigns (tools/playtest_campaign.gd), each
## in its own Godot process, and appends one telemetry line per session to a JSON-lines log
## saying whether it ended cleanly, crashed, timed out or printed a SCRIPT ERROR. The bot
## writes its own game telemetry (mission_end, week, stress_spike, campaign_end) to the same
## log, so `python3 tools/telemetry_report.py <log>` prints the crash-free rate next to how
## far each campaign got.
##
##   godot --headless --path . -s tools/soak_campaigns.gd -- [options]
##
## Options (after the "--"):
##   --sessions N      sessions to play (default 3); with --hours, the most to play
##   --hours H         keep starting sessions until H hours have passed (default 0: off)
##   --weeks W         weeks per campaign (default 100; a campaign that wins stops early)
##   --seed S          seed of the first session; session k plays seed S + k (default 1)
##   --timeout-min M   a session still running after M minutes is killed (default 90)
##   --out PATH        the log (default user://soak.jsonl; an absolute path works too)
##   --logs DIR        keep every session's full output here as soak_<seed>.log (default:
##                     only failed sessions' output is kept, next to the log)
##   --bot "ARGS"      more options for the bot, e.g. --bot "--route direct --set k=v"
##
## A session line: {"kind": "soak_session", "t", "week" (the week the campaign reached),
## "session", "seed", "result": ok | crash | timeout | script_error | stall, "exit_code",
## "script_errors", "seconds", "weeks", "first_error"}. "crash" = a non-zero exit, a signal or
## no "Done in" line at the end; "script_error" = it finished but printed SCRIPT ERROR;
## "stall" (P6-53) = an expedition did not end within the bot's MAX_STEPS frames (a softlock).
## Runs are independent processes, so one crash never stops the soak. Ctrl+C stops it; the
## lines already written stay.

const BOT := "res://tools/playtest_campaign.gd"

var _opts := {"sessions": 3, "hours": 0.0, "weeks": 100, "seed": 1, "timeout-min": 90.0,
	"out": "user://soak.jsonl", "logs": "", "bot": ""}


func _initialize() -> void:
	_run.call_deferred()


func _parse_args() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var k: int = 0
	while k < a.size():
		var flag: String = a[k]
		var val: String = a[k + 1] if k + 1 < a.size() else ""
		match flag:
			"--sessions", "--weeks", "--seed":
				_opts[flag.trim_prefix("--")] = int(val)
				k += 1
			"--hours", "--timeout-min":
				_opts[flag.trim_prefix("--")] = float(val)
				k += 1
			"--out", "--logs", "--bot":
				_opts[flag.trim_prefix("--")] = val
				k += 1
			_:
				push_warning("soak_campaigns: unknown option %s" % flag)
		k += 1


func _run() -> void:
	_parse_args()
	var exe: String = OS.get_executable_path()
	var project: String = ProjectSettings.globalize_path("res://")
	var out: String = ProjectSettings.globalize_path(str(_opts["out"]))
	var log_dir: String = ProjectSettings.globalize_path(str(_opts["logs"])) if str(_opts["logs"]) != "" else out.get_base_dir()
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	DirAccess.make_dir_recursive_absolute(log_dir)
	var t_all: int = Time.get_ticks_msec()
	var deadline: float = float(_opts["hours"]) * 3600.0
	var counts: Dictionary = {}
	var n: int = 0
	print("Soak: %s session(s)%s, %d weeks each, timeout %.1f min, log %s" % [str(int(_opts["sessions"])) if deadline <= 0.0 or OS.get_cmdline_user_args().has("--sessions") else "any number of",
		(" or %.1f h" % float(_opts["hours"])) if deadline > 0.0 else "", int(_opts["weeks"]), float(_opts["timeout-min"]), out])
	# --hours without --sessions: no session limit, only the clock.
	var cap: int = int(_opts["sessions"]) if deadline <= 0.0 or OS.get_cmdline_user_args().has("--sessions") else 1 << 30
	while n < cap:
		if deadline > 0.0 and (Time.get_ticks_msec() - t_all) / 1000.0 >= deadline:
			break
		var s: int = int(_opts["seed"]) + n
		var res: Dictionary = await _session(exe, project, out, log_dir, n, s)
		counts[res["result"]] = int(counts.get(res["result"], 0)) + 1
		print("session %d  seed %d  %-12s %6.0f s  week %d%s" % [n + 1, s, res["result"], float(res["seconds"]), int(res["week"]),
			("  " + str(res["first_error"])) if str(res["first_error"]) != "" else ""])
		n += 1
	var ok: int = int(counts.get("ok", 0))
	print("%d session(s) in %.0f min: %s; crash-free %.1f%%" % [n, (Time.get_ticks_msec() - t_all) / 60000.0,
		", ".join(PackedStringArray(counts.keys().map(func(k): return "%s %d" % [k, counts[k]]))), 100.0 * ok / maxf(n, 1.0)])
	quit(0 if ok == n else 1)


## Plays one campaign in its own process; appends its soak_session line. Returns that line.
func _session(exe: String, project: String, out: String, log_dir: String, k: int, s: int) -> Dictionary:
	var log_path: String = log_dir.path_join("soak_%d.log" % s)
	if FileAccess.file_exists(log_path):
		DirAccess.remove_absolute(log_path)
	var args: PackedStringArray = PackedStringArray(["--headless", "--path", project, "--log-file", log_path, "-s", BOT, "--",
		"--campaigns", "1", "--weeks", str(int(_opts["weeks"])), "--seed", str(s), "--telemetry", out, "--quiet"])
	for extra in str(_opts["bot"]).split(" ", false):
		args.append(extra)
	var t0: int = Time.get_ticks_msec()
	var pid: int = OS.create_process(exe, args)
	var timed_out: bool = false
	if pid <= 0:
		return _write(out, {"session": k, "seed": s, "result": "crash", "exit_code": -1, "script_errors": 0, "seconds": 0,
			"weeks": int(_opts["weeks"]), "first_error": "could not start Godot"}, 0)
	while OS.is_process_running(pid):
		if (Time.get_ticks_msec() - t0) / 60000.0 >= float(_opts["timeout-min"]):
			OS.kill(pid)
			timed_out = true
			break
		await create_timer(1.0).timeout
	var code: int = -1 if timed_out else OS.get_process_exit_code(pid)
	var text: String = FileAccess.get_file_as_string(log_path)
	var errors: int = text.count("SCRIPT ERROR")
	var first: String = ""
	var lines: PackedStringArray = text.split("\n")
	for i in lines.size():
		if lines[i].contains("SCRIPT ERROR") or lines[i].contains("Program crashed"):
			first = lines[i].strip_edges()
			if i + 1 < lines.size() and lines[i + 1].strip_edges().begins_with("at:"):
				first += " " + lines[i + 1].strip_edges()
			break
	var result: String = "ok"
	if timed_out:
		result = "timeout"
	elif code != 0 or text.contains("Program crashed") or not text.contains("Done in"):
		result = "crash"
	elif errors > 0:
		result = "script_error"
	elif text.contains("did not end in"):
		# P6-53: the bot's expedition ran MAX_STEPS frames without ending (a softlock).
		result = "stall"
		if first == "":
			for ln in lines:
				if ln.contains("did not end in"):
					first = ln.strip_edges()
					break
	# The week the campaign reached: from the bot's last "week N" in the log (--quiet prints
	# one progress line per campaign).
	var week: int = 0
	var m := RegEx.create_from_string("week (\\d+)").search_all(text)
	if not m.is_empty():
		week = int(m[-1].get_string(1))
	if result == "ok" and str(_opts["logs"]) == "":
		DirAccess.remove_absolute(log_path)
	return _write(out, {"session": k, "seed": s, "result": result, "exit_code": code, "script_errors": errors,
		"seconds": int((Time.get_ticks_msec() - t0) / 1000.0), "weeks": int(_opts["weeks"]), "first_error": first,
		"log": "" if result == "ok" and str(_opts["logs"]) == "" else log_path}, week)


## Appends one line in the Telemetry autoload's format (kind, t, week + the data).
func _write(out: String, data: Dictionary, week: int) -> Dictionary:
	var line: Dictionary = data.duplicate()
	line["kind"] = "soak_session"
	line["t"] = int(Time.get_unix_time_from_system())
	line["week"] = week
	var f: FileAccess = FileAccess.open(out, FileAccess.READ_WRITE) if FileAccess.file_exists(out) else FileAccess.open(out, FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line(JSON.stringify(line))
		f.close()
	return line
