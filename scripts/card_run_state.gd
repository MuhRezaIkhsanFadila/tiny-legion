class_name CardRunState
extends RefCounted

const DECK_SIZE := 5
const CARD_IDS := ["drone", "bot", "sniper", "blade", "guard", "artillery", "titan", "bomber"]

var hp := 100
var coins := 8
var mission := 1
var collection: Array[Dictionary] = [
	{"uid": "starter-drone", "card_id": "drone", "level": 1},
	{"uid": "starter-bot", "card_id": "bot", "level": 1},
	{"uid": "starter-sniper", "card_id": "sniper", "level": 1},
]
var deck: Array[String] = []
var deck_slots := DECK_SIZE
var used_uids: Array[String] = []
var player_score := 0
var enemy_score := 0
var enemy_index := 0
var consecutive_losses := 0
var help_buff := false
var pending_reward := false
var rng_seed := 0
var next_uid := 4
var lifecycle := &"deck"


func add_card(card_id: String, level: Variant = 1) -> Dictionary:
	if card_id not in CARD_IDS or not level is int or level < 1 or level > 3:
		return {}
	var item := {"uid": "card-%d" % next_uid, "card_id": card_id, "level": level}
	next_uid += 1
	collection.append(item)
	return item.duplicate()


func set_deck(uids: Array) -> bool:
	if lifecycle not in [&"deck", &"retry"] or pending_reward or uids.size() != DECK_SIZE:
		return false
	var owned := {}
	for item in collection:
		owned[item.uid] = true
	var next_deck: Array[String] = []
	for uid in uids:
		if not uid is String or uid in next_deck or not owned.has(uid):
			return false
		next_deck.append(uid)
	deck = next_deck
	return true


func start_mission() -> bool:
	if lifecycle not in [&"deck", &"retry"] or pending_reward or deck.size() != DECK_SIZE:
		return false
	used_uids.clear()
	player_score = 0
	enemy_score = 0
	enemy_index = 0
	lifecycle = &"active"
	return true


func record_duel(uid: String, winner: StringName) -> Variant:
	if lifecycle != &"active" or winner not in [&"player", &"enemy", &"draw"] or uid not in deck or uid in used_uids:
		return false
	used_uids.append(uid)
	enemy_index += 1
	if winner == &"player":
		player_score += 1
	elif winner == &"enemy":
		enemy_score += 1
	if player_score == 3:
		return _resolve_win()
	if enemy_score == 3:
		return _resolve_loss()
	if enemy_index == DECK_SIZE:
		return _resolve_win() if player_score > enemy_score else _resolve_loss()
	return true


func _resolve_win() -> StringName:
	coins += 6
	consecutive_losses = 0
	help_buff = false
	if mission == 5:
		lifecycle = &"champion"
		return &"champion"
	pending_reward = true
	lifecycle = &"reward"
	return &"reward"


func _resolve_loss() -> StringName:
	hp = maxi(0, hp - 15)
	coins += 3
	consecutive_losses += 1
	help_buff = consecutive_losses >= 2
	lifecycle = &"game_over" if hp == 0 else &"retry"
	return lifecycle


func apply_reward(choice: StringName, uid := "") -> bool:
	if not pending_reward:
		return false
	if choice == &"upgrade":
		var found := false
		for item in collection:
			if item.uid == uid and item.level < 3:
				item.level += 1
				found = true
				break
		if not found:
			return false
	elif choice == &"coins":
		coins += 4
	elif choice == &"heal":
		hp = mini(100, hp + 15)
	else:
		return false
	pending_reward = false
	mission += 1
	player_score = 0
	enemy_score = 0
	enemy_index = 0
	used_uids.clear()
	lifecycle = &"deck"
	return true


func to_dictionary() -> Dictionary:
	var saved_collection := collection.duplicate(true)
	for item in saved_collection:
		item.level = str(item.level)
	return {
		"hp": str(hp),
		"coins": str(coins),
		"mission": str(mission),
		"rng_seed": str(rng_seed),
		"collection": saved_collection,
		"deck": deck.duplicate(),
		"player_score": str(player_score),
		"enemy_score": str(enemy_score),
		"used_uids": used_uids.duplicate(),
		"enemy_index": str(enemy_index),
		"pending_reward": pending_reward,
		"consecutive_losses": str(consecutive_losses),
		"help_buff": help_buff,
		"next_uid": str(next_uid),
		"lifecycle": String(lifecycle),
	}


