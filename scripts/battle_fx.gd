class_name BattleFx
extends Control

# Layer efek di ATAS sprite robot. Control induk menggambar dirinya di bawah
# anak-anaknya, jadi ledakan/gelombang/percikan harus punya node sendiri dengan
# z_index lebih tinggi agar tidak tertutup robot.

const COLORS := {
	"line": Color("9bc9e8"), "cyan": Color("4fd1c5"), "coral": Color("e77c78"),
	"amber": Color("f2be5c"), "green": Color("70d69b"), "sky": Color("67b7e8"),
	"white": Color("edf4f5"),
}

# Sengaja tanpa tipe BattleStage: menghindari dependensi melingkar dengan
# battle_stage.gd yang meng-preload berkas ini.
var stage: Control
const T_INTRO := 0.55
const T_SKILL := 1.55
const T_CLASH := 0.55


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if stage != null:
		queue_redraw()


# Shared, deterministic contract for every skill: world anchors and source-to-target direction.
func skill_geometry(skill: String, is_player: bool, progress: float) -> Dictionary:
	var source: Vector2 = stage.skill_anchor(is_player)
	var target: Vector2 = stage.skill_target(is_player)
	var direction := (target - source).normalized()
	var card: Dictionary = stage.player_card if is_player else stage.enemy_card
	var look: Dictionary = HeroArt.LOOKS.get(str(card.get("id", "")), HeroArt.LOOKS.bot)
	return {"source": source, "target": target, "direction": direction, "color": Color(look.primary), "progress": clampf(progress, 0.0, 1.0), "floor_radii": Vector2(54, 11), "silhouette": skill, "points": PackedVector2Array([source, source.lerp(target, 0.5), target])}


func projectile_point(source: Vector2, target: Vector2, progress: float, arc_height: float) -> Vector2:
	var t := clampf(progress, 0.0, 1.0)
	return source.lerp(target, t) + Vector2(0, -sin(t * PI) * arc_height)


func _draw() -> void:
	if stage == null:
		return
	# Ukuran mengikuti panggung induk: node ini bisa belum melalui layout pass
	# saat frame pertama setelah layar dibangun.
	var host: Control = get_parent() as Control
	if host == null:
		return
	var w: float = host.size.x
	var h: float = host.size.y
	if w < 10.0 or h < 10.0:
		return
	var skill_start: float = T_INTRO + 0.10
	var clash_at: float = T_INTRO + T_SKILL
	# --- fase skill ---
	if stage.elapsed >= skill_start and stage.elapsed <= clash_at + T_CLASH:
		# Bergiliran: pemain casting lebih dulu, lawan menyusul.
		var player_p: float = clampf((stage.elapsed - skill_start) / 0.90, 0.0, 1.0)
		var enemy_p: float = clampf((stage.elapsed - skill_start - 0.45) / 0.90, 0.0, 1.0)
		# Hanya sisi yang sedang casting (0 < p < 1) yang menggambar efek.
		if player_p > 0.0 and player_p < 1.0:
			_draw_skill(str(stage.player_card.get("skill", "")), stage.skill_anchor(true), 1, player_p)
		if enemy_p > 0.0 and enemy_p < 1.0:
			_draw_skill(str(stage.enemy_card.get("skill", "")), stage.skill_anchor(false), -1, enemy_p)
	# --- fase benturan ---
	if stage.elapsed >= clash_at:
		var q: float = clampf((stage.elapsed - clash_at) / T_CLASH, 0.0, 1.0)
		var mid := Vector2(w * 0.5, h * 0.60)
		if q < 0.55:
			draw_rect(Rect2(Vector2.ZERO, host.size), Color(COLORS.white, 0.30 * (1.0 - q / 0.55)))
		var core: float = maxf(0.0, 1.0 - q * 2.0)
		if core > 0.0:
			draw_circle(mid, 26.0 + 20.0 * core, Color(COLORS.white, 0.95 * core))
			draw_circle(mid, 48.0 + 34.0 * core, Color(COLORS.amber, 0.45 * core))
			draw_circle(mid, 11.0 + 9.0 * core, Color(COLORS.white, core))
		var contact_alpha: float = maxf(0.0, 1.0 - q * 1.3)
		if contact_alpha > 0.0:
			draw_line(Vector2(w * 0.40, h * 0.60), Vector2(w * 0.60, h * 0.60), Color(COLORS.white, contact_alpha), 7.0)
			draw_line(Vector2(w * 0.40, h * 0.60), Vector2(w * 0.60, h * 0.60), Color(COLORS.cyan, contact_alpha), 2.5)
		# Ring tumbuh ke samping lebih cepat daripada ke bawah agar tidak
		# terpotong tepi panggung yang pendek.
		for ring in 2:
			var rq: float = clampf(q * 1.3 - ring * 0.18, 0.0, 1.0)
			if rq > 0.0:
				var ring_center := Vector2(mid.x, minf(mid.y, h - 40.0))
				_ellipse(ring_center, Vector2(24.0 + rq * minf(190.0, w * 0.17), 24.0 + rq * minf(120.0, h * 0.30)), Color(COLORS.white, (1.0 - rq) * 0.7), false, 3.0)
		for i in 12:
			var angle := TAU * float(i) / 12.0
			var start: Vector2 = mid + Vector2(cos(angle), sin(angle) * 0.55) * (24.0 + q * 55.0)
			var end: Vector2 = mid + Vector2(cos(angle), sin(angle) * 0.55) * (70.0 + q * 180.0)
			draw_line(start, end, Color(COLORS.amber, (1.0 - q) * 0.95), 3.0)
			draw_line(start, end, Color(COLORS.white, (1.0 - q) * 0.6), 1.0)
		_draw_scores(w, h, q)


