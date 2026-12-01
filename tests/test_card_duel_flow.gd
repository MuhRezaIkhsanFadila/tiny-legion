extends "res://tests/test_base.gd"

const SaveManagerScript = preload("res://scripts/save_manager.gd")
const L = preload("res://scripts/locale.gd")

const EXPECTED_SKILLS := {
	"drone": "overclock", "bot": "bulwark", "sniper": "marksman", "blade": "cleave",
	"guard": "fortress", "artillery": "barrage", "titan": "unbreakable", "bomber": "demolition",
	"racer": "cleave", "wasp": "overclock", "hammer": "bulwark", "turret": "barrage",
}


func test_catalog_uses_duel_types_and_skills() -> void:
	for card in CardData.CARDS:
		check(card.has("type"), "%s has explicit type" % card.id)
		# Lookup aman: kartu baru tanpa entri di tabel harus gagal assertion,
		# bukan menghentikan fungsi sebelum satu pun assertion jalan.
		check(EXPECTED_SKILLS.has(card.id), "%s punya entri skill yang dikunci" % card.id)
		eq(card.skill, EXPECTED_SKILLS.get(card.id, ""), "%s uses duel skill" % card.id)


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
	var game = _build_deck_through_shop_ui(1103, "titan")
	_start_duel_through_ui(game)
	var order: Array = _uids_by_card_id(game, ["titan", "titan", "drone"])
	_drive_mission_through_ui(game, order)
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
	var game = _build_deck_through_shop_ui(2207, "drone")
	_start_duel_through_ui(game)
	var hp_before: int = game.run_state.hp
	var order: Array = _uids_by_card_id(game, ["sniper", "drone", "bot", "drone", "drone"])
	_drive_mission_through_ui(game, order)
	eq(game.run_state.enemy_score, 3, "engine fixture loses three rounds")
	eq(game.run_state.used_uids.size(), 3, "all resolved losing-fixture cards marked used (rounds = enemy score)")
	eq(game.used_enemy_uids.size(), 3, "all resolved enemy cards marked used (rounds = enemy score)")
	eq(game.run_state.hp, hp_before - 15, "loss deducts HP")
	eq(game.run_state.mission, 1, "loss keeps mission")
	eq(game.phase, &"retry", "loss opens retry result")
	var retry = game.screen.find_children("*", "Button", true, false)[0]
	retry.pressed.emit()
	eq(game.phase, &"shop", "retry returns to shop")
	game.free()


func test_shop_replenishes_five_rendered_offers_after_purchase_and_reroll() -> void:
	var game = _start_new_game_through_menu(424242)
	eq(game.screen.find_children("OfferCard*", "PanelContainer", true, false).size(), 5, "new shop renders five offers")
	var buy = game.screen.find_children("BuyButton*", "Button", true, false)[0]
	buy.pressed.emit()
	eq(game.screen.find_children("OfferCard*", "PanelContainer", true, false).size(), 5, "purchase replenishes fifth offer")
	var reroll: Button = game.screen.find_child("RerollButton", true, false)
	reroll.pressed.emit()
	eq(game.screen.find_children("OfferCard*", "PanelContainer", true, false).size(), 5, "reroll renders five populated offers")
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


func test_result_shows_pseudo_3d_battle_stage() -> void:
	# Layar hasil harus punya panggung duel (arena + robot) dan layer FX skill
	# terpisah, supaya efek tidak tertutup sprite.
	var game = _game_at_duel()
	var uid: String = game.run_state.deck[0]
	game.card_view_for_uid(uid).chosen.emit(uid)
	game.resolve_duel()
	var stage = game.screen.find_child("BattleStage", true, false)
	check(stage != null, "layar hasil menampilkan panggung duel")
	if stage != null:
		check(not stage.player_card.is_empty(), "panggung tahu kartu pemain")
		check(not stage.enemy_card.is_empty(), "panggung tahu kartu lawan")
		check(stage.find_child("BattleFx", true, false) != null, "layer FX skill ada di atas sprite")
		check(stage.find_child("PlayerArt", true, false) != null, "robot pemain digambar di panggung")
		check(stage.find_child("EnemyArt", true, false) != null, "robot lawan digambar di panggung")
		stage.skip()
		check(stage.finished, "animasi bisa dilewati")
	game.free()


