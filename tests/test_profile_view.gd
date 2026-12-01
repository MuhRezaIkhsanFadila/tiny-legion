extends "res://tests/test_base.gd"

# Layar PROFIL (PRD 4.4): pangkat besar, bar XP, run selesai, tabel 7 hadiah
# pangkat dengan status TERBUKA/TERKUNCI, tombol KEMBALI + sinyal closed.
# Semua tes sinkron: view dibangun lewat configure() tanpa menempel ke tree.

const ProfileViewScript = preload("res://scripts/profile_view.gd")
const MetaProgressScript = preload("res://scripts/meta_progress.gd")
const LocaleScript = preload("res://scripts/locale.gd")
const Saves = preload("res://scripts/save_manager.gd")

const REWARD_RANKS := [2, 3, 4, 5, 6, 8, 10]

const PROFILE_KEYS := [
	"PROFILE_TITLE", "PROFILE_SUBTITLE", "PROFILE_MENU", "PROFILE_XP_LABEL",
	"PROFILE_XP_VALUE", "PROFILE_RUNS_LABEL", "PROFILE_RUNS_VALUE",
	"PROFILE_REWARDS_LABEL", "PROFILE_REWARDS_HINT", "PROFILE_STATE_UNLOCKED",
	"PROFILE_STATE_LOCKED", "PROFILE_REQUIREMENT", "PROFILE_BACK",
]

const REWARD_KEYS := [
	"PROFILE_REWARD_THEME_DUSK", "PROFILE_REWARD_STARTER_B", "PROFILE_REWARD_AVATAR_FRAME",
	"PROFILE_REWARD_INTRO_SPARK", "PROFILE_REWARD_STARTER_C", "PROFILE_REWARD_ARENA_THEME",
	"PROFILE_REWARD_TITLE_COMMANDER", "PROFILE_REWARD_FRAME_GOLD",
]


func _ready() -> void:
	LocaleScript.set_lang("id")


func _meta(total_xp: int, runs := 0) -> Object:
	var mp = MetaProgressScript.new()
	mp.add_xp(total_xp)
	mp.runs_completed = runs
	return mp


func _view(meta, rewards: Array = []) -> Control:
	var view = ProfileViewScript.new()
	view.configure(meta, rewards)
	return view


func _texts(node: Node, out: Array) -> Array:
	if node is Label or node is Button:
		out.append(str(node.text))
	for child in node.get_children():
		_texts(child, out)
	return out


func test_profile_builds_headless_with_title_and_xp_bar() -> void:
	# 1030 XP = pangkat 6, 30 XP di dalam pangkat, butuh 320 XP lagi.
	var view := _view(_meta(1030))
	check(view.find_child("ProfilePanel", true, false) != null, "kartu profil terbangun tanpa scene/tree")
	eq(view.find_child("ProfileTitle", true, false).text, LocaleScript.t("PROFILE_TITLE"), "judul dari Locale")
	eq(view.find_child("ProfileSubtitle", true, false).text, LocaleScript.t("PROFILE_SUBTITLE"), "subjudul dari Locale")
	var bar: ProgressBar = view.find_child("ProfileXpBar", true, false)
	if check(bar != null, "bar XP ada"):
		eq(bar.max_value, 320.0, "max bar XP = kebutuhan naik pangkat")
		eq(bar.value, 30.0, "isi bar XP = XP di dalam pangkat")
		eq(view.find_child("ProfileXpValue", true, false).text, "30 / 320 XP", "label XP dalam pangkat")
	eq(view.find_child("ProfileRankValue", true, false).text, "6", "pangkat besar mengikuti rank_progress")
	eq(view.find_child("ProfileRankCaption", true, false).text, "PANGKAT 6", "keterangan pangkat dari key HUD_RANK")
	view.free()


func test_profile_lists_seven_reward_ranks() -> void:
	var view := _view(_meta(0))
	var rows := view.find_children("RewardRow*", "", true, false)
	eq(rows.size(), 7, "tabel hadiah berisi 7 baris")
	var ranks: Array = []
	for row in rows:
		ranks.append(int(row.get_meta("rank", 0)))
	eq(ranks, REWARD_RANKS, "pangkat hadiah 2/3/4/5/6/8/10 berurutan")
	for row in rows:
		var rank_value: int = int(row.get_meta("rank", 0))
		var name_label: Label = view.find_child("RewardName%d" % rank_value, true, false)
		check(name_label != null and not name_label.text.is_empty(), "baris pangkat %d punya nama hadiah: %s" % [rank_value, name_label.text if name_label else ""])
		check(str(view.find_child("RewardRank%d" % rank_value, true, false).text).contains(str(rank_value)), "baris menyebut syarat pangkat %d" % rank_value)
	view.free()


func test_rewards_are_locked_at_rank_one() -> void:
	var view := _view(_meta(0))
	eq(view.current_rank(), 1, "profil baru mulai di pangkat 1")
	var locked := 0
	for rank_value in REWARD_RANKS:
		var state: Label = view.find_child("RewardState%d" % rank_value, true, false)
		if state != null and state.text == LocaleScript.t("PROFILE_STATE_LOCKED"):
			locked += 1
	eq(locked, 7, "pangkat 1 mengunci ketujuh hadiah")
	check(not view.is_unlocked(2), "hadiah pangkat 2 masih terkunci")
	view.free()


