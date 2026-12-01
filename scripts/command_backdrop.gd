class_name CommandBackdrop
extends Control

# Latar "command deck" prosedural: gradien premium, glow sudut, grid tipis,
# scanline, dan bracket sudut. Murni visual: tidak menyimpan state gameplay.
# mouse_filter IGNORE supaya seluruh klik lolos ke layar di atasnya.
#
# Dua lapis, supaya latar bisa hidup tanpa membakar fill rate tiap frame:
#   - parent            : isi statis (gradien, glow, hatch, scanline, bracket).
#                         Hanya di-redraw saat ukuran berubah.
#   - MotionLayer (anak): grid berparalaks, vignette bernapas, siluet kampus,
#                         pita scan. Kanvas kecil, di-redraw dari `elapsed`.
#
# Semua gerak adalah fungsi murni dari `elapsed` (bukan Time.now di _draw),
# jadi tes bisa men-seek lewat set_elapsed(t) dan hasilnya deterministik.

const PALETTE := {
	"void": Color("0e1630"), "deep": Color("16224a"), "panel": Color("1b2547"),
	"ink": Color("f4f7ff"), "muted": Color("b4c0e0"), "dim": Color("8a9ac6"),
	"teal": Color("2ee6ff"), "gold": Color("ffd23f"), "coral": Color("ff3d8b"),
	"blue": Color("6c8cff"), "line": Color("2c3a6b"),
}

const GRID_STEP := 64.0
const HATCH_ALPHA := 0.05

# Kontrak gerak (dikunci tests/test_menu_motion.gd).
const PARALLAX_PX_PER_SEC := 0.1      # 6 px per menit
const PARALLAX_MAX := 4096.0          # batas offset mentah
const SCAN_PERIOD := 8.0              # satu pita turun tiap 8 detik
const SCAN_ALPHA_MAX := 0.08
const SCAN_BAND_HEIGHT := 86.0
const VIGNETTE_PERIOD := 6.0
const VIGNETTE_MIN := 0.25
const VIGNETTE_MAX := 0.32
# Siluet kampus hanya menempati pita dasar; di atas garis ini wajib bersih.
const CAMPUS_BAND_TOP := 560.0


# Lapis gerak. Perintah gambar dijalankan pada CanvasItem ini sendiri lewat
# paint_motion(host), jadi parent tidak perlu di-redraw tiap frame.
class MotionLayer extends Control:
	var host = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_mode = Control.FOCUS_NONE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if host != null:
			host.paint_motion(self)


var elapsed := 0.0
var motion_enabled := false

var _motion: Control
# Bentuk siluet kampus di-cache di _init, dalam ruang satuan (x/y 0..1).
var _silhouettes: Array[PackedVector2Array] = []
var _silhouette_windows: Array[PackedVector2Array] = []
var _silhouette_sizes: Array[Vector2] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_silhouettes()
	motion_enabled = DisplayServer.get_name() != "headless"
	_motion = MotionLayer.new()
	_motion.name = "BackdropMotion"
	_motion.host = self
	add_child(_motion)
	set_process(motion_enabled)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)
	queue_redraw()
	queue_motion_redraw()


func _process(delta: float) -> void:
	if not motion_enabled:
		return
	elapsed += maxf(0.0, delta)
	queue_motion_redraw()


# --- kontrak waktu -------------------------------------------------------

func set_elapsed(value: float) -> void:
	elapsed = maxf(0.0, value)
	queue_motion_redraw()


func set_motion_enabled(enabled: bool) -> void:
	motion_enabled = enabled
	set_process(enabled)
	queue_motion_redraw()


func queue_motion_redraw() -> void:
	if _motion != null and is_instance_valid(_motion):
		_motion.queue_redraw()


func _at(at: float) -> float:
	return elapsed if at < 0.0 else maxf(0.0, at)


# Offset mentah (monoton, dipakai untuk hitungan): 6 px per menit.
func parallax_distance(at: float = -1.0) -> float:
	return minf(_at(at) * PARALLAX_PX_PER_SEC, PARALLAX_MAX)


# Offset yang benar-benar digeser: dibungkus satu langkah grid supaya garis
# tidak pernah meninggalkan layar.
func parallax_offset(at: float = -1.0) -> float:
	return fposmod(parallax_distance(at), GRID_STEP)


# 0..1, satu putaran tiap SCAN_PERIOD detik.
func scan_position(at: float = -1.0) -> float:
	return fposmod(_at(at), SCAN_PERIOD) / SCAN_PERIOD


