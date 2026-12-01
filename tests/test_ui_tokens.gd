extends TestBase
## Tes F0: token desain (scripts/ui_tokens.gd). Murni data, tanpa render,
## jadi deterministik di headless.

const Tokens = preload("res://scripts/ui_tokens.gd")


func _hex(c: Color) -> String:
	return c.to_html(false)


func test_palette_matches_repo() -> void:
	eq(_hex(Tokens.BG), "0e1630", "BG tema Arena Neon")
	eq(_hex(Tokens.PANEL), "1b2547", "PANEL tema Arena Neon")
	eq(_hex(Tokens.BORDER), "2c3a6b", "BORDER tema Arena Neon")
	eq(_hex(Tokens.TEXT), "f4f7ff", "TEXT tema Arena Neon")
	eq(_hex(Tokens.MUTED), "b4c0e0", "MUTED tema Arena Neon")
	eq(_hex(Tokens.TEAL), "2ee6ff", "TEAL (cyan) tema Arena Neon")
	eq(_hex(Tokens.AMBER), "ffd23f", "AMBER (kuning) tema Arena Neon")
	eq(_hex(Tokens.CORAL), "ff5c9d", "CORAL (pink) tema Arena Neon")
	eq(_hex(Tokens.GREEN), "3ee58f", "GREEN tema Arena Neon")


func test_semantic_aliases_point_to_palette() -> void:
	check(Tokens.ACCENT.is_equal_approx(Tokens.TEAL), "ACCENT = TEAL")
	check(Tokens.FOCUS.is_equal_approx(Tokens.AMBER), "FOCUS = AMBER")
	check(Tokens.SURFACE.is_equal_approx(Tokens.PANEL), "SURFACE = PANEL")
	check(Tokens.SURFACE_ALT.is_equal_approx(Tokens.BG), "SURFACE_ALT = BG")
	check(Tokens.DANGER.is_equal_approx(Tokens.CORAL), "DANGER = CORAL")
	check(Tokens.SUCCESS.is_equal_approx(Tokens.GREEN), "SUCCESS = GREEN")


func test_spacing_scale() -> void:
	eq(Tokens.SPACING, [4, 8, 12, 16, 24], "skala jarak 4/8/12/16/24")
	eq(Tokens.space(0), 4, "space step 0")
	eq(Tokens.space(1), 8, "space step 1")
	eq(Tokens.space(2), 12, "space step 2")
	eq(Tokens.space(3), 16, "space step 3")
	eq(Tokens.space(4), 24, "space step 4")
	eq(Tokens.space(99), 24, "space clamp batas atas")
	eq(Tokens.space(-5), 4, "space clamp batas bawah")


func test_radius_scale_ascending() -> void:
	check(Tokens.RADIUS_SM > 0, "radius kecil positif")
	check(Tokens.RADIUS_MD > Tokens.RADIUS_SM, "radius sedang lebih besar")
	check(Tokens.RADIUS_LG > Tokens.RADIUS_MD, "radius besar lebih besar")
	eq(Tokens.RADIUS_SM, 5, "radius tombol sama dengan command_deck_view (5)")


func test_min_sizes_accessibility() -> void:
	eq(Tokens.MIN_TOUCH, 40, "target klik minimum 40 px")
	eq(Tokens.MIN_TOUCH_TARGET, 44, "target klik sasaran 44 px")
	eq(Tokens.MIN_BUTTON_HEIGHT, 44, "tinggi tombol minimum 44 px")
	check(Tokens.MIN_TEXT >= 12, "teks minimum >= 12 px")
	check(Tokens.MIN_FONT == Tokens.MIN_TEXT, "alias MIN_FONT mengikuti MIN_TEXT")
	check(Tokens.MIN_CONTRAST >= 4.5, "kontras minimum >= 4.5:1")


func test_motion_table_durations() -> void:
	eq(Tokens.motion_ms("hover"), 120, "hover 120 ms")
	eq(Tokens.motion_ms("press"), 80, "press 80 ms")
	eq(Tokens.motion_ms("panel"), 220, "panel 220 ms")
	eq(Tokens.motion_ms("screen"), 280, "layar 280 ms")
	eq(Tokens.motion_ms("count_up"), 600, "count-up 600 ms")
	check(Tokens.motion_ms("banner") >= 600 and Tokens.motion_ms("banner") <= 800, "banner 600-800 ms")
	check(Tokens.banner_min_seconds() <= Tokens.motion_seconds("banner"), "banner >= batas bawah")
	check(Tokens.motion_seconds("banner") <= Tokens.banner_max_seconds(), "banner <= batas atas")


func test_motion_table_easing_and_offsets() -> void:
	eq(Tokens.easing("hover"), "ease_out", "hover ease-out")
	eq(Tokens.easing("press"), "ease_in", "press ease-in")
	eq(Tokens.easing("panel"), "ease_out", "panel ease-out")
	eq(Tokens.easing("screen"), "ease_out", "layar ease-out")
	eq(Tokens.easing("banner"), "back_out", "banner back-out")
	eq(Tokens.easing("count_up"), "ease_out", "count-up ease-out")
	eq(Tokens.offset_px("panel"), 12.0, "panel geser 12 px")
	eq(Tokens.offset_px("screen"), 16.0, "layar geser 16 px")


func test_focus_style_is_gold_two_px() -> void:
	var s := Tokens.focus_style()
	check(s is StyleBoxFlat, "focus_style mengembalikan StyleBoxFlat")
	check(s.border_color.is_equal_approx(Tokens.AMBER), "garis fokus emas (AMBER)")
	eq(s.border_width_left, 2, "border fokus kiri 2 px")
	eq(s.border_width_top, 2, "border fokus atas 2 px")
	eq(s.border_width_right, 2, "border fokus kanan 2 px")
	eq(s.border_width_bottom, 2, "border fokus bawah 2 px")
	eq(s.corner_radius_top_left, Tokens.RADIUS_SM, "radius fokus ikut token")
	check(s.bg_color.a > 0.0, "latar fokus terlihat")


func test_tokens_do_not_create_nodes() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui_tokens.gd")
	check(not src.is_empty(), "sumber ui_tokens.gd terbaca")
	check(not src.contains("add_child("), "token tidak menambah node")
	check(not src.contains("class_name"), "ui_tokens tanpa class_name (preload eksplisit)")