func test_reward_status_follows_meta_rank() -> void:
	var view := _view(_meta(1030))
	eq(view.current_rank(), 6, "XP 1030 mencapai pangkat 6")
	for rank_value in [2, 3, 4, 5, 6]:
		eq(view.find_child("RewardState%d" % rank_value, true, false).text, LocaleScript.t("PROFILE_STATE_UNLOCKED"), "pangkat %d terbuka" % rank_value)
		check(bool(view.find_child("RewardRow%d" % rank_value, true, false).get_meta("unlocked", false)), "baris pangkat %d ditandai terbuka" % rank_value)
	for rank_value in [8, 10]:
		eq(view.find_child("RewardState%d" % rank_value, true, false).text, LocaleScript.t("PROFILE_STATE_LOCKED"), "pangkat %d masih terkunci" % rank_value)
	view.free()


func test_runs_completed_and_rank_cap_progress() -> void:
	var view := _view(_meta(1030, 4))
	eq(view.find_child("ProfileRunsValue", true, false).text, "4 RUN", "jumlah run selesai tampil")
	eq(view.find_child("ProfileRunsLabel", true, false).text, "RUN SELESAI", "label run selesai dari Locale")
	var top := _view(_meta(100000, 0))
	eq(top.current_rank(), MetaProgressScript.RANK_CAP, "XP besar berhenti di batas pangkat")
	var bar: ProgressBar = top.find_child("ProfileXpBar", true, false)
	eq(bar.value, bar.max_value, "bar penuh di pangkat tertinggi")
	eq(top.find_child("RewardState10", true, false).text, LocaleScript.t("PROFILE_STATE_UNLOCKED"), "hadiah pangkat 10 terbuka di batas")
	view.free()
	top.free()


func test_back_button_emits_closed_signal() -> void:
	var view := _view(_meta(0))
	var back: Button = view.find_child("ProfileBack", true, false)
	if check(back != null, "tombol KEMBALI ada"):
		eq(back.text, LocaleScript.t("PROFILE_BACK"), "label tombol dari Locale")
		check(back.custom_minimum_size.y >= 44.0, "target klik tombol >= 44 px")
		var fired := [0]
		view.closed.connect(func() -> void: fired[0] += 1)
		back.pressed.emit()
		eq(fired[0], 1, "tekan KEMBALI memancarkan closed sekali")
	view.free()


func test_explicit_reward_list_overrides_default_table() -> void:
	var view := _view(_meta(0), [{"rank": 3, "unlocks": ["starter_b"]}])
	eq(view.find_children("RewardRow*", "", true, false).size(), 1, "daftar hadiah dari pemanggil dipakai apa adanya")
	eq(view.find_child("RewardName3", true, false).text, LocaleScript.t("PROFILE_REWARD_STARTER_B"), "nama hadiah lewat key PROFILE_REWARD_*")
	view.free()


func test_every_profile_locale_key_exists_with_both_languages() -> void:
	for key in PROFILE_KEYS + REWARD_KEYS:
		if not check(LocaleScript.has_key(key), "key profil hilang: %s" % key):
			continue
		check(not str(LocaleScript.t(key, "id")).strip_edges().is_empty(), "%s punya teks id" % key)
		check(not str(LocaleScript.t(key, "en")).strip_edges().is_empty(), "%s punya teks en" % key)
	check(LocaleScript.duplicate_id_texts().is_empty(), "key profil tidak membuat teks id duplikat")
	check(LocaleScript.keys_missing_translation().is_empty(), "placeholder id/en sejajar")


func test_english_mode_has_no_indonesian_leftovers() -> void:
	LocaleScript.set_lang("en")
	var view := _view(_meta(1030, 2))
	var joined: String = "\n".join(_texts(view, []))
	for word in ["PANGKAT", "TERBUKA", "TERKUNCI", "HADIAH", "KEMBALI"]:
		check(not joined.contains(word), "sisa kata Indonesia '%s' di layar EN" % word)
	check(joined.contains("COMMANDER PROFILE"), "judul EN tampil")
	check(joined.contains("RANK 6 REQUIRED"), "syarat pangkat EN tampil")
	check(joined.contains("UNLOCKED") and joined.contains("STILL LOCKED"), "status EN terbuka/terkunci tampil")
	view.free()
	LocaleScript.set_lang("id")


func test_menu_entry_opens_profile_and_returns_to_menu() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = "user://tests/profile-run-%d.json" % Time.get_ticks_usec()
	game.meta = MetaProgressScript.new()
	game.show_menu()
	var entry: Button = game.screen.find_child("ProfileButton", true, false)
	if check(entry != null, "menu punya tombol PROFIL"):
		eq(entry.text, "PROFIL", "tombol menu tampil dalam bahasa ID")
		check(entry.position.y > game.screen.find_child("SettingsButton", true, false).position.y, "PROFIL tepat di bawah PENGATURAN")
		entry.pressed.emit()
	eq(game.phase, &"profile", "tombol PROFIL membuka layar profil")
	check(game.screen.find_child("ProfilePanel", true, false) != null, "layar profil memuat kartu profil")
	var back: Button = game.screen.find_child("ProfileBack", true, false)
	if check(back != null, "tombol KEMBALI tersedia di layar profil"):
		back.pressed.emit()
	eq(game.phase, &"menu", "KEMBALI mengembalikan fase ke menu")
	eq(game.screen.name, "MenuScreen", "menu dibangun ulang")
	game.show_profile()
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	game._unhandled_input(event)
	eq(game.phase, &"menu", "Esc di layar profil kembali ke menu")
	var saved_path: String = game.save_path
	game.free()
	Saves.clear(saved_path)
