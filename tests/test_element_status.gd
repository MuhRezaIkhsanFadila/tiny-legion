extends "res://tests/test_base.gd"

const CombatEngine = preload("res://scripts/combat_engine.gd")


func card(id: String, skill: String, element: String = "") -> Dictionary:
	var data := {"id": id, "name": id.capitalize(), "hp": 30, "atk": 10, "init": 5, "type": "power", "skill": skill}
	if not element.is_empty():
		data.element = element
	return data


func unit(uid: String, skill: String, element: String = "") -> Dictionary:
	var state: Dictionary = CombatEngine.unit_state({"uid": uid, "card": card(uid, skill, element)}, {})
	state.team = "player" if uid == "p" else "enemy"
	return state


func status_events(events: Array) -> Array:
	var found: Array = []
	for event in events:
		if String(event.get("kind", "")) == "status":
			found.append(event)
	return found


func test_elemental_cast_records_replay_status_without_changing_plain_card() -> void:
	var plain: Dictionary = card("plain", "bulwark")
	var elemental: Dictionary = card("metal", "fortress", "logam")
	var before := var_to_str(plain)
	var plain_state: Dictionary = CombatEngine.unit_state({"uid": "p", "card": plain}, {})
	var elemental_state: Dictionary = CombatEngine.unit_state({"uid": "p", "card": elemental}, {})
	eq(plain_state.get("element", ""), "", "card without element has no elemental state")
	eq(elemental_state.get("element", ""), "logam", "element passes into unit state")
	eq(var_to_str(plain), before, "unit_state does not mutate input card")
	var foe := unit("e", "")
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	CombatEngine._cast(events, 1, elemental_state, foe, [foe], rng)
	var applied := status_events(events)
	eq(applied.size(), 1, "element-bearing cast emits one status event")
	if applied.is_empty():
		return
	var event: Dictionary = applied[0]
	for key in ["t", "kind", "team", "actor", "actor_name", "target", "target_name", "damage", "hp", "max_hp", "shield", "energy", "target_energy", "text", "element", "status", "applied"]:
		check(event.has(key), "status replay event has %s" % key)
	eq(event.element, "logam", "event names element")
	eq(event.status, "metal_shield", "event names applied status")
	eq(event.applied, "metal_shield", "event has replay-compatible applied field")
	eq(int(elemental_state.shield), roundi(float(elemental_state.max_hp) * 0.08), "metal grants eight percent max hp shield")


func test_wet_replaces_elemental_status_and_reduces_two_target_actions() -> void:
	var actor := unit("p", "barrage", "air")
	var target := unit("e", "")
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	CombatEngine._cast(events, 1, actor, target, [target], rng)
	eq(target.get("element_status", {}).get("kind", ""), "wet", "water applies wet")
	if not check(not target.get("element_status", {}).is_empty(), "wet has a status record"):
		return
	eq(int(target.element_status.turns), 2, "wet lasts two target actions")
	for action in [1, 2]:
		CombatEngine._expire_defenses(target)
		var hit: Array = []
		CombatEngine._strike(hit, action + 1, target, actor, rng)
		check(is_equal_approx(float(hit[0].mult), 0.92), "wet cuts attack by eight percent on action %d" % action)
	CombatEngine._expire_defenses(target)
	eq(target.element_status, {}, "wet expires after two target actions")


func test_light_next_attack_bonus_is_consumed_and_gauge_effects_clamp() -> void:
	var light := unit("p", "cleave", "cahaya")
	var foe := unit("e", "")
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	CombatEngine._cast(events, 1, light, foe, [foe], rng)
	eq(light.element_status.kind, "light_attack", "light applies next-attack status")
	CombatEngine._strike(events, 2, light, foe, rng)
	var attack: Dictionary = events[events.size() - 1]
	check(is_equal_approx(float(attack.mult), 1.1), "light increases next attack by ten percent")
	eq(light.get("element_status", {}), {}, "light is consumed after one attack")
	var ice := unit("p", "unbreakable", "es")
	foe.gauge = 5.0
	CombatEngine._cast(events, 3, ice, foe, [foe], rng)
	eq(foe.gauge, 0.0, "ice gauge reduction clamps at zero")


func test_fire_extends_only_existing_burn_by_one_action() -> void:
	var fire := unit("p", "demolition", "api")
	var foe := unit("e", "")
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	CombatEngine._cast(events, 1, fire, foe, [foe], rng)
	var burn: Dictionary = {}
	for status in foe.statuses:
		if String(status.kind) == "burn":
			burn = status
	check(not burn.is_empty(), "demolition applies burn")
	if not burn.is_empty():
		eq(int(burn.turns), 4, "fire extends burn by one action")


