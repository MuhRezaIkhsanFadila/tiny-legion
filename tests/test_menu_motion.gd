extends "res://tests/test_base.gd"

# Kontrak gerak menu (paket A): latar berparalaks dan portrait yang bernapas.
# Semua angka di sini adalah fungsi murni dari waktu yang di-seek, jadi suite
# ini sinkron: tidak ada await dan tidak perlu scene tree.

const Backdrop = preload("res://scripts/command_backdrop.gd")
const Art = preload("res://scripts/hero_art.gd")
const Data = preload("res://scripts/card_data.gd")


func test_backdrop_drift_is_zero_at_elapsed_zero() -> void:
	var backdrop = Backdrop.new()
	eq(backdrop.parallax_offset(0.0), 0.0, "grid sits at origin when elapsed is 0")
	eq(backdrop.parallax_distance(0.0), 0.0, "raw distance is 0 at elapsed 0")
	backdrop.set_elapsed(0.0)
	eq(backdrop.parallax_offset(), 0.0, "seeked clock reports the same origin")
	var motion = backdrop.get_node_or_null("BackdropMotion")
	check(motion != null, "backdrop owns a motion layer")
	if motion != null:
		eq(motion.mouse_filter, Control.MOUSE_FILTER_IGNORE, "motion layer never eats clicks")
	eq(backdrop.campus_band_top(720.0), Backdrop.CAMPUS_BAND_TOP, "campus silhouettes start at y=560")
	check(backdrop.campus_band_top(400.0) < 400.0, "short viewports keep the band inside the screen")
	var zeroed = Backdrop.new()
	zeroed.set_elapsed(-4.0)
	eq(zeroed.parallax_offset(), 0.0, "negative seek clamps to origin")
	backdrop.free()
	zeroed.free()


func test_backdrop_drift_grows_with_time_and_stays_capped() -> void:
	var backdrop = Backdrop.new()
	check(is_equal_approx(backdrop.parallax_distance(60.0), 6.0), "grid drifts 6 px per minute")
	check(backdrop.parallax_offset(10.0) > backdrop.parallax_offset(0.0), "offset advances with time")
	check(backdrop.parallax_offset(20.0) > backdrop.parallax_offset(10.0), "offset keeps advancing inside one wrap")
	var step: float = Backdrop.GRID_STEP
	for t in [0.0, 7.5, 60.0, 640.0, 3600.0, 90000.0]:
		var offset: float = backdrop.parallax_offset(t)
		check(offset >= 0.0 and offset < step, "offset wraps inside one grid step at %.1f" % t)
		var distance: float = backdrop.parallax_distance(t)
		check(distance >= 0.0 and distance <= Backdrop.PARALLAX_MAX, "raw distance stays under its cap at %.1f" % t)
		check(distance >= 0.0, "raw distance never goes backwards at %.1f" % t)
	check(is_equal_approx(backdrop.parallax_distance(90000.0), Backdrop.PARALLAX_MAX), "distance saturates at the cap")
	backdrop.free()


func test_backdrop_scan_and_vignette_stay_in_safe_range() -> void:
	var backdrop = Backdrop.new()
	for t in [0.0, 0.5, 1.0, 3.0, 7.99, 8.0, 17.3, 240.0]:
		var scan: float = backdrop.scan_alpha(t)
		check(scan >= 0.0 and scan <= Backdrop.SCAN_ALPHA_MAX + 0.0001, "scan band alpha <= 0.08 at %.2f" % t)
		var vignette: float = backdrop.vignette_alpha(t)
		check(vignette >= Backdrop.VIGNETTE_MIN - 0.0001, "vignette never brighter than 0.25 at %.2f" % t)
		check(vignette <= Backdrop.VIGNETTE_MAX + 0.0001, "vignette never darker than 0.32 at %.2f" % t)
		check(is_equal_approx(backdrop.scan_alpha(t), scan), "scan alpha is deterministic at %.2f" % t)
		check(is_equal_approx(backdrop.vignette_alpha(t), vignette), "vignette alpha is deterministic at %.2f" % t)
	check(is_equal_approx(backdrop.scan_position(0.0), 0.0), "scan starts at the top edge")
	check(is_equal_approx(backdrop.scan_position(8.0), 0.0), "scan repeats every 8 seconds")
	check(is_equal_approx(backdrop.scan_position(4.0), 0.5), "scan reaches mid screen at 4 seconds")
	check(backdrop.scan_position(2.0) > backdrop.scan_position(1.0), "scan band travels downward")
	check(is_equal_approx(backdrop.vignette_alpha(0.0), backdrop.vignette_alpha(Backdrop.VIGNETTE_PERIOD)), "vignette breathes on a 6 second period")
	check(backdrop.vignette_alpha(1.5) > backdrop.vignette_alpha(0.0), "vignette alpha actually moves")
	backdrop.free()