func test_hover_does_not_rebuild_duel_screen() -> void:
	# Regresi: dulu hover memanggil show_duel() -> _new_screen() di dalam callback
	# sinyal mouse. Godot menolak add_child ("Parent node is busy setting up
	# children"), layar mati, dan pemain tidak bisa memilih kartu sama sekali.
	var game = _game_at_duel()
	var uid: String = game.run_state.deck[0]
	var screen_before: Node = game.screen
	var view_before: Node = game.card_view_for_uid(uid)
	view_before.hovered.emit(uid, true)
	eq(game.screen, screen_before, "hover tidak mengganti layar duel")
	eq(game.card_view_for_uid(uid), view_before, "hover tidak membuat ulang kartu")
	check(game.screen.find_child("ConfirmDuel", true, false) != null, "tombol MULAI DUEL masih ada setelah hover")
	# Memilih kartu lewat jalur yang sama harus langsung mengaktifkan tombol.
	view_before.chosen.emit(uid)
	eq(game.screen.find_child("ConfirmDuel", true, false).disabled, false, "pilih kartu mengaktifkan MULAI DUEL")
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
	eq(control.text, L.t("COMMON_SKIP"), "result starts with Skip control")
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
	# Fixture Drone melawan Drone tetap memiliki enam tahap; dua modifier skill
	# diuji terpisah oleh fixture Sniper melawan Guard.
	var expected := ["Base", "Overclock", "Level", "Type", "Variation", "FINAL"]
	var limit := expected.size()
	eq(game._result_line_count(), limit, "fixture retains its six-stage calculation")
	var previous := ""
	for stage in range(1, limit + 1):
		eq(game.result_reveal_index, stage, "stage %d active" % stage)
		var text: String = game.result_lines_text()
		check(text.contains(expected[stage - 1]), "stage %d reveals %s" % [stage, expected[stage - 1]])
		if stage == 1:
			check(text.begins_with("Base"), "stage 1 starts at Base")
		else:
			check(text.begins_with(previous), "stage %d preserves earlier lines" % stage)
		previous = text
		if stage < limit:
			check(game.screen.find_child("NextRound", true, false) == null, "progression gated at stage %d" % stage)
			game.advance_result_stage(game.result_reveal_generation)
	check(game.result_reveal_complete, "final stage completes reveal")
	check(game.screen.find_child("NextRound", true, false) != null, "control appears after final stage")
	check(previous.find("Base") < previous.find("Level x") and previous.find("Level x") < previous.find("Type x") and previous.find("Type x") < previous.find("Variation"), "lines follow Base, Level, Type, Variation order")
	check(previous.contains("FINAL"), "final score is part of the reveal")
	eq(previous.split("\n").size(), limit, "reveal limit equals rendered line count")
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
	eq(game.phase, &"briefing", "mission start waits for briefing confirmation")
	check(game.team_replay.is_empty(), "briefing does not simulate battle early")
	eq(game.screen.find_children("BriefingCard*", "PanelContainer", true, false).size(), 5, "briefing displays five-card deck")
	var copy: String = game.visible_text()
	check(copy.contains(L.t("BRIEF_OPPONENT", "id").split(" · ")[0]) and copy.contains("Orientation Circuit"), "opponent style is explicit")
	check(copy.contains("UPGRADE") and copy.contains("+4 KOIN") and copy.contains("+15 HP"), "briefing reward copy matches choices")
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
	game.save_path = "user://tests/flow-%d.json" % Time.get_ticks_usec()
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


func _start_new_game_through_menu(seed: int, purchase_card := "titan") -> Node:
	var game = load("res://main.tscn").instantiate()
	# Setiap fixture memakai save sendiri supaya save pemain tidak pernah tersentuh.
	game.save_path = "user://tests/flow-%d.json" % Time.get_ticks_usec()
	game.test_seed = seed
	game.test_shop_offer_ids.assign([purchase_card, purchase_card, "sniper", "blade", "guard"])
	game.show_menu()
	var new_game: Button = game.screen.find_child("NewGameButton", true, false)
	new_game.pressed.emit()
	return game


