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


func test_fresh_run_state_round_trips_with_empty_deck() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	var restored = load("res://scripts/card_run_state.gd").new()
	check(restored.from_dictionary(state.to_dictionary()), "clean initial deck state restores")
	eq(restored.to_dictionary(), state.to_dictionary(), "fresh state round trips")


func test_partial_deck_restore_is_rejected_atomically() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	state.add_card("blade")
	var before: Dictionary = state.to_dictionary()
	var available := ["starter-drone", "starter-bot", "starter-sniper", "card-4"]
	for size in range(1, 5):
		var invalid := before.duplicate(true)
		invalid.deck = available.slice(0, size)
		check(not state.from_dictionary(invalid), "deck size %d rejected" % size)
		eq(state.to_dictionary(), before, "partial deck rejection is atomic")


func test_set_deck_requires_five_unique_owned_uids() -> void:
	var state = _state_with_five_cards()
	check(not state.set_deck(["starter-drone"]), "reject fewer than five")
	check(not state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "card-4", "card-5", "extra"]), "reject more than five")
	check(not state.set_deck(["starter-drone", "starter-drone", "starter-sniper", "card-4", "card-5"]), "reject duplicate UIDs")
	check(not state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "card-4", "missing"]), "reject unowned UID")
	check(state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "card-4", "card-5"]), "accept exactly five owned UIDs")


func test_set_deck_only_changes_deck_during_deck_or_retry_lifecycle() -> void:
	var state = _ready_state()
	var replacement := ["card-5", "card-4", "starter-sniper", "starter-bot", "starter-drone"]
	state.start_mission()
	check(not state.set_deck(replacement), "active mission rejects deck changes")
	for uid in ["starter-drone", "starter-bot", "starter-sniper"]:
		state.record_duel(uid, &"player")
	check(not state.set_deck(replacement), "pending reward rejects deck changes")
	state.apply_reward(&"coins")
	check(state.set_deck(replacement), "deck lifecycle accepts deck changes")
	state.start_mission()
	for uid in replacement.slice(0, 3):
		state.record_duel(uid, &"enemy")
	check(state.set_deck(replacement), "retry lifecycle accepts deck changes")


func test_card_can_only_be_used_once_per_mission() -> void:
	var state = _ready_state()
	check(state.start_mission(), "valid deck starts mission")
	check(state.record_duel("starter-drone", &"draw"), "unused card accepted")
	check(not state.record_duel("starter-drone", &"player"), "used card rejected")
	eq(state.used_uids, ["starter-drone"], "UID recorded once")


func test_add_card_validates_catalog_and_level_with_stable_uids() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	eq(state.add_card("blade"), {"uid": "card-4", "card_id": "blade", "level": 1}, "first allocated card")
	eq(state.add_card("guard", 2), {"uid": "card-5", "card_id": "guard", "level": 2}, "UID increments deterministically")
	check(state.add_card("missing").is_empty(), "unknown card rejected")
	check(state.add_card("bot", 0).is_empty(), "level below range rejected")
	check(state.add_card("bot", 4).is_empty(), "level above range rejected")
	check(state.add_card("bot", 1.5).is_empty(), "fractional level rejected")
	eq(state.collection.size(), 5, "invalid additions do not mutate collection")


func test_mission_lifecycle_blocks_commands_and_repeat_awards() -> void:
	var state = _ready_state()
	check(not state.record_duel("starter-drone", &"player"), "duel rejected before mission starts")
	check(state.start_mission(), "mission starts once")
	check(not state.start_mission(), "active mission cannot restart")
	state.record_duel("starter-drone", &"player")
	state.record_duel("starter-bot", &"player")
	eq(state.record_duel("starter-sniper", &"player"), &"reward", "mission resolves")
	var awarded_coins: int = state.coins
	check(not state.start_mission(), "pending reward blocks mission start")
	check(not state.record_duel("card-4", &"player"), "pending reward blocks duel")
	eq(state.coins, awarded_coins, "resolved mission cannot award coins again")
	state.apply_reward(&"coins")
	check(not state.record_duel("card-4", &"player"), "deck phase blocks duel")


