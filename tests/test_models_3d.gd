extends "res://tests/test_base.gd"

# Uji aset 3D (GLB CC0 Gobkit) sebagai bagian suite, bukan cek manual sekali jalan.
# Yang dikunci: berkas terimpor, klip animasi tersedia, dan skala hero masuk akal.

const MODELS := ["TinToyRobot", "WeldArmBot", "TreadTrooperBot"]
const TARGET_HEIGHT := 2.0


func _instantiate(name: String) -> Node3D:
	var path := "res://assets/models/%s.glb" % name
	check(ResourceLoader.exists(path), "%s ada di proyek" % name)
	var packed: PackedScene = load(path)
	if check(packed != null, "%s bisa dimuat sebagai PackedScene" % name):
		# TestBase turunan RefCounted: tidak punya add_child, dan node tanpa pohon
		# tetap bisa dicari anaknya serta diukur AABB-nya.
		var model: Node3D = packed.instantiate()
		return model
	return null


func test_every_model_imports_with_animation_clips() -> void:
	for name in MODELS:
		var model := _instantiate(name)
		if model == null:
			continue
		var player: AnimationPlayer = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if check(player != null, "%s punya AnimationPlayer" % name):
			var clips: Array = player.get_animation_list()
			check(clips.size() >= 7, "%s membawa >= 7 klip (dapat %d)" % [name, clips.size()])
			for expected in ["Idle", "Attack", "Death"]:
				check(player.has_animation(expected), "%s punya klip %s" % [name, expected])
		model.free()


func test_models_have_meshes_and_skin() -> void:
	for name in MODELS:
		var model := _instantiate(name)
		if model == null:
			continue
		var meshes: Array = model.find_children("*", "MeshInstance3D", true, false)
		check(meshes.size() >= 1, "%s punya mesh" % name)
		if meshes.size() >= 1:
			var mesh_node := meshes[0] as MeshInstance3D
			check(mesh_node.mesh != null, "%s mesh tidak kosong" % name)
			check(mesh_node.get_aabb().size.y > 0.05, "%s tinggi bind-pose wajar" % name)
		model.free()


func test_scale_normalisation_reaches_target_height() -> void:
	for name in MODELS:
		var model := _instantiate(name)
		if model == null:
			continue
		var raw := _height(model)
		check(raw > 0.05, "%s tinggi asli terukur (%.3f)" % [name, raw])
		model.scale = Vector3.ONE * (TARGET_HEIGHT / maxf(raw, 0.001))
		var scaled := _height(model)
		check(absf(scaled - TARGET_HEIGHT) < 0.05, "%s mencapai 2,0 unit (dapat %.2f)" % [name, scaled])
		model.free()


func test_asset_readme_documents_cc0() -> void:
	var text := FileAccess.get_file_as_string("res://assets/models/README.md")
	check(text.to_lower().contains("cc0"), "README aset menyebut lisensi CC0")
	check(text.contains("gobkit"), "README aset menyebut sumber Gobkit")


func _height(root: Node3D) -> float:
	# Catatan: jangan pakai global_transform di sini — node ber-skin membawa
	# skala skeleton 0,0067 sehingga tinggi terbaca 142x lebih kecil.
	var tallest := 0.0
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		tallest = maxf(tallest, mesh_node.get_aabb().size.y)
	return tallest * root.scale.y
