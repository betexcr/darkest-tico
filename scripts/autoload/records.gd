extends Node

## What outlives a campaign (P9-80): user://records.json, shared by the three save slots and
## never touched by starting, deleting or loading one. A small key → value store for the systems
## that keep a best or a past result (P9-12a, the level a campaign was won at); empty until one
## of them writes to it.
##   Records.set_record("best_curse_level", 4)
##   int(Records.get_record("best_curse_level", 0))
## Values are plain JSON (bool, number, string, array, dictionary); numbers come back as floats.
## Same safe writes as the saves (scripts/data/safe_file.gd: `.bak`, a broken file is copied
## aside), and a file from a newer build is read but never written over. Off in `-s` runs: a
## test sets `path` and `enabled`, then calls `load_records()`.

const SafeFile := preload("res://scripts/data/safe_file.gd")

const RECORDS_PATH := "user://records.json"
## Bump it only when the shape of the file changes; a new key needs no bump.
const RECORDS_VERSION := 1

var path: String = RECORDS_PATH
var enabled: bool = true
var _records: Dictionary = {}


func _ready() -> void:
	enabled = not SaveService.is_script_run()
	load_records()


## Reads the file again (nothing readable: no records).
func load_records() -> void:
	_records = {}
	if not enabled:
		return
	var data: Variant = SafeFile.load_file(path, RECORDS_VERSION)["data"]
	if data is Dictionary and data.get("records", null) is Dictionary:
		_records = data["records"]


## The value under `key`, or `fallback`. Arrays and dictionaries are copies.
func get_record(key: String, fallback: Variant = null) -> Variant:
	var v: Variant = _records.get(key, fallback)
	return v.duplicate(true) if v is Array or v is Dictionary else v


## Stores `value` and writes the file at once. False when it could not be written (off, disk
## full, a file from a newer build); the value still counts until the game closes.
func set_record(key: String, value: Variant) -> bool:
	_records[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	if not enabled:
		return false
	return SafeFile.write(path, {"version": RECORDS_VERSION, "records": _records}, RECORDS_VERSION)
