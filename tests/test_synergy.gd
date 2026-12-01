extends "res://tests/test_base.gd"


func test_empty_lineup_has_no_bonuses_or_labels() -> void:
	var synergy = load("res://scripts/synergy.gd")
	var result: Dictionary = synergy.compute([])
	eq(result.counts, {"power": 0, "technique": 0, "speed": 0}, "empty counts")
	eq(result.tiers, {"power": 0, "technique": 0, "speed": 0}, "empty tiers")
	eq(result.hp_bonus, 0.0, "empty power bonus")
	eq(result.atk_bonus, 0.0, "empty technique bonus")
	eq(result.gauge_bonus, 0, "empty speed bonus")
	eq(result.labels, [], "empty labels")


func test_counts_distinct_card_ids_from_plain_and_wrapped_entries() -> void:
	var synergy = load("res://scripts/synergy.gd")
	var result: Dictionary = synergy.compute([
		{"id": "bot", "type": "power"},
		{"card": {"id": "guard", "type": "power"}},
		{"id": "bot", "type": "power"},
		{"card": {"id": "sniper", "type": "technique"}},
	])
	eq(result.counts, {"power": 2, "technique": 1, "speed": 0}, "duplicate hero does not count twice")
	eq(result.tiers, {"power": 2, "technique": 0, "speed": 0}, "two distinct power heroes activate tier two")
	eq(result.hp_bonus, 0.12, "power tier two grants HP bonus")
	eq(result.labels, ["POWER 2"], "active tier has label")


func test_highest_tier_bonuses_and_labels_are_deterministic() -> void:
	var synergy = load("res://scripts/synergy.gd")
	var result: Dictionary = synergy.compute([
		{"id": "p1", "type": "power"}, {"id": "p2", "type": "power"}, {"id": "p3", "type": "power"}, {"id": "p4", "type": "power"},
		{"id": "t1", "type": "technique"}, {"id": "t2", "type": "technique"}, {"id": "t3", "type": "technique"}, {"id": "t4", "type": "technique"},
		{"id": "s1", "type": "speed"}, {"id": "s2", "type": "speed"}, {"id": "s3", "type": "speed"}, {"id": "s4", "type": "speed"},
	])
	eq(result.tiers, {"power": 4, "technique": 4, "speed": 4}, "four distinct custom IDs activate all tier fours")
	eq(result.hp_bonus, 0.25, "power tier four replaces tier two bonus")
	eq(result.atk_bonus, 0.30, "technique tier four grants attack bonus")
	eq(result.gauge_bonus, 16, "speed tier four grants gauge bonus")
	eq(result.labels, ["POWER 4", "TECH 4", "SPEED 4"], "labels use stable type order")


func test_malformed_entries_do_not_create_synergy() -> void:
	var synergy = load("res://scripts/synergy.gd")
	var result: Dictionary = synergy.compute([{}, {"id": "bad"}, {"id": "x", "type": "other"}, {"card": "bad"}])
	eq(result.counts, {"power": 0, "technique": 0, "speed": 0}, "invalid entries ignored")
