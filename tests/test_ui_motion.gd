extends TestBase
## Tes F0: pembungkus gerak (scripts/ui_motion.gd). Tes berjalan di dalam
## SceneTree._init tanpa frame, jadi yang diuji adalah keputusan durasi, jalur
## reduced_motion, pembunuhan tween lama, dan keamanan node null/di luar pohon.

const Motion = preload("res://scripts/ui_motion.gd")
const Tokens = preload("res://scripts/ui_tokens.gd")

const EPS := 0.0001


func _approx(a: float, b: float) -> bool:
	return absf(a - b) < EPS


## Instance baru + state global dikembalikan ke normal setelah dipakai, supaya
## suite lain (main.gd memakai jalur statis) tidak terpengaruh.
func _motion(reduced: bool) -> RefCounted:
	var m = Motion.new()
	m.setup(reduced)
	return m


func _restore() -> void:
	Motion.set_reduced_motion(false)


func test_reduced_durations_are_zero() -> void:
	var m = _motion(true)
	eq(m.durasi(Motion.Kind.HOVER), 0.0, "reduced: hover 0")
	eq(m.durasi(Motion.Kind.PRESS), 0.0, "reduced: press 0")
	eq(m.durasi(Motion.Kind.PANEL_IN), 0.0, "reduced: panel 0")
	eq(m.durasi(Motion.Kind.SCREEN), 0.0, "reduced: layar 0")
	eq(m.durasi(Motion.Kind.BANNER), 0.0, "reduced: banner 0")
	eq(m.durasi(Motion.Kind.COUNT_UP), 0.0, "reduced: count-up 0")
	check(m.is_reduced(), "instance melaporkan reduced")
	_restore()


func test_normal_durations_follow_tokens() -> void:
	var m = _motion(false)
	check(_approx(m.durasi(Motion.Kind.HOVER), 0.12), "hover 120 ms")
	check(_approx(m.durasi(Motion.Kind.PRESS), 0.08), "press 80 ms")
	check(_approx(m.durasi(Motion.Kind.PANEL_IN), 0.22), "panel 220 ms")
	check(_approx(m.durasi(Motion.Kind.SCREEN), 0.28), "layar 280 ms")
	check(_approx(m.durasi(Motion.Kind.COUNT_UP), 0.6), "count-up 600 ms")
	var banner: float = m.durasi(Motion.Kind.BANNER)
	check(banner >= 0.6 and banner <= 0.8, "banner 600-800 ms")
	_restore()


func test_static_path_still_works() -> void:
	Motion.set_reduced_motion(true)
	check(Motion.is_reduced_motion(), "state global reduced")
	eq(Motion.effective_duration(Motion.Kind.PANEL_IN), 0.0, "global reduced: durasi 0")
	eq(Motion.tween_to(null, "modulate:a", 1.0, Motion.Kind.PANEL_IN), null, "tween_to(null) aman")
	Motion.set_reduced_motion(false)
	check(not Motion.is_reduced_motion(), "state global dipulihkan")
	check(_approx(Motion.effective_duration(Motion.Kind.HOVER), 0.12), "global normal: hover 120 ms")


func test_tween_for_null_is_safe() -> void:
	var m = _motion(false)
	eq(m.tween_for(null), null, "tween_for(null) mengembalikan null")
	Motion.kill(null)
	check(true, "kill(null) tidak melempar error")
	_restore()


func test_tween_for_outside_tree_is_safe() -> void:
	var m = _motion(false)
	var node := Control.new()
	eq(m.tween_for(node), null, "node di luar pohon: tidak membuat tween")
	check(not node.has_meta(Motion.META_TWEEN), "tidak ada meta tween tertinggal")
	node.free()
	_restore()


func test_tween_for_kills_previous_tween() -> void:
	var m = _motion(false)
	var node := Control.new()
	runner.root.add_child(node)
	var first := node.create_tween()
	first.tween_property(node, "modulate:a", 0.5, 2.0)
	node.set_meta(Motion.META_TWEEN, first)
	check(first.is_valid(), "tween lama hidup sebelum diganti")
	var second = m.tween_for(node)
	check(not first.is_valid(), "tween lama dibunuh oleh tween_for")
	check(not node.has_meta(Motion.META_TWEEN) or node.get_meta(Motion.META_TWEEN) != first, "meta dialihkan ke tween baru")
	if second != null:
		second.kill()
	node.free()
	_restore()