func _build_deck_through_shop_ui(seed: int, purchase_card: String) -> Node:
	var game := _start_new_game_through_menu(seed, purchase_card)
	# Fixture menguji alur UI, bukan ekonomi: beri koin cukup karena harga toko
	# sekarang memakai cost kartu apa adanya (Titan 6 koin).
	game.run_state.coins = 40
	game.show_shop()
	var start: Button = game.screen.find_child("StartMission", true, false)
	check(start.disabled, "start disabled before five selected cards")
	# Runner ini sinkron dan tidak memompa deferred signal CommandDeckView.
	# Uji seam controller toko/formasi, bukan mengklaim sinyal deferred sudah diproses.
	# Drone ketiga sekarang merge secara sah, jadi gunakan Blade untuk unit
	# kelima fixture kalah, bukan mengharapkan dua Drone tetap hidup setelah merge.
	for card_id in [purchase_card, "blade" if purchase_card == "drone" else purchase_card]:
		var offer_index := -1
		for i in game.shop_offers.size():
			if game.shop_offers[i].card_id == card_id:
				offer_index = i
				break
		if not check(offer_index >= 0, "fixture offer %s exists" % card_id):
			return game
		check(game.buy_offer(offer_index), "controller buys %s" % card_id)
		eq(game.screen.find_children("OfferCard*", "PanelContainer", true, false).size(), 5, "purchase keeps five offers")
	if not eq(game.run_state.collection.size(), 5, "fixture owns exactly five units"):
		return game
	var uids: Array = []
	for item in game.run_state.collection:
		uids.append(item.uid)
	for uid in uids:
		check(game.screen.find_child("DeckToggle%s" % uid, true, false) != null, "unit has formation control")
		game._select_command_unit(uid)
	start = game.screen.find_child("StartMission", true, false)
	eq(game.run_state.deck.size(), 5, "five units placed in formation")
	check(not start.disabled, "start enabled at exactly five")
	return game


func _start_duel_through_ui(game: Node) -> void:
	var start: Button = game.screen.find_child("StartMission", true, false)
	check(not start.disabled, "rendered start is enabled")
	check(game.start_mission(), "shop controller starts mission")
	eq(game.phase, &"briefing", "start opens briefing")
	var ready: Button = game.screen.find_child("ReadyButton", true, false)
	ready.pressed.emit()
	eq(game.phase, &"battle", "ready button opens 5v5 battle")
	# Duel remains a direct legacy bridge for per-card result regression coverage.
	game.show_duel()
	eq(game.phase, &"duel", "legacy duel bridge remains available")


func _drive_mission_through_ui(game: Node, card_order: Array) -> void:
	var index := 0
	while game.run_state.lifecycle == &"active":
		var view = game.card_view_for_uid(card_order[index])
		view.chosen.emit(card_order[index])
		var confirm: Button = game.screen.find_child("ConfirmDuel", true, false)
		check(not confirm.disabled, "round %d selection enables confirm" % (index + 1))
		confirm.pressed.emit()
		check(game.phase == &"result", "round %d resolves through rendered confirm" % (index + 1))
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


func test_skill_tooltips_match_engine_numbers() -> void:
	# Teks bantuan harus sama dengan angka mesin v2, bukan angka lama.
	var view = load("res://scripts/card_duel_view.gd").new()
	var expectations := {"cleave": "+18%", "barrage": "x2", "demolition": "+15%"}
	for skill in expectations:
		var text: String = view._skill_tooltip(skill)
		check(
			text.to_lower().contains(String(expectations[skill]).to_lower()),
			"tooltip %s harus memuat %s, dapat '%s'" % [skill, expectations[skill], text]
		)
	view.free()


func test_shop_disables_offers_that_cost_more_than_coins() -> void:
	var game = _start_new_game_through_menu(9090)
	var offers: Array[Dictionary] = [
		{"card_id": "drone", "cost": 1},
		{"card_id": "titan", "cost": 6},
	]
	game.shop_offers = offers
	game.run_state.coins = 1
	game.show_shop()
	var first: Button = game.screen.find_child("BuyButton0", true, false)
	var second: Button = game.screen.find_child("BuyButton1", true, false)
	check(first != null and second != null, "kedua tombol beli dirender")
	eq(first.disabled, false, "kartu 1 koin tetap bisa dibeli dengan 1 koin")
	eq(second.disabled, true, "kartu 6 koin tidak bisa dibeli dengan 1 koin")
	game.free()


