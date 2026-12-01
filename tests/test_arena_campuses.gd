extends "res://tests/test_base.gd"

const SIGNS := ["KAMPUS 1", "KAMPUS 2", "KAMPUS 3", "KAMPUS 4"]
const SIGNS_EN := ["CAMPUS 1", "CAMPUS 2", "CAMPUS 3", "CAMPUS 4"]

func _campuses():
	if not check(ResourceLoader.exists("res://scripts/arena_campuses.gd"), "campus layer exists"):
		return null
	return load("res://scripts/arena_campuses.gd").new()

func test_four_cardinal_complexes_stay_in_720p_and_near_side_is_translucent() -> void:
	var layer = _campuses()
	if layer == null:
		return
	var blocks: Array = layer.complexes(Vector2(1280, 720))
	eq(blocks.size(), 4, "four campus complexes")
	var by_side := {}
	for block in blocks:
		by_side[str(block.side)] = block
		check(SIGNS.has(str(block.sign)) or SIGNS_EN.has(str(block.sign)), "%s signage is neutral KAMPUS/CAMPUS 1-4" % block.side)
		check(Rect2(0, 0, 1280, 720).grow(0.01).encloses(block.rect), "%s complex fits inside 720p" % block.side)
		check(float(block.alpha) > 0.0 and float(block.alpha) < 1.0, "%s stays translucent behind units" % block.side)
	for side in ["north", "east", "south", "west"]:
		check(by_side.has(side), "%s complex exists" % side)
	if by_side.size() != 4:
		layer.free()
		return
	check(by_side.north.rect.position.y < 360.0 and by_side.south.rect.position.y > 360.0, "north above, south below")
	check(by_side.west.rect.position.x < 640.0 and by_side.east.rect.position.x > 640.0, "west left, east right")
	check(float(by_side.south.alpha) <= 0.62, "near building stays the most transparent")
	check(float(by_side.south.alpha) >= 0.45, "near building is still readable")
	check(float(by_side.north.alpha) > float(by_side.south.alpha), "far campus reads stronger than near campus")
	check(float(by_side.north.alpha) < 0.92, "far campus never becomes an opaque wall")
	layer.free()

func test_cardinal_campuses_use_clear_neutral_silhouettes_and_signs() -> void:
	var layer = _campuses()
	if layer == null:
		return
	var expected := {"north":"gate", "east":"dome", "west":"lab", "south":"stands"}
	var blocks: Array = layer.complexes(Vector2(1280, 720))
	for block in blocks:
		var side: String = str(block.side)
		eq(str(block.get("silhouette", "")), expected[side], "%s has an identifiable neutral silhouette" % side)
		var sign: String = str(block.get("sign", ""))
		check(sign.begins_with("KAMPUS") or sign.begins_with("CAMPUS"), "%s keeps neutral campus sign" % side)
		check(float(block.get("contrast", 0.0)) >= 0.18, "%s silhouette clears the dark arena floor" % side)
	var seen := {}
	for block in blocks:
		check(not seen.has(str(block.get("silhouette", ""))), "%s silhouette is not a copy" % block.side)
		seen[str(block.get("silhouette", ""))] = true
	eq(seen.size(), 4, "four different campus silhouettes")
	layer.free()

func test_signage_and_geometry_are_distinct_and_not_official_architecture() -> void:
	var layer = _campuses()
	if layer == null:
		return
	var blocks: Array = layer.complexes(Vector2(1280, 720))
	var seen := {}
	for block in blocks:
		eq(block, layer.complexes(Vector2(1280, 720))[blocks.find(block)], "geometry is deterministic")
		check(not seen.has(block.sign), "%s unique" % block.sign)
		seen[block.sign] = true
		for key in block.keys():
			check(not str(key).to_lower().contains("fakultas"), "no invented faculty naming")
	check(not seen.has("REKTORAT") and not seen.has("MASJID"), "no claimed official buildings")
	eq(layer.complexes(Vector2(0, 0)).size(), 4, "zero size stays harmless")
	layer.free()

