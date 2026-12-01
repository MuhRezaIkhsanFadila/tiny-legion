class_name HeroArt
extends Control

# Portrait robot prosedural per hero. Hanya visual: tidak menyimpan atau
# mengubah state gameplay apa pun.

const LOOKS := {
	"drone":     {"primary":"38d6c0", "secondary":"1b6f78", "accent":"c9fff6", "weapon":"ring",   "build":"light",  "eye":"single"},
	"racer":     {"primary":"f2c14e", "secondary":"8a5b16", "accent":"fff1a8", "weapon":"fin",    "build":"runner", "eye":"visor"},
	"wasp":      {"primary":"f05a7e", "secondary":"76243e", "accent":"ffd1dc", "weapon":"stinger","build":"wasp",   "eye":"single"},
	"bot":       {"primary":"9fb4c4", "secondary":"4d6373", "accent":"dff0ff", "weapon":"none",   "build":"standard","eye":"visor"},
	"sniper":    {"primary":"8fbf5a", "secondary":"435c2c", "accent":"e6ffb8", "weapon":"rifle",  "build":"slim",   "eye":"scope"},
	"blade":     {"primary":"ff6d5c", "secondary":"7a2b25", "accent":"ffd8a8", "weapon":"sword",  "build":"slim",   "eye":"visor"},
	"guard":     {"primary":"6aa8e8", "secondary":"2c4a73", "accent":"cfe6ff", "weapon":"shield", "build":"heavy",  "eye":"visor"},
	"artillery": {"primary":"e8b45a", "secondary":"7a5520", "accent":"ffe9b8", "weapon":"cannon", "build":"heavy",  "eye":"visor"},
	"titan":     {"primary":"b06ae8", "secondary":"5a2c7a", "accent":"efd8ff", "weapon":"fist",   "build":"colossus","eye":"single"},
	"hammer":    {"primary":"c9a06a", "secondary":"6d4a24", "accent":"ffe6bd", "weapon":"maul",   "build":"hammer", "eye":"visor"},
	"turret":    {"primary":"93a7b8", "secondary":"3d4a56", "accent":"e2f3ff", "weapon":"gatling","build":"turret", "eye":"single"},
	"bomber":    {"primary":"e8895a", "secondary":"7a3f20", "accent":"ffdcc0", "weapon":"bomb",   "build":"round",  "eye":"visor"},
}

# Idle contract: bob, kedip dan fase semuanya fungsi murni dari idle_time +
# uid, jadi tes bisa men-seek lewat set_elapsed() dan hasilnya tidak acak.
const BOB_SPEED := 1.6
const BOB_PIXELS := 2.0
const HOVER_LIFT := 4.0
const BLINK_PERIOD := 4.2
const BLINK_DURATION := 0.18
const PHASE_STEP := 2.399963229728653   # sudut emas: uid berdekatan tidak serempak
const TYPE_RINGS := {
	"power": Color("e77c78"), "speed": Color("4fd1c5"), "technique": Color("67b7e8"),
}

var card := {}
var level := 1
var team := "player"
var idle_time := 0.0
# Portraits opt into the round backdrop; the stage turns it off so the halo
# does not read as a shield around the fighter.
var show_backdrop := true
var uid := -1
var hovered := false
var phase := 0.0
var motion_enabled := false


func _init() -> void:
	motion_enabled = DisplayServer.get_name() != "headless"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(motion_enabled)
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)


func configure(p_card: Dictionary, p_level: int, p_team: String) -> void:
	card = p_card
	level = maxi(1, p_level)
	team = p_team
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_phase()
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(96, 96)
	queue_redraw()


func _process(delta: float) -> void:
	if not motion_enabled:
		return
	idle_time += delta
	queue_redraw()


# --- kontrak gerak -------------------------------------------------------

# Layar yang punya jam sendiri (dan tes) memakai ini, bukan _process.
func set_elapsed(value: float) -> void:
	idle_time = maxf(0.0, value)
	queue_redraw()


