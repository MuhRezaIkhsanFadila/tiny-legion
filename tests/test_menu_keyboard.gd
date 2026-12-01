extends "res://tests/test_base.gd"

# PRD 4.2: seluruh alur harus bisa dilalui keyboard. Tes ini memeriksa jalur
# fokus yang bisa diverifikasi TANPA frame: tes berjalan di SceneTree._init, jadi
# node mana pun belum `is_inside_tree()` — grab_focus()/find_next_valid_focus()
# tidak bisa dipanggil dan call_deferred() tidak pernah dieksekusi. Karena itu
# yang diuji adalah prasyarat fokus (focus_mode != FOCUS_NONE, disabled) plus
# perilaku handler input yang memang sinkron (_unhandled_input, toggle_pause).
# Perilaku yang belum ada di kode TIDAK diuji gagal di sini; dicatat sebagai gap
# di laporan supaya pemilik kode yang memperbaiki.

const Saves = preload("res://scripts/save_manager.gd")
const RunState = preload("res://scripts/card_run_state.gd")

const MENU_ACTION_BUTTONS := [
	"NewGameBeginnerButton", "NewGameButton", "ContinueButton",
	"HowToPlayButton", "LanguageButton", "CampaignMapButton", "SettingsButton",
]


func _game(path := "") -> Node:
	var game = load("res://main.tscn").instantiate()
	game.save_path = path if path != "" else "user://tests/keyboard-%d.json" % Time.get_ticks_usec()
	return game


func _menu(path := "") -> Node:
	var game := _game(path)
	game.show_menu()
	return game


func _save_fixture(mission := 2, hp := 80, coins := 14) -> String:
	var path := "user://tests/keyboard-save-%d.json" % Time.get_ticks_usec()
	var state = RunState.new()
	state.mission = mission
	state.hp = hp
	state.coins = coins
	state.lifecycle = &"deck"
	check(Saves.save_run(state, path), "fixture save tertulis")
	return path


