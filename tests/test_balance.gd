extends "res://tests/test_base.gd"

# Properti keseimbangan v3. Tes ini mengunci ekonomi katalog 12 kartu:
# kartu mahal harus lebih kuat, kartu murah lebih efisien per koin, batas
# dominasi/beban mati mengikuti proporsi katalog lama, dan delapan hero inti
# tetap diuji tepat pada batas lamanya (2..5 dari 7 matchup).

const DuelEngine = preload("res://scripts/card_duel_engine.gd")
const CardDataScript = preload("res://scripts/card_data.gd")

# Katalog v2 berisi 8 hero dengan 7 matchup per kartu dan memakai kebijakan
# 2..5 kemenangan (2/7 .. 5/7). Empat kartu varian menambah matchup menjadi 11,
# jadi batasnya diskalakan dengan rasio yang sama:
#   min = ceil(2/7 * 11) = 4   max = floor(5/7 * 11) = 7
# Batas dihitung dari rasio, bukan ditulis 4 dan 7 langsung, supaya penambahan
# kartu berikutnya tidak diam-diam melonggarkan kebijakan.
const POLICY_MIN_RATIO := 2.0 / 7.0
const POLICY_MAX_RATIO := 5.0 / 7.0
# Delapan hero inti tetap memakai kebijakan lama tanpa penskalaan.
const CORE_IDS := ["drone", "bot", "sniper", "blade", "guard", "artillery", "titan", "bomber"]
const CORE_MAX_WINS := 5
const CORE_MIN_WINS := 2
const POWER_TOLERANCE := 0.9


func cards() -> Array:
	var result := []
	for card in CardDataScript.CARDS:
		result.append(card)
	return result


func core_cards() -> Array:
	var result := []
	for card in CardDataScript.CARDS:
		if card.id in CORE_IDS:
			result.append(card)
	return result


func neutral(card: Dictionary) -> float:
	return DuelEngine.calculate(card, 1, card, 1, null).score


func score(a: Dictionary, b: Dictionary) -> float:
	return DuelEngine.calculate(a, 1, b, 1, null).score


func wins(card: Dictionary, all_cards: Array) -> int:
	var total := 0
	for opponent in all_cards:
		if opponent.id == card.id:
			continue
		if score(card, opponent) > score(opponent, card):
			total += 1
	return total


func policy_min_wins(matchups: int) -> int:
	return ceili(POLICY_MIN_RATIO * matchups)


func policy_max_wins(matchups: int) -> int:
	return floori(POLICY_MAX_RATIO * matchups)


func test_catalog_has_twelve_unique_cards() -> void:
	var all_cards := cards()
	eq(all_cards.size(), 12, "katalog berisi 12 kartu")
	var ids := {}
	for card in all_cards:
		ids[card.id] = true
		check(card.type in [&"power", &"speed", &"technique"], "%s punya tipe valid" % card.id)
	eq(ids.size(), 12, "tidak ada id ganda")


func test_catalog_policy_scales_with_matchup_count() -> void:
	# Delapan kartu lama: 7 matchup -> 2..5 (kebijakan asli, tidak berubah).
	eq(policy_min_wins(7), CORE_MIN_WINS, "7 matchup menurunkan batas bawah 2")
	eq(policy_max_wins(7), CORE_MAX_WINS, "7 matchup menurunkan batas atas 5")
	# Katalog 12: 11 matchup -> 4..7.
	eq(policy_min_wins(11), 4, "11 matchup menaikkan batas bawah ke 4")
	eq(policy_max_wins(11), 7, "11 matchup menaikkan batas atas ke 7")


func test_stronger_cards_cost_more() -> void:
	var all_cards := cards()
	for a in all_cards:
		for b in all_cards:
			if a.cost >= b.cost:
				continue
			check(
				neutral(b) >= neutral(a) * POWER_TOLERANCE,
				"%s (cost %d, skor %.2f) harus minimal 90%% dari %s (cost %d, skor %.2f)" % [
					b.id, b.cost, neutral(b), a.id, a.cost, neutral(a)
				]
			)


func test_cheaper_cards_are_more_coin_efficient() -> void:
	var all_cards := cards()
	for a in all_cards:
		for b in all_cards:
			if a.cost >= b.cost:
				continue
			var value_a: float = neutral(a) / a.cost
			var value_b: float = neutral(b) / b.cost
			check(
				value_a >= value_b - 0.001,
				"%s (%.2f per koin) harus minimal seefisien %s (%.2f per koin)" % [
					a.id, value_a, b.id, value_b
				]
			)


func test_no_card_dominates_the_catalog() -> void:
	var all_cards := cards()
	var matchups: int = all_cards.size() - 1
	var ceiling: int = policy_max_wins(matchups)
	for card in all_cards:
		check(
			wins(card, all_cards) <= ceiling,
			"%s menang %d/%d matchup, maksimum %d" % [
				card.id, wins(card, all_cards), matchups, ceiling
			]
		)


func test_no_card_is_dead_weight() -> void:
	var all_cards := cards()
	var matchups: int = all_cards.size() - 1
	var floor_wins: int = policy_min_wins(matchups)
	for card in all_cards:
		check(
			wins(card, all_cards) >= floor_wins,
			"%s hanya menang %d/%d matchup, minimum %d" % [
				card.id, wins(card, all_cards), matchups, floor_wins
			]
		)


func test_core_eight_keep_the_original_two_to_five_bounds() -> void:
	# Empat kartu varian tidak boleh memindahkan ekonomi delapan hero inti:
	# batas lama diukur pada 7 matchup sesama hero inti (tanpa kartu varian).
	var all_core := core_cards()
	eq(all_core.size(), 8, "delapan hero inti hadir")
	for card in all_core:
		var total: int = wins(card, all_core)
		check(
			total >= CORE_MIN_WINS and total <= CORE_MAX_WINS,
			"%s menang %d/7 matchup inti, batas %d..%d" % [
				card.id, total, CORE_MIN_WINS, CORE_MAX_WINS
			]
		)


func test_prediction_never_lies() -> void:
	var all_cards := cards()
	for a in all_cards:
		for b in all_cards:
			if a.id == b.id:
				continue
			var player := {"card": a, "level": 1}
			var enemy := {"card": b, "level": 1}
			var prediction: StringName = DuelEngine.prediction(player, enemy)
			var player_score := score(a, b)
			var enemy_score := score(b, a)
			match prediction:
				&"advantageous":
					check(
						player_score * 0.95 > enemy_score * 1.05,
						"%s vs %s dilabeli UNGGUL tetapi bisa kalah pada variasi terburuk" % [a.id, b.id]
					)
				&"risky":
					check(
						player_score * 1.05 < enemy_score * 0.95,
						"%s vs %s dilabeli BERISIKO tetapi bisa menang pada variasi terbaik" % [a.id, b.id]
					)
				&"balanced":
					check(true, "seimbang")
