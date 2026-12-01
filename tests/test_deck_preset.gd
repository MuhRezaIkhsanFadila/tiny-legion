extends "res://tests/test_base.gd"

# Preset kesulitan PEMULA: deck 3 hero (1 depan + 2 belakang) vs NORMAL 5 hero
# (2 depan + 3 belakang). Mengunci ukuran deck, persistensi save, teks UI, dan
# geometri toko supaya preset 3 tidak memakai angka 5 yang dipaku.

const RunState = preload("res://scripts/card_run_state.gd")
const LocaleScript = preload("res://scripts/locale.gd")


func _path() -> String:
	return "user://tests/deck-preset-%d.json" % Time.get_ticks_usec()


func _state(size: int = 5):
	var state = RunState.new()
	state.set_deck_size(size)
	return state


func _fill(state, count: int = -1) -> void:
	var target: int = state.deck_size if count < 0 else count
	for item in state.collection:
		if state.deck.size() >= target:
			break
		state.set_slot(item.uid, state.deck.size())


func _game(size: int = 3):
	var game = load("res://main.tscn").instantiate()
	game.save_path = _path()
	game.test_seed = 4242
	game.start_new_game(size)
	return game


func _rows(state) -> Array:
	var result: Array = []
	for item in state.lineup():
		result.append(str(item.row))
	return result


func _texts(node, out: Array) -> Array:
	if node is Label or node is Button:
		out.append(str(node.text))
	for child in node.get_children():
		_texts(child, out)
	return out


func test_beginner_deck_is_one_front_two_back() -> void:
	var state = _state(3)
	_fill(state)
	eq(state.deck_size, 3, "ukuran deck presets pemula")
	eq(state.front_count(), 1, "pemula satu garis depan")
	eq(state.back_count(), 2, "pemula dua garis belakang")
	eq(state.deck.size(), 3, "tiga hero terpasang")
	eq(_rows(state), ["front", "back", "back"], "baris lineup pemula")


func test_normal_deck_stays_two_front_three_back() -> void:
	var state = _state(5)
	state.add_card("blade")
	state.add_card("guard")
	_fill(state)
	eq(state.front_count(), 2, "normal dua garis depan")
	eq(state.back_count(), 3, "normal tiga garis belakang")
	eq(_rows(state), ["front", "front", "back", "back", "back"], "baris lineup normal")
	eq(state.deck_slots, 5, "alias deck_slots mengikuti ukuran aktif")


func test_deck_size_rejects_floor_and_unsafe_shrink() -> void:
	var state = _state(3)
	check(not state.set_deck_size(4), "ukuran 4 bukan preset")
	check(not state.set_deck_size(0), "ukuran 0 ditolak")
	eq(state.deck_size, 3, "ukuran tidak berubah setelah penolakan")
	var full = _state(5)
	full.add_card("blade")
	full.add_card("guard")
	_fill(full)
	check(not full.set_deck_size(3), "deck 5 terisi tidak boleh menyusut ke 3 (unit bisa hilang)")
	eq(full.deck.size(), 5, "formasi lima hero tetap utuh")


func test_deck_size_persists_through_dictionary() -> void:
	var state = _state(3)
	_fill(state)
	var saved: Dictionary = state.to_dictionary()
	eq(saved.get("deck_size", ""), "3", "deck_size tertulis di save")
	var restored = RunState.new()
	check(restored.from_dictionary(saved), "save pemula bisa dipulihkan")
	eq(restored.deck_size, 3, "ukuran deck ikut dipulihkan")
	eq(restored.to_dictionary(), saved, "round trip pemula utuh")


func test_legacy_save_without_deck_size_defaults_to_five() -> void:
	var state = _state(5)
	state.add_card("blade")
	state.add_card("guard")
	_fill(state)
	var legacy: Dictionary = state.to_dictionary()
	legacy.erase("deck_size")
	var restored = RunState.new()
	check(restored.from_dictionary(legacy), "save lama tanpa deck_size tetap dimuat")
	eq(restored.deck_size, 5, "default save lama = deck 5")
	eq(restored.deck.size(), 5, "deck lima kartu utuh")
	var mixed: Dictionary = state.to_dictionary()
	mixed.deck_size = "3"
	var rejected = RunState.new()
	check(not rejected.from_dictionary(mixed), "deck 5 dengan ukuran 3 ditolak")
	eq(rejected.deck_size, 5, "penolakan tidak mengubah state")


