extends SceneTree

## Runs every test (P1-01): tests/smoke_expedition.gd and each tests/test_*.gd, one Godot
## process each (every test is its own SceneTree script that quits with 0 or 1), and exits 1
## if any of them failed: a non-zero exit, a "SCRIPT ERROR" in its output, or no exit at all
## within the time limit. New test files join automatically.
##   godot --headless --path . -s tests/run_tests.gd
##   godot --headless --path . -s tests/run_tests.gd -- --only test_hub,test_ui
##   godot --headless --path . -s tests/run_tests.gd -- --skip smoke_expedition --verbose
## --verbose prints each test's own output; otherwise only the failing ones' lines are shown.
## P7-08:
##   --seed N        every test rolls the global RNG from seed N (default 1; SaveService reads
##                   `-- --seed N` in a `-s` run), so a run is the same every time. A failing
##                   test prints the line that replays it alone. `--seed random` picks a new
##                   seed for the whole run (to hunt for flaky tests).
##   --long          after the tests, also runs a short crash soak (tools/soak_campaigns.gd,
##                   2 bot campaigns of 3 weeks) and the performance probe (tools/perf_probe.gd,
##                   data/perf_budget.json); about 3 more minutes. `--only` / `--skip` take
##                   their names too ("soak", "perf_probe"); `--only soak` runs just that one.
## P1-24:
##   --timeout N     each test process is killed after N seconds (default 300; long jobs get
##                   LONG_JOB_TIMEOUT_S) and reported as failed with its last output lines.
##                   The child's output goes through a log file (tests/proc_runner.gd).

const TEST_DIR := "res://tests"
## The global RNG seed each test gets when --seed is not given.
const DEFAULT_SEED := 1
## Seconds a test may run before it is killed and counted as failed (--timeout overrides).
const DEFAULT_TIMEOUT_S := 300.0
## The --long jobs run longer (the soak has its own 15-minute limit inside).
const LONG_JOB_TIMEOUT_S := 1200.0
const LOG_DIR := "user://qa/run_tests"
## --long: the extra jobs, each a tool run in its own process. Its output and exit code are
## judged like a test's.
const LONG_JOBS := [
	{"name": "soak", "script": "res://tools/soak_campaigns.gd",
		"args": ["--sessions", "2", "--weeks", "3", "--timeout-min", "15", "--out", "user://qa/soak_long.jsonl"],
		"fresh": "user://qa/soak_long.jsonl"},
	# --skip-imports: a checkout whose .import files the editor made (before
	# tools/texture_import.py) would fail the pictures check; tools/build.sh covers that.
	{"name": "perf_probe", "script": "res://tools/perf_probe.gd", "args": ["--skip-imports"]},
]


func _initialize() -> void:
	_run.call_deferred()


func _names() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(TEST_DIR):
		if f.ends_with(".gd") and (f.begins_with("test_") or f == "smoke_expedition.gd"):
			out.append(f.get_basename())
	out.sort()
	# The smoke test plays whole expeditions: run it first, as AGENTS.md lists it.
	if out.has("smoke_expedition"):
		out.erase("smoke_expedition")
		out.push_front("smoke_expedition")
	return out


func _list_arg(args: PackedStringArray, flag: String) -> Array:
	var k: int = args.find(flag)
	if k < 0 or k + 1 >= args.size():
		return []
	return Array(args[k + 1].split(",", false)).map(func(x): return str(x).strip_edges().trim_suffix(".gd"))


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var only: Array = _list_arg(args, "--only")
	var skip: Array = _list_arg(args, "--skip")
	var verbose: bool = args.has("--verbose")
	var long: bool = args.has("--long")
	var seed_arg: Array = _list_arg(args, "--seed")
	var timeout_arg: Array = _list_arg(args, "--timeout")
	var timeout_s: float = float(timeout_arg[0]) if not timeout_arg.is_empty() else DEFAULT_TIMEOUT_S
	var runner = load("res://tests/proc_runner.gd")
	var run_seed: int = DEFAULT_SEED
	if not seed_arg.is_empty():
		randomize()
		run_seed = randi() % 1000000 if str(seed_arg[0]) == "random" else int(seed_arg[0])
	var keep := func(n): return (only.is_empty() or only.has(n)) and not skip.has(n)
	var names: Array = _names().filter(keep)
	var jobs: Array = LONG_JOBS.filter(func(j): return keep.call(j["name"])) if long else []
	if names.is_empty() and jobs.is_empty():
		print("run_tests: no test matches")
		quit(1)
		return
	var exe: String = OS.get_executable_path()
	var project: String = ProjectSettings.globalize_path("res://")
	var failed: Array = []
	var t_all: int = Time.get_ticks_msec()
	print("Running %d test(s)%s, seed %d" % [names.size(), (" + %d long job(s)" % jobs.size()) if long else "", run_seed])
	var runs: Array = []
	for n in names:
		runs.append({"name": n, "script": "%s/%s.gd" % [TEST_DIR, n], "args": ["--seed", str(run_seed)]})
	runs.append_array(jobs)
	for r in runs:
		var n: String = str(r["name"])
		var t0: int = Time.get_ticks_msec()
		if r.has("fresh") and FileAccess.file_exists(str(r["fresh"])):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(str(r["fresh"])))
		var cmd: Array = ["--headless", "--path", project, "-s", str(r["script"]), "--"]
		cmd.append_array(r["args"])
		var is_test: bool = str(r["script"]).begins_with(TEST_DIR)
		var limit: float = timeout_s if is_test else maxf(timeout_s, LONG_JOB_TIMEOUT_S)
		var res: Dictionary = runner.run(exe, cmd, limit, "%s/%s.log" % [LOG_DIR, n])
		var code: int = int(res["code"])
		var timed_out: bool = bool(res["timed_out"])
		var text: String = str(res["text"])
		var errors: int = text.count("SCRIPT ERROR")
		var m := RegEx.create_from_string("(\\d+) failure\\(s\\)").search(text)
		var summary: String = ("%s failure(s)" % m.get_string(1)) if m != null else ("exit %d" % code)
		if timed_out:
			summary = "TIMED OUT after %.0f s (--timeout)" % limit
		var ok: bool = code == 0 and errors == 0 and not timed_out
		print("%s  %-26s %6.1f s  %s%s" % ["ok  " if ok else "FAIL", n, (Time.get_ticks_msec() - t0) / 1000.0, summary,
			("  %d SCRIPT ERROR" % errors) if errors > 0 else ""])
		if verbose or not ok:
			var lines: PackedStringArray = text.split("\n")
			for i in lines.size():
				var line: String = lines[i]
				# A long job's own report is its last lines.
				if verbose or line.contains("FAIL") or line.contains("SCRIPT ERROR") or line.strip_edges().begins_with("at: res://") \
						or (not is_test and i >= lines.size() - 20):
					print("      " + line)
			if not ok and is_test:
				print("      replay: godot --headless --path . -s %s -- --seed %d" % [str(r["script"]).trim_prefix("res://"), run_seed])
		if not ok:
			failed.append(n)
	print("%d of %d passed in %.0f s%s" % [runs.size() - failed.size(), runs.size(), (Time.get_ticks_msec() - t_all) / 1000.0,
		("; failed: " + ", ".join(failed)) if not failed.is_empty() else ""])
	quit(1 if not failed.is_empty() else 0)
