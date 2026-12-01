extends "res://tests/test_base.gd"

func test_defaults_and_starter_collection_are_deterministic() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	eq(state.hp, 100, "starting HP")
	eq(state.coins, 8, "starting coins")
	eq(state.mission, 1, "starting mission")
	eq(state.collection, [
		{"uid": "starter-drone", "card_id": "drone", "level": 1, "stars": 1},
		{"uid": "starter-bot", "card_id": "bot", "level": 1, "stars": 1},
		{"uid": "starter-sniper", "card_id": "sniper", "level": 1, "stars": 1},
	], "stable distinct starter cards")
	eq(state.deck, [], "deck stays empty until five cards are selected")
	eq(state.deck_slots, 5, "five deck slots")


func test_fresh_run_state_round_trips_with_empty_deck() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	var restored = load("res://scripts/card_run_state.gd").new()
	check(restored.from_dictionary(state.to_dictionary()), "clean initial deck state restores")
	eq(restored.to_dictionary(), state.to_dictionary(), "fresh state round trips")


func test_partial_deck_round_trips_in_deck_lifecycle_but_active_requires_full_deck() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	state.add_card("blade")
	var available := ["starter-drone", "starter-bot", "starter-sniper", "card-4"]
	for size in range(1, 5):
		var partial: Dictionary = state.to_dictionary()
		partial.deck = available.slice(0, size)
		var restored = load("res://scripts/card_run_state.gd").new()
		check(restored.from_dictionary(partial), "deck size %d restores from shop checkpoint" % size)
		eq(restored.to_dictionary(), partial, "partial deck %d round trips" % size)
		partial.lifecycle = "active"
		var before: Dictionary = state.to_dictionary()
		check(not state.from_dictionary(partial), "active mission rejects incomplete deck %d" % size)
		eq(state.to_dictionary(), before, "active rejection is atomic")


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
	eq(state.add_card("blade"), {"uid": "card-4", "card_id": "blade", "level": 1, "stars": 1}, "first allocated card")
	eq(state.add_card("guard", 2), {"uid": "card-5", "card_id": "guard", "level": 2, "stars": 1}, "UID increments deterministically")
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
		# PRD 4.6E: nama misi 2 diganti karena mekanik Momentum tidak pernah ada.
		["Tempo Forum", "FISIP", "Speed and initiative combos"],
		["Fortress Seminar", "Studi Islam", "High HP and defense"],
		["Technique Lab", "FTI", "Technique and strong skills"],
		["Campus Championship", "Lapangan Utama", "Balanced boss deck"],
	]
	for number in range(1, 6):
		var data: Dictionary = load("res://scripts/mission_data.gd").get_mission(number)
		eq([data.name, data.location, data.theme], expected[number - 1], "mission metadata %d" % number)
		eq(data.enemy_deck.size(), 5, "mission %d has five enemies" % number)
		for entry in data.enemy_deck:
			check(not load("res://scripts/card_data.gd").get_card(str(entry.card_id)).is_empty(), "card ID exists in catalog")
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
		# Heal hanya sah bila markas belum penuh; kontrak baru menolak heal di 100 HP
		# supaya hadiah tidak hangus tanpa efek.
		if choice == &"heal":
			state.hp = 60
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


func test_restore_rejects_unsafe_next_uid() -> void:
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


func test_stars_default_to_one_and_validate_range() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	for item in state.collection:
		eq(state.get_stars(item.uid), 1, "starter %s starts at one star" % item.uid)
	var added: Dictionary = state.add_card("blade")
	eq(state.get_stars(added.uid), 1, "new card starts at one star")
	check(state.set_stars(added.uid, 2), "two stars accepted")
	eq(state.get_stars(added.uid), 2, "stars stored on owned card")
	for invalid in [0, 4, 1.5]:
		check(not state.set_stars(added.uid, invalid), "invalid stars %s rejected" % invalid)
	check(not state.set_stars("missing", 2), "unknown UID rejected")


