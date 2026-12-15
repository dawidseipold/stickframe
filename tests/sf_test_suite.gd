extends SceneTree
## Base for headless test scripts: call [method expect], then [method finish].


var _failures: int = 0


func expect(condition: bool, message: String) -> void:
	if condition:
		print("ok   ", message)
	else:
		printerr("FAIL ", message)
		_failures += 1


func finish() -> void:
	if _failures == 0:
		print("ALL CHECKS PASSED")
	else:
		printerr("%d CHECK(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)