func test_continue_restores_run_after_restart() -> void:
	# Path khusus tes: jangan pernah menyentuh save pemain sungguhan.
	var save_path := "user://tests/continue-%d.json" % Time.get_ticks_usec()
	var game = _start_new_game_through_menu(5555, "drone")
	game.save_path = save_path
	game.run_state.coins = 7
	game.show_shop()
	var snapshot: Dictionary = game.run_state.to_dictionary()
	game.free()
	var reloaded = load("res://main.tscn").instantiate()
	reloaded.save_path = save_path
	reloaded.show_menu()
	var continue_button: Button = reloaded.screen.find_child("ContinueButton", true, false)
	check(continue_button != null, "menu punya tombol lanjutkan")
	eq(continue_button.disabled, false, "tombol lanjutkan aktif bila save ada")
	continue_button.pressed.emit()
	eq(reloaded.phase, &"shop", "lanjutkan membuka toko")
	eq(reloaded.run_state.to_dictionary(), snapshot, "state pulih persis setelah restart")
	reloaded.free()
	SaveManagerScript.clear(save_path)


func test_continue_dispatches_active_checkpoint_and_rebuilds_enemy_history() -> void:
	var save_path := "user://tests/active-continue-%d.json" % Time.get_ticks_usec()
	var game := _new_game()
	game.save_path = save_path
	check(game.start_mission(), "mission begins")
	game.free()
	var briefing_restore = load("res://main.tscn").instantiate()
	briefing_restore.save_path = save_path
	check(briefing_restore.continue_run(), "active checkpoint restores")
	eq(briefing_restore.phase, &"briefing", "first active round resumes briefing")
	briefing_restore.free()

	game = _new_game()
	game.save_path = save_path
	check(game.start_mission(), "mission begins again")
	game.show_duel()
	game.choose_card(game.run_state.deck[0])
	game.resolve_duel()
	var saved: Dictionary = SaveManagerScript.load_run(save_path)
	check(not saved.is_empty(), "duel resolution autosaves checkpoint")
	eq(saved.run.enemy_index, "1", "saved checkpoint includes resolved round")
	game.free()
	var duel_restore = load("res://main.tscn").instantiate()
	duel_restore.save_path = save_path
	check(duel_restore.continue_run(), "resolved active checkpoint restores")
	eq(duel_restore.phase, &"duel", "later active round resumes duel")
	eq(duel_restore.used_enemy_uids, ["enemy-0"], "enemy history rebuilt from resolved index")
	duel_restore.free()
	SaveManagerScript.clear(save_path)


func test_new_game_refreshes_stale_shop_offers() -> void:
	var game = load("res://main.tscn").instantiate()
	var stale_offers: Array[Dictionary] = [{"card_id": "titan", "cost": 6}]
	game.shop_offers = stale_offers
	game.test_seed = 9191
	game.start_new_game()
	eq(game.shop_offers.size(), 5, "new game replaces stale offers")
	check(game.shop_offers != [{"card_id": "titan", "cost": 6}], "new game does not retain prior offer list")
	game.free()


func test_result_reuses_nested_screen_and_reveals_all_dynamic_lines_with_correct_round_header() -> void:
	var game := _game_at_duel()
	game.selected_uid = "starter-sniper"
	game.current_enemy = {"uid": "enemy-0", "card_id": "guard", "level": 1}
	game.last_result = load("res://scripts/card_duel_engine.gd").duel(
		{"card": CardData.get_card("sniper"), "level": 1},
		{"card": CardData.get_card("guard"), "level": 1}, game.rng
	)
	game.run_state.record_duel(game.selected_uid, game.last_result.winner)
	game.instant_result_reveal = false
	game.show_round_result(true)
	var result_screen: Node = game.screen
	var stage: Node = game.screen.find_child("BattleStage", true, false)
	eq(game.screen.find_child("ScreenSubtitle", true, false).text.begins_with("RONDE 1/5"), true, "result header names resolved round")
	while not game.result_reveal_complete:
		game.advance_result_stage(game.result_reveal_generation)
	eq(game.result_reveal_index, 7, "seven-line sniper versus guard result fully reveals")
	check(game.result_lines_text().contains("FINAL"), "final score stays visible")
	eq(game.screen, result_screen, "reveal updates nested result screen in place")
	eq(game.screen.find_child("BattleStage", true, false), stage, "reveal preserves battle stage")
	game.free()


func test_upgrade_selection_has_back_button_and_empty_state_when_all_cards_maxed() -> void:
	var game := _game_at_reward()
	for item in game.run_state.collection:
		item.level = 3
	game.open_upgrade_selection()
	eq(game.phase, &"reward_upgrade", "upgrade screen opens")
	check(game.screen.find_child("NoEligibleUpgrade", true, false) != null, "maxed collection explains no eligible upgrade")
	var back: Button = game.screen.find_child("RewardUpgradeBack", true, false)
	check(back != null, "upgrade screen provides back button")
	if back != null:
		back.pressed.emit()
		eq(game.phase, &"reward", "back returns to reward choices")
	game.free()


