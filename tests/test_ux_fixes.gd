extends "res://tests/test_base.gd"

# Regresi temuan audit UX: pembelian kartu baru, hadiah heal saat penuh,
# tombol keluarkan unit, iklan hadiah saat kalah, dan teks akhir run.

const CardRunState = preload("res://scripts/card_run_state.gd")
const CardData = preload("res://scripts/card_data.gd")
const LocaleScript = preload("res://scripts/locale.gd")

func _fresh():
	var state = CardRunState.new()
	state.coins = 30
	return state


func test_every_catalog_card_can_be_bought() -> void:
	var state = _fresh()
	for card in CardData.CARDS:
		var before_coins: int = state.coins
		var before_count: int = state.collection.size()
		var result: Dictionary = state.purchase_card(card.id)
		check(result.ok, "%s dapat dibeli (tidak senyap)" % card.id)
		eq(state.coins, before_coins - int(card.cost), "%s memotong koin sesuai harga" % card.id)
		eq(state.collection.size() >= before_count, true, "%s menambah koleksi atau merge" % card.id)
		state.coins = 30


func test_new_cards_survive_save_restore() -> void:
	var state = _fresh()
	state.add_card("turret")
	state.add_card("racer")
	var restored = CardRunState.new()
	check(restored.from_dictionary(state.to_dictionary()), "save dengan kartu baru bisa dipulihkan")
	eq(restored.collection.size(), state.collection.size(), "jumlah kartu sama setelah restore")


func test_heal_reward_rejected_when_base_is_full() -> void:
	var state = _fresh()
	eq(state.hp, 100, "markas mulai penuh")
	# Paksa state hadiah: menang ronde lalu lifecycle reward.
	state.lifecycle = &"active"
	for index in range(5):
		state.deck.append("u%d" % index)
	state.resolve_team_battle(&"player")
	eq(state.lifecycle, &"reward", "menang membuka hadiah")
	check(not state.apply_reward(&"heal"), "heal ditolak saat markas penuh")
	check(state.pending_reward, "hadiah tidak hangus saat heal ditolak")
	eq(state.hp, 100, "HP tidak berubah")


func test_engine_marks_rewards_only_on_win() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://tests/ux-%d.json" % Time.get_ticks_usec()
	game.test_seed = 55
	game.add_test_cards_and_fill_deck()
	game.start_mission()
	game.show_team_result(&"retry")
	check(game.screen.find_child("ResultRewards", true, false) == null, "layar kalah tidak mengiklankan hadiah")
	game.free()


func test_bench_button_exists_and_can_remove_selected_unit() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://tests/ux-%d.json" % Time.get_ticks_usec()
	game.test_seed = 66
	game.add_test_cards_and_fill_deck()
	game.show_shop()
	game._select_command_unit(game.run_state.deck[0])
	var bench = game.screen.find_child("BenchButton", true, false)
	if check(bench != null, "tombol KELUARKAN ada di rail"):
		check(not bench.disabled, "tombol aktif saat unit formasi dipilih")
		game._bench_selected()
		eq(game.run_state.deck.size(), 4, "unit keluar dari formasi")
	game.free()


func test_end_screen_copy_is_truthful() -> void:
	var text: String = LocaleScript.t("END_KEEP_PROGRESS", "id")
	check(text.to_lower().contains("ulang") or text.to_lower().contains("reset"), "teks akhir run menyebut reset: %s" % text)
