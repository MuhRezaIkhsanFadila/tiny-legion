extends Node

const CardRunStateScript = preload("res://scripts/card_run_state.gd")
const MissionDataScript = preload("res://scripts/mission_data.gd")
const CardDuelEngineScript = preload("res://scripts/card_duel_engine.gd")
const CardDuelViewScript = preload("res://scripts/card_duel_view.gd")
const BG := Color("090e14")
const ARENA := Color("111c24")
const PANEL := Color("182832")
const TEXT := Color("edf4f5")
const MUTED := Color("93a5aa")
const CYAN := Color("4fd1c5")
const AMBER := Color("f2be5c")
const CORAL := Color("e77c78")
const GREEN := Color("70d69b")

var run_state = CardRunStateScript.new()
var phase: StringName = &"menu"
var shop_offers: Array[Dictionary] = []
var current_enemy: Dictionary = {}
var used_enemy_uids: Array[String] = []
var selected_uid := ""
var last_result: Dictionary = {}
var resolving := false
var hovered_uid := ""
var pending_transition: Variant = true
var result_reveal_index := 0
var result_reveal_complete := false
var result_reveal_generation := 0
var instant_result_reveal := OS.has_feature("headless")
var resolution_transition_hook: Callable
var test_seed := 0
var test_shop_offer_ids: Array[String] = []
var rng := RandomNumberGenerator.new()
var screen: Control


func _ready() -> void:
	show_menu()


func start_new_game() -> void:
	run_state = CardRunStateScript.new()
	run_state.rng_seed = test_seed if test_seed != 0 else Time.get_ticks_usec()
	rng.seed = run_state.rng_seed
	show_shop()


func show_menu() -> void:
	phase = &"menu"
	var body := _new_screen("TINY LEGION", "CAMPUS CARD DUEL")
	var new_game := _add_button(body, "NEW GAME", start_new_game)
	new_game.name = "NewGameButton"
	_add_label(body, "Build five robots. Read the matchup. Win the tournament.", MUTED)


func show_shop() -> void:
	phase = &"shop"
	if shop_offers.is_empty():
		_refresh_offers()
	var body := _new_screen("MISSION %d LOADOUT" % run_state.mission, "HP %d   COINS %d   DECK %d/5" % [run_state.hp, run_state.coins, run_state.deck.size()])
	_add_label(body, "SHOP OFFERS", AMBER)
	var offers := HBoxContainer.new()
	body.add_child(offers)
	for i in shop_offers.size():
		var offer := shop_offers[i]
		var panel := PanelContainer.new()
		panel.name = "OfferCard%d" % i
		panel.set_meta("card_id", offer.card_id)
		offers.add_child(panel)
		var button := Button.new()
		button.name = "BuyButton%d" % i
		button.text = "%s\n%d COIN" % [CardData.get_card(offer.card_id).name, offer.cost]
		button.custom_minimum_size = Vector2(130, 64)
		button.pressed.connect(buy_offer.bind(i))
		panel.add_child(button)
	_add_label(body, "COLLECTION · CLICK TO ADD OR REMOVE", CYAN)
	var collection := HBoxContainer.new()
	body.add_child(collection)
	for item in run_state.collection:
		var button := Button.new()
		button.name = "DeckToggle%s" % item.uid
		button.set_meta("uid", item.uid)
		button.text = "%s%s" % [CardData.get_card(item.card_id).name, " ✓" if item.uid in run_state.deck else ""]
		button.pressed.connect(toggle_deck.bind(item.uid))
		collection.add_child(button)
	var start := _add_button(body, "START MISSION", start_mission)
	start.name = "StartMission"
	start.disabled = not can_start_mission()
	var reroll := _add_button(body, "REROLL · 1 COIN", reroll_shop)
	reroll.name = "RerollButton"
	reroll.disabled = run_state.coins < 1


func buy_offer(index: int) -> bool:
	if index < 0 or index >= shop_offers.size():
		return false
	var offer := shop_offers[index]
	if run_state.coins < offer.cost:
		return false
	run_state.coins -= offer.cost
	var item := run_state.add_card(offer.card_id)
	if item.is_empty():
		run_state.coins += offer.cost
		return false
	shop_offers[index] = _random_offer()
	show_shop()
	return true


func reroll_shop() -> bool:
	if run_state.coins < 1:
		return false
	run_state.coins -= 1
	_refresh_offers()
	show_shop()
	return true


