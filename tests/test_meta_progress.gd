extends TestBase
# Uji MetaProgress (Pangkat Komandan): rumus XP, kurva pangkat, hadiah kosmetik,
# serialisasi, dan persistensi atomik.
#
# Tiap tes memakai `meta_path` scratch sendiri, jadi profil pemain tidak pernah
# tersentuh dan tes tidak saling mewarisi state.


func _path(tag: String) -> String:
	return make_temp_dir(tag).path_join("meta.json")


func _instance(tag: String) -> MetaProgress:
	var mp := MetaProgress.new()
	mp.meta_path = _path(tag)
	return mp


func _read(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text


# --- Rumus XP ---
func test_xp_sources_match_spec() -> void:
	eq(MetaProgress.xp_win(1), 40, "menang misi 1 = 30 + 10*1")
	eq(MetaProgress.xp_win(7), 100, "menang misi 7 = 30 + 10*7")
	eq(MetaProgress.xp_win(0), 30, "menang misi 0 = 30")
	eq(MetaProgress.xp_loss(), 10, "kalah = 10")
	eq(MetaProgress.xp_champion_bonus(), 100, "menamatkan run = 100")
	eq(MetaProgress.xp_first_card(), 5, "kartu baru pertama = 5")


# --- Kurva pangkat ---
func test_curve_steps() -> void:
	eq(MetaProgress.xp_to_next(1), 120, "1 -> 2 = 80 + 40")
	eq(MetaProgress.xp_to_next(2), 160, "2 -> 3 = 80 + 80")
	eq(MetaProgress.xp_to_next(5), 280, "5 -> 6 = 80 + 200")
	eq(MetaProgress.xp_to_next(9), 440, "9 -> 10 = 80 + 360")
	eq(MetaProgress.xp_to_next(10), 0, "batas pangkat tidak punya langkah")


func test_cumulative_xp_to_rank_10() -> void:
	# Ambang kumulatif eksak hasil penjumlahan kurva 80 + 40*r, r = 1..9.
	var expected := {2: 120, 3: 280, 4: 480, 5: 720, 6: 1000, 7: 1320, 8: 1680, 9: 2080, 10: 2520}
	var running := 0
	for r in range(1, 10):
		running += 80 + 40 * r
		eq(running, int(expected[r + 1]), "XP kumulatif ke pangkat %d" % (r + 1))
		eq(MetaProgress.rank_from_total(running), r + 1, "tepat di ambang pangkat %d" % (r + 1))
		eq(MetaProgress.rank_from_total(running - 1), r, "satu di bawah ambang pangkat %d" % (r + 1))
	eq(MetaProgress.rank_from_total(2520), 10, "2520 XP = pangkat 10")
	eq(MetaProgress.rank_from_total(0), 1, "0 XP = pangkat 1")
	eq(MetaProgress.rank_from_total(-50), 1, "XP negatif tetap pangkat 1")


func test_multi_rank_jump_awards_every_skipped_reward() -> void:
	var mp := MetaProgress.new()
	var result := mp.add_xp(1000)
	eq(result["rank_before"], 1, "rank_before")
	eq(result["rank_after"], 6, "1000 XP melompat ke pangkat 6")
	eq(result["xp_gained"], 1000, "xp_gained")
	check(bool(result["ranked_up"]), "ranked_up true")
	eq((result["unlocks"] as Array).size(), 5, "hadiah pangkat 2..6 semuanya didapat")
	eq(mp.unlock_list().size(), 5, "unlock_list sinkron")
	check(mp.has_unlock("theme_dusk"), "pangkat 2: tema")
	check(mp.has_unlock("starter_b"), "pangkat 3: starter deck B")
	check(mp.has_unlock("avatar_frame"), "pangkat 4: bingkai avatar")
	check(mp.has_unlock("intro_spark"), "pangkat 5: efek intro")
	check(mp.has_unlock("starter_c"), "pangkat 6: starter deck C")
	check(not mp.has_unlock("arena_theme"), "pangkat 8 belum terbuka")


func test_rank_cap_is_10() -> void:
	var mp := MetaProgress.new()
	var result := mp.add_xp(999999)
	eq(result["rank_after"], 10, "XP besar berhenti di pangkat 10")
	eq(mp.rank, 10, "state rank ikut batas")
	eq(MetaProgress.rank_from_total(10_000_000), 10, "rank_from_total dibatasi")
	var progress := mp.rank_progress()
	eq(progress["rank"], 10, "rank_progress di batas")
	eq(progress["xp_needed"], 0, "tidak butuh XP lagi")
	check(absf(float(progress["ratio"]) - 1.0) < 0.0001, "ratio penuh di batas")
	check(mp.has_unlock("title_commander"), "pangkat 10: gelar")
	check(mp.has_unlock("frame_gold"), "pangkat 10: bingkai emas")


func test_rank_progress_mid_rank() -> void:
	var mp := MetaProgress.new()
	mp.add_xp(150)
	var progress := mp.rank_progress()
	eq(progress["rank"], 2, "150 XP = pangkat 2")
	eq(progress["xp_in_rank"], 30, "sisa di pangkat = 150 - 120")
	eq(progress["xp_needed"], 160, "kebutuhan pangkat 2 = 160")
	check(absf(float(progress["ratio"]) - 30.0 / 160.0) < 0.0001, "ratio = 30/160")


# --- Penanda ---
func test_mark_card_seen_grants_xp_only_once() -> void:
	var mp := MetaProgress.new()
	check(mp.mark_card_seen("sniper"), "kartu pertama kali -> true")
	eq(mp.xp_total, 5, "kartu baru memberi 5 XP")
	check(not mp.mark_card_seen("sniper"), "kartu sama -> false")
	eq(mp.xp_total, 5, "XP tidak dobel")
	eq(mp.cards_seen.size(), 1, "cards_seen tidak duplikat")
	check(mp.mark_card_seen("titan"), "kartu lain -> true")
	eq(mp.xp_total, 10, "kartu kedua menambah 5 XP lagi")
	check(not mp.mark_card_seen(""), "id kosong ditolak")


func test_record_run_tracks_loss_and_win() -> void:
	var mp := _instance("record-run")
	var loss := mp.record_run(false, 0)
	eq(loss["xp_gained"], 10, "kalah tetap dapat 10 XP")
	eq(mp.xp_total, 10, "XP kalah tercatat")
	eq(mp.runs_completed, 1, "run kalah dihitung")
	check(not bool(loss["ranked_up"]), "kalah tidak menaikkan pangkat")
	var win := mp.record_run(true, 4)
	eq(win["xp_gained"], 70, "menang misi 4 = 70 XP")
	eq(mp.xp_total, 80, "XP menang ditambahkan")
	eq(mp.runs_completed, 2, "run menang dihitung")
	var champion := mp.record_run(true, 5, true)
	eq(champion["xp_gained"], 180, "menang misi 5 + tamat = 80 + 100")
	eq(mp.xp_total, 260, "total XP kumulatif")


# --- Serialisasi ---
func test_serialization_roundtrip() -> void:
	var mp := MetaProgress.new()
	mp.add_xp(480)
	mp.mark_card_seen("sniper")
	mp.mark_intro_seen()
	mp.record_run_completed()

	var data := mp.to_dictionary()
	eq(data["version"], 1, "version tersimpan")
	eq(data["rank"], 4, "480 XP = pangkat 4")
	eq((data["unlocks"] as Array).size(), 3, "tiga hadiah pangkat 2..4")

	var restored := MetaProgress.new()
	check(restored.from_dictionary(data), "from_dictionary menerima payload valid")
	eq(restored.to_dictionary(), data, "round-trip identik")
	eq(restored.xp_total, mp.xp_total, "xp_total pulih")
	eq(restored.cards_seen, mp.cards_seen, "cards_seen pulih")
	check(restored.intro_seen, "intro_seen pulih")
	eq(restored.runs_completed, 1, "runs_completed pulih")

	check(not restored.from_dictionary({"xp_total": "bukan angka"}), "payload rusak ditolak")
	check(not restored.from_dictionary("bukan dict"), "non-dictionary ditolak")
	eq(restored.xp_total, mp.xp_total, "state lama tidak berubah saat payload ditolak")


# --- Persistensi ---
func test_load_or_create_creates_then_loads() -> void:
	var mp := _instance("load-create")
	check(mp.load_or_create() == mp, "load_or_create mengembalikan instance sendiri")
	eq(mp.xp_total, 0, "profil baru mulai 0 XP")
	eq(mp.rank, 1, "profil baru mulai pangkat 1")

	mp.add_xp(300)
	check(mp.save(), "save berhasil")
	check(not FileAccess.file_exists(mp.meta_path + ".tmp"), "tidak ada .tmp tertinggal")

	var restored := MetaProgress.new()
	restored.meta_path = mp.meta_path
	restored.load_or_create()
	eq(restored.xp_total, 300, "XP pulih dari berkas")
	eq(restored.rank, 3, "pangkat pulih dari berkas")
	check(FileAccess.file_exists(mp.meta_path), "berkas meta terpisah ada di meta_path")


func test_corrupt_file_is_quarantined() -> void:
	var mp := _instance("corrupt")
	var file := FileAccess.open(mp.meta_path, FileAccess.WRITE)
	check(file != null, "berkas rusak bisa ditulis")
	file.store_string("{ ini : bukan json ][")
	file.flush()
	file.close()

	mp.load_or_create()
	eq(mp.xp_total, 0, "berkas rusak -> progres default")
	eq(mp.rank, 1, "berkas rusak -> pangkat 1")
	check(FileAccess.file_exists(mp.meta_path + ".bak"), "berkas rusak dikarantina ke .bak")
	check(_read(mp.meta_path + ".bak").begins_with("{ ini"), "isi rusak utuh di .bak")


func test_failed_write_keeps_previous_file() -> void:
	var mp := _instance("write-fail")
	mp.add_xp(500)
	check(mp.save(), "save awal berhasil")
	var before_text := _read(mp.meta_path)
	check(before_text != "", "berkas awal berisi")

	# Halangi penulisan: direktori menempati jalur .tmp sehingga open gagal.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(mp.meta_path + ".tmp"))
	mp.add_xp(500)
	check(not mp.save(), "save gagal saat .tmp tidak bisa ditulis")

	eq(_read(mp.meta_path), before_text, "berkas lama tidak tersentuh")
	var data: Variant = JSON.parse_string(_read(mp.meta_path))
	eq(int(data["xp_total"]), 500, "isi lama tetap 500 XP")