func test_beginner_run_saves_and_reloads_deck_size() -> void:
	var game = _game(3)
	game.add_test_cards_and_fill_deck()
	eq(game.run_state.deck.size(), 3, "helper tes mengisi 3 hero")
	game.show_shop()
	var path: String = game.save_path
	game.free()
	var reloaded = load("res://main.tscn").instantiate()
	reloaded.save_path = path
	check(reloaded.continue_run(), "checkpoint pemula bisa dilanjutkan")
	eq(reloaded.run_state.deck_size, 3, "ukuran deck pemula tersimpan")
	eq(reloaded.run_state.deck.size(), 3, "tiga hero tetap di formasi")
	eq(reloaded.screen.find_children("LineupSlot*", "PanelContainer", true, false).size(), 3, "toko hasil muat ulang juga 3 slot")
	reloaded.free()


func test_can_start_mission_tracks_two_of_three() -> void:
	var game = _game(3)
	game.run_state.set_slot("starter-drone", 0)
	game.run_state.set_slot("starter-bot", 1)
	eq(game.run_state.deck.size(), 2, "dua hero terpasang")
	check(not game.can_start_mission(), "2/3 belum boleh mulai")
	game.show_shop()
	check(game.screen.find_child("StartMission", true, false).disabled, "tombol MULAI MISI terkunci di 2/3")
	game.run_state.set_slot("starter-sniper", 2)
	eq(game.run_state.deck.size(), 3, "tiga hero terpasang")
	check(game.can_start_mission(), "3/3 boleh mulai")
	game.show_shop()
	check(not game.screen.find_child("StartMission", true, false).disabled, "tombol MULAI MISI terbuka di 3/3")
	game.free()


func test_beginner_shop_renders_three_slots_and_count_copy() -> void:
	LocaleScript.set_lang("id")
	var game = _game(3)
	game.show_shop()
	eq(game.screen.find_children("LineupSlot*", "PanelContainer", true, false).size(), 3, "toko pemula menggambar 3 slot")
	check(game.screen.find_child("LineupSlot3", true, false) == null, "tidak ada slot keempat menggantung")
	var texts: Array = _texts(game.screen, [])
	var joined: String = "\n".join(texts)
	check(game.screen.find_child("StartMission", true, false).text.contains("3"), "tombol misi memuat angka 3")
	check(joined.contains("3v3"), "tombol misi menyebut 3v3")
	check(joined.contains("/ 3 UNIT"), "HUD deck memakai /3")
	check(joined.contains("BUTUH 0/3 UNIT DI FORMASI"), "alasan launch memakai 0/3")
	check(joined.contains("1 GARIS DEPAN · 2 GARIS BELAKANG"), "header formasi mengikuti preset")
	check(joined.contains("Pilih 3 unit sebelum mulai"), "hint toko memakai angka 3")
	LocaleScript.set_lang("en")
	game.show_shop()
	var en_joined: String = "\n".join(_texts(game.screen, []))
	check(en_joined.contains("START MISSION  /  3v3"), "EN 3v3")
	check(en_joined.contains("NEED 0/3 UNITS IN FORMATION"), "EN 0/3")
	check(en_joined.contains("1 FRONTLINE · 2 BACKLINE"), "EN formasi 1/2")
	check(en_joined.contains("Pick 3 units before starting"), "EN hint 3")
	LocaleScript.set_lang("id")
	game.free()


