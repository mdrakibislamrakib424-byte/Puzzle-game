extends Node
## Headless unit-test runner.
## Run: godot --headless --path . res://tests/test_runner.tscn
## Exit code 0 = all passed, 1 = failures (or no tests found).

const TestCase = preload("res://tests/test_case.gd")
const UNIT_DIR: String = "res://tests/unit"


func _ready() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	var total_tests: int = 0
	var total_failed: int = 0
	var total_assertions: int = 0

	var files: PackedStringArray = DirAccess.get_files_at(UNIT_DIR)
	files.sort()
	for file_name: String in files:
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		var script: GDScript = load("%s/%s" % [UNIT_DIR, file_name]) as GDScript
		if script == null:
			print("[FAIL] cannot load %s" % file_name)
			total_failed += 1
			continue

		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue

			var test_case: TestCase = script.new()
			test_case.host = self
			test_case.before_each()
			await test_case.call(method_name)
			test_case.after_each()

			total_tests += 1
			total_assertions += test_case.assertion_count
			var label: String = "%s::%s" % [file_name, method_name]
			if test_case.failures.is_empty():
				print("[PASS] %s" % label)
			else:
				total_failed += 1
				print("[FAIL] %s" % label)
				for failure: String in test_case.failures:
					print("       - %s" % failure)

	print("------------------------------------------")
	print("Tests: %d | Failed: %d | Assertions: %d" % [total_tests, total_failed, total_assertions])

	var exit_code: int = 0
	if total_failed > 0 or total_tests == 0:
		exit_code = 1
	get_tree().quit(exit_code)
