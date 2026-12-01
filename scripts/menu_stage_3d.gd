extends SubViewportContainer
## Panggung 3D kecil untuk menu: tiga hero GLB berbaris, kamera diatur supaya
## tinggi robot mengisi ~85% panel. Semua model dari assets/models (CC0 Gobkit).
## Tidak dipakai saat headless supaya tes tetap deterministik — main.gd hanya
## menambahkan node ini bila ada layar sungguhan.

const ROSTER = preload("res://scripts/hero3d_roster.gd")
## Cadangan bila roster tidak memberi model: tiga robot uji yang paling stabil.
const FALLBACK_MODELS := ["TinToyRobot", "WeldArmBot", "TreadTrooperBot"]
## Ukuran panggung dikunci ke sisa ruang panel kanan (708x272): 660x214.
const STAGE_SIZE := Vector2i(660, 214)
const TARGET_HEIGHT := 2.1
const TARGET_FILL := 0.82
const WIDTH_FILL := 0.94
const CAMERA_FOV := 20.0
const MODEL_YAW := 8.0
const SWAY_DEGREES := 3.0
const SWAY_SPEED := 0.9
const MODEL_GAP := 0.10
## Kamera diturunkan sedikit dari titik tengah supaya margin atas/bawah sama;
## kaki model hasil skinning turun ~0,04 unit dari AABB bind-pose.
const AIM_DROP := 0.05

var reduced_motion := false
## Id kartu yang ingin ditampilkan (3 untuk pemula, 5 untuk normal). Kosong =
## pakai FALLBACK_MODELS.
var card_ids: Array = []
var stage: Node3D
var camera: Camera3D
var viewport: SubViewport
var models: Array[Node3D] = []
var _spin := 0.0
## Etalase skill: tiap SKILL_EVERY detik satu robot memamerkan skill 3D-nya.
const SKILL_EVERY := 3.2
var _skill_clock := 1.4
var _skill_index := 0
var _group := AABB()


func setup(reduce_motion: bool, ids: Array = []) -> void:
	reduced_motion = reduce_motion
	card_ids = ids


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(STAGE_SIZE)

	viewport = SubViewport.new()
	viewport.name = "Stage3DViewport"
	viewport.size = STAGE_SIZE
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	# MSAA dimatikan saat headless: viewport ber-MSAA membuat thread renderer
	# yang menahan proses saat node di-free di dalam tes.
	viewport.msaa_3d = Viewport.MSAA_DISABLED if DisplayServer.get_name() == "headless" else Viewport.MSAA_4X

	stage = Node3D.new()
	stage.name = "Stage3DRoot"
	viewport.add_child(stage)

	var world := WorldEnvironment.new()
	world.name = "Stage3DWorld"
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(1, 1, 1, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dceffd")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	stage.add_child(world)

	# Bayangan diri dimatikan: pada panel setinggi 214 px hasilnya terbaca
	# sebagai bercak kotor, sedangkan bentuk tetap jelas dari key + fill.
	var key := DirectionalLight3D.new()
	key.name = "Stage3DKey"
	key.rotation_degrees = Vector3(-42, -28, 0)
	key.light_energy = 1.35
	key.shadow_enabled = false
	stage.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.name = "Stage3DFill"
	fill.rotation_degrees = Vector3(-12, 152, 0)
	fill.light_energy = 0.55
	fill.shadow_enabled = false
	stage.add_child(fill)

	camera = Camera3D.new()
	camera.name = "Stage3DCamera"
	camera.fov = CAMERA_FOV
	camera.far = 200.0
	camera.current = true
	stage.add_child(camera)

	var group := _layout_models()
	_group = group
	_frame_camera(group)

	# Bayangan kontak digambar sebagai quad gradien, bukan bidang lantai: tidak
	# ada tepi atau kisi yang memotong panel dan viewport tetap transparan.
	for model in models:
		var shadow := _make_contact_shadow(_model_width(model))
		shadow.position = Vector3(model.position.x, 0.004, model.position.z)
		stage.add_child(shadow)

	add_child(viewport)
	if not resized.is_connected(_reframe):
		resized.connect(_reframe)


func _layout_models() -> AABB:
	var group := AABB()
	var first := true
	var widths: Array[float] = []
	var sources: Array = _mecha_ids() if ROSTER.USE_MECHA else _model_names()
	for source in sources:
		var model := _make_mecha(str(source)) if ROSTER.USE_MECHA else _load_model(str(source))
		if model == null:
			continue
		var height := _model_height(model)
		if height > 0.0001:
			model.scale = Vector3.ONE * (TARGET_HEIGHT / height)
		widths.append(_model_width(model))
		models.append(model)
	var total := 0.0
	for width in widths:
		total += width
	total += MODEL_GAP * maxf(0.0, float(widths.size() - 1))
	var cursor := -total * 0.5
	for index in models.size():
		var model := models[index]
		# Origin GLB ada di tengah badan, jadi selisih bawah AABB dipakai agar
		# kaki menapak tepat di y=0.
		var local := _model_local_box(model)
		model.position = Vector3(cursor + widths[index] * 0.5, -local.position.y * model.scale.y, 0)
		model.rotation_degrees.y = MODEL_YAW
		_play_idle(model)
		var placed: AABB = model.transform * local
		if first:
			group = placed
			first = false
		else:
			group = group.merge(placed)
		cursor += widths[index] + MODEL_GAP
	return group


func _mecha_ids() -> Array:
	return card_ids if not card_ids.is_empty() else ROSTER.MECHA_SHOWCASE


func _make_mecha(card_id: String) -> Node3D:
	var unit := ROSTER.build_hero(card_id)
	if unit == null:
		return null
	unit.name = "Stage3D_%s" % card_id
	unit.reduced_motion = reduced_motion
	stage.add_child(unit)
	return unit


func _model_names() -> Array:
	# Panggung mengikuti roster aktif: id kartu -> berkas GLB lewat
	# hero3d_roster.gd, supaya 3D di menu sama dengan deck yang dimainkan.
	var names: Array = []
	for card_id in card_ids:
		var path: String = ROSTER.model_for(str(card_id))
		if path.is_empty():
			continue
		names.append(path.get_file().get_basename())
	if names.is_empty():
		return FALLBACK_MODELS
	return names


func _load_model(model_name: String) -> Node3D:
	var path := "res://assets/models/%s.glb" % model_name
	if not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path)
	if packed == null:
		return null
	var model: Node3D = packed.instantiate()
	model.name = "Stage3D%s" % model_name
	stage.add_child(model)
	return model