func test_restore_defaults_absent_stars_and_validates_present_stars() -> void:
	var state = _ready_state()
	check(state.set_stars("card-4", 2), "deck card upgraded to two stars")
	var saved: Dictionary = state.to_dictionary()
	eq(saved.collection[3].stars, "2", "stars persist as JSON-safe string")
	var legacy := saved.duplicate(true)
	for item in legacy.collection:
		item.erase("stars")
	var restored = load("res://scripts/card_run_state.gd").new()
	check(restored.from_dictionary(legacy), "legacy save without stars restores")
	eq(restored.get_stars("card-4"), 1, "absent stars defaults to one")
	var round_trip = load("res://scripts/card_run_state.gd").new()
	check(round_trip.from_dictionary(saved), "stars save restores")
	eq(round_trip.get_stars("card-4"), 2, "stars survive restore")
	eq(round_trip.to_dictionary(), saved, "stars round trip")
	for bad in [0, 4, 1.5, "abc"]:
		var invalid := saved.duplicate(true)
		invalid.collection[3].stars = bad
		var target = load("res://scripts/card_run_state.gd").new()
		var before: Dictionary = target.to_dictionary()
		check(not target.from_dictionary(invalid), "invalid stars %s rejected" % bad)
		eq(target.to_dictionary(), before, "stars rejection is atomic")


func test_purchase_deducts_catalog_cost_and_adds_card() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	var result: Dictionary = state.purchase_card("blade")
	check(result.ok, "affordable catalog card purchases")
	eq(state.coins, 5, "purchase deducts card cost")
	eq([result.item.uid, result.item.card_id, result.item.level, result.item.stars], ["card-4", "blade", 1, 1], "purchase returns new item")
	eq(result.merges, [], "single purchase does not merge")
	var size_before: int = state.collection.size()
	state.coins = 2
	check(not state.purchase_card("blade").ok, "unaffordable purchase rejected")
	check(not state.purchase_card("missing").ok, "unknown catalog ID rejected")
	eq(state.collection.size(), size_before, "rejected purchases do not add cards")
	eq(state.coins, 2, "rejected purchases do not spend coins")


func test_purchase_auto_merges_three_cards_and_preserves_deck_uid() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	state.add_card("blade")
	state.add_card("blade")
	state.set_deck(["card-4", "starter-drone", "starter-bot", "starter-sniper", "card-5"])
	state.coins = 20
	var result: Dictionary = state.purchase_card("blade")
	check(result.ok, "third copy purchases")
	eq(result.item.uid, "card-4", "deck member survives merge")
	eq(result.item.stars, 2, "three one-star copies make two-star copy")
	eq(result.merges, [{"card_id": "blade", "stars": 2, "uid": "card-4"}], "merge reports upgraded survivor")
	eq(state.deck, ["card-4", "starter-drone", "starter-bot", "starter-sniper"], "consumed deck copy removed")
	eq(state.collection.filter(func(item): return item.card_id == "blade").size(), 1, "consumed copies removed")


func test_purchase_merges_recursively_and_sell_refunds_by_stars() -> void:
	var state = load("res://scripts/card_run_state.gd").new()
	for count in 4:
		state.add_card("drone")
	check(state.set_stars("card-5", 2), "first two-star drone")
	check(state.set_stars("card-6", 2), "second two-star drone")
	state.coins = 10
	var result: Dictionary = state.purchase_card("drone")
	check(result.ok, "matching drone purchases")
	eq(result.merges.size(), 2, "merge cascades from one to two to three stars")
	eq([result.merges[0].stars, result.merges[1].stars], [2, 3], "merge chain stars escalate")
	eq(result.item.stars, 3, "three two-star copies make three-star copy")
	eq(state.collection.filter(func(item): return item.card_id == "drone").size(), 2, "recursive merge leaves upgraded three-star and leftover one-star")
	var coins_before: int = state.coins
	check(state.sell_card(result.item.uid), "deck lifecycle sells owned card")
	eq(state.coins, coins_before + 4, "three-star sale refunds four times base cost (PRD 4.6C)")
	check(not state.sell_card(result.item.uid), "sold UID cannot sell twice")
	check(state.deck.is_empty(), "sold card never lingers in deck")


