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
var test_seed := 0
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
	_add_button(body, "NEW GAME", start_new_game)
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
		var button := Button.new()
		button.text = "%s\n%d COIN" % [CardData.get_card(offer.card_id).name, offer.cost]
		button.custom_minimum_size = Vector2(130, 64)
		button.pressed.connect(buy_offer.bind(i))
		offers.add_child(button)
	_add_label(body, "COLLECTION · CLICK TO ADD OR REMOVE", CYAN)
	var collection := HBoxContainer.new()
	body.add_child(collection)
	for item in run_state.collection:
		var button := Button.new()
		button.text = "%s%s" % [CardData.get_card(item.card_id).name, " ✓" if item.uid in run_state.deck else ""]
		button.pressed.connect(toggle_deck.bind(item.uid))
		collection.add_child(button)
	var start := _add_button(body, "START MISSION", start_mission)
	start.disabled = not can_start_mission()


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
	shop_offers.remove_at(index)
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
	_add_label(body, mission.theme, MUTED)
	_add_label(body, "REWARD · 6 COINS + ONE FIELD REWARD", AMBER)
	_add_button(body, "READY TO DUEL", show_duel)


func show_duel() -> void:
	if run_state.lifecycle != &"active":
		return
	phase = &"duel"
	selected_uid = ""
	var enemy_data: Dictionary = MissionDataScript.get_mission(run_state.mission).enemy_deck[run_state.enemy_index]
	current_enemy = enemy_data.duplicate()
	current_enemy.uid = "enemy-%d" % run_state.enemy_index
	var body := _new_screen("ROUND %d/5" % (run_state.enemy_index + 1), "YOU %d  ·  %d RIVAL" % [run_state.player_score, run_state.enemy_score])
	_add_label(body, "RIVAL REVEALS", CORAL)
	body.add_child(_card_view(current_enemy, &"enemy"))
	_add_label(body, "CHOOSE YOUR COUNTER", CYAN)
	var tray := HBoxContainer.new()
	body.add_child(tray)
	for uid in run_state.deck:
		var item := _instance(uid)
		item.used = uid in run_state.used_uids
		var prediction: StringName = &"" if item.used else CardDuelEngineScript.prediction({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": CardData.get_card(current_enemy.card_id), "level": current_enemy.level})
		var view := _card_view(item, &"player", prediction)
		view.chosen.connect(choose_card)
		tray.add_child(view)
	var confirm := _add_button(body, "CONFIRM DUEL", _confirm_duel)
	confirm.disabled = true
	confirm.name = "ConfirmDuel"


func choose_card(uid: String) -> bool:
	if phase != &"duel" or resolving or uid in run_state.used_uids or uid not in run_state.deck:
		return false
	selected_uid = uid
	var confirm := screen.find_child("ConfirmDuel", true, false)
	if confirm:
		confirm.disabled = false
	return true


func _confirm_duel() -> void:
	resolve_duel()


func resolve_duel() -> Dictionary:
	if phase != &"duel" or resolving or selected_uid.is_empty():
		return {}
	resolving = true
	var item := _instance(selected_uid)
	last_result = CardDuelEngineScript.duel({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": CardData.get_card(current_enemy.card_id), "level": current_enemy.level}, rng)
	var transition = run_state.record_duel(selected_uid, last_result.winner)
	used_enemy_uids.append(current_enemy.uid)
	resolving = false
	show_round_result(transition)
	return last_result


func show_round_result(transition: Variant = true) -> void:
	phase = &"result"
	var body := _new_screen("ROUND RESULT", "YOU %.1f  ·  %.1f RIVAL" % [last_result.get("player_score", 0), last_result.get("enemy_score", 0)])
	_add_label(body, "YOUR CALCULATION", CYAN)
	_add_label(body, "\n".join(last_result.get("player_breakdown", [])) + "\nFINAL %.1f" % last_result.get("player_score", 0), TEXT)
	_add_label(body, "RIVAL CALCULATION", CORAL)
	_add_label(body, "\n".join(last_result.get("enemy_breakdown", [])) + "\nFINAL %.1f" % last_result.get("enemy_score", 0), TEXT)
	if transition is StringName and transition == &"reward":
		_add_button(body, "CLAIM REWARD", show_reward)
	elif transition is StringName and transition in [&"retry", &"champion", &"game_over"]:
		_add_button(body, "CONTINUE", show_run_end.bind(transition))
	else:
		_add_button(body, "NEXT ROUND", show_duel)


func show_reward() -> void:
	phase = &"reward"
	var body := _new_screen("MISSION COMPLETE", "CHOOSE ONE REWARD")
	_add_button(body, "UPGRADE A CARD", _upgrade_reward)
	_add_button(body, "+4 COINS", apply_reward.bind(&"coins", ""))
	_add_button(body, "+15 HP", apply_reward.bind(&"heal", ""))


func apply_reward(choice: StringName, uid := "") -> bool:
	if not run_state.apply_reward(choice, uid):
		return false
	shop_offers.clear()
	show_shop()
	return true


func _upgrade_reward() -> void:
	for item in run_state.collection:
		if item.level < 3:
			apply_reward(&"upgrade", item.uid)
			return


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


func _refresh_offers() -> void:
	shop_offers.clear()
	for id in ["drone", "bot", "sniper", "blade", "guard"]:
		var card := CardData.get_card(id)
		shop_offers.append({"card_id": id, "cost": mini(int(card.cost), 2)})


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
		remove_child(screen)
		screen.free()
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
