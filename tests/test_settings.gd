extends "res://tests/test_base.gd"

# Panel pengaturan (volume Musik/SFX + kurangi animasi) dan tata letak menu
# dua kolom. Semua tes sinkron: jalur headless/--script memang instan.

const SettingsView = preload("res://scripts/settings_view.gd")
const LocaleScript = preload("res://scripts/locale.gd")
const Saves = preload("res://scripts/save_manager.gd")
const RunState = preload("res://scripts/card_run_state.gd")


func _reset_settings_file() -> String:
	# Path scratch per tes supaya ConfigFile pemain tidak pernah tersentuh dan
	# setiap tes mulai dari nilai default.
	var path := "user://tests/settings-cfg-test-%d.cfg" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	SettingsView._scratch_path = path
	return path


func _cleanup(path: String) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _game() -> Node:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://tests/settings-run-%d.json" % Time.get_ticks_usec()
	# _ready() tidak berjalan untuk scene di luar tree: bangun menu eksplisit.
	game.show_menu()
	return game


func test_settings_panel_opens_with_sliders_toggle_and_close() -> void:
	var path := _reset_settings_file()
	var game := _game()
	var settings_button: Button = game.screen.find_child("SettingsButton", true, false)
	if check(settings_button != null, "menu punya tombol PENGATURAN"):
		eq(settings_button.text, "PENGATURAN", "tombol pengaturan tampil dalam bahasa ID")
		settings_button.pressed.emit()
	eq(game.phase, &"settings", "tombol pengaturan membuka layar pengaturan")
	var panel: Control = game.screen.find_child("SettingsPanel", true, false)
	check(panel != null, "panel pengaturan dibuat")
	check(game.screen.find_child("MusicSlider", true, false) is HSlider, "slider volume musik ada")
	check(game.screen.find_child("SfxSlider", true, false) is HSlider, "slider volume SFX ada")
	check(game.screen.find_child("ReducedMotionToggle", true, false) is CheckButton, "toggle kurangi animasi ada")
	var close: Button = game.screen.find_child("SettingsClose", true, false)
	check(close != null, "tombol tutup ada")
	if close != null:
		check(close.text in ["TUTUP", "CLOSE"], "tombol tutup punya label dwibahasa: %s" % close.text)
	var saved_path: String = game.save_path
	game.free()
	Saves.clear(saved_path)
	_cleanup(path)


func test_volume_is_written_to_configfile_and_applies_to_audio_buses() -> void:
	var path := _reset_settings_file()
	var game := _game()
	game.show_settings()
	var view: Control = game.screen.find_child("SettingsPanelHost", true, false)
	var music: HSlider = game.screen.find_child("MusicSlider", true, false)
	var sfx: HSlider = game.screen.find_child("SfxSlider", true, false)
	if check(view != null and music != null and sfx != null, "panel dan kedua slider volume tersedia"):
		# Jalur yang sama dengan drag pengguna (set_volume -> simpan + terapkan).
		view.set_volume("music", 0.35)
		view.set_volume("sfx", 0.0)
	check(is_equal_approx(music.value, 0.35), "slider musik mengikuti nilai baru")
	check(FileAccess.file_exists(path), "ConfigFile user://settings.cfg tertulis: %s" % path)
	var config := ConfigFile.new()
	eq(config.load(path), OK, "ConfigFile bisa dibaca ulang")
	check(is_equal_approx(float(config.get_value("audio", "music", -1.0)), 0.35), "volume musik tersimpan 0.35")
	check(is_equal_approx(float(config.get_value("audio", "sfx", -1.0)), 0.0), "volume SFX tersimpan 0")
	var loaded: Dictionary = SettingsView.load_values()
	check(is_equal_approx(float(loaded.music), 0.35), "load_values mengembalikan volume musik yang sama")
	var music_bus := SettingsView.bus_index("Music")
	var sfx_bus := SettingsView.bus_index("SFX")
	check(music_bus >= 0 and sfx_bus >= 0, "bus Music dan SFX tersedia di AudioServer")
	if music_bus >= 0:
		check(is_equal_approx(AudioServer.get_bus_volume_db(music_bus), linear_to_db(0.35)), "bus Music memakai linear_to_db(0.35)")
		check(not AudioServer.is_bus_mute(music_bus), "bus Music tidak mute di 35%")
	if sfx_bus >= 0:
		check(AudioServer.is_bus_mute(sfx_bus), "bus SFX mute saat volume 0")
	var value_label: Label = game.screen.find_child("MusicValue", true, false)
	if value_label != null:
		eq(value_label.text, "35%", "label persentase mengikuti slider")
	var saved_path: String = game.save_path
	game.free()
	Saves.clear(saved_path)
	_cleanup(path)