func test_fade_in_reduced_sets_alpha() -> void:
	var m = _motion(true)
	var rect := ColorRect.new()
	rect.modulate.a = 0.0
	eq(m.fade_in(rect), null, "reduced: tanpa tween")
	check(_approx(rect.modulate.a, 1.0), "reduced: alpha langsung 1")
	rect.free()
	_restore()


func test_fade_in_outside_tree_sets_alpha() -> void:
	var m = _motion(false)
	var rect := ColorRect.new()
	rect.modulate.a = 0.25
	eq(m.fade_in(rect), null, "di luar pohon: tanpa tween")
	check(_approx(rect.modulate.a, 1.0), "di luar pohon: alpha langsung 1")
	rect.free()
	_restore()


func test_slide_in_keeps_position_and_is_safe() -> void:
	var m = _motion(false)
	var rect := Control.new()
	rect.position = Vector2(10, 20)
	eq(m.slide_in(rect, 16.0), null, "di luar pohon: tanpa tween")
	eq(rect.position, Vector2(10, 20), "di luar pohon: posisi tidak bergeser")
	eq(m.slide_in(null, 16.0), null, "slide_in(null) aman")
	rect.free()
	_restore()


func test_press_and_hover_null_are_safe() -> void:
	var m = _motion(false)
	eq(m.press(null), null, "press(null) aman")
	eq(m.hover(null, true), null, "hover(null) aman")
	eq(m.banner(null), null, "banner(null) aman")
	eq(m.count_up(null, 0, 10), null, "count_up(null) aman")
	_restore()


func test_press_reduced_leaves_rest_position() -> void:
	var m = _motion(true)
	var rect := Control.new()
	rect.position = Vector2(30, 40)
	eq(m.press(rect), null, "reduced: press tanpa tween")
	eq(rect.position, Vector2(30, 40), "reduced: press tidak menggeser")
	eq(m.hover(rect, true), null, "reduced: hover tanpa tween")
	eq(rect.position, Vector2(30, 38), "reduced: hover langsung naik 2 px tanpa animasi")
	eq(m.hover(rect, false), null, "reduced: hover turun tanpa tween")
	eq(rect.position, Vector2(30, 40), "reduced: hover kembali ke posisi diam")
	rect.free()
	_restore()


func test_banner_reduced_is_visible_immediately() -> void:
	var m = _motion(true)
	var rect := ColorRect.new()
	rect.modulate.a = 0.0
	eq(m.banner(rect, 0.7), null, "reduced: banner tanpa tween")
	check(_approx(rect.modulate.a, 1.0), "reduced: banner langsung terlihat")
	rect.free()
	_restore()


func test_count_up_reduced_sets_final_value() -> void:
	var m = _motion(true)
	var label := Label.new()
	eq(m.count_up(label, 0.0, 42.0, 0.6, "Koin %d"), null, "reduced: count-up tanpa tween")
	eq(label.text, "Koin 42", "reduced: label langsung nilai akhir")
	m.count_up(label, 5.0, 7.0, -1.0)
	eq(label.text, "7", "reduced: format default %d")
	label.free()
	_restore()


func test_count_up_outside_tree_sets_final_value() -> void:
	var m = _motion(false)
	var label := Label.new()
	eq(m.count_up(label, 0.0, 120.0, 0.6, "%d XP"), null, "di luar pohon: tanpa tween")
	eq(label.text, "120 XP", "di luar pohon: label langsung nilai akhir")
	eq(Motion.format_number(3.6, "%d"), "4", "pembulatan count-up")
	label.free()
	_restore()


func test_source_has_no_node_spawning_or_wait() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui_motion.gd")
	check(not src.is_empty(), "sumber ui_motion.gd terbaca")
	check(not src.contains("add_child("), "ui_motion tidak memanggil add_child")
	check(not src.contains("await "), "ui_motion tidak memakai await")
	check(not src.contains("class_name"), "ui_motion tanpa class_name (preload eksplisit)")
	check(src.contains("kill("), "jalur kill() tween lama ada")
