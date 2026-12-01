class_name BattleStage
extends Control

const FxScript = preload("res://scripts/battle_fx.gd")

# Panggung duel pseudo-3D: lantai perspektif + platform + bayangan + skala
# kedalaman, dua robot (HeroArt), animasi skill per kartu, lalu verdict.
#
# Tanpa aset eksternal dan tanpa shader 3D: kedalaman dibuat dari garis
# konvergen, ukuran sprite berbeda, bayangan elips, dan urutan gambar.

const COLORS := {
	"bg_top": Color("bfe7ff"), "bg_bottom": Color("eaf9ff"),
	"floor_near": Color("d9f2e3"), "floor_far": Color("eafaf1"),
	"line": Color("9bc9e8"), "cyan": Color("007f7a"), "coral": Color("c2410c"),
	"amber": Color("b45309"), "green": Color("15803d"), "sky": Color("2b6cb0"),
	"white": Color("17384d"),
}
const SKILL_NAMES := {
	"overclock": "OVERCLOCK", "bulwark": "BULWARK", "marksman": "MARKSMAN",
	"cleave": "CLEAVE", "fortress": "FORTRESS", "barrage": "BARRAGE",
	"unbreakable": "UNBREAKABLE", "demolition": "DEMOLITION",
}
const T_INTRO := 0.55
const T_SKILL := 1.55
const T_CLASH := 0.55
const T_VERDICT := 0.85
const TOTAL_TIME := T_INTRO + T_SKILL + T_CLASH + T_VERDICT

var player_card: Dictionary = {}
var player_level := 1
var enemy_card: Dictionary = {}
var enemy_level := 1
var winner: StringName = &"draw"
var player_score := 0.0
var enemy_score := 0.0

var finished := false
var elapsed := 0.0
# Posisi aktual robot (dipakai layer FX agar angka skor ikut bergerak).
var player_focus := Vector2.ZERO
var enemy_focus := Vector2.ZERO

var _fx: Control
var _player_art: HeroArt
var _enemy_art: HeroArt
var _player_tag: Label
var _enemy_tag: Label
var _player_skill: Label
var _enemy_skill: Label
var _verdict: Label


func configure(p_player_card: Dictionary, p_player_level: int, p_enemy_card: Dictionary, p_enemy_level: int, p_winner: StringName, p_player_score: float, p_enemy_score: float) -> void:
	player_card = p_player_card
	player_level = p_player_level
	enemy_card = p_enemy_card
	enemy_level = p_enemy_level
	winner = p_winner
	player_score = p_player_score
	enemy_score = p_enemy_score
	elapsed = 0.0
	finished = false
	_build()


func _ready() -> void:
	if custom_minimum_size.y <= 0.0:
		custom_minimum_size.y = 300
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(true)
	if player_card.is_empty():
		return
	_build()


func _build() -> void:
	# Tidak bergantung pada scene tree: tes meng-instans panggung tanpa
	# memasukkannya ke tree, dan isi panggung tetap harus terbentuk.
	for child in get_children():
		child.queue_free()
	if player_card.is_empty() or enemy_card.is_empty():
		return
	_fx = FxScript.new()
	_fx.name = "BattleFx"
	_fx.stage = self
	add_child(_fx)
	_player_art = HeroArt.new()
	_player_art.name = "PlayerArt"
	_player_art.configure(player_card, player_level, "player")
	_player_art.custom_minimum_size = Vector2(120, 150)
	_player_art.show_backdrop = false
	_player_art.set_process(false)
	_player_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_player_art)
	_enemy_art = HeroArt.new()
	_enemy_art.name = "EnemyArt"
	_enemy_art.configure(enemy_card, enemy_level, "enemy")
	_enemy_art.custom_minimum_size = Vector2(110, 138)
	_enemy_art.show_backdrop = false
	_enemy_art.set_process(false)
	_enemy_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_enemy_art)
	_player_tag = _make_tag(str(player_card.get("name", "?")), COLORS.cyan)
	_enemy_tag = _make_tag(str(enemy_card.get("name", "?")), COLORS.coral)
	_player_skill = _make_tag(SKILL_NAMES.get(str(player_card.get("skill", "")), ""), COLORS.amber, 12)
	_enemy_skill = _make_tag(SKILL_NAMES.get(str(enemy_card.get("skill", "")), ""), COLORS.amber, 12)
	_verdict = _make_tag("", COLORS.white, 20)
	_layout_sprites()


