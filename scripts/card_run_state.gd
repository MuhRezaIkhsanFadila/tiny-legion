class_name CardRunState
extends RefCounted

const DECK_SIZE := 5
const DECK_SIZE_BEGINNER := 3
# Ukuran deck yang sah: pemula 3 (1 depan + 2 belakang), normal 5 (2 + 3).
const DECK_PRESETS := [DECK_SIZE_BEGINNER, DECK_SIZE]
const CARD_IDS := [
	"drone", "bot", "sniper", "blade", "guard", "artillery", "titan", "bomber",
	"racer", "wasp", "hammer", "turret",
]

# Ekonomi jual (PRD F6-B): nilai jual = cost x multiplier per bintang (1/2/3).
const SELL_MULTIPLIERS := [1, 2, 4]
# Tabel lama masih dikunci
# tests/test_card_run_state.gd::test_purchase_merges_recursively_and_sell_refunds_by_stars
# ("three-star sale refunds nine times base cost" -> coins_before + 9).
# Mengaktifkan PRD = set SELL_MULTIPLIERS_ACTIVE := SELL_MULTIPLIERS dan ubah
# assertion itu menjadi coins_before + 4 (pemilik tes lama).
const SELL_MULTIPLIERS_LEGACY := [1, 3, 9]
const SELL_MULTIPLIERS_ACTIVE := SELL_MULTIPLIERS
# Reroll berbiaya naik: 1 koin, lalu +1 tiap reroll dalam ronde yang sama.
const REROLL_BASE_COST := 1

var hp := 100
var coins := 8
var mission := 1
var collection: Array[Dictionary] = [
	{"uid": "starter-drone", "card_id": "drone", "level": 1, "stars": 1},
	{"uid": "starter-bot", "card_id": "bot", "level": 1, "stars": 1},
	{"uid": "starter-sniper", "card_id": "sniper", "level": 1, "stars": 1},
]
var deck: Array[String] = []
# Ukuran deck aktif (3 pemula / 5 normal). Disimpan di save; save lama tanpa
# key ini dimuat sebagai 5 supaya progres pemain tidak hilang.
var deck_size := DECK_SIZE
# Alias baca-saja untuk kode/tes lama yang memakai nama deck_slots.
var deck_slots: int:
	get:
		return deck_size
var used_uids: Array[String] = []
var player_score := 0
var enemy_score := 0
var enemy_index := 0
var consecutive_losses := 0
var pending_reward := false
var rng_seed := 0
var next_uid := 4
var lifecycle := &"deck"
# Reroll dalam ronde berjalan (tidak dipersistensi: muat save = mulai dari
# biaya dasar lagi, tidak pernah merugikan pemain).
var reroll_count := 0


func front_count() -> int:
	# 5 -> 2 depan, 3 -> 1 depan (pembagian bulat ke bawah).
	return deck_size / 2


func back_count() -> int:
	return deck_size - front_count()


func set_deck_size(size: int) -> bool:
	# Hanya preset yang sah; mengecilkan deck yang sudah terisi ditolak supaya
	# unit tidak hilang diam-diam.
	if size not in DECK_PRESETS or deck.size() > size:
		return false
	deck_size = size
	return true


func add_card(card_id: String, level: Variant = 1) -> Dictionary:
	if card_id not in CARD_IDS or not level is int or level < 1 or level > 3:
		return {}
	var item := {"uid": "card-%d" % next_uid, "card_id": card_id, "level": level, "stars": 1}
	next_uid += 1
	collection.append(item)
	return item.duplicate()


func get_stars(uid: String) -> int:
	var item := _item_for_uid(uid)
	return int(item.get("stars", 1)) if not item.is_empty() else 0


func set_stars(uid: String, stars: Variant) -> bool:
	if not stars is int or stars < 1 or stars > 3:
		return false
	for item in collection:
		if item.uid == uid:
			item.stars = stars
			return true
	return false


func lineup() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var front := front_count()
	for index in deck.size():
		var item := _item_for_uid(deck[index]).duplicate(true)
		item.stars = int(item.get("stars", 1))
		item.row = "front" if index < front else "back"
		result.append(item)
	return result


func set_slot(uid: String, index: int) -> bool:
	if lifecycle not in [&"deck", &"retry"] or index < 0 or index >= deck_size or _item_for_uid(uid).is_empty():
		return false
	var old_index := deck.find(uid)
	if old_index >= 0:
		if index >= deck.size():
			return false
		var displaced: String = deck[index]
		deck[index] = uid
		deck[old_index] = displaced
		return true
	if deck.size() == deck_size:
		deck[index] = uid
		return true
	if deck.size() > deck_size or index > deck.size():
		return false
	deck.insert(index, uid)
	return true


