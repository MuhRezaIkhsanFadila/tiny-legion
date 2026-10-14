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


func test_full_flow_is_playable_from_three_starters() -> void:
	var game = load("res://main.tscn").instantiate()
	game.test_seed = 424242
	game.start_new_game()
	eq(game.phase, &"shop", "new game opens shop")
	eq(game.shop_offers.size(), 5, "shop has five offers")
	while game.run_state.collection.size() < 5:
		check(game.buy_offer(0), "starter economy can buy two cards")
	for item in game.run_state.collection:
		game.toggle_deck(item.uid)
	eq(game.run_state.deck.size(), 5, "one-click toggles fill deck")
	check(game.can_start_mission(), "exactly five cards enable mission")
	check(game.start_mission(), "mission starts")
	eq(game.phase, &"briefing", "mission opens briefing")
	game.show_duel()
	check(not game.current_enemy.is_empty(), "enemy card is visible")
	var uid: String = game.run_state.deck[0]
	check(game.choose_card(uid), "unused card can be selected")
	var first_result: Dictionary = game.resolve_duel()
	check(not first_result.is_empty(), "duel resolves")
	check(uid in game.run_state.used_uids, "player UID marked used")
	check(str(game.current_enemy.uid) in game.used_enemy_uids, "enemy UID marked used")
	while game.run_state.lifecycle == &"active":
		game.show_duel()
		var next_uid: String = game.next_unused_uid()
		game.choose_card(next_uid)
		game.resolve_duel()
	if game.run_state.lifecycle == &"retry":
		game.show_run_end(&"retry")
		game.retry_mission()
		eq(game.phase, &"shop", "loss retries through shop")
	else:
		game.show_reward()
		eq(game.phase, &"reward", "win opens reward")
		check(game.apply_reward(&"coins"), "reward applies")
		eq(game.run_state.mission, 2, "reward advances mission")
		eq(game.phase, &"shop", "next mission returns to shop")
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