func _play_idle(model: Node3D) -> void:
	if reduced_motion:
		return
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null and player.has_animation("Idle"):
		player.play("Idle")
		player.seek(0.5, true)
		player.speed_scale = 0.85


func _frame_camera(group: AABB) -> void:
	if group.size.y <= 0.0001:
		camera.position = Vector3(0, 1.05, 4.0)
		return
	var ratio := float(viewport.size.x) / float(maxi(viewport.size.y, 1))
	var visible_height := maxf(group.size.y / TARGET_FILL, group.size.x / (WIDTH_FILL * ratio))
	var distance := (visible_height * 0.5) / tan(deg_to_rad(CAMERA_FOV * 0.5))
	var center := group.get_center()
	# Kamera setinggi mata model, tanpa pitch: kaki tidak terpotong dan robot
	# pinggir tidak gepeng karena lensa panjang (fov 20).
	camera.fov = CAMERA_FOV
	camera.position = Vector3(center.x, group.position.y + group.size.y * 0.5 - AIM_DROP, group.position.z + group.size.z * 0.5 + distance)
	camera.rotation = Vector3.ZERO


func _reframe() -> void:
	# Panel kanan bisa melebar/menyempit saat jendela diubah; jarak kamera ikut
	# dihitung ulang supaya tiga robot tetap utuh di dalam frame.
	if camera == null or viewport == null or _group.size.y <= 0.0001:
		return
	_frame_camera(_group)


func _make_contact_shadow(width: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(maxf(width * 0.92, 0.5), clampf(width * 0.5, 0.3, 1.1))
	var node := MeshInstance3D.new()
	node.name = "Stage3DShadow"
	node.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _shadow_texture()
	mat.albedo_color = Color(0.12, 0.21, 0.29, 0.5)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	node.rotation_degrees = Vector3(-90, 0, 0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _shadow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 96
	texture.height = 96
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _process(delta: float) -> void:
	if reduced_motion or stage == null or models.is_empty():
		return
	_spin += delta * SWAY_SPEED
	for index in models.size():
		var model := models[index]
		if not is_instance_valid(model):
			continue
		# Putaran kecil per robot, bukan seluruh panggung: robot di tepi tidak
		# bergeser keluar frame selebar 660 px ini.
		model.rotation_degrees.y = MODEL_YAW + sin(_spin + index * 0.9) * SWAY_DEGREES
	_skill_clock += delta
	if _skill_clock >= SKILL_EVERY:
		_skill_clock = 0.0
		var showcase := models[_skill_index % models.size()]
		_skill_index += 1
		if is_instance_valid(showcase) and showcase.has_method("play_skill"):
			showcase.play_skill()


func _model_height(root: Node3D) -> float:
	# Jangan pakai global_transform: node ber-skin di GLB ini punya skala 0,01
	# di node antara, sedangkan bone-nya mengompensasi balik — jadi tinggi yang
	# benar-benar terender = AABB mesh dikali skala root saja.
	return _model_local_box(root).size.y * root.scale.y


func _model_width(root: Node3D) -> float:
	return _model_local_box(root).size.x * root.scale.x


func _model_local_box(root: Node3D) -> AABB:
	if root.has_method("get_local_aabb"):
		return root.get_local_aabb()
	# Batas gabungan mesh dalam satuan ruang root (AABB mesh sudah berada di
	# ruang itu); skala root diterapkan oleh pemanggil, sekali saja.
	var box := AABB()
	var first := true
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var local := mesh_node.get_aabb()
		if first:
			box = local
			first = false
		else:
			box = box.merge(local)
	return box
