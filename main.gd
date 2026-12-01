extends Node

const L = preload("res://scripts/locale.gd")
const A = preload("res://scripts/audio.gd")

const CardRunStateScript = preload("res://scripts/card_run_state.gd")
const MissionDataScript = preload("res://scripts/mission_data.gd")
const CardDuelEngineScript = preload("res://scripts/card_duel_engine.gd")
const CardDuelViewScript = preload("res://scripts/card_duel_view.gd")
const SaveManagerScript = preload("res://scripts/save_manager.gd")
const BattleStageScript = preload("res://scripts/battle_stage.gd")
const CommandDeckViewScript = preload("res://scripts/command_deck_view.gd")
const TeamBattleViewScript = preload("res://scripts/team_battle_view.gd")
const CombatEngineScript = preload("res://scripts/combat_engine.gd")
const SynergyScript = preload("res://scripts/synergy.gd")
const CommandBackdropScript = preload("res://scripts/command_backdrop.gd")
const HeroArtScript = preload("res://scripts/hero_art.gd")
const MenuStage3DScript = preload("res://scripts/menu_stage_3d.gd")
const SettingsViewScript = preload("res://scripts/settings_view.gd")
const MetaProgressScript = preload("res://scripts/meta_progress.gd")
const ProfileViewScript = preload("res://scripts/profile_view.gd")
const UiMotionScript = preload("res://scripts/ui_motion.gd")
const CampaignMapModelScript = preload("res://scripts/campaign_map_model.gd")
const CampusMapViewScript = preload("res://scripts/campus_map_view.gd")
const IntroSequenceScript = preload("res://scripts/intro_sequence.gd")
const BG := Color("0e1630")
const ARENA := Color("16224a")
const PANEL := Color("1b2547")
const BORDER := Color("2c3a6b")
const TEXT := Color("f4f7ff")
const MUTED := Color("b4c0e0")
const CYAN := Color("2ee6ff")
const AMBER := Color("ffd23f")
const CORAL := Color("ff5c9d")
const GREEN := Color("3ee58f")

var run_state = CardRunStateScript.new()
var phase: StringName = &"menu"
var shop_offers: Array[Dictionary] = []
var current_enemy: Dictionary = {}
var used_enemy_uids: Array[String] = []
var selected_uid := ""
var last_result: Dictionary = {}
var resolving := false
var hovered_uid := ""
var pending_transition: Variant = true
var result_reveal_index := 0
var result_reveal_complete := false
var result_reveal_generation := 0
var instant_result_reveal := OS.has_feature("headless")
var resolution_transition_hook: Callable
var test_seed := 0
var test_shop_offer_ids: Array[String] = []
var rng := RandomNumberGenerator.new()
# Path save bisa diarahkan oleh tes supaya tidak pernah menimpa save pemain.
var save_path: String = SaveManagerScript.DEFAULT_PATH
var battle_started_ms := 0
var screen: Control
var shop_notice := ""
var team_replay: Dictionary = {}
var team_result_committed := false
var team_generation := 0
var _ui_theme: Theme
var briefing_preview := false
# --- Overlay transisi + entrance menu -------------------------------------
# Durasi dipecah dua fase (fade out lama, bangun baru, fade in baru).
const SCREEN_FADE_SECONDS := 0.22
const MENU_INTRO_FADE := 0.16
const MENU_INTRO_TITLE_SLIDE := 12.0
const MENU_INTRO_PORTRAIT_STEP := 0.055
# Node overlay dibuat sekali lalu dipakai ulang; tidak pernah dibuat ulang dari
# callback sinyal.
var screen_fade: ColorRect
var fade_tween: Tween
var transition_generation := 0
var menu_intro_tween: Tween
var menu_intro_generation := 0
var menu_intro_playing := false
# [{node, delay, slide, final, active}] — referensi node yang sudah dibuat.
var menu_intro_entries: Array[Dictionary] = []
# Hook visual QA: paksa entrance tetap dianimasikan walau run memakai --script.
var force_menu_intro := false
# --- Pengaturan (volume + kurangi animasi) -------------------------------
# Flag disimpan di sini supaya komponen lain bisa membacanya lewat
# is_reduced_motion(); nilainya dimuat dari ConfigFile user://settings.cfg.
var reduced_motion := false
var settings_values: Dictionary = {}
var settings_view: Control
var meta = null
var last_xp_award: Dictionary = {}
var intro_timer = null


func _init() -> void:
	# Mode headless = tes/CI. Dialihkan di _init supaya tes yang hanya
	# meng-instans (tanpa masuk scene tree) tetap tidak menyentuh save pemain.
	# Catatan: OS.has_feature("headless") bernilai false di Godot 4.7 walau
	# dijalankan dengan --headless; yang benar adalah cek nama DisplayServer.
	# Run otomatis (headless atau lewat --script, termasuk skrip uji) TIDAK boleh
	# menyentuh save pemain.
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script"):
		save_path = "user://tests/autorun-%d.json" % Time.get_ticks_usec()
	L.load_lang()
	# Dimuat juga di _init(): _ready() tidak berjalan untuk scene yang hanya
	# di-instans (fixture tes), padahal bus audio sudah harus benar.
	load_settings()
	meta = MetaProgressScript.load_progress()
	UiMotionScript.set_reduced_motion(reduced_motion)


func _ready() -> void:
	# Tema cerah dibangun sekali, lalu dipasang pada setiap tombol yang dibuat
	# controller ini (root scene berupa Node, bukan Control, jadi tidak bisa
	# mewarisi theme dari root).
	_ui_theme = _build_theme()
	load_settings()
	A.bind(self)
	if IntroSequenceScript.should_autoskip_headless() or reduced_motion or (meta != null and meta.intro_seen):
		show_menu()
	else:
		_play_intro()


func load_settings() -> Dictionary:
	# Sumber tunggal setelan: ConfigFile di user://settings.cfg.
	settings_values = SettingsViewScript.load_values()
	reduced_motion = bool(settings_values.get("reduced_motion", false))
	UiMotionScript.set_reduced_motion(reduced_motion)
	SettingsViewScript.apply_audio(settings_values)
	return settings_values.duplicate()


func is_reduced_motion() -> bool:
	return reduced_motion


func _build_theme() -> Theme:
	# Tema Command Center: tombol putih bersudut 10 px dengan bayangan halus,
	# hover teal, dan cincin fokus emas. font_focus_color WAJIB diset: tanpa itu
	# tombol yang difokus keyboard tampil teks putih di atas putih.
	var built := Theme.new()
	built.default_font_size = 13
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 9
		style.content_margin_bottom = 9
		match state:
			"hover":
				style.bg_color = Color("24305a")
				style.border_color = CYAN
				style.set_border_width_all(2)
				style.shadow_color = Color(0.18, 0.9, 1.0, 0.35)
				style.shadow_size = 6
			"pressed":
				style.bg_color = Color("2c3a6b")
				style.border_color = Color("2ee6ff")
				style.set_border_width_all(2)
			"focus":
				# Digambar di atas gaya normal: hanya cincin emas, isi transparan.
				style.bg_color = Color(0, 0, 0, 0)
				style.border_color = AMBER
				style.set_border_width_all(3)
				style.expand_margin_left = 2
				style.expand_margin_right = 2
				style.expand_margin_top = 2
				style.expand_margin_bottom = 2
			"disabled":
				style.bg_color = Color("1a2140")
				style.border_color = Color("2c3a6b")
			_:
				style.bg_color = Color("1b2547")
				style.border_color = BORDER
				style.set_border_width_all(2)
				style.shadow_color = Color(0, 0, 0, 0.45)
				style.shadow_size = 3
				style.shadow_offset = Vector2(0, 2)
		built.set_stylebox(state, "Button", style)
	built.set_color("font_color", "Button", TEXT)
	built.set_color("font_hover_color", "Button", Color("f4f7ff"))
	built.set_color("font_pressed_color", "Button", TEXT)
	built.set_color("font_focus_color", "Button", TEXT)
	built.set_color("font_hover_pressed_color", "Button", TEXT)
	built.set_color("font_disabled_color", "Button", Color("7d8bb5"))
	built.set_color("font_color", "Label", TEXT)
	built.set_font_size("font_size", "Button", 14)
	return built


func start_new_game(deck_size: int = CardRunStateScript.DECK_SIZE) -> void:
	# Preset kesulitan: 3 = pemula (1 depan + 2 belakang), 5 = normal.
	A.sfx("ui_confirm")
	run_state = CardRunStateScript.new()
	run_state.set_deck_size(deck_size)
	run_state.rng_seed = test_seed if test_seed != 0 else Time.get_ticks_usec()
	rng.seed = run_state.rng_seed
	shop_offers.clear()
	used_enemy_uids.clear()
	current_enemy.clear()
	selected_uid = ""
	team_replay = {}
	team_result_committed = false
	shop_notice = ""
	show_shop()


func show_menu() -> void:
	_transition_to(_build_menu)