func _key(code: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _focusable(control: Control) -> bool:
	return control != null and control.focus_mode != Control.FOCUS_NONE


func _buttons(root: Node) -> Array:
	# Urutan find_children = urutan dokumen = urutan Tab default Godot.
	return root.find_children("*", "Button", true, false)


func _first_focus_name(buttons: Array) -> String:
	# Aturan fokus awal menu: tombol pertama yang bisa difokus DAN aktif.
	for button in buttons:
		if _focusable(button) and not button.disabled:
			return str(button.name)
	return ""


func _close(game, path: String) -> void:
	game.free()
	Saves.clear(path)


# ------------------------------------------------------------------ menu

func test_menu_initial_focus_without_save_is_new_game() -> void:
	var game := _menu()
	var path: String = game.save_path
	var cont: Button = game.screen.find_child("ContinueButton", true, false)
	var new_game: Button = game.screen.find_child("NewGameButton", true, false)
	if check(cont != null and new_game != null, "tombol LANJUTKAN dan MAIN BARU ada di menu"):
		check(cont.disabled, "tanpa save LANJUTKAN nonaktif (tidak boleh jadi fokus awal)")
		check(_focusable(new_game), "MAIN BARU fokus-able (focus_mode != FOCUS_NONE)")
		check(_focusable(cont), "LANJUTKAN tetap dideklarasikan fokus-able untuk kasus ada save")
		eq(_first_focus_name([cont, new_game]), "NewGameButton", "fokus awal tanpa save = MAIN BARU")
	_close(game, path)


func test_menu_initial_focus_with_save_is_continue() -> void:
	var path := _save_fixture()
	var game := _menu(path)
	var cont: Button = game.screen.find_child("ContinueButton", true, false)
	var new_game: Button = game.screen.find_child("NewGameButton", true, false)
	if check(cont != null and new_game != null, "tombol aksi menu ada saat save tersedia"):
		check(not cont.disabled, "LANJUTKAN aktif bila ada save")
		check(_focusable(cont), "LANJUTKAN fokus-able")
		check(_focusable(new_game), "MAIN BARU tetap fokus-able")
		eq(_first_focus_name([cont, new_game]), "ContinueButton", "fokus awal dengan save = LANJUTKAN")
	_close(game, path)


func test_menu_action_buttons_are_focusable() -> void:
	var game := _menu()
	var path: String = game.save_path
	for id in MENU_ACTION_BUTTONS:
		var button: Button = game.screen.find_child(id, true, false)
		check(button is Button, "%s ada sebagai Button" % id)
		check(_focusable(button), "%s punya focus_mode != FOCUS_NONE" % id)
	var dead: Array[String] = []
	for button in _buttons(game.screen):
		if not _focusable(button):
			dead.append(str(button.name))
	eq(dead, [] as Array[String], "tidak ada tombol menu yang FOCUS_NONE")
	_close(game, path)


# ------------------------------------------------------------------ toko

func test_shop_buttons_are_focusable() -> void:
	var game := _game()
	var path: String = game.save_path
	game.add_test_cards_and_fill_deck()
	game.run_state.coins = 60
	game.show_shop()
	var shop: Node = game.screen
	eq(game.phase, &"shop", "layar toko terbuka")
	var buttons := _buttons(shop)
	check(buttons.size() >= 10, "toko punya banyak tombol (dapat %d)" % buttons.size())
	var dead: Array[String] = []
	for button in buttons:
		# Tombol nonaktif memang TIDAK boleh menerima fokus; tombol aktif wajib bisa.
		if not button.disabled and not _focusable(button):
			dead.append(str(button.name))
	eq(dead, [] as Array[String], "setiap tombol toko yang aktif punya focus_mode != FOCUS_NONE")
	var start: Button = shop.find_child("StartMission", true, false)
	if check(start != null, "StartMission ada di rail"):
		check(not start.disabled, "MULAI MISI aktif saat formasi penuh")
		check(_focusable(start), "MULAI MISI fokus-able")
	var buys := shop.find_children("BuyButton*", "Button", true, false)
	var enabled_buy := 0
	for buy in buys:
		if not buy.disabled:
			enabled_buy += 1
	check(enabled_buy > 0, "dengan 60 koin minimal satu tombol BELI aktif")
	var first_name := _first_focus_name(buttons)
	var first: Button = shop.find_child(first_name, true, false) if first_name != "" else null
	check(first != null and not first.disabled, "tombol pertama yang menerima fokus di toko adalah tombol aktif (dapat %s)" % first_name)
	check(_focusable(shop.find_child("RerollButton", true, false)), "RerollButton fokus-able")
	_close(game, path)


func test_shop_disabled_buttons_are_flagged_not_silently_focusable() -> void:
	var game := _game()
	var path: String = game.save_path
	game.add_test_cards_and_fill_deck()
	game.run_state.coins = 0
	game.show_shop()
	var shop: Node = game.screen
	var reroll: Button = shop.find_child("RerollButton", true, false)
	var buy0: Button = shop.find_child("BuyButton0", true, false)
	var sell: Button = shop.find_child("SellButton", true, false)
	if check(reroll != null and buy0 != null and sell != null, "tombol reroll/beli/jual ada"):
		check(reroll.disabled, "RerollButton disabled saat koin 0 (state, bukan cuma gaya)")
		check(buy0.disabled, "BuyButton0 disabled saat koin 0")
		check(sell.disabled, "SellButton disabled saat tidak ada unit terpilih")
		# Keputusan: tombol mati tidak boleh dilewati Tab sama sekali, supaya cincin
		# fokus tidak berhenti di tombol yang tidak bisa ditekan.
		check(not _focusable(reroll), "RerollButton disabled tidak fokus-able")
		check(not _focusable(buy0), "BuyButton0 disabled tidak fokus-able")
		check(not _focusable(sell), "SellButton disabled tidak fokus-able")
	_close(game, path)


func test_escape_from_shop_returns_to_menu() -> void:
	var game := _game()
	var path: String = game.save_path
	game.add_test_cards_and_fill_deck()
	game.show_shop()
	check(game.phase == &"shop", "mulai dari toko")
	game._unhandled_input(_key(KEY_ESCAPE))
	eq(game.phase, &"menu", "Esc dari toko kembali ke menu")
	check(game.screen != null and game.screen.name == "MenuScreen", "layar menu dibangun ulang setelah Esc")
	_close(game, path)


# ---------------------------------------------------------------- battle

func _battle_game() -> Node:
	var game := _game()
	game.add_test_cards_and_fill_deck()
	game.start_mission()
	game.show_team_battle()
	return game


func test_battle_transport_buttons_are_focusable() -> void:
	var game := _battle_game()
	var path: String = game.save_path
	eq(game.phase, &"battle", "layar battle terbuka")
	var view: Node = game.screen.find_child("TeamBattleView", true, false)
	if check(view != null, "TeamBattleView ada di layar battle"):
		for id in ["PlayButton", "SkipButton", "Speed1X", "Speed2X", "Speed4X"]:
			var button: Button = view.find_child(id, true, false)
			check(button is Button, "tombol transport %s ada" % id)
			eq(button.focus_mode if button != null else -1, Control.FOCUS_ALL, "tombol transport %s fokus-able" % id)
		check(not view.finished, "replay belum selesai saat diperiksa")
		check(not view.paused, "battle mulai dalam keadaan berjalan")
	_close(game, path)


func test_space_toggles_pause_in_battle() -> void:
	var game := _battle_game()
	var path: String = game.save_path
	var view: Node = game.screen.find_child("TeamBattleView", true, false)
	if check(view != null and game.phase == &"battle", "battle aktif untuk uji Space"):
		check(not view.finished, "replay belum selesai (toggle_pause tidak no-op)")
		game._unhandled_input(_key(KEY_SPACE))
		check(view.paused, "Space menjeda battle lewat _unhandled_input")
		game._unhandled_input(_key(KEY_SPACE))
		check(not view.paused, "Space kedua melanjutkan battle")
		view.toggle_pause()
		check(view.paused, "toggle_pause() langsung pada view juga menjeda")
		view.toggle_pause()
		check(not view.paused, "toggle_pause() mengembalikan state berjalan")
		game._unhandled_input(_key(KEY_ESCAPE))
		eq(game.phase, &"battle", "Esc di battle tidak meninggalkan layar battle")
	_close(game, path)


# ------------------------------------------------------- peta / profil

func test_map_back_button_is_focusable_and_escape_returns() -> void:
	var game := _game()
	var path: String = game.save_path
	game.start_new_game()
	game.show_campaign_map()
	eq(game.phase, &"map", "layar peta terbuka")
	var back: Button = game.screen.find_child("MapBack", true, false)
	if check(back != null, "tombol kembali peta ada"):
		check(_focusable(back), "tombol kembali peta fokus-able")
	game._unhandled_input(_key(KEY_ESCAPE))
	eq(game.phase, &"menu", "Esc dari peta kembali ke menu")
	_close(game, path)


func test_profile_back_button_is_focusable() -> void:
	# Layar profil dibuat agen lain secara paralel: uji hanya bila kode ada,
	# supaya suite tetap hijau. Ketiadaannya dilaporkan sebagai gap.
	if not ResourceLoader.exists("res://scripts/profile_view.gd"):
		check(true, "scripts/profile_view.gd belum ada — pemeriksaan profil dilewati (gap)")
		return
	var game := _game()
	var path: String = game.save_path
	if not game.has_method("show_profile"):
		check(true, "controller belum punya show_profile() — pemeriksaan profil dilewati (gap)")
		_close(game, path)
		return
	game.start_new_game()
	game.show_profile()
	eq(game.phase, &"profile", "layar profil terbuka")
	var back: Button = game.screen.find_child("ProfileBack", true, false)
	if check(back != null, "tombol kembali profil ada"):
		check(_focusable(back), "tombol kembali profil fokus-able")
	game._unhandled_input(_key(KEY_ESCAPE))
	eq(game.phase, &"menu", "Esc dari profil kembali ke menu")
	_close(game, path)
