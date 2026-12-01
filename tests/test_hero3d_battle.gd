extends TestBase
## Tes F7 (PRD 4.7-E): hero 3D di battle 5v5. Headless memakai HeroArt 2D,
## jadi jalur 3D dipaksa lewat force_3d. Unit headless instan: hit_frame
## terkirim sinkron, jadi urutan serang -> kena -> mati bisa diperiksa.

const TeamBattleView = preload("res://scripts/team_battle_view.gd")
const Portrait = preload("res://scripts/hero3d_portrait.gd")
const CardData = preload("res://scripts/card_data.gd")


func _entry(uid: String, id: String, row := "front") -> Dictionary:
	return {"uid": uid, "card": CardData.get_card(id), "level": 1, "stars": 1, "row": row}


func _view(events: Array, use_3d := true) -> Node:
	var view = TeamBattleView.new()
	view.force_3d = use_3d
	view.size = Vector2(1280, 620)
	view.configure([_entry("p", "hammer"), _entry("p2", "drone", "back")], [_entry("e", "wasp"), _entry("e2", "sniper", "back")], {"winner": "player", "events": events})
	return view


func _art(view: Node, uid: String) -> Control:
	return view._ui[uid].art


func test_headless_default_keeps_2d_art() -> void:
	var view = _view([], false)
	check(not _art(view, "p").has_method("play_state"), "headless tanpa force_3d tetap HeroArt")
	view.free()


func test_force_3d_builds_portraits_facing_each_other() -> void:
	var view = _view([])
	var p: Control = _art(view, "p")
	var e: Control = _art(view, "e")
	check(p.has_method("play_state") and e.has_method("play_state"), "slot memakai potret 3D")
	check(p.unit.rotation_degrees.y > 0.0 and e.unit.rotation_degrees.y < 0.0, "pemain dan lawan saling hadap")
	eq(p.unit.archetype, "power", "hammer = power")
	eq(e.unit.element, "api", "wasp = api")
	view.free()


func test_attack_event_plays_attack_then_hit() -> void:
	var view = _view([{"actor": "p", "target": "e", "kind": "attack", "damage": 6, "hp": 40, "max_hp": 60}])
	var actor_done := []
	var target_done := []
	_art(view, "p").unit.state_finished.connect(func(s): actor_done.append(s))
	_art(view, "e").unit.state_finished.connect(func(s): target_done.append(s))
	view.advance_one()
	eq(actor_done, ["attack"], "aktor menyerang")
	eq(target_done, ["hit"], "target terkena pada hit_frame")
	check(not _art(view, "e").unit.is_dead(), "target masih hidup")
	view.free()


func test_lethal_hit_waits_for_hit_frame_then_dies() -> void:
	var view = _view([{"actor": "p", "target": "e", "kind": "attack", "damage": 60, "hp": 0, "max_hp": 60}])
	var order := []
	_art(view, "p").unit.hit_frame.connect(func(): order.append("hit_frame"))
	_art(view, "e").unit.state_finished.connect(func(s): order.append("target_" + s))
	view.advance_one()
	check(_art(view, "e").unit.is_dead(), "target rebah")
	eq(order, ["hit_frame", "target_death"], "mati tepat setelah hit_frame, bukan sebelum")
	view.free()


func test_ko_event_and_skip_sync_death_pose() -> void:
	var view = _view([
		{"actor": "e", "target": "p2", "kind": "ko"},
		{"actor": "p", "target": "e2", "kind": "skill", "damage": 99, "hp": 0, "max_hp": 50},
	])
	view.skip()
	check(_art(view, "p2").unit.is_dead(), "KO -> rebah")
	check(_art(view, "e2").unit.is_dead(), "skill mematikan -> rebah")
	check(not _art(view, "p").unit.is_dead(), "yang hidup tetap berdiri")
	view.free()


