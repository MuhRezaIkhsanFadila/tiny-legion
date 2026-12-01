extends "res://tests/test_base.gd"

const Saves = preload("res://scripts/save_manager.gd")

# Synchronous tests use controller seams; windowed QA exercises actual mouse input.
func game():
	var g = load("res://main.tscn").instantiate()
	g.save_path = "user://tests/team-%d.json" % Time.get_ticks_usec()
	g.test_seed = 1103
	g.test_shop_offer_ids.assign(["guard", "blade", "artillery", "drone", "bot"])
	g.start_new_game()
	g.run_state.coins = 40
	g.show_shop()
	return g

func full_game():
	var g = game()
	g.buy_offer(0)
	g.buy_offer(1)
	for item in g.run_state.collection:
		g._select_command_unit(item.uid)
	return g

func test_cta_requires_five_and_written_reason() -> void:
	var g = game()
	check(g.screen.find_child("StartMission", true, false).disabled, "incomplete lineup blocked")
	check(g.screen.find_child("LaunchReason", true, false) != null, "written launch reason")
	g.free()
	g = full_game()
	eq(g.run_state.deck.size(), 5, "five placed")
	check(not g.screen.find_child("StartMission", true, false).disabled, "five unlocks launch")
	g.free()

func test_launch_controls_fit_inside_command_rail() -> void:
	var g = full_game()
	var rail = g.screen.find_child("CommandRail", true, false)
	for id in ["StartMission", "LaunchReason"]:
		var control = rail.find_child(id, true, false)
		check(control.position.y + control.size.y <= rail.size.y - 2, "%s stays inside rail content height" % id)
	g.free()

func test_buy_deducts_and_adds() -> void:
	var g = game()
	check(g.buy_offer(0), "guard bought")
	eq(g.run_state.coins, 36, "real price deducted")
	eq(g.run_state.collection.size(), 4, "card added")
	g.free()

func test_three_purchases_merge_with_star_feedback() -> void:
	var g = game()
	for i in 3:
		g.shop_offers[0] = g._offer_for_card("blade")
		check(g.buy_offer(0), "blade bought")
	var stars := 0
	for item in g.run_state.collection:
		if item.card_id == "blade": stars = item.stars
	eq(stars, 2, "three purchases merge")
	check(g.shop_notice.contains("★★"), "merge feedback includes stars")
	g.free()

func test_nine_purchases_merge_with_three_star_feedback() -> void:
	var g = game()
	for i in 9:
		g.shop_offers[0] = g._offer_for_card("blade")
		check(g.buy_offer(0), "blade bought")
	check(g.shop_notice.contains("★★★"), "cascade merge feedback includes three stars")
	g.free()

func test_reroll_changes_offers() -> void:
	var g = game()
	g.test_shop_offer_ids.clear()
	var before = g.shop_offers.duplicate(true)
	check(g.reroll_shop(), "reroll works")
	check(before != g.shop_offers, "offers change")
	eq(g.run_state.coins, 39, "reroll costs one")
	g.free()

func test_power_synergy_appears_and_reaches_engine() -> void:
	var g = full_game()
	check(g.visible_text().contains("POWER 2"), "power synergy chip")
	check(is_equal_approx(g._team_entries()[0].bonus.hp_bonus, 0.12), "synergy reaches combat entries")
	g.free()

func test_launch_briefing_then_team_battle() -> void:
	var g = full_game()
	check(g.start_mission(), "launch succeeds")
	eq(g.phase, &"briefing", "briefing first")
	eq(g.screen.find_children("EnemyBriefingCard*", "PanelContainer", true, false).size(), 5, "enemy five")
	check(g.screen.find_child("EnemyBriefingElement0", true, false) != null, "enemy elements explicit")
	g.show_team_battle()
	eq(g.phase, &"battle", "ready starts battle")
	eq(g.screen.find_child("TeamBattleView", true, false).states.size(), 10, "ten combatants")
	eq(g.run_state.lifecycle, &"active", "no early result")
	g.free()

