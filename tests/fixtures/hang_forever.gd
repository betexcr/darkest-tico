extends SceneTree

## Never quits (P1-24): tests/test_run_timeout.gd runs it to prove the per-test time limit
## kills a hung process. Not a test itself (run_tests.gd only picks up tests/test_*.gd).

func _initialize() -> void:
	print("hang_forever: started")