func _make_tag(text: String, color: Color, font_size := 13) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func set_elapsed(value: float) -> void:
	# Dipakai saat layar dibangun ulang (reveal bertahap): animasi melanjutkan
	# dari waktu yang sama, bukan mengulang dari nol.
	elapsed = clampf(value, 0.0, TOTAL_TIME)
	finished = elapsed >= TOTAL_TIME
	_layout_sprites()
	if is_instance_valid(_fx):
		_fx.queue_redraw()
	queue_redraw()


func skip() -> void:
	elapsed = TOTAL_TIME
	finished = true
	_layout_sprites()
	queue_redraw()


func _process(delta: float) -> void:
	if finished:
		return
	elapsed = minf(elapsed + delta, TOTAL_TIME)
	finished = elapsed >= TOTAL_TIME
	_layout_sprites()
	if is_instance_valid(_fx):
		_fx.queue_redraw()
	queue_redraw()


func _sk(percent: float) -> float:
	# kurva mudah untuk animasi
	return clampf(percent, 0.0, 1.0)


func _layout_sprites() -> void:
	if _player_art == null or _enemy_art == null:
		return
	var floor_y: float = size.y * 0.90
	var player_base := Vector2(size.x * 0.335, floor_y)
	var enemy_base := Vector2(size.x * 0.665, floor_y)

	# intro: masuk dari samping
	var intro: float = _sk(elapsed / T_INTRO)
	var player_slide: float = lerpf(-1.0, 0.0, intro)
	var enemy_slide: float = lerpf(1.0, 0.0, intro)

	# skill: pemain maju sedikit, lalu clash memantul
	var clash_at: float = T_INTRO + T_SKILL
	var closer := 0.0
	if elapsed > T_INTRO:
		closer = 0.055 * _sk((elapsed - T_INTRO) / T_SKILL)
	var recoil := 0.0
	if elapsed > clash_at:
		var p: float = (elapsed - clash_at) / T_CLASH
		recoil = 0.075 * sin(clampf(p, 0.0, 1.0) * PI)

	# verdict: pemenang maju, pecundang mundur + miring
	var p_shift := 0.0
	var e_shift := 0.0
	var p_tilt := 0.0
	var e_tilt := 0.0
	if elbow_verdict(elapsed):
		var v: float = _sk((elapsed - clash_at - T_CLASH) / T_VERDICT)
		if winner == &"player":
			p_shift = -0.06 * v
			e_shift = 0.05 * v
			e_tilt = deg_to_rad(9.0) * v
		elif winner == &"enemy":
			e_shift = 0.06 * v
			p_shift = -0.05 * v
			p_tilt = deg_to_rad(9.0) * v

	var shake := Vector2.ZERO
	if elapsed > clash_at and (elapsed - clash_at) < T_CLASH:
		var sq: float = 1.0 - (elapsed - clash_at) / T_CLASH
		shake = Vector2(sin(elapsed * 113.0) * 7.0, cos(elapsed * 97.0) * 4.0) * sq
	var lean := 0.0
	if elapsed > clash_at:
		lean = deg_to_rad(5.0) * sin(clampf((elapsed - clash_at) / T_CLASH, 0.0, 1.0) * PI)
	var player_pos := player_base + Vector2((player_slide + closer + recoil + p_shift) * size.x, 0)
	var enemy_pos := enemy_base + Vector2((enemy_slide - closer - recoil + e_shift) * size.x, 0)
	# Layer FX memakai posisi aktual ini agar angka skor & cincin ikut robot.
	player_focus = player_pos
	enemy_focus = enemy_pos
	# "3D": pemain lebih dekat (lebih besar), lawan lebih kecil; keduanya
	# dicerminkan agar saling berhadapan.
	# punch-in kecil saat benturan agar terasa "kamera mendorong"
	var punch := 1.0
	if elapsed > clash_at:
		punch = 1.0 + 0.07 * sin(clampf((elapsed - clash_at) / T_CLASH, 0.0, 1.0) * PI)
	var fit := 1.0
	if size.y > 1.0:
		fit = minf(1.0, size.y / 300.0)
	_player_art.scale = Vector2(1.75 * punch, 1.75 * punch) * fit
	_enemy_art.scale = Vector2(-1.45 * punch, 1.45 * punch) * fit
	# Pivot di bawah-tengah: titik putar ini juga jadi pusat visual, sehingga
	# label skor di atas robot benar-benar sejajar.
	# Pakai ukuran hasil layout (bisa berbeda dari custom_minimum_size), supaya
	# pivot benar-benar jatuh di tengah-bawah sprite yang tergambar.
	var player_size: Vector2 = _player_art.size if _player_art.size.x > 1.0 else _player_art.custom_minimum_size
	var enemy_size: Vector2 = _enemy_art.size if _enemy_art.size.x > 1.0 else _enemy_art.custom_minimum_size
	_player_art.pivot_offset = Vector2(player_size.x * 0.5, player_size.y)
	_enemy_art.pivot_offset = Vector2(enemy_size.x * 0.5, enemy_size.y)
	_player_art.position = player_pos - _player_art.pivot_offset + shake
	_enemy_art.position = enemy_pos - _enemy_art.pivot_offset - shake
	_player_art.rotation = p_tilt + lean
	_enemy_art.rotation = e_tilt - lean

	_player_art.idle_time = elapsed
	_enemy_art.idle_time = elapsed
	_player_art.modulate = Color.WHITE
	_enemy_art.modulate = Color.WHITE
	if elapsed > clash_at and winner != &"draw":
		var since: float = elapsed - clash_at
		var loser: HeroArt = _enemy_art if winner == &"player" else _player_art
		if since < 0.18:
			# kilat putih pada yang terpukul
			loser.modulate = Color(2.4, 2.4, 2.4)
		elif since > T_CLASH:
			loser.modulate = Color(0.55, 0.55, 0.6, 0.85)

	_player_tag.text = "%s · LV.%d" % [str(player_card.get("name", "?")), player_level]
	_player_tag.position = player_base + Vector2(-100, 8)
	_player_tag.size = Vector2(200, 18)
	_enemy_tag.text = "%s · LV.%d" % [str(enemy_card.get("name", "?")), enemy_level]
	_enemy_tag.position = enemy_base + Vector2(-100, 8)
	_enemy_tag.size = Vector2(200, 18)
	var casting: bool = elapsed >= T_INTRO and elapsed <= T_INTRO + T_SKILL + T_CLASH * 0.5
	_player_skill.visible = casting
	_enemy_skill.visible = casting
	# Tandai sisi yang sedang aktif agar pemain tahu siapa yang casting.
	var skill_start_at: float = T_INTRO + 0.10
	var player_active: bool = elapsed >= skill_start_at and elapsed < skill_start_at + 0.90
	var enemy_active: bool = elapsed >= skill_start_at + 0.45 and elapsed < skill_start_at + 1.35
	_player_skill.modulate = Color(1, 1, 1, 1) if player_active else Color(1, 1, 1, 0.35)
	_enemy_skill.modulate = Color(1, 1, 1, 1) if enemy_active else Color(1, 1, 1, 0.35)
	# Klem ke dalam panggung: robot pemain lebih besar sehingga label bisa
	# berada di luar batas atas.
	var player_h: float = player_size.y * 1.75 * fit
	var enemy_h: float = enemy_size.y * 1.45 * fit
	_player_skill.position = Vector2(player_pos.x - 100, clampf(player_pos.y - player_h - 16, 4.0, size.y - 30.0))
	_player_skill.size = Vector2(200, 16)
	_enemy_skill.position = Vector2(enemy_pos.x - 100, clampf(enemy_pos.y - enemy_h - 14, 4.0, size.y - 30.0))
	_enemy_skill.size = Vector2(200, 16)

	if elapsed > clash_at + T_CLASH:
		# Ringkas: verdict lengkap sudah ada di baris skor di atas panggung.
		_verdict.text = "MENANG" if winner == &"player" else ("SERI" if winner == &"draw" else "KALAH")
		_verdict.add_theme_color_override("font_color", COLORS.green if winner == &"player" else (COLORS.amber if winner == &"draw" else COLORS.coral))
		_verdict.position = Vector2(0, size.y * 0.08)
		_verdict.size = Vector2(size.x, 26)
		_verdict.visible = true
	else:
		_verdict.visible = false


