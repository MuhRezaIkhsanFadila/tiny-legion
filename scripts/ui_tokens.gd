extends RefCounted
## Token desain Tiny Legion (tema Arena Neon: navy gelap, cyan, pink, kuning): warna, jarak, radius, ukuran minimum, dan tabel
## durasi/easing gerak. Nilai diambil dari palet yang benar-benar dipakai di repo
## (BG eaf6ff, panel putih, border a8d5f2, teks 17384d, teal 00625e, emas fokus
## 94420a) supaya layar baru tidak terasa berasal dari game lain.
##
## Statis murni: tidak pernah membuat node, jadi aman dipanggil dari tes headless
## maupun dari SceneTree._init yang belum menjalankan frame.

# --- Warna (nilai nyata repo) ---
const BG := Color("0e1630")
const PANEL := Color("1b2547")
const BORDER := Color("2c3a6b")
const TEXT := Color("f4f7ff")
const MUTED := Color("b4c0e0")
const TEAL := Color("2ee6ff")
const AMBER := Color("ffd23f")
const CORAL := Color("ff5c9d")
const GREEN := Color("3ee58f")

# Alias semantik supaya call site baru tidak menebak peran tiap warna.
const ACCENT := Color("2ee6ff")          # = TEAL, aksi utama
const FOCUS := Color("ffd23f")           # = AMBER, garis fokus keyboard
const TEXT_ON_ACCENT := Color("0e1630")
const SURFACE := Color("1b2547")         # = PANEL
const SURFACE_ALT := Color("0e1630")     # = BG
const SURFACE_HOVER := Color("24305a")
const BORDER_STRONG := Color("2ee6ff")
const DISABLED_BG := Color("1a2140")
const DISABLED_TEXT := Color("7d8bb5")
const SUCCESS := Color("3ee58f")         # = GREEN
const WARNING := Color("ffd23f")         # = AMBER
const DANGER := Color("ff5c9d")          # = CORAL
const TEXT_MUTED := Color("b4c0e0")      # = MUTED

# --- Jarak (skala kelipatan 4) ---
const SPACE_XS := 4
const SPACE_SM := 8
const SPACE_MD := 12
const SPACE_LG := 16
const SPACE_XL := 24
const SPACING := [4, 8, 12, 16, 24]

# --- Radius ---
const RADIUS_SM := 5
const RADIUS_MD := 8
const RADIUS_LG := 14
const RADIUS_PILL := 999

# --- Ukuran minimum (aksesibilitas, PRD 4.5) ---
const MIN_TOUCH := 40            # target klik minimum (px)
const MIN_TOUCH_TARGET := 44     # target yang dituju (px)
const MIN_BUTTON_HEIGHT := 44    # alias lama: tinggi tombol sasaran
const MIN_TEXT := 12             # ukuran teks terkecil yang diizinkan
const MIN_FONT := 12             # alias lama untuk MIN_TEXT
const MIN_CONTRAST := 4.5        # rasio kontras teks normal (WCAG AA)

# --- Tabel gerak (PRD 4.5) ---
# ms = angka acuan PRD, seconds = nilai untuk Tween, easing = nama jalur,
# offset_px = jarak geser untuk helper slide (panel 12, transisi layar 16).
const MOTION := {
	"hover": {"ms": 120, "seconds": 0.12, "easing": "ease_out", "offset_px": 0},
	"press": {"ms": 80, "seconds": 0.08, "easing": "ease_in", "offset_px": 0},
	"panel": {"ms": 220, "seconds": 0.22, "easing": "ease_out", "offset_px": 12},
	"screen": {"ms": 280, "seconds": 0.28, "easing": "ease_out", "offset_px": 16},
	"banner": {"ms": 700, "seconds": 0.7, "easing": "back_out", "offset_px": 0},
	"count_up": {"ms": 600, "seconds": 0.6, "easing": "ease_out", "offset_px": 0},
}
const BANNER_MS_MIN := 600
const BANNER_MS_MAX := 800
const FOCUS_BORDER_PX := 2


## Jarak dari skala: step 0 = 4 px, step 4 = 24 px, di luar rentang di-clamp.
static func space(step: int) -> int:
	return int(SPACING[clampi(step, 0, SPACING.size() - 1)])


static func motion(key: String) -> Dictionary:
	return MOTION.get(key, MOTION["panel"])


static func motion_seconds(key: String) -> float:
	return float(motion(key).get("seconds", 0.2))


static func motion_ms(key: String) -> int:
	return int(motion(key).get("ms", 200))


static func easing(key: String) -> String:
	return str(motion(key).get("easing", "ease_out"))


static func offset_px(key: String) -> float:
	return float(motion(key).get("offset_px", 0))


static func banner_min_seconds() -> float:
	return float(BANNER_MS_MIN) / 1000.0


static func banner_max_seconds() -> float:
	return float(BANNER_MS_MAX) / 1000.0


## Gaya fokus keyboard: garis emas 2 px di atas panel putih, radius sama dengan
## stylebox tombol yang sudah dipakai (command_deck_view.gd, radius 5).
static func focus_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL
	s.border_color = FOCUS
	s.set_border_width_all(FOCUS_BORDER_PX)
	s.set_corner_radius_all(RADIUS_SM)
	s.content_margin_left = float(SPACE_SM)
	s.content_margin_right = float(SPACE_SM)
	s.content_margin_top = float(SPACE_XS)
	s.content_margin_bottom = float(SPACE_XS)
	return s