func _build_menu() -> void:
	phase = &"menu"
	A.play_music("music_menu")
	_drop_screen()
	var backdrop := Control.new()
	backdrop.name = "MenuScreen"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	screen = backdrop
	var art := CommandBackdropScript.new()
	backdrop.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if reduced_motion:
		art.set_motion_enabled(false)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 64)
	margin.add_theme_constant_override("margin_top", 56)
	margin.add_theme_constant_override("margin_right", 64)
	margin.add_theme_constant_override("margin_bottom", 40)
	backdrop.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var title := _add_label(column, L.t("MENU_TITLE"), Color("f4f7ff"), 46)
	title.name = "MenuTitle"
	var subtitle := _add_label(column, L.t("MENU_SUBTITLE"), MUTED, 14)
	subtitle.name = "MenuSubtitle"
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	column.add_child(gap)
	# Dua kolom: aksi di kiri, ringkasan progres di kanan. Sebelumnya semua isi
	# menumpuk di kiri sehingga ~700 px kanan layar kosong.
	var columns := HBoxContainer.new()
	columns.name = "MenuColumns"
	columns.add_theme_constant_override("separation", 24)
	column.add_child(columns)
	var left := VBoxContainer.new()
	left.name = "MenuLeft"
	left.add_theme_constant_override("separation", 14)
	left.custom_minimum_size = Vector2(420, 0)
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	var actions := VBoxContainer.new()
	actions.name = "MenuActions"
	actions.add_theme_constant_override("separation", 14)
	actions.custom_minimum_size = Vector2(420, 0)
	# Blok aksi tidak boleh diregangkan selebar kolom: tombol selebar 1220 px
	# terbaca seperti kontainer kosong.
	actions.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(actions)
	var saved: Dictionary = SaveManagerScript.load_run(save_path)
	var saved_run: Dictionary = saved.get("run", {})
	var intro_nodes: Array[Control] = []
	if not saved_run.is_empty():
		intro_nodes.append(_build_continue_card(actions, saved_run))
	# Dua preset: PEMULA (3 hero) lebih dulu untuk pemain 11-12 tahun, lalu
	# MAIN BARU yang tetap memakai deck 5.
	var beginner := _add_button(actions, L.t("MENU_NEW_GAME_BEGINNER"), start_new_game.bind(CardRunStateScript.DECK_SIZE_BEGINNER))
	beginner.name = "NewGameBeginnerButton"
	beginner.focus_mode = Control.FOCUS_ALL
	beginner.custom_minimum_size = Vector2(420, 46)
	var new_game := _add_button(actions, L.t("MENU_NEW_GAME"), start_new_game)
	new_game.name = "NewGameButton"
	new_game.custom_minimum_size = Vector2(420, 52)
	var continue_button := _add_button(actions, L.t("MENU_CONTINUE"), continue_run)
	continue_button.name = "ContinueButton"
	continue_button.custom_minimum_size = Vector2(420, 52)
	continue_button.disabled = saved.is_empty()
	if continue_button.disabled:
		_make_primary(new_game)
	# CONTINUE adalah aksi utama saat ada checkpoint: beri aksen cyan supaya
	# tidak sama kuat dengan MAIN BARU.
	if not continue_button.disabled:
		continue_button.add_theme_color_override("font_color", CYAN)
		var accent := StyleBoxFlat.new()
		accent.bg_color = Color(PANEL, 0.95)
		accent.border_color = CYAN
		accent.set_border_width_all(2)
		accent.set_corner_radius_all(6)
		accent.content_margin_left = 12
		accent.content_margin_right = 12
		continue_button.add_theme_stylebox_override("normal", accent)
		continue_button.add_theme_stylebox_override("hover", accent)
	# Fokus awal keyboard: LANJUTKAN bila ada save, kalau tidak MAIN BARU (PRD 4.3.6).
	new_game.focus_mode = Control.FOCUS_ALL
	continue_button.focus_mode = Control.FOCUS_ALL
	var first_focus: Button = continue_button if not continue_button.disabled else new_game
	call_deferred("_focus_primary", first_focus)
	var extras_gap := Control.new()
	extras_gap.custom_minimum_size = Vector2(0, 10)
	actions.add_child(extras_gap)
	var extras := HBoxContainer.new()
	extras.name = "MenuExtras"
	extras.add_theme_constant_override("separation", 8)
	extras.alignment = BoxContainer.ALIGNMENT_BEGIN
	extras.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	actions.add_child(extras)
	var howto := _add_button(extras, L.t("MENU_HOW_TO_PLAY"), show_how_to_play)
	howto.name = "HowToPlayButton"
	howto.custom_minimum_size = Vector2(134, 44)
	var lang_button := _add_button(extras, L.t("MENU_LANGUAGE") % L.get_lang().to_upper(), _toggle_language)
	lang_button.name = "LanguageButton"
	lang_button.custom_minimum_size = Vector2(134, 44)
	var map_button := _add_button(extras, L.t("MAP_TITLE"), show_campaign_map)
	map_button.name = "CampaignMapButton"
	map_button.custom_minimum_size = Vector2(134, 44)
	# Ringkasan progres + pratinjau lima avatar mengisi sisi kanan.
	var spotlight := _build_menu_spotlight(columns, saved)
	var portraits := spotlight.find_children("MenuPortrait*", "Control", true, false)
	var tagline := _add_label(left, L.t("MENU_TAGLINE"), Color("b4c0e0"), 13)
	tagline.name = "MenuTagline"
	# Tombol pengaturan memakai posisi yang sama dengan tombol bahasa toko
	# (1146, 56) supaya kedua layar punya titik masuk yang konsisten.
	var settings_button := _add_button(backdrop, _bi("PENGATURAN", "SETTINGS"), show_settings)
	settings_button.name = "SettingsButton"
	settings_button.custom_minimum_size = Vector2(110, 30)
	settings_button.position = Vector2(1146, 56)
	settings_button.size = Vector2(110, 30)
	settings_button.add_theme_font_size_override("font_size", 11)
	# PROFIL duduk tepat di bawah PENGATURAN: dua pintu masuk yang sama-sama
	# bukan aksi run, jadi tidak boleh bersaing dengan MAIN BARU/LANJUTKAN.
	var profile_button := _add_button(backdrop, L.t("PROFILE_MENU"), show_profile)
	profile_button.name = "ProfileButton"
	profile_button.custom_minimum_size = Vector2(110, 30)
	profile_button.position = Vector2(1146, 92)
	profile_button.size = Vector2(110, 30)
	profile_button.add_theme_font_size_override("font_size", 11)
	# Urutan entrance: judul (geser 12 px), subjudul, lima portrait bergiliran,
	# lalu blok aksi. Semua node sudah dibuat di sini; tween hanya mengubah
	# alpha/posisi, tidak pernah membangun ulang layar.
	var entries: Array[Dictionary] = []
	entries.append({"node": title, "delay": 0.0, "slide": MENU_INTRO_TITLE_SLIDE})
	entries.append({"node": subtitle, "delay": 0.09, "slide": 0.0})
	for index in portraits.size():
		entries.append({"node": portraits[index], "delay": 0.17 + index * MENU_INTRO_PORTRAIT_STEP, "slide": 0.0})
	var actions_delay := 0.17 + portraits.size() * MENU_INTRO_PORTRAIT_STEP + 0.04
	for node in intro_nodes:
		entries.append({"node": node, "delay": actions_delay - 0.02, "slide": 0.0})
	for node in [beginner, new_game, continue_button, extras]:
		entries.append({"node": node, "delay": actions_delay, "slide": 0.0})
	entries.append({"node": spotlight, "delay": actions_delay, "slide": 0.0})
	_focus_primary(continue_button if not continue_button.disabled else new_game)
	_start_menu_intro(entries)


func _menu_stage_cards(saved: Dictionary) -> Array:
	# Kartu yang tampil di panggung 3D = isi deck aktif. Urutan uid di "deck"
	# dipetakan ke id kartu lewat "collection"; tidak ada data karangan.
	var source: Dictionary = {}
	if run_state != null and run_state.deck.size() > 0:
		source = run_state.to_dictionary()
	elif not saved.is_empty():
		source = saved
	var ids := {}
	for item in source.get("collection", []):
		if item is Dictionary:
			ids[str(item.get("uid", ""))] = str(item.get("id", ""))
	var cards: Array = []
	for uid in source.get("deck", []):
		var card_id: String = str(ids.get(str(uid), ""))
		if not card_id.is_empty() and not cards.has(card_id):
			cards.append(card_id)
		if cards.size() >= CardRunStateScript.DECK_SIZE:
			break
	if cards.is_empty():
		# Tanpa save: tunjukkan tiga hero yang paling sering jadi awal run.
		cards = ["titan", "bot", "guard"]
	return cards


func _build_menu_spotlight(parent: Control, saved: Dictionary) -> PanelContainer:
	# Isi kanan menu. Semua angka dibaca dari run_state atau checkpoint tersimpan,
	# tidak ada nilai karangan.
	var summary: Dictionary = _menu_summary(saved)
	var panel := PanelContainer.new()
	panel.name = "MenuSpotlight"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel", _frame_style(Color(PANEL, 0.96), BORDER, 14))
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.name = "SpotlightColumn"
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	var heading := _add_label(column, _bi("KEMAJUAN LEGION", "LEGION PROGRESS"), CYAN, 18)
	heading.name = "SpotlightHeading"
	var status := _add_label(column, _spotlight_status(summary), MUTED, 11)
	status.name = "SpotlightStatus"
	var grid := GridContainer.new()
	grid.name = "SpotlightStats"
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	_spotlight_stat(grid, "StatMission", _bi("MISI", "MISSION"), "%d/5" % int(summary.mission))
	_spotlight_stat(grid, "StatHp", _bi("HP MARKAS", "BASE HP"), "%d" % int(summary.hp))
	_spotlight_stat(grid, "StatCoins", _bi("KOIN", "COINS"), "%d" % int(summary.coins))
	_spotlight_stat(grid, "StatCards", _bi("KARTU", "CARDS"), "%d" % int(summary.cards))
	var roster_heading := _add_label(column, _bi("LEGIUN INTI · LIMA AVATAR", "CORE LEGION · FIVE AVATARS"), CYAN, 11)
	roster_heading.name = "SpotlightRosterHeading"
	var roster := HBoxContainer.new()
	roster.name = "MenuRoster"
	roster.add_theme_constant_override("separation", 6)
	column.add_child(roster)
	var portrait_ids := ["drone", "bot", "sniper", "blade", "guard"]
	for index in portrait_ids.size():
		var portrait := HeroArtScript.new()
		portrait.name = "MenuPortrait%d" % index
		portrait.custom_minimum_size = Vector2(116, 116)
		portrait.configure(CardData.get_card(portrait_ids[index]), 1, "player")
		portrait.set_uid(index)
		if reduced_motion:
			portrait.set_motion_enabled(false)
		# Hover cincin tipe: portrait harus menerima mouse; tidak ada tombol
		# di bawahnya, jadi klik tidak hilang.
		portrait.mouse_filter = Control.MOUSE_FILTER_STOP
		portrait.mouse_entered.connect(portrait.set_hovered.bind(true))
		portrait.mouse_exited.connect(portrait.set_hovered.bind(false))
		roster.add_child(portrait)
	# Panggung 3D hanya di layar sungguhan: saat headless tes tetap memakai
	# lima avatar 2D supaya deterministik dan tidak butuh GPU.
	if DisplayServer.get_name() != "headless":
		var stage_3d := MenuStage3DScript.new()
		stage_3d.name = "MenuStage3D"
		stage_3d.setup(reduced_motion, _menu_stage_cards(saved))
		column.add_child(stage_3d)
		roster.visible = false
		roster_heading.text = _bi("LEGIUN INTI · TIGA HERO 3D", "CORE LEGION · THREE 3D HEROES")
	# Menu tidak tahu mode run mana yang akan dipilih, jadi tip memakai kalimat
	# netral; angka 3/5 hanya muncul di tombol preset dan layar toko.
	var tip := _add_label(column, L.t("SHOP_HINT"), AMBER, 11)
	tip.name = "SpotlightTip"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(600, 0)
	return panel


func _spotlight_stat(parent: Control, node_name: String, caption: String, value: String) -> void:
	var caption_label := _add_label(parent, caption, MUTED, 11)
	caption_label.name = node_name + "Label"
	var value_label := _add_label(parent, value, CYAN, 15)
	value_label.name = node_name


func _menu_summary(saved: Dictionary) -> Dictionary:
	# Tanpa save: nilai default CardRunState (run baru). Dengan save: isi
	# checkpoint apa adanya (disimpan sebagai string oleh to_dictionary).
	var saved_run: Dictionary = saved.get("run", {})
	if saved_run.is_empty():
		return {
			"mission": run_state.mission, "hp": run_state.hp, "coins": run_state.coins,
			"cards": run_state.collection.size(), "lifecycle": run_state.lifecycle, "saved": false,
		}
	var collection: Variant = saved_run.get("collection", [])
	return {
		"mission": clampi(int(str(saved_run.get("mission", 1))), 1, 5),
		"hp": int(str(saved_run.get("hp", 100))),
		"coins": int(str(saved_run.get("coins", 0))),
		"cards": collection.size() if collection is Array else 0,
		"lifecycle": StringName(str(saved_run.get("lifecycle", "deck"))),
		"saved": true,
	}


func _spotlight_status(summary: Dictionary) -> String:
	var state := _lifecycle_text(summary.lifecycle)
	if bool(summary.saved):
		return _bi("CHECKPOINT TERSIMPAN · %s", "SAVED CHECKPOINT · %s") % state
	return _bi("RUN BARU · %s", "NEW RUN · %s") % state


func _lifecycle_text(lifecycle: StringName) -> String:
	match lifecycle:
		&"active":
			return _bi("SEDANG BERJALAN", "IN PROGRESS")
		&"reward":
			return _bi("HADIAH BELUM DIPILIH", "REWARD PENDING")
		&"retry":
			return _bi("SIAP COBA LAGI", "READY TO RETRY")
		&"champion":
			return _bi("JUARA KAMPUS", "CAMPUS CHAMPION")
		&"game_over":
			return "GAME OVER"
	return _bi("SIAP TEMPUR", "READY TO DEPLOY")


func show_settings() -> void:
	_transition_to(_build_settings)


