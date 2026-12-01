class_name ArenaCampuses
extends Control

const L = preload("res://scripts/locale.gd")

# Empat kompleks kampus fiktif di tepi arena. Murni latar berparalaks:
# tidak menyentuh unit, tidak menutupi HP bar, tanpa shader dan tanpa aset.
const SIMPLE_SIGNS := {"north": "CAMPUS_NORTH", "east": "CAMPUS_EAST", "south": "CAMPUS_SOUTH", "west": "CAMPUS_WEST"}
const DEPTHS := {"north": 1.0, "east": 0.72, "west": 0.66, "south": 0.35}
const ALPHAS := {
	"north": 0.86,
	"east": 0.78,
	"west": 0.90,
	"south": 0.82
}
const SILHOUETTES := {"north":"gate", "east":"dome", "west":"lab", "south":"stands"}
# Arena Neon: gedung siluet gelap dengan atap dan tepi bercahaya cyan.
const BODY := Color("3a4f8f")
const ROOF := Color("6c8cff")
const EDGE := Color("2ee6ff")
const FLOOR := Color("101a38")
const DRIFT := {"north": Vector2(0, -1), "south": Vector2(0, 1), "west": Vector2(-1, 0), "east": Vector2(1, 0)}
const MAX_DRIFT := 8.0
const MAX_SHAKE := 4.0
## Gedung gaya kampus UNISKA, fasad flat tampak depan yang seragam di empat sisi
## (atap genteng, dinding krem, jendela biru), PNG HD dari
## team_handoffs/01-campus/map-render/arena_facades.py. Bila gambar
## tidak ada, gedung prosedural lama tetap dipakai.
const ART := {
	"north": "res://assets/campus/arena_north.png",
	"east": "res://assets/campus/arena_east.png",
	"south": "res://assets/campus/arena_south.png",
	"west": "res://assets/campus/arena_west.png",
}
static var _art_cache := {}
## Rasio gambar per sisi (lebar/tinggi PNG di ART); dipakai memilih potongan
## kotak yang paling sedikit mengecilkan gedung saat menghindari kartu hero.
const ART_ASPECT := {"north": 1800.0 / 637.0, "east": 800.0 / 1166.0, "south": 2100.0 / 459.0, "west": 800.0 / 1166.0}
## Jarak minimum gedung ke kartu hero (px, ruang arena).
const CARD_CLEARANCE := 14.0
## Kotak kartu hero di posisi asalnya (ruang arena), diisi team_battle_view.
var obstacles: Array = []

var dolly := 0.0
var shake := 0.0
## Dolly halus untuk battle: naik pelan saat skill, ditahan, lalu turun pelan.
## Dulu dolly lompat 0 -> 1 -> 0 per event, jadi kampus terasa "zoom-nggak".
const DOLLY_HOLD := 0.9
const DOLLY_RATE := 7.0
var _dolly_target := 0.0
var _dolly_hold := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 1
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)


# Geometri deterministik: sumber tunggal untuk gambar dan tes.
func complexes(bounds: Vector2) -> Array:
	var w: float = maxf(0.0, bounds.x)
	var h: float = maxf(0.0, bounds.y)
	if w < 4.0 or h < 4.0:
		return [{"side":"north","sign":sign_for("north"),"rect":Rect2(),"depth":1.0,"alpha":ALPHAS.north,"silhouette":"gate","contrast":0.25}, {"side":"east","sign":sign_for("east"),"rect":Rect2(),"depth":0.72,"alpha":ALPHAS.east,"silhouette":"dome","contrast":0.22}, {"side":"south","sign":sign_for("south"),"rect":Rect2(),"depth":0.35,"alpha":ALPHAS.south,"silhouette":"stands","contrast":0.18}, {"side":"west","sign":sign_for("west"),"rect":Rect2(),"depth":0.66,"alpha":ALPHAS.west,"silhouette":"lab","contrast":0.22}]
	var result: Array = []
	var north := Rect2(w * 0.5 - w * 0.165, h * 0.012, w * 0.33, h * 0.20)
	var east := Rect2(w * 0.865, h * 0.32, w * 0.125, h * 0.32)
	var west := Rect2(w * 0.005, h * 0.29, w * 0.16, h * 0.38)
	var south := Rect2(w * 0.27, h * 0.79, w * 0.46, h * 0.19)
	for pair in [["north", north], ["east", east], ["south", south], ["west", west]]:
		pair[1] = clear_of_cards(pair[0], pair[1])
		result.append({
			"side": pair[0], "sign": sign_for(pair[0]), "rect": pair[1],
			"depth": DEPTHS[pair[0]], "alpha": ALPHAS[pair[0]],
			"silhouette": SILHOUETTES[pair[0]], "contrast": contrast_of(BODY),
			"label_anchor": Vector2(pair[1].position) + Vector2(Vector2(pair[1].size).x * 0.5, Vector2(pair[1].size).y - 4.0),
			"label_size": 14, "label_alpha": 0.96,
		})
	return result

