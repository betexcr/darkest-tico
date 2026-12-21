extends SceneTree

## P1-24: the per-test time limit. A process that never quits is killed at the limit and
## reported (timed_out, its output kept); one that quits is reported with its exit code.

var _failures := 0


func _check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   " + what)
	else:
		_failures += 1
		print("  FAIL " + what)


func _initialize() -> void:
	var runner = load("res://tests/proc_runner.gd")
	var exe: String = OS.get_executable_path()
	var project: String = ProjectSettings.globalize_path("res://")
	var hang: Dictionary = runner.run(exe, ["--headless", "--path", project, "-s", "res://tests/fixtures/hang_forever.gd"],
		4.0, "user://qa/test_run_timeout_hang.log")
	_check(hang["timed_out"], "a hung process is killed at the limit")
	_check(float(hang["seconds"]) < 15.0, "killed close to the limit (%.1f s)" % float(hang["seconds"]))
	_check(str(hang["text"]).contains("hang_forever: started"), "its output up to the kill is kept")
	var quick: Dictionary = runner.run(exe, ["--headless", "--path", project, "-s", "res://tests/fixtures/quit_with_code.gd"],
		60.0, "user://qa/test_run_timeout_quick.log")
	_check(not quick["timed_out"], "a process that quits is not killed")
	_check(int(quick["code"]) == 3, "its exit code comes back (%d)" % int(quick["code"]))
	print("%d failure(s)" % _failures)
	quit(1 if _failures > 0 else 0)