func test_beginner_shop_geometry_has_no_orphans_or_overlaps() -> void:
	var game = _game(3)
	game.show_shop()
	var board = game.screen.find_child("Formation", true, false)
	check(board != null, "panel formasi ada")
	var board_rect := Rect2(Vector2.ZERO, board.size)
	var rects: Array[Rect2] = []
	for i in range(3):
		var slot = game.screen.find_child("LineupSlot%d" % i, true, false)
		if not check(slot != null, "slot %d dirender" % i):
			continue
		var rect := Rect2(slot.position, slot.size)
		rects.append(rect)
		check(board_rect.encloses(rect), "slot %d di dalam panel formasi" % i)
	for a in rects.size():
		for b in range(a + 1, rects.size()):
			check(not rects[a].intersects(rects[b]), "slot %d dan %d tidak bertumpuk" % [a, b])
	var chips = game.screen.find_child("SynergyChips", true, false)
	if chips != null:
		for chip in chips.get_children():
			if chip is Label:
				var chip_rect := Rect2(chip.position, chip.size)
				for rect in rects:
					check(not chip_rect.intersects(rect), "%s tidak menutup slot" % chip.name)
	var rail = game.screen.find_child("CommandRail", true, false)
	var rail_rect := Rect2(Vector2.ZERO, rail.size)
	for id in ["StartMission", "LaunchReason", "SellButton", "DeselectButton", "BenchButton"]:
		var control = rail.find_child(id, true, false)
		if not check(control != null, "%s ada di rail" % id):
			continue
		var control_rect := Rect2(control.position, control.size)
		check(rail_rect.encloses(control_rect), "%s tidak keluar dari rail" % id)
	for pair in [["StartMission", "BenchButton"], ["SellButton", "DeselectButton"]]:
		var first := Rect2(rail.find_child(pair[0], true, false).position, rail.find_child(pair[0], true, false).size)
		var second := Rect2(rail.find_child(pair[1], true, false).position, rail.find_child(pair[1], true, false).size)
		check(not first.intersects(second), "%s dan %s tidak bertumpuk" % pair)
	var bench = game.screen.find_child("Bench", true, false)
	var offers = game.screen.find_child("Offers", true, false)
	check(bench.position.y + bench.size.y <= 720 and offers.position.y + offers.size.y <= 720, "cadangan dan tawaran muat di 720p")
	game.free()


func test_menu_offers_beginner_and_normal_presets() -> void:
	LocaleScript.set_lang("id")
	var game = load("res://main.tscn").instantiate()
	game.save_path = _path()
	game.show_menu()
	var beginner = game.screen.find_child("NewGameBeginnerButton", true, false)
	if check(beginner is Button, "tombol MAIN BARU · PEMULA ada di menu"):
		check(beginner.text.contains("3"), "label pemula memuat jumlah hero: %s" % beginner.text)
	beginner.pressed.emit()
	eq(game.phase, &"shop", "PEMULA langsung membuka toko")
	eq(game.run_state.deck_size, 3, "PEMULA memakai deck 3")
	game.free()
	var normal = load("res://main.tscn").instantiate()
	normal.save_path = _path()
	normal.show_menu()
	normal.screen.find_child("NewGameButton", true, false).pressed.emit()
	eq(normal.phase, &"shop", "MAIN BARU lama membuka toko")
	eq(normal.run_state.deck_size, 5, "MAIN BARU lama tetap deck 5")
	normal.free()


func test_beginner_battle_is_three_versus_three() -> void:
	var game = _game(3)
	game.add_test_cards_and_fill_deck()
	check(game.start_mission(), "misi pemula dimulai dengan 3 hero")
	game.show_team_battle()
	var view = game.screen.find_child("TeamBattleView", true, false)
	eq(view.states.size(), 6, "enam kombatan (3 lawan 3)")
	var transition: StringName = game.run_state.resolve_team_battle(&"player")
	eq(transition, &"reward", "kemenangan pemula membuka hadiah")
	eq(game.run_state.enemy_index, 3, "penyelesaian misi memakai ukuran deck 3, bukan 5")
	var reward_save: Dictionary = game.run_state.to_dictionary()
	var restored = RunState.new()
	check(restored.from_dictionary(reward_save), "checkpoint hadiah pemula bisa dipulihkan")
	eq(restored.deck_size, 3, "checkpoint hadiah tetap deck 3")
	eq(restored.lifecycle, &"reward", "fase hadiah ikut tersimpan")
	game.free()
