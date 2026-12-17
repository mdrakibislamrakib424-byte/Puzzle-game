extends RefCounted
## Base class for all unit tests.
## Test methods must start with "test_". Override before_each/after_each if needed.

## Node the test may attach temporary nodes to (set by the runner).
var host: Node
var failures: Array[String] = []
var assertion_count: int = 0


func before_each() -> void:
	pass


func after_each() -> void:
	pass


func assert_true(condition: bool, message: String = "") -> void:
	assertion_count += 1
	if not condition:
		failures.append("expected true. %s" % message)


func assert_false(condition: bool, message: String = "") -> void:
	assertion_count += 1
	if condition:
		failures.append("expected false. %s" % message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	assertion_count += 1
	if actual != expected:
		failures.append("expected <%s> but got <%s>. %s" % [str(expected), str(actual), message])
