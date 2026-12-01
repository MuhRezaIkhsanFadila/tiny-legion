extends "res://tests/test_base.gd"

# Paket B (controller menu): entrance berlapis, kartu Continue, dan transisi
# fader. Semua tes sinkron — tidak ada await, karena jalur headless/--script
# memang harus instan. Animasi nyata diverifikasi lewat capture windowed.

const Saves = preload("res://scripts/save_manager.gd")
const RunState = preload("res://scripts/card_run_state.gd")

const MENU_BUTTONS := ["NewGameButton", "ContinueButton", "HowToPlayButton", "LanguageButton"]


func _menu(path := "") -> Node:
	# Path khusus tes: save pemain tidak pernah dibaca/ditimpa.
	var game = load("res://main.tscn").instantiate()
	game.save_path = path if path != "" else "user://tests/menu-flow-%d.json" % Time.get_ticks_usec()
	game.show_menu()
	return game


func _save_fixture(mission: int, hp: int, coins: int) -> String:
	var path := "user://tests/menu-card-%d.json" % Time.get_ticks_usec()
	var state = RunState.new()
	state.mission = mission
	state.hp = hp
	state.coins = coins
	state.lifecycle = &"deck"
	check(Saves.save_run(state, path), "fixture save tertulis ke %s" % path)
	return path


func _labels_text(root: Node) -> String:
	var parts: Array[String] = []
	for node in root.find_children("*", "Label", true, false):
		parts.append(node.text)
	return "\n".join(parts)


func test_menu_without_save_disables_continue_and_omits_card() -> void:
	var game := _menu()
	var continue_button: Button = game.screen.find_child("ContinueButton", true, false)
	if check(continue_button != null, "ContinueButton tetap ada tanpa save"):
		check(continue_button.disabled, "ContinueButton disabled tanpa save")
	check(game.screen.find_child("ContinueCard", true, false) == null, "tanpa save tidak ada ContinueCard")
	var path: String = game.save_path
	game.free()
	Saves.clear(path)


func test_continue_card_shows_mission_map_hp_and_coins() -> void:
	var path := _save_fixture(3, 65, 21)
	var game := _menu(path)
	var card: PanelContainer = game.screen.find_child("ContinueCard", true, false)
	if check(card != null, "ContinueCard dibuat dari save"):
		var dots := card.find_children("MissionDot*", "PanelContainer", true, false)
		eq(dots.size(), 5, "peta misi berisi lima titik")
		var states: Array[String] = []
		for dot in dots:
			states.append(str(dot.get_meta("state", "")))
		eq(states, ["done", "done", "active", "todo", "todo"], "misi selesai terisi, misi aktif disorot")
		var text := _labels_text(card)
		check(text.contains("65"), "HP markas tampil di kartu")
		check(text.contains("21"), "koin tampil di kartu")
		check(card.find_child("ContinueStats", true, false) != null, "baris status markas ada")
		check(card.find_child("ContinueHint", true, false) != null, "kartu punya petunjuk kecil lanjutkan")
	var continue_button: Button = game.screen.find_child("ContinueButton", true, false)
	if check(continue_button != null, "ContinueButton tetap dirender bersama kartu"):
		check(not continue_button.disabled, "tombol aktif bila save ada")
		check(game.continue_run(), "ContinueButton tetap memanggil continue_run()")
		eq(game.phase, &"shop", "checkpoint toko dibuka lewat continue_run()")
	game.free()
	Saves.clear(path)


