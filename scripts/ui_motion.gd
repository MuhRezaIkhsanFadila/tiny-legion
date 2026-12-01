extends RefCounted
## Pembungkus Tween satu pintu untuk seluruh UI Tiny Legion.
##
## Aturan yang dipegang file ini:
## - "Kurangi animasi" punya satu pintu: setup(reduced_motion) -> durasi() = 0.
## - Satu tween per node: tween_for() selalu kill() tween lama pada node itu,
##   jadi layar yang dibangun ulang tidak menumpuk animasi (BUG-DUEL-01).
## - Tidak ada gerak yang memblokir input: semua helper hanya menyentuh
##   modulate/position, tidak menambah node dan tidak menunggu frame.
## - Aman bila node null, sudah dibebaskan, atau belum di dalam pohon: nilai
##   akhir di-set langsung dan helper mengembalikan null.
##
## Pemakaian:
##   var motion = Motion.new()
##   motion.setup(reduced_motion)
##   motion.fade_in(panel)
##   motion.count_up(xp_label, 0, 120, motion.durasi(Motion.Kind.COUNT_UP), "%d XP")

const Tokens = preload("res://scripts/ui_tokens.gd")

enum Kind { HOVER, PRESS, PANEL_IN, SCREEN, BANNER, COUNT_UP }

const KIND_KEYS := {
	Kind.HOVER: "hover",
	Kind.PRESS: "press",
	Kind.PANEL_IN: "panel",
	Kind.SCREEN: "screen",
	Kind.BANNER: "banner",
	Kind.COUNT_UP: "count_up",
}

const META_TWEEN := "_ui_tween"
const META_REST := "_ui_rest_pos"
const HOVER_LIFT_PX := 2.0
const PRESS_SINK_PX := 2.0

# State instance: diisi setup(), dipakai durasi()/helper animasi.
var _reduced_local := false
# State proses-global lama (main.gd memanggil static set_reduced_motion).
static var _reduced_global := false


## Satu pintu reduced_motion untuk pemakaian instance. Ikut menyetel state
## global supaya jalur statis lama dan jalur instance tidak pernah berbeda.
func setup(reduced_motion_enabled: bool = false) -> void:
	_reduced_local = reduced_motion_enabled
	_reduced_global = reduced_motion_enabled


func is_reduced() -> bool:
	return _reduced_local


## Durasi efektif untuk instance ini. 0 saat "kurangi animasi" agar perubahan
## langsung jadi tanpa gerak yang menelan input.
func durasi(kind: int = Kind.PANEL_IN) -> float:
	if _reduced_local:
		return 0.0
	return base_duration(kind)


# --- Jalur statis (kompatibilitas main.gd) ---

static func set_reduced_motion(value: bool) -> void:
	_reduced_global = value


static func is_reduced_motion() -> bool:
	return _reduced_global


static func base_duration(kind: int) -> float:
	return Tokens.motion_seconds(kind_key(kind))


static func effective_duration(kind: int) -> float:
	if _reduced_global:
		return 0.0
	return base_duration(kind)


static func kind_key(kind: int) -> String:
	return str(KIND_KEYS.get(kind, "panel"))


static func ease_for(kind: int) -> Tween.EaseType:
	match Tokens.easing(kind_key(kind)):
		"ease_in":
			return Tween.EASE_IN
		_:
			return Tween.EASE_OUT


static func trans_for(kind: int) -> Tween.TransitionType:
	match Tokens.easing(kind_key(kind)):
		"back_out":
			return Tween.TRANS_BACK
		"ease_in":
			return Tween.TRANS_QUAD
		_:
			return Tween.TRANS_SINE


# --- Satu pintu tween per node ---

