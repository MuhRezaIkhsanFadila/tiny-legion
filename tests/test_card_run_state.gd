extends "res://tests/test_base.gd"

func test_defaults_and_starter_collection_are_deterministic() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	eq(state.hp, 100, "starting HP")
	eq(state.coins, 8, "starting coins")
	eq(state.mission, 1, "starting mission")
	eq(state.collection, [
		{"uid": "starter-drone", "card_id": "drone", "level": 1},
		{"uid": "starter-bot", "card_id": "bot", "level": 1},
		{"uid": "starter-sniper", "card_id": "sniper", "level": 1},
	], "stable distinct starter cards")
	eq(state.deck, [], "deck stays empty until five cards are selected")
	eq(state.deck_slots, 5, "five deck slots")


func test_set_deck_requires_five_unique_owned_uids() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	state.collection.append_array([
		{"uid": "blade-1", "card_id": "blade", "level": 1},
		{"uid": "guard-1", "card_id": "guard", "level": 1},
	])
	check(not state.set_deck(["starter-drone"]), "reject fewer than five")
	check(not state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "blade-1", "guard-1", "extra"]), "reject more than five")
	check(not state.set_deck(["starter-drone", "starter-drone", "starter-sniper", "blade-1", "guard-1"]), "reject duplicate UIDs")
	check(not state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "blade-1", "missing"]), "reject unowned UID")
	check(state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "blade-1", "guard-1"]), "accept exactly five owned UIDs")


func test_card_can_only_be_used_once_per_mission() -> void:
	var state = _ready_state()
	check(state.start_mission(), "valid deck starts mission")
	check(state.record_duel("starter-drone", &"draw"), "unused card accepted")
	check(not state.record_duel("starter-drone", &"player"), "used card rejected")
	eq(state.used_uids, ["starter-drone"], "UID recorded once")


func test_all_five_missions_have_exact_enemy_decks() -> void:
	var expected := [
		["Orientation Circuit", "Hukum", "Tier 1 tutorial and basic counters"],
		["Momentum Forum", "FISIP", "Speed and initiative combos"],
		["Fortress Seminar", "Studi Islam", "High HP and defense"],
		["Technique Lab", "FTI", "Technique and strong skills"],
		["Campus Championship", "Lapangan Utama", "Balanced boss deck"],
	]
	for number in range(1, 6):
		var data: Dictionary = load("res://scripts/mission_data.gd").get_mission(number)
		eq([data.name, data.location, data.theme], expected[number - 1], "mission metadata %d" % number)
		eq(data.enemy_deck.size(), 5, "mission %d has five enemies" % number)
		for entry in data.enemy_deck:
			check(entry.card_id in ["drone", "bot", "sniper", "blade", "guard", "artillery", "titan", "bomber"], "existing card ID")
			check(entry.level >= 1 and entry.level <= 3, "valid card level")
	check(load("res://scripts/mission_data.gd").get_mission(0).is_empty(), "mission below range rejected")
	check(load("res://scripts/mission_data.gd").get_mission(6).is_empty(), "mission above range rejected")


func test_three_points_win_and_reward_advances_mission() -> void:
	var state = _ready_state()
	state.start_mission()
	state.record_duel("starter-drone", &"player")
	state.record_duel("starter-bot", &"player")
	var result: StringName = state.record_duel("starter-sniper", &"player")
	eq(result, &"reward", "three player points win mission")
	eq(state.player_score, 3, "player score")
	eq(state.coins, 14, "win grants six coins")
	eq(state.mission, 1, "mission advances after reward selection")
	check(state.pending_reward, "reward is pending")
	check(state.apply_reward(&"coins"), "coin reward accepted")
	eq(state.coins, 18, "coin choice adds four")
	eq(state.mission, 2, "reward advances mission")
	check(not state.apply_reward(&"coins"), "reward only applies once")


