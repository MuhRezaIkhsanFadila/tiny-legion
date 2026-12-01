extends "res://tests/test_base.gd"

const CombatEngine = preload("res://scripts/combat_engine.gd")

const ALL_SKILLS := ["overclock", "bulwark", "marksman", "cleave", "fortress", "barrage", "unbreakable", "demolition"]


func card(id: String, hp: int, atk: int, init: int, unit_type: String, skill: String) -> Dictionary:
	return {"id": id, "name": id.capitalize(), "hp": hp, "atk": atk, "init": init, "range": 1, "type": unit_type, "skill": skill}


func entry(uid: String, card_data: Dictionary, level := 1, stars := 1, row := "front", bonus := {}) -> Dictionary:
	return {"uid": uid, "card": card_data, "level": level, "stars": stars, "row": row, "bonus": bonus}


func by_kind(events: Array, kind: String) -> Array:
	var out: Array = []
	for e in events:
		if String(e.get("kind", "")) == kind:
			out.append(e)
	return out


func state_of(result: Dictionary, team: String, uid: String) -> Dictionary:
	var list: Array = result.get(team, [])
	for s in list:
		if String(s.get("uid", "")) == uid:
			return s
	return {}


func first_event(events: Array, kind: String, uid: String) -> Dictionary:
	for e in events:
		if String(e.get("kind", "")) == kind and String(e.get("actor", "")) == uid:
			return e
	return {}


func events_from(events: Array, uid: String) -> Array:
	var out: Array = []
	for e in events:
		if String(e.get("actor", "")) == uid:
			out.append(e)
	return out


func hits_on(events: Array, uid: String) -> Array:
	var out: Array = []
	for e in events:
		var kind := String(e.get("kind", ""))
		if String(e.get("target", "")) == uid and (kind == "attack" or kind == "skill"):
			out.append(e)
	return out


# ---------------------------------------------------------------- unit_state

func test_unit_state_scales_hp_and_atk_with_level_and_stars() -> void:
	var base_card := card("bot", 11, 4, 3, "power", "bulwark")
	var lv1: Dictionary = CombatEngine.unit_state(entry("u1", base_card), {})
	if not check(lv1.has("max_hp"), "unit_state returns HP-based unit state"):
		return
	eq(lv1.max_hp, 96, "30 + 11*6 at level 1 star 1")
	eq(lv1.atk, 16, "4*3+4 at level 1 star 1")
	eq(lv1.hp, 96, "starts at full hp")
	eq(lv1.energy, 0, "starts with no energy")
	eq(lv1.shield, 0, "starts with no shield")
	eq(lv1.alive, true, "starts alive")
	eq(lv1.card_id, "bot", "card id passthrough")
	eq(lv1.name, "Bot", "name passthrough")
	eq(lv1.type, "power", "type passthrough")
	eq(lv1.skill, "bulwark", "skill passthrough")
	eq(lv1.row, "front", "row passthrough")
	eq(lv1.revives, 0, "no revive without unbreakable")
	check(lv1.statuses is Array, "statuses is an array")

	var lv2: Dictionary = CombatEngine.unit_state(entry("u2", base_card, 2, 1), {})
	eq(lv2.max_hp, 120, "level 2 hp x1.25")
	eq(lv2.atk, 20, "level 2 atk x1.25")

	var lv2s2: Dictionary = CombatEngine.unit_state(entry("u3", base_card, 2, 2, "back", {"hp_bonus": 0.25, "atk_bonus": 0.5, "gauge_bonus": 2.0}), {})
	eq(lv2s2.max_hp, 210, "level 2 star 2 hp with hp_bonus 0.25")
	eq(lv2s2.atk, 42, "level 2 star 2 atk with atk_bonus 0.5")
	eq(lv2s2.row, "back", "row passthrough for back row")

	var lv3s3: Dictionary = CombatEngine.unit_state(entry("u4", base_card, 3, 3), {})
	eq(lv3s3.max_hp, 259, "level 3 star 3 hp")
	eq(lv3s3.atk, 43, "level 3 star 3 atk")