static func luma(color: Color) -> float:
	return 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b


static func sign_for(side: String) -> String:
	# Label papan ikut bahasa aktif; key-nya tetap stabil untuk tes.
	var key: String = SIMPLE_SIGNS.get(side, "")
	if key == "":
		return ""
	return L.t(key)

# Jarak kecerahan siluet ke lantai arena; cukup terbaca, tetap di bawah unit.
static func contrast_of(body: Color) -> float:
	return absf(luma(body) - luma(FLOOR))


func set_obstacles(rects: Array) -> void:
	obstacles = rects.duplicate()
	queue_redraw()


## Kecilkan kotak gedung sampai berjarak CARD_CLEARANCE dari setiap kartu.
## Tiap kartu yang bertabrakan dicoba dipotong dari empat arah; dipilih yang
## menyisakan gambar terbesar (gambar dipasang aspect-fit, rata bawah-tengah).
func clear_of_cards(side: String, rect: Rect2) -> Rect2:
	if obstacles.is_empty() or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return rect
	var aspect: float = float(ART_ASPECT.get(side, 1.0))
	var r := rect
	for _pass in range(3):
		var changed := false
		for o in obstacles:
			if not (o is Rect2):
				continue
			var grown: Rect2 = (o as Rect2).grow(CARD_CLEARANCE)
			if not r.intersects(grown):
				continue
			var options: Array = [
				Rect2(r.position, Vector2(grown.position.x - r.position.x, r.size.y)),
				Rect2(Vector2(grown.end.x, r.position.y), Vector2(r.end.x - grown.end.x, r.size.y)),
				Rect2(r.position, Vector2(r.size.x, grown.position.y - r.position.y)),
				Rect2(Vector2(r.position.x, grown.end.y), Vector2(r.size.x, r.end.y - grown.end.y)),
			]
			var best := Rect2(r.position, Vector2.ZERO)
			var best_score := -1.0
			for c in options:
				if c.size.x <= 0.0 or c.size.y <= 0.0:
					continue
				var score: float = minf(c.size.x / aspect, c.size.y)
				if score > best_score:
					best_score = score
					best = c
			r = best
			changed = true
			if r.size.x <= 0.0 or r.size.y <= 0.0:
				return Rect2(rect.position, Vector2.ZERO)
		if not changed:
			break
	return r


func set_dolly(amount: float) -> void:
	dolly = clampf(amount, 0.0, 1.0)
	queue_redraw()


## Dorongan kamera halus (dipakai battle saat skill). set_dolly() tetap instan.
func pulse_dolly(hold := DOLLY_HOLD) -> void:
	_dolly_target = 1.0
	_dolly_hold = hold
	set_process(true)


func _process(delta: float) -> void:
	if _dolly_hold > 0.0:
		_dolly_hold -= delta
		if _dolly_hold <= 0.0:
			_dolly_target = 0.0
	var next := lerpf(dolly, _dolly_target, 1.0 - exp(-DOLLY_RATE * delta))
	if absf(next - _dolly_target) < 0.002:
		next = _dolly_target
	if not is_equal_approx(next, dolly):
		dolly = next
		queue_redraw()
	elif _dolly_hold <= 0.0 and is_equal_approx(dolly, _dolly_target):
		set_process(false)


func set_shake(amount: float) -> void:
	shake = clampf(amount, 0.0, MAX_SHAKE)
	queue_redraw()


func layer_offset(side: String) -> Vector2:
	if not DRIFT.has(side):
		return Vector2.ZERO
	return Vector2(DRIFT[side]) * MAX_DRIFT * float(DEPTHS[side]) * dolly


# Getaran deterministik untuk waktu tertentu: seek yang sama, frame yang sama.
func shake_offset(at_seconds: float) -> Vector2:
	if shake <= 0.0:
		return Vector2.ZERO
	var amplitude: float = shake * 0.5
	return Vector2(sin(at_seconds * 61.0), cos(at_seconds * 47.0)) * amplitude


