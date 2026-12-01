extends "res://tests/test_base.gd"

# PRD 4.6A: element synergy is separate from the existing type synergy.
# 2 distinct heroes on one element -> status effect +8%; 3+ -> +15% and +1 round.

const Synergy = preload("res://scripts/synergy.gd")


func hero(id: String, element: String, type: String = "power") -> Dictionary:
	return {"id": id, "type": type, "element": element}


func wrapped(id: String, element: String) -> Dictionary:
	return {"uid": id, "card": {"id": id, "type": "speed", "element": element}}


func test_two_heroes_on_same_element_get_eight_percent() -> void:
	var bonus: Dictionary = Synergy.element_bonus([hero("wasp", "api"), hero("bomber", "api")])
	check(bonus.has("api"), "2 hero api menghasilkan entri api")
	if not bonus.has("api"):
		return
	eq(bonus.api.count, 2, "count api = 2")
	eq(float(bonus.api.effect_multiplier), 1.08, "dua hero api memberi efek +8%")
	eq(int(bonus.api.duration_bonus), 0, "tingkat dua tidak menambah durasi")
	eq(bonus.dominant_element, "api", "api jadi elemen dominan")
	eq(bonus.dominant_count, 2, "hitungan dominan = 2")
	eq(bonus.active_elements, ["api"], "hanya api yang aktif")


func test_three_heroes_get_fifteen_percent_and_extra_round() -> void:
	var bonus: Dictionary = Synergy.element_bonus([hero("t1", "petir"), hero("t2", "petir"), hero("t3", "petir")])
	check(bonus.has("petir"), "3 hero petir menghasilkan entri petir")
	if not bonus.has("petir"):
		return
	eq(bonus.petir.count, 3, "count petir = 3")
	eq(float(bonus.petir.effect_multiplier), 1.15, "tiga hero memberi efek +15%")
	eq(int(bonus.petir.duration_bonus), 1, "tiga hero menambah satu ronde durasi")
	eq(bonus.dominant_element, "petir", "petir jadi elemen dominan")


func test_four_heroes_cap_at_three_hero_tier() -> void:
	var bonus: Dictionary = Synergy.element_bonus([hero("a", "es"), hero("b", "es"), hero("c", "es"), hero("d", "es")])
	eq(int(bonus.es.count), 4, "count es = 4")
	eq(float(bonus.es.effect_multiplier), 1.15, "empat hero tetap di tingkat +15%")
	eq(int(bonus.es.duration_bonus), 1, "empat hero tetap +1 ronde")


func test_single_hero_element_is_ignored() -> void:
	var bonus: Dictionary = Synergy.element_bonus([hero("drone", "udara"), hero("bot", "tanah")])
	check(not bonus.has("udara"), "satu hero udara tidak menghasilkan entri")
	check(not bonus.has("tanah"), "satu hero tanah tidak menghasilkan entri")
	eq(bonus.dominant_element, "", "tanpa dua hero tidak ada elemen dominan")
	eq(bonus.active_elements, [], "tidak ada elemen aktif")
	eq(Synergy.element_summary([hero("drone", "udara"), hero("bot", "tanah")]), "", "ringkasan kosong saat tidak aktif")


func test_mixed_elements_keep_separate_entries() -> void:
	var bonus: Dictionary = Synergy.element_bonus([
		hero("wasp", "api"), hero("bomber", "api"),
		hero("artillery", "air"), hero("squid", "air"),
	])
	eq(int(bonus.api.count), 2, "dua hero api terpisah dari air")
	eq(int(bonus.air.count), 2, "dua hero air terpisah dari api")
	eq(float(bonus.api.effect_multiplier), 1.08, "api tetap +8%")
	eq(float(bonus.air.effect_multiplier), 1.08, "air tetap +8%")
	eq(bonus.active_elements.size(), 2, "dua elemen aktif berdampingan")
	eq(bonus.active_elements, ["api", "air"], "urutan elemen mengikuti ELEMENT_ORDER")
	eq(bonus.dominant_element, "api", "seri dipecah oleh urutan elemen")


