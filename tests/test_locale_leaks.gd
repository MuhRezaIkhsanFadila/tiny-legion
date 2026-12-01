extends "res://tests/test_base.gd"

# Kunci anti-bocor bahasa: mengunci (a) tidak ada teks UI keras di dua view
# pertempuran, (b) semua label status unit dibangun dari Locale, dan
# (c) mode EN tidak memuat kata Indonesia yang lazim muncul di UI.

const LocaleScript = preload("res://scripts/locale.gd")
const TeamBattleViewScript = preload("res://scripts/team_battle_view.gd")
const ArenaCampusesScript = preload("res://scripts/arena_campuses.gd")
const MissionDataScript = preload("res://scripts/mission_data.gd")

const BATTLE_SOURCE := "res://scripts/team_battle_view.gd"
const ARENA_SOURCE := "res://scripts/arena_campuses.gd"

# Kata Indonesia yang paling sering bocor ke mode EN.
const INDONESIAN_UI_WORDS := ["status", "aktif", "pilih", "misi", "koin", "lawan", "hidup", "ronde"]

# Kata Inggris yang tidak boleh tersisa di teks versi id (mode ID).
const ENGLISH_IN_ID_WORDS := ["draw", "log", "combat", "game over", "champion", "mission", "opponent"]

const NEW_KEYS := [
	"TEAM_BATTLE_LOG_STATUS",
	"TEAM_BATTLE_LOG_STATUS_END",
	"CAMPUS_NAME_HUKUM",
	"CAMPUS_NAME_FISIP",
	"CAMPUS_NAME_STUDI_ISLAM",
	"CAMPUS_NAME_FTI",
	"CAMPUS_NAME_LAPANGAN_UTAMA",
]


func _ready() -> void:
	LocaleScript.set_lang("id")


func _entry(uid: String, row: String = "front") -> Dictionary:
	return {"uid": uid, "level": 1, "stars": 1, "row": row, "card": {
		"id": "bot", "name": "Bot", "hp": 10, "type": "power", "skill": "bulwark", "element": "logam",
	}}


func _battle() -> Control:
	var view := TeamBattleViewScript.new()
	view.size = Vector2(1280, 720)
	view.configure([_entry("p0"), _entry("p1", "back")], [_entry("e0")], {"events": []})
	return view


func _texts(node: Node, out: Array) -> Array:
	if node is Label or node is Button:
		out.append(str(node.text))
	for child in node.get_children():
		_texts(child, out)
	return out


func _has_word(text: String, word: String) -> bool:
	var re := RegEx.new()
	if re.compile("\\b" + word.to_lower() + "\\b") != OK:
		return false
	return re.search(text.to_lower()) != null


func test_every_key_has_id_and_en_and_ids_stay_unique() -> void:
	eq(LocaleScript.keys_missing_translation(), [], "tidak ada key tanpa terjemahan id/en")
	eq(LocaleScript.duplicate_id_texts(), [], "tidak ada teks id duplikat antar key")
	for key in NEW_KEYS:
		if not check(LocaleScript.has_key(key), "key baru wajib ada: %s" % key):
			continue
		check(LocaleScript.t(key, "id").strip_edges() != "", "key %s punya versi id" % key)
		check(LocaleScript.t(key, "en").strip_edges() != "", "key %s punya versi en" % key)


func test_battle_view_source_has_no_hardcoded_battle_copy() -> void:
	var source := FileAccess.get_file_as_string(BATTLE_SOURCE)
	if not check(source.length() > 1000, "sumber team_battle_view.gd terbaca"):
		return
	for forbidden in ["GAME OVER", "TOURNAMENT CHAMPION", "OPPONENT STYLE", "Status elemen", "CLAIM REWARD"]:
		check(not source.contains(forbidden), "teks keras '%s' harus hilang dari team_battle_view.gd" % forbidden)
	check(source.contains("L.t(\"TEAM_BATTLE_LOG_STATUS\")"), "log status memakai kunci locale")


func test_arena_source_has_no_indonesian_campus_proper_names() -> void:
	var source := FileAccess.get_file_as_string(ARENA_SOURCE)
	if not check(source.length() > 500, "sumber arena_campuses.gd terbaca"):
		return
	for forbidden in ["Hukum", "FISIP", "FTI", "Studi Islam"]:
		check(not source.contains(forbidden), "nama kampus Indonesia '%s' tidak boleh keras di arena" % forbidden)
	LocaleScript.set_lang("en")
	eq(ArenaCampusesScript.sign_for("north"), "CAMPUS 1", "papan arena EN memakai CAMPUS")
	eq(ArenaCampusesScript.sign_for("south"), "CAMPUS 3", "papan arena EN konsisten per sisi")
	LocaleScript.set_lang("id")
	eq(ArenaCampusesScript.sign_for("north"), "KAMPUS 1", "papan arena ID memakai KAMPUS")


func test_unit_status_log_is_built_from_locale_keys() -> void:
	var event := {"kind": "status", "actor": "p0", "target": "p0", "applied": "wet", "t": 7}
	LocaleScript.set_lang("en")
	var view := _battle()
	var en_line: String = view._log_line(event)
	check(en_line.contains("WET ACTIVE"), "status EN memakai kata EN: %s" % en_line)
	check(not en_line.contains("AKTIF") and not en_line.contains("Status"), "status EN bebas kata Indonesia: %s" % en_line)
	var en_expired: String = view._log_line({"kind": "status", "target": "p0", "applied": "", "t": 8})
	eq(en_expired, "08  Bot · element effect faded", "status kedaluwarsa EN")
	LocaleScript.set_lang("id")
	var id_line: String = view._log_line(event)
	eq(id_line, "07  Bot · WET AKTIF", "status ID memakai kunci id")
	var id_expired: String = view._log_line({"kind": "status", "target": "p0", "t": 8})
	eq(id_expired, "08  Bot · efek elemen berakhir", "status kedaluwarsa ID")
	eq(view._status_text({"shield": 0, "statuses": [{"label": "WET", "turns": 2}]}), "WET",
		"badge unit tetap memakai token engine, bukan teks bebas")
	view.free()