func test_self_cast_skill_animates_without_target_hit() -> void:
	var view = _view([{"actor": "p", "target": "p", "kind": "skill", "damage": 0, "shield": 8}])
	var done := []
	_art(view, "p").unit.state_finished.connect(func(s): done.append(s))
	view.advance_one()
	eq(done, ["skill"], "cast skill memutar animasi skill 3D")
	view.free()


func test_portrait_hit_without_expectation_is_ignored() -> void:
	var portrait = Portrait.new()
	portrait.configure(CardData.get_card("guard"), "enemy")
	var done := []
	portrait.unit.state_finished.connect(func(s): done.append(s))
	portrait.receive_hit()
	eq(done, [], "hit liar tidak memicu animasi")
	portrait.sync_alive(false)
	check(portrait.unit.is_dead(), "sync_alive(false) merebahkan")
	portrait.sync_alive(true)
	check(not portrait.unit.is_dead(), "sync_alive(true) membangunkan")
	portrait.free()


func test_multi_target_skill_hits_every_target_once() -> void:
	# Cast lalu dua pukulan skill (pola cleave/barrage) dari aktor yang sama.
	var view = _view([
		{"actor": "p", "target": "p", "kind": "skill", "damage": 0, "skill": "cleave"},
		{"actor": "p", "target": "e", "kind": "skill", "damage": 9, "hp": 30, "max_hp": 60, "skill": "cleave"},
		{"actor": "p", "target": "e2", "kind": "skill", "damage": 9, "hp": 20, "max_hp": 50, "skill": "cleave"},
	])
	var e_done := []
	var e2_done := []
	_art(view, "e").unit.state_finished.connect(func(s): e_done.append(s))
	_art(view, "e2").unit.state_finished.connect(func(s): e2_done.append(s))
	for i in 3:
		view.advance_one()
	eq(e_done, ["hit"], "target pertama terkena sekali")
	eq(e2_done, ["hit"], "target kedua terkena sekali")
	view.free()


func test_animated_skill_shares_one_cast_across_strikes() -> void:
	var view = _view([
		{"actor": "p", "target": "p", "kind": "skill", "damage": 0, "skill": "barrage"},
		{"actor": "p", "target": "e", "kind": "skill", "damage": 5, "hp": 50, "max_hp": 60, "skill": "barrage"},
	])
	var unit = _art(view, "p").unit
	unit.force_animate = true
	_art(view, "e").unit.force_animate = true
	var casts := []
	unit.state_finished.connect(func(s): casts.append(s))
	view.advance_one()
	eq(unit.state, "skill", "cast dimulai")
	eq(unit.active_skill, "barrage", "skill aktor dipakai")
	view.advance_one()
	eq(unit.state, "skill", "pukulan kedua tidak memulai ulang cast")
	var target = _art(view, "e").unit
	var hit_seen := [false]
	target.state_finished.connect(func(s): hit_seen[0] = hit_seen[0] or s == "hit")
	for i in 90:
		unit.advance(1.0 / 60.0)
		target.advance(1.0 / 60.0)
	eq(casts, ["skill"], "satu cast utuh")
	check(hit_seen[0], "target terkena pada hit_frame skill")
	view.free()


func test_portrait_shortens_flying_fx() -> void:
	var portrait = Portrait.new()
	portrait.configure(CardData.get_card("sniper"), "player")
	check(portrait.unit.fx_reach < 0.6, "efek terbang dipendekkan di slot")
	portrait.free()


func test_skill_cast_opens_cutin_for_caster() -> void:
	var view = _view([{"actor": "e", "target": "e", "kind": "skill", "damage": 0, "skill": "overclock"}])
	view.advance_one()
	var cut = view.active_cutin()
	check(cut != null, "cut-in muncul saat skill")
	eq(cut.unit.card_id, "wasp", "cut-in menampilkan caster")
	eq(cut.skill_name, "overclock", "skill caster")
	eq(cut.team, "enemy", "masuk dari sisi lawan")
	var top_unit := 0
	for uid in view._ui:
		top_unit = maxi(top_unit, view._ui[uid].unit.z_index)
	check(cut.z_index > top_unit, "cut-in di atas semua kartu unit (%d > %d)" % [cut.z_index, top_unit])
	view.free()


