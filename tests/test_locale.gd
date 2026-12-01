extends "res://tests/test_base.gd"

const LocaleScript = preload("res://scripts/locale.gd")
const TeamBattleViewScript = preload("res://scripts/team_battle_view.gd")
const CommandDeckScript = preload("res://scripts/command_deck_view.gd")
const CardDuelViewScript = preload("res://scripts/card_duel_view.gd")
const RunStateScript = preload("res://scripts/card_run_state.gd")


func _battle_entry(uid: String, row: String = "front") -> Dictionary:
	return {"uid": uid, "card": {"id": "bot", "name": "Bot", "hp": 10, "type": "power", "skill": "bulwark"}, "level": 1, "stars": 1, "row": row}


func _battle() -> Control:
	var view := TeamBattleViewScript.new()
	view.size = Vector2(1280, 720)
	view.configure([_battle_entry("p0"), _battle_entry("p1", "back")], [_battle_entry("e0")], {"events": []})
	return view


func _ready() -> void:
	# Pastikan setiap tes bahasa mulai dari id supaya efek samping tidak bocor.
	LocaleScript.set_lang("id")


func test_reward_upgrade_hint_matches_combat_level_multipliers() -> void:
	var rules = preload("res://scripts/combat_engine.gd")
	for lang in LocaleScript.LANGS:
		var text: String = LocaleScript.t("REWARD_UPGRADE_HINT", lang)
		for index in range(1, rules.LEVEL.size()):
			var expected := "Level %d stat%s ×%s" % [index + 1, "s" if lang == "en" else "", str(rules.LEVEL[index])]
			check(text.contains(expected), "%s harus memuat %s: %s" % [lang, expected, text])
		check(not text.contains("×1.5 · Level 3") and not text.contains("×2"), "jangan klaim multiplier lama")


func test_placeholder_contract_checks_type_order_precision_and_escapes() -> void:
	eq(LocaleScript.placeholder_specs("%s %02d %.1f %.2f %.3f %d%%"), ["%s", "%02d", "%.1f", "%.2f", "%.3f", "%d", "%%"])
	check(LocaleScript.placeholder_specs("%s %d") != LocaleScript.placeholder_specs("%d %s"), "urutan dan tipe harus sama")
	for key in LocaleScript.KEYS:
		eq(LocaleScript.placeholder_specs(LocaleScript.t(key, "id")), LocaleScript.placeholder_specs(LocaleScript.t(key, "en")), key)


func test_settings_fixture_does_not_leak_persisted_english() -> void:
	test_settings_round_trip_persists_language_choice()
	eq(LocaleScript.load_lang(), "id", "controller berikutnya tidak boleh memuat EN sisa fixture")


func test_battle_dynamic_counts_use_selected_language_before_and_after_ko() -> void:
	for lang in LocaleScript.LANGS:
		LocaleScript.set_lang(lang)
		var view = _battle()
		eq(view.find_child("AlivePlayer", true, false).text, "2 / 2 ALIVE" if lang == "en" else "2 / 2 HIDUP")
		eq(view.find_child("BattleCounter", true, false).text, "ACTIONS 0 / 0" if lang == "en" else "AKSI 0 / 0")
		view.apply_event({"kind": "ko", "target": "p0", "hp": 0})
		eq(view.find_child("AlivePlayer", true, false).text, "1 / 2 ALIVE" if lang == "en" else "1 / 2 HIDUP")
		view.free()
	LocaleScript.set_lang("id")


func test_battle_log_banner_and_shell_follow_language() -> void:
	for lang in LocaleScript.LANGS:
		LocaleScript.set_lang(lang)
		var view = _battle()
		eq(view.find_child("BattleTitle", true, false).text, LocaleScript.t("TEAM_BATTLE_HEADLINE"))
		eq(view.find_child("SkipButton", true, false).text, LocaleScript.t("COMMON_SKIP"))
		eq(view._log_line({"kind": "heal", "actor_name": "Bot", "amount": 12, "t": 3}), "03  Bot · HEAL +12" if lang == "en" else "03  Bot · PULIH +12")
		eq(view._log_line({"kind": "shield", "actor_name": "Bot", "amount": 8, "t": 4}), "04  Bot · SHIELD 8" if lang == "en" else "04  Bot · PERISAI 8")
		eq(view._log_line({"kind": "end"}), "00  Battle finished" if lang == "en" else "00  Pertempuran selesai")
		eq(view._banner_text({"name": "Bot"}, "", "heal"), "BOT · HEAL" if lang == "en" else "BOT · PULIH")
		view.free()
	LocaleScript.set_lang("id")