func set_motion_enabled(enabled: bool) -> void:
	motion_enabled = enabled
	set_process(enabled)
	queue_redraw()


# Pemilik kartu memanggil ini dari handler hover-nya; portrait sendiri
# memakai mouse_filter IGNORE supaya klik tetap tembus ke tombol di atasnya.
func set_hovered(value: bool) -> void:
	if hovered == value:
		return
	hovered = value
	queue_redraw()


func _on_mouse_entered() -> void:
	set_hovered(true)


func _on_mouse_exited() -> void:
	set_hovered(false)


func set_uid(value: int) -> void:
	uid = value
	_refresh_phase()
	queue_redraw()


# Fase deterministik: uid kalau ada, kalau tidak urutan id di LOOKS.
func _refresh_phase() -> void:
	if uid >= 0:
		phase = fposmod(float(uid) * PHASE_STEP, TAU)
		return
	var ids := LOOKS.keys()
	var index := ids.find(str(card.get("id", "")))
	phase = fposmod(float(maxi(index, 0)) * PHASE_STEP, TAU)


func bob_offset(at: float = -1.0) -> float:
	var t := idle_time if at < 0.0 else at
	return sin(t * BOB_SPEED + phase) * BOB_PIXELS


func hover_offset() -> float:
	return -HOVER_LIFT if hovered else 0.0


# Pergeseran gambar (bob + angkat hover). Hanya menggeser gambar: ukuran
# minimum dan posisi node tidak pernah berubah.
func visual_offset(at: float = -1.0) -> Vector2:
	return Vector2(0.0, bob_offset(at) + hover_offset())


# 0..1, satu kedipan pendek tiap BLINK_PERIOD; fasenya ikut uid.
func blink_amount(at: float = -1.0) -> float:
	var t := idle_time if at < 0.0 else at
	var local := fposmod(t + phase * 1.7, BLINK_PERIOD)
	if local > BLINK_DURATION:
		return 0.0
	return 1.0 - absf(local / BLINK_DURATION * 2.0 - 1.0)


func look() -> Dictionary:
	return LOOKS.get(str(card.get("id", "")), LOOKS.bot)


# Shared geometry for stage VFX. Natural portrait orientation faces right.
func visual_anchor(kind: String) -> Vector2:
	var extent: Vector2 = size if size.x > 1.0 else custom_minimum_size
	var unit: float = minf(extent.x, extent.y) / 110.0
	var origin := Vector2(extent.x * 0.5, extent.y * 0.62) + visual_offset()
	var style := look()
	if kind == "feet":
		var foot_height: float = {
			"light": 40.2, "slim": 45.8, "heavy": 43.4, "colossus": 50.6, "round": 48.2,
			"runner": 47.4, "wasp": 37.4, "hammer": 39.0, "turret": 27.0,
		}.get(str(style.build), 46.6)
		return origin + Vector2(0, foot_height) * unit
	if kind == "muzzle":
		var weapon_tip: Vector2 = {
			"rifle": Vector2(64, 0), "cannon": Vector2(29, -24), "sword": Vector2(54, 22), "bomb": Vector2(37, 6),
			"fin": Vector2(56, -8), "stinger": Vector2(50, -12), "maul": Vector2(54, 18), "gatling": Vector2(52, -4),
		}.get(str(style.weapon), Vector2(24, -2))
		return origin + weapon_tip * unit
	return origin + Vector2(0, -8) * unit


func draw_round_rect(rect: Rect2, color: Color, radius := 3.0) -> void:
	draw_rect(rect, color, true)
	draw_rect(Rect2(rect.position.x, rect.position.y - 1, rect.size.x, radius * 2), color, true)
	draw_rect(Rect2(rect.position.x, rect.end.y - radius * 2 + 1, rect.size.x, radius * 2), color, true)