func test_loss_costs_hp_grants_coins_and_exposes_help_after_two_losses() -> void:
	var state = _ready_state()
	for attempt in 2:
		state.start_mission()
		state.record_duel("starter-drone", &"enemy")
		state.record_duel("starter-bot", &"enemy")
		var result: StringName = state.record_duel("starter-sniper", &"enemy")
		eq(result, &"retry", "loss returns retry")
	eq(state.hp, 70, "two losses deduct thirty HP")
	eq(state.coins, 14, "two losses grant six coins")
	eq(state.mission, 1, "loss does not advance mission")
	eq(state.consecutive_losses, 2, "loss streak")
	check(state.help_buff, "help buff exposed after two consecutive losses")


func test_terminal_outcomes_are_game_over_and_champion() -> void:
	var state = _ready_state()
	state.hp = 15
	state.start_mission()
	state.record_duel("starter-drone", &"enemy")
	state.record_duel("starter-bot", &"enemy")
	eq(state.record_duel("starter-sniper", &"enemy"), &"game_over", "zero HP ends run")

	state = _ready_state()
	state.mission = 5
	state.start_mission()
	state.record_duel("starter-drone", &"player")
	state.record_duel("starter-bot", &"player")
	eq(state.record_duel("starter-sniper", &"player"), &"champion", "mission five win is champion")
	eq(state.coins, 14, "champion win grants six coins")


func test_upgrade_and_heal_rewards_validate_before_mutation() -> void:
	var state = _ready_state()
	state.pending_reward = true
	check(not state.apply_reward(&"upgrade", "missing"), "invalid UID rejected")
	check(state.pending_reward, "invalid reward leaves choice pending")
	state.collection[0].level = 3
	check(not state.apply_reward(&"upgrade", "starter-drone"), "level three rejected")
	check(state.pending_reward, "max-level rejection leaves choice pending")
	check(state.apply_reward(&"upgrade", "starter-bot"), "eligible card upgraded")
	eq(state.collection[1].level, 2, "upgrade adds one level")

	state.pending_reward = true
	state.hp = 92
	check(state.apply_reward(&"heal"), "heal accepted")
	eq(state.hp, 100, "heal adds fifteen capped at one hundred")


func test_dictionary_round_trip_preserves_all_run_fields() -> void:
	var state = _ready_state()
	state.hp = 73
	state.coins = 27
	state.mission = 4
	state.rng_seed = 8675309
	state.player_score = 2
	state.enemy_score = 1
	state.used_uids.append_array(["starter-drone", "blade-1"])
	state.enemy_index = 3
	state.pending_reward = true
	state.consecutive_losses = 2
	state.help_buff = true
	var encoded := JSON.stringify(state.to_dictionary())
	var decoded = JSON.parse_string(encoded)
	var restored = load("res://scripts/card_run_state.gd").new()
	check(restored.from_dictionary(decoded), "JSON-safe dictionary restores")
	eq(restored.to_dictionary(), state.to_dictionary(), "all fields round trip")


func test_invalid_restore_is_rejected_without_partial_mutation() -> void:
	var state = _ready_state()
	var before: Dictionary = state.to_dictionary()
	var invalid := before.duplicate(true)
	invalid.hp = 1
	invalid.deck[4] = "missing-uid"
	check(not state.from_dictionary(invalid), "invalid deck reference rejected")
	eq(state.to_dictionary(), before, "failed restore is atomic")

	invalid = before.duplicate(true)
	invalid.collection[0].card_id = "unknown-card"
	check(not state.from_dictionary(invalid), "invalid catalog reference rejected")
	eq(state.to_dictionary(), before, "catalog failure is atomic")


func _ready_state():
	var state = load("res://scripts/card_run_state.gd").new()
	state.collection.append_array([
		{"uid": "blade-1", "card_id": "blade", "level": 1},
		{"uid": "guard-1", "card_id": "guard", "level": 1},
	])
	state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "blade-1", "guard-1"])
	return state