func test_all_elemental_casts_emit_single_status_event() -> void:
	var mapping := {"udara": "overclock", "tanah": "bulwark", "petir": "marksman", "cahaya": "cleave", "logam": "fortress", "air": "barrage", "es": "unbreakable", "api": "demolition"}
	for element in mapping:
		var actor := unit("p", String(mapping[element]), String(element))
		var foe := unit("e", "")
		var events: Array = []
		var rng := RandomNumberGenerator.new()
		CombatEngine._cast(events, 1, actor, foe, [foe], rng)
		eq(status_events(events).size(), 1, "%s emits one elemental status event" % element)


func test_metal_shield_grants_once_per_cast_and_status_expires() -> void:
	var actor := unit("p", "fortress", "logam")
	var foe := unit("e", "")
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	CombatEngine._cast(events, 1, actor, foe, [foe], rng)
	var amount := roundi(float(actor.max_hp) * 0.08)
	eq(actor.shield, amount, "metal grants eight percent max hp shield")
	CombatEngine._cast(events, 1, actor, foe, [foe], rng)
	eq(actor.shield, amount, "metal refresh never stacks shield")
	eq(actor.element_status.kind, "metal_shield", "one metal status remains")
	CombatEngine._expire_defenses(actor)
	CombatEngine._expire_defenses(actor)
	eq(actor.element_status.get("kind", ""), "metal_shield", "metal status holds through two own actions")
	CombatEngine._expire_defenses(actor)
	eq(actor.element_status, {}, "metal status expires after two own actions")


func test_new_element_replaces_wet_without_stacking_or_damage() -> void:
	var target := unit("e", "")
	var water := unit("p", "barrage", "air")
	var earth := unit("p", "bulwark", "tanah")
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	CombatEngine._cast(events, 1, water, target, [target], rng)
	target.hp = 1
	target.gauge = 25.0
	CombatEngine._cast(events, 2, earth, target, [target], rng)
	eq(target.element_status.kind, "earth_gauge", "earth replaces wet with one status")
	eq(target.element_status.turns, 2, "new status resets duration")
	eq(target.gauge, 15.0, "earth drains exactly ten gauge")
	eq(target.hp, 1, "elemental drain deals no HP damage")
	eq(target.alive, true, "status cannot kill")
	var hits: Array = []
	CombatEngine._strike(hits, 3, target, earth, rng)
	check(is_equal_approx(float(hits[0].mult), 1.0), "replaced wet no longer reduces attack")


func test_replay_reports_expiration_and_elemental_battle_is_deterministic() -> void:
	var player := [{"uid": "p", "card": card("p", "barrage", "air")}]
	var enemy := [{"uid": "e", "card": card("e", "fortress", "logam")}]
	var before := var_to_str([player, enemy])
	var first: Dictionary = CombatEngine.simulate(player, enemy, 123)
	var second: Dictionary = CombatEngine.simulate(player, enemy, 123)
	eq(first, second, "elemental battle replays deterministically")
	eq(var_to_str([player, enemy]), before, "elemental combat never mutates entries")
	var expired := false
	for event in first.events:
		if event.get("kind", "") == "status" and event.get("expired", false):
			expired = true
	check(expired, "replay reports elemental status expiration")


func test_wind_and_lightning_apply_exact_gauge_bonuses() -> void:
	var rng := RandomNumberGenerator.new()
	var events: Array = []
	var target := unit("e", "")
	var wind := unit("p", "overclock", "udara")
	CombatEngine._cast(events, 1, wind, target, [target], rng)
	eq(wind.gauge, 60.0, "wind adds ten to overclock fifty")
	var lightning := unit("p", "marksman", "petir")
	target.gauge = 100.0
	CombatEngine._cast(events, 2, lightning, target, [target], rng)
	eq(target.gauge, 85.0, "lightning removes fifteen gauge")
	var ice := unit("p", "unbreakable", "es")
	CombatEngine._cast(events, 3, ice, target, [target], rng)
	eq(target.gauge, 65.0, "ice removes twenty gauge")


func test_fire_repeat_cast_extends_each_new_burn_not_the_old_burn() -> void:
	var actor := unit("p", "demolition", "api")
	var target := unit("e", "")
	target.hp = 10000
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	CombatEngine._cast(events, 1, actor, target, [target], rng)
	CombatEngine._cast(events, 2, actor, target, [target], rng)
	eq(target.statuses.size(), 2, "core DOT stacking is preserved")
	for status in target.statuses:
		eq(status.turns, 4, "each newly applied burn gets one extra action")