func _draw() -> void:
	var look := look()
	var primary := Color(look.primary)
	var secondary := Color(look.secondary)
	# Sisi tetap terbaca lewat rim, bukan dengan mewarnai ulang seluruh tubuh.
	var rim := Color(team_rim())
	var accent := Color(look.accent)
	var blink := blink_amount()
	var bob := bob_offset() + hover_offset()
	var unit_scale := minf(size.x, size.y) / 110.0
	# Portrait kecil (menu 116 px) memakai skala lebih rapat supaya senjata
	# tetap di dalam cincin pad, bukan menembus tepi.
	if minf(size.x, size.y) <= 130.0:
		unit_scale = minf(unit_scale, 0.8)
	var origin := Vector2(size.x * 0.5, size.y * 0.62 + bob)
	# Backdrop pedestal so portraits read on any panel.
	if show_backdrop:
		draw_circle(Vector2(size.x * 0.5, size.y * 0.5), minf(size.x, size.y) * 0.46, Color(secondary, 0.18))
		draw_circle(Vector2(size.x * 0.5, size.y * 0.5), minf(size.x, size.y) * 0.46, Color(accent, 0.16), false, 1.0)
	# Hover: cincin tipe menyala. Digambar di ruang node (bukan offset posisi),
	# jadi container tidak bergeser satu piksel pun.
	if hovered:
		var ring: Color = TYPE_RINGS.get(str(card.get("type", "")), Color("a3b7b8"))
		var ring_r: float = minf(size.x, size.y) * 0.47
		var ring_center := Vector2(size.x * 0.5, size.y * 0.5)
		draw_circle(ring_center, ring_r, Color(ring, 0.55), false, 2.0)
		draw_circle(ring_center, maxf(1.0, ring_r - 4.0), Color(ring, 0.22), false, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(unit_scale, unit_scale))
	var o := origin / unit_scale
	var build := str(look.build)
	var torso_w := 34.0
	var torso_h := 34.0
	var head_r := 15.0
	var leg_len := 26.0
	if build == "light":
		torso_w = 26.0
		torso_h = 28.0
		head_r = 12.0
		leg_len = 22.0
	elif build == "slim":
		torso_w = 28.0
		torso_h = 32.0
		head_r = 13.0
	elif build == "heavy":
		torso_w = 44.0
		torso_h = 36.0
		head_r = 15.0
		leg_len = 22.0
	elif build == "colossus":
		torso_w = 54.0
		torso_h = 44.0
		head_r = 15.0
		leg_len = 26.0
	elif build == "round":
		torso_w = 42.0
		torso_h = 38.0
		head_r = 16.0
	elif build == "runner":
		# Racer: rendah, kaki panjang, badan ramping untuk siluet menyergap.
		torso_w = 24.0
		torso_h = 26.0
		head_r = 11.0
		leg_len = 30.0
	elif build == "wasp":
		# Wasp: toraks sempit dengan kepala besar dan sayap di punggung.
		torso_w = 22.0
		torso_h = 26.0
		head_r = 16.0
		leg_len = 20.0
	elif build == "hammer":
		# Hammer: bahu lebar, bokong berat, kepala kecil tenggelam di dada.
		torso_w = 52.0
		torso_h = 30.0
		head_r = 12.0
		leg_len = 20.0
	elif build == "turret":
		# Turret: duduk di alas, tanpa leher, profil paling pendek di roster.
		torso_w = 38.0
		torso_h = 20.0
		head_r = 11.0
		leg_len = 12.0

	# Shadow.
	draw_colored_polygon(_oval(Vector2(o.x, o.y + leg_len + 6), Vector2(torso_w * 0.62, 7)), Color(0, 0, 0, 0.45))
	# Team rim behind the silhouette keeps both sides readable on a dark stage.
	draw_colored_polygon(_oval(Vector2(o.x, o.y - torso_h * 0.2), Vector2(torso_w * 0.78, torso_h * 0.86)), Color(rim, 0.16))

	# Legs.
	var leg_offset := torso_w * 0.26
	draw_rect(Rect2(o + Vector2(-leg_offset - 7, torso_h * 0.4), Vector2(13, leg_len)), secondary, true)
	draw_rect(Rect2(o + Vector2(leg_offset - 6, torso_h * 0.4), Vector2(13, leg_len)), secondary.darkened(0.12), true)
	draw_rect(Rect2(o + Vector2(-leg_offset - 9, torso_h * 0.4 + leg_len), Vector2(17, 7)), Color("1a1f24"), true)
	draw_rect(Rect2(o + Vector2(leg_offset - 8, torso_h * 0.4 + leg_len), Vector2(17, 7)), Color("1a1f24"), true)

	# Arms.
	draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 11, -6), Vector2(11, torso_h * 0.85)), secondary, true)
	draw_rect(Rect2(o + Vector2(torso_w * 0.5, -6), Vector2(11, torso_h * 0.85)), secondary.darkened(0.12), true)

	# Torso plates.
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-torso_w * 0.5, -torso_h * 0.5),
		o + Vector2(torso_w * 0.5, -torso_h * 0.5),
		o + Vector2(torso_w * 0.42, torso_h * 0.42),
		o + Vector2(-torso_w * 0.42, torso_h * 0.42),
	]), secondary)
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-torso_w * 0.40, -torso_h * 0.46),
		o + Vector2(torso_w * 0.40, -torso_h * 0.46),
		o + Vector2(torso_w * 0.32, torso_h * 0.30),
		o + Vector2(-torso_w * 0.32, torso_h * 0.30),
	]), primary)
	# Subtle top-left key light and right-side shade keep the robot from reading flat.
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(-torso_w * 0.40, -torso_h * 0.46),
		o + Vector2(-torso_w * 0.05, -torso_h * 0.46),
		o + Vector2(-torso_w * 0.02, torso_h * 0.30),
		o + Vector2(-torso_w * 0.32, torso_h * 0.30),
	]), Color(1, 1, 1, 0.10))
	draw_colored_polygon(PackedVector2Array([
		o + Vector2(torso_w * 0.10, -torso_h * 0.46),
		o + Vector2(torso_w * 0.40, -torso_h * 0.46),
		o + Vector2(torso_w * 0.32, torso_h * 0.30),
		o + Vector2(torso_w * 0.06, torso_h * 0.30),
	]), Color(0, 0, 0, 0.16))
	draw_rect(Rect2(o + Vector2(-torso_w * 0.40, -torso_h * 0.46), Vector2(torso_w * 0.80, torso_h * 0.03)), Color(rim, 0.55), true)
	# Chest core.
	draw_circle(o + Vector2(0, -2), torso_w * 0.16, accent)
	draw_circle(o + Vector2(0, -2), torso_w * 0.16, Color(0, 0, 0, 0.35), false, 1.0)

	# Shoulder pads.
	draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 9, -8), Vector2(11, 9)), primary.darkened(0.15), true)
	draw_rect(Rect2(o + Vector2(torso_w * 0.5 - 2, -8), Vector2(11, 9)), primary.darkened(0.15), true)

	# Ciri siluet per build supaya keempat kartu varian tidak terbaca sebagai
	# robot yang sama meski berbagi palet dasar.
	match build:
		"runner":
			# Sirip punggung rendah + kanopi depan.
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(-torso_w * 0.5 - 6, -torso_h * 0.34),
				o + Vector2(-torso_w * 0.5 - 15, -torso_h * 0.16),
				o + Vector2(-torso_w * 0.5 - 14, torso_h * 0.10),
				o + Vector2(-torso_w * 0.5 - 4, torso_h * 0.02),
			]), primary.darkened(0.25))
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 + 1, -torso_h * 0.56), Vector2(torso_w * 0.58, 5)), accent, true)
		"wasp":
			# Sayap tembus pandang, antena, dan abdomen bersegmen.
			draw_colored_polygon(_oval(o + Vector2(torso_w * 0.62, -torso_h * 0.10), Vector2(14, 6)), Color(accent, 0.28))
			draw_colored_polygon(_oval(o + Vector2(-torso_w * 0.62, -torso_h * 0.10), Vector2(13, 6)), Color(accent, 0.22))
			draw_line(o + Vector2(-5, -torso_h * 0.5 - head_r * 2.0), o + Vector2(-15, -torso_h * 0.5 - head_r * 2.7), accent, 1.6, true)
			draw_line(o + Vector2(5, -torso_h * 0.5 - head_r * 2.0), o + Vector2(15, -torso_h * 0.5 - head_r * 2.7), accent, 1.6, true)
			draw_circle(o + Vector2(-torso_w * 0.5 - 12, torso_h * 0.05), 9.0, secondary)
			draw_circle(o + Vector2(-torso_w * 0.5 - 19, torso_h * 0.10), 6.0, secondary.darkened(0.15))
		"hammer":
			# Pauldron besar dan rok pelat pinggang.
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 13, -13), Vector2(15, 12)), primary.darkened(0.22), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 - 2, -13), Vector2(15, 12)), primary.darkened(0.22), true)
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(-torso_w * 0.46, torso_h * 0.34),
				o + Vector2(torso_w * 0.46, torso_h * 0.34),
				o + Vector2(torso_w * 0.34, torso_h * 0.62),
				o + Vector2(-torso_w * 0.34, torso_h * 0.62),
			]), secondary.darkened(0.1))
		"turret":
			# Alas segi enam dan kubah pelindung: unit statis, bukan pejalan.
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(-torso_w * 0.78, torso_h * 0.62),
				o + Vector2(-torso_w * 0.40, torso_h * 0.86),
				o + Vector2(torso_w * 0.40, torso_h * 0.86),
				o + Vector2(torso_w * 0.78, torso_h * 0.62),
				o + Vector2(torso_w * 0.44, torso_h * 0.50),
				o + Vector2(-torso_w * 0.44, torso_h * 0.50),
			]), Color("2b333b"))
			draw_arc(o + Vector2(0, -torso_h * 0.62), head_r + 10.0, PI, TAU, 16, Color(accent, 0.75), 2.2, true)

	# Head.
	var head_y := -torso_h * 0.5 - head_r - 2
	draw_circle(o + Vector2(0, head_y), head_r + 2, secondary)
	draw_circle(o + Vector2(0, head_y), head_r, primary)
	var eye := str(look.eye)
	# Kedip: visor menyempit / mata mengecil, fasenya deterministik dari uid.
	var eye_alpha := clampf(1.0 - blink * 0.9, 0.06, 1.0)
	var visor_h := maxf(1.2, 6.0 * (1.0 - blink))
	if eye == "single":
		draw_circle(o + Vector2(0, head_y), 4.6 * (1.0 - blink * 0.55), Color(accent, eye_alpha))
		draw_circle(o + Vector2(0, head_y), 6.4, Color(accent, 0.35 * (1.0 - blink)), false, 1.0)
	elif eye == "scope":
		draw_rect(Rect2(o + Vector2(-8, head_y - 3), Vector2(16, 6)), Color("10151a"), true)
		draw_circle(o + Vector2(0, head_y), 3.0 * (1.0 - blink * 0.5), Color(accent, eye_alpha))
	elif eye == "visor":
		draw_rect(Rect2(o + Vector2(-10, head_y - visor_h * 0.5), Vector2(20, visor_h)), Color(accent, eye_alpha), true)
		draw_rect(Rect2(o + Vector2(-10, head_y - visor_h * 0.5), Vector2(20, visor_h)), Color(0, 0, 0, 0.25), false, 1.0)

	# Weapon.
	match str(look.weapon):
		"sword":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(torso_w * 0.5 + 7, -14),
				o + Vector2(torso_w * 0.5 + 12, -22),
				o + Vector2(torso_w * 0.5 + 20, 22),
				o + Vector2(torso_w * 0.5 + 16, 30),
			]), accent)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 6, -2), Vector2(14, 6)), Color("2a2f34"), true)
		"rifle":
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 6, -4), Vector2(44, 8)), Color("22282e"), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 7, -8), Vector2(14, 5)), accent, true)
		"shield":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(-torso_w * 0.5 - 26, -18),
				o + Vector2(-torso_w * 0.5 - 6, -22),
				o + Vector2(-torso_w * 0.5 - 6, 22),
				o + Vector2(-torso_w * 0.5 - 26, 14),
			]), accent.darkened(0.15))
			draw_circle(o + Vector2(-torso_w * 0.5 - 16, 0), 7.0, primary)
		"cannon":
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 4, -22), Vector2(18, 14)), Color("2a2f34"), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 - 14, -22), Vector2(18, 14)), Color("2a2f34"), true)
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 2, -26), Vector2(14, 5)), accent, true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 - 12, -26), Vector2(14, 5)), accent, true)
		"bomb":
			draw_circle(o + Vector2(torso_w * 0.5 + 9, 6), 10.0, Color("22282e"))
			draw_circle(o + Vector2(torso_w * 0.5 + 7, 3), 3.0, accent)
		"fist":
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 20, -4), Vector2(16, 18)), accent.darkened(0.2), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 6, -4), Vector2(16, 18)), accent.darkened(0.2), true)
		"fin":
			# Spoiler sayap: sirip besar depan, pelat belakang.
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(torso_w * 0.5 + 6, -torso_h * 0.30),
				o + Vector2(torso_w * 0.5 + 17, -torso_h * 0.52),
				o + Vector2(torso_w * 0.5 + 17, -torso_h * 0.34),
				o + Vector2(torso_w * 0.5 + 6, -torso_h * 0.12),
			]), accent)
			draw_rect(Rect2(o + Vector2(-torso_w * 0.5 - 30, -torso_h * 0.22), Vector2(26, 4)), primary.darkened(0.3), true)
		"stinger":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(torso_w * 0.5 + 6, -6),
				o + Vector2(torso_w * 0.5 + 23, -16),
				o + Vector2(torso_w * 0.5 + 6, 4),
			]), accent)
			draw_circle(o + Vector2(torso_w * 0.5 + 23, -16), 2.6, Color("fff4d8"))
		"maul":
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 6, -18), Vector2(7, 40)), Color("4a3a28"), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 6, -30), Vector2(30, 22)), Color("8c939b"), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 6, -26), Vector2(22, 5)), accent, true)
		"gatling":
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 - 2, -14), Vector2(26, 20)), Color("39424b"), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 12, -10), Vector2(28, 5)), Color("5a6772"), true)
			draw_rect(Rect2(o + Vector2(torso_w * 0.5 + 12, -2), Vector2(28, 5)), Color("5a6772"), true)
			draw_circle(o + Vector2(torso_w * 0.5 + 26, -4), 3.4, accent)
		"ring":
			# Cincin drone dimiringkan supaya terbaca sebagai objek 3D, bukan halo.
			var halo := _oval(o + Vector2(0, -4), Vector2(torso_w * 0.98, torso_w * 0.34))
			halo.append(halo[0])
			draw_polyline(halo, Color(accent, 0.55), 2.0, true)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Level pips belong to the portrait card; the stage shows LV in its own tag.
	if show_backdrop:
		for i in range(level):
			draw_circle(Vector2(9 + i * 9, size.y - 9), 3.2, Color("edb95b"))


func team_color(look: Dictionary) -> String:
	return look.primary


func team_rim() -> Color:
	return Color("e77c78") if team == "enemy" else Color("4fd1c5")


func _oval(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(26):
		var angle := TAU * i / 26.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return points
