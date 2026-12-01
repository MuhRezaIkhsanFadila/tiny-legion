class_name MissionData
extends RefCounted

# Tiap deck misi minimal 6 kartu unik:
#   enemy_deck = lineup tempur 5 kartu (urutan = ronde; aturan combat 5v5 tetap),
#   reserve    = cadangan rotasi supaya variasi deck misi lebih kaya.
# Misi 4 dan 5 wajib memakai minimal dua tipe dan dua elemen berbeda.
const MISSIONS := [
	{"name": "Orientation Circuit", "location": "Hukum", "theme": "Tier 1 tutorial and basic counters", "enemy_deck": [
		{"card_id": "drone", "level": 1}, {"card_id": "bot", "level": 1}, {"card_id": "sniper", "level": 1}, {"card_id": "drone", "level": 1}, {"card_id": "bot", "level": 1},
	], "reserve": [
		{"card_id": "racer", "level": 1}, {"card_id": "wasp", "level": 1}, {"card_id": "blade", "level": 1},
	]},
	{"name": "Tempo Forum", "location": "FISIP", "theme": "Speed and initiative combos", "enemy_deck": [
		{"card_id": "drone", "level": 1}, {"card_id": "blade", "level": 1}, {"card_id": "drone", "level": 1}, {"card_id": "sniper", "level": 1}, {"card_id": "blade", "level": 1},
	], "reserve": [
		{"card_id": "racer", "level": 1}, {"card_id": "wasp", "level": 1}, {"card_id": "artillery", "level": 1},
	]},
	{"name": "Fortress Seminar", "location": "Studi Islam", "theme": "High HP and defense", "enemy_deck": [
		{"card_id": "bot", "level": 2}, {"card_id": "guard", "level": 1}, {"card_id": "bot", "level": 1}, {"card_id": "guard", "level": 2}, {"card_id": "sniper", "level": 1},
	], "reserve": [
		{"card_id": "hammer", "level": 1}, {"card_id": "titan", "level": 1}, {"card_id": "artillery", "level": 2},
	]},
	{"name": "Technique Lab", "location": "FTI", "theme": "Technique and strong skills", "enemy_deck": [
		{"card_id": "turret", "level": 2}, {"card_id": "wasp", "level": 2}, {"card_id": "artillery", "level": 2}, {"card_id": "sniper", "level": 2}, {"card_id": "guard", "level": 2},
	], "reserve": [
		{"card_id": "hammer", "level": 2}, {"card_id": "racer", "level": 2},
	]},
	{"name": "Campus Championship", "location": "Lapangan Utama", "theme": "Balanced boss deck", "enemy_deck": [
		{"card_id": "titan", "level": 3}, {"card_id": "bomber", "level": 3}, {"card_id": "hammer", "level": 3}, {"card_id": "turret", "level": 2}, {"card_id": "guard", "level": 2},
	], "reserve": [
		{"card_id": "blade", "level": 3}, {"card_id": "artillery", "level": 3},
	]},
]


static func get_mission(number: int) -> Dictionary:
	if number < 1 or number > MISSIONS.size():
		return {}
	return MISSIONS[number - 1].duplicate(true)


static func full_deck(number: int) -> Array:
	# Deck misi penuh: lineup tempur 5 kartu + cadangan rotasi.
	var mission := get_mission(number)
	if mission.is_empty():
		return []
	var entries: Array = []
	entries.append_array(mission.get("enemy_deck", []))
	entries.append_array(mission.get("reserve", []))
	return entries


static func unique_card_ids(number: int) -> Array:
	# ID kartu unik dalam deck misi (lineup + cadangan), urutan stabil.
	var ids: Array = []
	for entry in full_deck(number):
		var card_id := str(entry.get("card_id", ""))
		if card_id != "" and card_id not in ids:
			ids.append(card_id)
	return ids