func _draw() -> void:
	for block in complexes(size):
		var side: String = block.side
		var origin: Vector2 = block.rect.position + layer_offset(side)
		draw_set_transform(origin, 0.0, Vector2.ONE)
		var r := Rect2(Vector2.ZERO, block.rect.size)
		var art := art_for(side)
		if art != null:
			_draw_art(r, art, block.alpha)
		else:
			_draw_procedural(side, r, block.alpha)
		_draw_sign(r, str(block.sign), block.alpha, side)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_procedural(side: String, r: Rect2, alpha: float) -> void:
	match side:
		"north":
			_draw_hall(r, alpha)
		"east":
			_draw_dome(r, alpha)
		"south":
			_draw_tribune(r, alpha)
		_:
			_draw_classrooms(r, alpha)


## Muat PNG gedung: jalur import dulu, lalu PNG mentah (tes headless tanpa
## import). Hasil (termasuk null) di-cache per sisi.
static func art_for(side: String) -> Texture2D:
	if _art_cache.has(side):
		return _art_cache[side]
	var tex: Texture2D = null
	var path: String = ART.get(side, "")
	if path != "":
		if ResourceLoader.exists(path):
			var res = load(path)
			if res is Texture2D:
				tex = res
		if tex == null:
			var abs_path := ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(abs_path):
				var img := Image.load_from_file(abs_path)
				if img != null and not img.is_empty():
					img.generate_mipmaps()
					tex = ImageTexture.create_from_image(img)
	_art_cache[side] = tex
	return tex


## Gambar gedung utuh di dalam kotaknya: rasio dijaga, rata bawah-tengah.
func _draw_art(r: Rect2, tex: Texture2D, alpha: float) -> void:
	var tex_size := Vector2(tex.get_width(), tex.get_height())
	if tex_size.x <= 0.0 or tex_size.y <= 0.0 or r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var s: float = minf(r.size.x / tex_size.x, r.size.y / tex_size.y)
	var drawn := tex_size * s
	var pos := r.position + Vector2((r.size.x - drawn.x) * 0.5, r.size.y - drawn.y)
	draw_texture_rect(tex, Rect2(pos, drawn), false, Color(1, 1, 1, alpha))


# North: balai rektorat generik. Blok isometrik: atap miring, dinding samping
# gelap, dan pilar di depan supaya siluet terbaca sebagai bangunan, bukan kotak.
func _draw_hall(r: Rect2, alpha: float) -> void:
	var body := Color(BODY, alpha)
	var base := Rect2(r.position + Vector2(0, r.size.y * 0.46), Vector2(r.size.x, r.size.y * 0.54))
	_draw_box(base, r.size.x * 0.16, alpha, BODY)
	_draw_windows(base, r.size.x * 0.16, 2, 4, alpha)
	var tower := Rect2(r.position + Vector2(r.size.x * 0.36, r.size.y * 0.08), Vector2(r.size.x * 0.28, r.size.y * 0.70))
	_draw_box(tower, r.size.x * 0.12, alpha, BODY.lightened(0.08))
	_draw_windows(tower, r.size.x * 0.12, 3, 2, alpha)
	for x in [0.10, 0.78]:
		var pillar := Rect2(r.position + Vector2(r.size.x * x, r.size.y * 0.30), Vector2(r.size.x * 0.09, r.size.y * 0.70))
		_draw_box(pillar, r.size.x * 0.05, alpha, body.darkened(0.12))
	var lintel := Rect2(r.position + Vector2(r.size.x * 0.10, r.size.y * 0.28), Vector2(r.size.x * 0.77, r.size.y * 0.09))
	_draw_box(lintel, r.size.x * 0.05, alpha, BODY.lightened(0.16))


# West: blok laboratorium bertingkat yang mundur ke belakang.
func _draw_classrooms(r: Rect2, alpha: float) -> void:
	for i in range(3):
		var inset: float = i * r.size.x * 0.10
		var step := Rect2(r.position + Vector2(inset, r.size.y * 0.16 * i), Vector2(r.size.x - inset, r.size.y * (0.88 - 0.16 * i)))
		_draw_box(step, r.size.x * 0.14, alpha, BODY.darkened(0.05 * i))
		_draw_windows(step, r.size.x * 0.14, 2, 3, alpha)
	var antenna := Rect2(r.position + Vector2(r.size.x * 0.24, -6), Vector2(r.size.x * 0.05, 22))
	_draw_box(antenna, r.size.x * 0.03, alpha, BODY.lightened(0.2))
	draw_line(r.position + Vector2(r.size.x * 0.265, -6), r.position + Vector2(r.size.x * 0.265, -18), Color(EDGE, alpha), 2.0)