func test_unbreakable_unit_starts_with_one_revive() -> void:
	var state: Dictionary = CombatEngine.unit_state(entry("titan", card("titan", 35, 4, 1, "power", "unbreakable")), {})
	eq(state.revives, 1, "unbreakable starts with one survival charge")
	var other: Dictionary = CombatEngine.unit_state(entry("blade", card("blade", 5, 5, 6, "speed", "cleave")), {})
	eq(other.revives, 0, "other skills have no survival charge")


# ------------------------------------------------------------------- gauge/order

func test_gauge_tiebreak_gives_player_the_first_action() -> void:
	var r: Dictionary = CombatEngine.simulate(
		[entry("p1", card("pa", 60, 3, 5, "power", "bulwark"))],
		[entry("e1", card("ea", 60, 3, 5, "power", "bulwark"))],
		5)
	check(not r.events.is_empty(), "battle produced events")
	eq(String(r.events[0].actor), "p1", "equal gauge resolves to player first")


func test_higher_initiative_acts_before_slower_unit() -> void:
	var r: Dictionary = CombatEngine.simulate(
		[entry("p1", card("pa", 60, 3, 1, "power", "bulwark"))],
		[entry("e1", card("ea", 60, 3, 6, "power", "bulwark"))],
		5)
	check(not r.events.is_empty(), "battle produced events")
	eq(String(r.events[0].actor), "e1", "initiative 6 acts before initiative 1")


# ----------------------------------------------------------------- determinism

func test_same_seed_replays_identical_events() -> void:
	var player := [
		entry("p1", card("pa", 40, 5, 6, "power", "cleave")),
		entry("p2", card("pb", 20, 4, 5, "technique", "marksman"), 1, 1, "back"),
	]
	var enemy := [
		entry("e1", card("ea", 40, 5, 6, "speed", "barrage")),
		entry("e2", card("eb", 55, 3, 2, "power", "fortress"), 1, 1, "back"),
	]
	var first: Dictionary = CombatEngine.simulate(player, enemy, 1234)
	var second: Dictionary = CombatEngine.simulate(player, enemy, 1234)
	eq(var_to_str(first.events), var_to_str(second.events), "identical event stream for identical seed")
	eq(first.actions, second.actions, "same action count")
	eq(first.winner, second.winner, "same winner")


func test_different_seed_changes_damage_variation() -> void:
	var player := [
		entry("p1", card("pa", 40, 5, 6, "power", "cleave")),
		entry("p2", card("pb", 20, 4, 5, "technique", "marksman"), 1, 1, "back"),
	]
	var enemy := [
		entry("e1", card("ea", 40, 5, 6, "speed", "barrage")),
		entry("e2", card("eb", 55, 3, 2, "power", "fortress"), 1, 1, "back"),
	]
	var a: Dictionary = CombatEngine.simulate(player, enemy, 1234)
	var b: Dictionary = CombatEngine.simulate(player, enemy, 99)
	check(var_to_str(a.events) != var_to_str(b.events), "different seed changes the damage rolls")


# --------------------------------------------------------------- invariants

func test_damage_and_hp_never_go_negative() -> void:
	var player := [
		entry("p1", card("pa", 20, 6, 7, "power", "cleave")),
		entry("p2", card("pb", 30, 4, 4, "speed", "boot")),
	]
	var enemy := [
		entry("e1", card("ea", 18, 6, 6, "technique", "demolition")),
		entry("e2", card("eb", 22, 3, 3, "power", "bulwark")),
	]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 21)
	var bad := 0
	for e in r.events:
		if int(e.damage) < 0:
			bad += 1
		if int(e.hp) < 0:
			bad += 1
		if int(e.hp) > int(e.max_hp) and String(e.kind) != "end":
			bad += 1
	eq(bad, 0, "no negative damage and no hp above max in the event stream")
	for s in r.player:
		if int(s.hp) < 0:
			bad += 1
	for s in r.enemy:
		if int(s.hp) < 0:
			bad += 1
	eq(bad, 0, "final states stay non-negative")


