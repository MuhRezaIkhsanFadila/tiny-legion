class_name Hero3DUnit
extends Node3D
## Hero mecha prosedural (PRD 4.7) — satu sumber kebenaran untuk 12 kartu.
##   arketipe = `type` kartu (power / speed / technique)
##   warna    = `element` kartu (8 elemen + netral)
##   ukuran   = `tier` kartu, plus satu aksesori khas per id kartu
## Bagian bergerak adalah pivot Node3D (Body, Hips, Torso, ArmL, ArmR, Head,
## Crest); animasi = transform pivot, tanpa skeleton. API: play_state(name).
## Model menghadap +Z, kaki di y = 0.

signal hit_frame
signal state_finished(state_name: String)

const STATES := ["idle", "attack", "hit", "death", "skill"]
## Animasi skill 3D per skill kartu: [durasi detik, waktu hit_frame].
const SKILL_TIMING := {
	"overclock": [0.6, 0.3], "bulwark": [0.7, 0.35], "marksman": [0.65, 0.45], "cleave": [0.5, 0.25],
	"fortress": [0.8, 0.4], "barrage": [0.7, 0.3], "unbreakable": [0.8, 0.4], "demolition": [0.8, 0.55],
}
const DURATIONS := {"idle": 1.6, "attack": 0.45, "hit": 0.3, "death": 0.6}
const HIT_FRAME_AT := 0.25
## Tinggi model tier 2 dari kaki sampai puncak crest.
const BASE_HEIGHT := 2.42
const PIVOTS := ["Body", "Hips", "Torso", "ArmL", "ArmR", "Head", "Crest"]

## [badan, badan gelap, glow] — tabel PRD 4.7-G.
const ELEMENT_COLORS := {
	"netral": [Color("ccd3d9"), Color("707d8b"), Color("5fe0a0")],
	"api": [Color("e2552e"), Color("a83a1d"), Color("ff9a4c")],
	"air": [Color("2f7bd0"), Color("1f568f"), Color("7fc4ff")],
	"es": [Color("7fd4e8"), Color("4f9cad"), Color("caf4ff")],
	"petir": [Color("f2c33a"), Color("b28e1f"), Color("fff08a")],
	"udara": [Color("cfe3f2"), Color("9db3c4"), Color("ffffff")],
	"tanah": [Color("9a6a3c"), Color("6d4a28"), Color("e0a862")],
	"cahaya": [Color("e9c46a"), Color("b2914a"), Color("fff2bd")],
	"logam": [Color("9bb4c4"), Color("6f8898"), Color("dcebf5")],
}

const ARCHETYPES := {
	"power": {"tw": 1.18, "limb": 1.3, "paul": 1.35, "px": 0.86, "arm_x": 0.74, "leg_x": 0.34, "leg_w": 1.2,
		"weapon": "cannon", "head": "mono", "heavy": true, "plates": true, "shield": "tower"},
	"speed": {"tw": 0.82, "limb": 0.78, "paul": 0.8, "px": 0.58, "arm_x": 0.5, "leg_x": 0.24, "leg_w": 0.82,
		"weapon": "blade", "head": "slim", "wings": true, "shield": "buckler"},
	"technique": {"tw": 1.0, "limb": 1.0, "paul": 0.98, "px": 0.72, "arm_x": 0.62, "leg_x": 0.3, "leg_w": 1.0,
		"weapon": "rifle", "head": "sensor", "pods": true, "array": true, "shield": "sensor"},
}
const TIER_SCALE := {1: 0.92, 2: 1.0, 3: 1.1}
## Aksesori khas: membedakan 4 hero dalam satu arketipe.
const SIGNATURE := {
	"drone": "twin_guns", "racer": "spoiler", "wasp": "stinger", "blade": "long_blade",
	"bot": "jaw", "hammer": "hammer", "guard": "tall_shield", "titan": "crown",
	"sniper": "long_rifle", "artillery": "missile_pod", "turret": "twin_barrel", "bomber": "bomb_rack",
}

var card_id := ""
var archetype := "power"
var element := "netral"
var tier := 2
var signature := ""
## Skill kartu sendiri; play_skill() tanpa argumen memakainya.
var skill := ""
var active_skill := ""
## Senjata kanan hasil build; menentukan pola serang (sapu vs tembak).
var weapon := ""
const MELEE := ["blade", "hammer"]
const MUZZLE_LOCAL := Vector3(0.02, -0.86, 0.72)
## true = lewati animasi, hasil langsung (PRD 4.7-F). Headless otomatis instan.
var reduced_motion := false
## Tes memaksa jalur animasi penuh walau headless, lalu memanggil advance().
var force_animate := false
## Jangkauan efek yang terbang (sinar, peluru, bom). Potret battle memakai
## nilai kecil supaya efek tetap di dalam bingkai slot.
var fx_reach := 1.0
## Pengali waktu animasi: ikut kecepatan replay (1x/2x/4x) dan cut-in.
var time_scale := 1.0
## Hit-stop: penyerang membeku sesaat tepat saat pukulan mendarat.
const HITSTOP := 0.07
var _hitstop := 0.0
var _hit_color := Color(0, 0, 0, 0)
var _hit_override := Color(0, 0, 0, 0)
var triangle_count := 0

var state := "idle"
var body: Node3D
var hips: Node3D
var torso: Node3D
var arm_l: Node3D
var arm_r: Node3D
var head: Node3D
var crest: Node3D

var _t := 0.0
var _clock := 0.0
var _phase := 0.0
var _dead := false
var _hit_emitted := false
var _flash := 0.0
var _fade := 1.0
var _mats: Array[StandardMaterial3D] = []
var _shell: Array[StandardMaterial3D] = []
var _m := {}
## Efek skill aktif (mesh transparen sementara), dibersihkan tiap skill selesai.
var _fx := {}


