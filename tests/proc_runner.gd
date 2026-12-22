extends RefCounted

## Runs one Godot child process with a time limit (P1-24). `OS.execute` blocks with no limit,
## so a test that hangs (e.g. a scene that never loads) used to hang tests/run_tests.gd too.
## The child runs with non-blocking pipes (`OS.execute_with_pipe`); this drains its stdout and
## stderr while polling, kills it at the limit, writes everything it printed to `log_path`
## and returns
##   {code: int, text: String, timed_out: bool, seconds: float}
## where `code` is the exit code (-1 when killed).

## How often the child is checked. Keep it short: on Windows each line the child prints waits
## until the pipe is read, so at 50 ms every print cost a test 50 ms (P8-10).
const POLL_MS := 2  # structural
const CHUNK := 65536  # structural: bytes read from a pipe per poll


static func _drain(pipe: FileAccess, into: PackedByteArray) -> PackedByteArray:
	if pipe == null:
		return into
	while true:
		var b: PackedByteArray = pipe.get_buffer(CHUNK)
		if b.is_empty():
			break
		into.append_array(b)
	return into


static func run(exe: String, args: Array, limit_s: float, log_path: String) -> Dictionary:
	var cmd := PackedStringArray()
	for a in args:
		cmd.append(str(a))
	var t0: int = Time.get_ticks_msec()
	var p: Dictionary = OS.execute_with_pipe(exe, cmd, false)
	if p.is_empty():
		return {"code": -1, "text": "could not start %s" % exe, "timed_out": false, "seconds": 0.0}
	var pid: int = int(p["pid"])
	var out := PackedByteArray()
	var err := PackedByteArray()
	var timed_out := false
	while OS.is_process_running(pid):
		out = _drain(p["stdio"], out)
		err = _drain(p["stderr"], err)
		if limit_s > 0.0 and (Time.get_ticks_msec() - t0) / 1000.0 >= limit_s:
			OS.kill(pid)
			timed_out = true
			break
		OS.delay_msec(POLL_MS)
	out = _drain(p["stdio"], out)
	err = _drain(p["stderr"], err)
	var code: int = -1 if timed_out else OS.get_process_exit_code(pid)
	var text: String = out.get_string_from_utf8() + err.get_string_from_utf8()
	if log_path != "":
		var abs_path: String = ProjectSettings.globalize_path(log_path)
		DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
		var f := FileAccess.open(abs_path, FileAccess.WRITE)
		if f != null:
			f.store_string(text)
	return {"code": code, "text": text, "timed_out": timed_out, "seconds": (Time.get_ticks_msec() - t0) / 1000.0}