func test_duplicate_hero_does_not_count_twice() -> void:
	var bonus: Dictionary = Synergy.element_bonus([hero("wasp", "api"), hero("wasp", "api"), hero("wasp", "api")])
	check(not bonus.has("api"), "hero id sama tidak dihitung dua kali")
	eq(bonus.dominant_element, "", "tidak ada dominan dari duplikat")
	var pair: Dictionary = Synergy.element_bonus([hero("wasp", "api"), hero("wasp", "api"), hero("bomber", "api")])
	eq(int(pair.api.count), 2, "dua hero unik api tetap tingkat dua")


func test_wrapped_entries_and_missing_elements_are_safe() -> void:
	var bonus: Dictionary = Synergy.element_bonus([
		wrapped("drone", "udara"), wrapped("racer", "udara"),
		{"id": "noelement", "type": "power"},
		{"card": {"id": "blank"}},
		{},
		"bukan kartu",
		null,
	])
	eq(int(bonus.udara.count), 2, "entri berbentuk {\"card\": ...} ikut dihitung")
	eq(bonus.active_elements, ["udara"], "kartu tanpa elemen tidak membuat entri")
	eq(Synergy.element_summary([wrapped("drone", "udara"), wrapped("racer", "udara")]), "UDARA 2 (+8%)",
		"ringkasan tingkat dua untuk UI")


func test_empty_input_is_safe() -> void:
	var bonus: Dictionary = Synergy.element_bonus([])
	eq(bonus.active_elements, [], "input kosong tidak punya elemen aktif")
	eq(bonus.dominant_element, "", "input kosong tanpa dominan")
	eq(bonus.dominant_count, 0, "input kosong tanpa hitungan dominan")
	eq(Synergy.element_summary([]), "", "input kosong menghasilkan ringkasan kosong")
	var only_meta: int = bonus.keys().size() - int(Synergy.ELEMENT_META_KEYS.size())
	eq(only_meta, 0, "input kosong hanya berisi kunci meta")


func test_element_name_is_normalized_and_summary_is_stable() -> void:
	var bonus: Dictionary = Synergy.element_bonus([hero("a", "API"), hero("b", " Api ")])
	check(bonus.has("api"), "nama elemen dinormalkan ke huruf kecil")
	eq(Synergy.element_summary([hero("a", "api"), hero("b", "api"), hero("c", "api")]), "API 3 (+15%, +1T)",
		"ringkasan tingkat tiga menyertakan durasi")


func test_input_entries_are_not_mutated() -> void:
	var entries: Array = [hero("wasp", "api"), wrapped("bomber", "api")]
	var before: String = var_to_str(entries)
	Synergy.element_bonus(entries)
	eq(var_to_str(entries), before, "element_bonus tidak mengubah entri masukan")
	Synergy.element_summary(entries)
	eq(var_to_str(entries), before, "element_summary tidak mengubah entri masukan")


func test_legacy_type_synergy_is_unchanged() -> void:
	var lineup: Array = [
		{"id": "p1", "type": "power", "element": "api"},
		{"id": "p2", "type": "power", "element": "api"},
		{"id": "p3", "type": "power", "element": "api"},
		{"id": "s1", "type": "speed", "element": "udara"},
		{"id": "s2", "type": "speed", "element": "udara"},
		{"id": "t1", "type": "technique", "element": "air"},
	]
	var result: Dictionary = Synergy.compute(lineup)
	eq(result.counts, {"power": 3, "technique": 1, "speed": 2}, "hitungan tipe lama tidak berubah")
	eq(result.tiers, {"power": 2, "technique": 0, "speed": 2}, "tingkat tipe lama tidak berubah")
	eq(float(result.hp_bonus), 0.12, "bonus HP power tingkat dua tetap 0.12")
	eq(float(result.atk_bonus), 0.0, "bonus serang technique tetap 0")
	eq(int(result.gauge_bonus), 8, "bonus gauge speed tingkat dua tetap 8")
	eq(result.labels, ["POWER 2", "SPEED 2"], "label tipe lama tetap sama")
	check(not result.has("api"), "sinergi elemen tidak bocor ke compute()")
	check(not result.has("dominant_element"), "compute() tidak menambah kunci elemen")