func test_shop_level_copy_states_real_multiplier_and_implemented_merge() -> void:
	var game := _start_new_game_through_menu(3333)
	var copy: String = game.visible_text()
	check(copy.contains("Level 2 ×1.25") and copy.contains("Level 3 ×1.5"), "shop copy matches implemented 5v5 level multipliers")
	check(copy.contains("3 salinan sama otomatis menyatu."), "shop explains implemented star merge")
	game.free()


func test_continue_restores_partial_shop_deck_created_by_ui() -> void:
	var save_path := "user://tests/partial-shop-%d.json" % Time.get_ticks_usec()
	var game := _new_game()
	game.save_path = save_path
	game.toggle_deck(game.run_state.deck[0])
	game.toggle_deck(game.run_state.deck[1])
	eq(game.run_state.deck.size(), 3, "shop allows partial deck selection")
	game.show_shop()
	var snapshot: Dictionary = game.run_state.to_dictionary()
	game.free()
	var restored = load("res://main.tscn").instantiate()
	restored.save_path = save_path
	check(restored.continue_run(), "partial shop checkpoint restores")
	eq(restored.phase, &"shop", "partial checkpoint returns to shop")
	eq(restored.run_state.to_dictionary(), snapshot, "partial deck survives restart")
	check(restored.screen.find_child("StartMission", true, false).disabled, "mission start stays disabled until five cards")
	restored.free()
	SaveManagerScript.clear(save_path)


func test_campaign_checkpoints_dispatch_reward_retry_and_terminal_states() -> void:
	for outcome in [&"reward", &"retry", &"champion", &"game_over"]:
		var game := _game_at_duel()
		if outcome == &"champion":
			game.run_state.mission = 5
		elif outcome == &"game_over":
			game.run_state.hp = 15
		var winner: StringName = &"player" if outcome in [&"reward", &"champion"] else &"enemy"
		for uid in game.run_state.deck.slice(0, 3):
			game.run_state.record_duel(uid, winner)
		eq(game.run_state.lifecycle, outcome, "fixture reaches %s" % outcome)
		check(SaveManagerScript.save_run(game.run_state, game.save_path), "save %s checkpoint" % outcome)
		var snapshot: Dictionary = game.run_state.to_dictionary()
		var restored = load("res://main.tscn").instantiate()
		restored.save_path = game.save_path
		check(restored.continue_run(), "restore %s checkpoint" % outcome)
		# Retry sengaja kembali ke toko (satu-satunya layar yang mengizinkan ubah
		# deck lalu start_mission lagi); state terminal membuka layar akhir.
		var expected_phase: StringName = &"shop" if outcome == &"retry" else outcome
		eq(restored.phase, expected_phase, "%s resumes its lifecycle screen" % outcome)
		eq(restored.run_state.to_dictionary(), snapshot, "%s restore never repeats rewards or penalties" % outcome)
		SaveManagerScript.clear(game.save_path)
		restored.free()
		game.free()


func test_new_result_round_refreshes_header_and_fighters_but_skip_keeps_stage() -> void:
	var game := _game_at_duel()
	game.instant_result_reveal = true
	game.choose_card(game.run_state.deck[0])
	game.resolve_duel()
	var first: Node = game.screen
	game.selected_uid = game.run_state.deck[1]
	game.current_enemy = {"uid": "enemy-1", "card_id": "guard", "level": 2}
	game.run_state.enemy_index = 2
	game.show_round_result(true)
	check(game.screen != first, "new result round explicitly builds a fresh screen")
	check(game.screen.find_child("ScreenSubtitle", true, false).text.begins_with("RONDE 2/5"), "new round header refreshes")
	var stage = game.screen.find_child("BattleStage", true, false)
	eq(stage.enemy_card.id, "guard", "new round enemy refreshes")
	eq(stage.player_card.id, game._instance(game.selected_uid).card_id, "new round player refreshes")
	game.skip_result_reveal()
	eq(game.screen.find_child("BattleStage", true, false), stage, "skip retains current actors")
	game.free()


func _uids_by_card_id(game: Node, card_ids: Array) -> Array:
	var result: Array = []
	var remaining: Array = game.run_state.deck.duplicate()
	for card_id in card_ids:
		for uid in remaining:
			if game._instance(uid).card_id == card_id:
				result.append(uid)
				remaining.erase(uid)
				break
	return result
