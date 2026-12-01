extends "res://tests/test_base.gd"

const TeamBattleView = preload("res://scripts/team_battle_view.gd")
const L = preload("res://scripts/locale.gd")

func entry(uid: String, id: String, hp: int, row: String = "front") -> Dictionary:
	return {"uid": uid, "card": {"id": id, "name": id.capitalize(), "hp": hp, "type": "power", "skill": "bulwark"}, "level": 1, "stars": 1, "row": row}

func test_configure_builds_ten_named_units_with_scaled_hp() -> void:
	var view := TeamBattleView.new()
	view.size = Vector2(900, 420)
	var player: Array = []
	var enemy: Array = []
	for i in range(5):
		player.append(entry("p%d" % i, "bot", 10, "front" if i < 2 else "back"))
		enemy.append(entry("e%d" % i, "guard", 20, "front" if i < 2 else "back"))
	view.configure(player, enemy, {"events": []})
	check(view.find_child("TeamUnitp0", true, false) != null, "player UI has stable uid node")
	check(view.find_child("TeamUnite4", true, false) != null, "enemy UI has stable uid node")
	check(view.find_child("HPp0", true, false) != null and view.find_child("Energyp0", true, false) != null, "unit exposes named bars")
	eq(view.states["p0"].max_hp, 90, "HP formula uses 30 + card HP * 6")
	check(view.find_child("BattleVerdict", true, false) != null and view.find_child("BattleLog", true, false) != null, "verdict and log exist")
	view.free()

func test_advance_applies_safe_event_and_hides_winner_until_end() -> void:
	var view := TeamBattleView.new()
	var replay := {"winner": "player", "events": [{"actor": "p", "target": "e", "kind": "skill", "energy": 70, "target_energy": 20, "hp": 25, "max_hp": 90, "shield": 8, "damage": 15, "text": "Bot cast BULWARK"}]}
	view.configure([entry("p", "bot", 10)], [entry("e", "guard", 10)], replay)
	check(not view.finished, "initial replay is unfinished")
	check(not str(view.get_node("BattleVerdict").text).contains(L.t("TEAM_BATTLE_VICTORY", "id")), "winner is gated before end")
	check(view.advance_one(), "one event advances")
	eq(view.states["p"].energy, 70, "actor energy updates")
	eq(view.states["e"].hp, 25, "target HP updates")
	eq(view.states["e"].shield, 8, "target shield updates")
	check(view.finished, "last event finishes replay")
	check(str(view.get_node("BattleVerdict").text).contains(L.t("TEAM_BATTLE_VICTORY", "id")), "winner shown only after replay end")
	view.free()

func test_layout_has_ten_distinct_positions_and_formula_bonus() -> void:
	var view := TeamBattleView.new()
	view.size = Vector2(1280, 620)
	var player: Array = []
	var enemy: Array = []
	for i in range(5):
		player.append(entry("p%d" % i, "bot", 10, "front" if i < 2 else "back"))
		enemy.append(entry("e%d" % i, "guard", 20, "front" if i < 2 else "back"))
	player[0].level = 2
	player[0].stars = 2
	player[0].bonus = {"hp_bonus": 0.12}
	view.configure(player, enemy, {"events": []})
	eq(view.states.p0.max_hp, 176, "level, stars and HP bonus multiply")
	var rects: Array = []
	for node in view.find_children("TeamUnit*", "", true, false):
		rects.append(node.get_rect())
	for i in range(rects.size()):
		for j in range(i + 1, rects.size()):
			check(not rects[i].intersects(rects[j]), "all ten unit rectangles remain separate")
	view.free()

func test_initial_snapshot_does_not_leak_final_hp_and_empty_replay_finishes() -> void:
	var view := TeamBattleView.new()
	view.configure([entry("p", "bot", 10)], [entry("e", "guard", 10)], {"events": [], "player": [{"uid":"p", "max_hp":123, "hp":0}], "winner":"player"})
	eq(view.states.p.hp, 123, "final snapshot contributes max HP only")
	view._process(1.0)
	check(view.finished, "autoplay finishes empty replay without stalling")
	view.free()

func test_finish_signal_once_and_no_early_ko_completion() -> void:
	var view := TeamBattleView.new()
	var emitted := [0]
	view.replay_finished.connect(func(): emitted[0] += 1)
	view.configure([entry("p", "bot", 10)], [entry("e", "guard", 10)], {"winner":"player", "events":[{"target":"e", "kind":"ko", "hp":0}, {"kind":"end", "winner":"player"}]})
	view.advance_one()
	check(not view.finished, "KO must not consume or skip remaining events")
	view.skip()
	view.skip()
	eq(view.event_index, 2, "end event consumed")
	eq(emitted[0], 1, "finish emitted once")
	view.free()

func test_process_advances_one_event_and_preserves_unit_identity() -> void:
	var view := TeamBattleView.new()
	view.configure([entry("p", "bot", 10)], [entry("e", "guard", 10)], {"events":[{"target":"e", "hp":70}, {"target":"e", "hp":60}, {"kind":"end"}]})
	var unit = view.find_child("TeamUnitp", true, false)
	view._process(100.0)
	eq(view.event_index, 1, "long frame plays only one event rather than fast-forwarding")
	eq(view.find_child("TeamUnitp", true, false), unit, "process never rebuilds unit root")
	view.paused = true
	view._process(1.0)
	eq(view.event_index, 1, "paused processing leaves index unchanged")
	view.free()

func test_status_snapshots_and_unknown_events_are_safe() -> void:
	var view := TeamBattleView.new()
	view.configure([entry("p", "bot", 10)], [entry("e", "guard", 10)], {"events":[]})
	view.apply_event({"target":"e", "statuses":[{"kind":"bleed", "turns":2}], "hp":80})
	eq(view.states.e.statuses.size(), 1, "event status snapshot is applied")
	check(str(view.find_child("Statuse", true, false).text).contains("BLEED"), "status snapshot displayed")
	for i in range(8):
		view.apply_event({"kind":"unknown", "actor":"missing", "target":"missing", "text":"event %d" % i})
	eq(str(view.find_child("BattleLog", true, false).text).split("\n").size(), 5, "log holds latest five")
	view.apply_event({"target":"e", "statuses":[], "hp":85})
	eq(view.states.e.statuses.size(), 0, "empty status snapshot clears expired statuses")
	view.free()

func test_skip_finishes_and_set_speed_clamps() -> void:
	var view := TeamBattleView.new()
	view.configure([entry("p", "bot", 5)], [entry("e", "guard", 5)], {"winner": "enemy", "events": [{"actor":"p", "target":"e", "hp":1}, {"actor":"e", "target":"p", "hp":0}]})
	view.set_speed(0.0)
	eq(view.speed, 0.25, "speed has safe lower bound")
	view.skip()
	check(view.finished and view.event_index == 2, "skip consumes every event")
	check(str(view.get_node("BattleVerdict").text).contains(L.t("TEAM_BATTLE_DEFEAT", "id")), "enemy winner shown after skip")
	view.free()
