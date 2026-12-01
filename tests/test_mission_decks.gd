extends "res://tests/test_base.gd"

const Missions = preload("res://scripts/mission_data.gd")
const CardDataScript = preload("res://scripts/card_data.gd")

# Variasi deck lawan (PRD F6-B): tiap deck misi minimal 6 kartu unik, misi 4 dan
# 5 minimal dua tipe dan dua elemen, semua ID ada di katalog CardData.
# Lineup tempur tetap 5 kartu supaya aturan combat 5v5 tidak berubah.


func test_mission_count_stays_five() -> void:
	eq(Missions.MISSIONS.size(), 5, "jumlah misi tetap lima")


func test_every_mission_deck_has_at_least_six_unique_cards() -> void:
	for number in range(1, 6):
		var ids: Array = Missions.unique_card_ids(number)
		check(ids.size() >= 6, "misi %d punya minimal 6 kartu unik (punya %d)" % [number, ids.size()])
		var seen := {}
		for card_id in ids:
			seen[card_id] = true
		eq(seen.size(), ids.size(), "misi %d tidak punya ID ganda" % number)


func test_active_enemy_lineup_stays_five_for_combat() -> void:
	for number in range(1, 6):
		var mission: Dictionary = Missions.get_mission(number)
		eq(mission.enemy_deck.size(), 5, "misi %d lineup tempur tetap lima" % number)
		check(mission.reserve.size() >= 1, "misi %d punya cadangan rotasi" % number)


func test_all_deck_card_ids_exist_in_card_data() -> void:
	for number in range(1, 6):
		for entry in Missions.full_deck(number):
			check(not CardDataScript.get_card(str(entry.card_id)).is_empty(), "misi %d: id %s ada di CardData" % [number, entry.card_id])


func test_all_deck_levels_are_within_catalog_range() -> void:
	for number in range(1, 6):
		for entry in Missions.full_deck(number):
			check(int(entry.level) >= 1 and int(entry.level) <= 3, "misi %d: level %d sah untuk %s" % [number, int(entry.level), entry.card_id])


func test_late_missions_mix_at_least_two_types_and_two_elements() -> void:
	for number in [4, 5]:
		var types := {}
		var elements := {}
		for entry in Missions.full_deck(number):
			var card: Dictionary = CardDataScript.get_card(str(entry.card_id))
			types[card.get("type", "")] = true
			elements[card.get("element", "")] = true
		check(types.size() >= 2, "misi %d memakai minimal dua tipe (punya %d)" % [number, types.size()])
		check(elements.size() >= 2, "misi %d memakai minimal dua elemen (punya %d)" % [number, elements.size()])


func test_full_deck_is_lineup_plus_reserve_without_duplicate_entries() -> void:
	for number in range(1, 6):
		var mission: Dictionary = Missions.get_mission(number)
		eq(
			Missions.full_deck(number).size(),
			mission.enemy_deck.size() + mission.reserve.size(),
			"misi %d: deck penuh = lineup + cadangan" % number
		)


func test_get_mission_returns_isolated_copy() -> void:
	var mission: Dictionary = Missions.get_mission(5)
	mission.enemy_deck[0].card_id = "drone"
	mission.reserve.clear()
	eq(Missions.get_mission(5).enemy_deck[0].card_id, "titan", "mengubah salinan tidak merusak data asli")
	check(Missions.get_mission(5).reserve.size() >= 1, "cadangan asli tetap utuh")
	eq(Missions.unique_card_ids(0), [], "misi di luar rentang tidak punya deck")