func test_reduced_motion_persists_and_survives_restart() -> void:
	var path := _reset_settings_file()
	var game := _game()
	game.show_settings()
	check(not game.is_reduced_motion(), "default kurangi animasi mati")
	var toggle: CheckButton = game.screen.find_child("ReducedMotionToggle", true, false)
	if check(toggle != null, "toggle kurangi animasi ada"):
		toggle.button_pressed = true
	check(game.is_reduced_motion(), "flag terbaca lewat is_reduced_motion()")
	var values: Dictionary = SettingsView.load_values()
	check(bool(values.reduced_motion), "reduced motion tersimpan di ConfigFile")
	var config := ConfigFile.new()
	eq(config.load(path), OK, "ConfigFile terbaca")
	eq(bool(config.get_value("accessibility", "reduced_motion", false)), true, "bagian accessibility menyimpan flag")
	# Instance baru = restart: nilai harus dimuat lagi di _init().
	var restarted := _game()
	check(restarted.is_reduced_motion(), "restart memuat kembali reduced motion")
	restarted.show_menu()
	check(not restarted.menu_intro_playing, "kurangi animasi melewati entrance menu")
	var backdrop: Control = restarted.screen.find_child("MenuTitle", true, false)
	if backdrop != null:
		eq(backdrop.modulate.a, 1.0, "judul langsung tampil penuh tanpa intro")
	var saved_path: String = game.save_path
	var restarted_path: String = restarted.save_path
	game.free()
	restarted.free()
	Saves.clear(saved_path)
	Saves.clear(restarted_path)
	_cleanup(path)


func test_close_button_returns_to_menu_screen() -> void:
	var path := _reset_settings_file()
	var game := _game()
	game.show_settings()
	var close: Button = game.screen.find_child("SettingsClose", true, false)
	if check(close != null, "tombol tutup tersedia"):
		close.pressed.emit()
	eq(game.phase, &"menu", "tutup mengembalikan fase ke menu")
	eq(game.screen.name, "MenuScreen", "layar menu dibangun ulang")
	check(game.screen.find_child("NewGameButton", true, false) is Button, "tombol menu aktif lagi")
	check(game.screen.find_child("SettingsButton", true, false) is Button, "tombol pengaturan tetap ada di menu")
	var saved_path: String = game.save_path
	game.free()
	Saves.clear(saved_path)
	_cleanup(path)