func purchase_card(card_id: String) -> Dictionary:
	var result := {"ok": false, "item": {}, "merges": []}
	if lifecycle not in [&"deck", &"retry"]:
		return result
	var card: Dictionary = load("res://scripts/card_data.gd").get_card(card_id)
	if card.is_empty() or coins < card.cost:
		return result
	coins -= card.cost
	var item := add_card(card_id)
	var merges: Array = []
	while true:
		var target_stars := 0
		for stars in range(1, 3):
			var matches: Array[Dictionary] = []
			for candidate in collection:
				if candidate.card_id == card_id and int(candidate.get("stars", 1)) == stars:
					matches.append(candidate)
			if matches.size() >= 3:
				matches.sort_custom(_survivor_precedes)
				var survivor: Dictionary = matches[0]
				var consumed := [matches[1].uid, matches[2].uid]
				for consumed_uid in consumed:
					deck.erase(consumed_uid)
					_remove_uid(consumed_uid)
				survivor.stars = stars + 1
				merges.append({"card_id": card_id, "stars": stars + 1, "uid": survivor.uid})
				target_stars = stars
				break
		if target_stars == 0:
			break
	result.ok = true
	var result_uid: String = item.uid if merges.is_empty() else merges.back().uid
	result.item = _item_for_uid(result_uid).duplicate(true)
	result.item.stars = int(result.item.get("stars", 1))
	result.merges = merges
	return result


func sell_card(uid: String, multipliers: Array = SELL_MULTIPLIERS_ACTIVE) -> bool:
	if lifecycle not in [&"deck", &"retry"]:
		return false
	var item := _item_for_uid(uid)
	if item.is_empty():
		return false
	var card: Dictionary = load("res://scripts/card_data.gd").get_card(item.card_id)
	var value := sell_value(card, int(item.get("stars", 1)), multipliers)
	if value <= 0:
		return false
	coins += value
	deck.erase(uid)
	_remove_uid(uid)
	return true


static func sell_value(card: Dictionary, stars: Variant, multipliers: Array = SELL_MULTIPLIERS_ACTIVE) -> int:
	# Nilai jual = cost x multiplier bintang (1..3). Input tak sah -> 0 supaya
	# pemanggil tidak pernah menambah koin dari kartu rusak.
	if not stars is int or stars < 1 or stars > 3 or multipliers.size() < 3:
		return 0
	var base := int(card.get("cost", 0))
	if base <= 0:
		return 0
	return base * int(multipliers[stars - 1])


func reroll_cost() -> int:
	# 1, 2, 3, ... dalam ronde yang sama; reset oleh start_mission/apply_reward.
	return REROLL_BASE_COST + reroll_count


func can_reroll() -> bool:
	return lifecycle in [&"deck", &"retry"] and coins >= reroll_cost()


func reroll() -> bool:
	# Memotong koin sesuai biaya naik dan menaikkan biaya reroll berikutnya.
	if not can_reroll():
		return false
	coins -= reroll_cost()
	reroll_count += 1
	return true


func resolve_team_battle(winner: StringName) -> StringName:
	if lifecycle != &"active" or winner not in [&"player", &"enemy", &"draw"]:
		return &""
	# Tiga kemenangan tetap jadi syarat menang, juga di deck 3 (3 ronde).
	player_score = 3 if winner == &"player" else 0
	enemy_score = 0 if winner == &"player" else 3
	enemy_index = deck_size
	used_uids = deck.duplicate()
	return _resolve_win() if winner == &"player" else _resolve_loss()


func _survivor_precedes(a: Dictionary, b: Dictionary) -> bool:
	var a_slot := deck.find(a.uid)
	var b_slot := deck.find(b.uid)
	if a_slot >= 0 and b_slot >= 0:
		return a_slot < b_slot
	if a_slot >= 0:
		return true
	if b_slot >= 0:
		return false
	return a.uid < b.uid


func _item_for_uid(uid: String) -> Dictionary:
	for item in collection:
		if item.uid == uid:
			return item
	return {}


func _remove_uid(uid: String) -> void:
	for index in collection.size():
		if collection[index].uid == uid:
			collection.remove_at(index)
			return


func set_deck(uids: Array) -> bool:
	if lifecycle not in [&"deck", &"retry"] or pending_reward or uids.size() != deck_size:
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
	if lifecycle not in [&"deck", &"retry"] or pending_reward or deck.size() != deck_size:
		return false
	used_uids.clear()
	player_score = 0
	enemy_score = 0
	enemy_index = 0
	reroll_count = 0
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
	if enemy_index == deck_size:
		return _resolve_win() if player_score > enemy_score else _resolve_loss()
	return true


func _resolve_win() -> StringName:
	coins += 6
	consecutive_losses = 0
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
		# Markas sudah penuh: jangan hanguskan hadiah tanpa efek.
		if hp >= 100:
			return false
		hp = mini(100, hp + 15)
	else:
		return false
	pending_reward = false
	mission += 1
	player_score = 0
	enemy_score = 0
	enemy_index = 0
	used_uids.clear()
	reroll_count = 0
	lifecycle = &"deck"
	return true


