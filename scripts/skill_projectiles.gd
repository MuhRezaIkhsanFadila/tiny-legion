extends SubViewportContainer
## Proyektil elemen 3D yang benar-benar terbang dari penyerang ke target di
## arena battle: api = bola api + jejak lidah api lalu meledak, es = serpihan,
## petir = sambaran zigzag, dst. Target baru terkena saat proyektil MENDARAT.
## Satu SubViewport transparan menutupi seluruh view; kamera ortografis dengan
## 1 unit = 100 px, jadi titik layar (unit_center) langsung jadi posisi dunia.
## Headless / reduced motion: tanpa render, callback mendarat dipanggil instan.

const UnitScript = preload("res://scripts/hero3d_unit.gd")
const PX := 100.0
const TRAVEL := 0.28
const STAGGER := 0.07
const Z_LAYER := 1400

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var time_scale := 1.0
var reduced_motion := false
var _effects: Array = []
var _last_size := Vector2.ZERO


func _init() -> void:
	name = "SkillProjectiles"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	# Di atas kartu unit (z sampai ratusan), di bawah cut-in skill (1500).
	z_index = Z_LAYER
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name() == "headless":
		return
	viewport = SubViewport.new()
	viewport.name = "ProjectileViewport"
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	stage = Node3D.new()
	viewport.add_child(stage)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.near = 0.1
	camera.far = 50.0
	camera.current = true
	stage.add_child(camera)
	add_child(viewport)


func can_render() -> bool:
	return viewport != null and is_inside_tree() and not reduced_motion


func active_count() -> int:
	return _effects.size()


## Tembakkan proyektil elemen. `shot`: {power, count, arc}. on_land dipanggil
## sekali saat proyektil pertama mendarat (atau langsung bila tanpa render).
func launch(from_px: Vector2, to_px: Vector2, element: String, shot: Dictionary, on_land: Callable) -> void:
	if not can_render():
		if on_land.is_valid():
			on_land.call()
		return
	_wake()
	var power := float(shot.get("power", 1.0))
	var count := maxi(1, int(shot.get("count", 1)))
	var arc := float(shot.get("arc", 0.9 if element == "tanah" else 0.0))
	var from := _world(from_px)
	var to := _world(to_px)
	for i in count:
		var land: Callable = on_land if i == 0 else Callable()
		var spread := Vector3(0, (float(i) - float(count - 1) * 0.5) * 0.12, 0)
		_spawn(element, from, to + spread, power, arc, land, -float(i) * STAGGER)


func _spawn(element: String, from: Vector3, to: Vector3, power: float, arc: float, on_land: Callable, start_t: float) -> void:
	if element == "petir" or element == "cahaya":
		var beam := build_instant(element, from, to, power)
		stage.add_child(beam)
		_effects.append({"kind": "instant", "node": beam, "t": start_t, "life": 0.2, "land_t": 0.07,
			"on_land": on_land, "landed": false, "to": to, "element": element, "power": power})
		return
	var node := build_projectile(element, power)
	node.position = from
	node.visible = start_t >= 0.0
	stage.add_child(node)
	var dur := TRAVEL * (1.25 if arc > 0.0 else 1.0)
	_effects.append({"kind": "shot", "node": node, "t": start_t, "dur": dur, "from": from, "to": to,
		"arc": arc, "on_land": on_land, "element": element, "power": power,
		"spin": float(node.get_meta("spin", 0.0)), "aim": bool(node.get_meta("aim", false))})


func _process(delta: float) -> void:
	if _effects.is_empty():
		return
	_fit_camera()
	var d := delta * time_scale
	var kept: Array = []
	for fx in _effects:
		fx.t = float(fx.t) + d
		var keep := true
		match str(fx.kind):
			"shot":
				keep = _step_shot(fx, d)
			"instant":
				keep = _step_instant(fx)
			_:
				keep = _step_fade(fx)
		if keep:
			kept.append(fx)
		elif is_instance_valid(fx.node):
			fx.node.queue_free()
	_effects = kept
	if _effects.is_empty():
		_sleep()