func from_dictionary(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var required := ["hp", "coins", "mission", "rng_seed", "collection", "deck", "player_score", "enemy_score", "used_uids", "enemy_index", "pending_reward", "consecutive_losses", "help_buff", "next_uid", "lifecycle"]
	for key in required:
		if not data.has(key):
			return false
	if not data.collection is Array or not data.deck is Array or not data.used_uids is Array:
		return false
	if not data.pending_reward is bool or not data.help_buff is bool or not data.lifecycle is String:
		return false
	var numbers := {}
	for key in ["hp", "coins", "mission", "rng_seed", "player_score", "enemy_score", "enemy_index", "consecutive_losses", "next_uid"]:
		var parsed = _strict_int(data[key])
		if parsed == null:
			return false
		numbers[key] = parsed
	if numbers.hp < 0 or numbers.hp > 100 or numbers.coins < 0 or numbers.mission < 1 or numbers.mission > 5:
		return false
	if numbers.player_score < 0 or numbers.player_score > 3 or numbers.enemy_score < 0 or numbers.enemy_score > 3 or numbers.enemy_index < 0 or numbers.enemy_index > DECK_SIZE or numbers.consecutive_losses < 0 or numbers.next_uid < 4:
		return false
	var owned := {}
	var highest_uid := 3
	var starters := {
		"starter-drone": "drone",
		"starter-bot": "bot",
		"starter-sniper": "sniper",
	}
	var found_starters := {}
	var next_collection: Array[Dictionary] = []
	for item in data.collection:
		if not item is Dictionary or not item.has("uid") or not item.has("card_id") or not item.has("level"):
			return false
		if not item.uid is String or item.uid.is_empty() or owned.has(item.uid):
			return false
		if item.uid in ["starter-drone", "starter-bot", "starter-sniper"]:
			if item.card_id != starters[item.uid]:
				return false
			found_starters[item.uid] = true
		elif item.uid.begins_with("card-"):
			var suffix: String = item.uid.trim_prefix("card-")
			var parsed_suffix = _strict_int(suffix)
			if parsed_suffix == null or parsed_suffix < 4 or "card-%d" % parsed_suffix != item.uid:
				return false
			highest_uid = maxi(highest_uid, parsed_suffix)
		else:
			return false
		if not item.card_id is String or item.card_id not in CARD_IDS:
			return false
		var item_level = _strict_int(item.level)
		if item_level == null or item_level < 1 or item_level > 3:
			return false
		owned[item.uid] = true
		next_collection.append({"uid": item.uid, "card_id": item.card_id, "level": item_level})
	if found_starters.size() != starters.size():
		return false
	if numbers.next_uid <= highest_uid:
		return false
	var next_deck: Array[String] = []
	for uid in data.deck:
		if not uid is String or uid in next_deck or not owned.has(uid):
			return false
		next_deck.append(uid)
	var next_used: Array[String] = []
	for uid in data.used_uids:
		if not uid is String or uid in next_used or uid not in next_deck:
			return false
		next_used.append(uid)
	if numbers.enemy_index != next_used.size() or numbers.player_score + numbers.enemy_score > numbers.enemy_index:
		return false
	if numbers.player_score >= 3 and numbers.enemy_score >= 3:
		return false
	var phase: String = data.lifecycle
	if phase not in ["deck", "active", "reward", "retry", "champion", "game_over"]:
		return false
	if (phase == "deck" and data.deck.size() not in [0, DECK_SIZE]) or (phase != "deck" and data.deck.size() != DECK_SIZE):
		return false
	if data.pending_reward != (phase == "reward"):
		return false
	if data.help_buff != (numbers.consecutive_losses >= 2):
		return false
	match phase:
		"deck":
			if numbers.player_score != 0 or numbers.enemy_score != 0 or numbers.enemy_index != 0 or not next_used.is_empty():
				return false
		"active":
			if numbers.player_score >= 3 or numbers.enemy_score >= 3 or numbers.enemy_index >= DECK_SIZE:
				return false
		"reward":
			var player_won: bool = numbers.player_score == 3 or (numbers.enemy_index == DECK_SIZE and numbers.player_score > numbers.enemy_score)
			if not player_won or numbers.enemy_score >= 3 or numbers.mission >= 5:
				return false
		"retry":
			var player_lost: bool = numbers.enemy_score == 3 or (numbers.enemy_index == DECK_SIZE and numbers.player_score <= numbers.enemy_score)
			if not player_lost or numbers.player_score >= 3 or numbers.hp <= 0:
				return false
		"champion":
			var player_won: bool = numbers.player_score == 3 or (numbers.enemy_index == DECK_SIZE and numbers.player_score > numbers.enemy_score)
			if numbers.mission != 5 or not player_won or numbers.enemy_score >= 3:
				return false
		"game_over":
			var player_lost: bool = numbers.enemy_score == 3 or (numbers.enemy_index == DECK_SIZE and numbers.player_score <= numbers.enemy_score)
			if numbers.hp != 0 or not player_lost or numbers.player_score >= 3:
				return false

	hp = numbers.hp
	coins = numbers.coins
	mission = numbers.mission
	rng_seed = numbers.rng_seed
	collection = next_collection
	deck = next_deck
	player_score = numbers.player_score
	enemy_score = numbers.enemy_score
	used_uids = next_used
	enemy_index = numbers.enemy_index
	pending_reward = data.pending_reward
	consecutive_losses = numbers.consecutive_losses
	help_buff = data.help_buff
	next_uid = numbers.next_uid
	lifecycle = StringName(data.lifecycle)
	return true


func _strict_int(value: Variant) -> Variant:
	if value is int:
		return value
	if value is String and value.is_valid_int() and str(value.to_int()) == value:
		return value.to_int()
	return null
