class_name MissionData
extends RefCounted

const MISSIONS := [
	{"name": "Orientation Circuit", "location": "Hukum", "theme": "Tier 1 tutorial and basic counters", "enemy_deck": [
		{"card_id": "drone", "level": 1}, {"card_id": "bot", "level": 1}, {"card_id": "sniper", "level": 1}, {"card_id": "drone", "level": 1}, {"card_id": "bot", "level": 1},
	]},
	{"name": "Momentum Forum", "location": "FISIP", "theme": "Speed and initiative combos", "enemy_deck": [
		{"card_id": "drone", "level": 1}, {"card_id": "blade", "level": 1}, {"card_id": "drone", "level": 1}, {"card_id": "sniper", "level": 1}, {"card_id": "blade", "level": 1},
	]},
	{"name": "Fortress Seminar", "location": "Studi Islam", "theme": "High HP and defense", "enemy_deck": [
		{"card_id": "bot", "level": 2}, {"card_id": "guard", "level": 1}, {"card_id": "bot", "level": 1}, {"card_id": "guard", "level": 2}, {"card_id": "sniper", "level": 1},
	]},
	{"name": "Technique Lab", "location": "FTI", "theme": "Technique and strong skills", "enemy_deck": [
		{"card_id": "sniper", "level": 2}, {"card_id": "artillery", "level": 2}, {"card_id": "blade", "level": 2}, {"card_id": "guard", "level": 2}, {"card_id": "artillery", "level": 2},
	]},
	{"name": "Campus Championship", "location": "Lapangan Utama", "theme": "Balanced boss deck", "enemy_deck": [
		{"card_id": "titan", "level": 3}, {"card_id": "bomber", "level": 3}, {"card_id": "blade", "level": 2}, {"card_id": "guard", "level": 2}, {"card_id": "artillery", "level": 2},
	]},
]


static func get_mission(number: int) -> Dictionary:
	if number < 1 or number > MISSIONS.size():
		return {}
	return MISSIONS[number - 1].duplicate(true)
