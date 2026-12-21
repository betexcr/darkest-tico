extends SceneTree

## Quits at once with exit code 3 (P1-24): tests/test_run_timeout.gd checks that the exit
## code of a process run with a time limit comes back.

func _initialize() -> void:
	print("quit_with_code: 3")
	quit(3)
