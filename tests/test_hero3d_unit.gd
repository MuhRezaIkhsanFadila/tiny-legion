extends TestBase
## Tes F7 (PRD 4.7): hero mecha prosedural. Berjalan headless di
## SceneTree._init, jadi jalur animasi penuh diuji lewat force_animate +
## advance(delta) yang deterministik; jalur instan diuji apa adanya.

const UnitScript = preload("res://scripts/hero3d_unit.gd")
const CardData = preload("res://scripts/card_data.gd")


func _unit(card_id: String) -> Node3D:
	return UnitScript.for_card(CardData.get_card(card_id))


func _step(unit: Node3D, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		unit.advance(1.0 / 60.0)
		t += 1.0 / 60.0


func test_every_card_builds_with_all_pivots() -> void:
	for card in CardData.CARDS:
		var unit = UnitScript.for_card(card)
		for pivot_name in UnitScript.PIVOTS:
			check(unit.pivot(pivot_name) != null, "%s punya pivot %s" % [card.id, pivot_name])
		check(unit.get_local_aabb().size.y > 2.0, "%s tingginya wajar" % card.id)
		unit.free()


func test_archetype_follows_card_type() -> void:
	for card in CardData.CARDS:
		var unit = UnitScript.for_card(card)
		eq(unit.archetype, str(card.type), "%s arketipe = type" % card.id)
		unit.free()


func test_power_is_wider_than_speed() -> void:
	var power = _unit("hammer")
	var speed = _unit("blade")
	check(power.get_local_aabb().size.x > speed.get_local_aabb().size.x + 0.3, "POWER lebih gempal dari SPEED")
	power.free()
	speed.free()


func test_tier_three_is_taller_than_tier_one() -> void:
	var small = _unit("bot")
	var big = _unit("titan")
	check(big.height() > small.height(), "tier 3 lebih tinggi")
	small.free()
	big.free()


func test_signatures_make_same_archetype_distinct() -> void:
	var seen := {}
	for card in CardData.CARDS:
		var unit = UnitScript.for_card(card)
		var key := "%s|%s|%d" % [unit.archetype, unit.signature, unit.triangle_count]
		check(not seen.has(key), "%s tidak kembar dengan %s" % [card.id, seen.get(key, "")])
		seen[key] = card.id
		unit.free()


func test_triangle_budget() -> void:
	for card in CardData.CARDS:
		var unit = UnitScript.for_card(card)
		check(unit.triangle_count <= 1500, "%s tris %d <= 1500" % [card.id, unit.triangle_count])
		unit.free()


func test_element_sets_body_color() -> void:
	var unit = _unit("wasp")
	check(unit.body_color().is_equal_approx(UnitScript.ELEMENT_COLORS["api"][0]), "wasp = api")
	unit.set_element("es")
	check(unit.body_color().is_equal_approx(UnitScript.ELEMENT_COLORS["es"][0]), "ganti ke es")
	unit.set_element("tidak-ada")
	eq(unit.element, "es", "elemen tak dikenal diabaikan")
	unit.free()


func test_headless_attack_is_instant_and_emits_hit_frame() -> void:
	var unit = _unit("sniper")
	check(unit.is_instant(), "headless = instan")
	var hits := [0]
	var done := []
	unit.hit_frame.connect(func(): hits[0] += 1)
	unit.state_finished.connect(func(s): done.append(s))
	unit.play_state("attack")
	eq(hits[0], 1, "hit_frame terkirim sekali")
	eq(done, ["attack"], "state_finished attack")
	eq(unit.state, "idle", "kembali idle")
	unit.free()


func test_animated_attack_hits_at_quarter_second() -> void:
	var unit = _unit("guard")
	unit.force_animate = true
	var hit_time := [-1.0]
	var clock := [0.0]
	unit.hit_frame.connect(func(): hit_time[0] = clock[0])
	unit.play_state("attack")
	for i in 40:
		unit.advance(1.0 / 60.0)
		clock[0] += 1.0 / 60.0
	check(hit_time[0] >= 0.24 and hit_time[0] <= 0.28, "hit_frame di ~0.25s (got %.3f)" % hit_time[0])
	eq(unit.state, "idle", "attack selesai -> idle")
	unit.free()


func test_melee_attack_swings_right_arm_forward() -> void:
	var unit = _unit("hammer")
	check(not unit.is_ranged(), "hammer = jarak dekat")
	unit.force_animate = true
	unit.play_state("attack")
	_step(unit, 0.22)
	check(unit.arm_r.rotation.x < -0.8, "lengan kanan terayun ke depan")
	unit.free()


func test_ranged_attack_recoils_with_muzzle_flash() -> void:
	var unit = _unit("bot")
	check(unit.is_ranged(), "bot (cannon) = jarak jauh")
	unit.force_animate = true
	unit.play_state("attack")
	_step(unit, 0.25)
	check(unit.arm_r.rotation.x > -0.4, "senjata tidak menghadap ke atas")
	check(unit.body.position.z < -0.03, "badan tersentak mundur")
	check(unit.skill_fx_count() == 1, "kilat moncong muncul")
	_step(unit, 0.4)
	eq(unit.skill_fx_count(), 0, "kilat dibersihkan setelah serang")
	unit.free()


func test_marksman_beam_points_forward() -> void:
	var unit = _unit("sniper")
	unit.force_animate = true
	unit.play_skill()
	_step(unit, 0.5)
	var dir: Vector3 = unit._aim_dir()
	check(dir.z > 0.9, "sinar mengarah ke depan (z=%.2f)" % dir.z)
	unit.free()


func test_hit_flashes_then_recovers() -> void:
	var unit = _unit("racer")
	unit.force_animate = true
	unit.play_state("hit")
	_step(unit, 0.08)
	var mat: StandardMaterial3D = unit._shell[0]
	check(mat.emission_enabled and mat.emission_energy_multiplier > 0.1, "flash elemen menyala")
	_step(unit, 0.4)
	eq(unit.state, "idle", "hit selesai -> idle")
	check(not mat.emission_enabled, "flash padam")
	unit.free()


func test_death_topples_fades_and_revives() -> void:
	var unit = _unit("titan")
	unit.force_animate = true
	unit.play_state("death")
	_step(unit, 0.8)
	check(unit.is_dead(), "mati")
	check(unit.body.rotation.z > 1.3, "rebah")
	var mat: StandardMaterial3D = unit._m.body
	check(mat.albedo_color.a < 0.3 and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "memudar")
	unit.play_state("idle")
	check(not unit.is_dead(), "bangun lagi")
	check(is_equal_approx(mat.albedo_color.a, 1.0) and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, "opak lagi")
	unit.free()


func test_headless_death_lands_final_pose() -> void:
	var unit = _unit("drone")
	unit.play_state("death")
	check(unit.is_dead() and unit.body.rotation.z > 1.4, "instan: pose akhir mati")
	unit.free()


func test_reduced_motion_is_instant_even_when_drawn() -> void:
	var unit = _unit("bomber")
	unit.reduced_motion = true
	check(unit.is_instant(), "reduced motion = instan")
	unit.free()


func test_unknown_state_is_ignored() -> void:
	var unit = _unit("hammer")
	unit.play_state("dance")
	eq(unit.state, "idle", "state asing tidak mengubah apa pun")
	unit.free()


func test_every_card_skill_animates_hits_once_and_cleans_up() -> void:
	for card in CardData.CARDS:
		var unit = UnitScript.for_card(card)
		unit.force_animate = true
		var hits := [0]
		var done := []
		unit.hit_frame.connect(func(): hits[0] += 1)
		unit.state_finished.connect(func(s): done.append(s))
		unit.play_skill()
		eq(unit.active_skill, str(card.skill), "%s memakai skill kartunya" % card.id)
		_step(unit, 1.0)
		eq(hits[0], 1, "%s hit_frame sekali" % card.id)
		eq(done, ["skill"], "%s skill selesai" % card.id)
		eq(unit.state, "idle", "%s kembali idle" % card.id)
		eq(unit.skill_fx_count(), 0, "%s efek skill dibersihkan" % card.id)
		check(unit.body.scale.is_equal_approx(Vector3.ONE * float(UnitScript.TIER_SCALE[unit.tier])), "%s skala badan pulih" % card.id)
		unit.free()


func test_skill_fx_appear_mid_cast() -> void:
	for pair in [["drone", "overclock"], ["bot", "bulwark"], ["sniper", "marksman"], ["guard", "fortress"], ["bomber", "demolition"]]:
		var unit = _unit(pair[0])
		unit.force_animate = true
		unit.play_skill()
		_step(unit, 0.2)
		check(unit.skill_fx_count() > 0, "%s (%s) memunculkan efek 3D" % pair)
		unit.free()


func test_skill_hit_frame_matches_timing_table() -> void:
	for skill_name in UnitScript.SKILL_TIMING.keys():
		var unit = _unit("guard")
		unit.force_animate = true
		var clock := [0.0]
		var hit_at := [-1.0]
		unit.hit_frame.connect(func(): hit_at[0] = clock[0])
		unit.play_skill(skill_name)
		for i in 70:
			unit.advance(1.0 / 60.0)
			clock[0] += 1.0 / 60.0
		var expected: float = UnitScript.SKILL_TIMING[skill_name][1]
		check(absf(hit_at[0] - expected) <= 0.03, "%s hit di %.2fs (dapat %.3f)" % [skill_name, expected, hit_at[0]])
		unit.free()


func test_overclock_spins_and_glows() -> void:
	var unit = _unit("wasp")
	unit.force_animate = true
	unit.play_skill()
	_step(unit, 0.3)
	check(unit.body.rotation.y > 2.0, "badan berputar")
	check(unit._shell[0].emission_enabled, "armor menyala")
	unit.free()


func test_headless_skill_is_instant() -> void:
	var unit = _unit("titan")
	var hits := [0]
	var done := []
	unit.hit_frame.connect(func(): hits[0] += 1)
	unit.state_finished.connect(func(s): done.append(s))
	unit.play_skill()
	eq(hits[0], 1, "hit_frame instan")
	eq(done, ["skill"], "selesai instan")
	eq(unit.skill_fx_count(), 0, "tanpa efek tersisa")
	unit.free()


func test_unknown_skill_falls_back_to_attack() -> void:
	var unit = _unit("bot")
	var done := []
	unit.state_finished.connect(func(s): done.append(s))
	unit.play_skill("tari_robot")
	eq(done, ["attack"], "skill asing = serangan biasa")
	unit.free()


func test_dead_unit_does_not_cast_and_death_clears_fx() -> void:
	var unit = _unit("artillery")
	unit.force_animate = true
	unit.play_skill()
	_step(unit, 0.2)
	check(unit.skill_fx_count() > 0, "efek muncul")
	unit.play_state("death")
	eq(unit.skill_fx_count(), 0, "mati membersihkan efek")
	unit.play_skill()
	eq(unit.state, "death", "robot rebah tidak cast")
	unit.free()


func test_hitstop_freezes_attacker_on_impact() -> void:
	var unit = _unit("hammer")
	unit.force_animate = true
	var hit := [false]
	unit.hit_frame.connect(func(): hit[0] = true)
	unit.play_state("attack")
	while not hit[0]:
		unit.advance(1.0 / 60.0)
	var frozen: float = unit.arm_r.rotation.x
	unit.advance(0.03)
	check(is_equal_approx(unit.arm_r.rotation.x, frozen), "pose beku selama hit-stop")
	_step(unit, 0.6)
	eq(unit.state, "idle", "lanjut lalu selesai setelah hit-stop")
	unit.free()


func test_melee_winds_up_before_strike() -> void:
	var unit = _unit("blade")
	unit.force_animate = true
	unit.play_state("attack")
	_step(unit, 0.08)
	check(unit.arm_r.rotation.x > 0.1, "ancang-ancang: lengan ditarik ke belakang dulu")
	unit.free()


func test_time_scale_speeds_up_animation() -> void:
	var slow = _unit("guard")
	var fast = _unit("guard")
	slow.force_animate = true
	fast.force_animate = true
	fast.time_scale = 2.0
	slow.play_state("attack")
	fast.play_state("attack")
	_step(slow, 0.3)
	_step(fast, 0.3)
	eq(fast.state, "idle", "2x selesai dalam 0.3 s")
	eq(slow.state, "attack", "1x masih menyerang")
	slow.free()
	fast.free()


func test_hit_uses_attacker_color_squash_and_sparks() -> void:
	var unit = _unit("guard")
	unit.force_animate = true
	var fire: Color = UnitScript.ELEMENT_COLORS["api"][2]
	unit.play_hit(fire)
	_step(unit, 0.04)
	var mat: StandardMaterial3D = unit._shell[0]
	check(mat.emission.is_equal_approx(fire), "kilat warna penyerang (api)")
	check(unit.body.scale.y < float(UnitScript.TIER_SCALE[unit.tier]) - 0.02, "badan penyok saat terkena")
	check(unit.find_child("SkillFx_sparks", false, false) != null, "percikan muncul")
	_step(unit, 0.4)
	eq(unit.skill_fx_count(), 0, "percikan dibersihkan")
	unit.free()


func test_plain_hit_falls_back_to_own_glow() -> void:
	var unit = _unit("drone")
	unit.force_animate = true
	unit.play_state("hit")
	_step(unit, 0.04)
	check(unit._shell[0].emission.is_equal_approx(unit.glow_color()), "tanpa warna penyerang = glow sendiri")
	unit.free()