# East: drum berkubah dengan dua menara ramping.
func _draw_dome(r: Rect2, alpha: float) -> void:
	var body := Color(BODY, alpha)
	var edge := Color(EDGE, alpha * 0.95)
	var drum := Rect2(r.position + Vector2(0, r.size.y * 0.48), Vector2(r.size.x, r.size.y * 0.52))
	_draw_box(drum, r.size.x * 0.16, alpha, BODY)
	_draw_windows(drum, r.size.x * 0.16, 2, 3, alpha)
	var center := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.50)
	var radius: float = minf(r.size.x * 0.27, r.size.y * 0.30)
	var dome := PackedVector2Array()
	for i in range(19):
		var a: float = PI + PI * i / 18.0
		dome.append(center + Vector2(cos(a), sin(a)) * radius)
	draw_colored_polygon(dome, body.lightened(0.14))
	draw_polyline(dome, edge, 2.0, true)
	# Sisi kubah kanan lebih gelap: membaca sebagai bola, bukan setengah lingkaran.
	var shade := PackedVector2Array()
	for i in range(13):
		var a: float = PI * 1.5 - PI * 0.5 * i / 12.0
		shade.append(center + Vector2(cos(a), sin(a)) * radius)
	shade.append(center)
	draw_colored_polygon(shade, Color(BODY.darkened(0.22), alpha))
	for dx in [0.02, 0.86]:
		var tower := Rect2(r.position + Vector2(r.size.x * dx, r.size.y * 0.14), Vector2(r.size.x * 0.12, r.size.y * 0.86))
		_draw_box(tower, r.size.x * 0.05, alpha, BODY.darkened(0.08))
		draw_circle(tower.position + Vector2(tower.size.x * 0.5, -2), 4.0, edge)


# South: tribun rendah dekat kamera, tangga isometrik.
# Kampus 3: tribun kampus yang lebih megah, lebar, dan bertingkat
func _draw_tribune(r: Rect2, alpha: float) -> void:
	# Bayangan dasar bangunan
	var shadow := Rect2(
		r.position + Vector2(r.size.x * 0.04, r.size.y * 0.82),
		Vector2(r.size.x * 0.92, r.size.y * 0.15)
	)
	draw_rect(shadow, Color(0.0, 0.0, 0.0, alpha * 0.35), true)

	# Bangunan utama
	var base := Rect2(
		r.position + Vector2(r.size.x * 0.05, r.size.y * 0.30),
		Vector2(r.size.x * 0.90, r.size.y * 0.58)
	)
	_draw_box(base, r.size.x * 0.12, alpha, BODY.lightened(0.08))

	# Atap utama
	var roof := PackedVector2Array([
		Vector2(r.position.x, r.position.y + r.size.y * 0.30),
		Vector2(r.end.x, r.position.y + r.size.y * 0.30),
		Vector2(r.end.x - r.size.x * 0.08, r.position.y + r.size.y * 0.12),
		Vector2(r.position.x + r.size.x * 0.08, r.position.y + r.size.y * 0.12)
	])
	draw_colored_polygon(roof, Color(ROOF.lightened(0.15), alpha))
	draw_polyline(roof, Color(EDGE, alpha), 2.0, true)

	# Jendela depan
	_draw_windows(base, r.size.x * 0.12, 2, 8, alpha)

	# Pilar depan
	for i in range(7):
		var x := r.position.x + r.size.x * (0.10 + i * 0.12)
		var pillar := Rect2(
			Vector2(x, r.position.y + r.size.y * 0.36),
			Vector2(r.size.x * 0.035, r.size.y * 0.48)
		)
		draw_rect(pillar, Color("d9e4ff", alpha), true)
		draw_rect(pillar, Color(EDGE, alpha * 0.8), false, 1.0)

	# Tangga depan
	for i in range(3):
		var step := Rect2(
			r.position + Vector2(r.size.x * 0.25, r.size.y * (0.78 + i * 0.045)),
			Vector2(r.size.x * 0.50, r.size.y * 0.045)
		)
		draw_rect(step, Color(ROOF.lightened(0.12), alpha), true)
		draw_rect(step, Color(EDGE, alpha * 0.7), false, 1.0)

	# Garis dekorasi fasad
	for i in range(5):
		var y := r.position.y + r.size.y * (0.45 + i * 0.07)
		draw_line(
			Vector2(r.position.x + r.size.x * 0.08, y),
			Vector2(r.end.x - r.size.x * 0.08, y),
			Color(EDGE, alpha * 0.35),
			1.0
		)

	# Pagar depan
	var fence_y := r.position.y + r.size.y * 0.96
	draw_line(
		Vector2(r.position.x, fence_y),
		Vector2(r.end.x, fence_y),
		Color(EDGE, alpha * 0.85),
		2.0
	)