static func for_card(card: Dictionary) -> Hero3DUnit:
	var unit := Hero3DUnit.new()
	unit.configure(card)
	return unit


func configure(card: Dictionary) -> void:
	card_id = str(card.get("id", ""))
	archetype = str(card.get("type", "power"))
	if not ARCHETYPES.has(archetype):
		archetype = "power"
	element = str(card.get("element", "netral"))
	if not ELEMENT_COLORS.has(element):
		element = "netral"
	tier = clampi(int(card.get("tier", 2)), 1, 3)
	signature = str(SIGNATURE.get(card_id, ""))
	skill = str(card.get("skill", ""))
	_phase = float(abs(hash(card_id)) % 628) / 100.0
	build()


func is_instant() -> bool:
	if force_animate:
		return false
	return reduced_motion or DisplayServer.get_name() == "headless"


func height() -> float:
	return BASE_HEIGHT * float(TIER_SCALE[tier])


func pivot(pivot_name: String) -> Node3D:
	return find_child(pivot_name, true, false) as Node3D


# ------------------------------------------------------------------ animation

func play_state(state_name: String) -> void:
	if not STATES.has(state_name):
		push_warning("Hero3DUnit: state tidak dikenal '%s'" % state_name)
		return
	if state_name == "skill":
		play_skill()
		return
	_clear_fx()
	active_skill = ""
	_hitstop = 0.0
	if body != null:
		_set_flash(0.0)
	if state_name == "hit":
		_hit_color = _hit_override if _hit_override.a > 0.0 else glow_color()
		_hit_override = Color(0, 0, 0, 0)
	state = state_name
	_t = 0.0
	_hit_emitted = false
	if state_name == "death":
		_dead = true
	elif _dead:
		_dead = false
		_set_fade(1.0)
	if not is_instant():
		return
	# Jalur instan: hasil akhir langsung, sinyal tetap terkirim berurutan.
	_reset_pose()
	match state_name:
		"attack":
			_hit_emitted = true
			hit_frame.emit()
			state = "idle"
			state_finished.emit("attack")
		"hit":
			state = "idle"
			state_finished.emit("hit")
		"death":
			_apply_death(1.0)
			state_finished.emit("death")


func is_dead() -> bool:
	return _dead


## Mainkan animasi skill (default: skill kartu sendiri). Skill tak dikenal jatuh
## ke serangan biasa; robot yang sudah rebah tidak cast.
func play_skill(skill_name := "") -> void:
	var chosen: String = skill_name if skill_name != "" else skill
	if not SKILL_TIMING.has(chosen):
		play_state("attack")
		return
	if _dead:
		return
	_clear_fx()
	active_skill = chosen
	state = "skill"
	_t = 0.0
	_hit_emitted = false
	if not is_instant():
		return
	_reset_pose()
	_hit_emitted = true
	hit_frame.emit()
	state = "idle"
	active_skill = ""
	state_finished.emit("skill")


func hit_already_emitted() -> bool:
	return _hit_emitted


## Terkena pukulan dengan kilat warna elemen PENYERANG (PRD 4.7-D).
func play_hit(attacker_color := Color(0, 0, 0, 0)) -> void:
	_hit_override = attacker_color
	play_state("hit")


func glow_color() -> Color:
	return ELEMENT_COLORS[element][2]


func _emit_hit() -> void:
	_hit_emitted = true
	if not is_instant():
		_hitstop = HITSTOP
	hit_frame.emit()


func is_ranged() -> bool:
	return not MELEE.has(weapon)


## Ujung senjata kanan dalam ruang unit (ikut bob, sentakan, dan skala tier).
func _muzzle() -> Vector3:
	return body.transform * (arm_r.transform * MUZZLE_LOCAL)


func _aim_dir() -> Vector3:
	return (body.basis * arm_r.basis * Vector3(0, 0, 1)).normalized()


func _process(delta: float) -> void:
	if is_instant():
		return
	advance(delta)


func advance(delta: float) -> void:
	if body == null:
		return
	delta *= time_scale
	if _hitstop > 0.0:
		# Beku: pose dibiarkan apa adanya supaya benturan terasa berat.
		_hitstop -= delta
		return
	_clock += delta
	_t += delta
	_reset_pose()
	if not _dead:
		body.position.y = 0.03 * sin(_clock * 2.2 + _phase)
		head.rotation.x = 0.025 * sin(_clock * 1.8 + _phase)
		head.rotation.y = 0.05 * sin(_clock * 0.9 + _phase)
		crest.rotation.z = 0.05 * sin(_clock * 2.6 + _phase)
		arm_r.rotation.x = 0.05 * sin(_clock * 2.0 + _phase)
		arm_l.rotation.x = -0.04 * sin(_clock * 2.0 + _phase)
	match state:
		"attack":
			var p := clampf(_t / float(DURATIONS.attack), 0.0, 1.0)
			if is_ranged():
				# Senjata tembak: bidik sedikit, tembak, badan tersentak mundur.
				if _fx.is_empty():
					_fx_add("flash", _sphere_mesh(0.14), _muzzle())
				arm_r.rotation.x = -0.3 * sin(p * PI)
				var kick := clampf(1.0 - absf(_t - HIT_FRAME_AT) / 0.12, 0.0, 1.0)
				body.position.z = -0.09 * kick
				_fx.flash.position = _muzzle()
				_fx.flash.scale = Vector3.ONE * (0.6 + kick)
				_fx_alpha("flash", 0.95 * kick)
			else:
				# Ancang-ancang (tarik ke belakang) -> pukul cepat -> pulih pelan.
				if p < 0.3:
					var q := p / 0.3
					arm_r.rotation.x = 0.45 * q
					body.rotation.y = 0.12 * q
					body.position.z = -0.05 * q
				elif p < 0.56:
					var q := _ease_out((p - 0.3) / 0.26)
					arm_r.rotation.x = 0.45 - 1.9 * q
					body.rotation.y = 0.12 - 0.3 * q
					body.position.z = -0.05 + 0.25 * q
				else:
					var r := _ease_in_out((p - 0.56) / 0.44)
					arm_r.rotation.x = -1.45 * (1.0 - r)
					body.rotation.y = -0.18 * (1.0 - r)
					body.position.z = 0.2 * (1.0 - r)
			if not _hit_emitted and _t >= HIT_FRAME_AT:
				_emit_hit()
			if p >= 1.0:
				_finish("attack")
		"hit":
			var p := clampf(_t / float(DURATIONS.hit), 0.0, 1.0)
			if _fx.is_empty():
				_spawn_sparks(_hit_color)
			# Benturan: penyok sesaat lalu memantul, terdorong mundur, kilat.
			var k := (1.0 - p) * (1.0 - p)
			var ts := float(TIER_SCALE[tier])
			body.scale = Vector3(ts * (1.0 + 0.12 * k), ts * (1.0 - 0.15 * k), ts * (1.0 + 0.12 * k))
			body.position.z = -sin(p * PI) * 0.22
			body.rotation.x = sin(p * PI) * 0.12
			_set_flash(k * 1.2, _hit_color)
			if p >= 1.0:
				_set_flash(0.0)
				_finish("hit")
		"skill":
			_animate_skill()
		"death":
			var p := clampf(_t / float(DURATIONS.death), 0.0, 1.0)
			_apply_death(p)
			if p >= 1.0 and _t - delta < float(DURATIONS.death):
				state_finished.emit("death")