func test_continue_hint_follows_saved_checkpoint() -> void:
	var game := _menu()
	eq(game._continue_hint({"lifecycle": &"active", "enemy_index": 0}), "LANJUTKAN DARI BRIEFING", "briefing untuk ronde pertama")
	eq(game._continue_hint({"lifecycle": &"active", "enemy_index": 2}), "LANJUTKAN DARI DUEL", "duel untuk checkpoint ronde berjalan")
	eq(game._continue_hint({"lifecycle": &"reward", "enemy_index": 5}), "LANJUTKAN DARI PILIH HADIAH", "hadiah menunggu dipilih")
	var progress: Dictionary = game._continue_progress({"mission": 5, "lifecycle": "champion"})
	eq(int(progress.completed), 5, "champion menandai lima misi selesai")
	eq(int(progress.active), -1, "champion tidak punya misi aktif")
	var reward: Dictionary = game._continue_progress({"mission": 4, "lifecycle": "reward"})
	eq(int(reward.completed), 4, "misi yang menang sudah terisi walau hadiah belum diambil")
	var path: String = game.save_path
	game.free()
	Saves.clear(path)


func test_skip_menu_intro_snaps_alpha_and_title_offset() -> void:
	var game := _menu()
	check(game.menu_intro_entries.size() >= 9, "entrance mencakup judul, subjudul, lima portrait, dan tombol")
	var title: Control = game.screen.find_child("MenuTitle", true, false)
	var button: Button = game.screen.find_child("NewGameButton", true, false)
	if not check(title != null and button != null, "node target entrance ada"):
		game.free()
		return
	eq(title.modulate.a, 1.0, "headless langsung ke keadaan final")
	game._apply_menu_intro_start()
	var entry: Dictionary = game.menu_intro_entries[0]
	eq(entry.node, title, "entri pertama adalah judul")
	eq(title.modulate.a, 0.0, "judul mulai transparan")
	eq(title.position.y, float(entry.final.y) + 12.0, "judul digeser 12 px")
	eq(button.modulate.a, 0.0, "tombol ikut menunggu")
	var screen_id: int = game.screen.get_instance_id()
	var title_id: int = title.get_instance_id()
	game.skip_menu_intro()
	eq(game.screen.get_instance_id(), screen_id, "skip tidak membangun ulang layar")
	eq(title.get_instance_id(), title_id, "node judul tetap instance yang sama")
	eq(title.modulate.a, 1.0, "skip mengembalikan alpha judul")
	eq(title.position.y, float(entry.final.y), "skip mengembalikan offset judul")
	eq(button.modulate.a, 1.0, "skip membuat tombol langsung terlihat")
	check(game.menu_intro_tween == null, "tidak ada tween intro yang menggantung")
	var path: String = game.save_path
	game.free()
	Saves.clear(path)


func test_show_menu_keeps_screen_and_button_names() -> void:
	var game := _menu()
	eq(game.phase, &"menu", "fase menu")
	eq(game.screen.name, "MenuScreen", "root layar tetap MenuScreen")
	for id in MENU_BUTTONS:
		check(game.screen.find_child(id, true, false) is Button, "%s tetap ada sebagai Button" % id)
	eq(game.screen.find_children("MenuPortrait*", "Control", true, false).size(), 5, "lima portrait")
	eq(game.screen.find_children("MissionDot*", "PanelContainer", true, false).size(), 0, "tanpa save tidak ada peta misi")
	game.screen.find_child("NewGameButton", true, false).pressed.emit()
	eq(game.phase, &"shop", "MAIN BARU tetap membuka toko")
	var path: String = game.save_path
	game.free()
	Saves.clear(path)


func test_change_screen_in_headless_swaps_immediately() -> void:
	var game := _menu()
	var before: int = game.screen.get_instance_id()
	game.change_screen(Callable(game, "show_shop"))
	check(game.screen.get_instance_id() != before, "layar langsung diganti")
	eq(game.phase, &"shop", "fase langsung berpindah")
	check(game.screen.find_child("CommandRail", true, false) != null, "layar toko terbangun penuh")
	check(game.screen_fade == null or not game.screen_fade.visible, "ScreenFade tidak menggantung di layar")
	check(game.fade_tween == null, "tidak ada tween transisi yang tertinggal")
	game.change_screen(Callable(game, "show_menu"))
	eq(game.phase, &"menu", "transisi balik ke menu juga instan")
	eq(game.screen.name, "MenuScreen", "menu dibangun ulang")
	var path: String = game.save_path
	game.free()
	Saves.clear(path)