# Blok isometrik sederhana: bayangan tanah, muka depan, atap miring, sisi gelap.
# Semua tergambar di dalam rect supaya geometri tetap terkurung viewport.
func _draw_box(r: Rect2, depth: float, alpha: float, body: Color) -> void:
	var d: float = clampf(depth, 1.0, minf(r.size.x, r.size.y) * 0.35)
	var edge := Color(EDGE, alpha * 0.9)
	draw_colored_polygon(PackedVector2Array([
		Vector2(r.position.x + r.size.x * 0.05, r.end.y - 1.0),
		Vector2(r.end.x - r.size.x * 0.05, r.end.y - 1.0),
		Vector2(r.end.x - r.size.x * 0.14, r.end.y + 4.0),
		Vector2(r.position.x + r.size.x * 0.14, r.end.y + 4.0),
	]), Color(0.0, 0.0, 0.0, alpha * 0.32))
	var front := PackedVector2Array([
		Vector2(r.position.x, r.position.y + d),
		Vector2(r.end.x - d * 0.55, r.position.y + d),
		Vector2(r.end.x - d * 0.55, r.end.y),
		Vector2(r.position.x, r.end.y),
	])
	var roof := PackedVector2Array([
		Vector2(r.position.x + d * 0.55, r.position.y),
		Vector2(r.end.x, r.position.y),
		Vector2(r.end.x - d * 0.55, r.position.y + d),
		Vector2(r.position.x, r.position.y + d),
	])
	var side := PackedVector2Array([
		Vector2(r.end.x - d * 0.55, r.position.y + d),
		Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y - d),
		Vector2(r.end.x - d * 0.55, r.end.y),
	])
	draw_colored_polygon(front, Color(body, alpha))
	draw_colored_polygon(roof, Color(ROOF, alpha))
	draw_colored_polygon(side, Color(body.darkened(0.52), alpha))
	draw_polyline(front, edge, 1.5, true)
	draw_polyline(roof, edge, 1.5, true)
	draw_polyline(side, edge, 1.5, true)


func _draw_windows(r: Rect2, depth: float, rows: int, cols: int, alpha: float) -> void:
	var d: float = clampf(depth, 1.0, minf(r.size.x, r.size.y) * 0.35)
	var front_w: float = r.size.x - d * 0.55
	var front_h: float = r.size.y - d
	if front_w <= 4.0 or front_h <= 4.0:
		return
	var win := Color(1.0, 0.86, 0.35, alpha * 0.85)
	for row in range(rows):
		for col in range(cols):
			var w: float = front_w / float(cols + 1) * 0.46
			var h: float = front_h / float(rows + 1) * 0.34
			var pos := Vector2(
				r.position.x + front_w * (float(col) + 0.77) / float(cols + 1) - w * 0.5,
				r.position.y + d + front_h * (float(row) + 0.72) / float(rows + 1) - h * 0.5
			)
			draw_rect(Rect2(pos, Vector2(w, h)), win, true)


func _draw_sign(r: Rect2, text: String, alpha: float, side: String) -> void:
	var font: Font = get_theme_default_font()
	if font == null:
		return
	var sign_w: float = minf(108.0, r.size.x - 2.0)
	var plate := Rect2(Vector2((r.size.x - sign_w) * 0.5, r.size.y - 23.0), Vector2(sign_w, 22.0))
	draw_rect(plate, Color(0.015, 0.04, 0.05, 0.94), true)
	draw_rect(plate, Color(EDGE, 0.9), false, 1.0)
	draw_string(font, Vector2(plate.position.x, r.size.y - 4.0), text, HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, 14, Color(0.88, 0.96, 0.91, 0.96))