func test_battle_resolves_once_and_result_has_survivors() -> void:
	var g = full_game()
	g.start_mission()
	g.show_team_battle()
	var view = g.screen.find_child("TeamBattleView", true, false)
	check(view.find_child("BattleVerdict", true, false).text.contains("TERKUNCI"), "winner hidden")
	view.skip()
	var snapshot = g.run_state.to_dictionary()
	var saved := FileAccess.get_file_as_string(g.save_path)
	view.skip()
	g._on_team_replay_finished(g.team_generation)
	eq(g.run_state.to_dictionary(), snapshot, "duplicate finish cannot resolve twice")
	eq(FileAccess.get_file_as_string(g.save_path), saved, "duplicate finish cannot save twice")
	g._show_team_outcome(g.pending_transition, g.team_generation)
	eq(g.phase, &"result", "replay reaches result")
	check(g.screen.find_child("ResultSurvivors", true, false) != null, "surviving units shown")
	check(g.screen.find_child("ResultRewards", true, false) != null, "reward choices shown")
	g.free()

func test_continue_active_round_one_opens_briefing() -> void:
	var g = full_game()
	g.start_mission()
	var path: String = g.save_path
	g.free()
	g = load("res://main.tscn").instantiate()
	g.save_path = path
	check(g.continue_run(), "continue loads active save")
	eq(g.phase, &"briefing", "first round resumes briefing")
	eq(g.run_state.enemy_index, 0, "round one preserved")
	g.free()
	Saves.clear(path)

func test_result_reward_next_mission_and_champion() -> void:
	var g = full_game()
	g.start_mission()
	g.show_team_battle()
	g.screen.find_child("TeamBattleView", true, false).skip()
	g._show_team_outcome(g.pending_transition, g.team_generation)
	eq(g.phase, &"result", "result before reward")
	check(g.screen.find_child("ClaimReward", true, false) != null, "claim reward exists")
	g.show_reward()
	check(g.apply_reward(&"coins"), "reward accepted")
	eq(g.run_state.mission, 2, "next mission")
	eq(g.phase, &"shop", "next deck")
	g.run_state.mission = 5
	g.start_mission()
	g.run_state.resolve_team_battle(&"player")
	g.show_team_result(&"champion")
	eq(g.phase, &"result", "champion result first")
	check(g.screen.find_child("ContinueResult", true, false) != null, "champion CTA exists")
	g.show_run_end(&"champion")
	eq(g.phase, &"champion", "champion reached")
	check(not Saves.exists(g.save_path), "terminal save cleared")
	g.free()

func test_loss_retry_relaunches_same_mission() -> void:
	var g = full_game()
	g.start_mission()
	g.run_state.resolve_team_battle(&"enemy")
	g.show_team_result(&"retry")
	eq(g.phase, &"result", "loss result first")
	g.show_run_end(&"retry")
	g.retry_mission()
	eq(g.run_state.hp, 85, "loss damage once")
	check(g.start_mission(), "retry launches")
	eq(g.run_state.mission, 1, "same mission")
	eq(g.phase, &"briefing", "retry briefing")
	g.free()

func test_synergy_chips_do_not_overlap_lineup_slots() -> void:
	var g = full_game()
	g.show_shop()
	var chips = g.screen.find_child("SynergyChips", true, false)
	check(chips != null and chips.get_child_count() > 0, "synergy chips exist")
	var slot_rects: Array[Rect2] = []
	for i in range(5):
		var slot = g.screen.find_child("LineupSlot%d" % i, true, false)
		if slot != null:
			slot_rects.append(slot.get_global_rect())
	for chip in chips.get_children():
		if not chip is Label:
			continue
		var chip_rect: Rect2 = chip.get_global_rect()
		for slot_rect in slot_rects:
			check(not chip_rect.intersects(slot_rect), "%s does not overlap a lineup slot" % chip.name)
	g.free()