func _step_shot(fx: Dictionary, d: float) -> bool:
	var node: Node3D = fx.node
	if float(fx.t) < 0.0:
		return true
	node.visible = true
	var p := clampf(float(fx.t) / float(fx.dur), 0.0, 1.0)
	var from: Vector3 = fx.from
	var to: Vector3 = fx.to
	var pos := from.lerp(to, p) + Vector3(0, sin(p * PI) * float(fx.arc), 0)
	var prev := node.position
	node.position = pos
	if bool(fx.aim) and pos.distance_to(prev) > 0.0001:
		node.basis = Basis(Quaternion(Vector3.UP, (pos - prev).normalized()))
	if float(fx.spin) != 0.0:
		node.rotate_z(float(fx.spin) * d)
	if p >= 1.0:
		_impact(str(fx.element), to, float(fx.power))
		_release_trail(node)
		_land(fx)
		return false
	return true


func _step_instant(fx: Dictionary) -> bool:
	var node: Node3D = fx.node
	var t := float(fx.t)
	if t < 0.0:
		node.visible = false
		return true
	# Kedip: sambaran/sinar berkilat beberapa kali lalu menipis.
	node.visible = fmod(t, 0.05) < 0.035
	var thin := clampf(1.0 - t / float(fx.life), 0.15, 1.0)
	node.scale = Vector3(1, 1, 1) if str(fx.element) == "petir" else Vector3(thin, 1, 1)
	if not bool(fx.landed) and t >= float(fx.land_t):
		fx.landed = true
		_impact(str(fx.element), fx.to, float(fx.power))
		_land(fx)
	return t < float(fx.life)


func _step_fade(fx: Dictionary) -> bool:
	var t := float(fx.t)
	var life := float(fx.life)
	if fx.has("grow"):
		var node: Node3D = fx.node
		var q := clampf(t / life, 0.0, 1.0)
		node.scale = Vector3.ONE * lerpf(0.3, float(fx.grow), q)
		var mat := (node as MeshInstance3D).material_override as StandardMaterial3D
		mat.albedo_color.a = (1.0 - q) * 0.85
	return t < life


func _land(fx: Dictionary) -> void:
	var cb: Callable = fx.on_land
	if cb.is_valid():
		cb.call()


# -------------------------------------------------------------- bentuk elemen