func test_parallax_and_shake_are_bounded_and_deterministic() -> void:
	var layer = _campuses()
	if layer == null:
		return
	layer.set_dolly(1.0)
	var near: float = layer.layer_offset("south").length()
	var far: float = layer.layer_offset("north").length()
	check(far > near and far <= 8.01, "far layer moves more, bounded to 8px")
	check(near <= 4.01, "near layer barely moves")
	layer.set_dolly(0.0)
	eq(layer.layer_offset("north"), Vector2.ZERO, "zero dolly restores exact frame")
	layer.set_dolly(40.0)
	check(layer.layer_offset("north").length() <= 8.01, "dolly clamps")
	layer.set_shake(0.0)
	eq(layer.shake_offset(0.0), Vector2.ZERO, "no shake when idle")
	layer.set_shake(99.0)
	check(layer.shake_offset(0.3).length() <= 4.01, "shake is gentle and clamped")
	eq(layer.shake_offset(0.3), layer.shake_offset(0.3), "shake is deterministic for a seek time")
	layer.free()

func test_landmarks_and_large_label_anchors_clear_all_ten_cards() -> void:
	var view = load("res://scripts/team_battle_view.gd").new()
	var data = load("res://scripts/card_data.gd")
	for height in [620, 720]:
		view.size = Vector2(1280, height)
		var player: Array = []
		var enemy: Array = []
		for i in range(5):
			player.append({"uid":"p%d" % i,"card":data.get_card("bot"),"row":"front" if i < 2 else "back"})
			enemy.append({"uid":"e%d" % i,"card":data.get_card("guard"),"row":"front" if i < 2 else "back"})
		view.configure(player, enemy, {"events":[]})
		var arena = view.get_node("Arena")
		var campus = view.find_child("ArenaCampuses", true, false)
		var anchors: Array = []
		for block in campus.complexes(arena.size):
			for unit in view.find_children("TeamUnit*", "", true, false):
				var card_rect := Rect2(unit.position, unit.size * unit.scale)
				check(not block.rect.intersects(card_rect), "%s landmark clears %s at %d" % [block.side,unit.name,height])
			check(block.has("label_anchor"), "landmark exposes actual label anchor")
			if block.has("label_anchor"):
				check(not anchors.has(block.label_anchor), "four distinct label anchors")
				anchors.append(block.label_anchor)
			check(int(block.get("label_size",0)) >= 14, "campus label is readable at 720p")
			check(float(block.get("label_alpha",0)) >= 0.9, "label has high contrast independent of dim building")
	view.free()

func test_real_view_layers_background_below_shadows_below_units_below_effects() -> void:
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 720)
	var player: Array = []
	var enemy: Array = []
	for i in range(5):
		player.append({"uid": "p%d" % i, "card": {"id": "bot", "name": "BOT", "hp": 10, "type": "power", "skill": "bulwark"}, "row": "front" if i < 2 else "back"})
		enemy.append({"uid": "e%d" % i, "card": {"id": "guard", "name": "GUARD", "hp": 20, "type": "power", "skill": "fortress"}, "row": "front" if i < 2 else "back"})
	view.configure(player, enemy, {"events": []})
	var campus = view.find_child("ArenaCampuses", true, false)
	var shadow = view.find_child("DepthShadows", true, false)
	var fx = view.find_child("ElementFx", true, false)
	if not check(campus != null and shadow != null and fx != null, "view builds campus, shadow and element layers"):
		view.free()
		return
	var arena = view.get_node("Arena")
	eq(campus.get_parent(), arena, "campuses live inside the arena")
	check(campus.get_index() < shadow.get_index(), "campuses draw before depth shadows")
	check(campus.z_index < shadow.z_index and shadow.z_index < fx.z_index, "background, shadows, then effects have stable layers")
	var units: Array = view.find_children("TeamUnit*", "", true, false)
	eq(units.size(), 10, "ten units still present")
	var ordered := true
	for unit in units:
		check(unit.z_index > shadow.z_index, "%s draws above the floor shadows" % unit.name)
		check(arena.get_global_rect().encloses(unit.get_global_rect()), "%s stays inside the arena" % unit.name)
	var front: Control = view.find_child("TeamUnitp0", true, false)
	var back: Control = view.find_child("TeamUnitp2", true, false)
	ordered = front.z_index > back.z_index
	check(ordered, "front row is depth-sorted above the back row")
	eq(shadow.shadow_count(), 10, "one floor shadow per unit")
	var deepest: Dictionary = shadow.shadow_for("e4")
	var highest: Dictionary = shadow.shadow_for("p0")
	check(float(deepest.width) > float(highest.width), "near shadows are wider than far shadows")
	eq(shadow.shadow_for("missing"), {}, "unknown uid has no shadow")
	view.free()