func test_hero_art_motion_off_keeps_minimum_and_configures_full_roster() -> void:
	var art = Art.new()
	check(not art.motion_enabled, "motion defaults off under headless")
	art.set_motion_enabled(false)
	art.custom_minimum_size = Vector2(116, 116)
	eq(Data.CARDS.size(), 12, "twelve roster cards to configure")
	for card in Data.CARDS:
		var id := str(card.id)
		art.configure(card, 1, "player")
		eq(art.custom_minimum_size, Vector2(116, 116), id + " keeps the caller minimum")
		eq(str(art.card.get("id", "")), id, id + " is configured")
		check(art.look().has("primary"), id + " resolves a portrait look")
		eq(art.idle_time, 0.0, id + " does not advance the clock with motion off")
	art.free()
	var fresh = Art.new()
	eq(fresh.custom_minimum_size, Vector2.ZERO, "motion off does not invent a minimum before configure")
	fresh.free()


func test_hero_art_phase_differs_per_uid() -> void:
	var first = Art.new()
	var second = Art.new()
	for art in [first, second]:
		art.set_motion_enabled(false)
		art.configure(Data.get_card("drone"), 1, "player")
	first.set_uid(1)
	second.set_uid(2)
	first.set_elapsed(2.0)
	second.set_elapsed(2.0)
	check(not is_equal_approx(first.phase, second.phase), "neighbouring uids get different phases")
	check(not is_equal_approx(first.bob_offset(), second.bob_offset()), "same instant, different bob per uid")
	check(absf(first.bob_offset()) <= Art.BOB_PIXELS + 0.0001, "bob stays within its 2 px amplitude")
	var repeat = Art.new()
	repeat.set_motion_enabled(false)
	repeat.configure(Data.get_card("drone"), 1, "player")
	repeat.set_uid(1)
	repeat.set_elapsed(2.0)
	check(is_equal_approx(repeat.bob_offset(), first.bob_offset()), "same uid and time reproduce the bob")
	check(is_equal_approx(repeat.blink_amount(), first.blink_amount()), "same uid and time reproduce the blink")
	first.free()
	second.free()
	repeat.free()


func test_hero_art_hover_lifts_drawing_without_touching_layout() -> void:
	var art = Art.new()
	art.set_motion_enabled(false)
	art.custom_minimum_size = Vector2(120, 120)
	art.configure(Data.get_card("guard"), 1, "player")
	art.set_elapsed(0.0)
	var rest: Vector2 = art.visual_offset()
	eq(rest.x, 0.0, "idle offset is vertical only")
	art.set_hovered(true)
	var lifted: Vector2 = art.visual_offset()
	check(is_equal_approx(lifted.y, rest.y - Art.HOVER_LIFT), "hover lifts the portrait 4 px")
	eq(art.custom_minimum_size, Vector2(120, 120), "hover keeps custom_minimum_size")
	eq(art.position, Vector2.ZERO, "hover does not move the node")
	art.set_hovered(false)
	check(art.visual_offset().is_equal_approx(rest), "leaving hover restores the idle offset")
	# Portrait tetap mengabaikan mouse supaya klik tembus ke tombol di atasnya.
	eq(art.mouse_filter, Control.MOUSE_FILTER_IGNORE, "portrait never eats clicks")
	art.free()
