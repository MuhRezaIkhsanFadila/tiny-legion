extends "res://tests/test_base.gd"

const EXPECTED_SKILLS := {
	"drone": "overclock", "bot": "bulwark", "sniper": "marksman", "blade": "cleave",
	"guard": "fortress", "artillery": "barrage", "titan": "unbreakable", "bomber": "demolition",
}


func test_catalog_uses_duel_types_and_skills() -> void:
	for card in CardData.CARDS:
		check(card.has("type"), "%s has explicit type" % card.id)
		eq(card.skill, EXPECTED_SKILLS[card.id], "%s uses duel skill" % card.id)


func test_card_view_exposes_complete_visual_contract() -> void:
	var view = load("res://scripts/card_duel_view.gd").new()
	var instance := {"uid": "test-card", "card_id": "guard", "level": 2, "used": true}
	view.configure(instance, CardData.get_card("guard"), &"player", &"advantageous")
	eq(view.get_meta("uid"), "test-card", "view retains UID")
	eq(view.get_meta("skill"), "fortress", "view exposes skill")
	eq(view.get_meta("prediction"), &"advantageous", "view exposes prediction")
	check(view.find_child("HeroArt", true, false) != null, "view reuses HeroArt")
	check(view.find_child("UsedOverlay", true, false) != null, "used overlay exists")
	view.free()


func test_deterministic_win_applies_reward_and_opens_next_mission_shop() -> void:
	var game = _game_with_fixture(["titan", "titan", "titan", "titan", "titan"], 3, 1103)
	_drive_mission(game, game.run_state.deck)
	eq(game.run_state.player_score, 3, "engine fixture wins three rounds")
	eq(game.run_state.used_uids.size(), 3, "winning cards marked used")
	eq(game.used_enemy_uids.size(), 3, "defeated enemy cards marked used")
	eq(game.phase, &"reward", "win opens reward")
	var reward = game.screen.find_child("RewardCoins", true, false)
	var reward_button = reward.find_children("*", "Button", true, false)[0]
	reward_button.pressed.emit()
	eq(game.run_state.mission, 2, "reward advances mission")
	eq(game.phase, &"shop", "next mission returns to shop")
	game.free()


func test_deterministic_loss_deducts_hp_and_retries_same_mission() -> void:
	var game = _game_with_fixture(["sniper", "drone", "bot", "sniper", "drone"], 1, 2207)
	var hp_before: int = game.run_state.hp
	_drive_mission(game, game.run_state.deck)
	eq(game.run_state.enemy_score, 3, "engine fixture loses three rounds")
	eq(game.run_state.used_uids.size(), 4, "all resolved losing-fixture cards marked used")
	eq(game.used_enemy_uids.size(), 4, "all resolved enemy cards marked used")
	eq(game.run_state.hp, hp_before - 15, "loss deducts HP")
	eq(game.run_state.mission, 1, "loss keeps mission")
	eq(game.phase, &"retry", "loss opens retry result")
	var retry = game.screen.find_children("*", "Button", true, false)[0]
	retry.pressed.emit()
	eq(game.phase, &"shop", "retry returns to shop")
	game.free()


func test_duplicate_resolution_is_rejected() -> void:
	var game = load("res://main.tscn").instantiate()
	game.start_new_game()
	game.add_test_cards_and_fill_deck()
	game.start_mission()
	game.show_duel()
	game.choose_card(game.run_state.deck[0])
	check(not game.resolve_duel().is_empty(), "first resolution succeeds")
	check(game.resolve_duel().is_empty(), "duplicate resolution is ignored")
	game.free()


func test_reward_cards_require_specific_upgrade_selection() -> void:
	var game = _game_at_reward()
	var choices: Array[Node] = game.screen.find_children("Reward*", "PanelContainer", true, false)
	eq(choices.size(), 3, "reward uses three visual cards")
	game.open_upgrade_selection()
	eq(game.phase, &"reward_upgrade", "upgrade opens card selection")
	var eligible: Array = game.eligible_upgrade_uids()
	check(eligible.size() > 1, "multiple eligible cards are offered")
	var chosen_uid: String = eligible[1]
	var before: int = game.card_level(chosen_uid)
	check(game.choose_upgrade_reward(chosen_uid), "chosen card receives upgrade")
	eq(game.card_level(chosen_uid), before + 1, "specific selected card upgraded")
	game.free()