func _draw_scores(w: float, h: float, q: float) -> void:
	# q sudah selesai dipakai untuk pose; angka tetap di tempat sejak benturan.
	var alpha: float = clampf(1.0 - q * 0.4, 0.6, 1.0)
	var font := get_theme_default_font()
	var player_text := "%.1f" % stage.player_score
	var enemy_text := "%.1f" % stage.enemy_score
	var player_color: Color = COLORS.green if stage.winner == &"player" else COLORS.white
	var enemy_color: Color = COLORS.coral if stage.winner == &"enemy" else COLORS.white
	# Pojok atas: angka tidak lagi menimpa kepala robot di panggung pendek.
	var y: float = clampf(h * 0.10, 26.0, 44.0)
	var left_x: float = w * 0.16
	var right_x: float = w * 0.84
	# plat gelap supaya angka tetap terbaca di atas badan robot
	draw_rect(Rect2(left_x - 46, y - 22, 92, 30), Color(0.02, 0.05, 0.07, 0.72 * alpha))
	draw_rect(Rect2(right_x - 46, y - 22, 92, 30), Color(0.02, 0.05, 0.07, 0.72 * alpha))
	draw_string(font, Vector2(left_x - 40, y), player_text, HORIZONTAL_ALIGNMENT_CENTER, 80, 24, Color(COLORS.white, alpha))
	draw_string(font, Vector2(right_x - 40, y), enemy_text, HORIZONTAL_ALIGNMENT_CENTER, 80, 24, Color(COLORS.white, alpha))
	draw_string(font, Vector2(left_x - 40, y + 1), player_text, HORIZONTAL_ALIGNMENT_CENTER, 80, 24, Color(player_color, alpha * 0.85))
	draw_string(font, Vector2(right_x - 40, y + 1), enemy_text, HORIZONTAL_ALIGNMENT_CENTER, 80, 24, Color(enemy_color, alpha * 0.85))
	# cincin penanda pemenang setelah debu reda
	var ring_alpha: float = clampf((q - 0.45) * 2.2, 0.0, 1.0)
	if ring_alpha > 0.0 and stage.winner != &"draw":
		var center_x: float = stage.player_focus.x if stage.winner == &"player" else stage.enemy_focus.x
		var accent: Color = COLORS.cyan if stage.winner == &"player" else COLORS.coral
		var ring_center: Vector2 = stage.skill_anchor(stage.winner == &"player", "feet")
		_ellipse(ring_center, Vector2(58, 12), Color(accent, 0.75 * ring_alpha), false, 2.5)
		_ellipse(ring_center, Vector2(72, 15), Color(accent, 0.3 * ring_alpha), false, 1.5)


