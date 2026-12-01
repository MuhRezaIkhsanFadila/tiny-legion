extends "res://tests/test_base.gd"

# Uji peta roster hero 3D (scripts/hero3d_roster.gd).
# Yang dikunci: 12 id kartu terpetakan, GLB yang diklaim benar-benar ada di
# disk, jumlah kartu tanpa model akurat, ringkasan konsisten, dan peta tidak
# memuat id asing di luar scripts/card_data.gd.

const ROSTER := preload("res://scripts/hero3d_roster.gd")
const CARD_DATA := preload("res://scripts/card_data.gd")
const MODEL_DIR := "res://assets/models/"
const TEST_MODEL_FILES := {
	"bot": "WeldArmBot.glb",
	"guard": "TreadTrooperBot.glb",
	"titan": "TinToyRobot.glb",
}


func test_every_card_id_is_mapped() -> void:
	for card in CARD_DATA.CARDS:
		check(ROSTER.MODEL_MAP.has(card.id), "MODEL_MAP punya entri untuk %s" % card.id)


func test_test_models_resolve_to_real_files() -> void:
	for card_id in TEST_MODEL_FILES.keys():
		var expected: String = MODEL_DIR + TEST_MODEL_FILES[card_id]
		eq(ROSTER.model_for(card_id), expected, "model_for(%s) menunjuk berkas uji" % card_id)
		check(FileAccess.file_exists(expected), "%s ada di disk" % expected)
		check(ROSTER.has_model(card_id), "has_model(%s) true karena berkasnya ada" % card_id)


func test_all_twelve_cards_now_have_a_model() -> void:
	# Awalnya 9 kartu hanya punya kandidat; 9 GLB kandidat itu sudah diunduh
	# dan diimpor, jadi daftar missing harus kosong.
	var missing: Array = ROSTER.missing_cards()
	eq(missing.size(), 0, "tidak ada kartu tanpa GLB (dapat %d: %s)" % [missing.size(), missing])
	for card_id in ROSTER.card_ids():
		var path: String = ROSTER.model_for(card_id)
		check(path.begins_with("res://assets/models/"), "model_for(%s) menunjuk assets/models" % card_id)
		check(ResourceLoader.exists(path), "berkas %s benar-benar ada" % path)


func test_summary_matches_roster_state() -> void:
	var s: Dictionary = ROSTER.summary()
	eq(s.total, 12, "total kartu")
	eq(s.missing, ROSTER.missing_cards().size(), "summary.missing sama dengan missing_cards()")
	eq(s.mapped, s.total - s.missing, "mapped = total - missing")
	eq(s.mapped, 12, "kedua belas kartu sudah punya GLB")
	eq(s.pending_candidates, 12, "setiap kartu punya kandidat Gobkit")


func test_map_has_no_foreign_card_ids() -> void:
	var known := {}
	for card in CARD_DATA.CARDS:
		known[card.id] = true
	var foreign := []
	for card_id in ROSTER.MODEL_MAP.keys():
		if not known.has(card_id):
			foreign.append(card_id)
	eq(foreign, [], "tidak ada id kartu asing di MODEL_MAP")
	eq(ROSTER.MODEL_MAP.size(), CARD_DATA.CARDS.size(), "jumlah entri peta = jumlah kartu")


func test_every_entry_has_candidate_and_reason() -> void:
	for card_id in ROSTER.MODEL_MAP.keys():
		var entry: Dictionary = ROSTER.MODEL_MAP[card_id]
		check(entry.has("candidate") and String(entry.candidate) != "", "%s punya kandidat model" % card_id)
		check(entry.has("reason") and String(entry.reason).length() >= 20, "%s punya alasan satu baris" % card_id)
		check(entry.has("file"), "%s punya medan file" % card_id)


func test_unknown_id_is_handled() -> void:
	eq(ROSTER.model_for("tidak_ada"), "", "id asing mengembalikan path kosong")
	check(not ROSTER.has_model("tidak_ada"), "id asing tidak dianggap punya model")
	eq(ROSTER.entry_for("tidak_ada"), {}, "id asing tidak punya entri")
	eq(ROSTER.candidate_for("tidak_ada"), "", "id asing tidak punya kandidat")


func test_files_named_in_map_exist_when_claimed() -> void:
	for card_id in ROSTER.MODEL_MAP.keys():
		var file: String = ROSTER.MODEL_MAP[card_id].file
		if file == "":
			continue
		check(FileAccess.file_exists(MODEL_DIR + file), "berkas %s untuk %s ada" % [file, card_id])