func test_selection_updates_visual_state_and_prediction_on_demand() -> void:
	var game = _game_at_duel()
	var uid: String = game.run_state.deck[0]
	var view = game.card_view_for_uid(uid)
	check(view.find_child("Prediction", true, false) == null, "prediction hidden before hover or selection")
	view.hovered.emit(uid, true)
	check(game.card_view_for_uid(uid).find_child("Prediction", true, false) != null, "hover reveals prediction")
	game.card_view_for_uid(uid).chosen.emit(uid)
	var selected = game.card_view_for_uid(uid)
	check(selected.get_meta("selected", false), "selection rerenders selected state")
	eq(selected.get_theme_stylebox("panel").border_width_left, 3, "selected border is visible")
	game.free()


func test_confirm_button_resolves_only_once() -> void:
	var game = _game_at_duel()
	var uid: String = game.run_state.deck[0]
	game.card_view_for_uid(uid).chosen.emit(uid)
	var confirm: Button = game.screen.find_child("ConfirmDuel", true, false)
	confirm.pressed.emit()
	confirm.pressed.emit()
	eq(game.run_state.used_uids.size(), 1, "confirm records one duel")
	eq(game.used_enemy_uids.size(), 1, "confirm marks one enemy used")
	game.free()


func test_resolution_guard_blocks_direct_reentry_until_result_initialized() -> void:
	var game = _game_at_duel()
	game.choose_card(game.run_state.deck[0])
	var reentry_result: Array[Dictionary] = []
	game.resolution_transition_hook = func(): reentry_result.append(game.resolve_duel())
	game.resolve_duel()
	eq(reentry_result.size(), 1, "transition hook attempted direct reentry")
	check(reentry_result[0].is_empty(), "guard rejects reentry")
	eq(game.run_state.used_uids.size(), 1, "duel records once")
	check(not game.resolving, "guard clears after result initialization")
	eq(game.phase, &"result", "result screen initialized before guard clears")
	game.free()


func test_result_skip_gates_progression_until_reveal_complete() -> void:
	var game = _game_at_duel()
	game.instant_result_reveal = false
	game.choose_card(game.run_state.deck[0])
	game.resolve_duel()
	eq(game.result_reveal_index, 1, "result starts with first stage")
	var control: Button = game.screen.find_child("ResultAdvance", true, false)
	eq(control.text, "SKIP", "result starts with Skip control")
	check(game.screen.find_child("NextRound", true, false) == null, "next round hidden during reveal")
	check(game.screen.find_child("ClaimReward", true, false) == null, "reward hidden during reveal")
	check(game.screen.find_child("ContinueResult", true, false) == null, "continue hidden during reveal")
	control.pressed.emit()
	check(game.result_reveal_complete, "skip reveals every stage")
	check(game.screen.find_child("RoundScore", true, false) != null, "round score UI is visible")
	check(game.result_lines_text().contains("Base") and game.result_lines_text().contains("Level") and game.result_lines_text().contains("Type") and game.result_lines_text().contains("Variation") and game.result_lines_text().contains("FINAL"), "all calculation stages shown")
	check(game.screen.find_child("NextRound", true, false) != null, "progression appears after skip")
	game.free()


func test_timed_result_stages_are_ordered_and_stale_callback_is_ignored() -> void:
	var game = _game_at_duel()
	game.instant_result_reveal = false
	game.choose_card(game.run_state.deck[0])
	game.resolve_duel()
	var expected := ["Base", "Level", "Type", "Overclock", "Variation", "FINAL"]
	for stage in range(1, 7):
		eq(game.result_reveal_index, stage, "stage %d active" % stage)
		check(game.result_lines_text().contains(expected[stage - 1]), "stage %d reveals %s" % [stage, expected[stage - 1]])
		if stage < 6:
			check(game.screen.find_child("NextRound", true, false) == null, "progression gated at stage %d" % stage)
			game.advance_result_stage(game.result_reveal_generation)
	check(game.result_reveal_complete, "final stage completes reveal")
	check(game.screen.find_child("NextRound", true, false) != null, "control appears after final stage")
	var stale_generation: int = game.result_reveal_generation
	game.show_shop()
	game.advance_result_stage(stale_generation)
	eq(game.phase, &"shop", "stale result callback cannot change phase")
	game.free()