func test_second_cast_replaces_cutin() -> void:
	var view = _view([
		{"actor": "p", "target": "p", "kind": "skill", "damage": 0, "skill": "bulwark"},
		{"actor": "e2", "target": "e2", "kind": "skill", "damage": 0, "skill": "marksman"},
	])
	view.advance_one()
	view.advance_one()
	var count := 0
	for child in view.get_children():
		if child.name.begins_with("SkillCutIn"):
			count += 1
	eq(count, 1, "hanya satu cut-in sekaligus")
	eq(view.active_cutin().skill_name, "marksman", "cut-in terbaru menang")
	view.free()


func test_no_cutin_for_attack_fast_speed_or_reduced_motion() -> void:
	var attack = _view([{"actor": "p", "target": "e", "kind": "attack", "damage": 5, "hp": 50, "max_hp": 60}])
	attack.advance_one()
	check(attack.active_cutin() == null, "serangan biasa tanpa cut-in")
	attack.free()
	var fast = _view([{"actor": "p", "target": "p", "kind": "skill", "damage": 0, "skill": "bulwark"}])
	fast.set_speed(4.0)
	fast.advance_one()
	check(fast.active_cutin() == null, "4x: cut-in dilewati")
	fast.free()
	var calm = TeamBattleView.new()
	calm.force_3d = true
	calm.reduced_motion = true
	calm.configure([_entry("p", "hammer")], [_entry("e", "wasp")], {"events": [{"actor": "p", "target": "p", "kind": "skill", "damage": 0, "skill": "bulwark"}]})
	calm.advance_one()
	check(calm.active_cutin() == null, "reduced motion: cut-in dilewati")
	calm.free()


func test_cutin_slides_in_then_finishes() -> void:
	var CutIn = load("res://scripts/skill_cutin.gd")
	var cut = CutIn.new()
	cut.configure(CardData.get_card("bomber"), "player", "demolition", 1.0)
	check(cut.reveal() < 0.2, "mulai dari luar layar")
	cut.advance(CutIn.SLIDE_IN)
	check(cut.reveal() >= 0.99, "masuk penuh")
	cut.advance(cut.total)
	check(cut.done, "selesai setelah durasi skill")
	cut.free()


func test_speed_propagates_to_portrait_animation() -> void:
	var view = _view([])
	view.set_speed(2.0)
	eq(_art(view, "p").unit.time_scale, 2.0, "animasi slot ikut 2x")
	view.free()


func test_hit_carries_attacker_element_color() -> void:
	var view = _view([{"actor": "e", "target": "p", "kind": "attack", "damage": 4, "hp": 80, "max_hp": 90}])
	var target = _art(view, "p")
	view.advance_one()
	eq(target._incoming, _art(view, "e").unit.glow_color(), "target menerima warna elemen penyerang (wasp/api)")
	view.free()


func test_every_element_builds_a_projectile() -> void:
	var Layer = load("res://scripts/skill_projectiles.gd")
	var layer = Layer.new()
	for element in ["api", "es", "air", "udara", "tanah", "logam", "netral"]:
		var shot: Node3D = layer.build_projectile(element, 1.0)
		check(shot.get_child_count() >= 2, "%s punya badan + jejak" % element)
		var has_trail := false
		for child in shot.get_children():
			has_trail = has_trail or child is CPUParticles3D
		check(has_trail, "%s punya jejak partikel" % element)
		shot.free()
	for element in ["petir", "cahaya"]:
		var beam: Node3D = layer.build_instant(element, Vector3.ZERO, Vector3(4, 0, 0), 1.0)
		check(beam.get_child_count() >= 2, "%s langsung sampai (sambaran/sinar)" % element)
		beam.free()
	layer.free()


