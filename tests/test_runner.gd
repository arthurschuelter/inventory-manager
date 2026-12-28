extends SceneTree
## Headless test runner for the inventory_manager package.
## Run with: godot --headless --path . --script res://tests/test_runner.gd

const TEST_SUITES := [
	"res://tests/test_core.gd",
	"res://tests/test_ui.gd",
	"res://tests/test_demo.gd",
]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	for path in TEST_SUITES:
		var suite: Object = load(path).new()
		print("\n== %s ==" % path)
		await suite.run(self)
	print("\n%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("  ok: " + label)
	else:
		_failed += 1
		push_error("FAIL: " + label)


func check_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
		print("  ok: " + label)
	else:
		_failed += 1
		push_error("FAIL: %s (expected %s, got %s)" % [label, expected, actual])