func test_prediction_has_separate_icon_and_text_contract() -> void:
	var game = _game_at_duel()
	var uid: String = game.run_state.deck[0]
	game.card_view_for_uid(uid).hovered.emit(uid, true)
	var view = game.card_view_for_uid(uid)
	var icon: Label = view.find_child("PredictionIcon", true, false)
	var text: Label = view.find_child("PredictionText", true, false)
	check(icon != null and icon.text in ["↑", "—", "!"], "prediction has semantic icon")
	check(text != null and text.text in ["UNGGUL", "SEIMBANG", "BERISIKO"], "prediction has explicit text")
	game.free()


func test_briefing_shows_deck_style_and_reward_options() -> void:
	var game = _game_at_briefing()
	eq(game.screen.find_children("BriefingCard*", "PanelContainer", true, false).size(), 5, "briefing displays five-card deck")
	var copy: String = game.visible_text()
	check(copy.contains("OPPONENT STYLE") and copy.contains("Orientation Circuit"), "opponent style is explicit")
	check(copy.contains("UPGRADE") and copy.contains("+4 COINS") and copy.contains("+15 HP"), "briefing reward copy matches choices")
	game.free()


func test_loss_deducts_hp_and_eventually_reaches_game_over() -> void:
	var game = _game_at_duel()
	var initial_hp: int = game.run_state.hp
	for loss in range(7):
		game.complete_current_mission_for_test(&"enemy")
		if game.run_state.lifecycle == &"game_over":
			break
		game.retry_mission()
		game.start_mission()
		game.show_duel()
	eq(game.run_state.hp, 0, "repeated losses reduce HP to zero")
	eq(game.run_state.lifecycle, &"game_over", "zero HP reaches game over")
	check(initial_hp > game.run_state.hp, "loss deducts HP")
	game.free()


func test_mission_five_victory_reaches_champion() -> void:
	var game = _game_at_duel()
	for mission in range(1, 6):
		game.complete_current_mission_for_test(&"player")
		if mission < 5:
			game.show_reward()
			game.apply_reward(&"coins")
			game.start_mission()
			game.show_duel()
	eq(game.run_state.lifecycle, &"champion", "fifth mission victory is champion")
	game.show_run_end(&"champion")
	eq(game.phase, &"champion", "champion screen shown")
	game.free()


func _new_game() -> Node:
	var game = load("res://main.tscn").instantiate()
	game.test_seed = 424242
	game.start_new_game()
	while game.run_state.collection.size() < 5:
		game.buy_offer(0)
	for item in game.run_state.collection:
		game.toggle_deck(item.uid)
	return game


func _game_at_briefing() -> Node:
	var game := _new_game()
	game.start_mission()
	return game


func _game_at_duel() -> Node:
	var game := _game_at_briefing()
	game.show_duel()
	return game


func _game_at_reward() -> Node:
	var game := _game_at_duel()
	game.complete_current_mission_for_test(&"player")
	game.show_reward()
	return game


func _game_with_fixture(card_ids: Array, level: int, seed: int) -> Node:
	var game = load("res://main.tscn").instantiate()
	game.test_seed = seed
	game.start_new_game()
	var uids: Array = []
	for card_id in card_ids:
		var item: Dictionary = game.run_state.add_card(card_id, level)
		uids.append(item.uid)
	check(game.run_state.set_deck(uids), "valid fixture deck accepted")
	check(game.start_mission(), "fixture mission starts")
	game.show_duel()
	return game


func _drive_mission(game: Node, card_order: Array) -> void:
	var index := 0
	while game.run_state.lifecycle == &"active":
		check(game.choose_card(card_order[index]), "round %d chooses unused fixture card" % (index + 1))
		var result: Dictionary = game.resolve_duel()
		check(not result.is_empty(), "round %d resolves through duel engine" % (index + 1))
		var skip = game.screen.find_child("ResultAdvance", true, false)
		if skip:
			skip.pressed.emit()
		var progression = game.screen.find_child("NextRound", true, false)
		if progression == null:
			progression = game.screen.find_child("ClaimReward", true, false)
		if progression == null:
			progression = game.screen.find_child("ContinueResult", true, false)
		check(progression != null, "round %d exposes production progression" % (index + 1))
		progression.pressed.emit()
		index += 1