func toggle_deck(uid: String) -> bool:
	var deck: Array = run_state.deck.duplicate()
	if uid in deck:
		deck.erase(uid)
	elif deck.size() < CardRunStateScript.DECK_SIZE:
		deck.append(uid)
	else:
		return false
	run_state.deck.clear()
	for deck_uid in deck:
		run_state.deck.append(deck_uid)
	show_shop()
	return true


func can_start_mission() -> bool:
	return run_state.deck.size() == CardRunStateScript.DECK_SIZE


func start_mission() -> bool:
	if not run_state.start_mission():
		return false
	used_enemy_uids.clear()
	current_enemy.clear()
	show_briefing()
	return true


func show_briefing() -> void:
	phase = &"briefing"
	var mission: Dictionary = MissionDataScript.get_mission(run_state.mission)
	var body := _new_screen("MISSION %d · %s" % [run_state.mission, mission.location], mission.name)
	_add_label(body, "OPPONENT STYLE · %s · %s" % [mission.name, mission.theme], MUTED)
	_add_label(body, "REWARD · 6 COINS, THEN CHOOSE UPGRADE / +4 COINS / +15 HP", AMBER)
	_add_label(body, "YOUR FIVE-CARD DECK", CYAN)
	var deck_row := HBoxContainer.new()
	body.add_child(deck_row)
	for uid in run_state.deck:
		var view := _card_view(_instance(uid), &"briefing")
		view.name = "BriefingCard%s" % uid
		deck_row.add_child(view)
	var ready := _add_button(body, "READY TO DUEL", show_duel)
	ready.name = "ReadyButton"