func scan_alpha(at: float = -1.0) -> float:
	# Pita memudar di tepi atas/bawah supaya tidak "pop" saat mengulang.
	var p := scan_position(at)
	var fade := clampf(minf(p, 1.0 - p) * 5.0, 0.0, 1.0)
	return SCAN_ALPHA_MAX * fade


func vignette_alpha(at: float = -1.0) -> float:
	var wave := (sin(_at(at) * TAU / VIGNETTE_PERIOD) + 1.0) * 0.5
	return lerpf(VIGNETTE_MIN, VIGNETTE_MAX, wave)


# Batas atas pita siluet kampus: di atas garis ini layar wajib bersih.
func campus_band_top(height: float = -1.0) -> float:
	var h: float = size.y if height < 0.0 else height
	return minf(CAMPUS_BAND_TOP, h - 48.0)


# --- lapis statis --------------------------------------------------------

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 2.0 or h < 2.0:
		return
	_draw_gradient(w, h)
	_draw_glows(w, h)
	_draw_hatch(w, h)
	_draw_scanlines(w, h)
	_draw_corners(w, h)


func _draw_gradient(w: float, h: float) -> void:
	var top := Color("0a1028")
	var mid := Color("16224a")
	var bottom := Color("0b1330")
	# Tiga pita supaya gradien terbaca tanpa shader.
	var bands := 24
	for i in range(bands):
		var t0 := float(i) / float(bands)
		var t1 := float(i + 1) / float(bands)
		var color: Color = top.lerp(mid, minf(1.0, t0 * 2.0)) if t0 < 0.5 else mid.lerp(bottom, (t0 - 0.5) * 2.0)
		draw_rect(Rect2(0, t0 * h, w, (t1 - t0) * h + 1.0), color, true)
	# Vignette vertikal dasar: tepi atas/bawah lebih gelap. Napas vignette
	# hidup ditambahkan lapis gerak, jadi pita statis ini sengaja tipis.
	draw_rect(Rect2(0, 0, w, h * 0.18), Color(0, 0, 0, 0.14), true)
	draw_rect(Rect2(0, h * 0.82, w, h * 0.18), Color(0, 0, 0, 0.18), true)
	var top_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	var top_cols := PackedColorArray([
		Color(0.07, 0.17, 0.20, 0.55), Color(0.03, 0.09, 0.11, 0.0),
		Color(0.01, 0.03, 0.05, 0.20), Color(0.02, 0.05, 0.07, 0.10),
	])
	draw_polygon(top_pts, top_cols)


func _draw_glows(w: float, h: float) -> void:
	_radial(Vector2(w * 0.10, h * 0.02), maxf(180.0, w * 0.34), PALETTE.teal, 0.045)
	_radial(Vector2(w * 0.94, h * 0.04), maxf(160.0, w * 0.30), PALETTE.gold, 0.035)
	_radial(Vector2(w * 0.50, h * 0.46), maxf(220.0, w * 0.42), PALETTE.blue, 0.018)


func _radial(center: Vector2, radius: float, color: Color, strength: float) -> void:
	var rings := 14
	for i in range(rings):
		var t := float(i) / float(rings)
		var r := radius * (1.0 - t)
		draw_circle(center, r, Color(color, strength * (1.0 - t) * 0.35), true)


func _draw_hatch(w: float, h: float) -> void:
	# Aksen diagonal tipis di sudut kanan atas, tanda "deck" teknis.
	var color := Color(PALETTE.teal, HATCH_ALPHA)
	for i in range(9):
		var offset := float(i) * 9.0
		draw_line(Vector2(w - 120.0 + offset, 0), Vector2(w, 120.0 - offset), color, 1.0)
	var gold := Color(PALETTE.gold, 0.10)
	draw_line(Vector2(w - 34, 0), Vector2(w, 34), gold, 1.0)
	draw_line(Vector2(w - 22, 0), Vector2(w, 22), gold, 1.0)


func _draw_scanlines(w: float, h: float) -> void:
	var color := Color(0, 0, 0, 0.055)
	var y := 0.0
	while y < h:
		draw_line(Vector2(0, y), Vector2(w, y), color, 1.0)
		y += 3.0