func _build_settings() -> void:
	# Panel pengaturan dibangun sebagai layar sendiri supaya tombol TUTUP bisa
	# kembali ke menu lewat jalur transisi yang sama dengan layar lain.
	phase = &"settings"
	_drop_screen()
	var backdrop := ColorRect.new()
	backdrop.name = "SettingsScreen"
	backdrop.color = BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	screen = backdrop
	var art := CommandBackdropScript.new()
	backdrop.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.set_motion_enabled(false)
	settings_view = SettingsViewScript.new()
	backdrop.add_child(settings_view)
	settings_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Sama seperti tombol lain: di dalam pohon sinyal ditunda supaya layar tidak
	# dibangun ulang di tengah callback input.
	var flag := CONNECT_DEFERRED if is_inside_tree() else 0
	settings_view.closed.connect(_close_settings, flag)
	settings_view.values_changed.connect(_on_settings_changed, flag)


func _on_settings_changed(music: float, sfx: float, reduced: bool) -> void:
	# Nilai sudah disimpan + diterapkan SettingsView ke bus audio; controller
	# hanya menyimpan salinan supaya is_reduced_motion() selalu mutakhir.
	settings_values = {"music": music, "sfx": sfx, "reduced_motion": reduced}
	reduced_motion = reduced
	UiMotionScript.set_reduced_motion(reduced_motion)


func _close_settings() -> void:
	settings_view = null
	show_menu()


func show_profile() -> void:
	_transition_to(_build_profile)


func _build_profile() -> void:
	# Layar profil memakai latar polos + kartu sendiri (ProfileView) supaya semua
	# isinya satu komponen yang bisa diuji tanpa scene utama.
	phase = &"profile"
	_drop_screen()
	var backdrop := ColorRect.new()
	backdrop.name = "ProfileScreen"
	backdrop.color = BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	screen = backdrop
	if meta == null:
		meta = MetaProgressScript.new()
	var view := ProfileViewScript.new()
	backdrop.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.configure(meta, ProfileViewScript.default_rewards())
	view.closed.connect(_close_profile, CONNECT_DEFERRED if is_inside_tree() else 0)


func _close_profile() -> void:
	show_menu()


func show_how_to_play() -> void:
	# Layar bantuan statis: empat langkah sesuai alur 5v5 yang berjalan sekarang.
	phase = &"menu"
	var body := _new_screen(L.t("HOWTO_TITLE"), L.t("MENU_SUBTITLE"))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	body.add_child(column)
	for key in ["HOWTO_STEP_1", "HOWTO_STEP_2", "HOWTO_STEP_3", "HOWTO_STEP_4"]:
		var step := _add_label(column, L.t(key), TEXT, 15)
		step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		step.custom_minimum_size = Vector2(1120, 0)
	_add_label(column, L.t("HOWTO_FOOTER"), MUTED, 13)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	footer.name = "HowToFooter"
	body.add_child(footer)
	var back := _add_button(footer, L.t("COMMON_BACK"), show_menu)
	back.name = "HowToBack"


func _toggle_language() -> void:
	L.toggle_lang()
	L.save_lang()
	# Hanya layar statis yang dibangun ulang; pertempuran tidak boleh diulang
	# hanya karena bahasa berubah.
	match phase:
		&"shop":
			show_shop()
		&"briefing":
			show_briefing()
		&"settings":
			show_settings()
		&"profile":
			show_profile()
		&"menu":
			show_menu()
		_:
			show_menu()


func continue_run() -> bool:
	var saved: Dictionary = SaveManagerScript.load_run(save_path)
	if saved.is_empty():
		return false
	var restored = CardRunStateScript.new()
	if not restored.from_dictionary(saved.run):
		return false
	run_state = restored
	rng.seed = run_state.rng_seed
	shop_offers.clear()
	current_enemy.clear()
	selected_uid = ""
	hovered_uid = ""
	last_result = {}
	resolving = false
	team_replay = {}
	team_result_committed = false
	shop_notice = ""
	_rebuild_used_enemy_uids()
	# Checkpoint harus membuka layar yang sama dengan posisi tersimpan. Dulu
	# Continue selalu masuk toko, sehingga misi aktif tidak bisa dilanjutkan
	# (start_mission ditolak lifecycle aktif) dan progres ronde hilang.
	match run_state.lifecycle:
		&"active":
			# Checkpoint ronde pertama = briefing. Checkpoint ronde yang sudah
			# diresolve tetap dibuka di layar duel; membukanya sebagai battle
			# 5v5 mensimulasikan ulang seluruh misi.
			if run_state.enemy_index == 0:
				show_briefing()
			else:
				show_duel()
		&"reward":
			show_reward()
		&"champion", &"game_over":
			show_run_end(run_state.lifecycle)
		_:
			show_shop()
	return true


func _rebuild_used_enemy_uids() -> void:
	used_enemy_uids.clear()
	for index in run_state.enemy_index:
		used_enemy_uids.append("enemy-%d" % index)


func show_shop() -> void:
	_transition_to(_build_shop)


func _build_shop() -> void:
	phase = &"shop"
	A.play_music("music_menu")
	if shop_offers.is_empty():
		_refresh_offers()
	_drop_screen()
	var deck_view := CommandDeckViewScript.new()
	deck_view.configure(run_state, shop_offers, selected_uid, shop_notice)
	deck_view.buy_requested.connect(buy_offer, CONNECT_DEFERRED)
	deck_view.reroll_requested.connect(reroll_shop, CONNECT_DEFERRED)
	deck_view.launch_requested.connect(open_briefing, CONNECT_DEFERRED)
	deck_view.select_requested.connect(_select_command_unit, CONNECT_DEFERRED)
	deck_view.slot_requested.connect(_command_slot, CONNECT_DEFERRED)
	deck_view.sell_requested.connect(_sell_selected, CONNECT_DEFERRED)
	deck_view.bench_requested.connect(_bench_selected, CONNECT_DEFERRED)
	add_child(deck_view)
	screen = deck_view
	# Tombol bahasa di layar toko: hanya mengganti bahasa, tidak menyentuh run.
	var shop_lang := Button.new()
	shop_lang.name = "ShopLanguageButton"
	shop_lang.text = L.t("MENU_LANGUAGE") % L.get_lang().to_upper()
	shop_lang.position = Vector2(1146, 56)
	shop_lang.size = Vector2(108, 26)
	shop_lang.add_theme_font_size_override("font_size", 11)
	shop_lang.pressed.connect(_toggle_language, CONNECT_DEFERRED)
	deck_view.add_child(shop_lang)
	SaveManagerScript.save_run(run_state, save_path)


func buy_offer(index: int) -> bool:
	if index < 0 or index >= shop_offers.size():
		return false
	var offer := shop_offers[index]
	var purchase: Dictionary = run_state.purchase_card(str(offer.card_id))
	if not purchase.ok:
		A.sfx("ui_error")
		shop_notice = L.t("SHOP_NOTICE_POOR") % CardData.get_card(str(offer.card_id)).get("name", "")
		show_shop()
		return false
	A.sfx("ui_confirm")
	shop_notice = _bi("%s MASUK ARSENAL", "%s JOINED THE ARSENAL") % CardData.get_card(str(offer.card_id)).get("name", "")
	if not purchase.merges.is_empty():
		var merge: Dictionary = purchase.merges.back()
		# Umpan balik merge otomatis: tiga salinan -> ★★, sembilan -> ★★★.
		shop_notice = L.t("SHOP_NOTICE_MERGE") % ["★".repeat(int(merge.stars)), CardData.get_card(str(offer.card_id)).get("name", "")]
	# Recruitment goes to the bench. Formation is an explicit player choice.
	selected_uid = ""
	shop_offers[index] = _random_offer()
	show_shop()
	return true


func reroll_shop() -> bool:
	# Biaya naik tiap reroll dalam ronde yang sama (PRD 4.6C).
	if phase != &"shop" or not run_state.can_reroll():
		return false
	if not run_state.reroll():
		return false
	A.sfx("ui_confirm")
	shop_notice = L.t("SHOP_NOTICE_REROLL")
	_refresh_offers()
	show_shop()
	return true


func toggle_deck(uid: String) -> bool:
	# Jalur satu-klik lama: dipakai tes alur toko lama dan tetap sah untuk
	# menambah/menghapus unit dari lineup tanpa memilih slot lebih dulu.
	var deck: Array = run_state.deck.duplicate()
	if uid in deck:
		deck.erase(uid)
	elif deck.size() < run_state.deck_size:
		deck.append(uid)
	else:
		return false
	run_state.deck.clear()
	for deck_uid in deck:
		run_state.deck.append(deck_uid)
	show_shop()
	return true


func _select_command_unit(uid: String) -> void:
	if phase != &"shop" and phase != &"retry":
		return
	if selected_uid == uid:
		selected_uid = ""
	elif uid not in run_state.deck and run_state.deck.size() < run_state.deck_size:
		# Klik unit cadangan = pilih + isi slot kosong pertama.
		if run_state.set_slot(uid, run_state.deck.size()):
			selected_uid = uid
			shop_notice = _bi("%s MASUK FORMASI", "%s JOINED THE FORMATION") % CardData.get_card(str(_instance(uid).card_id)).get("name", "")
	else:
		selected_uid = uid
	show_shop()


func _clear_selection() -> void:
	if selected_uid.is_empty():
		return
	selected_uid = ""
	shop_notice = L.t("SHOP_NOTICE_DESELECT")
	show_shop()


func _command_slot(index: int) -> void:
	if phase != &"shop" and phase != &"retry":
		return
	if selected_uid.is_empty():
		if index < run_state.deck.size():
			selected_uid = run_state.deck[index]
			shop_notice = L.t("SHOP_NOTICE_SELECTED")
		else:
			shop_notice = L.t("SHOP_NOTICE_PICK_FIRST")
		show_shop()
		return
	if index < run_state.deck.size() and run_state.deck[index] == selected_uid:
		selected_uid = ""
		show_shop()
		return
	if run_state.set_slot(selected_uid, index):
		var name: String = CardData.get_card(str(_instance(selected_uid).card_id)).get("name", "")
		var front: int = run_state.front_count()
		var row_label: String = L.t("TEAM_BATTLE_FRONT_LABEL") if index < front else L.t("TEAM_BATTLE_BACK_LABEL")
		var slot_number: int = index + 1 if index < front else index - front + 1
		shop_notice = _bi("%s → POSISI %s %d", "%s → POSITION %s %d") % [name, row_label, slot_number]
		selected_uid = ""
	else:
		shop_notice = L.t("SHOP_NOTICE_SLOT_BLOCKED")
	show_shop()


func _sell_selected() -> void:
	if selected_uid.is_empty():
		return
	var name: String = CardData.get_card(str(_instance(selected_uid).card_id)).get("name", "")
	if run_state.sell_card(selected_uid):
		shop_notice = _bi("%s DIJUAL · KOIN DIKEMBALIKAN", "%s SOLD · COINS REFUNDED") % name
		selected_uid = ""
	else:
		shop_notice = L.t("SHOP_NOTICE_SELL_BLOCKED")
	show_shop()


func _bench_selected() -> void:
	if selected_uid.is_empty() or selected_uid not in run_state.deck:
		return
	run_state.deck.erase(selected_uid)
	shop_notice = L.t("SHOP_NOTICE_BENCH")
	show_shop()


func can_start_mission() -> bool:
	return run_state.deck_size in CardRunStateScript.DECK_PRESETS and run_state.deck.size() == run_state.deck_size


func open_briefing() -> bool:
	# Fase intel: pemain melihat deck lawan SEBELUM komit. Deck belum dikunci,
	# jadi formasi/kartu masih bisa diubah lewat tombol KEMBALI.
	if run_state.lifecycle not in [&"deck", &"retry"] or run_state.deck.size() != run_state.deck_size:
		A.sfx("ui_error")
		return false
	A.sfx("ui_confirm")
	briefing_preview = true
	show_briefing()
	return true


func _commit_briefing() -> void:
	if run_state.lifecycle in [&"deck", &"retry"]:
		if not run_state.start_mission():
			A.sfx("ui_error")
			return
		A.sfx("ui_confirm")
		SaveManagerScript.save_run(run_state, save_path)
	show_team_battle()


