extends RefCounted

## Safe JSON files in user:// (P1-19's rules, shared by every save slot and the records file
## since P9-80). One file is up to three on disk: `<name>.json`, the previous good one
## `<name>.json.bak`, and `<name>.json.tmp` while a write is under way.
## - write(): temp file, read back, the good file becomes `.bak`, the temp file is renamed into
##   place. Every step is one rename or one removal, so a crash between any two of them leaves
##   at least one complete file.
## - pick(): the newest complete one of the three (the file, else a complete `.tmp` left by a
##   crash between the two renames, else the `.bak`). It only reads.
## - load_file(): pick(), after copying an unreadable file aside (`<name>.broken-<time>.json`).
## - A file whose "version" is newer than this build's is never written over (P8-02).
## - move_set(): moves a file with its `.bak` to another name; it can be cut off anywhere and
##   run again (the old user://save.json → slot 1).
## No autoloads are named here, so any script may preload it.

## Test hook (tests/test_save_slots.gd): -1 = off; N = N more changes to the disk work, the next
## one is cut off half-way (a write or a copy leaves half a file) and everything after it is
## lost, as in a crash or a power cut.
static var crash_after: int = -1
## True once the simulated crash happened.
static var crashed: bool = false


static func backup_path(path: String) -> String:
	return path + ".bak"


static func temp_path(path: String) -> String:
	return path + ".tmp"