func test_fire_projectile_shape() -> void:
	var Layer = load("res://scripts/skill_projectiles.gd")
	var layer = Layer.new()
	var fire: Node3D = layer.build_projectile("api", 1.0)
	var spheres := 0
	for child in fire.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is SphereMesh:
			spheres += 1
	eq(spheres, 3, "bola api: inti + kulit + pijar")
	fire.free()
	layer.free()


func test_headless_launch_lands_immediately() -> void:
	var Layer = load("res://scripts/skill_projectiles.gd")
	var layer = Layer.new()
	var landed := [0]
	layer.launch(Vector2(100, 100), Vector2(600, 300), "api", {"power": 1.0}, func(): landed[0] += 1)
	eq(landed[0], 1, "tanpa render: langsung mendarat sekali")
	eq(layer.active_count(), 0, "tidak ada efek tertinggal")
	layer.free()


func test_ranged_attack_and_shooting_skills_fire_projectiles() -> void:
	var view = _view([])
	check(view.find_child("SkillProjectiles", false, false) != null, "layer proyektil ada di layar 3D")
	var cannon = _art(view, "e2").unit  # sniper = rifle
	check(not view.projectile_for("attack", "", cannon).is_empty(), "serangan senjata tembak menembak proyektil")
	var hammer = _art(view, "p").unit
	check(view.projectile_for("attack", "", hammer).is_empty(), "palu memukul langsung, tanpa proyektil")
	check(not view.projectile_for("skill", "demolition", hammer).is_empty(), "demolition melempar bom")
	eq(int(view.projectile_for("skill", "barrage", hammer).get("count", 1)), 3, "barrage 3 tembakan")
	check(view.projectile_for("skill", "bulwark", hammer).is_empty(), "skill bertahan tidak menembak")
	view.free()


func test_projectile_strike_still_hits_target_and_shows_number_only() -> void:
	var view = _view([
		{"actor": "e2", "target": "p", "kind": "attack", "damage": 7, "hp": 80, "max_hp": 90},
		{"actor": "p", "target": "p", "kind": "shield", "shield": 4},
	])
	var done := []
	_art(view, "p").unit.state_finished.connect(func(s): done.append(s))
	view.advance_one()
	eq(done, ["hit"], "target terkena saat proyektil mendarat")
	var pulses: Array = view._fx.pulses
	eq(str(pulses[pulses.size() - 1].kind), "number", "garis 2D cuma angka damage (tidak dobel)")
	view.free()


func test_melee_strike_keeps_2d_line() -> void:
	var view = _view([
		{"actor": "p", "target": "e", "kind": "attack", "damage": 7, "hp": 40, "max_hp": 60},
		{"actor": "p", "target": "p", "kind": "shield", "shield": 4},
	])
	view.advance_one()
	var pulses: Array = view._fx.pulses
	eq(str(pulses[pulses.size() - 1].kind), "hit", "palu: garis serang 2D tetap")
	view.free()


func test_3d_hero_art_is_bigger_and_pops_above_card() -> void:
	var view = _view([])
	var art: Control = _art(view, "p")
	check(art.size.y >= 60.0, "area hero 3D minimal 60 px (dulu 50)")
	check(art.position.y < 0.0, "hero menyembul di atas kartu")
	view.free()


func test_skill_dolly_eases_instead_of_snapping() -> void:
	var Campus = load("res://scripts/arena_campuses.gd")
	var layer = Campus.new()
	layer.pulse_dolly(0.9)
	layer._process(1.0 / 60.0)
	check(layer.dolly > 0.0 and layer.dolly < 0.5, "zoom naik pelan, tidak lompat (%.2f)" % layer.dolly)
	for i in 35:
		layer._process(1.0 / 60.0)
	check(layer.dolly > 0.9, "zoom tertahan saat skill (%.2f)" % layer.dolly)
	for i in 120:
		layer._process(1.0 / 60.0)
	check(layer.dolly < 0.01, "zoom turun pelan kembali ke nol")
	layer.free()