func test_english_mode_has_no_indonesian_ui_words() -> void:
	LocaleScript.set_lang("en")
	var view := _battle()
	var texts: Array = _texts(view, [])
	var joined: String = "\n".join(texts)
	for word in INDONESIAN_UI_WORDS:
		check(not _has_word(joined, word), "kata id '%s' muncul di layar EN: %s" % [word, joined])
	check(joined.contains("ACTIONS 0 / 0"), "hitung aksi tampil EN")
	check(joined.contains("YOUR LEGION"), "roster tampil EN")
	var map_hits: Array = []
	for key in LocaleScript.KEYS:
		var en_text := str(LocaleScript.t(key, "en"))
		for word in ["status", "aktif", "pilih"]:
			if _has_word(en_text, word):
				map_hits.append("%s [%s]" % [key, word])
	check(map_hits.is_empty(), "kamus EN memuat kata id: %s" % str(map_hits))
	view.free()
	LocaleScript.set_lang("id")


func test_indonesian_mode_has_no_english_end_and_brief_copy() -> void:
	LocaleScript.set_lang("id")
	eq(LocaleScript.t("END_CHAMPION"), "JUARA TURNAMEN", "gelar juara tampil Indonesia")
	eq(LocaleScript.t("END_GAME_OVER"), "PERMAINAN BERAKHIR", "game over tampil Indonesia")
	eq(LocaleScript.t("END_MISSION_LOST"), "MISI GAGAL", "misi gagal tampil Indonesia")
	check(not LocaleScript.t("BRIEF_OPPONENT").contains("OPPONENT STYLE"), "briefing tidak lagi OPPONENT STYLE")
	check(LocaleScript.t("BRIEF_OPPONENT", "id").begins_with("GAYA LAWAN"), "briefing ID memakai GAYA LAWAN")
	eq(LocaleScript.t("DUEL_CLAIM"), "AMBIL HADIAH", "tombol duel ID")
	eq(LocaleScript.t("DUEL_NEXT_ROUND"), "RONDE BARU", "tombol ronde ID")
	eq(LocaleScript.t("END_CHAMPION", "en"), "TOURNAMENT CHAMPION", "mode EN tetap memakai istilah EN")
	eq(LocaleScript.t("TEAM_BATTLE_DRAW"), "SERI · HASIL SEIMBANG", "hasil seri tampil ID")
	eq(LocaleScript.t("TEAM_BATTLE_LOG"), "CATATAN TEMPUR · 5 TERAKHIR", "judul log tampil ID")
	var id_hits: Array = []
	for key in LocaleScript.KEYS:
		var id_text := str(LocaleScript.t(key, "id"))
		for word in ENGLISH_IN_ID_WORDS:
			if _has_word(id_text, word):
				id_hits.append("%s [%s]" % [key, word])
	check(id_hits.is_empty(), "teks id masih memuat istilah Inggris: %s" % str(id_hits))


func test_every_mission_location_has_a_locale_name() -> void:
	for mission in MissionDataScript.MISSIONS:
		var location := str(mission.get("location", ""))
		check(LocaleScript.PLACES.has(location), "lokasi misi tanpa padanan locale: %s" % location)
	LocaleScript.set_lang("en")
	eq(LocaleScript.place("Hukum"), "LAW", "Hukum tampil EN")
	eq(LocaleScript.place("FISIP"), "SOCIAL & POLITICAL SCIENCES", "FISIP tampil EN")
	eq(LocaleScript.place("Studi Islam"), "ISLAMIC STUDIES", "Studi Islam tampil EN")
	eq(LocaleScript.place("FTI"), "FTI", "akronim resmi dipertahankan, bukan dikarang")
	eq(LocaleScript.place("Lapangan Utama"), "MAIN FIELD", "lapangan utama tampil EN")
	eq(LocaleScript.place("Tempat Antah Berantah"), "Tempat Antah Berantah", "lokasi tak dikenal lolos apa adanya")
	LocaleScript.set_lang("id")
	eq(LocaleScript.place("Hukum"), "HUKUM", "mode id tetap HUKUM")


func test_unit_meta_label_reads_at_ten_pixels_and_stays_inside_card() -> void:
	var view := _battle()
	view.apply_event({"kind": "attack", "actor": "p0", "target": "e0", "damage": 3, "hp": 120, "max_hp": 198, "energy": 100})
	var font: Font = ThemeDB.fallback_font
	for uid in view.states.keys():
		var unit = view.find_child("TeamUnit" + str(uid), true, false)
		var meta = view.find_child("UnitMeta" + str(uid), true, false)
		if not check(unit != null and meta != null, "%s punya label meta" % uid):
			continue
		var font_size: int = int(meta.get_theme_font_size("font_size"))
		check(font_size >= 10, "%s meta minimal 10 px (sekarang %d)" % [uid, font_size])
		var rect := Rect2(meta.position, meta.size)
		check(Rect2(Vector2.ZERO, unit.size).grow(1.0).encloses(rect), "%s meta tidak melewati kartu" % uid)
		var width: float = font.get_string_size(str(meta.text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		check(width <= rect.size.x, "%s meta '%s' muat %.1f px (kotak %.1f)" % [uid, meta.text, width, rect.size.x])
	view.free()
