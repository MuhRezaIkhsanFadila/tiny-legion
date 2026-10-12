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


func test_run_state_round_trip_and_language_switch() -> void:
	var game = load("res://main.tscn").instantiate()
	check(game.has_method("serialize_run"), "run can be serialized")
	check(game.has_method("restore_run_data"), "run can be restored")
	check(game.has_method("set_language"), "language can change")
	if not game.has_method("serialize_run") or not game.has_method("restore_run_data"):
		game.free()
		return
	game.player_hp = 70
	game.coins = 14
	game.wave = 6
	game.phase = "PLACEMENT"
	var snapshot: Dictionary = game.serialize_run()
	game.player_hp = 1
	game.coins = 0
	game.wave = 1
	check(game.restore_run_data(snapshot), "valid run restores")
	eq(game.player_hp, 70, "hp restored")
	eq(game.coins, 14, "coins restored")
	eq(game.wave, 6, "wave restored")
	game.set_language("en")
	eq(game.tr_key("menu_new"), "NEW GAME", "English copy")
	game.set_language("id")
	eq(game.tr_key("menu_new"), "MAIN BARU", "Indonesian copy")
	game.free()


func test_robot_visual_factory_exists() -> void:
	var game = load("res://main.tscn").instantiate()
	check(game.has_method("create_robot_token"), "robot visual factory exists")
	if game.has_method("create_robot_token"):
		var token = game.create_robot_token({"shape":"X", "name":"BLADE"}, "player", true, 6, 8)
		check(token is Control, "robot token is a Control")
		check(token.custom_minimum_size.x > 0, "robot token has display size")
		check(token.custom_minimum_size.x <= 48, "robot fits inside grid width")
		check(token.custom_minimum_size.y <= 52, "robot fits inside grid height")
		eq(token.mouse_filter, Control.MOUSE_FILTER_IGNORE, "robot never blocks cell input")
		token.free()
	game.free()


func test_hd_visual_factories_exist() -> void:
	var game = load("res://main.tscn").instantiate()
	check(game.has_method("create_hd_panel"), "HD panel factory exists")
	check(game.has_method("create_section_header"), "section header factory exists")
	check(game.has_method("create_backdrop"), "backdrop factory exists")
	if game.has_method("create_hd_panel"):
		var panel = game.create_hd_panel(Color("4ee8e8"), Vector2(240, 120))
		check(panel is PanelContainer, "factory returns panel")
		eq(panel.custom_minimum_size, Vector2(240, 120), "minimum retained")
		panel.free()
	game.free()


func test_every_phase_builds_hd_layout() -> void:
	for target in ["MENU", "DRAFT", "PLACEMENT", "BATTLE", "REWARD", "WIN", "GAME OVER"]:
		var game = load("res://main.tscn").instantiate()
		check(game.has_method("render_phase_for_test"), "phase render adapter exists")
		if not game.has_method("render_phase_for_test"):
			game.free()
			return
		var phase_root: Control = game.render_phase_for_test(target)
		check(phase_root != null, "%s renders" % target)
		check(phase_root.get_meta("hd_layout", false), "%s marks HD layout" % target)
		game.free()


func test_layout_contract_supports_desktop_sizes() -> void:
	var game = load("res://main.tscn").instantiate()
	check(game.has_method("validate_layout_size"), "responsive contract exists")
	if not game.has_method("validate_layout_size"):
		game.free()
		return
	for size in [Vector2i(960,540), Vector2i(1280,720), Vector2i(1366,768), Vector2i(1920,1080)]:
		var result: Dictionary = game.validate_layout_size(size)
		check(result.ok, "%s supported" % size)
		check(result.minimum_button_height >= 44.0, "buttons remain usable")
		check(not result.content_overflow, "main content remains inside viewport")
	game.free()


func test_campus_map_uses_four_visual_buildings() -> void:
	var game = load("res://main.tscn").instantiate()
	check(game.has_method("create_campus_building"), "campus building factory exists")
	if not game.has_method("create_campus_building"):
		game.free()
		return
	var expectations := {"north":"HUKUM", "south":"FTI", "west":"FISIP", "east":"STUDI ISLAM"}
	for direction in expectations:
		var building: Control = game.create_campus_building(expectations[direction], direction)
		check(building.get_meta("campus_building", false), "%s is visual building" % direction)
		eq(building.get_meta("direction"), direction, "%s direction retained" % direction)
		check(building.custom_minimum_size.x > 0 and building.custom_minimum_size.y > 0, "%s has visual mass" % direction)
		building.free()
	game.free()
