extends "res://tests/test_base.gd"

func test_every_card_shows_its_own_element_marker_from_card_data() -> void:
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 720)
	var data = load("res://scripts/card_data.gd")
	var fx = load("res://scripts/element_fx.gd")
	var ids: Array = ["drone", "bot", "sniper", "blade", "guard"]
	var player: Array = []
	var enemy: Array = []
	for i in range(5):
		player.append({"uid":"p%d" % i, "card":data.get_card(ids[i]), "row":"front" if i < 2 else "back"})
		enemy.append({"uid":"e%d" % i, "card":data.get_card(ids[i]), "row":"front" if i < 2 else "back"})
	view.configure(player, enemy, {"events":[]})
	for i in range(5):
		var element: String = str(data.get_card(ids[i]).element).to_upper()
		for uid in ["p%d" % i, "e%d" % i]:
			var marker = view.find_child("ElementTag" + uid, true, false)
			if not check(marker != null, "%s carries an element marker" % uid):
				continue
			eq(str(marker.text), element, "%s marker names the card element" % uid)
			eq(marker.accent.to_html(false), fx.PALETTE[str(marker.text).to_lower()].to_html(false), "%s marker uses the element accent" % uid)
			var unit = view.find_child("TeamUnit" + uid, true, false)
			var marker_rect := Rect2(marker.position, marker.size)
			check(Rect2(Vector2.ZERO, unit.size).grow(0.01).encloses(marker_rect), "%s marker stays inside the card" % uid)
			for other in ["UnitName", "UnitMeta"]:
				var label = view.find_child(other + uid, true, false)
				check(not marker_rect.intersects(Rect2(label.position, label.size)), "%s marker never covers %s" % [uid, other])
	view.free()

func test_element_marker_follows_the_card_payload_not_the_unit_slot() -> void:
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 720)
	view.configure([{"uid":"p0", "card":{"id":"bot", "name":"BOT", "hp":10, "type":"power", "skill":"bulwark", "element":"api"}, "row":"front"}], [], {"events":[]})
	var marker = view.find_child("ElementTagp0", true, false)
	if check(marker != null, "override payload still builds a marker"):
		eq(str(marker.text), "API", "marker reads the element carried by the card, not the hero id")
	view.free()

func test_card_content_stays_inside_each_unit_at_720p() -> void:
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 720)
	var player: Array = []
	var enemy: Array = []
	for i in range(5):
		player.append({"uid":"p%d" % i, "card":{"id":"sniper","hp":6}, "row":"front" if i < 2 else "back"})
		enemy.append({"uid":"e%d" % i, "card":{"id":"titan","hp":35}, "row":"front" if i < 2 else "back"})
	view.configure(player, enemy, {"events":[]})
	for uid in view.states.keys():
		var unit = view.find_child("TeamUnit" + str(uid), true, false)
		var card := Rect2(Vector2.ZERO, unit.size)
		for child in unit.get_children():
			if child is Control and child.visible:
				check(card.grow(1.0).encloses(Rect2(child.position, child.size)), "%s content fits the card (%s)" % [uid, child.name])
	view.free()



func test_replay_skill_uses_uid_anchors_and_seek_clears_after_settle() -> void:
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 620)
	var data = load("res://scripts/card_data.gd")
	view.configure([{"uid":"p", "card":data.get_card("sniper"), "row":"front"}], [{"uid":"e", "card":data.get_card("bot"), "row":"front"}], {"events":[{"kind":"skill", "actor":"p", "target":"e", "skill":"marksman"}, {"kind":"end"}]})
	var fx = view.find_child("ElementFx", true, false)
	if not check(fx != null, "real team view contains elemental overlay"):
		view.free()
		return
	eq(fx.geometries().size(), 0, "no arbitrary demo effects at initial state")
	view.advance_one()
	fx.automatic = false
	fx.seek(0.42)
	var geometry: Array = fx.geometries()
	eq(geometry.size(), 1, "skill event triggers one elemental cast")
	if geometry.size() == 1:
		eq(geometry[0].element, "petir", "sniper uses lightning")
		eq(geometry[0].source, view.unit_center("p") - fx.position, "source resolves actor UID")
		eq(geometry[0].target, view.unit_center("e") - fx.position, "target resolves target UID")
	view.apply_event({"kind":"status", "actor":"p", "target":"e", "element":"petir", "applied":"shock"})
	eq(fx.casts.size(), 1, "status event never duplicates cast")
	check(str(view.find_child("Statuse", true, false).text).contains("SHOCK"), "elemental status shows as a badge")
	fx.seek(2.0)
	eq(fx.geometries().size(), 0, "settled effects disappear")
	fx.seek(0.42)
	eq(fx.geometries(), geometry, "backward seek recreates exact cast")
	view.skip()
	eq(fx.geometries().size(), 0, "skip clears effects")
	view.free()

