extends "res://tests/test_base.gd"

func test_harness_runs() -> void:
	eq(1 + 1, 2, "arithmetic smoke test")

func test_main_script_loads() -> void:
	check(load("res://main.gd") != null, "main.gd must parse")
