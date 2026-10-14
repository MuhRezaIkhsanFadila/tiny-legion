extends "res://tests/test_base.gd"

# Simulasi battle penuh tanpa UI. Tujuannya menemukan titik di mana giliran
# pemain berhenti atau tidak bisa dimainkan.


func _game():
	return load("res://main.tscn").instantiate()


func test_placement_then_battle_reaches_player_turn() -> void:
	var game = _game()
	game.start_new_game()
	check(not game.roster.is_empty() or game.shop.size() > 0, "shop populated")
	# Beli beberapa unit sampai roster punya minimal satu.
	var guard := 0
	while game.roster.size() < 2 and guard < 12:
		game.coins = 20
		if game.shop.is_empty():
			game._roll_shop()
		game._buy_shop_slot(0)
		guard += 1
	check(game.roster.size() >= 1, "at least one unit bought")
	game._open_placement()
	game._auto_place()
	check(game.placement.size() >= 1, "placement filled")
	game.start_battle()
	eq(game.phase, "BATTLE", "battle phase entered")
	check(game.active_unit != null, "an active unit exists")
	check(game.battle_units.size() >= 2, "both sides exist")
	var player_units: Array = game.battle_units.filter(func(u): return u.owner == "player")
	check(player_units.size() >= 1, "player units present")
	game.free()


func test_player_can_act_or_reach_turn() -> void:
	var game = _game()
	game.start_new_game()
	var guard := 0
	while game.roster.size() < 1 and guard < 12:
		game.coins = 20
		if game.shop.is_empty():
			game._roll_shop()
		game._buy_shop_slot(0)
		guard += 1
	game._open_placement()
	game._auto_place()
	game.start_battle()
	# Maju sampai giliran pemain atau battle selesai.
	var steps := 0
	while steps < 40 and game.phase == "BATTLE":
		if game.active_unit != null and game.active_unit.owner == "player":
			break
		game.end_player_turn() if game.active_unit != null and game.active_unit.owner == "player" else game._begin_activation()
		steps += 1
	if game.phase == "BATTLE" and game.active_unit != null and game.active_unit.owner == "player":
		var moves: Array = game._legal_moves(game.active_unit)
		check(moves.size() > 0 or game._legal_targets(game.active_unit).size() > 0, "player has at least one legal action")
		game.end_player_turn()
	check(true, "turn loop terminated without error")
	game.free()


func test_full_battle_terminates() -> void:
	var game = _game()
	game.start_new_game()
	game.coins = 20
	for i in range(4):
		if game.shop.is_empty():
			game._roll_shop()
		game._buy_shop_slot(0)
	game._open_placement()
	game._auto_place()
	game.start_battle()
	var guard := 0
	while game.phase == "BATTLE" and guard < 400:
		if game.active_unit != null and game.active_unit.owner == "player":
			var targets: Array = game._legal_targets(game.active_unit)
			if not targets.is_empty() and game.can_use_skill(game.active_unit):
				game.player_use_skill()
			elif not targets.is_empty():
				game._attack(game.active_unit, targets[0])
				game.active_unit.attacked = true
				game._check_battle_end()
			else:
				var moves: Array = game._legal_moves(game.active_unit)
				if not moves.is_empty():
					game.active_unit.pos = moves[0]
					game.active_unit.moved = true
			if game.phase == "BATTLE":
				game.end_player_turn()
		else:
			game._begin_activation()
		guard += 1
	check(game.phase != "BATTLE", "battle resolved within guard limit")
	check(guard < 400, "battle did not loop forever")
	game.free()


func test_placement_rejects_enemy_side() -> void:
	var game = _game()
	game.roster = [{"uid":1, "card":game.CARDS[0], "level":1}]
	game.selected_roster_id = 1
	game._placement_cell_clicked(Vector2i(4, 0))
	check(not game.placement.has(1), "enemy-side placement rejected")
	eq(game.message, "Unit hanya boleh ditempatkan di empat kolom kiri.", "clear feedback")
	game.free()


func test_wave_ten_loss_retries_wave_ten() -> void:
	var game = _game()
	game.wave = 10
	game.player_hp = 20
	game._continue_after_reward(false)
	eq(game.wave, 10, "final wave loss retries wave 10")
	game.free()


func test_round_limit_finishes_as_draw() -> void:
	var game = _game()
	game.phase = "BATTLE"
	game.round_number = 51
	game.battle_units = [
		game._make_battle_unit(game.CARDS[4], "player", 1, Vector2i(0, 0), 1),
		game._make_battle_unit(game.CARDS[6], "enemy", 1, Vector2i(7, 3), 1000),
	]
	game._build_turn_order()
	game._begin_activation()
	check(game.phase == "REWARD", "round limit ends battle")
	eq(game.last_battle_outcome, "draw", "round limit records draw")
	game.free()