func test_each_element_declares_a_unique_silhouette_and_colour() -> void:
	var fx = load("res://scripts/element_fx.gd")
	var expected := {"udara":"swirl", "tanah":"shards", "petir":"bolt", "cahaya":"star", "logam":"hex", "air":"wave", "es":"crystal", "api":"flame"}
	var seen := {}
	var colors := {}
	var keys: Array = fx.PALETTE.keys()
	for element in expected:
		var g: Dictionary = fx.element_geometry(element, Vector2(300,220), Vector2(600,260), Rect2(0,0,880,480), 0.5)
		eq(str(g.get("silhouette","")), expected[element], "%s has its own silhouette" % element)
		check(not seen.has(str(g.silhouette)), "%s silhouette is not reused" % element)
		seen[str(g.silhouette)] = true
		var hex: String = Color(fx.PALETTE[element]).to_html(false)
		check(not colors.has(hex), "%s colour is not reused" % element)
		colors[hex] = true
	eq(seen.size(), 8, "eight distinct silhouettes")
	for i in range(keys.size()):
		for j in range(i+1, keys.size()):
			var a: Color = fx.PALETTE[keys[i]]
			var b: Color = fx.PALETTE[keys[j]]
			var d: float = Vector3(a.r-b.r, a.g-b.g, a.b-b.b).length()
			check(d >= 0.24, "%s and %s stay colour-separated" % [keys[i], keys[j]])

func test_compact_element_recipes_limit_overdraw() -> void:
	var fx = load("res://scripts/element_fx.gd")
	for element in fx.PALETTE:
		var g: Dictionary = fx.element_geometry(element, Vector2(300,220), Vector2(600,260), Rect2(0,0,880,480), 0.5)
		check(g.paths.size() <= 4, "%s uses at most four compact strokes" % element)
		var ink := 0.0
		for path in g.paths:
			for i in range(1, path.size()):
				ink += path[i-1].distance_to(path[i])
		check(ink <= 650.0, "%s limits screen coverage" % element)

func test_each_element_lands_a_distinct_impact_on_the_target_anchor() -> void:
	var fx = load("res://scripts/element_fx.gd")
	var bounds := Rect2(0, 0, 880, 480)
	var styles := {}
	for element in ["udara", "tanah", "petir", "cahaya", "logam", "air", "es", "api"]:
		var g: Dictionary = fx.element_geometry(element, Vector2(120, 200), Vector2(640, 300), bounds, 0.62)
		check(g.has("impact"), "%s has an impact moment" % element)
		eq(g.get("impact", Vector2.ZERO), Vector2(640, 300), "%s impact sits on the target anchor" % element)
		var style := str(g.get("impact_style", ""))
		check(not style.is_empty(), "%s impact declares its own silhouette" % element)
		check(not styles.has(style), "%s impact silhouette is not reused" % element)
		styles[style] = true
		var strokes: Array = g.get("impact_paths", [])
		check(strokes.size() >= 2, "%s impact bursts instead of a plain dot" % element)
		for path in strokes:
			for point in path:
				check(bounds.grow(0.01).has_point(point), "%s impact stays on stage" % element)
	eq(styles.size(), 8, "eight distinct impact moments")

