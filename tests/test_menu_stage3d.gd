extends "res://tests/test_base.gd"

# Kontrak panggung 3D menu (MenuStage3D). Yang dikunci di sini: node dibuat
# dengan nama stabil, tiga model termuat dengan tinggi ternormalisasi, kamera
# membingkai barisan robot, dan putaran benar-benar mati saat reduced_motion.
# Semua jalan headless: tidak ada GPU, timer, atau await.

const Stage = preload("res://scripts/menu_stage_3d.gd")


func _build(reduce_motion: bool, cards: Array = ["titan", "bot", "guard"]):
	# Suite berjalan di dalam SceneTree._init, jadi _ready() bawaan akan ditunda
	# sampai frame pertama (yang tidak pernah terjadi di headless). _ready()
	# dipanggil manual dan node tidak dimasukkan ke tree — tidak ada dobel _ready.
	var node = Stage.new()
	node.name = "MenuStage3D"
	node.setup(reduce_motion, cards)
	node._ready()
	return node


func test_stage_is_instantiable_and_keeps_stable_node_names() -> void:
	var node = _build(true)
	check(node != null, "skrip panggung bisa diinstansiasi")
	check(node.stage != null, "Stage3DRoot dibuat")
	if node.stage != null:
		eq(node.stage.name, "Stage3DRoot", "nama root panggung stabil")
	check(node.viewport != null, "Stage3DViewport dibuat")
	if node.viewport != null:
		eq(node.viewport.name, "Stage3DViewport", "nama viewport stabil")
		check(node.viewport.transparent_bg, "viewport transparan agar panel putih tembus")
		check(node.viewport.own_world_3d, "panggung punya world 3D sendiri")
	eq(node.custom_minimum_size, Vector2(660, 214), "ukuran panggung tetap 660x214 di panel 708x272")
	node.free()


func test_three_models_are_loaded_with_names_and_pixel_budget() -> void:
	var node = _build(true, ["titan", "bot", "guard"])
	eq(node.models.size(), 3, "tiga model dimuat dari roster kartu")
	# PRD 4.7: hero mecha prosedural -> nama Stage3D_<id kartu>; GLB lama -> Stage3D<Model>.
	var expected := ["_titan", "_bot", "_guard"] if Stage.ROSTER.USE_MECHA else ["TinToyRobot", "WeldArmBot", "TreadTrooperBot"]
	for index in node.models.size():
		var model: Node3D = node.models[index]
		eq(model.name, "Stage3D%s" % expected[index], "nama node model memakai pola Stage3D<sumber>")
		check(model.get_parent() == node.stage, "model menempel langsung di Stage3DRoot")
	node.free()


func test_model_height_is_positive_and_normalised() -> void:
	var node = _build(true)
	for index in node.models.size():
		var model: Node3D = node.models[index]
		var height: float = node._model_height(model)
		check(height > 0.0, "%s punya tinggi > 0 (%.3f)" % [model.name, height])
		check(absf(height - Stage.TARGET_HEIGHT) < 0.02, "%s ternormalisasi ke %.1f unit (dapat %.3f)" % [
			model.name, Stage.TARGET_HEIGHT, height])
		# Kaki menapak y=0 supaya barisan tidak melayang di panel.
		var bottom: float = node._model_local_box(model).position.y * model.scale.y + model.position.y
		check(absf(bottom) < 0.02, "%s berdiri di lantai y=0 (dapat %.3f)" % [model.name, bottom])
	node.free()


func test_camera_fills_panel_without_clipping_the_row() -> void:
	var node = _build(true)
	var group: AABB = node._group
	check(group.size.y > 0.0, "batas gabungan model terukur")
	var distance: float = node.camera.position.z - group.get_center().z
	check(distance > 0.0, "kamera berada di depan panggung")
	var visible_height: float = 2.0 * distance * tan(deg_to_rad(node.camera.fov * 0.5))
	var fill: float = group.size.y / visible_height
	check(fill >= 0.80 and fill <= 0.88, "barisan robot mengisi 80-88%% tinggi panel (dapat %.3f)" % fill)
	var ratio: float = float(node.viewport.size.x) / float(node.viewport.size.y)
	var visible_width: float = visible_height * ratio
	check(group.size.x < visible_width * 0.99, "lebar barisan robot masih di dalam frame")
	check(node.camera.position.y > 0.0, "kamera setinggi badan model, bukan di lantai")
	node.free()


func test_reduced_motion_stops_the_sway_completely() -> void:
	var still = _build(true)
	var before: Array[float] = []
	for model in still.models:
		before.append(model.rotation_degrees.y)
	for step in 4:
		still._process(0.5)
		still._process(0.25)
	for index in still.models.size():
		eq(still.models[index].rotation_degrees.y, before[index], "reduced_motion: rotasi model %d tidak bergerak" % index)
	eq(still._spin, 0.0, "reduced_motion: jam putaran tidak berjalan")
	still.free()

	var moving = _build(false)
	var start: float = moving.models[1].rotation_degrees.y
	moving._process(0.9)
	check(not is_equal_approx(moving.models[1].rotation_degrees.y, start), "tanpa reduced_motion model berayun")
	var peak := 0.0
	for step in 240:
		moving._process(0.05)
		for model in moving.models:
			peak = maxf(peak, absf(model.rotation_degrees.y - Stage.MODEL_YAW))
	check(peak <= Stage.SWAY_DEGREES + 0.001, "ayunan tidak pernah melebihi %.0f derajat (dapat %.2f)" % [
		Stage.SWAY_DEGREES, peak])
	check(peak > Stage.SWAY_DEGREES * 0.9, "ayunan benar-benar terpakai sampai amplitudo penuh")
	moving.free()


func test_stage_script_holds_no_hardcoded_ui_copy() -> void:
	var source := FileAccess.get_file_as_string("res://scripts/menu_stage_3d.gd")
	check(source.length() > 0, "skrip panggung terbaca")
	for banned in ["LEGIUN", "MISI", "KOIN", "KARTU", "Pilih", "SPOTLIGHT", "KEMAJUAN"]:
		check(not source.contains(banned), "tidak ada teks UI hardcode '%s'" % banned)
	check(not source.contains(".text ="), "skrip tidak menulis teks ke node UI")
	check(not source.contains("Label.new"), "skrip tidak membuat Label")
	check(not source.contains("Button.new"), "skrip tidak membuat Button")
	check(Stage.FALLBACK_MODELS.size() == 3, "cadangan model tetap tiga entri")
	check(not source.contains("LEGIUN INTI"), "panggung tidak menyalin judul panel")