func test_set_slot_assigns_and_swaps_deck_positions_with_rows() -> void:
	var state = _ready_state()
	eq([state.lineup()[0].row, state.lineup()[1].row, state.lineup()[4].row], ["front", "front", "back"], "deck order maps two front and three back")
	check(state.set_slot("starter-drone", 4), "deck member moves to back slot")
	eq(state.deck, ["card-5", "starter-bot", "starter-sniper", "card-4", "starter-drone"], "move swaps positions")
	eq(state.lineup()[4].row, "back", "moved card reports back row")
	check(state.set_slot("card-4", 0), "occupied slot assignment swaps occupant")
	eq(state.deck, ["card-4", "starter-bot", "starter-sniper", "card-5", "starter-drone"], "replaced card takes vacated slot")
	check(not state.set_slot("card-4", 5), "slot above range rejected")
	check(not state.set_slot("missing", 0), "unowned UID rejected")
	check(not state.set_slot("card-4", -1), "negative slot rejected")
	var partial = _state_with_five_cards()
	check(partial.set_slot("card-4", 0), "first assignment fills slot zero")
	check(partial.set_slot("card-5", 1), "next assignment appends")
	eq(partial.deck, ["card-4", "card-5"], "partial lineup keeps compact order")
	check(not partial.set_slot("starter-drone", 4), "partial lineup rejects gaps")

	var full = _ready_state()
	full.add_card("bomber")
	check(full.set_slot("card-6", 2), "full lineup replaces occupant at assigned slot")
	eq(full.deck, ["starter-drone", "starter-bot", "card-6", "card-4", "card-5"], "replaced occupant leaves lineup")
	eq(full.lineup()[2].row, "back", "replacement inherits slot row")


func test_purchase_and_sell_require_deck_lifecycle() -> void:
	var state = _ready_state()
	state.start_mission()
	check(not state.purchase_card("drone").ok, "active mission blocks purchase")
	check(not state.sell_card("card-4"), "active mission blocks sell")
	eq(state.deck.size(), 5, "active mission keeps deck intact")


func test_sell_refunds_single_star_base_cost_and_clears_lineup() -> void:
	var state = _ready_state()
	var coins_before: int = state.coins
	check(state.sell_card("card-4"), "sell owned deck card")
	eq(state.coins, coins_before + 3, "one-star sale refunds base cost")
	eq(state.deck, ["starter-drone", "starter-bot", "starter-sniper", "card-5"], "sold card removed from lineup")
	check(not state.sell_card("missing"), "unowned card cannot sell")


func test_team_battle_resolves_active_mission_once_and_draw_is_loss() -> void:
	var state = _ready_state()
	eq(state.resolve_team_battle(&"player"), &"", "inactive team battle rejected")
	check(state.start_mission(), "mission starts")
	eq(state.resolve_team_battle(&"draw"), &"retry", "team draw resolves as loss")
	eq([state.hp, state.coins, state.lifecycle, state.enemy_score], [85, 11, &"retry", 3], "team draw uses existing loss path")
	var restored = load("res://scripts/card_run_state.gd").new()
	check(restored.from_dictionary(state.to_dictionary()), "team loss state restores")
	eq(restored.to_dictionary(), state.to_dictionary(), "team loss round trips")
	var after: Dictionary = state.to_dictionary()
	eq(state.resolve_team_battle(&"enemy"), &"", "resolved team battle rejects repeat")
	eq(state.to_dictionary(), after, "repeat team result does not mutate")
	state = _ready_state()
	state.start_mission()
	eq(state.resolve_team_battle(&"player"), &"reward", "team win resolves mission through reward")
	eq([state.player_score, state.coins, state.pending_reward], [3, 14, true], "team win records score and coins")
	check(state.apply_reward(&"coins"), "team win reward applies")


func test_all_instances_have_explicit_stars_including_starters() -> void:
	var state = _state_with_five_cards()
	for item in state.collection:
		eq(item.get("stars", 0), 1, "every instance has explicit one-star default")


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