func test_card_prediction_and_legacy_tooltip_follow_language() -> void:
	for lang in LocaleScript.LANGS:
		LocaleScript.set_lang(lang)
		for prediction in [&"advantageous", &"balanced", &"risky"]:
			var view := CardDuelViewScript.new()
			view.configure({"uid": "p", "show_prediction": true}, _battle_entry("p").card, &"player", prediction)
			var key: String = {&"advantageous": "CARD_PREDICTION_ADVANTAGE", &"balanced": "CARD_PREDICTION_BALANCED", &"risky": "CARD_PREDICTION_RISKY"}[prediction]
			eq(view.find_child("PredictionText", true, false).text, LocaleScript.t(key))
			eq(view.find_child("SkillLabel", true, false).tooltip_text, LocaleScript.t("CARD_SKILL_BULWARK"))
			view.free()
	LocaleScript.set_lang("id")


func test_render_keeps_all_numbers_and_separators_in_formatted_hud() -> void:
	LocaleScript.set_lang("en")
	var text: String = LocaleScript.render("KOIN 7   ·   HP MARKAS 100   ·   38 AKSI")
	eq(text.count("·"), 2, "separator tidak boleh hilang: %s" % text)
	check(text.contains("COINS 7"), "angka pertama utuh: %s" % text)
	check(text.contains("BASE HP 100"), "angka kedua utuh: %s" % text)
	check(text.contains("38 ACTIONS"), "angka ketiga utuh: %s" % text)
	check(not text.contains("710038"), "angka tidak boleh menempel: %s" % text)
	LocaleScript.set_lang("id")


func test_render_matches_single_and_double_spacing() -> void:
	LocaleScript.set_lang("en")
	eq(LocaleScript.render("KOIN 7 · HP MARKAS 100 · 38 AKSI"), LocaleScript.t("TEAM_RESULT_SUMMARY", "en") % [7, 100, 38], "spasi tunggal boleh")
	eq(LocaleScript.render("KOIN  7"), "COINS 7", "spasi ganda boleh")
	eq(LocaleScript.render("KOIN 7"), "COINS 7", "spasi tunggal boleh")
	LocaleScript.set_lang("id")


func test_render_prefers_specific_template_over_shared_prefix() -> void:
	LocaleScript.set_lang("en")
	eq(LocaleScript.render("MISI 3/5"), "MISSION 3/5", "MISI %d/5 tidak boleh dirampas MISI %d ...")
	eq(LocaleScript.render("MISI 3 · KAMPUS"), "MISSION 3 · KAMPUS")
	eq(LocaleScript.render("KOIN 12"), "COINS 12")
	LocaleScript.set_lang("id")


func test_play_button_label_matches_autoplay_state() -> void:
	for lang in LocaleScript.LANGS:
		LocaleScript.set_lang(lang)
		var view = _battle()
		var play = view.find_child("PlayButton", true, false)
		eq(play.text, LocaleScript.t("TEAM_BATTLE_PAUSE"), "autoplay berjalan, tombol harus menjeda")
		check(play.text != LocaleScript.t("TEAM_BATTLE_PLAY"), "replay otomatis tidak boleh menampilkan PUTAR")
		check(str(view.find_child("BattleLog", true, false).text).find(LocaleScript.t("TEAM_BATTLE_PLAY")) == -1, "petunjuk log tidak menyuruh PUTAR")
		view._on_play_pressed()
		eq(play.text, LocaleScript.t("TEAM_RESULT_ADVANCE"), "paused menampilkan LANJUT")
		view._on_play_pressed()
		eq(play.text, LocaleScript.t("TEAM_BATTLE_PAUSE"), "running lagi menampilkan JEDA")
		view.skip()
		eq(play.text, LocaleScript.t("TEAM_BATTLE_DONE"), "selesai menampilkan SELESAI")
		view.free()
	LocaleScript.set_lang("id")


func _deck() -> Control:
	var run = RunStateScript.new()
	run.coins = 9
	run.add_card("guard")
	run.add_card("blade")
	var view := CommandDeckScript.new()
	view.configure(run, [{"card_id": "drone"}], "", "")
	return view


func _texts(node: Node, out: Array) -> Array:
	if node is Label or node is Button:
		out.append(str(node.text))
	for child in node.get_children():
		_texts(child, out)
	return out


func test_command_deck_has_no_indonesian_labels_in_english() -> void:
	for lang in LocaleScript.LANGS:
		LocaleScript.set_lang(lang)
		var view = _deck()
		var texts: Array = _texts(view, [])
		var joined: String = "\n".join(texts)
		if lang == "en":
			for expected in ["MISSION 1 / 5", "BASE 100 HP", "9 COINS", "PREPARE THE LEGION", "RECRUITMENT FUNDS", "SYNERGY · UNIQUE HEROES", "NEED 0/5 UNITS IN FORMATION", "BUY · 1", "REROLL\n1 COIN", "BENCH\nClick to select", "RECRUITMENT  /  LEVEL 1 CARDS"]:
				check(joined.contains(expected), "teks EN hilang: %s" % expected)
			for forbidden in ["MISI", " KOIN", "DANA REKRUTMEN", "SINERGI", "BUTUH", "CADANGAN", "REKRUTMEN  /"]:
				check(not joined.contains(forbidden), "sisa teks id '%s' di EN: %s" % [forbidden, joined])
		else:
			check(joined.contains("DANA REKRUTMEN"), "teks id harus utuh saat bahasa id")
			check(joined.contains("BUTUH 0/5 UNIT DI FORMASI"), "alasan launch id")
		view.free()
	LocaleScript.set_lang("id")


