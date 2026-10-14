extends "res://tests/test_base.gd"

func test_harness_runs() -> void:
	eq(1 + 1, 2, "arithmetic smoke test")

func test_main_script_loads() -> void:
	check(load("res://main.gd") != null, "main.gd must parse")


func test_main_scene_exposes_playable_flow() -> void:
	var scene: PackedScene = load("res://main.tscn")
	check(scene != null, "main scene must load")
	var game = scene.instantiate()
	game.start_new_game()
	check(game.has_method("start_new_game"), "new game flow exists")
	for method in ["show_menu", "show_shop", "show_briefing", "show_duel", "resolve_duel", "show_round_result", "show_reward", "show_run_end"]:
		check(game.has_method(method), "%s exists" % method)
	check(not game.has_method("start_battle"), "grid battle is absent from active controller")
	game.free()
