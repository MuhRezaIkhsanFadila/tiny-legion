extends SceneTree

const SUITES := [
	"res://tests/test_smoke.gd",
	"res://tests/test_run_state.gd",
	"res://tests/test_battle_flow.gd",
	"res://tests/test_card_duel_engine.gd",
	"res://tests/test_card_run_state.gd",
]

var assertions_failed := 0
var tests_run := 0
var tests_failed := 0
var current_test := ""

func _init() -> void:
	var filters := _filters()
	for path in SUITES:
		if filters.suite != "" and path.get_file().get_basename() != filters.suite:
			continue
		var suite = load(path).new()
		suite.runner = self
		for method in suite.get_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			if filters.test != "" and method_name != filters.test:
				continue
			current_test = "%s::%s" % [path.get_file().get_basename(), method_name]
			var before := assertions_failed
			suite.call(method_name)
			tests_run += 1
			if assertions_failed == before:
				print("PASS " + current_test)
			else:
				tests_failed += 1
				print("FAIL " + current_test)
	print("%d/%d passed" % [tests_run - tests_failed, tests_run])
	quit(1 if tests_failed > 0 or tests_run == 0 else 0)

func record_assertion(condition: bool, message: String) -> void:
	if not condition:
		assertions_failed += 1
		printerr("  %s: %s" % [current_test, message])

func _filters() -> Dictionary:
	var result := {"suite": "", "test": ""}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--suite="):
			result.suite = arg.trim_prefix("--suite=")
		elif arg.begins_with("--test="):
			result.test = arg.trim_prefix("--test=")
	return result