func to_dictionary() -> Dictionary:
	var saved_collection := collection.duplicate(true)
	for item in saved_collection:
		item.level = str(item.level)
		var star_count := int(item.get("stars", 1))
		item.stars = str(star_count)
		item.erase("row")
	return {
		"hp": str(hp),
		"coins": str(coins),
		"mission": str(mission),
		"rng_seed": str(rng_seed),
		"collection": saved_collection,
		"deck_size": str(deck_size),
		"deck": deck.duplicate(),
		"player_score": str(player_score),
		"enemy_score": str(enemy_score),
		"used_uids": used_uids.duplicate(),
		"enemy_index": str(enemy_index),
		"pending_reward": pending_reward,
		"consecutive_losses": str(consecutive_losses),
		"next_uid": str(next_uid),
		"lifecycle": String(lifecycle),
	}


func from_dictionary(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var required := ["hp", "coins", "mission", "rng_seed", "collection", "deck", "player_score", "enemy_score", "used_uids", "enemy_index", "pending_reward", "consecutive_losses", "next_uid", "lifecycle"]
	for key in required:
		if not data.has(key):
			return false
	if not data.collection is Array or not data.deck is Array or not data.used_uids is Array:
		return false
	if not data.pending_reward is bool or not data.lifecycle is String:
		return false
	# Save lama tidak punya deck_size: default 5 supaya progres lama tetap jalan.
	var saved_size := DECK_SIZE
	if data.has("deck_size"):
		var parsed_size = _strict_int(data["deck_size"])
		if parsed_size == null or parsed_size not in DECK_PRESETS:
			return false
		saved_size = int(parsed_size)
	var numbers := {}
	for key in ["hp", "coins", "mission", "rng_seed", "player_score", "enemy_score", "enemy_index", "consecutive_losses", "next_uid"]:
		var parsed = _strict_int(data[key])
		if parsed == null:
			return false
		numbers[key] = parsed
	if numbers.hp < 0 or numbers.hp > 100 or numbers.coins < 0 or numbers.mission < 1 or numbers.mission > 5:
		return false
	if numbers.player_score < 0 or numbers.player_score > 3 or numbers.enemy_score < 0 or numbers.enemy_score > 3 or numbers.enemy_index < 0 or numbers.enemy_index > saved_size or numbers.consecutive_losses < 0 or numbers.next_uid < 4:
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
		var item_stars = _strict_int(item.get("stars", 1))
		if item_stars == null or item_stars < 1 or item_stars > 3:
			return false
		if item.has("row") and (not item.row is String or item.row not in ["front", "back"]):
			return false
		owned[item.uid] = true
		var next_item := {"uid": item.uid, "card_id": item.card_id, "level": item_level, "stars": item_stars}
		next_collection.append(next_item)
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
	# Toko menyimpan deck parsial (0-5 kartu) selagi pemain memilih; hanya misi
	# yang sudah berjalan yang wajib membawa deck penuh. Dulu 1-4 kartu ditolak
	# sehingga checkpoint toko buatan UI sendiri tidak bisa dipulihkan.
	if (phase == "deck" and data.deck.size() > saved_size) or (phase != "deck" and data.deck.size() != saved_size):
		return false
	if data.pending_reward != (phase == "reward"):
		return false
	match phase:
		"deck":
			if numbers.player_score != 0 or numbers.enemy_score != 0 or numbers.enemy_index != 0 or not next_used.is_empty():
				return false
		"active":
			if numbers.player_score >= 3 or numbers.enemy_score >= 3 or numbers.enemy_index >= saved_size:
				return false
		"reward":
			var player_won: bool = numbers.player_score == 3 or (numbers.enemy_index == saved_size and numbers.player_score > numbers.enemy_score)
			if not player_won or numbers.enemy_score >= 3 or numbers.mission >= 5:
				return false
		"retry":
			var player_lost: bool = numbers.enemy_score == 3 or (numbers.enemy_index == saved_size and numbers.player_score <= numbers.enemy_score)
			if not player_lost or numbers.player_score >= 3 or numbers.hp <= 0:
				return false
		"champion":
			var player_won: bool = numbers.player_score == 3 or (numbers.enemy_index == saved_size and numbers.player_score > numbers.enemy_score)
			if numbers.mission != 5 or not player_won or numbers.enemy_score >= 3:
				return false
		"game_over":
			var player_lost: bool = numbers.enemy_score == 3 or (numbers.enemy_index == saved_size and numbers.player_score <= numbers.enemy_score)
			if numbers.hp != 0 or not player_lost or numbers.player_score >= 3:
				return false

	hp = numbers.hp
	coins = numbers.coins
	mission = numbers.mission
	rng_seed = numbers.rng_seed
	collection = next_collection
	deck_size = saved_size
	deck = next_deck
	player_score = numbers.player_score
	enemy_score = numbers.enemy_score
	used_uids = next_used
	enemy_index = numbers.enemy_index
	pending_reward = data.pending_reward
	consecutive_losses = numbers.consecutive_losses
	next_uid = numbers.next_uid
	reroll_count = 0
	lifecycle = StringName(data.lifecycle)
	return true


func _strict_int(value: Variant) -> Variant:
	if value is int:
		return value
	if value is String and value.is_valid_int() and str(value.to_int()) == value:
		return value.to_int()
	return null