func _finish(state_name: String) -> void:
	_clear_fx()
	state = "idle"
	_t = 0.0
	state_finished.emit(state_name)


func _reset_pose() -> void:
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	body.scale = Vector3.ONE * float(TIER_SCALE[tier])
	for node in [arm_r, arm_l, head, crest]:
		(node as Node3D).rotation = Vector3.ZERO


func _apply_death(p: float) -> void:
	body.rotation.z = p * 1.5
	body.rotation.x = p * 0.3
	body.position.y = -p * 0.12
	_set_fade(1.0 - p * 0.82)


func _set_flash(value: float, color := Color(0, 0, 0, 0)) -> void:
	if is_equal_approx(value, _flash):
		return
	_flash = value
	var glow: Color = color if color.a > 0.0 else ELEMENT_COLORS[element][2]
	for mat in _shell:
		mat.emission_enabled = value > 0.001
		mat.emission = glow
		mat.emission_energy_multiplier = value


func _set_fade(alpha: float) -> void:
	if is_equal_approx(alpha, _fade):
		return
	_fade = alpha
	var faded := alpha < 0.999
	for mat in _mats:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if faded else BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.albedo_color.a = alpha


# ---------------------------------------------------------------- skill 3D

func _animate_skill() -> void:
	var timing: Array = SKILL_TIMING[active_skill]
	var dur: float = timing[0]
	var hit_at: float = timing[1]
	var p := clampf(_t / dur, 0.0, 1.0)
	var s := sin(p * PI)
	var ts := float(TIER_SCALE[tier])
	var ax := float(ARCHETYPES[archetype].arm_x) * ts
	var muzzle := Vector3(ax, 1.45 * ts, 1.05 * ts)
	match active_skill:
		"overclock":
			# Putar penuh + lompat kecil + armor menyala: buff kecepatan.
			if _fx.is_empty():
				_fx_add("ring", _torus(0.7, 0.82), Vector3(0, 1.1 * ts, 0))
			body.rotation.y = p * TAU
			body.position.y = 0.25 * s
			_set_flash(s * 0.7)
			_fx.ring.scale = Vector3.ONE * (1.0 + p * 1.2)
			_fx_alpha("ring", (1.0 - p) * 0.8)
		"bulwark":
			# Jongkok, perisai diangkat, kubah elemen menutup badan.
			if _fx.is_empty():
				_fx_add("dome", _sphere_mesh(1.35), Vector3(0, 1.2 * ts, 0.1))
				_fx_add("rim", _torus(1.3, 1.4), Vector3(0, 1.2 * ts, 0.1))
			body.position.y = -0.1 * s
			arm_l.rotation.x = -1.2 * s
			var grow := 0.6 + 0.4 * minf(p * 2.0, 1.0)
			_fx.dome.scale = Vector3.ONE * grow
			_fx.rim.scale = Vector3.ONE * grow
			_fx_alpha("dome", 0.5 * s)
			_fx_alpha("rim", 0.9 * s)
		"marksman":
			# Bidik, isi tenaga di moncong, lalu tembakan sinar lurus.
			var aim := minf(p / 0.3, 1.0)
			arm_r.rotation.x = -0.3 * aim
			head.rotation.x = -0.08 * aim
			muzzle = _muzzle()
			var dir := _aim_dir()
			if _fx.is_empty():
				_fx_add("charge", _sphere_mesh(0.12), muzzle)
				_fx_add("beam", _box_mesh(Vector3(0.08, 0.08, 3.0 * fx_reach)), muzzle)
			_fx.charge.position = muzzle
			_fx.beam.transform = Transform3D(Basis.looking_at(dir, Vector3.UP), muzzle + dir * (1.5 * fx_reach))
			var fire := hit_at / dur
			if p < fire:
				_fx.charge.scale = Vector3.ONE * (0.3 + 1.7 * p / fire)
				_fx_alpha("charge", 0.9)
				_fx_alpha("beam", 0.0)
			else:
				var q := (p - fire) / maxf(1.0 - fire, 0.001)
				_fx_alpha("charge", 0.0)
				_fx_alpha("beam", (1.0 - q) * 0.9)
				body.position.z = -0.12 * (1.0 - q)
		"cleave":
			# Ancang-ancang memutar, lalu sapuan lebar dengan busur cahaya.
			if _fx.is_empty():
				var arc := _fx_add("arc", _torus(1.05, 1.25), Vector3(0, 1.0 * ts, 0.35 * ts))
				arc.scale = Vector3(1, 0.15, 1)
			if p < 0.4:
				var q := p / 0.4
				body.rotation.y = 0.6 * q
				arm_r.rotation.x = -1.1 * q
				arm_r.rotation.z = 0.9 * q
				_fx_alpha("arc", 0.0)
			else:
				var q := minf((p - 0.4) / 0.6 * 1.6, 1.0)
				body.rotation.y = 0.6 - 1.4 * q
				arm_r.rotation.x = -1.1
				arm_r.rotation.z = 0.9 - 2.0 * q
				_fx.arc.rotation.y = -1.5 * q
				_fx_alpha("arc", 0.85 * (1.0 - (p - 0.4) / 0.6))
		"fortress":
			# Kuda-kuda, dua lengan terbuka, dinding cahaya di depan.
			if _fx.is_empty():
				_fx_add("wall", _box_mesh(Vector3(2.0, 1.5, 0.08)), Vector3(0, 1.05 * ts, 0.95 * ts))
				_fx_add("ring", _torus(0.9, 1.0), Vector3(0, 0.95 * ts, 0))
			body.position.y = -0.14 * s
			arm_l.rotation.z = -1.0 * s
			arm_r.rotation.z = 1.0 * s
			_fx.wall.scale = Vector3(0.4 + 0.6 * minf(p * 2.0, 1.0), 1, 1)
			_fx_alpha("wall", 0.4 * s)
			_fx.ring.scale = Vector3.ONE * (1.0 + p * 1.4)
			_fx_alpha("ring", (1.0 - p) * 0.7)
		"barrage":
			# Tiga tembakan beruntun, tiap tembakan menyentak badan.
			arm_r.rotation.x = -0.3 * minf(p / 0.15, 1.0)
			body.position.z = -0.06 * absf(sin(p * 3.0 * PI))
			muzzle = _muzzle()
			var dir := _aim_dir()
			if _fx.is_empty():
				for i in 3:
					_fx_add("shot%d" % i, _sphere_mesh(0.09), muzzle)
			for i in 3:
				var q := (p - (0.2 + float(i) * 0.18)) / 0.3
				var shot: Node3D = _fx["shot%d" % i]
				if q >= 0.0 and q <= 1.0:
					shot.position = muzzle + dir * (q * 3.0 * fx_reach)
					_fx_alpha("shot%d" % i, 0.95 * (1.0 - q * 0.5))
				else:
					_fx_alpha("shot%d" % i, 0.0)
		"unbreakable":
			# Pose kuat: lengan ke atas, badan membesar, kubah + gelombang.
			if _fx.is_empty():
				_fx_add("dome", _sphere_mesh(1.25), Vector3(0, 1.2 * ts, 0))
				_fx_add("ring", _torus(0.9, 1.02), Vector3(0, 0.9 * ts, 0))
			arm_l.rotation.z = -2.4 * s
			arm_r.rotation.z = 2.4 * s
			body.scale = Vector3.ONE * ts * (1.0 + 0.12 * s)
			_set_flash(s * 0.9)
			_fx.dome.scale = Vector3.ONE * (0.8 + 0.4 * p)
			_fx_alpha("dome", 0.42 * s)
			_fx.ring.scale = Vector3.ONE * (1.0 + 1.5 * p)
			_fx_alpha("ring", (1.0 - p) * 0.6)
		"demolition":
			# Ayun ke belakang, lempar bom melengkung, ledakan saat hit_frame.
			var land := Vector3(0, lerpf(1.0, 0.6, fx_reach) * ts, 2.4 * ts * fx_reach)
			if _fx.is_empty():
				_fx_add("bomb", _sphere_mesh(0.16), Vector3(ax, 2.3 * ts, 0.2))
				_fx_add("blast", _sphere_mesh(0.5), land)
			if p < 0.3:
				arm_r.rotation.x = 0.7 * (p / 0.3)
			elif p < 0.45:
				arm_r.rotation.x = 0.7 - 3.3 * ((p - 0.3) / 0.15)
			else:
				arm_r.rotation.x = -2.6 * (1.0 - (p - 0.45) / 0.55)
			var tb := (p - 0.38) / 0.3
			if tb >= 0.0 and tb <= 1.0:
				var start := Vector3(ax, 2.3 * ts, 0.2)
				_fx.bomb.position = start.lerp(land, tb) + Vector3(0, sin(tb * PI) * 1.0, 0)
				_fx_alpha("bomb", 1.0)
			else:
				_fx_alpha("bomb", 0.0)
			var qb := (p - 0.68) / 0.32
			if qb >= 0.0:
				_fx.blast.scale = Vector3.ONE * (0.3 + 2.2 * qb)
				_fx_alpha("blast", (1.0 - qb) * 0.8)
			else:
				_fx_alpha("blast", 0.0)
	if not _hit_emitted and _t >= hit_at:
		_emit_hit()
	if p >= 1.0:
		_clear_fx()
		_set_flash(0.0)
		active_skill = ""
		_finish("skill")