func test_every_replay_cast_impacts_the_target_unit_anchor() -> void:
	var data = load("res://scripts/card_data.gd")
	var cards: Array = ["drone", "bot", "sniper", "blade", "guard", "artillery", "titan", "bomber"]
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 720)
	var player: Array = []
	for i in range(cards.size()):
		player.append({"uid":"p%d" % i, "card":data.get_card(cards[i]), "row":"front" if i % 2 == 0 else "back"})
	var enemy: Array = []
	for i in range(5):
		enemy.append({"uid":"e%d" % i, "card":data.get_card(cards[i]), "row":"front" if i < 2 else "back"})
	view.configure(player, enemy, {"events":[]})
	var fx = view.find_child("ElementFx", true, false)
	fx.automatic = false
	fx.seek(0.35)
	for i in range(cards.size()):
		var target: String = "e%d" % (i % 5)
		view.apply_event({"kind":"skill", "actor":"p%d" % i, "target":target, "skill":str(data.get_card(cards[i]).skill), "damage":3})
		var geos: Array = fx.geometries()
		if not check(not geos.is_empty(), "%s cast produces geometry" % cards[i]):
			continue
		var g: Dictionary = geos[-1]
		eq(str(g.element), str(data.get_card(cards[i]).element), "%s keeps its element" % cards[i])
		eq(g.target, view.unit_center(target) - fx.position, "%s aims at the target anchor" % cards[i])
		eq(g.impact, view.unit_center(target) - fx.position, "%s impact lands on the target anchor" % cards[i])
	view.free()

func test_only_the_newest_cast_dominates_and_old_ones_leave_one_remnant() -> void:
	var data = load("res://scripts/card_data.gd")
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 720)
	view.configure([{"uid":"p0", "card":data.get_card("sniper"), "row":"front"}], [{"uid":"e0", "card":data.get_card("bot"), "row":"front"}], {"events":[]})
	var fx = view.find_child("ElementFx", true, false)
	fx.automatic = false
	fx.seek(0.0)
	for i in range(3):
		view.apply_event({"kind":"skill", "actor":"p0", "target":"e0", "skill":"marksman", "damage":2})
		fx.seek(0.15 * float(i + 1))
	fx.seek(0.34)
	eq(fx.casts.size(), 2, "history retains only current cast and one remnant")
	eq(fx.active_casts().size(), 2, "frame holds one current cast and one remnant")
	var dominant := 0
	for cast in fx.active_casts():
		if bool(cast.get("dominant", false)):
			dominant += 1
	eq(dominant, 1, "exactly one cast dominates")
	var geos: Array = fx.geometries()
	var strong := 0
	for g in geos:
		check(int(g.paths.size()) <= 4, "each cast stays a compact recipe")
		if bool(g.get("dominant", false)):
			strong += 1
	eq(strong, 1, "only the newest cast draws at full strength")
	eq(bool(geos[-1].dominant), true, "newest cast owns the frame")
	view.free()

func test_previous_element_keeps_only_one_dim_impact_ghost() -> void:
	var data = load("res://scripts/card_data.gd")
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 720)
	view.configure(
		[{"uid":"p0", "card":data.get_card("sniper"), "row":"front"}, {"uid":"p1", "card":data.get_card("bomber"), "row":"back"}],
		[{"uid":"e0", "card":data.get_card("bot"), "row":"front"}], {"events":[]})
	var fx = view.find_child("ElementFx", true, false)
	fx.automatic = false
	fx.seek(0.0)
	view.apply_event({"kind":"skill", "actor":"p0", "target":"e0", "skill":"marksman", "damage":4})
	fx.seek(0.70)
	view.apply_event({"kind":"skill", "actor":"p1", "target":"e0", "skill":"demolition", "damage":4})
	fx.seek(1.04)
	var geos: Array = fx.geometries()
	eq(geos.size(), 2, "old cast still leaves exactly one ghost")
	if geos.size() == 2:
		eq(str(geos[0].element), "petir", "ghost keeps the older element")
		eq(bool(geos[0].dominant), false, "ghost never competes with the new cast")
		eq(int(geos[0].paths.size()), 0, "ghost drops the travel stroke")
		eq(geos[0].impact, view.unit_center("e0") - fx.position, "ghost stays on the anchor it hit")
		check(float(geos[0].weight) <= 0.35, "ghost is dim")
		eq(str(geos[1].element), "api", "new cast owns the frame")
		eq(bool(geos[1].dominant), true, "new cast is dominant")
		eq(geos[1].impact, view.unit_center("e0") - fx.position, "new impact also lands on the anchor")
	fx.seek(1.20)
	eq(fx.geometries().size(), 1, "ghost expires, leaving a single effect")
	view.free()