func test_energy_is_capped_at_one_hundred() -> void:
	var player := [entry("p1", card("pa", 90, 4, 6, "power", "overclock"))]
	var enemy := [entry("e1", card("ea", 90, 4, 6, "power", "bulwark"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 3)
	var bad := 0
	for e in r.events:
		if int(e.energy) < 0 or int(e.energy) > 100:
			bad += 1
	eq(bad, 0, "energy stays within 0..100 on every event")


# ------------------------------------------------------------------ targeting

func test_front_row_is_targeted_before_back_row() -> void:
	var player := [entry("p1", card("pa", 90, 8, 9, "power", "bulwark"))]
	var enemy := [
		entry("e_back", card("eb", 40, 1, 3, "power", "bulwark"), 1, 1, "back"),
		entry("e_front", card("ef", 40, 1, 3, "power", "bulwark"), 1, 1, "front"),
	]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 8)
	var hits := hits_on(r.events, "e_front")
	check(not hits.is_empty(), "front row unit was hit")
	eq(String(r.events[0].target), "e_front", "first strike targets the front row, not the back row")


func test_back_row_is_targeted_after_front_row_dies() -> void:
	var player := [entry("p1", card("pa", 90, 20, 9, "power", "bulwark"))]
	var enemy := [
		entry("e_front", card("ef", 0, 1, 3, "power", "bulwark"), 1, 1, "front"),
		entry("e_back", card("eb", 0, 1, 3, "power", "bulwark"), 1, 1, "back"),
	]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 8)
	check(not by_kind(r.events, "ko").is_empty(), "front row died")
	var last_hit: Dictionary = hits_on(r.events, "e_back")[0]
	eq(String(last_hit.target), "e_back", "strikes fall through to the back row")


func test_front_row_slot_order_picks_first_slot() -> void:
	var player := [entry("p1", card("pa", 90, 8, 9, "power", "bulwark"))]
	var enemy := [
		entry("e_a", card("ea", 40, 1, 3, "power", "bulwark"), 1, 1, "front"),
		entry("e_b", card("eb", 40, 1, 3, "power", "bulwark"), 1, 1, "front"),
	]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 8)
	eq(String(r.events[0].target), "e_a", "first front slot takes the hit")


# --------------------------------------------------------------------- skills