# Anchors are in stage coordinates, including current lean, recoil and shake.
func skill_anchor(is_player: bool, kind: String = "muzzle") -> Vector2:
	var art: HeroArt = _player_art if is_player else _enemy_art
	return art.get_transform() * art.visual_anchor(kind)


func skill_target(is_player: bool, kind: String = "body") -> Vector2:
	return skill_anchor(not is_player, kind)


func elbow_verdict(time: float) -> bool:
	return time > T_INTRO + T_SKILL + T_CLASH


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 10.0 or h < 10.0 or _player_art == null or _enemy_art == null:
		return
	var horizon := h * 0.44
	# langit/latar dengan pita gradasi
	var bands := 14
	for i in bands:
		var t0 := float(i) / float(bands)
		var rect := Rect2(0, t0 * horizon, w, horizon / float(bands) + 1.0)
		draw_rect(rect, COLORS.bg_top.lerp(COLORS.bg_bottom, t0))
	# lantai bergradasi
	for i in bands:
		var t0 := float(i) / float(bands)
		var y := horizon + t0 * (h - horizon)
		var rect := Rect2(0, y, w, (h - horizon) / float(bands) + 1.0)
		draw_rect(rect, COLORS.floor_far.lerp(COLORS.floor_near, t0))
	# grid perspektif
	var vanish := Vector2(w * 0.5, horizon)
	for i in range(-7, 8):
		var bottom := Vector2(w * 0.5 + float(i) * w * 0.11, h)
		draw_line(vanish, bottom, Color(COLORS.line, 0.55), 1.0)
	for i in range(1, 9):
		var p := float(i) / 8.0
		var y := horizon + pow(p, 1.8) * (h - horizon)
		draw_line(Vector2(0, y), Vector2(w, y), Color(COLORS.line, 0.5 + 0.35 * p), 1.0)
	# garis horizon bercahaya
	draw_line(Vector2(0, horizon), Vector2(w, horizon), Color(COLORS.cyan, 0.35), 2.0)
	# glow di belakang masing-masing robot
	var player_floor: Vector2 = skill_anchor(true, "feet")
	var enemy_floor: Vector2 = skill_anchor(false, "feet")
	# Cahaya ambient berupa kolam elips di lantai, bukan gelembung bulat yang
	# bisa disalahartikan sebagai shield.
	_ellipse(player_floor + Vector2(0, -18), Vector2(h * 0.30, h * 0.10), Color(COLORS.cyan, 0.05))
	_ellipse(enemy_floor + Vector2(0, -16), Vector2(h * 0.27, h * 0.09), Color(COLORS.coral, 0.05))
	# bayangan + platform mengikuti kaki aktor, bukan posisi tetap
	_draw_platform(player_floor, Vector2(86, 20), COLORS.cyan)
	_draw_platform(enemy_floor, Vector2(78, 18), COLORS.coral)

	# lampu sorot (efek skill & benturan digambar BattleFx di atas sprite)
	var skill_start := T_INTRO + 0.10
	if elapsed >= skill_start and elapsed <= T_INTRO + T_SKILL + T_CLASH:
		var p: float = _sk((elapsed - skill_start) / 1.20)
		_draw_spotlight(player_floor, COLORS.cyan, 0.11 + 0.05 * sin(p * PI))
		_draw_spotlight(enemy_floor, COLORS.coral, 0.11 + 0.05 * sin(p * PI))