func _duo_view(events: Array):
	var view = load("res://scripts/team_battle_view.gd").new()
	view.size = Vector2(1280, 620)
	var data = load("res://scripts/card_data.gd")
	view.configure([{"uid":"p", "card":data.get_card("sniper"), "row":"front"}], [{"uid":"e", "card":data.get_card("bot"), "row":"front"}], {"events":events})
	return view

func test_second_skill_throttles_previous_cast_to_a_fade() -> void:
	var view = _duo_view([
		{"kind":"skill", "actor":"p", "target":"e", "skill":"marksman"},
		{"kind":"skill", "actor":"p", "target":"e", "skill":"marksman"},
		{"kind":"end"},
	])
	var fx = view.find_child("ElementFx", true, false)
	if not check(fx != null, "view exposes elemental layer"):
		view.free()
		return
	fx.automatic = false
	view.advance_one()
	fx.seek(0.30)
	view.advance_one()
	fx.seek(0.34)
	eq(fx.active_casts().size(), 2, "current cast plus one fading remnant, not a pile")
	eq(float(fx.active_casts()[-1].get("weight",0.0)), 1.0, "newest skill owns the frame")
	check(float(fx.active_casts()[0].get("weight",1.0)) <= 0.35, "older skill is demoted to a fade")
	var geos: Array = fx.geometries()
	eq(geos.size(), 2, "both casts still resolve geometry while fading")
	eq(bool(geos[-1].dominant), true, "newest cast is the dominant silhouette")
	eq(bool(geos[0].dominant), false, "fading cast is not dominant")
	fx.seek(0.70)
	eq(fx.active_casts().size(), 1, "fading remnant is evicted, leaving one active skill")
	eq(fx.active_casts()[0].element, "petir", "remaining cast is the current element")
	view.free()

func test_active_skill_banner_and_log_name_the_element() -> void:
	var view = _duo_view([{"kind":"skill", "actor":"p", "target":"e", "skill":"marksman"}, {"kind":"end"}])
	view.advance_one()
	var layer = view.find_child("FxLayer", true, false)
	var banner: Dictionary = layer.banner if layer != null else {}
	check(str(banner.get("text","")).contains("MARKSMAN"), "banner keeps the skill name")
	check(str(banner.get("text","")).contains("PETIR"), "banner names the element word")
	eq(str(banner.get("element","")), "petir", "banner carries the element id for its icon")
	check(str(view.find_child("BattleLog", true, false).text).contains("PETIR"), "log line names the element")
	eq(view.element_label("es"), "ES", "element words are a stable contract")
	eq(view.element_label("unknown"), "UNKNOWN", "unknown element degrades to a word")
	view.free()

func test_geometry_has_eight_distinct_bounded_deterministic_shapes() -> void:
	if not check(ResourceLoader.exists("res://scripts/element_fx.gd"), "element FX implementation exists"):
		return
	var fx = load("res://scripts/element_fx.gd")
	var signatures := {}
	var bounds := Rect2(0, 0, 880, 480)
	for element in ["udara", "tanah", "petir", "cahaya", "logam", "air", "es", "api"]:
		var g: Dictionary = fx.element_geometry(element, Vector2(100, 180), Vector2(710, 300), bounds, 0.42)
		eq(g.element, element, "element retained")
		eq(g.source, Vector2(100, 180), "source anchor")
		eq(g.target, Vector2(710, 300), "target anchor")
		check(g.direction.dot(Vector2(610, 120).normalized()) > 0.999, "direction follows source to target")
		eq(g, fx.element_geometry(element, g.source, g.target, bounds, 0.42), "seek produces identical geometry")
		check(not signatures.has(g.signature), "each element uses a distinct drawing recipe")
		signatures[g.signature] = true
		check(g.paths.size() > 0, "effect has drawable paths")
		for path in g.paths:
			for point in path:
				check(bounds.grow(0.01).has_point(point), "geometry stays inside stage")
	var edge: Dictionary = fx.element_geometry("api", Vector2(-10, -20), Vector2(990, 700), bounds, 0.5)
	for path in edge.paths:
		for point in path:
			check(bounds.grow(0.01).has_point(point), "edge geometry clipped")
	check(fx.element_geometry("unknown", Vector2.ZERO, Vector2.ONE, bounds, 0.4).is_empty(), "unknown element harmless")