func _fx_add(key: String, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_BACK if mesh is SphereMesh else BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(ELEMENT_COLORS[element][2], 0.0)
	var node := MeshInstance3D.new()
	node.name = "SkillFx_%s" % key
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_fx[key] = node
	return node


func _fx_alpha(key: String, alpha: float) -> void:
	if not _fx.has(key):
		return
	var mat := (_fx[key] as MeshInstance3D).material_override as StandardMaterial3D
	mat.albedo_color.a = clampf(alpha, 0.0, 1.0)


func _clear_fx() -> void:
	for node in _fx.values():
		if is_instance_valid(node):
			remove_child(node)
			node.free()
	_fx.clear()


func _ease_out(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)


func _ease_in_out(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


## Percikan sekali-semprot di dada, warna penyerang. CPUParticles3D: aman di
## renderer gl_compatibility dan tanpa GPU (headless).
func _spawn_sparks(color: Color) -> void:
	var sparks := CPUParticles3D.new()
	sparks.name = "SkillFx_sparks"
	sparks.one_shot = true
	sparks.amount = 14
	sparks.lifetime = 0.35
	sparks.explosiveness = 1.0
	sparks.direction = Vector3(0, 0.4, 1)
	sparks.spread = 70.0
	sparks.initial_velocity_min = 2.4
	sparks.initial_velocity_max = 4.2
	sparks.gravity = Vector3(0, -7, 0)
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.05, 0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color if color.a > 0.0 else glow_color()
	mesh.material = mat
	sparks.mesh = mesh
	sparks.position = Vector3(0, 1.3 * float(TIER_SCALE[tier]), 0.3)
	sparks.emitting = true
	add_child(sparks)
	_fx["sparks"] = sparks


func skill_fx_count() -> int:
	return _fx.size()


func _torus(inner: float, outer: float) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 24
	mesh.ring_segments = 6
	return mesh


func _sphere_mesh(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 7
	return mesh


func _box_mesh(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


# --------------------------------------------------------------------- warna

func set_element(value: String) -> void:
	if not ELEMENT_COLORS.has(value):
		return
	element = value
	if _m.is_empty():
		return
	var colors: Array = ELEMENT_COLORS[value]
	(_m.body as StandardMaterial3D).albedo_color = Color(colors[0], _fade)
	(_m.body_dark as StandardMaterial3D).albedo_color = Color(colors[1], _fade)
	var glow := _m.glow as StandardMaterial3D
	glow.albedo_color = Color(colors[2], _fade)
	glow.emission = colors[2]


func body_color() -> Color:
	return (_m.body as StandardMaterial3D).albedo_color


# --------------------------------------------------------------------- build

func build() -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	_mats.clear()
	_shell.clear()
	_m.clear()
	_fx.clear()
	active_skill = ""
	triangle_count = 0
	_dead = false
	_fade = 1.0
	_flash = 0.0
	state = "idle"

	var colors: Array = ELEMENT_COLORS[element]
	_m.body = _mat(colors[0], 0.42, 0.45)
	_m.body_dark = _mat(colors[1], 0.5, 0.45)
	_shell.append(_m.body)
	_shell.append(_m.body_dark)
	_m.chrome = _mat(Color("c4ccd2"), 0.3, 0.8)
	_m.chrome_dark = _mat(Color("8793a0"), 0.4, 0.7)
	_m.dark = _mat(Color("222a33"), 0.55, 0.5)
	_m.red = _mat(Color("c0392b"), 0.45, 0.35)
	_m.yellow = _mat(Color("e8b53a"), 0.4, 0.5)
	var glow := _mat(colors[2], 0.3, 0.0)
	glow.emission_enabled = true
	glow.emission = colors[2]
	glow.emission_energy_multiplier = 1.4
	_m.glow = glow

	var cfg: Dictionary = ARCHETYPES[archetype]
	body = _group(self, "Body", Vector3.ZERO)
	body.scale = Vector3.ONE * float(TIER_SCALE[tier])
	hips = _group(body, "Hips", Vector3.ZERO)
	torso = _group(body, "Torso", Vector3.ZERO)
	arm_l = _group(body, "ArmL", Vector3(-float(cfg.arm_x), 1.45, 0))
	arm_r = _group(body, "ArmR", Vector3(float(cfg.arm_x), 1.45, 0))
	head = _group(body, "Head", Vector3(0, 1.82, 0))
	crest = _group(head, "Crest", Vector3(0, 0.42, 0.14))
	_build_legs(cfg)
	_build_torso(cfg)
	_build_arm_left(cfg)
	_build_arm_right(cfg)
	_build_head(cfg)
	_build_signature(cfg)


func _build_legs(cfg: Dictionary) -> void:
	var lx: float = cfg.leg_x
	var lw: float = cfg.leg_w
	for side in [-1.0, 1.0]:
		var x: float = lx * side
		_box(hips, Vector3(x, 0.72, 0), Vector3(0.34 * lw, 0.46, 0.4 * lw), _m.body)
		_box(hips, Vector3(x, 0.5, 0.1), Vector3(0.3 * lw, 0.18, 0.3 * lw), _m.chrome)
		_box(hips, Vector3(x, 0.28, 0), Vector3(0.34 * lw, 0.44, 0.4 * lw), _m.body_dark)
		_box(hips, Vector3(x, 0.07, 0.08), Vector3(0.38 * lw, 0.14, 0.56), _m.dark)
		_box(hips, Vector3(x, 0.05, 0.36), Vector3(0.3 * lw, 0.1, 0.16), _m.chrome)
		if cfg.get("wings", false):
			_cone(hips, Vector3(x, 0.3, -0.22), 0.09, 0.3, _m.chrome_dark, Vector3(-28, 0, 0))
			_ball(hips, Vector3(x, 0.18, -0.32), 0.045, _m.glow)
	var tw: float = cfg.tw
	_box(hips, Vector3(0, 1.0, 0), Vector3(0.72 * tw, 0.26, 0.5), _m.dark)
	_box(hips, Vector3(0, 1.0, 0.26), Vector3(0.14, 0.16, 0.06), _m.glow)
	_box(hips, Vector3(0, 0.86, 0.22), Vector3(0.5 * tw, 0.28, 0.1), _m.body, Vector3(18, 0, 0))
	_box(hips, Vector3(-0.42 * tw, 0.9, 0), Vector3(0.14, 0.32, 0.42), _m.body_dark)
	_box(hips, Vector3(0.42 * tw, 0.9, 0), Vector3(0.14, 0.32, 0.42), _m.body_dark)


func _build_torso(cfg: Dictionary) -> void:
	var tw: float = cfg.tw
	var paul: float = cfg.paul
	var px: float = cfg.px
	_box(torso, Vector3(0, 1.36, 0), Vector3(1.0 * tw, 0.6, 0.56), _m.body)
	_box(torso, Vector3(0, 1.68, 0), Vector3(0.52 * tw, 0.12, 0.42), _m.chrome)
	_box(torso, Vector3(-0.26 * tw, 1.46, 0.26), Vector3(0.3, 0.3, 0.12), _m.yellow, Vector3(10, 0, 0))
	_box(torso, Vector3(0.26 * tw, 1.46, 0.26), Vector3(0.3, 0.3, 0.12), _m.yellow, Vector3(10, 0, 0))
	_box(torso, Vector3(0, 1.28, 0.3), Vector3(0.28, 0.26, 0.06), _m.chrome)
	_box(torso, Vector3(0, 1.28, 0.33), Vector3(0.2, 0.05, 0.03), _m.glow)
	if cfg.get("plates", false):
		_box(torso, Vector3(-0.44 * tw, 1.4, 0.18), Vector3(0.28, 0.46, 0.18), _m.body_dark, Vector3(0, 14, 0))
		_box(torso, Vector3(0.44 * tw, 1.4, 0.18), Vector3(0.28, 0.46, 0.18), _m.body_dark, Vector3(0, -14, 0))
	for side in [-1.0, 1.0]:
		var x: float = px * side
		_box(torso, Vector3(x, 1.56, 0), Vector3(0.42 * paul, 0.4 * paul, 0.52 * paul), _m.body)
		_box(torso, Vector3(x, 1.56, 0.26 * paul), Vector3(0.3 * paul, 0.2, 0.04), _m.dark)
		_box(torso, Vector3(x, 1.56 + 0.22 * paul, 0), Vector3(0.3 * paul, 0.1, 0.4 * paul), _m.chrome)
		if cfg.get("plates", false):
			_box(torso, Vector3(x, 1.56, -0.22 * paul), Vector3(0.3, 0.34, 0.16), _m.body_dark)
		if cfg.get("pods", false):
			_ball(torso, Vector3(x, 1.74, 0.22), 0.055, _m.glow)
	# Ransel + thruster
	_box(torso, Vector3(0, 1.4, -0.34), Vector3(0.5 * tw, 0.62, 0.16), _m.dark)
	for side in [-1.0, 1.0]:
		_cone(torso, Vector3(0.16 * side, 1.12, -0.42), 0.1, 0.3, _m.chrome_dark, Vector3(28, 0, 0))
		_ball(torso, Vector3(0.16 * side, 0.99, -0.49), 0.05, _m.glow)
	if cfg.get("wings", false):
		for side in [-1.0, 1.0]:
			_box(torso, Vector3(0.34 * side, 1.52, -0.42), Vector3(0.1, 0.56, 0.5), _m.red, Vector3(12, 0, -22 * side))
			_box(torso, Vector3(0.34 * side, 1.52, -0.38), Vector3(0.03, 0.4, 0.3), _m.glow, Vector3(12, 0, -22 * side))
	if cfg.get("array", false):
		_cyl(torso, Vector3(0, 1.82, -0.42), 0.16, 0.04, _m.chrome, Vector3(68, 0, 0))
		_ball(torso, Vector3(0, 1.8, -0.37), 0.05, _m.glow)
		_cyl(torso, Vector3(0.22, 1.95, -0.34), 0.02, 0.44, _m.chrome_dark)
		_ball(torso, Vector3(0.22, 2.18, -0.34), 0.05, _m.glow)
	_cyl(torso, Vector3(0, 1.72, 0), 0.12, 0.12, _m.chrome_dark)


func _build_arm(arm: Node3D, cfg: Dictionary) -> void:
	var limb: float = cfg.limb
	_box(arm, Vector3(0, -0.2, 0), Vector3(0.2 * limb, 0.34, 0.26 * limb), _m.body_dark)
	_box(arm, Vector3(0, -0.4, 0), Vector3(0.22 * limb, 0.14, 0.28 * limb), _m.chrome)
	_box(arm, Vector3(0, -0.62, 0), Vector3(0.26 * limb, 0.4, 0.3 * limb), _m.body)
	var hw := 0.22 if cfg.get("heavy", false) else 0.16
	_box(arm, Vector3(0, -0.86, 0.04), Vector3(hw, hw, 0.24), _m.dark)


func _build_arm_left(cfg: Dictionary) -> void:
	_build_arm(arm_l, cfg)
	match str(cfg.shield):
		"tower":
			var tall := 1.25 if signature == "tall_shield" else 1.0
			_box(arm_l, Vector3(-0.24, -0.5, 0.12), Vector3(0.1, 0.92 * tall, 0.62), _m.body_dark)
			_box(arm_l, Vector3(-0.3, -0.5, 0.12), Vector3(0.03, 0.56 * tall, 0.16), _m.glow)
			_box(arm_l, Vector3(-0.24, -0.5 + 0.46 * tall - 0.09, 0.12), Vector3(0.11, 0.16, 0.62), _m.yellow)
		"buckler":
			_box(arm_l, Vector3(-0.14, -0.59, 0.1), Vector3(0.08, 0.42, 0.32), _m.body_dark)
			_box(arm_l, Vector3(-0.18, -0.59, 0.1), Vector3(0.03, 0.26, 0.12), _m.glow)
		_:
			_box(arm_l, Vector3(0, -0.67, 0.2), Vector3(0.2, 0.26, 0.08), _m.chrome)
			_ball(arm_l, Vector3(-0.06, -0.61, 0.24), 0.035, _m.glow)
			_ball(arm_l, Vector3(0.06, -0.61, 0.24), 0.035, _m.glow)


func _build_arm_right(cfg: Dictionary) -> void:
	_build_arm(arm_r, cfg)
	var kind := str(cfg.weapon)
	match signature:
		"twin_guns": kind = "twin_guns"
		"hammer": kind = "hammer"
		"long_rifle": kind = "long_rifle"
		"twin_barrel": kind = "twin_barrel"
	weapon = kind
	match kind:
		"cannon":
			_box(arm_r, Vector3(0.02, -0.86, 0.36), Vector3(0.24, 0.28, 0.62), _m.dark)
			_box(arm_r, Vector3(0.02, -0.72, 0.3), Vector3(0.08, 0.1, 0.24), _m.chrome)
			_cyl(arm_r, Vector3(0.02, -0.86, 0.7), 0.14, 0.1, _m.chrome, Vector3(90, 0, 0))
			_ball(arm_r, Vector3(0.02, -0.86, 0.78), 0.09, _m.glow)
		"hammer":
			_box(arm_r, Vector3(0, -0.86, 0.3), Vector3(0.07, 0.07, 0.6), _m.chrome_dark)
			_box(arm_r, Vector3(0, -0.86, 0.66), Vector3(0.42, 0.26, 0.26), _m.body_dark)
			_box(arm_r, Vector3(0, -0.86, 0.8), Vector3(0.36, 0.2, 0.04), _m.glow)
		"blade":
			var blade_len := 1.2 if signature == "long_blade" else 0.92
			_box(arm_r, Vector3(0, -0.92, 0.12), Vector3(0.06, 0.2, 0.09), _m.dark)
			_box(arm_r, Vector3(0, -0.84, 0.28), Vector3(0.1, 0.1, 0.14), _m.chrome)
			_box(arm_r, Vector3(0, -0.84, 0.36 + blade_len * 0.5), Vector3(0.05, 0.05, blade_len), _m.glow)
		"twin_guns":
			for dx in [-0.06, 0.06]:
				_box(arm_r, Vector3(dx, -0.86, 0.3), Vector3(0.06, 0.08, 0.4), _m.dark)
				_ball(arm_r, Vector3(dx, -0.86, 0.52), 0.035, _m.glow)
		"twin_barrel":
			_box(arm_r, Vector3(0.02, -0.86, 0.3), Vector3(0.2, 0.16, 0.4), _m.dark)
			for dx in [-0.05, 0.09]:
				_cyl(arm_r, Vector3(dx, -0.86, 0.6), 0.045, 0.3, _m.chrome, Vector3(90, 0, 0))
				_ball(arm_r, Vector3(dx, -0.86, 0.76), 0.04, _m.glow)
		_:
			var rifle_len := 0.82 if kind == "long_rifle" else 0.52
			_box(arm_r, Vector3(0.02, -0.86, 0.1 + rifle_len * 0.5), Vector3(0.12, 0.14, rifle_len), _m.dark)
			_box(arm_r, Vector3(0.02, -0.75, 0.32), Vector3(0.06, 0.08, 0.2), _m.chrome)
			_box(arm_r, Vector3(0.02, -1.0, 0.14), Vector3(0.07, 0.18, 0.1), _m.dark)
			_cyl(arm_r, Vector3(0.02, -0.86, 0.14 + rifle_len), 0.06, 0.08, _m.chrome, Vector3(90, 0, 0))
			_ball(arm_r, Vector3(0.02, -0.86, 0.2 + rifle_len), 0.05, _m.glow)


func _build_head(cfg: Dictionary) -> void:
	match str(cfg.head):
		"mono":
			_box(head, Vector3(0, 0.16, 0), Vector3(0.58, 0.46, 0.54), _m.body)
			_box(head, Vector3(0, 0.36, 0.1), Vector3(0.62, 0.1, 0.42), _m.chrome)
			_box(head, Vector3(0, 0.2, 0.27), Vector3(0.52, 0.16, 0.06), _m.dark)
			_box(head, Vector3(0, 0.2, 0.3), Vector3(0.46, 0.11, 0.03), _m.glow)
			_box(head, Vector3(0, 0.04, 0.26), Vector3(0.22, 0.09, 0.06), _m.chrome_dark)
			_box(crest, Vector3(0, 0.02, 0.04), Vector3(0.14, 0.1, 0.08), _m.yellow)
			_box(crest, Vector3(-0.18, 0.08, 0), Vector3(0.3, 0.07, 0.04), _m.red, Vector3(0, 0, 28))
			_box(crest, Vector3(0.18, 0.08, 0), Vector3(0.3, 0.07, 0.04), _m.red, Vector3(0, 0, -28))
		"slim":
			_box(head, Vector3(0, 0.18, 0), Vector3(0.42, 0.46, 0.5), _m.body)
			_box(head, Vector3(0, -0.03, 0.2), Vector3(0.16, 0.16, 0.22), _m.body)
			_box(head, Vector3(0, 0.2, 0.26), Vector3(0.34, 0.1, 0.05), _m.dark)
			_box(head, Vector3(-0.09, 0.2, 0.28), Vector3(0.1, 0.05, 0.03), _m.glow)
			_box(head, Vector3(0.09, 0.2, 0.28), Vector3(0.1, 0.05, 0.03), _m.glow)
			_box(head, Vector3(-0.2, 0.26, -0.08), Vector3(0.32, 0.05, 0.04), _m.red, Vector3(0, 24, 22))
			_box(head, Vector3(0.2, 0.26, -0.08), Vector3(0.32, 0.05, 0.04), _m.red, Vector3(0, -24, -22))
			_cone(crest, Vector3(0, 0.12, 0.08), 0.05, 0.34, _m.yellow, Vector3(8, 0, 0))
		_:
			_box(head, Vector3(0, 0.16, 0), Vector3(0.5, 0.44, 0.5), _m.body)
			_box(head, Vector3(0, 0.2, 0.26), Vector3(0.42, 0.12, 0.05), _m.dark)
			_box(head, Vector3(0, 0.2, 0.29), Vector3(0.36, 0.07, 0.03), _m.glow)
			for side in [-1.0, 1.0]:
				_cyl(head, Vector3(0.28 * side, 0.2, 0.08), 0.06, 0.1, _m.chrome, Vector3(0, 0, 90))
				_ball(head, Vector3(0.34 * side, 0.2, 0.08), 0.05, _m.glow)
			_ball(head, Vector3(0, 0.3, 0.28), 0.045, _m.glow)
			crest.position = Vector3(0, 0.42, 0.04)
			_cyl(crest, Vector3(0.12, 0.14, 0), 0.02, 0.3, _m.chrome_dark)
			_ball(crest, Vector3(0.12, 0.3, 0), 0.045, _m.glow)
			_cyl(crest, Vector3(-0.1, 0.1, 0), 0.02, 0.22, _m.chrome_dark)
			_ball(crest, Vector3(-0.1, 0.22, 0), 0.04, _m.glow)
			_box(crest, Vector3(0, 0.02, 0.02), Vector3(0.1, 0.08, 0.06), _m.yellow)


func _build_signature(cfg: Dictionary) -> void:
	var tw: float = cfg.tw
	var px: float = cfg.px
	match signature:
		"twin_guns":
			for side in [-1.0, 1.0]:
				_cyl(crest, Vector3(0.1 * side, 0.18, -0.06), 0.015, 0.26, _m.chrome_dark, Vector3(0, 0, -14 * side))
				_ball(crest, Vector3(0.13 * side, 0.31, -0.06), 0.03, _m.glow)
		"spoiler":
			_box(torso, Vector3(0, 1.78, -0.46), Vector3(0.7, 0.05, 0.2), _m.red)
			for side in [-1.0, 1.0]:
				_box(torso, Vector3(0.24 * side, 1.7, -0.44), Vector3(0.04, 0.14, 0.1), _m.dark)
		"stinger":
			_cone(torso, Vector3(0, 1.05, -0.62), 0.09, 0.42, _m.body_dark, Vector3(-70, 0, 0))
			_ball(torso, Vector3(0, 0.98, -0.82), 0.05, _m.glow)
		"long_blade":
			_box(torso, Vector3(0.18, 1.45, -0.46), Vector3(0.06, 0.8, 0.08), _m.dark, Vector3(0, 0, -20))
		"jaw":
			_box(head, Vector3(0, -0.02, 0.24), Vector3(0.4, 0.1, 0.1), _m.chrome)
			_box(head, Vector3(0, 0.12, 0.3), Vector3(0.5, 0.03, 0.02), _m.yellow)
		"tall_shield":
			_box(crest, Vector3(0, 0.12, -0.04), Vector3(0.36, 0.06, 0.12), _m.chrome)
		"crown":
			for dx in [-0.18, 0.0, 0.18]:
				_cone(head, Vector3(dx, 0.5, -0.06), 0.06, 0.22, _m.yellow)
		"long_rifle":
			_cyl(head, Vector3(0.3, 0.32, 0.12), 0.04, 0.22, _m.chrome_dark, Vector3(90, 0, 0))
			_ball(head, Vector3(0.3, 0.32, 0.24), 0.035, _m.glow)
		"missile_pod":
			_box(torso, Vector3(px, 1.92, -0.02), Vector3(0.36, 0.2, 0.34), _m.body_dark)
			for dx in [-0.08, 0.08]:
				for dz in [0.0, 0.12]:
					_ball(torso, Vector3(px + dx, 1.96, 0.1 + dz * 0.0 + 0.06), 0.035, _m.glow)
		"twin_barrel":
			_box(torso, Vector3(-px, 1.92, 0), Vector3(0.22, 0.12, 0.3), _m.chrome_dark)
		"bomb_rack":
			for side in [-1.0, 1.0]:
				_ball(torso, Vector3(0.18 * side * tw, 1.62, -0.48), 0.11, _m.red)
				_ball(torso, Vector3(0.18 * side * tw, 1.7, -0.48), 0.035, _m.glow)


# ------------------------------------------------------------------- helpers

func get_local_aabb() -> AABB:
	var box := AABB()
	var first := true
	for child in find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		var xf := Transform3D.IDENTITY
		var node: Node = mesh_node
		while node != null and node != self:
			xf = (node as Node3D).transform * xf
			node = node.get_parent()
		var local: AABB = xf * mesh_node.get_aabb()
		if first:
			box = local
			first = false
		else:
			box = box.merge(local)
	return box


func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	_mats.append(mat)
	return mat


func _group(parent: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = pos
	parent.add_child(node)
	return node


func _place(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot: Vector3, tris: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.rotation_degrees = rot
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	triangle_count += tris
	return node


func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _place(parent, mesh, pos, mat, rot, 12)


func _cyl(parent: Node3D, pos: Vector3, radius: float, h: float, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = h
	mesh.radial_segments = 6
	mesh.rings = 0
	return _place(parent, mesh, pos, mat, rot, 24)


func _cone(parent: Node3D, pos: Vector3, radius: float, h: float, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.3
	mesh.bottom_radius = radius
	mesh.height = h
	mesh.radial_segments = 6
	mesh.rings = 0
	return _place(parent, mesh, pos, mat, rot, 24)


func _ball(parent: Node3D, pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 6
	mesh.rings = 3
	return _place(parent, mesh, pos, mat, Vector3.ZERO, 36)