func _draw_spotlight(base: Vector2, accent: Color, alpha: float) -> void:
	# kerucut cahaya dari atas, memberi kesan panggung/3D
	var top := Vector2(base.x, size.y * 0.02)
	var half_top := 16.0
	var half_bottom := 74.0
	var cone := PackedVector2Array([
		top + Vector2(-half_top, 0), top + Vector2(half_top, 0),
		Vector2(base.x + half_bottom, base.y), Vector2(base.x - half_bottom, base.y),
	])
	draw_colored_polygon(cone, Color(accent, alpha))


func _draw_platform(center: Vector2, radii: Vector2, accent: Color) -> void:
	# platform elips berlapis untuk kesan panggung 3D. Semua cincin memakai
	# elips, bukan busur lingkaran, supaya tetap terbaca sebagai lantai.
	_ellipse(center + Vector2(0, 7), radii * 1.08, Color(0, 0, 0, 0.45))
	_ellipse(center + Vector2(0, 2), radii, Color("b7d8ea"))
	_ellipse(center, radii * 0.94, Color("e4f3fb"))
	_ellipse_rim(center, radii * 0.94, accent)
	_ellipse(center, radii * 0.62, Color(accent, 0.06))


func _ellipse_rim(center: Vector2, radii: Vector2, accent: Color) -> void:
	# Tepi depan lebih terang: satu-satunya busur elips yang menyentuh lantai.
	var points := PackedVector2Array()
	for i in range(25):
		var angle := PI * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_polyline(points, Color(accent, 0.55), 2.0, true)
	var back := PackedVector2Array()
	for i in range(25):
		var angle := PI + PI * float(i) / 24.0
		back.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_polyline(back, Color(accent, 0.18), 1.2, true)


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 32:
		var angle := TAU * float(i) / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)



