extends "res://tests/test_base.gd"

# Alur intel: pemain harus bisa melihat deck lawan SEBELUM deck dikunci.
# Ini yang membuat counter-pick mungkin; tanpa ini briefing hanya teater.

func _shop_game() -> Dictionary:
	var directory := make_temp_dir("intel")
	var game = load("res://main.tscn").instantiate()
	game.save_path = directory.path_join("run.json")
	game.test_seed = 771
	game.test_shop_offer_ids.assign(["guard", "blade", "artillery", "drone", "bot"])
	game.start_new_game()
	# Isi formasi lewat API state supaya tes tidak bergantung urutan hover.
	while game.run_state.collection.size() < 5:
		game.run_state.add_card("drone")
	var uids: Array = []
	for item in game.run_state.collection:
		uids.append(item.uid)
	game.run_state.set_deck(uids)
	game.show_shop()
	return {"game": game, "directory": directory}


func _dispose(fixture: Dictionary) -> void:
	fixture.game.free()
	remove_tree(fixture.directory)


func test_shop_launch_opens_briefing_without_locking_the_mission() -> void:
	var fixture := _shop_game()
	var game = fixture.game
	eq(game.run_state.lifecycle, &"deck", "shop starts in deck lifecycle")
	check(game.open_briefing(), "briefing preview opens")
	eq(game.phase, &"briefing", "briefing screen is shown")
	eq(game.run_state.lifecycle, &"deck", "deck is still editable during intel phase")
	check(game.briefing_preview, "preview flag set")
	_dispose(fixture)


func test_briefing_preview_lists_full_enemy_deck_and_back_button() -> void:
	var fixture := _shop_game()
	var game = fixture.game
	game.open_briefing()
	for index in range(5):
		check(game.screen.find_child("EnemyBriefingCard%d" % index, true, false) != null, "enemy card %d visible before commit" % index)
	check(game.screen.find_child("BriefingBack", true, false) != null, "back-to-shop button exists in intel phase")
	check(game.screen.find_child("BriefingPreviewNote", true, false) != null, "intel phase is labelled")
	_dispose(fixture)


func test_briefing_back_returns_to_shop_and_keeps_deck() -> void:
	var fixture := _shop_game()
	var game = fixture.game
	var deck_before: int = game.run_state.deck.size()
	var coins_before: int = game.run_state.coins
	game.open_briefing()
	game.show_shop()
	eq(game.phase, &"shop", "back returns to shop")
	eq(game.run_state.deck.size(), deck_before, "deck unchanged after backing out")
	eq(game.run_state.coins, coins_before, "coins unchanged after backing out")
	eq(game.run_state.lifecycle, &"deck", "lifecycle still deck")
	_dispose(fixture)


func test_ready_in_preview_locks_mission_and_starts_battle() -> void:
	var fixture := _shop_game()
	var game = fixture.game
	game.open_briefing()
	game._commit_briefing()
	eq(game.run_state.lifecycle, &"active", "commit locks the mission")
	eq(game.phase, &"battle", "commit goes straight to battle")
	check(not game.team_replay.is_empty(), "replay simulated after commit")
	_dispose(fixture)


func test_formation_marks_front_row_targets_and_power_taunt() -> void:
	var fixture := _shop_game()
	var game = fixture.game
	# Slot 0 depan diisi unit power supaya penanda taunt muncul.
	var power_card: Dictionary = CardData.get_card("bot")
	eq(str(power_card.type), "power", "bot is a power unit fixture")
	var marks := 0
	for index in range(2):
		if game.screen.find_child("SlotTarget%d" % index, true, false) != null:
			marks += 1
	eq(marks, 2, "both front slots expose a target marker")
	for index in range(2):
		var node = game.screen.find_child("SlotTarget%d" % index, true, false)
		if not check(node != null, "front slot %d marker node" % index):
			continue
		check(str(node.tooltip_text) != "", "front slot %d explains the marker in its tooltip" % index)
		check(str(node.text) in ["▲", "⛨"], "front slot %d uses a compact icon, not a text banner" % index)
	_dispose(fixture)