func test_panel_copy_is_bilingual() -> void:
	var path := _reset_settings_file()
	var game := _game()
	LocaleScript.set_lang("id")
	game.show_settings()
	eq(game.screen.find_child("SettingsTitle", true, false).text, "PENGATURAN", "judul panel bahasa ID")
	eq(game.screen.find_child("SettingsClose", true, false).text, "TUTUP", "tombol tutup bahasa ID")
	eq(game.screen.find_child("MusicLabel", true, false).text, "MUSIK", "label musik bahasa ID")
	eq(game.screen.find_child("SfxLabel", true, false).text, "SFX", "label SFX bahasa ID")
	check(game.screen.find_child("ReducedMotionToggle", true, false).text == "KURANGI ANIMASI", "toggle bahasa ID")
	LocaleScript.set_lang("en")
	game.show_settings()
	eq(game.screen.find_child("SettingsTitle", true, false).text, "SETTINGS", "judul panel bahasa EN")
	eq(game.screen.find_child("SettingsClose", true, false).text, "CLOSE", "tombol tutup bahasa EN")
	eq(game.screen.find_child("MusicLabel", true, false).text, "MUSIC", "label musik bahasa EN")
	check(game.screen.find_child("ReducedMotionToggle", true, false).text == "REDUCE ANIMATION", "toggle bahasa EN")
	var texts: Array[String] = []
	for node in game.screen.find_children("*", "Label", true, false):
		texts.append(str(node.text))
	var joined := "\n".join(texts)
	check(not joined.contains("PENGATURAN") and not joined.contains("KURANGI ANIMASI"), "tidak ada sisa teks ID di panel EN")
	LocaleScript.set_lang("id")
	var saved_path: String = game.save_path
	game.free()
	Saves.clear(saved_path)
	_cleanup(path)


func test_menu_right_column_uses_real_run_data() -> void:
	var path := _reset_settings_file()
	var game := _game()
	var spotlight: Control = game.screen.find_child("MenuSpotlight", true, false)
	if check(spotlight != null, "menu punya panel ringkasan di kanan"):
		check(spotlight.find_child("SpotlightStats", true, false) != null, "baris statistik progres ada")
		check(spotlight.find_child("MenuRoster", true, false) != null, "pratinjau legion ada di panel kanan")
		eq(spotlight.find_children("MenuPortrait*", "Control", true, false).size(), 5, "lima avatar legiun")
		var mission_label: Label = spotlight.find_child("StatMission", true, false)
		var hp: Label = spotlight.find_child("StatHp", true, false)
		var coins: Label = spotlight.find_child("StatCoins", true, false)
		var cards: Label = spotlight.find_child("StatCards", true, false)
		if check(mission_label != null and hp != null and coins != null and cards != null, "empat statistik terisi"):
			eq(mission_label.text, "%d/5" % game.run_state.mission, "misi dari run aktif")
			eq(hp.text, str(game.run_state.hp), "HP markas dari run aktif")
			eq(coins.text, str(game.run_state.coins), "koin dari run aktif")
			eq(cards.text, str(game.run_state.collection.size()), "jumlah kartu koleksi dari run aktif")
		check(spotlight.find_child("SpotlightTip", true, false) != null, "tip singkat ada")
	var saved_path: String = game.save_path
	game.free()
	Saves.clear(saved_path)
	# Checkpoint tersimpan harus tampil apa adanya, bukan angka default.
	var save_path := "user://tests/settings-menu-%d.json" % Time.get_ticks_usec()
	var state = RunState.new()
	state.mission = 3
	state.hp = 65
	state.coins = 21
	check(Saves.save_run(state, save_path), "fixture checkpoint tertulis")
	var restored: Node = load("res://main.tscn").instantiate()
	restored.save_path = save_path
	restored.show_menu()
	var saved_spotlight: Control = restored.screen.find_child("MenuSpotlight", true, false)
	if check(saved_spotlight != null, "panel kanan tetap ada dengan checkpoint"):
		eq(saved_spotlight.find_child("StatMission", true, false).text, "3/5", "misi dari checkpoint")
		eq(saved_spotlight.find_child("StatHp", true, false).text, "65", "HP dari checkpoint")
		eq(saved_spotlight.find_child("StatCoins", true, false).text, "21", "koin dari checkpoint")
		eq(saved_spotlight.find_child("StatCards", true, false).text, str(state.collection.size()), "kartu dari checkpoint")
		var status: Label = saved_spotlight.find_child("SpotlightStatus", true, false)
		check(status != null and status.text.contains("CHECKPOINT"), "status menyebut checkpoint: %s" % (status.text if status else ""))
	restored.free()
	Saves.clear(save_path)
	_cleanup(path)