## Proyektil terbang per elemen (Node3D di titik asal; arah +Y untuk yang `aim`).
func build_projectile(element: String, power := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Shot_%s" % element
	var colors: Array = UnitScript.ELEMENT_COLORS.get(element, UnitScript.ELEMENT_COLORS["netral"])
	var pw := power
	match element:
		"api":
			_sphere(root, 0.1 * pw, Color("fff1b8"))
			_sphere(root, 0.17 * pw, Color("ff8a2a"), 0.85)
			_sphere(root, 0.27 * pw, Color("e2552e"), 0.3)
			root.add_child(_trail([Color("ffe08a"), Color("ff8a2a"), Color("d8401c"), Color(0.42, 0.1, 0.04, 0.0)], 48, 0.34, 0.13 * pw, 0.9))
		"es":
			var shard := _mesh(root, _cone(0.1 * pw, 0.46 * pw, 4), Color("caf4ff"))
			shard.position = Vector3(0, -0.08 * pw, 0)
			_mesh(root, _cone(0.05 * pw, 0.3 * pw, 4), Color("ffffff"))
			root.add_child(_trail([Color("ffffff"), Color("caf4ff"), Color(0.5, 0.83, 0.91, 0.0)], 30, 0.3, 0.07 * pw, -0.4))
			root.set_meta("aim", true)
		"air":
			_sphere(root, 0.14 * pw, Color("2f7bd0"))
			_sphere(root, 0.2 * pw, Color("7fc4ff"), 0.45)
			_sphere(root, 0.05 * pw, Color("ffffff")).position = Vector3(-0.05, 0.05, 0.1) * pw
			root.add_child(_trail([Color("cfe9ff"), Color("7fc4ff"), Color(0.18, 0.48, 0.82, 0.0)], 30, 0.32, 0.07 * pw, -3.0))
		"udara":
			var ring := _mesh(root, _torus(0.13 * pw, 0.21 * pw), Color("3fb7c9"), 0.85)
			ring.rotation_degrees = Vector3(90, 0, 0)
			ring.scale = Vector3(1.0, 1.0, 0.55)
			var inner := _mesh(root, _torus(0.06 * pw, 0.1 * pw), Color("ffffff"), 0.9)
			inner.rotation_degrees = Vector3(90, 0, 0)
			root.add_child(_trail([Color("e9fbff"), Color("3fb7c9"), Color(0.25, 0.72, 0.79, 0.0)], 26, 0.25, 0.09 * pw, 0.0))
			root.set_meta("spin", 26.0)
		"tanah":
			_box(root, Vector3.ONE * 0.24 * pw, Color("9a6a3c"))
			var chip := _box(root, Vector3.ONE * 0.15 * pw, Color("6d4a28"))
			chip.position = Vector3(0.08, 0.07, 0.05) * pw
			chip.rotation_degrees = Vector3(30, 20, 45)
			root.add_child(_trail([Color("d9bf93"), Color("9a6a3c"), Color(0.6, 0.42, 0.24, 0.0)], 28, 0.4, 0.12 * pw, -0.5))
			root.set_meta("spin", 9.0)
		"logam":
			# Baja gelap + tepi terang: tetap terbaca di lantai arena yang terang.
			_box(root, Vector3(0.44, 0.09, 0.03) * pw, Color("4f6476"))
			_box(root, Vector3(0.09, 0.44, 0.03) * pw, Color("4f6476"))
			_box(root, Vector3(0.36, 0.04, 0.04) * pw, Color("dcebf5"))
			_box(root, Vector3(0.04, 0.36, 0.04) * pw, Color("dcebf5"))
			_sphere(root, 0.07 * pw, Color("ffb347"))
			root.add_child(_trail([Color("fff2bd"), Color("ffb347"), Color(1, 0.5, 0.1, 0.0)], 22, 0.22, 0.04 * pw, -2.0))
			root.set_meta("spin", 34.0)
		_:
			_sphere(root, 0.12 * pw, colors[2])
			_sphere(root, 0.2 * pw, colors[0], 0.4)
			root.add_child(_trail([colors[2], Color(colors[0], 0.0)], 26, 0.3, 0.08 * pw, 0.0))
	return root


## Petir = sambaran zigzag; cahaya = sinar lurus. Tidak terbang: langsung sampai.
func build_instant(element: String, from: Vector3, to: Vector3, power := 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Instant_%s" % element
	if element == "petir":
		var points: Array = [from]
		var normal := Vector3(-(to - from).y, (to - from).x, 0).normalized()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(str(from) + str(to))
		for i in range(1, 8):
			var q := float(i) / 8.0
			points.append(from.lerp(to, q) + normal * rng.randf_range(-0.2, 0.2) * power)
		points.append(to)
		for i in points.size() - 1:
			_segment(root, points[i], points[i + 1], 0.13 * power, Color("f2c33a"), 0.35)
			_segment(root, points[i], points[i + 1], 0.045 * power, Color("fffbe0"))
	else:
		_segment(root, from, to, 0.26 * power, Color("e9c46a"), 0.35)
		_segment(root, from, to, 0.1 * power, Color("fff8dc"))
	return root


func _impact(element: String, at: Vector3, power: float) -> void:
	var colors: Array = UnitScript.ELEMENT_COLORS.get(element, UnitScript.ELEMENT_COLORS["netral"])
	var ramp: Array
	var speed := 2.8
	var gravity := -3.0
	var amount := 30
	match element:
		"api":
			ramp = [Color("fff1b8"), Color("ff8a2a"), Color("d8401c"), Color(0.3, 0.06, 0.02, 0.0)]
			speed = 3.4
			gravity = 1.0
			amount = 46
		"es":
			ramp = [Color("ffffff"), Color("caf4ff"), Color(0.5, 0.83, 0.91, 0.0)]
			gravity = -6.0
		"petir":
			ramp = [Color("fffbe0"), Color("f2c33a"), Color(0.95, 0.76, 0.23, 0.0)]
			speed = 4.2
			gravity = -4.0
		"air":
			ramp = [Color("cfe9ff"), Color("2f7bd0"), Color(0.18, 0.48, 0.82, 0.0)]
			gravity = -7.0
		"tanah":
			ramp = [Color("d9bf93"), Color("9a6a3c"), Color(0.6, 0.42, 0.24, 0.0)]
			speed = 2.0
			gravity = -2.0
			amount = 34
		"logam":
			ramp = [Color("fffbe0"), Color("ffb347"), Color(1, 0.5, 0.1, 0.0)]
			speed = 4.0
			gravity = -5.0
		_:
			ramp = [Color.WHITE, colors[2], Color(colors[0], 0.0)]
	var burst := _burst(ramp, amount, speed * power, 0.1 * power, gravity)
	burst.position = at
	stage.add_child(burst)
	_effects.append({"kind": "fade", "node": burst, "t": 0.0, "life": 0.7})
	var flash := MeshInstance3D.new()
	flash.mesh = _sphere_mesh(0.5)
	flash.material_override = _mat(colors[2], 0.85)
	flash.position = at
	stage.add_child(flash)
	_effects.append({"kind": "fade", "node": flash, "t": 0.0, "life": 0.22, "grow": 0.9 * power})


func _release_trail(node: Node3D) -> void:
	# Jejak dilepas ke panggung supaya partikel yang tersisa memudar wajar.
	for child in node.get_children():
		if child is CPUParticles3D:
			var trail := child as CPUParticles3D
			var at := node.transform * trail.position
			node.remove_child(trail)
			trail.emitting = false
			trail.position = at
			stage.add_child(trail)
			_effects.append({"kind": "fade", "node": trail, "t": 0.0, "life": trail.lifetime + 0.05})


# --------------------------------------------------------------------- helper

func _world(px: Vector2) -> Vector3:
	return Vector3(px.x / PX, -px.y / PX, 0)


func _fit_camera() -> void:
	if camera == null or size == _last_size:
		return
	_last_size = size
	camera.size = maxf(size.y, 1.0) / PX
	camera.position = Vector3(size.x / (2.0 * PX), -size.y / (2.0 * PX), 10.0)


func _wake() -> void:
	visible = true
	_fit_camera()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _sleep() -> void:
	visible = false
	if viewport != null:
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _mat(color: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _mesh(parent: Node3D, mesh: Mesh, color: Color, alpha := 1.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color, alpha)
	parent.add_child(node)
	return node


func _sphere(parent: Node3D, radius: float, color: Color, alpha := 1.0) -> MeshInstance3D:
	return _mesh(parent, _sphere_mesh(radius), color, alpha)


func _box(parent: Node3D, size_v: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size_v
	return _mesh(parent, mesh, color)


func _segment(parent: Node3D, a: Vector3, b: Vector3, thick: float, color: Color, alpha := 1.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	var dir := b - a
	mesh.size = Vector3(thick, dir.length(), thick * 0.5)
	var node := _mesh(parent, mesh, color, alpha)
	node.position = (a + b) * 0.5
	if dir.length() > 0.0001:
		node.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
	return node


func _sphere_mesh(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return mesh


func _cone(radius: float, h: float, sides: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = h
	mesh.radial_segments = sides
	mesh.rings = 0
	return mesh


func _torus(inner: float, outer: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 20
	mesh.ring_segments = 6
	return mesh


func _ramp(colors: Array) -> Gradient:
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	var packed := PackedColorArray()
	for i in colors.size():
		offsets.append(float(i) / float(maxi(colors.size() - 1, 1)))
		packed.append(colors[i])
	g.offsets = offsets
	g.colors = packed
	return g


func _particle_mesh(size_v: float) -> SphereMesh:
	var mesh := _sphere_mesh(size_v * 0.5)
	mesh.radial_segments = 6
	mesh.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = m
	return mesh


func _shrink_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.1))
	return c


func _trail(colors: Array, amount: int, lifetime: float, size_v: float, gravity_y: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Trail"
	p.amount = amount
	p.lifetime = lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size_v * 0.6
	p.spread = 180.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.35
	p.gravity = Vector3(0, gravity_y, 0)
	p.scale_amount_curve = _shrink_curve()
	p.color_ramp = _ramp(colors)
	p.mesh = _particle_mesh(size_v)
	p.emitting = true
	return p


func _burst(colors: Array, amount: int, speed: float, size_v: float, gravity_y: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Burst"
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.55
	p.spread = 180.0
	p.direction = Vector3(0, 1, 0)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity_y, 0)
	p.scale_amount_curve = _shrink_curve()
	p.color_ramp = _ramp(colors)
	p.mesh = _particle_mesh(size_v)
	p.emitting = true
	return p
