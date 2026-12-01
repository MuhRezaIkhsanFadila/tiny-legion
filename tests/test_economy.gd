extends "res://tests/test_base.gd"

const RunState = preload("res://scripts/card_run_state.gd")
const CardDataScript = preload("res://scripts/card_data.gd")

# Ekonomi PRD F6-B:
#   - nilai jual = cost x [1, 2, 4] untuk bintang 1/2/3,
#   - reroll berbiaya naik 1 koin per pemakaian dalam ronde yang sama.
# Jalur jual default sengaja memakai tabel aktif (legacy [1, 3, 9]) selama
# tests/test_card_run_state.gd::test_purchase_merges_recursively_and_sell_refunds_by_stars
# masih mengunci +9; tes di bawah mengunci perilaku PRD lewat parameter eksplisit.


func _state():
	var state = RunState.new()
	state.add_card("blade")
	state.add_card("guard")
	return state


func _ready_state():
	var state = _state()
	state.set_deck(["starter-drone", "starter-bot", "starter-sniper", "card-4", "card-5"])
	return state


func test_sell_multiplier_tables_declare_prd_and_legacy_values() -> void:
	eq(RunState.SELL_MULTIPLIERS, [1, 2, 4], "tabel PRD: cost x [1, 2, 4] per bintang")
	eq(RunState.SELL_MULTIPLIERS_LEGACY, [1, 3, 9], "tabel lama tetap tersedia untuk kompatibilitas")
	eq(RunState.SELL_MULTIPLIERS.size(), 3, "tabel jual mencakup tiga tingkat bintang")


func test_sell_value_uses_prd_multipliers_for_each_star_tier() -> void:
	var blade: Dictionary = CardDataScript.get_card("blade")
	eq(RunState.sell_value(blade, 1, RunState.SELL_MULTIPLIERS), 3, "bintang 1 = cost x 1")
	eq(RunState.sell_value(blade, 2, RunState.SELL_MULTIPLIERS), 6, "bintang 2 = cost x 2")
	eq(RunState.sell_value(blade, 3, RunState.SELL_MULTIPLIERS), 12, "bintang 3 = cost x 4")
	var guard: Dictionary = CardDataScript.get_card("guard")
	eq(RunState.sell_value(guard, 3, RunState.SELL_MULTIPLIERS), 16, "guard bintang 3 = 4 x cost 4")


func test_sell_value_rejects_invalid_stars_and_cards() -> void:
	var drone: Dictionary = CardDataScript.get_card("drone")
	eq(RunState.sell_value(drone, 0, RunState.SELL_MULTIPLIERS), 0, "bintang 0 tidak bernilai")
	eq(RunState.sell_value(drone, 4, RunState.SELL_MULTIPLIERS), 0, "bintang 4 tidak bernilai")
	eq(RunState.sell_value({}, 1, RunState.SELL_MULTIPLIERS), 0, "kartu kosong tidak bernilai")


func test_sell_card_defaults_to_active_table_and_accepts_prd_opt_in() -> void:
	var legacy = _state()
	legacy.set_stars("card-4", 3)
	var before: int = legacy.coins
	check(legacy.sell_card("card-4"), "jual bintang 3 memakai tabel aktif")
	eq(legacy.coins, before + RunState.sell_value(CardDataScript.get_card("blade"), 3), "koin mengikuti tabel aktif")

	var prd = _state()
	prd.set_stars("card-4", 3)
	var coins_before: int = prd.coins
	check(prd.sell_card("card-4", RunState.SELL_MULTIPLIERS), "jual bintang 3 dengan tabel PRD")
	eq(prd.coins, coins_before + 12, "bintang 3 PRD = 4 x cost 3")
	eq(prd.deck, [], "kartu terjual keluar dari lineup")
	check(not prd.sell_card("card-4", RunState.SELL_MULTIPLIERS), "UID terjual tidak bisa dijual dua kali")


func test_reroll_cost_climbs_by_one_per_reroll_in_same_round() -> void:
	var state = _ready_state()
	eq(state.reroll_cost(), 1, "reroll pertama 1 koin")
	check(state.can_reroll(), "koin awal cukup untuk reroll")
	check(state.reroll(), "reroll pertama dibayar")
	eq(state.coins, 7, "koin terpotong 1")
	eq(state.reroll_cost(), 2, "reroll kedua 2 koin")
	check(state.reroll(), "reroll kedua dibayar")
	eq(state.coins, 5, "koin terpotong 2 lagi")
	eq(state.reroll_count, 2, "dua reroll tercatat dalam ronde")


func test_reroll_cost_resets_on_new_round_and_after_reward() -> void:
	var state = _ready_state()
	check(state.reroll(), "reroll pertama")
	check(state.reroll(), "reroll kedua")
	eq(state.reroll_cost(), 3, "biaya naik ke 3 dalam ronde yang sama")
	check(state.start_mission(), "misi dimulai")
	eq(state.reroll_count, 0, "ronde baru mereset hitungan reroll")
	eq(state.reroll_cost(), 1, "biaya kembali 1 di ronde baru")
	check(not state.can_reroll(), "reroll ditolak saat misi aktif")
	for uid in ["starter-drone", "starter-bot", "starter-sniper"]:
		state.record_duel(uid, &"player")
	check(state.pending_reward, "misi menang menunggu hadiah")
	check(state.apply_reward(&"coins"), "hadiah koin diterapkan")
	eq(state.mission, 2, "misi berganti")
	eq(state.reroll_count, 0, "misi berganti mereset hitungan reroll")
	eq(state.reroll_cost(), 1, "biaya reroll misi berikutnya kembali 1")


func test_can_reroll_requires_enough_coins() -> void:
	var state = RunState.new()
	state.coins = 0
	check(not state.can_reroll(), "koin 0 tidak bisa reroll")
	check(not state.reroll(), "reroll ditolak tanpa koin")
	eq(state.coins, 0, "koin tidak menjadi negatif")
	eq(state.reroll_count, 0, "reroll gagal tidak menaikkan biaya")
	state.coins = 2
	check(state.reroll(), "koin 2 cukup untuk reroll pertama")
	eq(state.coins, 1, "sisa 1 koin")
	check(not state.can_reroll(), "sisa koin di bawah biaya reroll kedua")
