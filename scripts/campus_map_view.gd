extends Control

## Peta kampus ilustrasi (gaya kampus UNISKA Banjarmasin): gedung berkeliling
## beratap genteng, halaman tengah dengan lapangan, masjid di pojok barat daya.
## Gambar 4K dirender di luar Godot (tools/campus_map/render_campus.py);
## kartu misi diletakkan di atas gedungnya dan dihubungkan pin + garis.

const ART_PATH := "res://assets/campus/uniska_campus_map.png"
const ART_SIZE := Vector2(3840, 1600)
## Posisi pin per lokasi misi, ternormalisasi ke ukuran gambar penuh.
## Sumber: anchors.json keluaran render_campus.py. Ubah bersama gambarnya.
const ANCHORS := {
	"Hukum": Vector2(0.5265, 0.1444),
	"FISIP": Vector2(0.2987, 0.3611),
	"Studi Islam": Vector2(0.7013, 0.5836),
	"FTI": Vector2(0.4124, 0.7426),
	"Lapangan Utama": Vector2(0.5, 0.5312),
}
const LANDMARK_MASJID := Vector2(0.2754, 0.7297)
## Arah kartu dari pin: kartu tidak menutupi gedungnya sendiri.
const CARD_SIDE := {
	"Hukum": Vector2(1, 0.35),
	"FISIP": Vector2(-1, 0),
	"Studi Islam": Vector2(1, 0),
	"FTI": Vector2(1, 0),
	"Lapangan Utama": Vector2(0, -1),
}
const CARD_GAP := 16.0
const EDGE_PAD := 8.0

static var _cached: Texture2D
static var _cache_tried := false

var _markers: Array = []  # {location, card, color}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	if not resized.is_connected(_relayout):
		resized.connect(_relayout)
	_relayout()


## Muat gambar peta. Jalur import biasa dulu; bila belum di-import (mis. tes
## headless tanpa editor), baca PNG langsung. Null bila tidak ada sama sekali.
static func art_texture() -> Texture2D:
	if _cache_tried:
		return _cached
	_cache_tried = true
	if ResourceLoader.exists(ART_PATH):
		var res = load(ART_PATH)
		if res is Texture2D:
			_cached = res
			return _cached
	var abs_path := ProjectSettings.globalize_path(ART_PATH)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			_cached = ImageTexture.create_from_image(img)
	return _cached


static func has_anchor(location: String) -> bool:
	return ANCHORS.has(location)


## Pasang kartu misi di atas peta. Kartu menjadi anak view ini.
func add_marker(location: String, card: Control, color: Color) -> void:
	if card.get_parent() == null:
		add_child(card)
	_markers.append({"location": location, "card": card, "color": color})
	if not card.minimum_size_changed.is_connected(_relayout):
		card.minimum_size_changed.connect(_relayout)
	_relayout()


## Kotak gambar setelah "cover": mengisi view penuh, dipotong rata tengah.
func art_rect() -> Rect2:
	var view := size
	if view.x <= 0.0 or view.y <= 0.0:
		return Rect2(Vector2.ZERO, view)
	var s: float = maxf(view.x / ART_SIZE.x, view.y / ART_SIZE.y)
	var drawn := ART_SIZE * s
	return Rect2((view - drawn) * 0.5, drawn)


func pin_position(location: String) -> Vector2:
	var r := art_rect()
	var n: Vector2 = ANCHORS.get(location, Vector2(0.5, 0.5))
	return r.position + r.size * n


func _relayout() -> void:
	var bounds := Rect2(Vector2.ONE * EDGE_PAD, size - Vector2.ONE * EDGE_PAD * 2.0)
	for m in _markers:
		var card: Control = m.card
		if not is_instance_valid(card):
			continue
		var card_size: Vector2 = card.get_combined_minimum_size()
		card.size = card_size
		var pin := pin_position(str(m.location))
		var side: Vector2 = CARD_SIDE.get(str(m.location), Vector2.ZERO)
		var center := pin + Vector2(side.x * (card_size.x * 0.5 + CARD_GAP), side.y * (card_size.y * 0.5 + CARD_GAP))
		var pos := center - card_size * 0.5
		if bounds.size.x > card_size.x and bounds.size.y > card_size.y:
			pos.x = clampf(pos.x, bounds.position.x, bounds.end.x - card_size.x)
			pos.y = clampf(pos.y, bounds.position.y, bounds.end.y - card_size.y)
		card.position = pos
	queue_redraw()


func _draw() -> void:
	var r := art_rect()
	var tex := art_texture()
	if tex != null:
		draw_texture_rect(tex, r, false)
	else:
		_draw_fallback(r)
	# Gelapkan tepi tipis supaya kartu dan teks tetap kontras.
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.10, 0.18), true)
	_draw_masjid_mark(r)
	for m in _markers:
		var card: Control = m.card
		if not is_instance_valid(card):
			continue
		var pin := pin_position(str(m.location))
		var col: Color = m.color
		var card_rect := Rect2(card.position, card.size)
		if not card_rect.grow(-2.0).has_point(pin):
			var target := Vector2(clampf(pin.x, card_rect.position.x, card_rect.end.x), clampf(pin.y, card_rect.position.y, card_rect.end.y))
			draw_line(pin, target, Color(0, 0, 0, 0.55), 4.0, true)
			draw_line(pin, target, col, 2.0, true)
		draw_circle(pin, 9.0, Color(0, 0, 0, 0.55))
		draw_circle(pin, 7.0, Color("f4f7ff"))
		draw_circle(pin, 4.5, col)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.18, 0.9, 1.0, 0.45), false, 1.0)


func _draw_masjid_mark(r: Rect2) -> void:
	var p := r.position + r.size * LANDMARK_MASJID
	draw_circle(p, 5.0, Color(0, 0, 0, 0.45))
	draw_circle(p, 3.5, Color("ffd23f"))


## Tanpa gambar: denah sederhana gaya sama (halaman + empat sayap genteng).
func _draw_fallback(r: Rect2) -> void:
	draw_rect(r, Color("6f7f58"), true)
	var court := Rect2(r.position + r.size * Vector2(0.33, 0.22), r.size * Vector2(0.34, 0.52))
	draw_rect(court.grow(r.size.y * 0.09), Color("b9553a"), true)
	draw_rect(court, Color("a7a196"), true)
	var field := Rect2(court.position + court.size * Vector2(0.33, 0.38), court.size * Vector2(0.34, 0.26))
	draw_rect(field, Color("3f8f63"), true)
	draw_rect(field, Color(1, 1, 1, 0.8), false, 1.5)