func start_mission() -> bool:
	if not run_state.start_mission():
		A.sfx("ui_error")
		return false
	A.sfx("ui_confirm")
	used_enemy_uids.clear()
	current_enemy.clear()
	team_replay = {}
	team_result_committed = false
	SaveManagerScript.save_run(run_state, save_path)
	# Flow resmi: toko/deck -> briefing -> replay 5v5. Briefing tetap satu-satunya
	# tempat pemain melihat deck lawan sebelum komit, jadi simulasi belum jalan.
	show_briefing()
	return true


func _team_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Array[Dictionary] = run_state.lineup()
	var bonus: Dictionary = SynergyScript.compute(_enriched_entries(raw))
	for item in raw:
		var entry: Dictionary = item.duplicate(true)
		entry.card = CardData.get_card(str(entry.card_id))
		entry.bonus = bonus
		result.append(entry)
	return result


func _enriched_entries(entries: Array) -> Array:
	var result: Array = []
	for item in entries:
		var entry: Dictionary = item.duplicate(true)
		entry.card = CardData.get_card(str(entry.card_id))
		result.append(entry)
	return result


func _enemy_team_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var mission: Dictionary = MissionDataScript.get_mission(run_state.mission)
	var raw: Array = mission.get("enemy_deck", [])
	# Lawan memakai jumlah hero yang sama dengan preset pemain (3 atau 5).
	var limit: int = mini(run_state.deck_size, raw.size())
	var front: int = run_state.front_count()
	for i in limit:
		var source: Dictionary = raw[i]
		result.append({
			"uid": "mission-%d-enemy-%d" % [run_state.mission, i],
			"card_id": str(source.card_id),
			"card": CardData.get_card(str(source.card_id)),
			"level": int(source.get("level", 1)), "stars": int(source.get("stars", 1)),
			"row": "front" if i < front else "back",
		})
	var bonus: Dictionary = SynergyScript.compute(_enriched_entries(result))
	for entry in result:
		entry.bonus = bonus
	return result


func show_team_battle() -> void:
	if run_state.lifecycle != &"active":
		return
	A.play_music("music_battle")
	phase = &"battle"
	_drop_screen()
	var host := Control.new()
	host.name = "TeamBattleScreen"
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(host)
	screen = host
	var player_entries: Array[Dictionary] = _team_entries()
	var enemy_entries: Array[Dictionary] = _enemy_team_entries()
	if team_replay.is_empty():
		# Seed only from persistent run state: Continue before replay end rebuilds
		# exactly same battle and has no result to resolve yet. Jumlah kekalahan
		# beruntun ikut masuk seed supaya percobaan ulang setelah kalah tidak
		# memutar pertempuran yang identik, tetapi tetap deterministik per save.
		var attempt: int = int(run_state.consecutive_losses)
		team_replay = CombatEngineScript.simulate(player_entries, enemy_entries, int(run_state.rng_seed) + run_state.mission * 1009 + attempt * 7919)
	team_result_committed = false
	team_generation += 1
	var view := TeamBattleViewScript.new()
	view.name = "TeamBattleView"
	view.reduced_motion = reduced_motion
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(view)
	view.configure(player_entries, enemy_entries, team_replay)
	# Initial sort happens before the autowrap hint knows its width, which clamps
	# the transport panel to an oversized minimum. Re-run layout once the
	# container has real widths so the footer sits inside the 720px viewport.
	view.call_deferred("_layout")
	view.replay_finished.connect(_on_team_replay_finished.bind(team_generation))


func _on_team_replay_finished(generation: int) -> void:
	if generation != team_generation or team_result_committed or phase != &"battle":
		return
	team_result_committed = true
	var winner: StringName = StringName(team_replay.get("winner", "draw"))
	var transition: StringName = run_state.resolve_team_battle(winner)
	_award_run_xp(transition)
	A.sfx("result_win" if winner == &"player" else ("result_draw" if winner == &"draw" else "result_lose"))
	pending_transition = transition
	SaveManagerScript.save_run(run_state, save_path)
	# Keep replay snapshots until the result screen has rendered survivors.
	# Replay emits from a mouse callback too (Skip). Commit is synchronous, but
	# screen replacement remains deferred.
	call_deferred("_show_team_outcome", transition, generation)


func _show_team_outcome(transition: StringName, generation: int) -> void:
	if generation != team_generation or phase != &"battle":
		return
	if transition in [&"reward", &"retry", &"champion", &"game_over"]:
		show_team_result(transition)
	elif transition == &"draw":
		show_team_result(&"retry")
	else:
		show_shop()


func _award_run_xp(transition: StringName) -> void:
	if meta == null:
		return
	var gained := 0
	if transition in [&"reward", &"champion"]:
		gained = MetaProgressScript.xp_win(run_state.mission)
		if transition == &"champion":
			gained += MetaProgressScript.xp_champion_bonus()
	else:
		gained = MetaProgressScript.xp_loss()
	last_xp_award = meta.add_xp(gained)
	if transition in [&"champion", &"game_over"]:
		meta.record_run_completed()
	meta.save()


func show_team_result(transition: StringName) -> void:
	A.play_music("music_result")
	# Hasil tempur 5v5: pemenang, unit yang selamat, dan tiga pilihan hadiah.
	# Hadiah baru benar-benar dipilih di layar reward supaya tidak ada klaim ganda.
	phase = &"result"
	pending_transition = transition
	var replay: Dictionary = team_replay
	var winner: StringName = StringName(replay.get("winner", "draw"))
	var won: bool = transition in [&"reward", &"champion"]
	var mission: Dictionary = MissionDataScript.get_mission(run_state.mission)
	var body := _new_screen(L.t("TEAM_RESULT_TITLE"), _bi("MISI %d · %s · %s", "MISSION %d · %s · %s") % [run_state.mission, mission.get("location", ""), mission.get("name", "")])
	var verdict := _add_label(body, L.t("TEAM_RESULT_WIN") if won else (L.t("TEAM_RESULT_LOSE") if winner == &"enemy" else L.t("RESULT_DRAW")), GREEN if won else CORAL, 24)
	verdict.name = "TeamResultVerdict"
	_add_label(body, L.t("TEAM_RESULT_SUMMARY") % [run_state.coins, run_state.hp, int(replay.get("actions", 0))], MUTED, 12)
	_add_label(body, L.t("TEAM_RESULT_SURVIVORS_COUNT") % [_alive_entries(replay.get("player", [])).size(), run_state.deck_size], CYAN, 12)
	if meta != null and not last_xp_award.is_empty():
		var gained := int(last_xp_award.get("gained", 0))
		var xp_line := _add_label(body, L.t("RESULT_XP_GAINED") % [gained, meta.rank], AMBER, 15)
		xp_line.name = "ResultXp"
		var count_up := UiMotionScript.effective_duration(UiMotionScript.Kind.COUNT_UP)
		if count_up > 0.0 and xp_line.is_inside_tree() and not _automated_ui():
			var rank_now: int = meta.rank
			xp_line.text = L.t("RESULT_XP_GAINED") % [0, rank_now]
			var tween := xp_line.create_tween()
			tween.tween_method(func(v: float) -> void: xp_line.text = L.t("RESULT_XP_GAINED") % [int(v), rank_now], 0.0, float(gained), count_up)
		if bool(last_xp_award.get("ranked_up", false)):
			var up := _add_label(body, L.t("END_RANK_UP") % int(last_xp_award.get("new_rank", meta.rank)), CORAL, 14)
			up.name = "ResultRankUp"
	var survivors := HBoxContainer.new()
	survivors.name = "ResultSurvivors"
	survivors.add_theme_constant_override("separation", 8)
	body.add_child(survivors)
	var alive: Array = _alive_entries(replay.get("player", []))
	for index in alive.size():
		var unit: Dictionary = alive[index]
		var tile := PanelContainer.new()
		tile.name = "SurvivorUnit%d" % index
		tile.custom_minimum_size = Vector2(176, 118)
		tile.add_theme_stylebox_override("panel", _frame_style(PANEL, GREEN, 8))
		survivors.add_child(tile)
		var art := HeroArtScript.new()
		art.custom_minimum_size = Vector2(56, 56)
		art.configure(CardData.get_card(str(unit.card_id)), int(unit.get("level", 1)), "player")
		var column := VBoxContainer.new()
		tile.add_child(column)
		column.add_child(art)
		var label := _add_label(column, "%s\nHP %d/%d · %s" % [str(unit.name), int(unit.hp), int(unit.max_hp), _element_text(unit.element)], TEXT, 11)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if alive.is_empty():
		_add_label(survivors, L.t("TEAM_RESULT_NOBODY"), MUTED, 12)
	if won:
		var rewards := _add_label(body, L.t("TEAM_RESULT_REWARDS"), AMBER, 13)
		rewards.name = "ResultRewards"
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	body.add_child(footer)
	_add_menu_button(footer)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	if transition == &"reward":
		var claim := _add_button(footer, L.t("TEAM_RESULT_CLAIM"), show_reward)
		claim.name = "ClaimReward"
		claim.custom_minimum_size = Vector2(240, 46)
		_make_primary(claim)
	else:
		var cont := _add_button(footer, L.t("TEAM_RESULT_ADVANCE"), show_run_end.bind(transition))
		cont.name = "ContinueResult"
		cont.custom_minimum_size = Vector2(240, 46)
		_make_primary(cont)


func _alive_entries(units: Variant) -> Array:
	var result: Array = []
	if not (units is Array):
		return result
	for unit in units:
		if unit is Dictionary and bool(unit.get("alive", false)) and int(unit.get("hp", 0)) > 0:
			result.append(unit)
	return result


func show_briefing() -> void:
	_transition_to(_build_briefing)


func _build_briefing() -> void:
	A.play_music("music_battle")
	phase = &"briefing"
	var mission: Dictionary = MissionDataScript.get_mission(run_state.mission)
	var body := _new_screen(L.t("BRIEF_TITLE") % [run_state.mission, mission.location], mission.name)
	if briefing_preview:
		var note := _add_label(body, L.t("BRIEF_PREVIEW_NOTE"), AMBER, 12)
		note.name = "BriefingPreviewNote"
	# Teks label ini dipaku apa adanya oleh tests/test_card_duel_flow.gd
	# ("OPPONENT STYLE"), sedangkan kunci BRIEF_OPPONENT sudah dipakai layar lain.
	_add_label(body, L.t("BRIEF_OPPONENT") % [mission.name, _mission_theme(run_state.mission, str(mission.theme))], MUTED, 13)
	_add_label(body, L.t("BRIEF_REWARD"), AMBER, 12)
	# Dua baris terpisah: lima kartu lawan + lima kartu pemain. Sebelumnya dua
	# deck diletakkan berdampingan sehingga melebar >1400 px dan tombol terdorong
	# keluar dari layar 1280 px.
	_add_label(body, L.t("BRIEF_ENEMY_DECK_COUNT") % mini(run_state.deck_size, mission.enemy_deck.size()), CORAL, 12)
	var enemy_row := HBoxContainer.new()
	enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemy_row.add_theme_constant_override("separation", 10)
	body.add_child(enemy_row)
	for index in mini(run_state.deck_size, mission.enemy_deck.size()):
		var enemy_entry: Dictionary = mission.enemy_deck[index]
		var enemy_column := VBoxContainer.new()
		enemy_column.add_theme_constant_override("separation", 2)
		enemy_row.add_child(enemy_column)
		var enemy_view := _card_view({"uid": "brief-enemy-%d" % index, "card_id": enemy_entry.card_id, "level": enemy_entry.level, "mini": true}, &"enemy")
		enemy_view.name = "EnemyBriefingCard%d" % index
		enemy_column.add_child(enemy_view)
		var card_data: Dictionary = CardData.get_card(str(enemy_entry.card_id))
		var element := _add_label(enemy_column, "%s · %s" % [_element_text(card_data.get("element", "")), str(card_data.get("type", "")).to_upper()], CORAL, 11)
		element.name = "EnemyBriefingElement%d" % index
		element.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_label(body, L.t("BRIEF_PLAYER_DECK"), CYAN, 12)
	var deck_row := HBoxContainer.new()
	deck_row.alignment = BoxContainer.ALIGNMENT_CENTER
	deck_row.add_theme_constant_override("separation", 10)
	body.add_child(deck_row)
	for uid in run_state.deck:
		var briefing_item := _instance(uid)
		briefing_item.mini = true
		var view := _card_view(briefing_item, &"briefing")
		view.name = "BriefingCard%s" % uid
		deck_row.add_child(view)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_menu_button(footer)
	footer.add_child(footer_spacer)
	var preview: bool = run_state.lifecycle in [&"deck", &"retry"]
	if preview:
		var back := _add_button(footer, L.t("END_BACK_TO_SHOP"), show_shop)
		back.name = "BriefingBack"
		back.custom_minimum_size = Vector2(240, 46)
	var ready := _add_button(footer, L.t("BRIEF_COMMIT") if preview else L.t("BRIEF_READY"), _commit_briefing if preview else show_team_battle)
	ready.name = "ReadyButton"
	ready.custom_minimum_size = Vector2(260, 46)
	_make_primary(ready)