## The parsed file (a Dictionary), or null when it is missing, empty or not valid JSON.
static func read(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	# JSON.parse() returns the error instead of printing it (a broken save is handled, not a bug).
	var json := JSON.new()
	if json.parse(f.get_as_text()) != OK or not (json.data is Dictionary):
		return null
	return json.data


## The "version" of parsed `data` when it is newer than `current`, else 0.
static func newer_version(data: Variant, current: int) -> int:
	if data is Dictionary and int(data.get("version", 0)) > current:
		return int(data.get("version", 0))
	return 0


## What a load of `path` would use, without touching the disk:
## {data (null = nothing readable), from ("main" | "tmp" | "bak" | ""), file (its path),
##  newer (the version of a file from a newer build, else 0), exists (any of the three)}.
static func pick(path: String, version: int) -> Dictionary:
	var out: Dictionary = {"data": null, "from": "", "file": "", "newer": 0, "exists": false}
	for row in [["main", path], ["tmp", temp_path(path)], ["bak", backup_path(path)]]:
		if not FileAccess.file_exists(row[1]):
			continue
		var data: Variant = read(row[1])
		# Half a temp file is a write that never happened, not a lost file.
		if data != null or row[0] != "tmp":
			out["exists"] = true
		if data != null:
			out["data"] = data
			out["from"] = row[0]
			out["file"] = row[1]
			out["newer"] = newer_version(data, version)
			break
	return out


## pick() for real: an unreadable file is copied aside first, and a complete `.tmp` is renamed
## into place. The caller must not use `data` when `newer` is set.
static func load_file(path: String, version: int) -> Dictionary:
	var p: Dictionary = pick(path, version)
	if p["from"] == "tmp":
		_settle(path)
	elif p["from"] != "main" and FileAccess.file_exists(path):
		push_warning("SafeFile: %s is unreadable; copied to %s" % [path, keep_broken(path)])
	if p["from"] == "tmp" or p["from"] == "bak":
		push_warning("SafeFile: %s: loaded %s" % [path, p["file"]])
	return p


## Writes `data` to `path` safely. False when it could not (the old file is still there).
static func write(path: String, data: Dictionary, version: int) -> bool:
	var cur: Dictionary = pick(path, version)
	if int(cur["newer"]) > 0:
		push_warning("SafeFile: %s is from a newer version of the game; not overwritten" % path)
		return false
	if cur["from"] == "tmp":
		# The temp file holds the newest state (a crash between the renames): don't write over it.
		if not _settle(path):
			return false
		cur["from"] = "main"
	var tmp: String = temp_path(path)
	if not _write_text(tmp, JSON.stringify(data, "\t")):
		push_warning("SafeFile: cannot write %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	if read(tmp) == null:
		push_warning("SafeFile: %s did not read back; the old file is kept" % tmp)
		_remove(tmp)
		return false
	if cur["from"] == "main":
		# The current file is good: it becomes the backup.
		_remove(backup_path(path))
		_rename(path, backup_path(path))
	else:
		# Unreadable (load_file copied it aside) or missing; the older .bak stays as it is.
		_remove(path)
	if not _rename(tmp, path):
		push_warning("SafeFile: cannot move %s into place" % tmp)
		return false
	return true


## Copies an unreadable file next to it as <name>.broken-<unix time>.json; returns that path.
static func keep_broken(path: String) -> String:
	return keep_aside(path, "broken-%d" % int(Time.get_unix_time_from_system()))


## Copies `path` to `<name>.<tag>.json` in the same folder (never over a different file: then
## -2, -3…). Returns the copy, or "" when it could not be made byte for byte.
static func keep_aside(path: String, tag: String) -> String:
	var base: String = path.trim_suffix(".bak").get_basename()
	var tail: String = ".json.bak" if path.ends_with(".bak") else ".json"
	var dest: String = "%s.%s%s" % [base, tag, tail]
	var n: int = 2
	while FileAccess.file_exists(dest) and not same_bytes(path, dest):
		dest = "%s.%s-%d%s" % [base, tag, n, tail]
		n += 1
	return dest if _copy(path, dest) else ""


## Removes the file, its `.bak` and its `.tmp`; the file goes last, so a cut-off removal leaves
## the whole save and never an older backup in its place.
static func remove_set(path: String) -> bool:
	for p in [temp_path(path), backup_path(path), path]:
		if not _remove(p):
			return false
	return true


## True when `to` can take `from`: nothing there, or only the `.bak` that a cut-off move_set of
## this same file left.
static func can_take(from: String, to: String) -> bool:
	if FileAccess.file_exists(to) or read(temp_path(to)) != null:
		return false
	return not FileAccess.file_exists(backup_path(to)) or same_bytes(backup_path(from), backup_path(to))


## Moves `from` and its `.bak` to `to` (same folder; `can_take` must hold). The rename of the
## file itself is the moment it moves: before it everything is still at `from`, after it
## everything is at `to`. True when it is all at `to`; false leaves everything at `from`.
static func move_set(from: String, to: String) -> bool:
	if read(from) != null:
		_remove(temp_path(from))  # a write that never finished; the file is good
	elif read(temp_path(from)) != null and not _settle(from):
		return false
	if not FileAccess.file_exists(from):
		return FileAccess.file_exists(backup_path(from)) and _rename(backup_path(from), backup_path(to))
	var has_bak: bool = FileAccess.file_exists(backup_path(from))
	if has_bak and not _copy(backup_path(from), backup_path(to)):
		return false
	if not _rename(from, to):
		if has_bak:
			_remove(backup_path(to))
		return false
	_remove(backup_path(from))
	return true


## True when both files exist and hold the same bytes.
static func same_bytes(a: String, b: String) -> bool:
	return FileAccess.file_exists(a) and FileAccess.file_exists(b) and FileAccess.get_file_as_bytes(a) == FileAccess.get_file_as_bytes(b)


## A complete `.tmp` whose file is missing or unreadable takes its place.
static func _settle(path: String) -> bool:
	if FileAccess.file_exists(path):
		if keep_broken(path) == "" or not _remove(path):
			return false
	return _rename(temp_path(path), path)


# --- The only four calls that change the disk ------------------------------------------------

## 0 = do it, 1 = cut off half-way, 2 = never happens.
static func _fate() -> int:
	if crash_after < 0:
		return 0
	if crashed:
		return 2
	if crash_after > 0:
		crash_after -= 1
		return 0
	crashed = true
	return 1


static func _write_text(path: String, text: String) -> bool:
	return _write_bytes(path, text.to_utf8_buffer())


static func _write_bytes(path: String, bytes: PackedByteArray) -> bool:
	var fate: int = _fate()
	if fate == 2:
		return false
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes if fate == 0 else bytes.slice(0, bytes.size() >> 1))
	f.close()
	return fate == 0


## Copies through a `.part` file, checked byte for byte, so `to` is never half a file.
static func _copy(from: String, to: String) -> bool:
	if same_bytes(from, to):
		return true
	var part: String = to + ".part"
	if not _write_bytes(part, FileAccess.get_file_as_bytes(from)) or not same_bytes(from, part):
		_remove(part)
		return false
	return _rename(part, to)


static func _rename(from: String, to: String) -> bool:
	if _fate() != 0:
		return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to)) == OK


## True when `path` is gone (or was never there).
static func _remove(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	if _fate() != 0:
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