func test_battle_element_and_status_display_translate_without_changing_ids() -> void:
	LocaleScript.set_lang("en")
	var view = _battle()
	eq(view.element_label("api"), "FIRE")
	eq(view.element_label("air"), "WATER", "air berarti water, bukan udara")
	eq(view.element_label("udara"), "AIR")
	view.apply_event({"kind": "status", "target": "p0", "applied": "wet", "turns": 2})
	eq(view.find_child("Statusp0", true, false).text, "WET", "token status = istilah engine, sama di id/en")
	eq(view.states.p0.statuses[0].label, "WET", "status internal tidak pernah diterjemahkan")
	view.free()
	LocaleScript.set_lang("id")


func test_every_key_has_id_and_en_translation() -> void:
	var missing: Array = LocaleScript.keys_missing_translation()
	check(missing.is_empty(), "key tanpa terjemahan / placeholder tidak sejajar: %s" % str(missing))


func test_no_duplicate_indonesian_text_across_keys() -> void:
	# Teks id yang persis sama di dua key berarti satu teks tidak bisa
	# diterjemahkan ke dua konteks berbeda. Nama hero (Drone, Bot) dibolehkan
	# karena diambil dari CardData, bukan dari Locale.
	var duplicates: Array = LocaleScript.duplicate_id_texts()
	check(duplicates.is_empty(), "duplikat teks id: %s" % str(duplicates))


func test_toggle_lang_round_trips_id_en_id() -> void:
	LocaleScript.set_lang("id")
	eq(LocaleScript.toggle_lang(), "en")
	eq(LocaleScript.toggle_lang(), "id")


func test_render_translates_exact_literal_when_lang_is_en() -> void:
	LocaleScript.set_lang("en")
	eq(LocaleScript.render("MAIN BARU"), "NEW GAME")
	eq(LocaleScript.render("LANJUTKAN"), "CONTINUE")
	LocaleScript.set_lang("id")


func test_render_translates_formatted_hud_lines() -> void:
	LocaleScript.set_lang("en")
	eq(LocaleScript.render("KOIN 12"), "COINS 12")
	eq(LocaleScript.render("MISI 3/5"), "MISSION 3/5")
	eq(LocaleScript.render("AKSI 4 / 11"), "ACTIONS 4 / 11")
	LocaleScript.set_lang("id")


func test_render_passes_through_untranslated_text() -> void:
	LocaleScript.set_lang("en")
	eq(LocaleScript.render("Drone"), "Drone")
	eq(LocaleScript.render(""), "")
	LocaleScript.set_lang("id")


func test_render_in_default_lang_leaves_text_untouched() -> void:
	LocaleScript.set_lang("id")
	eq(LocaleScript.render("MAIN BARU"), "MAIN BARU")


func test_t_falls_back_to_default_lang_when_lang_argument_invalid() -> void:
	eq(LocaleScript.t("MENU_NEW_GAME", "zz"), "MAIN BARU")


func test_settings_round_trip_persists_language_choice() -> void:
	var previous_path: String = LocaleScript.settings_path()
	LocaleScript._test_settings_path = "user://tests/locale-fixture-%d.json" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://tests"))
	check(LocaleScript.settings_path() != LocaleScript.SETTINGS_PATH, "fixture harus terisolasi dari settings pemain")
	LocaleScript.set_lang("en")
	var saved: bool = LocaleScript.save_lang()
	check(saved, "save bahasa harus sukses")
	LocaleScript.set_lang("id")
	eq(LocaleScript.get_lang(), "id")
	var loaded: String = LocaleScript.load_lang()
	eq(loaded, "en")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LocaleScript.settings_path()))
	LocaleScript._test_settings_path = previous_path
	LocaleScript.set_lang("id")


func test_known_core_keys_exist_for_every_screen() -> void:
	for key in [
		"MENU_NEW_GAME",
		"MENU_CONTINUE",
		"MENU_HOW_TO_PLAY",
		"MENU_LANGUAGE",
		"HOWTO_STEP_1",
		"SHOP_HEADLINE",
		"SHOP_LAUNCH",
		"BRIEF_READY",
		"TEAM_RESULT_WIN",
		"TEAM_RESULT_LOSE",
		"REWARD_UPGRADE",
		"END_CHAMPION",
		"END_GAME_OVER",
	]:
		check(LocaleScript.has_key(key), "kunci wajib hilang: %s" % key)