func show_duel() -> void:
	if run_state.lifecycle != &"active":
		return
	var entering_duel := phase != &"duel"
	phase = &"duel"
	if entering_duel:
		selected_uid = ""
		hovered_uid = ""
	var enemy_data: Dictionary = MissionDataScript.get_mission(run_state.mission).enemy_deck[run_state.enemy_index]
	current_enemy = enemy_data.duplicate()
	current_enemy.uid = "enemy-%d" % run_state.enemy_index
	current_enemy.used = current_enemy.uid in used_enemy_uids
	var body := _new_screen(_bi("RONDE %d/5", "ROUND %d/5") % (run_state.enemy_index + 1), _bi("KAMU %d  ·  %d LAWAN", "YOU %d  ·  %d ENEMY") % [run_state.player_score, run_state.enemy_score])
	var arena := HBoxContainer.new()
	arena.name = "Arena"
	arena.add_theme_constant_override("separation", 20)
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(arena)
	var enemy_side := VBoxContainer.new()
	enemy_side.add_theme_constant_override("separation", 6)
	enemy_side.custom_minimum_size = Vector2(180, 0)
	arena.add_child(enemy_side)
	_add_label(enemy_side, L.t("DUEL_ENEMY_CARD"), CORAL, 11)
	var compact_enemy := current_enemy.duplicate()
	compact_enemy.compact = true
	var enemy_view := _card_view(compact_enemy, &"enemy")
	enemy_view.name = "EnemyCard"
	enemy_side.add_child(enemy_view)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 6)
	arena.add_child(middle)
	var versus := _add_label(middle, "VS", MUTED, 20)
	versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for relation in ["POWER › SPEED", "SPEED › TECHNIQUE", "TECHNIQUE › POWER"]:
		var relation_label := _add_label(middle, relation, MUTED, 11)
		relation_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var chosen_side := VBoxContainer.new()
	chosen_side.add_theme_constant_override("separation", 6)
	chosen_side.custom_minimum_size = Vector2(180, 0)
	arena.add_child(chosen_side)
	_add_label(chosen_side, L.t("DUEL_YOUR_PICK"), CYAN, 11)
	var selected_slot := VBoxContainer.new()
	selected_slot.name = "SelectedSlot"
	chosen_side.add_child(selected_slot)
	_add_label(body, L.t("DUEL_PICK_HINT"), CYAN, 11)
	var tray := HBoxContainer.new()
	tray.name = "Tray"
	tray.alignment = BoxContainer.ALIGNMENT_CENTER
	tray.add_theme_constant_override("separation", 12)
	body.add_child(tray)
	for uid in run_state.deck:
		var item := _instance(uid)
		item.used = uid in run_state.used_uids
		item.selected = uid == selected_uid
		item.compact = true
		item.show_prediction = uid == selected_uid or uid == hovered_uid
		var prediction: StringName = &"" if item.used else CardDuelEngineScript.prediction({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": CardData.get_card(current_enemy.card_id), "level": current_enemy.level})
		var view := _card_view(item, &"player", prediction)
		view.name = "DuelCard%s" % uid
		view.chosen.connect(choose_card)
		view.hovered.connect(_on_card_hovered)
		tray.add_child(view)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	if selected_uid != "":
		_fill_selected_slot()
	var confirm := _add_button(footer, L.t("DUEL_START"), _confirm_duel)
	confirm.disabled = true
	confirm.name = "ConfirmDuel"
	confirm.custom_minimum_size = Vector2(220, 44)


func choose_card(uid: String) -> bool:
	if phase != &"duel" or resolving or uid in run_state.used_uids or uid not in run_state.deck:
		return false
	selected_uid = uid
	_render_duel_cards()
	return true


func _on_card_hovered(uid: String, active: bool) -> void:
	if phase != &"duel":
		return
	hovered_uid = uid if active else ""
	_render_duel_cards()


func _render_duel_cards() -> void:
	# PENTING: jangan bangun ulang layar di sini. Fungsi ini dipanggil dari
	# callback sinyal mouse (hover/gui_input); memanggil _new_screen() di dalam
	# callback membuat add_child() ditolak ("Parent node is busy setting up
	# children") dan seluruh layar duel mati. Cukup perbarui kartu yang ada.
	if phase != &"duel" or current_enemy.is_empty():
		return
	var enemy_card: Dictionary = CardData.get_card(current_enemy.card_id)
	for uid in run_state.deck:
		var view = card_view_for_uid(uid)
		if view == null:
			continue
		var item := _instance(uid)
		if item.is_empty():
			continue
		item.used = uid in run_state.used_uids
		item.selected = uid == selected_uid
		item.compact = true
		item.show_prediction = uid == selected_uid or uid == hovered_uid
		var prediction: StringName = &""
		if not item.used:
			prediction = CardDuelEngineScript.prediction({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": enemy_card, "level": current_enemy.level})
		view.configure(item, CardData.get_card(item.card_id), &"player", prediction)
	var confirm := screen.find_child("ConfirmDuel", true, false) if screen else null
	if confirm:
		confirm.disabled = selected_uid.is_empty()
	_fill_selected_slot()


func _fill_selected_slot() -> void:
	if screen == null or current_enemy.is_empty():
		return
	var slot := screen.find_child("SelectedSlot", true, false)
	if slot == null:
		return
	for child in slot.get_children():
		child.queue_free()
	var item := _instance(selected_uid) if selected_uid != "" else {}
	if item.is_empty():
		var placeholder := PanelContainer.new()
		placeholder.name = "SelectedPlaceholder"
		placeholder.custom_minimum_size = CardDuelViewScript.CARD_SIZE
		placeholder.add_theme_stylebox_override("panel", _frame_style(ARENA, BORDER, 8))
		slot.add_child(placeholder)
		var hint := _add_label(placeholder, L.t("DUEL_PICK_FIRST"), MUTED, 12)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	item.selected = true
	item.compact = true
	item.show_prediction = true
	var prediction: StringName = CardDuelEngineScript.prediction({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": CardData.get_card(current_enemy.card_id), "level": current_enemy.level})
	var chosen_view := _card_view(item, &"player", prediction)
	chosen_view.name = "SelectedCard"
	slot.add_child(chosen_view)


func _confirm_duel() -> void:
	var confirm := screen.find_child("ConfirmDuel", true, false)
	if confirm:
		confirm.disabled = true
	resolve_duel()


func resolve_duel() -> Dictionary:
	if phase != &"duel" or resolving or selected_uid.is_empty():
		return {}
	resolving = true
	var item := _instance(selected_uid)
	last_result = CardDuelEngineScript.duel({"card": CardData.get_card(item.card_id), "level": item.level}, {"card": CardData.get_card(current_enemy.card_id), "level": current_enemy.level}, rng)
	var transition = run_state.record_duel(selected_uid, last_result.winner)
	used_enemy_uids.append(current_enemy.uid)
	SaveManagerScript.save_run(run_state, save_path)
	show_round_result(transition)
	if resolution_transition_hook.is_valid():
		resolution_transition_hook.call()
	resolving = false
	return last_result


func show_round_result(transition: Variant = true) -> void:
	phase = &"result"
	battle_started_ms = Time.get_ticks_msec()
	pending_transition = transition
	result_reveal_generation += 1
	var line_count := maxi(1, _result_line_count())
	result_reveal_index = line_count if instant_result_reveal else 1
	result_reveal_complete = instant_result_reveal
	# Ronde baru = layar baru. Reveal berikutnya memperbarui layar yang sama.
	_render_result(true)
	if not instant_result_reveal and is_inside_tree():
		_reveal_next_stage(result_reveal_generation)


func _render_result(rebuild := false) -> void:
	# Dibangun sekali per ronde; ResultBody berada di bawah Margin/Root, jadi
	# lookup harus rekursif. get_node_or_null("ResultBody") hanya mencari anak
	# langsung backdrop dan diam-diam membangun ulang layar setiap reveal.
	if rebuild or screen == null or screen.find_child("ResultBody", true, false) == null:
		_build_result_screen()
	_update_result_view()


func _result_line_count() -> int:
	return maxi(
		_annotated_lines(last_result.get("player_breakdown", []), last_result.get("player_notes", []), float(last_result.get("player_score", 0))).size(),
		_annotated_lines(last_result.get("enemy_breakdown", []), last_result.get("enemy_notes", []), float(last_result.get("enemy_score", 0))).size()
	)


func _build_result_screen() -> void:
	var body := _new_screen(L.t("DUEL_TITLE"), _bi("RONDE %d/5 · %s", "ROUND %d/5 · %s") % [maxi(1, run_state.enemy_index), MissionDataScript.get_mission(run_state.mission).get("location", "")])
	body.name = "ResultBody"
	var winner: StringName = last_result.get("winner", &"")
	var score := _add_label(body, "", TEXT, 20)
	score.name = "RoundScore"
	# Panggung duel pseudo-3D + animasi skill, dibangun sekali.
	var fighter := _instance(selected_uid) if selected_uid != "" else {}
	if not fighter.is_empty() and not current_enemy.is_empty():
		var stage := BattleStageScript.new()
		stage.name = "BattleStage"
		stage.custom_minimum_size = Vector2(0, 236)
		body.add_child(stage)
		stage.configure(
			CardData.get_card(str(fighter.card_id)), int(fighter.level),
			CardData.get_card(str(current_enemy.card_id)), int(current_enemy.level),
			winner, float(last_result.get("player_score", 0.0)), float(last_result.get("enemy_score", 0.0))
		)
		if DisplayServer.get_name() == "headless" or instant_result_reveal:
			stage.skip()
		else:
			stage.set_elapsed(float(Time.get_ticks_msec() - battle_started_ms) / 1000.0)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	body.add_child(columns)
	var player_column := VBoxContainer.new()
	player_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_column.add_theme_constant_override("separation", 4)
	columns.add_child(player_column)
	_add_label(player_column, L.t("DUEL_YOUR_MATH"), CYAN, 12)
	var breakdown := _add_label(player_column, "", TEXT, 13)
	breakdown.name = "ResultLines"
	var rival_column := VBoxContainer.new()
	rival_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rival_column.add_theme_constant_override("separation", 4)
	columns.add_child(rival_column)
	_add_label(rival_column, L.t("DUEL_ENEMY_MATH"), CORAL, 12)
	var enemy_breakdown := _add_label(rival_column, "", MUTED, 13)
	enemy_breakdown.name = "ResultEnemyLines"
	var footer := VBoxContainer.new()
	footer.name = "ResultFooter"
	footer.add_theme_constant_override("separation", 6)
	body.add_child(footer)


func _annotated_lines(breakdown: Array, notes: Array, final_score: float) -> Array:
	# Urutan tampil = urutan hitung mesin: Base -> skill aditif -> Level ->
	# Type -> Variation -> FINAL, supaya angkanya bisa ditelusuri berurutan.
	if breakdown.size() < 4:
		return breakdown.duplicate()
	var lines: Array = []
	lines.append(_with_note(breakdown[0], _note_at(notes, 0)))
	for index in range(3, breakdown.size() - 1):
		lines.append(_with_note(breakdown[index], _note_at(notes, index)))
	lines.append(_with_note(breakdown[1], _note_at(notes, 1)))
	lines.append(_with_note(breakdown[2], _note_at(notes, 2)))
	var last := breakdown.size() - 1
	lines.append(_with_note(breakdown[last], _note_at(notes, last)))
	lines.append("FINAL %.1f" % final_score)
	return lines


func _note_at(notes: Array, index: int) -> String:
	return str(notes[index]) if index < notes.size() else ""


func _with_note(line: Variant, note: String) -> String:
	return "%s    %s" % [str(line), note] if note != "" else str(line)


func _update_result_view() -> void:
	if screen == null:
		return
	var winner: StringName = last_result.get("winner", &"")
	var verdict_color: Color = GREEN if winner == &"player" else (AMBER if winner == &"draw" else CORAL)
	var verdict_text: String = L.t("RESULT_WIN") if winner == &"player" else (L.t("RESULT_DRAW") if winner == &"draw" else L.t("RESULT_LOSE"))
	var player_lines: Array = _annotated_lines(last_result.get("player_breakdown", []), last_result.get("player_notes", []), float(last_result.get("player_score", 0)))
	var enemy_lines: Array = _annotated_lines(last_result.get("enemy_breakdown", []), last_result.get("enemy_notes", []), float(last_result.get("enemy_score", 0)))
	var score := screen.find_child("RoundScore", true, false)
	if score:
		score.text = L.t("DUEL_SCORE") % [verdict_text, last_result.get("player_score", 0), last_result.get("enemy_score", 0)]
		score.add_theme_color_override("font_color", verdict_color)
	var player_label := screen.find_child("ResultLines", true, false)
	if player_label:
		player_label.text = "\n".join(player_lines.slice(0, result_reveal_index))
	var enemy_label := screen.find_child("ResultEnemyLines", true, false)
	if enemy_label:
		enemy_label.text = "\n".join(enemy_lines.slice(0, result_reveal_index))
	var footer := screen.find_child("ResultFooter", true, false)
	if footer == null:
		return
	for child in footer.get_children():
		child.queue_free()
	if not result_reveal_complete:
		var skip := _add_button(footer, L.t("COMMON_SKIP"), skip_result_reveal)
		skip.name = "ResultAdvance"
		return
	if pending_transition is StringName and pending_transition == &"reward":
		var claim := _add_button(footer, L.t("DUEL_CLAIM"), show_reward)
		claim.name = "ClaimReward"
	elif pending_transition is StringName and pending_transition in [&"retry", &"champion", &"game_over"]:
		var continue_button := _add_button(footer, L.t("DUEL_CONTINUE"), show_run_end.bind(pending_transition))
		continue_button.name = "ContinueResult"
	else:
		var next := _add_button(footer, L.t("DUEL_NEXT_ROUND"), show_duel)
		next.name = "NextRound"


func skip_result_reveal() -> void:
	result_reveal_index = maxi(1, _result_line_count())
	result_reveal_complete = true
	_render_result()


func _reveal_next_stage(generation: int) -> void:
	if result_reveal_complete or phase != &"result" or generation != result_reveal_generation:
		return
	await get_tree().create_timer(0.45).timeout
	advance_result_stage(generation)
	if not result_reveal_complete and phase == &"result" and generation == result_reveal_generation:
		_reveal_next_stage(generation)


func advance_result_stage(generation: int) -> void:
	if result_reveal_complete or phase != &"result" or generation != result_reveal_generation:
		return
	result_reveal_index += 1
	result_reveal_complete = result_reveal_index >= _result_line_count()
	_render_result()


func show_reward() -> void:
	phase = &"reward"
	var body := _new_screen(L.t("END_MISSION_DONE"), L.t("REWARD_TITLE"))
	var choices := HBoxContainer.new()
	choices.name = "RewardChoices"
	choices.add_theme_constant_override("separation", 16)
	body.add_child(choices)
	_add_reward_card(choices, "RewardUpgrade", L.t("REWARD_UPGRADE"), L.t("REWARD_UPGRADE_HINT"), open_upgrade_selection, CYAN)
	_add_reward_card(choices, "RewardCoins", L.t("REWARD_COINS"), L.t("REWARD_COINS_HINT"), apply_reward.bind(&"coins", ""), AMBER)
	_add_reward_card(choices, "RewardHeal", L.t("REWARD_HEAL"), L.t("REWARD_HEAL_HINT") if run_state.hp < 100 else _bi("Markas sudah penuh — pilih opsi lain", "Base is already full — pick another option"), apply_reward.bind(&"heal", ""), GREEN if run_state.hp < 100 else MUTED, run_state.hp >= 100)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(footer)
	_add_menu_button(footer) 

func apply_reward(choice: StringName, uid := "") -> bool:
	if not run_state.apply_reward(choice, uid):
		return false
	shop_offers.clear()
	SaveManagerScript.save_run(run_state, save_path)
	show_shop()
	return true


func open_upgrade_selection() -> void:
	phase = &"reward_upgrade"
	var body := _new_screen(L.t("UPGRADE_PICK_TITLE"), L.t("UPGRADE_PICK_SUBTITLE"))
	var eligible := eligible_upgrade_uids()
	if eligible.is_empty():
		# Tanpa pesan ini layar buntu: tidak ada tombol sama sekali.
		var empty := _add_label(body, L.t("REWARD_NO_ELIGIBLE"), MUTED, 13)
		empty.name = "NoEligibleUpgrade"
	for uid in eligible:
		var item := _instance(uid)
		_add_button(body, "%s · LV.%d" % [CardData.get_card(item.card_id).name, item.level], choose_upgrade_reward.bind(uid))
	var footer := HBoxContainer.new()
	body.add_child(footer)
	var back := _add_button(footer, L.t("COMMON_BACK"), show_reward)
	back.name = "RewardUpgradeBack"


func choose_upgrade_reward(uid: String) -> bool:
	return apply_reward(&"upgrade", uid)


func eligible_upgrade_uids() -> Array:
	var result := []
	for item in run_state.collection:
		if item.level < 3:
			result.append(item.uid)
	return result


func card_level(uid: String) -> int:
	return int(_instance(uid).get("level", 0))


func _add_reward_card(parent: Control, node_name: String, title: String, detail: String, action: Callable, accent: Color, disabled := false) -> void:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.custom_minimum_size = Vector2(300, 150)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL if not disabled else Color("1a2140")
	style.border_color = accent
	style.set_border_width_all(2)
	style.border_width_top = 6
	style.set_corner_radius_all(14)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	panel.add_child(content)
	_add_label(content, title, accent, 19)
	var hint := _add_label(content, detail, MUTED, 13)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var choose := _add_button(content, L.t("COMMON_CHOOSE"), action)
	choose.custom_minimum_size = Vector2(0, 44)
	choose.disabled = disabled


func _play_intro() -> void:
	phase = &"intro"
	var mode: int = IntroSequenceScript.choose_mode(meta != null and meta.intro_seen, reduced_motion)
	var timeline: Array = IntroSequenceScript.build_timeline(mode)
	var total: float = IntroSequenceScript.total_duration(timeline)
	_drop_screen()
	var overlay := ColorRect.new()
	overlay.name = "IntroOverlay"
	overlay.color = Color("080d1e")
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	screen = overlay
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	center.add_child(col)
	var title := _add_label(col, L.t("MENU_TITLE"), Color("f2fbff"), 64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _add_label(col, L.t("MENU_SUBTITLE"), Color("9fe9ff"), 16)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _add_label(col, _bi("Klik untuk lewati", "Click to skip"), Color("6f9bb0"), 12)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if DisplayServer.get_name() != "headless":
		var stage := MenuStage3DScript.new()
		stage.name = "IntroStage3D"
		stage.setup(reduced_motion, _menu_stage_cards(SaveManagerScript.load_run(save_path)))
		stage.custom_minimum_size = Vector2(660, 220)
		col.add_child(stage)
	title.modulate.a = 0.0
	sub.modulate.a = 0.0
	UiMotionScript.tween_to(title, "modulate:a", 1.0, UiMotionScript.Kind.BANNER)
	UiMotionScript.tween_to(sub, "modulate:a", 1.0, UiMotionScript.Kind.PANEL_IN)
	var tree := get_tree()
	if tree != null:
		intro_timer = tree.create_timer(maxf(total, 0.2))
		intro_timer.timeout.connect(_finish_intro)


func _finish_intro() -> void:
	if phase != &"intro":
		return
	if meta != null:
		meta.mark_intro_seen()
		meta.save()
	show_menu()


func _unhandled_input(event: InputEvent) -> void:
	if phase == &"intro":
		# Satu input apa pun melewati intro (PRD 4.1): klik, Esc, Space, Enter.
		if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
			_finish_intro()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	# Esc di sub-layar kembali ke menu; di battle Esc menjeda replay.
	if event.keycode == KEY_ESCAPE:
		if phase in [&"shop", &"map", &"briefing", &"settings", &"help", &"profile", &"reward", &"reward_upgrade", &"retry", &"result"]:
			show_menu()
			return
		if phase == &"battle":
			var paused_view := screen.find_child("TeamBattleView", true, false) if screen != null else null
			if paused_view != null and paused_view.has_method("toggle_pause"):
				paused_view.toggle_pause()
			return
	if event.keycode == KEY_SPACE and phase == &"battle":
		var view := screen.find_child("TeamBattleView", true, false) if screen != null else null
		if view != null and view.has_method("toggle_pause"):
			view.toggle_pause()


func show_campaign_map() -> void:
	phase = &"map"
	var body := _new_screen(L.t("MAP_TITLE"), L.t("MAP_SUBTITLE"))
	var nodes: Array = CampaignMapModelScript.build_nodes(run_state.mission, run_state.lifecycle == &"active")
	# Peta ilustrasi kampus (gaya UNISKA): tiap misi menempel di gedungnya.
	var map = CampusMapViewScript.new()
	map.name = "CampaignMap"
	map.custom_minimum_size = Vector2(0, 380)
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(map)
	for i in nodes.size():
		var nd: Dictionary = nodes[i]
		var state: StringName = StringName(nd.get("state", "locked"))
		var color: Color = _map_state_color(state)
		var card := PanelContainer.new()
		card.name = "MapNode%d" % int(nd.index)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.custom_minimum_size = Vector2(152, 0)
		var style := _frame_style(Color(_map_state_tint(state), 0.93), color, 12)
		style.set_border_width_all(3 if state in [&"active", &"next"] else 2)
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		style.shadow_color = Color(0, 0, 0, 0.45)
		style.shadow_size = 6
		card.add_theme_stylebox_override("panel", style)
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 2)
		card.add_child(col)
		var num := _add_label(col, "%d · %s" % [int(nd.index), L.place(str(nd.location))], color, 15)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		num.custom_minimum_size = Vector2(132, 0)
		var mission_name := _add_label(col, str(nd.get("name", "")), TEXT, 11)
		mission_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mission_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mission_name.custom_minimum_size = Vector2(132, 0)
		var badge := _add_label(col, _map_state_label(state), color, 12)
		badge.name = "MapNodeState%d" % int(nd.index)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		map.add_marker(str(nd.location), card, color)
	var info_gap := Control.new()
	info_gap.custom_minimum_size = Vector2(0, 8)
	body.add_child(info_gap)
	var info := _add_label(body, CampaignMapModelScript.progress_label(run_state.mission), CYAN, 15)
	info.name = "MapProgress"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if meta != null:
		var rank_line := _add_label(body, L.t("END_RANK_XP") % [meta.rank, MetaProgressScript.xp_into_current_rank(meta.xp_total), MetaProgressScript.xp_span_current_rank(meta.xp_total)], AMBER, 13)
		rank_line.name = "MapRank"
		rank_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 12)
	body.add_child(footer)
	var back := _add_button(footer, L.t("COMMON_BACK"), show_menu)
	back.name = "MapBack"
	back.custom_minimum_size = Vector2(220, 46)
	_focus_primary(back)


func _mission_theme(number: int, fallback: String) -> String:
	var key := "MISSION_THEME_%d" % number
	return L.t(key) if L.has_key(key) else fallback


func _map_state_tint(state: StringName) -> Color:
	match state:
		&"done": return Color("123528")
		&"active": return Color("10303a")
		&"next": return Color("3a2f12")
		_: return Color("1a2140")


func _map_state_color(state: StringName) -> Color:
	match state:
		&"done": return GREEN
		&"active": return CYAN
		&"next": return AMBER
		_: return MUTED


func _map_state_label(state: StringName) -> String:
	match state:
		&"done": return L.t("MAP_STATE_DONE")
		&"active": return L.t("MAP_STATE_ACTIVE")
		&"next": return L.t("MAP_STATE_NEXT")
		_: return L.t("MAP_STATE_LOCKED")


func _focus_primary(control: Control) -> void:
	if control != null and control.is_inside_tree():
		control.grab_focus()


func _make_primary(button: Button) -> void:
	# Satu aksi utama per layar: isi teal, teks terang, lalu terima fokus.
	if button == null:
		return
	for state in ["normal", "hover", "pressed"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(10)
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 9
		style.content_margin_bottom = 9
		style.bg_color = CYAN if state == "normal" else (Color("6ff0ff") if state == "hover" else Color("1bb8cc"))
		style.border_color = Color("0e1630")
		style.set_border_width_all(2)
		style.shadow_color = Color(0.18, 0.9, 1.0, 0.45)
		style.shadow_size = 6 if state == "hover" else 3
		style.shadow_offset = Vector2(0, 2)
		button.add_theme_stylebox_override(state, style)
	# Tombol utama cyan terang: teks navy gelap supaya kontras tetap tinggi.
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(key, Color("0e1630"))
	_focus_primary(button)


func show_run_end(result: StringName = &"") -> void:
	phase = result
	if result in [&"champion", &"game_over"]:
		SaveManagerScript.clear(save_path)
	var title := L.t("END_CHAMPION") if result == &"champion" else (L.t("END_GAME_OVER") if result == &"game_over" else L.t("END_MISSION_LOST"))
	var body := _new_screen(title, _bi("MISI %d · HP %d", "MISSION %d · HP %d") % [run_state.mission, run_state.hp])
	var summary := _add_label(body, L.t("END_ALL_MISSIONS") if result == &"champion" else _bi("Koleksi direset. Pangkat dan XP tetap tersimpan.", "Collection resets. Rank and XP are kept."), MUTED, 13)
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if meta != null:
		var rank_line := _add_label(body, L.t("END_RANK_XP") % [meta.rank, MetaProgressScript.xp_into_current_rank(meta.xp_total), MetaProgressScript.xp_span_current_rank(meta.xp_total)], CYAN, 13)
		rank_line.name = "EndRankLine"
		rank_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if last_xp_award.get("ranked_up", false):
			var up := _add_label(body, L.t("END_RANK_UP") % int(last_xp_award.get("new_rank", meta.rank)), AMBER, 14)
			up.name = "EndRankUp"
			up.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	body.add_child(actions)
	if result == &"retry":
		var retry := _add_button(actions, L.t("END_BACK_TO_SHOP"), retry_mission)
		retry.name = "RetryShop"
		_add_button(actions, L.t("COMMON_MENU"), show_menu)
		_make_primary(retry)
	else:
		var to_menu := _add_button(actions, L.t("COMMON_MENU"), show_menu)
		to_menu.name = "EndToMenu"
		var again := _add_button(actions, L.t("END_PLAY_AGAIN"), start_new_game)
		again.name = "EndPlayAgain"
		_make_primary(again)


func retry_mission() -> void:
	show_shop()


func next_unused_uid() -> String:
	for uid in run_state.deck:
		if uid not in run_state.used_uids:
			return uid
	return ""


func add_test_cards_and_fill_deck() -> void:
	var target: int = run_state.deck_size
	while run_state.collection.size() < target:
		run_state.add_card("drone")
	var uids: Array = []
	for item in run_state.collection:
		uids.append(item.uid)
		if uids.size() == target:
			break
	run_state.set_deck(uids)


func complete_current_mission_for_test(winner: StringName) -> void:
	while run_state.lifecycle == &"active":
		selected_uid = next_unused_uid()
		var enemy_data: Dictionary = MissionDataScript.get_mission(run_state.mission).enemy_deck[run_state.enemy_index]
		current_enemy = enemy_data.duplicate()
		current_enemy.uid = "enemy-%d" % run_state.enemy_index
		var transition = run_state.record_duel(selected_uid, winner)
		used_enemy_uids.append(current_enemy.uid)
		if transition is StringName:
			show_run_end(transition) if transition != &"reward" else show_reward()


func card_view_for_uid(uid: String) -> Control:
	if not screen:
		return null
	return screen.find_child("DuelCard%s" % uid, true, false)


func result_lines_text() -> String:
	var label := screen.find_child("ResultLines", true, false) if screen else null
	return label.text if label else ""


func visible_text() -> String:
	var parts: Array[String] = []
	if screen:
		for node in screen.find_children("*", "Label", true, false):
			parts.append(node.text)
	return "\n".join(parts)


func _refresh_offers() -> void:
	shop_offers.clear()
	var seen := {}
	for i in range(5):
		if i < test_shop_offer_ids.size():
			shop_offers.append(_offer_for_card(test_shop_offer_ids[i]))
			seen[test_shop_offer_ids[i]] = true
		else:
			var offer := _random_offer(seen)
			seen[offer.card_id] = true
			shop_offers.append(offer)


func _shop_cost_cap() -> int:
	# Gerbang toko per misi (PRD 4.6B): kartu mahal tidak muncul di awal run.
	# Misi 5 tetap dibatasi 6 (harga tertinggi di katalog) — bobot kartu mahal
	# ditangani terpisah saat katalog punya lebih dari satu tingkat harga.
	var caps := {1: 3, 2: 4, 3: 5, 4: 6, 5: 6}
	return int(caps.get(run_state.mission, 6))


func _shop_pool() -> Array:
	var cap := _shop_cost_cap()
	var pool: Array = []
	for card in CardData.CARDS:
		if int(card.cost) <= cap:
			pool.append(card)
	return pool if not pool.is_empty() else CardData.CARDS


func _random_offer(exclude: Dictionary = {}) -> Dictionary:
	# Toko sebaiknya menawarkan kartu berbeda; duplikat tetap mungkin bila katalog
	# lebih kecil dari jumlah slot.
	var pool := _shop_pool()
	for attempt in range(12):
		var card: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		if not exclude.has(card.id):
			return _offer_for_card(card.id)
	var fallback: Dictionary = CardData.CARDS[rng.randi_range(0, CardData.CARDS.size() - 1)]
	return _offer_for_card(fallback.id)


func _offer_for_card(card_id: String) -> Dictionary:
	var card: Dictionary = CardData.get_card(card_id)
	# Harga toko = cost kartu apa adanya. Dulu di-cap 2 sehingga Titan (6 koin)
	# bisa dibeli seharga 2 dan seluruh progresi ekonomi jadi rusak.
	return {"card_id": card.id, "cost": int(card.cost)}


func _instance(uid: String) -> Dictionary:
	for item in run_state.collection:
		if item.uid == uid:
			return item.duplicate()
	return {}


func _card_view(instance: Dictionary, mode: StringName, prediction: StringName = &"") -> Control:
	var view = CardDuelViewScript.new()
	view.configure(instance, CardData.get_card(instance.card_id), mode, prediction)
	return view


func _drop_screen() -> void:
	# Lepas dulu baru queue_free: nama node layar (MenuScreen, dst) harus bisa
	# dipakai ulang oleh layar baru pada frame yang sama.
	if not is_instance_valid(screen):
		screen = null
		return
	if screen.get_parent() == self:
		remove_child(screen)
	screen.queue_free()
	screen = null


func _new_screen(title: String, subtitle: String) -> VBoxContainer:
	# Semua layar non-menu memakai bahasa visual yang sama dengan menu/toko:
	# latar kota CommandBackdrop + satu kartu konten di tengah. Dulu latar polos
	# dan konten menumpuk di kiri atas.
	_drop_screen()
	var backdrop := Control.new()
	backdrop.name = "ScreenBackdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	screen = backdrop
	var art := CommandBackdropScript.new()
	art.name = "ScreenArt"
	backdrop.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if reduced_motion:
		art.set_motion_enabled(false)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_bottom", 16)
	backdrop.add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)
	# HUD hanya untuk layar bermain. Di menu, chip run default (koin 8) akan
	# bertabrakan dengan data save yang ditampilkan di bawah tombol.
	if phase != &"menu":
		var hud := HBoxContainer.new()
		hud.name = "Hud"
		hud.add_theme_constant_override("separation", 8)
		root.add_child(hud)
		_chip(hud, L.t("HUD_MISSION") % clampi(run_state.mission, 1, 5), CYAN)
		_chip(hud, L.t("HUD_HP") % run_state.hp, GREEN)
		_chip(hud, L.t("HUD_COINS") % run_state.coins, AMBER)
		_chip(hud, L.t("HUD_DECK_COUNT") % [run_state.deck.size(), run_state.deck_size], MUTED)
		if meta != null:
			_chip(hud, L.t("HUD_RANK") % meta.rank, CORAL)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hud.add_child(spacer)
	var card := PanelContainer.new()
	card.name = "ScreenCard"
	card.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _screen_card_style())
	root.add_child(card)
	var inner := VBoxContainer.new()
	inner.name = "ScreenInner"
	inner.add_theme_constant_override("separation", 6)
	card.add_child(inner)
	var title_label := _add_label(inner, title, Color("f4f7ff"), 24)
	title_label.name = "ScreenTitle"
	var subtitle_label := _add_label(inner, subtitle, MUTED, 13)
	subtitle_label.name = "ScreenSubtitle"
	var rule := ColorRect.new()
	rule.name = "ScreenRule"
	rule.color = Color(CYAN, 0.30)
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(rule)
	var body := VBoxContainer.new()
	body.name = "ScreenBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	inner.add_child(body)
	return body


func _screen_card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(PANEL, 0.95)
	style.border_color = BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 4)
	return style


func change_screen(builder: Callable) -> void:
	# Alias publik: harness/QA memakai jalur transisi yang sama dengan UI.
	_transition_to(builder)


func _automated_ui() -> bool:
	# Headless atau --script berarti tes/CI: semua animasi harus instan,
	# deterministik, dan tidak meninggalkan tween yang menggantung.
	# OS.has_feature("headless") bernilai false di Godot 4.7, jadi pakai
	# DisplayServer.get_name().
	if force_menu_intro:
		return false
	return DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script")


func _instant_ui() -> bool:
	# "Kurangi animasi" dari panel pengaturan memakai jalur instan yang sama
	# dengan run otomatis: fade dan entrance langsung ke keadaan final.
	return _automated_ui() or reduced_motion


func _transition_to(builder: Callable) -> void:
	# Fade out layar lama -> bangun layar baru -> fade in. Overlay dibuat sekali
	# (ScreenFade) dan tidak pernah dibangun ulang; layar baru dibangun di step
	# Tween, bukan di callback sinyal input.
	if _instant_ui() or not is_inside_tree() or get_tree() == null:
		_cancel_screen_fade()
		builder.call()
		return
	transition_generation += 1
	var generation := transition_generation
	var fade := _screen_fade_overlay()
	if fade_tween and fade_tween.is_valid():
		fade_tween.kill()
	fade.visible = true
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var start_alpha := fade.color.a
	var out_time: float = maxf(0.02, (SCREEN_FADE_SECONDS * 0.5) * (1.0 - start_alpha))
	fade_tween = create_tween()
	fade_tween.tween_property(fade, "color:a", 1.0, out_time)
	fade_tween.tween_callback(_swap_screen.bind(builder, fade, generation))
	fade_tween.tween_property(fade, "color:a", 0.0, SCREEN_FADE_SECONDS * 0.5)
	fade_tween.tween_callback(_end_screen_fade.bind(fade, generation))


func _swap_screen(builder: Callable, fade: ColorRect, generation: int) -> void:
	if generation != transition_generation or not is_instance_valid(fade):
		return
	builder.call()
	# Layar baru ditambahkan setelah overlay; angkat overlay kembali ke atas.
	if fade.get_parent() == self:
		move_child(fade, get_child_count() - 1)


func _end_screen_fade(fade: ColorRect, generation: int) -> void:
	if generation != transition_generation:
		return
	if is_instance_valid(fade):
		fade.visible = false
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _cancel_screen_fade() -> void:
	transition_generation += 1
	if fade_tween and fade_tween.is_valid():
		fade_tween.kill()
	fade_tween = null
	if is_instance_valid(screen_fade):
		screen_fade.visible = false
		screen_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen_fade.color.a = 0.0


func _screen_fade_overlay() -> ColorRect:
	if is_instance_valid(screen_fade) and screen_fade.get_parent() == self:
		return screen_fade
	screen_fade = ColorRect.new()
	screen_fade.name = "ScreenFade"
	screen_fade.color = Color(BG.r, BG.g, BG.b, 0.0)
	screen_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_fade.z_index = 64
	screen_fade.visible = false
	add_child(screen_fade)
	screen_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return screen_fade


func _start_menu_intro(entries: Array) -> void:
	# Entrance menu: hanya alpha/posisi dari node yang sudah dibuat. Tidak ada
	# add_child atau rebuild layar di jalur animasi.
	menu_intro_generation += 1
	var generation := menu_intro_generation
	menu_intro_entries.clear()
	for item in entries:
		var node: Control = item.node
		if not is_instance_valid(node):
			continue
		menu_intro_entries.append({
			"node": node,
			"delay": float(item.get("delay", 0.0)),
			"slide": float(item.get("slide", 0.0)),
			"final": Vector2.ZERO,
			"active": false,
		})
	if _instant_ui() or not is_inside_tree() or get_tree() == null:
		skip_menu_intro()
		return
	_play_menu_intro(generation)


func _play_menu_intro(generation: int) -> void:
	# Tunggu satu frame: container baru selesai sort pertama, sehingga posisi
	# final tiap node sudah benar sebelum offset 12 px diterapkan.
	await get_tree().process_frame
	if generation != menu_intro_generation or not is_inside_tree():
		return
	_apply_menu_intro_start()
	menu_intro_playing = true
	if menu_intro_tween and menu_intro_tween.is_valid():
		menu_intro_tween.kill()
	var tween := create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	for entry in menu_intro_entries:
		var node: Control = entry.node
		if not is_instance_valid(node):
			continue
		var delay := float(entry.delay)
		tween.tween_property(node, "modulate:a", 1.0, MENU_INTRO_FADE).from(0.0).set_delay(delay)
		var slide := float(entry.slide)
		if slide != 0.0:
			var final_y: float = entry.final.y
			tween.tween_property(node, "position:y", final_y, MENU_INTRO_FADE).from(final_y + slide).set_delay(delay)
	tween.finished.connect(_on_menu_intro_finished.bind(generation))
	menu_intro_tween = tween


func _apply_menu_intro_start() -> void:
	# Idempotent: posisi final diambil sekali dari layout container.
	for entry in menu_intro_entries:
		var node: Control = entry.node
		if not is_instance_valid(node) or bool(entry.active):
			continue
		entry.final = node.position
		entry.active = true
		node.modulate.a = 0.0
		node.position.y = entry.final.y + float(entry.slide)


func _on_menu_intro_finished(generation: int) -> void:
	menu_intro_tween = null
	if generation != menu_intro_generation:
		return
	menu_intro_playing = false
	_finish_menu_intro()


func skip_menu_intro() -> void:
	# Langsung ke keadaan final: alpha 1 dan posisi layout tanpa offset.
	menu_intro_generation += 1
	menu_intro_playing = false
	if menu_intro_tween and menu_intro_tween.is_valid():
		menu_intro_tween.kill()
	menu_intro_tween = null
	_finish_menu_intro()


func _finish_menu_intro() -> void:
	for entry in menu_intro_entries:
		var node: Control = entry.node
		if not is_instance_valid(node):
			continue
		node.modulate.a = 1.0
		if bool(entry.active):
			node.position.y = entry.final.y
	if menu_intro_entries.is_empty():
		return
	var first: Control = menu_intro_entries[0].node
	if not is_instance_valid(first):
		return
	var owner_container := first.get_parent()
	if owner_container is Container:
		# Container pemilik posisi final; satu sort ulang menjamin tidak ada
		# offset tween yang tersisa bila layout sempat berubah.
		owner_container.queue_sort()


func _build_continue_card(parent: Control, saved_run: Dictionary) -> PanelContainer:
	# Pengganti label "MISI n · HP n · KOIN n": peta misi 1-5, status markas,
	# dan petunjuk dari layar mana checkpoint akan dibuka.
	var progress := _continue_progress(saved_run)
	var card := PanelContainer.new()
	card.name = "ContinueCard"
	card.custom_minimum_size = Vector2(420, 0)
	card.add_theme_stylebox_override("panel", _frame_style(PANEL, BORDER, 10))
	parent.add_child(card)
	# Susun vertikal: peta misi di atas, status dan petunjuk di bawah. Lebar kartu
	# sama dengan tombol supaya tepinya rata dan tidak ada ruang kosong di kanan.
	var column := VBoxContainer.new()
	column.name = "ContinueColumn"
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	var header := _add_label(column, _bi("CHECKPOINT TERSIMPAN · MISI %d AKTIF", "SAVED CHECKPOINT · MISSION %d ACTIVE") % int(saved_run.get("mission", 1)), CYAN, 11)
	header.name = "ContinueHeader"
	var map := HBoxContainer.new()
	map.name = "ContinueMissions"
	map.add_theme_constant_override("separation", 6)
	column.add_child(map)
	for number in range(1, 6):
		map.add_child(_mission_dot(number, progress))
	var stats := _add_label(column, _bi("HP MARKAS %d   ·   KOIN %d", "BASE HP %d   ·   COINS %d") % [int(saved_run.get("hp", 0)), int(saved_run.get("coins", 0))], TEXT, 12)
	stats.name = "ContinueStats"
	var hint := _add_label(column, _continue_hint(progress), MUTED, 11)
	hint.name = "ContinueHint"
	return card


func _continue_progress(saved_run: Dictionary) -> Dictionary:
	var mission := clampi(int(saved_run.get("mission", 1)), 1, 5)
	var lifecycle := StringName(str(saved_run.get("lifecycle", "deck")))
	var completed := mission - 1
	var active := mission
	if lifecycle == &"champion":
		completed = 5
		active = -1
	elif lifecycle == &"game_over":
		active = -1
	elif lifecycle == &"reward":
		# Pertempuran misi ini sudah menang; hadiah belum dipilih.
		completed = mission
		active = -1
	return {
		"mission": mission,
		"lifecycle": lifecycle,
		"completed": completed,
		"active": active,
		"enemy_index": int(saved_run.get("enemy_index", 0)),
	}


func _continue_hint(progress: Dictionary) -> String:
	# Nama layar tujuan checkpoint; ID dipertahankan karena tes menu memakunya.
	match progress.lifecycle:
		&"active":
			if int(progress.enemy_index) > 0:
				return _bi("LANJUTKAN DARI DUEL", "RESUME FROM DUEL")
			return _bi("LANJUTKAN DARI BRIEFING", "RESUME FROM BRIEFING")
		&"reward":
			return _bi("LANJUTKAN DARI PILIH HADIAH", "RESUME AT REWARD PICK")
		&"champion":
			return _bi("RUN SELESAI · LIHAT HASIL AKHIR", "RUN FINISHED · SEE FINAL RESULT")
		&"game_over":
			return _bi("RUN BERAKHIR · MULAI RUN BARU", "RUN OVER · START A NEW RUN")
		&"retry":
			return _bi("LANJUTKAN DARI TOKO · COBA MISI LAGI", "RESUME IN SHOP · RETRY THE MISSION")
	return _bi("LANJUTKAN DARI TOKO", "RESUME IN SHOP")


func _mission_dot(number: int, progress: Dictionary) -> PanelContainer:
	var state := "todo"
	if number <= int(progress.completed):
		state = "done"
	elif number == int(progress.active):
		state = "active"
	var dot := PanelContainer.new()
	dot.name = "MissionDot%d" % number
	dot.custom_minimum_size = Vector2(56, 26)
	dot.set_meta("state", state)
	var fill := PANEL
	var border := BORDER
	var text_color := MUTED
	if state == "done":
		# Titik terisi: misi yang sudah lewat.
		fill = Color(GREEN, 0.28)
		border = GREEN
		text_color = GREEN
	elif state == "active":
		# Sorot misi yang sedang berjalan.
		border = AMBER
		text_color = AMBER
	var style := _frame_style(fill, border, 6)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	style.set_border_width_all(2 if state == "active" else 1)
	dot.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = "%d" % number
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", text_color)
	label.add_theme_font_size_override("font_size", 12)
	dot.add_child(label)
	return dot


func _bi(id_text: String, en_text: String) -> String:
	# Teks yang belum punya kunci di scripts/locale.gd: pasangan dwibahasa lokal
	# di file ini. locale.gd tidak boleh diedit dari paket ini.
	return en_text if L.get_lang() == "en" else id_text


func _element_text(element: Variant) -> String:
	# Elemen disimpan dalam bahasa Indonesia di CardData; tampilkan sesuai kamus.
	var key := "ELEMENT_" + str(element).to_upper()
	if not L.has_key(key):
		return str(element).to_upper()
	return L.t(key)


func _chip(parent: Control, text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = L.render(text)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 12)
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	label.add_theme_stylebox_override("normal", style)
	parent.add_child(label)
	return label


func _frame_style(fill: Color, border: Color, radius := 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _add_label(parent: Control, text: String, color: Color, size := 14) -> Label:
	var label := Label.new()
	label.text = L.render(text)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	parent.add_child(label)
	return label


func _add_button(parent: Control, text: String, callable: Callable) -> Button:
	var button := Button.new()
	button.text = L.render(text)
	button.theme = _ui_theme
	button.custom_minimum_size = Vector2(190, 44)
	# Live GUI callbacks must leave input dispatch before replacing screen nodes.
	# Unattached synchronous fixtures retain the public controller/signal seam.
	button.pressed.connect(callable, CONNECT_DEFERRED if is_inside_tree() else 0)
	parent.add_child(button)
	return button

func _add_menu_button(parent: Control) -> Button:
	var button := _add_button(parent, L.t("COMMON_MENU"), show_menu)
	button.name = "BackToMenuButton"
	button.custom_minimum_size = Vector2(160, 46)
	return button