## Hentikan tween lama yang tercatat pada node. Dipakai tween_for() dan juga
## tersedia statis supaya layar yang dibuang bisa membersihkan diri.
static func kill(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if not node.has_meta(META_TWEEN):
		return
	var old: Variant = node.get_meta(META_TWEEN)
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	node.remove_meta(META_TWEEN)


## Tween baru untuk node, setelah tween lama pada node itu dibunuh. Mengembalikan
## null bila node null/di luar pohon; pemanggil wajib siap dengan nilai akhir
## yang sudah di-set (semua helper di file ini melakukannya).
func tween_for(node: Node) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	kill(node)
	if not node.is_inside_tree() or node.get_tree() == null:
		return null
	var tw := node.create_tween()
	if tw == null:
		return null
	node.set_meta(META_TWEEN, tw)
	tw.finished.connect(_forget_tween.bind(node, tw), CONNECT_ONE_SHOT)
	return tw


func _forget_tween(node: Node, tw: Tween) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_meta(META_TWEEN) and node.get_meta(META_TWEEN) == tw:
		node.remove_meta(META_TWEEN)


# --- Helper gerak ---

## Fade masuk. Saat reduced atau di luar pohon, alpha langsung 1.
func fade_in(node: CanvasItem, duration: float = -1.0) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	node.modulate.a = 0.0
	var dur := _resolve(duration, Kind.PANEL_IN)
	if dur <= 0.0:
		node.modulate.a = 1.0
		return null
	var tw := tween_for(node)
	if tw == null:
		node.modulate.a = 1.0
		return null
	tw.tween_property(node, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tw


## Geser masuk dari kiri sejauh from_px menuju posisi sekarang (posisi sekarang
## dianggap posisi akhir). Saat reduced atau di luar pohon, posisi tidak berubah.
func slide_in(node: Control, from_px: float = 12.0, duration: float = -1.0) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	var rest := node.position
	node.set_meta(META_REST, rest)
	var dur := _resolve(duration, Kind.PANEL_IN)
	if dur <= 0.0:
		node.position = rest
		return null
	var tw := tween_for(node)
	if tw == null:
		node.position = rest
		return null
	node.position = rest - Vector2(from_px, 0.0)
	tw.tween_property(node, "position", rest, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tw


## Turun 2 px lalu kembali: umpan balik tekan tanpa memblokir input (tidak ada
## await, tombol tetap menerima klik berikutnya).
func press(node: Control) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	var rest := _rest_of(node)
	var dur := _resolve(-1.0, Kind.PRESS)
	if dur <= 0.0:
		node.position = rest
		return null
	var tw := tween_for(node)
	if tw == null:
		node.position = rest
		return null
	node.position = rest
	var step := dur * 0.5
	tw.tween_property(node, "position", rest + Vector2(0.0, PRESS_SINK_PX), step).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "position", rest, step).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw


## Naik 2 px saat hover/fokus, kembali ke posisi diam saat raised = false.
func hover(node: Control, raised: bool = true) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	var rest := _rest_of(node)
	var target := rest - Vector2(0.0, HOVER_LIFT_PX) if raised else rest
	var dur := _resolve(-1.0, Kind.HOVER)
	if dur <= 0.0:
		node.position = target
		return null
	var tw := tween_for(node)
	if tw == null:
		node.position = target
		return null
	tw.tween_property(node, "position", target, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return tw


## Banner misi / naik pangkat: fade masuk dengan back-out, durasi 600-800 ms
## (di-clamp ke rentang PRD). Saat reduced, langsung terlihat.
func banner(node: CanvasItem, duration: float = -1.0) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	var dur := _resolve(duration, Kind.BANNER)
	if dur <= 0.0:
		node.modulate.a = 1.0
		return null
	var tw := tween_for(node)
	if tw == null:
		node.modulate.a = 1.0
		return null
	node.modulate.a = 0.0
	tw.tween_property(node, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


## Angka berjalan dari `from` ke `to`. Saat reduced, di luar pohon, atau tanpa
## durasi: label langsung berisi nilai akhir. format memakai sintaks String
## Godot, mis. "%d" atau "Koin %d".
func count_up(label: Label, from: float, to: float, duration: float = -1.0, format: String = "%d") -> Tween:
	if label == null or not is_instance_valid(label):
		return null
	var dur := _resolve(duration, Kind.COUNT_UP)
	if dur <= 0.0:
		label.text = format_number(to, format)
		return null
	var tw := tween_for(label)
	if tw == null:
		label.text = format_number(to, format)
		return null
	label.text = format_number(from, format)
	var apply := func(value: float) -> void:
		if is_instance_valid(label):
			label.text = format_number(value, format)
	var finish := func() -> void:
		if is_instance_valid(label):
			label.text = format_number(to, format)
	tw.tween_method(apply, from, to, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.finished.connect(finish, CONNECT_ONE_SHOT)
	return tw


## Tween satu properti dengan gaya lama (main.gd). Tetap menghormati reduced dan
## memakai kill() yang sama supaya tidak ada dua jalur tween.
static func tween_to(node: CanvasItem, property: NodePath, to_value: Variant, kind: int) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	kill(node)
	var dur := effective_duration(kind)
	if dur <= 0.0 or not node.is_inside_tree() or node.get_tree() == null:
		node.set_indexed(property, to_value)
		return null
	var tween := node.create_tween()
	if tween == null:
		node.set_indexed(property, to_value)
		return null
	tween.set_trans(trans_for(kind))
	tween.set_ease(ease_for(kind))
	tween.tween_property(node, property, to_value, dur)
	node.set_meta(META_TWEEN, tween)
	return tween


static func format_number(value: float, format: String = "%d") -> String:
	var f := format if format != "" else "%d"
	var rounded := int(round(value))
	if f.contains("%d") or f.contains("%i") or f.contains("%x") or f.contains("%X"):
		return f % rounded
	if f.contains("%s"):
		return f % str(rounded)
	if f.contains("%f"):
		return f % value
	return f % rounded


# --- Util internal ---

## Durasi final sebuah helper: explicit duration bila >= 0, kalau tidak dari
## tabel. Selalu 0 saat reduced, dan banner selalu di-clamp ke 600-800 ms.
func _resolve(duration: float, kind: int) -> float:
	if _reduced_local:
		return 0.0
	var dur := base_duration(kind) if duration < 0.0 else duration
	if kind == Kind.BANNER:
		dur = clampf(dur, Tokens.banner_min_seconds(), Tokens.banner_max_seconds())
	return maxf(dur, 0.0)


## Posisi diam node. Disimpan di meta supaya hover/press berulang tidak
## menggeser node makin jauh.
func _rest_of(node: Control) -> Vector2:
	if node.has_meta(META_REST):
		return node.get_meta(META_REST)
	var rest := node.position
	node.set_meta(META_REST, rest)
	return rest
