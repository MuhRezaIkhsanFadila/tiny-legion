extends "res://tests/test_base.gd"

# Kontrak intro (PRD 4.1 / fase F2). Yang dikunci di sini: timeline data murni
# (urutan beat, total 7.0/2.0/1.5), `advance()` memindahkan beat tepat di batas
# waktu, `skip()` menutup intro + memancarkan kedua sinyal sekali, versi pendek
# hanya memakai beat-nya sendiri, `reduced_motion` tinggal satu beat statis, dan
# panggung 3D tidak pernah dibangun tanpa pohon/headless (baca sumber sebagai teks).
# Suite berjalan di SceneTree._init: tidak ada frame, tidak ada GPU.

const Intro = preload("res://scripts/intro_sequence.gd")
const ROSTER = preload("res://scripts/hero3d_roster.gd")
const SOURCE_PATH := "res://scripts/intro_sequence.gd"


func _approx(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001


## Node intro tanpa masuk pohon: setup saja, `_ready()` tidak berjalan.
func _intro(reduce_motion := false, short := false):
	var node = Intro.new()
	node.setup(reduce_motion, short, "TINY LEGION", "COMMAND DECK 5v5", "LEWATI")
	return node


func _ids(tl: Array) -> Array:
	var ids := []
	for beat in tl:
		ids.append(str(beat["id"]))
	return ids


func _starts(tl: Array) -> Array:
	var values := []
	for beat in tl:
		values.append(float(beat["start"]))
	return values


func _source() -> String:
	return FileAccess.get_file_as_string(SOURCE_PATH)


func _count(source: String, needle: String) -> int:
	var total := 0
	var from := 0
	while true:
		var found := source.find(needle, from)
		if found < 0:
			return total
		total += 1
		from = found + needle.length()
	return total


## Potong satu fungsi dari sumber (sampai `func` berikutnya, rata kiri atau
## ber-indentasi satu tab untuk kelas dalam).
func _function_block(source: String, name: String) -> String:
	var needle := "func %s(" % name
	var start := source.find(needle)
	if start < 0:
		return ""
	var end := source.length()
	for marker in ["\nfunc ", "\n\tfunc "]:
		var found := source.find(marker, start + needle.length())
		if found >= 0:
			end = mini(end, found)
	return source.substr(start, end - start)


# ------------------------------------------------------------------ data beat

func test_full_beats_follow_the_prd_table() -> void:
	var tl := Intro.build_timeline(Intro.Mode.FULL)
	eq(tl.size(), 5, "versi penuh punya 5 beat")
	eq(_ids(tl), ["dark_pulse", "campus_parallax", "hero_parade", "title_reveal", "cross_fade"],
		"urutan beat sama dengan tabel PRD 4.1")
	var expected_starts := [0.0, 1.0, 3.0, 5.5, 6.5]
	var expected_durations := [1.0, 2.0, 2.5, 1.0, 0.5]
	var starts := _starts(tl)
	for index in tl.size():
		check(_approx(float(starts[index]), float(expected_starts[index])),
			"beat %d mulai di %.1f dtk (dapat %.3f)" % [index, expected_starts[index], starts[index]])
		check(_approx(float(tl[index]["duration"]), float(expected_durations[index])),
			"beat %d berdurasi %.1f dtk" % [index, expected_durations[index]])
	check(Intro.is_contiguous(tl), "beat penuh bersambung tanpa celah")
	check(_approx(Intro.total_duration(tl), 7.0), "total versi penuh 7.0 dtk")
	check(_approx(Intro.total_duration(tl), Intro.FULL_DURATION), "total = konstanta FULL_DURATION")


func test_parade_beat_uses_walk_then_idle_with_one_special() -> void:
	var tl := Intro.build_timeline(Intro.Mode.FULL)
	var parade := Intro.beat_at(tl, 3.5)
	eq(str(parade["id"]), "hero_parade", "t=3.5 masih beat parade")
	eq(parade["clips"], ["Walk", "Idle"], "parade memakai Walk lalu Idle")
	eq(str(parade["accent"]), "Special", "satu hero memainkan Special sebagai aksen")
	var heroes := int(parade["heroes"])
	check(heroes >= 3 and heroes <= 5, "parade membawa 3-5 hero (dapat %d)" % heroes)
	check(heroes <= Intro.MAX_LOADED_MODELS, "jumlah hero tidak melebihi batas %d model" % Intro.MAX_LOADED_MODELS)
	eq(int(tl[0]["heroes"]), 0, "beat non-parade tidak membawa hero")


func test_short_and_reduced_durations() -> void:
	var short := Intro.build_timeline(Intro.Mode.SHORT)
	eq(short.size(), 2, "versi pendek 2 beat (logo + fade)")
	eq(_ids(short), ["logo", "cross_fade"], "versi pendek hanya logo lalu fade")
	check(_approx(Intro.total_duration(short), 2.0), "total versi pendek 2.0 dtk")
	check(Intro.is_contiguous(short), "versi pendek bersambung")

	var reduced := Intro.build_timeline(Intro.Mode.REDUCED)
	eq(reduced.size(), 1, "reduced_motion hanya satu beat statis")
	eq(str(reduced[0]["id"]), "title_static", "beat reduced bernama title_static")
	eq(int(reduced[0]["action"]), Intro.Action.TITLE_STATIC, "aksi beat reduced = TITLE_STATIC")
	check(_approx(Intro.total_duration(reduced), 1.5), "total reduced 1.5 dtk")
	check(_approx(float(reduced[0]["start"]), 0.0), "beat reduced mulai di 0.0")


# ---------------------------------------------------------------------- waktu

func test_advance_moves_beats_on_time_boundaries() -> void:
	var node = _intro()
	eq(node.current_beat_id(), &"dark_pulse", "t=0 berada di gelap+denyut")
	check(_approx(node.progress(), 0.0), "progress awal 0")
	node.advance(0.99)
	eq(node.current_beat_id(), &"dark_pulse", "t=0.99 masih gelap+denyut")
	node.advance(0.01)
	eq(node.current_beat_id(), &"campus_parallax", "t=1.0 pindah ke kampus parallax")
	node.advance(1.99)
	eq(node.current_beat_id(), &"campus_parallax", "t=2.99 masih kampus")
	node.advance(0.01)
	eq(node.current_beat_id(), &"hero_parade", "t=3.0 pindah ke parade hero")
	node.advance(2.5)
	eq(node.current_beat_id(), &"title_reveal", "t=5.5 pindah ke judul+subjudul")
	node.advance(1.0)
	eq(node.current_beat_id(), &"cross_fade", "t=6.5 pindah ke cross-fade")
	check(not node.finished(), "t=6.5 intro belum selesai")
	node.advance(0.5)
	check(node.finished(), "t=7.0 intro selesai")
	check(_approx(node.time(), 7.0), "jam berhenti tepat di total")
	node.free()


func test_progress_and_time_clamp_at_total() -> void:
	var node = _intro()
	node.advance(3.5)
	check(_approx(node.progress(), 0.5), "3.5/7.0 = progress 0.5")
	check(_approx(node.time(), 3.5), "jam mengikuti delta")
	node.advance(-2.0)
	check(_approx(node.time(), 3.5), "delta negatif tidak memundurkan jam")
	node.advance(100.0)
	check(_approx(node.time(), 7.0), "jam tidak melewati total")
	check(_approx(node.progress(), 1.0), "progress mentok di 1.0")
	check(node.finished(), "delta besar menutup intro")
	node.free()


func test_natural_finish_emits_finished_intro_once() -> void:
	var node = _intro()
	var hits := [0, 0]
	node.skipped.connect(func() -> void: hits[0] += 1)
	node.finished_intro.connect(func() -> void: hits[1] += 1)
	node.advance(7.0)
	eq(hits[1], 1, "finished_intro dipancarkan sekali saat timeline habis")
	eq(hits[0], 0, "jalur alami tidak memancarkan skipped")
	node.advance(1.0)
	eq(hits[1], 1, "advance setelah selesai tidak memancarkan sinyal lagi")
	node.free()


# ----------------------------------------------------------------------- skip

func test_skip_marks_finished_and_emits_both_signals() -> void:
	var node = _intro()
	var order := []
	node.skipped.connect(func() -> void: order.append("skipped"))
	node.finished_intro.connect(func() -> void: order.append("finished_intro"))
	node.advance(2.0)
	node.skip()
	check(node.finished(), "skip() langsung menandai finished")
	check(_approx(node.time(), 7.0), "skip melompat ke akhir timeline")
	check(_approx(node.progress(), 1.0), "skip membuat progress 1.0")
	eq(order, ["skipped", "finished_intro"], "skip memancarkan skipped lalu finished_intro")
	node.skip()
	eq(order.size(), 2, "skip kedua tidak memancarkan sinyal lagi")
	node.free()


# ------------------------------------------------------- versi pendek/reduced

func test_short_instance_only_uses_short_beats() -> void:
	var node = _intro(false, true)
	eq(node.timeline.size(), 2, "instance pendek memakai 2 beat")
	var ids := _ids(node.timeline)
	check(not ids.has("hero_parade"), "versi pendek tanpa parade")
	check(not ids.has("campus_parallax"), "versi pendek tanpa kampus")
	check(not ids.has("dark_pulse"), "versi pendek tanpa layar gelap")
	check(_approx(node.duration(), 2.0), "durasi instance pendek 2.0 dtk")
	node.advance(1.4)
	eq(node.current_beat_id(), &"cross_fade", "t=1.4 sudah cross-fade di versi pendek")
	node.advance(0.6)
	check(node.finished(), "versi pendek selesai di 2.0 dtk")
	node.free()


func test_reduced_motion_is_one_static_beat() -> void:
	var node = _intro(true, false)
	eq(node.timeline.size(), 1, "reduced_motion hanya satu beat")
	eq(node.current_beat_id(), &"title_static", "beat tunggal = kartu judul statis")
	check(_approx(node.duration(), 1.5), "reduced_motion 1.5 dtk")
	node.advance(0.75)
	eq(node.current_beat_id(), &"title_static", "beat tetap sama di tengah durasi")
	check(not node.finished(), "reduced_motion belum selesai di 0.75 dtk")
	node.advance(0.75)
	check(node.finished(), "reduced_motion selesai di 1.5 dtk")
	node.free()

	# Mode menang atas `short`: reduced selalu satu beat.
	eq(Intro.choose_mode(true, true), Intro.Mode.REDUCED, "intro_seen + reduced tetap REDUCED")
	eq(Intro.choose_mode(false, false), Intro.Mode.FULL, "kunjungan pertama = FULL")
	eq(Intro.choose_mode(true, false), Intro.Mode.SHORT, "kunjungan berikutnya = SHORT")


func test_skip_target_matches_duration() -> void:
	for mode in [Intro.Mode.FULL, Intro.Mode.SHORT, Intro.Mode.REDUCED]:
		var tl := Intro.build_timeline(mode)
		check(_approx(Intro.skip_target(tl), Intro.total_duration(tl)), "skip_target == total_duration")


# ------------------------------------------------------------- batas teks/3D

func test_parade_cards_are_capped_and_have_models() -> void:
	var cards := Intro.parade_cards()
	check(cards.size() > 0, "parade punya kandidat kartu")
	check(cards.size() <= Intro.MAX_LOADED_MODELS, "parade tidak memuat lebih dari 5 model")
	for card_id in cards:
		check(ROSTER.has_model(str(card_id)), "kartu %s punya GLB nyata" % card_id)
	eq(Intro.normalised_scale(4.0), 0.5, "normalisasi 2.0/4.0 = 0.5")
	check(_approx(Intro.normalised_scale(2.0), 1.0), "model setinggi 2.0 tidak diskalakan")
	check(_approx(Intro.normalised_scale(0.0), 1.0), "tinggi 0 tidak menghasilkan skala tak hingga")


func test_stage_is_not_built_headless_or_without_tree() -> void:
	eq(DisplayServer.get_name(), "headless", "suite berjalan headless")
	var loose = _intro()
	loose._ready()
	eq(loose.stage, null, "tanpa pohon, panggung 3D tidak dibuat")
	loose.free()

	var mounted = _intro()
	runner.root.add_child(mounted)
	# _init SceneTree tidak menjalankan frame pertama, jadi _ready() dipanggil
	# manual seperti test_menu_stage3d. _build_ui() sendiri sudah berpagar.
	mounted._ready()
	eq(mounted.stage, null, "headless: panggung 3D tidak dibuat walau node masuk pohon")
	check(mounted.get_node_or_null("IntroStage3D") == null, "tidak ada node IntroStage3D di headless")
	check(mounted.find_child("IntroTitle", true, false) != null, "teks judul tetap dibangun 2D")
	check(bool(mounted.finished()) == false, "intro baru belum selesai")
	runner.root.remove_child(mounted)
	mounted.free()


func test_source_guards_every_subviewport_behind_headless_check() -> void:
	var source := _source()
	check(source.length() > 0, "sumber intro terbaca")
	check(not source.contains("class_name"), "berkas tanpa class_name")
	eq(_count(source, "SubViewport.new()"), 1, "hanya satu SubViewport dibuat")

	var build := _function_block(source, "_maybe_build_stage")
	check(build != "", "fungsi _maybe_build_stage ada")
	check(build.contains("DisplayServer.get_name()") and build.contains('"headless"'),
		"guard headless ada di _maybe_build_stage")
	check(build.contains("is_inside_tree()"), "guard pohon ada di _maybe_build_stage")
	check(build.contains("add_child(stage)"), "panggung ditambahkan dari _maybe_build_stage")
	check(build.find("is_inside_tree()") < build.find("add_child("),
		"guard pohon dievaluasi sebelum add_child")

	var enter := _function_block(source, "_enter_tree")
	check(enter.contains("_can_render()"), "panggung 3D memeriksa _can_render() sebelum membangun")
	check(enter.find("_can_render()") < enter.find("_build_viewport()"),
		"guard berjalan sebelum viewport dibangun")

	var can_render := _function_block(source, "_can_render")
	check(can_render.contains("is_inside_tree()"), "_can_render memeriksa pohon")
	check(can_render.contains('DisplayServer.get_name() != "headless"'), "_can_render memeriksa headless")
	check(not source.contains('OS.has_feature("headless")'), "tidak memakai OS.has_feature (BUG-SAVE-02)")

	var height := _function_block(source, "measured_height")
	check(height.contains("get_aabb().size.y"), "tinggi diukur dari mesh_instance.get_aabb()")
	check(height.contains("* model.scale.y"), "tinggi dikali skala root model")
	check(source.contains("MEASURE_FRAMES") and source.contains("MEASURE_FRAMES := 3"),
		"pengukuran menunggu 3 frame")
	check(source.contains("MAX_MODELS := 5"), "batas 5 model ditulis eksplisit")
	check(source.contains("TARGET_HEIGHT := 2.0"), "target tinggi 2.0 ditulis eksplisit")
	check(source.contains("func release()"), "model dibebaskan lewat release()")


func test_texts_come_from_the_caller() -> void:
	var node = _intro()
	eq(node.title_text, "TINY LEGION", "judul disimpan dari parameter")
	eq(node.subtitle_text, "COMMAND DECK 5v5", "subjudul disimpan dari parameter")
	eq(node.skip_text, "LEWATI", "label lewati disimpan dari parameter")
	var source := _source()
	check(not source.contains("L.t("), "tidak memanggil Locale langsung")
	check(not source.contains("locale.gd"), "tidak memuat kamus locale")
	check(not source.contains("Klik untuk lewati"), "tidak ada literal teks UI Indonesia")
	check(not source.contains("COMMAND DECK"), "tidak ada literal subjudul di skrip")
	node.free()
