extends Control
## Cut-in skill (gaya fighting game): saat skill keluar, close-up 3D caster
## meluncur masuk dari sisi timnya, memutar skill ukuran besar, lalu keluar.
## Unit di slot hanya ~50 px, terlalu kecil untuk membaca skill; cut-in memberi
## panggung ~1 detik. Tidak menahan replay: event berikutnya tetap jalan.
## Unit dibuat di configure() supaya bisa diuji tanpa pohon; viewport hanya
## dibangun di layar sungguhan.

const UnitScript = preload("res://scripts/hero3d_unit.gd")
const SLIDE_IN := 0.14
const SLIDE_OUT := 0.16
const HOLD_PAD := 0.12
const RENDER_SIZE := Vector2i(440, 250)
const SKEW := 34.0
const FOV := 24.0
const Z_LAYER := 1500

var unit: Node3D
var viewport: SubViewport
var camera: Camera3D
var view_box: SubViewportContainer
var team := "player"
var skill_name := ""
var time_scale := 1.0
var age := 0.0
var total := 1.0
var done := false
var accent := Color.WHITE


func configure(card: Dictionary, p_team: String, p_skill: String, speed := 1.0) -> void:
	name = "SkillCutIn"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Unit arena memakai z 5 + posisi y (sampai ratusan); cut-in harus di atas
	# semuanya, kalau tidak band gelap tertutup kartu unit.
	z_index = Z_LAYER
	team = p_team
	skill_name = p_skill
	time_scale = maxf(speed, 0.01)
	unit = UnitScript.for_card(card)
	unit.name = "CutInHero"
	unit.time_scale = time_scale
	unit.rotation_degrees.y = 28.0 if team == "player" else -28.0
	accent = unit.glow_color()
	var timing: Array = UnitScript.SKILL_TIMING.get(p_skill, [0.6, 0.3])
	total = SLIDE_IN + float(timing[0]) + UnitScript.HITSTOP + HOLD_PAD + SLIDE_OUT
	unit.play_skill(p_skill)


func _ready() -> void:
	if unit == null or DisplayServer.get_name() == "headless":
		return
	view_box = SubViewportContainer.new()
	view_box.name = "CutInView"
	view_box.stretch = true
	view_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.size = RENDER_SIZE
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	var stage := Node3D.new()
	viewport.add_child(stage)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dceffd")
	env.ambient_light_energy = 0.85
	world.environment = env
	stage.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -30 if team == "player" else 30, 0)
	key.light_energy = 1.4
	stage.add_child(key)
	# Lampu tepi warna elemen dari belakang: siluet caster menyala.
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-10, 160, 0)
	rim.light_color = accent
	rim.light_energy = 0.9
	stage.add_child(rim)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.current = true
	var h := float(unit.height())
	var visible_h := h * 1.25
	camera.position = Vector3(0, h * 0.5, (visible_h * 0.5) / tan(deg_to_rad(FOV * 0.5)))
	stage.add_child(camera)
	stage.add_child(unit)
	view_box.add_child(viewport)
	add_child(view_box)
	_place_view()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if done:
		return
	age += delta * time_scale
	_place_view()
	queue_redraw()
	if age >= total:
		done = true
		if is_inside_tree():
			queue_free()


## 0 = di luar layar, 1 = penuh. Masuk dengan sedikit lewat (overshoot).
func reveal() -> float:
	if age < SLIDE_IN:
		var x := age / SLIDE_IN
		var c := 1.70158
		return 1.0 + (c + 1.0) * pow(x - 1.0, 3) + c * pow(x - 1.0, 2)
	if age > total - SLIDE_OUT:
		return clampf((total - age) / SLIDE_OUT, 0.0, 1.0)
	return 1.0


func _slide_offset() -> float:
	var off := (1.0 - reveal()) * (size.x + SKEW)
	return -off if team == "player" else off


func _place_view() -> void:
	if view_box == null:
		return
	view_box.position = Vector2(_slide_offset(), 0)
	view_box.size = size


func _draw() -> void:
	if size.x < 10.0:
		return
	var a := clampf(reveal(), 0.0, 1.0)
	var off := _slide_offset()
	var w := size.x
	var h := size.y
	var dir := 1.0 if team == "player" else -1.0
	var band := PackedVector2Array([
		Vector2(off + (0.0 if dir > 0 else SKEW), 0), Vector2(off + w - (SKEW if dir > 0 else 0.0), 0),
		Vector2(off + w - (0.0 if dir > 0 else SKEW), h), Vector2(off + (SKEW if dir > 0 else 0.0), h),
	])
	draw_colored_polygon(band, Color(0.03, 0.07, 0.09, 0.84 * a))
	# Garis kecepatan: bergerak berlawanan arah luncur.
	var drift := fmod(age * 900.0, w)
	for i in 7:
		var y := h * (0.12 + 0.12 * float(i))
		var x0 := fmod(float(i) * 97.0 + drift * dir + w * 4.0, w)
		draw_line(Vector2(off + x0, y), Vector2(off + x0 + 60.0 * dir, y), Color(accent, 0.22 * a), 2.0)
	# Tepi warna elemen di sisi masuk.
	var edge_x := off + (w - SKEW * 0.5 if dir > 0 else SKEW * 0.5)
	draw_line(Vector2(edge_x + SKEW * 0.5 * dir, 0), Vector2(edge_x - SKEW * 0.5 * dir, h), Color(accent, 0.95 * a), 4.0)
	draw_line(Vector2(off, h - 2.0), Vector2(off + w, h - 2.0), Color(accent, 0.6 * a), 2.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and unit != null and is_instance_valid(unit) and unit.get_parent() == null:
		unit.free()
		unit = null