func _draw_corners(w: float, h: float) -> void:
	var inset := 10.0
	var length := 26.0
	var color := Color(PALETTE.line.lightened(0.25), 0.85)
	var gold := Color(PALETTE.gold, 0.55)
	_bracket(Vector2(inset, inset), length, Vector2(1, 1), color)
	_bracket(Vector2(w - inset, inset), length, Vector2(-1, 1), gold)
	_bracket(Vector2(inset, h - inset), length, Vector2(1, -1), gold)
	_bracket(Vector2(w - inset, h - inset), length, Vector2(-1, -1), color)
	# Garis aksen atas, memudar ke tengah.
	draw_line(Vector2(inset, inset), Vector2(w * 0.5, inset), Color(PALETTE.teal, 0.30), 1.0)
	draw_line(Vector2(w * 0.5, inset), Vector2(w - inset, inset), Color(PALETTE.coral, 0.22), 1.0)
	# Glyph berlian kecil, pengganti logo brand pada mockup.
	var diamond := Vector2(inset + 46.0, inset + 26.0)
	draw_polyline(PackedVector2Array([diamond + Vector2(0, -6), diamond + Vector2(6, 0), diamond + Vector2(0, 6), diamond + Vector2(-6, 0), diamond + Vector2(0, -6)]), Color(PALETTE.teal, 0.45), 1.0)


func _bracket(origin: Vector2, length: float, dir: Vector2, color: Color) -> void:
	draw_line(origin, origin + Vector2(length * dir.x, 0), color, 1.5)
	draw_line(origin, origin + Vector2(0, length * dir.y), color, 1.5)


# --- lapis gerak ---------------------------------------------------------

# Dipanggil dari MotionLayer._draw(); semua perintah gambar menempel pada
# `target` (CanvasItem lapis gerak), bukan pada backdrop.
func paint_motion(target: CanvasItem) -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 2.0 or h < 2.0:
		return
	var shift := parallax_offset()
	_paint_grid(target, w, h, shift)
	_paint_vignette(target, w, h)
	_paint_campuses(target, w, h, shift)
	_paint_scan(target, w, h)


func _paint_grid(target: CanvasItem, w: float, h: float, shift: float) -> void:
	var vertical := Color(1, 1, 1, 0.020)
	var horizontal := Color(1, 1, 1, 0.016)
	var x := shift - GRID_STEP
	while x <= w + GRID_STEP:
		target.draw_line(Vector2(x, 0), Vector2(x, h), vertical, 1.0)
		x += GRID_STEP
	var y := 0.0
	while y <= h:
		target.draw_line(Vector2(0, y), Vector2(w, y), horizontal, 1.0)
		y += GRID_STEP


func _paint_vignette(target: CanvasItem, w: float, h: float) -> void:
	var strength := vignette_alpha() * 0.5
	var steps := 12
	var depth := minf(104.0, h * 0.18)
	var thickness := depth / float(steps) + 1.0
	for i in range(steps):
		var t := float(i) / float(steps)
		var alpha := strength * (1.0 - t) * (1.0 - t)
		if alpha <= 0.001:
			continue
		var inset := t * depth
		var dark := Color(0, 0, 0, alpha)
		target.draw_rect(Rect2(0, inset, w, thickness), dark, true)
		target.draw_rect(Rect2(0, h - inset - thickness, w, thickness), dark, true)
		target.draw_rect(Rect2(inset, 0, thickness, h), dark, true)
		target.draw_rect(Rect2(w - inset - thickness, 0, thickness, h), dark, true)


