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


func set_deck(uids: Array) -> bool:
	if uids.size() != DECK_SIZE:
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
	if deck.size() != DECK_SIZE:
		return false
	used_uids.clear()
	player_score = 0
	enemy_score = 0
	enemy_index = 0
	return true


func record_duel(uid: String, winner: StringName) -> Variant:
	if uid not in deck or uid in used_uids:
		return false
	used_uids.append(uid)
	enemy_index += 1
	if winner == &"player":
		player_score += 1
	elif winner == &"enemy":
		enemy_score += 1
	if player_score == 3:
		coins += 6
		consecutive_losses = 0
		help_buff = false
		if mission == 5:
			return &"champion"
		pending_reward = true
		return &"reward"
	if enemy_score == 3:
		hp = maxi(0, hp - 15)
		coins += 3
		consecutive_losses += 1
		help_buff = consecutive_losses >= 2
		return &"game_over" if hp == 0 else &"retry"
	return true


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
	return true


func to_dictionary() -> Dictionary:
	return {
		"hp": hp,
		"coins": coins,
		"mission": mission,
		"rng_seed": rng_seed,
		"collection": collection.duplicate(true),
		"deck": deck.duplicate(),
		"player_score": player_score,
		"enemy_score": enemy_score,
		"used_uids": used_uids.duplicate(),
		"enemy_index": enemy_index,
		"pending_reward": pending_reward,
		"consecutive_losses": consecutive_losses,
		"help_buff": help_buff,
	}


func from_dictionary(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var required := ["hp", "coins", "mission", "rng_seed", "collection", "deck", "player_score", "enemy_score", "used_uids", "enemy_index", "pending_reward", "consecutive_losses", "help_buff"]
	for key in required:
		if not data.has(key):
			return false
	if not data.collection is Array or not data.deck is Array or not data.used_uids is Array:
		return false
	if not data.pending_reward is bool or not data.help_buff is bool:
		return false
	for key in ["hp", "coins", "mission", "rng_seed", "player_score", "enemy_score", "enemy_index", "consecutive_losses"]:
		if not data[key] is float and not data[key] is int:
			return false
	if data.hp < 0 or data.hp > 100 or data.coins < 0 or data.mission < 1 or data.mission > 5:
		return false
	if data.player_score < 0 or data.player_score > 3 or data.enemy_score < 0 or data.enemy_score > 3 or data.enemy_index < 0 or data.enemy_index > DECK_SIZE or data.consecutive_losses < 0:
		return false
	var owned := {}
	var next_collection: Array[Dictionary] = []
	for item in data.collection:
		if not item is Dictionary or not item.has("uid") or not item.has("card_id") or not item.has("level"):
			return false
		if not item.uid is String or item.uid.is_empty() or owned.has(item.uid):
			return false
		if not item.card_id is String or item.card_id not in CARD_IDS:
			return false
		if (not item.level is float and not item.level is int) or item.level < 1 or item.level > 3:
			return false
		owned[item.uid] = true
		next_collection.append({"uid": item.uid, "card_id": item.card_id, "level": int(item.level)})
	if data.deck.size() != DECK_SIZE:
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

	hp = int(data.hp)
	coins = int(data.coins)
	mission = int(data.mission)
	rng_seed = int(data.rng_seed)
	collection = next_collection
	deck = next_deck
	player_score = int(data.player_score)
	enemy_score = int(data.enemy_score)
	used_uids = next_used
	enemy_index = int(data.enemy_index)
	pending_reward = data.pending_reward
	consecutive_losses = int(data.consecutive_losses)
	help_buff = data.help_buff
	return true