func _draw_skill(skill: String, origin: Vector2, facing: int, p: float) -> void:
	var g := skill_geometry(skill, facing > 0, p)
	var accent: Color = g.color
	var body: Vector2 = stage.skill_anchor(facing > 0, "body")
	var floor: Vector2 = stage.skill_anchor(facing > 0, "feet")
	var target: Vector2 = g.target
	var direction: Vector2 = g.direction
	var fade := sin(p * PI) * 0.35 + 0.65
	match skill:
		"overclock":
			# Miniature robot silhouettes, not generic circles: head, torso and limbs.
			for ghost in range(4, 0, -1):
				var offset := -direction * float(ghost) * (24.0 + p * 18.0)
				var center := body + offset + Vector2(0, -ghost * 3)
				var alpha := (0.34 - ghost * 0.06) * fade
				draw_circle(center + Vector2(0, -34), 11.0, Color(accent, alpha))
				draw_arc(center + Vector2(0, -34), 11.0, 0, TAU, 18, Color(accent, alpha * 1.6), 1.2)
				var silhouette := PackedVector2Array([
					center + Vector2(-14, -18), center + Vector2(14, -18), center + Vector2(18, 14),
					center + Vector2(10, 14), center + Vector2(15, 40), center + Vector2(3, 40),
					center + Vector2(0, 18), center + Vector2(-4, 40), center + Vector2(-15, 40),
					center + Vector2(-10, 14), center + Vector2(-18, 14),
				])
				draw_colored_polygon(silhouette, Color(accent, alpha))
			for row in range(6):
				var height := Vector2(0, -53 + row * 18)
				draw_line(body + height - direction * 28, body + height - direction * (83 + p * 72 + row * 6), Color(accent, 0.55 * fade), 1.5 + row % 2)
			_ellipse(body, Vector2(45, 13), Color(accent, 0.62), false, 1.6)
			for tick in range(8):
				var angle := TAU * float(tick) / 8.0 + p * TAU
				var v := Vector2(cos(angle) * 45, sin(angle) * 13)
				draw_line(body + v, body + v * 1.14, Color(accent, 0.75), 1.2)
			_ellipse(floor, Vector2(64, 12), Color(accent, 0.23))
		"bulwark":
			var grow := 0.55 + 0.45 * (1.0 - pow(1.0 - p, 3))
			var radii := Vector2(62, 82) * grow
			_ellipse(body, radii, Color(accent, 0.05 * fade))
			_ellipse(body, radii, Color(accent, 0.62 * fade), false, 2.2)
			for latitude in range(4):
				var t := -0.7 + float(latitude) * 0.47
				var width := sqrt(1.0 - t * t) * radii.x
				var latitude_arc := PackedVector2Array()
				for step in range(25):
					var a := PI * 1.05 + PI * 0.90 * float(step) / 24.0
					latitude_arc.append(body + Vector2(cos(a) * width, t * radii.y + sin(a) * width * 0.24))
				draw_polyline(latitude_arc, Color(accent, 0.42 * fade), 1.6, true)
			for longitude in [-0.8, 0.8]:
				var rib := PackedVector2Array()
				for step in range(25):
					var a := -PI * 0.5 + PI * float(step) / 24.0
					rib.append(body + Vector2(cos(a) * radii.x * longitude, sin(a) * radii.y))
				draw_polyline(rib, Color(accent, 0.38 * fade), 1.6, true)
			_ellipse(floor, Vector2(68, 13) * grow, Color(accent, 0.55 * fade), false, 2.0)

		"marksman":
			var tracer := origin.lerp(target, minf(1.0, p * 1.9))
			draw_line(origin, target, Color(accent, 0.16 * fade), 6.0, true)
			draw_line(origin, tracer, Color(accent, 0.55 * fade), 3.4, true)
			draw_line(origin, tracer, Color(accent, 0.9 * fade), 1.6, true)
			draw_line(tracer.lerp(origin, 0.15), tracer, Color(COLORS.white, 0.96), 2.6, true)
			draw_circle(tracer, 8.0, Color(accent, 0.25))
			draw_circle(tracer, 3.0, COLORS.white)
			var lock_alpha := clampf((p - 0.2) * 2.4, 0.0, 0.9)
			# Small reticle with corner brackets: reads as aim, not a shield dome.
			draw_arc(target, 19.0, 0, TAU, 32, Color(accent, lock_alpha), 1.4)
			draw_circle(target, 2.0, Color(COLORS.white, lock_alpha))
			for corner in range(4):
				var base := Vector2(1 if corner % 2 == 0 else -1, 1 if corner < 2 else -1)
				draw_line(target + base * 27, target + base * 36, Color(accent, lock_alpha), 1.8, true)
				draw_line(target + Vector2(base.x * 27, base.y * 24), target + Vector2(base.x * 27, base.y * 36), Color(accent, lock_alpha), 1.8, true)
				draw_line(target + Vector2(base.x * 24, base.y * 27), target + Vector2(base.x * 36, base.y * 27), Color(accent, lock_alpha), 1.8, true)
			_ellipse(stage.skill_target(facing > 0, "feet"), Vector2(42, 9), Color(accent, 0.2))
		"cleave":
			# Local basis mirrors the whole ribbon, not just its center. The
			# width tapers to points so the sweep reads as one blade arc.
			var tangent := Vector2(-direction.y, direction.x)
			var center := body + direction * 22
			var start_angle := -1.75 + p * 2.0
			var outer := PackedVector2Array()
			var inner := PackedVector2Array()
			var edge := PackedVector2Array()
			for step in range(49):
				var t := float(step) / 48.0
				var a := start_angle + t * 1.5
				var radius := 108.0 - t * 10.0
				var half_width := sin(t * PI) * 15.0 + 1.5
				var point := center + direction * cos(a) * radius + tangent * sin(a) * radius * 0.62
				outer.append(point + tangent * half_width)
				inner.append(point - tangent * half_width)
				edge.append(point)
			# Parallel rails avoid a self-intersecting polygon when the sweep flips.
			draw_polyline(outer, Color(accent, 0.52 * fade), 8.0, true)
			draw_polyline(inner, Color(accent, 0.34 * fade), 5.0, true)
			draw_polyline(edge, Color(accent, 0.42 * fade), 9.0, true)
			draw_polyline(edge, Color(COLORS.white, 0.9 * fade), 2.4, true)
			var tip := outer[outer.size() - 1]
			for spark in range(9):
				var a := float(spark) * TAU / 9.0
				draw_line(tip, tip + Vector2(cos(a), sin(a)) * (8 + p * 22), Color(accent, 0.7 * fade), 1.4)
			var gouge := PackedVector2Array()
			for step in range(13):
				var a := PI * 0.32 + PI * 0.36 * float(step) / 12.0
				gouge.append(floor + direction * 40 + Vector2(cos(a) * 74, sin(a) * 13))
			draw_polyline(gouge, Color(accent, 0.5 * fade), 3.0, true)

		"fortress":
			for plate in range(2, -1, -1):
				var k := 1.0 - plate * 0.15
				var center := body + direction * (24 + plate * 12) + Vector2(0, 14 - plate * 15)
				var corners := PackedVector2Array([center + Vector2(-37, -61) * k, center + Vector2(37, -67) * k, center + Vector2(47, 52) * k, center + Vector2(-44, 59) * k])
				draw_colored_polygon(corners, Color(accent, (0.1 + p * 0.08) * fade))
				corners.append(corners[0])
				draw_polyline(corners, Color(accent, (0.9 - plate * 0.22) * fade), 2.5, true)
				for rib in range(3):
					var y := -32 + rib * 29
					draw_line(center + Vector2(-27, y) * k, center + Vector2(27, y - 4) * k, Color(accent, 0.38 * fade), 1.3)
			_ellipse(floor, Vector2(59, 12), Color(accent, 0.26))
		"barrage":
			for shell in range(3):
				var local := clampf(p * 1.6 - shell * 0.22, 0.0, 1.0)
				var height := 66.0 + shell * 13.0
				var end := target + Vector2(0, shell * 8 - 8)
				var path := PackedVector2Array()
				for step in range(13):
					path.append(projectile_point(origin, end, local * float(step) / 12.0, height))
				draw_polyline(path, Color(accent, 0.28 * fade), 1.2, true)
				var point := projectile_point(origin, end, local, height)
				for trail in range(4, 0, -1):
					draw_circle(projectile_point(origin, end, maxf(0, local - trail * 0.035), height), 2.0 + (4 - trail) * 0.4, Color(accent, 0.12 + (4 - trail) * 0.065))
				draw_circle(point, lerpf(6.0, 4.0, local), COLORS.amber)
				draw_circle(point + Vector2(-1, -1), 2.0, COLORS.white)
				if local > 0.84:
					_ellipse(stage.skill_target(facing > 0, "feet"), Vector2(28 + shell * 12, 6 + shell * 3), Color(accent, 0.65 * fade), false, 2.0)
		"unbreakable":
			# Vertical aura column plus ground shockwave: no shell silhouette,
			# so it cannot be confused with the bulwark ellipsoid.
			for band in range(14):
				var t := float(band) / 13.0
				var half := lerpf(50.0, 30.0, t)
				draw_rect(Rect2(body + Vector2(-half, -128.0 + t * 150.0), Vector2(half * 2.0, 11.0)), Color(accent, (0.11 - t * 0.06) * fade))
			for rail in [Vector2(-1, 0), Vector2(1, 0)]:
				draw_line(body + rail * 46 + Vector2(0, -96), body + rail * 34 + Vector2(0, 26), Color(accent, 0.5 * fade), 1.6, true)
			for mote in range(9):
				var mt := fmod(p + float(mote) / 9.0, 1.0)
				var mx := sin(float(mote) * 2.4 + p * 3.0) * 34.0
				draw_circle(body + Vector2(mx, 26.0 - mt * 118.0), 1.8, Color(accent.lightened(0.4), 0.65 * (1.0 - mt)))
			for ring in range(2):
				var radius := 46 + ring * 26 + p * 16
				_ellipse(floor + Vector2(0, -ring * 3), Vector2(radius, radius * 0.21), Color(accent, (0.85 - ring * 0.3) * fade), false, 2.4)
			for debris in range(10):
				var a := TAU * float(debris) / 10.0 + p * 2.0
				var center := body + Vector2(cos(a) * 58, sin(a) * 21 - 34)
				var depth := 2.0 + (sin(a) + 1.0) * 1.5
				draw_colored_polygon(PackedVector2Array([center + Vector2(-depth, 0), center + Vector2(0, -depth * 1.3), center + Vector2(depth, depth), center + Vector2(-depth * 0.6, depth)]), Color(accent.lightened(0.3), 0.85))

		"demolition":
			var flight := clampf(p / 0.38, 0.0, 1.0)
			var blast := projectile_point(origin, target, flight, 36)
			if p < 0.38:
				draw_circle(blast, 9, Color(accent.darkened(0.5), 1.0))
				draw_circle(blast + Vector2(-3, -3), 3, COLORS.amber)
			else:
				var explosion := (p - 0.38) / 0.62
				var radius := 20 + sqrt(explosion) * 62
				for layer in range(6):
					var k := 1.0 - float(layer) * 0.14
					var shade := accent.lerp(COLORS.amber, float(layer) / 6.0).lerp(COLORS.white, maxf(0, float(layer) - 3) * 0.24)
					_ellipse(target + Vector2(-layer * 2, -layer * 4), Vector2(radius, radius * 0.8) * k, Color(shade, (1.0 - explosion * 0.75) * 0.23))
				for debris in range(13):
					var a := TAU * float(debris) / 13.0
					var depth := 2 + (sin(a) + 1.0) * 2.0
					var center := target + Vector2(cos(a) * radius * 1.3, sin(a) * radius * 0.65 - sin(explosion * PI) * 24)
					draw_colored_polygon(PackedVector2Array([center + Vector2(-depth, 0), center + Vector2(0, -depth), center + Vector2(depth, 1), center + Vector2(1, depth)]), Color(COLORS.amber if debris % 2 else accent, 0.85 - explosion * 0.55))
				_ellipse(stage.skill_target(facing > 0, "feet"), Vector2(40 + explosion * 45, 9 + explosion * 7), Color(accent.darkened(0.5), 0.36))


# One ellipse helper keeps every floor shape projected into the same plane.
func _ellipse(center: Vector2, radii: Vector2, color: Color, filled: bool = true, width: float = 1.0) -> void:
	var points := PackedVector2Array()
	for step in range(49):
		var a := TAU * float(step) / 48.0
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	if filled:
		draw_colored_polygon(points, color)
	else:
		draw_polyline(points, color, width, true)