func _paint_campuses(target: CanvasItem, w: float, h: float, shift: float) -> void:
	if _silhouettes.is_empty():
		return
	var band_top := campus_band_top(h)
	var band_h := h - band_top
	if band_h < 32.0:
		return
	var drift := shift * 0.4
	var span := w + 320.0
	# Arena Neon: siluet kota gelap, tepi cyan, jendela kuning menyala.
	var body := Color("1c2a55")
	var rim := Color(PALETTE.teal, 0.5)
	var window_size := Vector2(0.035, 0.048)
	for i in range(_silhouettes.size()):
		var size_hint: Vector2 = _silhouette_sizes[i]
		var footprint := Vector2(size_hint.x * maxf(w / 1280.0, 0.7), band_h * size_hint.y)
		if footprint.x < 4.0 or footprint.y < 4.0:
			continue
		var base_x := fposmod(float(i) * (span / 3.4) + drift, span) - 160.0
		target.draw_set_transform(Vector2(base_x, h - footprint.y), 0.0, footprint)
		target.draw_colored_polygon(_silhouettes[i], body)
		# Rim tipis: siluet gelap butuh satu garis tepi supaya terbaca.
		target.draw_polyline(_silhouettes[i], rim, 1.0 / maxf(footprint.x, 1.0))
		for point in _silhouette_windows[i]:
			target.draw_rect(Rect2(point, window_size), Color(PALETTE.gold, 0.6), true)
	target.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _paint_scan(target: CanvasItem, w: float, h: float) -> void:
	var alpha := scan_alpha()
	if alpha <= 0.0005:
		return
	var center_y := h * scan_position()
	var half := SCAN_BAND_HEIGHT * 0.5
	var tint := Color(0.42, 0.92, 0.86)
	# Pita tidak saling menumpuk: alpha tiap lapisan tetap <= SCAN_ALPHA_MAX.
	target.draw_rect(Rect2(0, center_y - half, w, half * 0.5), Color(tint, alpha * 0.30), true)
	target.draw_rect(Rect2(0, center_y - half * 0.5, w, half * 0.5), Color(tint, alpha * 0.60), true)
	target.draw_rect(Rect2(0, center_y, w, half * 0.5), Color(tint, alpha * 0.60), true)
	target.draw_rect(Rect2(0, center_y + half * 0.5, w, half * 0.5), Color(tint, alpha * 0.30), true)
	target.draw_rect(Rect2(0, center_y - 1.0, w, 2.0), Color(tint, alpha), true)


# --- cache bentuk --------------------------------------------------------

func _build_silhouettes() -> void:
	# Empat profil kampus berbeda, ruang satuan: x 0..1, y 0..1 (1 = dasar).
	_silhouettes = [
		_poly([Vector2(0, 1), Vector2(0, 0.52), Vector2(0.18, 0.52), Vector2(0.18, 0.32),
			Vector2(0.34, 0.32), Vector2(0.34, 0.24), Vector2(0.66, 0.24), Vector2(0.66, 0.32),
			Vector2(0.82, 0.32), Vector2(0.82, 0.52), Vector2(1, 0.52), Vector2(1, 1)]),
		_poly([Vector2(0, 1), Vector2(0, 0.66), Vector2(0.22, 0.66), Vector2(0.22, 0.20),
			Vector2(0.40, 0.20), Vector2(0.46, 0.04), Vector2(0.52, 0.20), Vector2(0.74, 0.20),
			Vector2(0.74, 0.66), Vector2(1, 0.66), Vector2(1, 1)]),
		_poly([Vector2(0, 1), Vector2(0, 0.58), Vector2(0.10, 0.58), Vector2(0.10, 0.44),
			Vector2(0.32, 0.44), Vector2(0.32, 0.30), Vector2(0.56, 0.30), Vector2(0.56, 0.44),
			Vector2(0.66, 0.44), Vector2(0.66, 0.58), Vector2(1, 0.58), Vector2(1, 1)]),
		_poly([Vector2(0, 1), Vector2(0, 0.54), Vector2(0.12, 0.54), Vector2(0.18, 0.36),
			Vector2(0.34, 0.22), Vector2(0.54, 0.18), Vector2(0.72, 0.26), Vector2(0.84, 0.40),
			Vector2(0.90, 0.54), Vector2(1, 0.54), Vector2(1, 1)]),
	]
	# Jendela menyala: titik kecil di dalam badan bangunan.
	_silhouette_windows = [
		_poly([Vector2(0.08, 0.60), Vector2(0.14, 0.60), Vector2(0.42, 0.40), Vector2(0.52, 0.40),
			Vector2(0.62, 0.40), Vector2(0.76, 0.40), Vector2(0.90, 0.60)]),
		_poly([Vector2(0.28, 0.30), Vector2(0.34, 0.30), Vector2(0.60, 0.30), Vector2(0.66, 0.44),
			Vector2(0.30, 0.50)]),
		_poly([Vector2(0.14, 0.52), Vector2(0.22, 0.52), Vector2(0.38, 0.38), Vector2(0.46, 0.52)]),
		_poly([Vector2(0.22, 0.42), Vector2(0.32, 0.42), Vector2(0.44, 0.30), Vector2(0.60, 0.36)]),
	]
	_silhouette_sizes = [Vector2(250, 0.74), Vector2(120, 0.96), Vector2(210, 0.60), Vector2(180, 0.82)]


func _poly(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(point)
	return result