func test_terminal_lifecycle_blocks_start_and_duels() -> void:
	var game_over = _ready_state()
	game_over.hp = 15
	game_over.start_mission()
	for uid in ["starter-drone", "starter-bot"]:
		game_over.record_duel(uid, &"enemy")
	eq(game_over.record_duel("starter-sniper", &"enemy"), &"game_over", "game over reached")
	check(not game_over.start_mission(), "game over cannot restart")
	check(not game_over.record_duel("card-4", &"enemy"), "game over cannot duel")

	var champion = _ready_state()
	champion.mission = 5
	champion.start_mission()
	for uid in ["starter-drone", "starter-bot"]:
		champion.record_duel(uid, &"player")
	eq(champion.record_duel("starter-sniper", &"player"), &"champion", "champion reached")
	check(not champion.start_mission(), "champion cannot restart")
	check(not champion.record_duel("card-4", &"player"), "champion cannot duel")


func test_invalid_outcome_does_not_mutate() -> void:
	var state = _ready_state()
	state.start_mission()
	var before: Dictionary = state.to_dictionary()
	check(not state.record_duel("starter-drone", &"invalid"), "unknown outcome rejected")
	eq(state.to_dictionary(), before, "invalid outcome has no side effects")


func test_five_draws_resolve_as_normal_loss_and_round_trip() -> void:
	var state = _ready_state()
	state.start_mission()
	var result: Variant = true
	for uid in state.deck:
		result = state.record_duel(uid, &"draw")
	eq(result, &"retry", "equal exhausted score resolves as loss")
	eq(state.hp, 85, "exhausted draw loss deducts HP")
	eq(state.coins, 11, "exhausted draw loss grants assistance coins")
	eq(state.consecutive_losses, 1, "exhausted draw increments losses")
	var restored = load("res://scripts/card_run_state.gd").new()
	check(restored.from_dictionary(state.to_dictionary()), "exhausted mission state restores")
	eq(restored.to_dictionary(), state.to_dictionary(), "exhausted mission round trips")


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


func test_mission_five_exhausted_two_one_win_round_trips_as_champion() -> void:
	var state = _ready_state()
	state.mission = 5
	state.start_mission()
	var outcomes := [&"player", &"enemy", &"player", &"draw", &"draw"]
	var result: Variant = true
	for index in state.deck.size():
		result = state.record_duel(state.deck[index], outcomes[index])
	eq(result, &"champion", "exhausted higher score wins mission five")
	eq([state.player_score, state.enemy_score, state.enemy_index], [2, 1, 5], "terminal score retained")
	var restored = load("res://scripts/card_run_state.gd").new()
	check(restored.from_dictionary(state.to_dictionary()), "exhausted champion restores")
	eq(restored.to_dictionary(), state.to_dictionary(), "exhausted champion round trips")


func test_upgrade_and_heal_rewards_validate_before_mutation() -> void:
	var state = _ready_state()
	_win_mission(state)
	check(not state.apply_reward(&"upgrade", "missing"), "invalid UID rejected")
	check(state.pending_reward, "invalid reward leaves choice pending")
	state.collection[0].level = 3
	check(not state.apply_reward(&"upgrade", "starter-drone"), "level three rejected")
	check(state.pending_reward, "max-level rejection leaves choice pending")
	check(state.apply_reward(&"upgrade", "starter-bot"), "eligible card upgraded")
	eq(state.collection[1].level, 2, "upgrade adds one level")

	state = _ready_state()
	_win_mission(state)
	state.hp = 92
	check(state.apply_reward(&"heal"), "heal accepted")
	eq(state.hp, 100, "heal adds fifteen capped at one hundred")


func test_each_reward_clears_transients_and_round_trips() -> void:
	for choice in [&"upgrade", &"coins", &"heal"]:
		var state = _ready_state()
		_win_mission(state)
		var uid := "starter-bot" if choice == &"upgrade" else ""
		check(state.apply_reward(choice, uid), "%s reward applies" % choice)
		eq([state.player_score, state.enemy_score, state.enemy_index], [0, 0, 0], "%s clears scores and index" % choice)
		eq(state.used_uids, [], "%s clears used cards" % choice)
		var restored = load("res://scripts/card_run_state.gd").new()
		check(restored.from_dictionary(state.to_dictionary()), "%s resulting deck state restores" % choice)
		eq(restored.to_dictionary(), state.to_dictionary(), "%s resulting state round trips" % choice)


func test_dictionary_round_trip_preserves_all_run_fields() -> void:
	var state = _ready_state()
	state.hp = 73
	state.coins = 27
	state.mission = 4
	state.rng_seed = 8675309
	state.start_mission()
	state.record_duel("starter-drone", &"player")
	state.record_duel("card-4", &"enemy")
	state.record_duel("starter-bot", &"draw")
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


