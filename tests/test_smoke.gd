extends "res://tests/test_base.gd"

func test_harness_runs() -> void:
	eq(1 + 1, 2, "arithmetic smoke test")

func test_main_script_loads() -> void:
	check(load("res://main.gd") != null, "main.gd must parse")


func test_main_scene_exposes_playable_flow() -> void:
	var scene: PackedScene = load("res://main.tscn")
	check(scene != null, "main scene must load")
	var game = scene.instantiate()
	check(game.has_method("start_new_game"), "new game flow exists")
	check(game.has_method("open_shop"), "shop flow exists")
	check(game.has_method("start_battle"), "battle flow exists")
	check(game.has_method("end_player_turn"), "turn control exists")
	game.free()