func test_bulwark_shield_absorbs_before_hp() -> void:
	var player := [entry("p1", card("pa", 200, 1, 5, "power", "bulwark"))]
	var enemy := [entry("e1", card("ea", 200, 2, 5, "technique", "cleave"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 11)
	var caster: Dictionary = state_of(r, "player", "p1")
	var shield_event: Dictionary = first_event(r.events, "shield", "p1")
	check(not shield_event.is_empty(), "bulwark emitted a shield event")
	eq(int(shield_event.shield), int(round(float(caster.max_hp) * 0.35)), "shield is 35 percent of max hp")

	var index: int = r.events.find(shield_event)
	var absorbed_hit: Dictionary = {}
	for i in range(index + 1, r.events.size()):
		var e: Dictionary = r.events[i]
		var kind := String(e.kind)
		if String(e.target) == "p1" and (kind == "attack" or kind == "skill"):
			absorbed_hit = e
			break
	check(not absorbed_hit.is_empty(), "bulwark caster was hit while shielded")
	eq(int(absorbed_hit.hp), int(shield_event.hp), "hp untouched while the shield still holds")
	check(int(absorbed_hit.shield) < int(shield_event.shield), "shield value dropped by the absorbed damage")


func test_cleave_applies_bleed_dot_for_three_ticks() -> void:
	var player := [entry("p1", card("pa", 30, 4, 6, "speed", "cleave"))]
	var enemy := [entry("e1", card("ea", 300, 1, 5, "power", "bulwark"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 12)
	var dots := by_kind(r.events, "dot")
	check(dots.size() >= 3, "bleed ticked at least three times")
	var total := 0
	for d in dots:
		eq(int(d.damage), 3, "bleed deals a flat 3 damage")
		eq(String(d.target), "e1", "bleed ticks on the cleave target")
		total += 1
		if total >= 3:
			break


func test_demolition_burn_scales_with_target_max_hp() -> void:
	var player := [entry("p1", card("pa", 40, 6, 6, "technique", "demolition"))]
	var enemy := [entry("e1", card("ea", 50, 1, 5, "power", "bulwark"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 13)
	var target: Dictionary = state_of(r, "enemy", "e1")
	var expected := int(round(float(target.max_hp) * 0.08))
	var dots := by_kind(r.events, "dot")
	check(not dots.is_empty(), "burn ticked")
	eq(int(dots[0].damage), expected, "burn is 8 percent of the target max hp")
	check(dots.size() >= 3, "burn ticks three times")


func test_unbreakable_heals_a_quarter_of_max_hp() -> void:
	var player := [entry("p1", card("pa", 100, 1, 5, "power", "unbreakable"))]
	var enemy := [entry("e1", card("ea", 200, 1, 5, "power", "bulwark"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 14)
	var caster: Dictionary = state_of(r, "player", "p1")
	var heal: Dictionary = {}
	for e in by_kind(r.events, "heal"):
		if String(e.actor) == "p1":
			heal = e
			break
	check(not heal.is_empty(), "unbreakable emitted a heal event")
	eq(int(heal.amount), int(round(float(caster.max_hp) * 0.25)), "heal is 25 percent of max hp")
	check(int(heal.hp) <= int(caster.max_hp), "heal never exceeds max hp")


func test_unbreakable_survives_one_lethal_hit_only() -> void:
	var player := [entry("p1", card("pa", 4, 1, 2, "power", "unbreakable"))]
	var enemy := [entry("e1", card("ea", 300, 20, 9, "speed", "cleave"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 15)
	var saved := 0
	for e in r.events:
		if bool(e.get("saved", false)):
			saved += 1
			eq(int(e.hp), 1, "survives a lethal hit at exactly 1 hp")
	eq(saved, 1, "the survival charge is spent exactly once")
	var dead: Dictionary = {}
	for e in by_kind(r.events, "ko"):
		if String(e.target) == "p1":
			dead = e
	check(not dead.is_empty(), "a second lethal hit kills the unbreakable unit")


func test_marksman_charged_shot_pierces_shield() -> void:
	var player := [entry("p1", card("pa", 300, 3, 5, "technique", "marksman"))]
	var enemy := [entry("e1", card("ea", 300, 1, 5, "power", "bulwark"))]
	var pierced := 0
	var checked_shots := 0
	var mults: Array = []
	for seed_value in [1, 2, 3]:
		var r: Dictionary = CombatEngine.simulate(player, enemy, seed_value)
		for e in r.events:
			if String(e.kind) != "attack" or String(e.actor) != "p1":
				continue
			if not bool(e.get("charged", false)):
				continue
			mults.append(float(e.get("mult", 0.0)))
			if int(e.shield) > 0:
				checked_shots += 1
				if int(e.shield) == int(e.get("shield_before", -1)):
					pierced += 1
	check(not mults.is_empty(), "marksman fired a charged shot")
	check(float(mults[0]) >= 2.2, "charged shot multiplies damage by at least x2.2")
	check(checked_shots > 0, "a charged shot landed on a shielded target")
	eq(pierced, checked_shots, "charged shots ignore the shield entirely")


func test_barrage_hits_target_plus_two_others() -> void:
	var player := [entry("p1", card("pa", 60, 6, 6, "technique", "barrage"))]
	var enemy := [
		entry("e1", card("ea", 300, 1, 3, "power", "bulwark")),
		entry("e2", card("eb", 300, 1, 3, "speed", "bulwark")),
		entry("e3", card("ec", 300, 1, 3, "power", "bulwark")),
	]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 16)
	var skill_event: Dictionary = {}
	for e in by_kind(r.events, "skill"):
		if String(e.actor) == "p1" and String(e.get("skill", "")) == "barrage":
			skill_event = e
			break
	check(not skill_event.is_empty(), "barrage cast emitted a skill event")
	var splash := 0
	for e in r.events:
		if String(e.kind) != "attack" or String(e.actor) != "p1":
			continue
		if int(e.t) == int(skill_event.t):
			splash += 1
			check(int(e.damage) < int(skill_event.damage), "splash hit is weaker than the main hit")
	eq(splash, 2, "barrage adds exactly two extra hits")


func test_overclock_strikes_twice_in_one_action() -> void:
	var player := [entry("p1", card("pa", 60, 4, 6, "speed", "overclock"))]
	var enemy := [entry("e1", card("ea", 400, 1, 3, "power", "bulwark"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 17)
	var skill_event: Dictionary = {}
	for e in by_kind(r.events, "skill"):
		if String(e.actor) == "p1":
			skill_event = e
			break
	check(not skill_event.is_empty(), "overclock cast emitted a skill event")
	var strikes := 0
	for e in r.events:
		if String(e.kind) == "attack" and String(e.actor) == "p1" and int(e.t) == int(skill_event.t):
			strikes += 1
	eq(strikes, 2, "overclock lands two immediate attacks")


func test_fortress_reduces_damage_and_reflects_twenty_percent() -> void:
	var player := [entry("p1", card("pa", 400, 6, 6, "power", "cleave"))]
	var enemy := [entry("e1", card("ea", 400, 1, 5, "power", "fortress"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 18)
	var reduced: Dictionary = {}
	for e in r.events:
		if String(e.target) != "e1":
			continue
		var kind := String(e.kind)
		if (kind == "attack" or kind == "skill") and is_equal_approx(float(e.get("reduction", 0.0)), 0.4):
			reduced = e
			break
	check(not reduced.is_empty(), "fortress reduced an incoming hit by 40 percent")
	var reflected := 0
	for e in r.events:
		if int(e.t) != int(reduced.t):
			continue
		if String(e.actor) == "e1" and String(e.target) == "p1" and String(e.kind) == "attack":
			eq(int(e.damage), int(round(float(reduced.damage) * 0.2)), "reflects 20 percent of the raw damage")
			reflected += 1
	eq(reflected, 1, "each fortress hit reflects once")


func test_every_skill_emits_a_skill_event() -> void:
	for skill_name in ALL_SKILLS:
		var player := [entry("p1", card("pa", 120, 3, 6, "power", skill_name))]
		var enemy := [entry("e1", card("ea", 400, 1, 3, "power", "bulwark"))]
		var r: Dictionary = CombatEngine.simulate(player, enemy, 19)
		var found := false
		for e in by_kind(r.events, "skill"):
			if String(e.actor) == "p1" and String(e.get("skill", "")) == skill_name:
				found = true
		check(found, "skill event emitted for %s" % skill_name)


# --------------------------------------------------------------------- endgame

func test_battle_ends_when_a_team_is_wiped() -> void:
	var player := [entry("p1", card("pa", 60, 20, 9, "power", "cleave"))]
	var enemy := [entry("e1", card("ea", 0, 1, 2, "power", "bulwark"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 20)
	eq(r.winner, &"player", "player wins after the enemy team is wiped")
	eq(r.enemy_alive, 0, "enemy team has nobody alive")
	check(r.player_alive > 0, "player team still has a survivor")
	eq(r.enemy_hp, 0, "wiped team hp is zero")
	var last: Dictionary = r.events[r.events.size() - 1]
	eq(String(last.kind), "end", "last event is the end event")
	eq(last.winner, &"player", "end event carries the winner")


func test_no_winner_is_reported_before_the_end_event() -> void:
	var player := [entry("p1", card("pa", 30, 7, 8, "speed", "cleave"))]
	var enemy := [entry("e1", card("ea", 30, 5, 6, "power", "demolition"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 22)
	eq(by_kind(r.events, "end").size(), 1, "exactly one end event")
	var premature := 0
	for i in range(r.events.size() - 1):
		var e: Dictionary = r.events[i]
		if String(e.kind) == "end" or e.has("winner"):
			premature += 1
	eq(premature, 0, "no winner or end marker appears before the final event")


func test_cap_sixty_actions_awards_the_higher_hp_fraction() -> void:
	var player := [entry("p1", card("pa", 400, 0, 5, "power", "marksman"), 1, 1, "front", {"atk_bonus": -1.0})]
	var enemy := [entry("e1", card("ea", 400, 0, 5, "power", "marksman"))]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 23)
	eq(r.actions, 60, "battle stops at the 60 action cap")
	var p_state: Dictionary = state_of(r, "player", "p1")
	var e_state: Dictionary = state_of(r, "enemy", "e1")
	check(int(p_state.hp) < int(p_state.max_hp), "player took damage")
	eq(int(e_state.hp), int(e_state.max_hp), "enemy is untouched")
	eq(r.winner, &"enemy", "untouched team wins the hp fraction tiebreak")
	check(r.actions == 60 and int(r.player_alive) > 0 and int(r.enemy_alive) > 0, "nobody died before the cap")


func test_equal_hp_fraction_at_cap_is_a_draw() -> void:
	var player := [entry("p1", card("pa", 400, 0, 5, "power", "fortress"), 1, 1, "front", {"atk_bonus": -1.0})]
	var enemy := [entry("e1", card("ea", 400, 0, 5, "power", "fortress"), 1, 1, "front", {"atk_bonus": -1.0})]
	var r: Dictionary = CombatEngine.simulate(player, enemy, 24)
	eq(r.actions, 60, "battle reaches the cap")
	eq(by_kind(r.events, "ko").size(), 0, "nobody died")
	eq(r.winner, &"draw", "equal hp fractions end in a draw")
	var last: Dictionary = r.events[r.events.size() - 1]
	eq(last.winner, &"draw", "end event reports the draw")


func test_unbreakable_cleanses_dot_before_next_action() -> void:
	var u: Dictionary = CombatEngine.unit_state(entry("u", card("u", 30, 3, 6, "power", "unbreakable")), {})
	u.team = "player"
	u.hp = 20
	u.statuses.append({"kind": "burn", "turns": 3, "damage": 5, "source": "e", "source_name": "Enemy", "team": "enemy"})
	var foe: Dictionary = CombatEngine.unit_state(entry("e", card("e", 30, 3, 6, "power", "")), {})
	foe.team = "enemy"
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	CombatEngine._cast(events, 1, u, foe, [foe], rng)
	eq(u.statuses.size(), 0, "unbreakable cleanses DOT")
	eq(u.hp, 73, "unbreakable heals rounded quarter of 210 HP")
	CombatEngine._dot_start(events, 2, u)
	eq(by_kind(events, "dot").size(), 0, "cleansed DOT never ticks again")


func test_defenses_last_through_three_own_actions() -> void:
	var u: Dictionary = CombatEngine.unit_state(entry("u", card("u", 30, 3, 6, "power", "bulwark")), {})
	u.team = "player"
	var foe: Dictionary = CombatEngine.unit_state(entry("e", card("e", 30, 3, 6, "power", "")), {})
	foe.team = "enemy"
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	CombatEngine._cast(events, 1, u, foe, [foe], rng)
	CombatEngine._expire_defenses(u)
	for action in range(1, 4):
		check(int(u.shield) > 0, "shield remains during own action %d" % action)
		CombatEngine._expire_defenses(u)
	eq(u.shield, 0, "shield expires after the third own action")


func test_dot_can_kill_and_emits_ko_after_dot() -> void:
	var u: Dictionary = CombatEngine.unit_state(entry("u", card("u", 0, 1, 3, "power", "")), {})
	u.team = "player"
	u.hp = 2
	u.statuses.append({"kind": "bleed", "turns": 3, "damage": 3, "source": "e", "source_name": "Enemy", "team": "enemy"})
	var events: Array = []
	CombatEngine._dot_start(events, 1, u)
	eq(u.hp, 0, "lethal DOT clamps to zero")
	eq(u.alive, false, "DOT kills")
	eq(events[0].kind, "dot", "DOT emitted first")
	eq(events[1].kind, "ko", "KO immediately follows lethal DOT")


func test_five_units_each_replay_without_mutating_lineups() -> void:
	var player: Array = []
	var enemy: Array = []
	for i in range(5):
		player.append(entry("p%d" % i, card("p", 35, 4, i + 2, "speed", ALL_SKILLS[i]), 1, 1, "front" if i < 2 else "back"))
		enemy.append(entry("e%d" % i, card("e", 35, 4, i + 2, "power", ALL_SKILLS[7 - i]), 1, 1, "front" if i < 2 else "back"))
	var before: String = var_to_str([player, enemy])
	var r: Dictionary = CombatEngine.simulate(player, enemy, 81)
	eq(r.player.size(), 5, "five player states")
	eq(r.enemy.size(), 5, "five enemy states")
	eq(var_to_str([player, enemy]), before, "input lineups not mutated")
	eq(r.events, CombatEngine.simulate(player, enemy, 81).events, "5v5 determinism")