func test_restore_rejects_floats_and_cross_field_inconsistencies_atomically() -> void:
	var state = _ready_state()
	state.start_mission()
	state.record_duel("starter-drone", &"player")
	var before: Dictionary = state.to_dictionary()
	var mutations := [
		{"field": "hp", "value": 99.0},
		{"field": "enemy_index", "value": 1.5},
		{"field": "enemy_index", "value": 0},
		{"field": "player_score", "value": 2},
		{"field": "enemy_score", "value": -1},
	]
	for mutation in mutations:
		var invalid := before.duplicate(true)
		invalid[mutation.field] = mutation.value
		check(not state.from_dictionary(invalid), "reject invalid %s" % mutation.field)
		eq(state.to_dictionary(), before, "rejection remains atomic")

	var invalid := before.duplicate(true)
	invalid.player_score = 3
	invalid.enemy_score = 3
	invalid.enemy_index = 5
	invalid.used_uids = invalid.deck.duplicate()
	check(not state.from_dictionary(invalid), "both sides cannot have three points")

	invalid = before.duplicate(true)
	invalid.pending_reward = true
	invalid.lifecycle = "reward"
	check(not state.from_dictionary(invalid), "pending reward requires resolved player win")

	invalid = before.duplicate(true)
	invalid.lifecycle = "game_over"
	check(not state.from_dictionary(invalid), "terminal lifecycle must match HP and score")


func test_restore_rejects_unsafe_next_uid_and_help_buff_mismatch() -> void:
	var state = _ready_state()
	var before: Dictionary = state.to_dictionary()
	for unsafe_uid in ["5", "4"]:
		var invalid := before.duplicate(true)
		invalid.next_uid = unsafe_uid
		check(not state.from_dictionary(invalid), "next UID must exceed owned suffixes")
		eq(state.to_dictionary(), before, "unsafe next UID rejection is atomic")

	var invalid := before.duplicate(true)
	invalid.collection[4].uid = "card-05"
	invalid.deck[4] = "card-05"
	check(not state.from_dictionary(invalid), "noncanonical generated UID rejected")

	invalid = before.duplicate(true)
	invalid.collection[4].uid = "card-4"
	check(not state.from_dictionary(invalid), "UID collision rejected")

	invalid = before.duplicate(true)
	invalid.consecutive_losses = "2"
	invalid.help_buff = false
	check(not state.from_dictionary(invalid), "missing help buff rejected")

	invalid = before.duplicate(true)
	invalid.help_buff = true
	check(not state.from_dictionary(invalid), "early help buff rejected")


func test_deck_restore_rejects_stale_transients_atomically() -> void:
	var state = _ready_state()
	var before: Dictionary = state.to_dictionary()
	var mutations := [
		{"field": "player_score", "value": "1"},
		{"field": "enemy_score", "value": "1"},
		{"field": "enemy_index", "value": "1", "used": ["starter-drone"]},
	]
	for mutation in mutations:
		var invalid := before.duplicate(true)
		invalid[mutation.field] = mutation.value
		if mutation.has("used"):
			invalid.used_uids = mutation.used
		check(not state.from_dictionary(invalid), "deck rejects stale %s" % mutation.field)
		eq(state.to_dictionary(), before, "stale deck rejection is atomic")


func test_restore_enforces_exact_starter_identities() -> void:
	var state = _ready_state()
	var before: Dictionary = state.to_dictionary()
	var malformed := before.duplicate(true)
	malformed.collection[0].card_id = "bot"
	check(not state.from_dictionary(malformed), "starter UID cannot map to another card")

	malformed = before.duplicate(true)
	malformed.collection.remove_at(0)
	malformed.deck[0] = "card-4"
	check(not state.from_dictionary(malformed), "missing starter identity rejected")

	malformed = before.duplicate(true)
	malformed.collection[3].uid = "starter-drone"
	check(not state.from_dictionary(malformed), "duplicate starter UID rejected")
	eq(state.to_dictionary(), before, "malformed starter restores are atomic")


func _state_with_five_cards():
	var state = load("res://scripts/card_run_state.gd").new()
	state.add_card("blade")
	state.add_card("guard")
	return state


func _ready_state():
	var state = _state_with_five_cards()
	state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "card-4", "card-5"])
	return state


func _win_mission(state) -> void:
	state.start_mission()
	state.record_duel("starter-drone", &"player")
	state.record_duel("starter-bot", &"player")
	state.record_duel("starter-sniper", &"player")