func show_duel() -> void:
	if run_state.lifecycle != &"active":
		return
	var entering_duel := phase != &"duel"
	phase = &"duel"
	if entering_duel:
		selected_uid = ""
		hovered_uid = ""
	var enemy_data: Dictionary = MissionDataScript.get_mission(run_state.mission).enemy_deck[run_state.enemy_index]
	current_enemy = enemy_data.duplicate()
	current_enemy.uid = "enemy-%d" % run_state.enemy_index
	current_enemy.used = current_enemy.uid in used_enemy_uids
	var body := _new_screen("ROUND %d/5" % (run_state.enemy_index + 1), "YOU %d  ·  %d RIVAL" % [run_state.player_score, run_state.enemy_score])
	_add_label(body, "RIVAL REVEALS", CORAL)
	body.add_child(_card_view(current_enemy, &"enemy"))
	_add_label(body, "CHOOSE YOUR COUNTER", CYAN)
	var tray := HBoxContainer.new()
	body.add_child(tray)
	for uid in run_state.deck:
		var item := _instance(uid)
		item.used = uid in run_state.used_uids
		item.selected = uid == selected_uid
		item.show_prediction = uid == selected_uid or uid == hovered_uid
		var prediction: StringName = &"" if item.used else CardDuelEngineScript.prediction({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": CardData.get_card(current_enemy.card_id), "level": current_enemy.level})
		var view := _card_view(item, &"player", prediction)
		view.name = "DuelCard%s" % uid
		view.chosen.connect(choose_card)
		view.hovered.connect(_on_card_hovered)
		tray.add_child(view)
	var confirm := _add_button(body, "CONFIRM DUEL", _confirm_duel)
	confirm.disabled = true
	confirm.name = "ConfirmDuel"


func choose_card(uid: String) -> bool:
	if phase != &"duel" or resolving or uid in run_state.used_uids or uid not in run_state.deck:
		return false
	selected_uid = uid
	_render_duel_cards()
	return true


func _on_card_hovered(uid: String, active: bool) -> void:
	if phase != &"duel":
		return
	hovered_uid = uid if active else ""
	_render_duel_cards()


func _render_duel_cards() -> void:
	var old_selected := selected_uid
	show_duel()
	selected_uid = old_selected
	var selected = card_view_for_uid(selected_uid)
	if selected:
		var item := _instance(selected_uid)
		item.selected = true
		item.show_prediction = true
		selected.configure(item, CardData.get_card(item.card_id), &"player", CardDuelEngineScript.prediction({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": CardData.get_card(current_enemy.card_id), "level": current_enemy.level}))
	var confirm := screen.find_child("ConfirmDuel", true, false)
	if confirm:
		confirm.disabled = selected_uid.is_empty()


func _confirm_duel() -> void:
	var confirm := screen.find_child("ConfirmDuel", true, false)
	if confirm:
		confirm.disabled = true
	resolve_duel()


func resolve_duel() -> Dictionary:
	if phase != &"duel" or resolving or selected_uid.is_empty():
		return {}
	resolving = true
	var item := _instance(selected_uid)
	last_result = CardDuelEngineScript.duel({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": CardData.get_card(current_enemy.card_id), "level": current_enemy.level}, rng)
	var transition = run_state.record_duel(selected_uid, last_result.winner)
	used_enemy_uids.append(current_enemy.uid)
	show_round_result(transition)
	if resolution_transition_hook.is_valid():
		resolution_transition_hook.call()
	resolving = false
	return last_result


func show_round_result(transition: Variant = true) -> void:
	phase = &"result"
	pending_transition = transition
	result_reveal_generation += 1
	result_reveal_index = 6 if instant_result_reveal else 1
	result_reveal_complete = instant_result_reveal
	_render_result()
	if not instant_result_reveal and is_inside_tree():
		_reveal_next_stage(result_reveal_generation)


func _render_result() -> void:
	var body := _new_screen("ROUND RESULT", "YOU %.1f  ·  %.1f RIVAL" % [last_result.get("player_score", 0), last_result.get("enemy_score", 0)])
	var score := body.get_child(1)
	score.name = "RoundScore"
	_add_label(body, "YOUR CALCULATION", CYAN)
	var lines: Array = last_result.get("player_breakdown", []).duplicate()
	lines.append("FINAL %.1f" % last_result.get("player_score", 0))
	var shown := lines.slice(0, result_reveal_index)
	var breakdown := _add_label(body, "\n".join(shown), TEXT)
	breakdown.name = "ResultLines"
	_add_label(body, "RIVAL CALCULATION", CORAL)
	var enemy_lines: Array = last_result.get("enemy_breakdown", []).duplicate()
	enemy_lines.append("FINAL %.1f" % last_result.get("enemy_score", 0))
	_add_label(body, "\n".join(enemy_lines.slice(0, result_reveal_index)), TEXT)
	if not result_reveal_complete:
		var skip := _add_button(body, "SKIP", skip_result_reveal)
		skip.name = "ResultAdvance"
		return
	if pending_transition is StringName and pending_transition == &"reward":
		var claim := _add_button(body, "CLAIM REWARD", show_reward)
		claim.name = "ClaimReward"
	elif pending_transition is StringName and pending_transition in [&"retry", &"champion", &"game_over"]:
		var continue_button := _add_button(body, "CONTINUE", show_run_end.bind(pending_transition))
		continue_button.name = "ContinueResult"
	else:
		var next := _add_button(body, "NEXT ROUND", show_duel)
		next.name = "NextRound"


func skip_result_reveal() -> void:
	result_reveal_index = 6
	result_reveal_complete = true
	_render_result()


func _reveal_next_stage(generation: int) -> void:
	if result_reveal_complete or phase != &"result" or generation != result_reveal_generation:
		return
	await get_tree().create_timer(0.45).timeout
	advance_result_stage(generation)
	if not result_reveal_complete and phase == &"result" and generation == result_reveal_generation:
		_reveal_next_stage(generation)


func advance_result_stage(generation: int) -> void:
	if result_reveal_complete or phase != &"result" or generation != result_reveal_generation:
		return
	result_reveal_index += 1
	result_reveal_complete = result_reveal_index >= 6
	_render_result()


func show_reward() -> void:
	phase = &"reward"
	var body := _new_screen("MISSION COMPLETE", "CHOOSE ONE REWARD")
	_add_reward_card(body, "RewardUpgrade", "UPGRADE", "Choose one eligible robot", open_upgrade_selection, CYAN)
	_add_reward_card(body, "RewardCoins", "+4 COINS", "Fund the next loadout", apply_reward.bind(&"coins", ""), AMBER)
	_add_reward_card(body, "RewardHeal", "+15 HP", "Repair campus defenses", apply_reward.bind(&"heal", ""), GREEN)


func apply_reward(choice: StringName, uid := "") -> bool:
	if not run_state.apply_reward(choice, uid):
		return false
	shop_offers.clear()
	show_shop()
	return true


func open_upgrade_selection() -> void:
	phase = &"reward_upgrade"
	var body := _new_screen("CHOOSE A ROBOT", "UPGRADE ONE ELIGIBLE CARD")
	for uid in eligible_upgrade_uids():
		var item := _instance(uid)
		_add_button(body, "%s · LV.%d" % [CardData.get_card(item.card_id).name, item.level], choose_upgrade_reward.bind(uid))


func choose_upgrade_reward(uid: String) -> bool:
	return apply_reward(&"upgrade", uid)


func eligible_upgrade_uids() -> Array:
	var result := []
	for item in run_state.collection:
		if item.level < 3:
			result.append(item.uid)
	return result


func card_level(uid: String) -> int:
	return int(_instance(uid).get("level", 0))


func _add_reward_card(parent: Control, node_name: String, title: String, detail: String, action: Callable, accent: Color) -> void:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.custom_minimum_size = Vector2(260, 100)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var content := VBoxContainer.new()
	panel.add_child(content)
	_add_label(content, title, accent, 20)
	_add_label(content, detail, MUTED)
	_add_button(content, "CHOOSE", action)


func show_run_end(result: StringName = &"") -> void:
	phase = result
	var title := "TOURNAMENT CHAMPION" if result == &"champion" else ("GAME OVER" if result == &"game_over" else "MISSION LOST")
	var body := _new_screen(title, "MISSION %d · HP %d" % [run_state.mission, run_state.hp])
	if result == &"retry":
		_add_button(body, "RETURN TO SHOP", retry_mission)
	else:
		_add_button(body, "NEW RUN", start_new_game)


func retry_mission() -> void:
	show_shop()


func next_unused_uid() -> String:
	for uid in run_state.deck:
		if uid not in run_state.used_uids:
			return uid
	return ""


func add_test_cards_and_fill_deck() -> void:
	while run_state.collection.size() < 5:
		run_state.add_card("drone")
	var uids: Array = []
	for item in run_state.collection:
		uids.append(item.uid)
	run_state.set_deck(uids)


func complete_current_mission_for_test(winner: StringName) -> void:
	while run_state.lifecycle == &"active":
		selected_uid = next_unused_uid()
		var enemy_data: Dictionary = MissionDataScript.get_mission(run_state.mission).enemy_deck[run_state.enemy_index]
		current_enemy = enemy_data.duplicate()
		current_enemy.uid = "enemy-%d" % run_state.enemy_index
		var transition = run_state.record_duel(selected_uid, winner)
		used_enemy_uids.append(current_enemy.uid)
		if transition is StringName:
			show_run_end(transition) if transition != &"reward" else show_reward()


func card_view_for_uid(uid: String) -> Control:
	if not screen:
		return null
	return screen.find_child("DuelCard%s" % uid, true, false)


func result_lines_text() -> String:
	var label := screen.find_child("ResultLines", true, false) if screen else null
	return label.text if label else ""


func visible_text() -> String:
	var parts: Array[String] = []
	if screen:
		for node in screen.find_children("*", "Label", true, false):
			parts.append(node.text)
	return "\n".join(parts)


func _refresh_offers() -> void:
	shop_offers.clear()
	for i in range(5):
		if i < test_shop_offer_ids.size():
			shop_offers.append(_offer_for_card(test_shop_offer_ids[i]))
		else:
			shop_offers.append(_random_offer())


func _random_offer() -> Dictionary:
	var card: Dictionary = CardData.CARDS[rng.randi_range(0, CardData.CARDS.size() - 1)]
	return _offer_for_card(card.id)


func _offer_for_card(card_id: String) -> Dictionary:
	var card: Dictionary = CardData.get_card(card_id)
	return {"card_id": card.id, "cost": mini(int(card.cost), 2)}


func _instance(uid: String) -> Dictionary:
	for item in run_state.collection:
		if item.uid == uid:
			return item.duplicate()
	return {}


func _card_view(instance: Dictionary, mode: StringName, prediction: StringName = &"") -> Control:
	var view = CardDuelViewScript.new()
	view.configure(instance, CardData.get_card(instance.card_id), mode, prediction)
	return view


func _new_screen(title: String, subtitle: String) -> VBoxContainer:
	if screen:
		screen.queue_free()
	var backdrop := ColorRect.new()
	backdrop.color = BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	screen = backdrop
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_bottom", 24)
	backdrop.add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	margin.add_child(body)
	_add_label(body, title, TEXT, 28)
	_add_label(body, subtitle, MUTED, 16)
	return body


func _add_label(parent: Control, text: String, color: Color, size := 14) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _add_button(parent: Control, text: String, callable: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(190, 44)
	button.pressed.connect(callable)
	parent.add_child(button)
	return button
