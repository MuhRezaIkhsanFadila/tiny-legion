extends "res://tests/test_base.gd"

const DuelEngine = preload("res://scripts/card_duel_engine.gd")


class FixedRng:
	extends RefCounted
	var values: Array[float]
	var calls := 0

	func _init(next_values: Array[float]) -> void:
		values = next_values

	func randf_range(from: float, to: float) -> float:
		var value := values[calls]
		calls += 1
		return clampf(value, from, to)


func card(id: String, hp: float, atk: float, initiative: float, attack_range: float, type: StringName, skill: StringName = &"") -> Dictionary:
	return {
		"id": id,
		"hp": hp,
		"atk": atk,
		"init": initiative,
		"range": attack_range,
		"type": type,
		"skill": skill,
	}


func test_base_power_formula() -> void:
	var result: float = DuelEngine.calculate_base({"hp": 8, "atk": 2, "init": 3, "range": 1})
	eq(result, 12.05, "8*.35 + 2*2 + 3*1.25 + 1*1.5")


func test_type_matchups_are_cyclic() -> void:
	eq(DuelEngine.type_modifier(&"power", &"speed"), 1.25, "power advantage")
	eq(DuelEngine.type_modifier(&"speed", &"power"), 0.85, "speed disadvantage")
	eq(DuelEngine.type_modifier(&"speed", &"technique"), 1.25, "speed advantage")
	eq(DuelEngine.type_modifier(&"technique", &"speed"), 0.85, "technique disadvantage")
	eq(DuelEngine.type_modifier(&"technique", &"power"), 1.25, "technique advantage")
	eq(DuelEngine.type_modifier(&"power", &"technique"), 0.85, "power disadvantage")
	eq(DuelEngine.type_modifier(&"power", &"power"), 1.0, "neutral")


func test_calculate_applies_level_and_returns_pre_variation_breakdown() -> void:
	var unit := card("unit", 8, 2, 3, 1, &"power")
	var opponent := card("opponent", 8, 2, 3, 1, &"speed")
	var result: Dictionary = DuelEngine.calculate(unit, 2, opponent, 1, FixedRng.new([1.0]))
	eq(result.score, 22.59375, "base, level, and type score before variation")
	eq(result.breakdown, ["Base: 12.05", "Level x1.50", "Type x1.25"], "exact breakdown")


func test_overclock_doubles_initiative_contribution() -> void:
	var result: Dictionary = DuelEngine.calculate(card("drone", 0, 0, 4, 0, &"power", &"overclock"), 1, card("enemy", 0, 0, 0, 0, &"power"), 1, FixedRng.new([1.0]))
	eq(result.score, 10.0, "initiative contribution doubled")
	eq(result.breakdown, ["Base: 5.00", "Level x1.00", "Type x1.00", "Overclock: initiative x2"], "exact skill label")


func test_bulwark_increases_hp_contribution() -> void:
	var result: Dictionary = DuelEngine.calculate(card("bot", 10, 0, 0, 0, &"power", &"bulwark"), 1, card("enemy", 0, 0, 0, 0, &"power"), 1, FixedRng.new([1.0]))
	eq(result.score, 4.55, "HP contribution increased by 30 percent")
	eq(result.breakdown, ["Base: 3.50", "Level x1.00", "Type x1.00", "Bulwark: HP +30%"], "exact skill label")


func test_marksman_increases_attack_against_power() -> void:
	var result: Dictionary = DuelEngine.calculate(card("sniper", 0, 10, 0, 0, &"speed", &"marksman"), 1, card("enemy", 0, 0, 0, 0, &"power"), 1, FixedRng.new([1.0]))
	eq(result.score, 22.95, "ATK contribution increased before disadvantage")
	eq(result.breakdown, ["Base: 20.00", "Level x1.00", "Type x0.85", "Marksman: ATK +35% vs Power"], "exact skill label")


func test_cleave_increases_final_power() -> void:
	var result: Dictionary = DuelEngine.calculate(card("blade", 0, 5, 0, 0, &"power", &"cleave"), 1, card("enemy", 0, 0, 0, 0, &"power"), 1, FixedRng.new([1.0]))
	eq(result.score, 12.0, "final power increased by 20 percent")
	eq(result.breakdown, ["Base: 10.00", "Level x1.00", "Type x1.00", "Cleave: power +20%"], "exact skill label")


func test_fortress_caps_opponent_advantage() -> void:
	var result: Dictionary = DuelEngine.calculate(card("attacker", 0, 5, 0, 0, &"power"), 1, card("guard", 0, 0, 0, 0, &"speed", &"fortress"), 1, FixedRng.new([1.0]))
	eq(result.score, 11.0, "opponent advantage capped at ten percent")
	eq(result.breakdown, ["Base: 10.00", "Level x1.00", "Type x1.10", "Fortress: opponent advantage capped"], "exact skill label")


func test_own_skill_and_opposing_fortress_preserve_both_modifiers() -> void:
	var result: Dictionary = DuelEngine.calculate(card("blade", 0, 5, 0, 0, &"power", &"cleave"), 1, card("guard", 0, 0, 0, 0, &"speed", &"fortress"), 1, FixedRng.new([1.0]))
	eq(result.score, 13.2, "fortress cap applies before cleave bonus")
	eq(result.breakdown, ["Base: 10.00", "Level x1.00", "Type x1.10", "Fortress: opponent advantage capped", "Cleave: power +20%"], "all modifier labels preserved in application order")


func test_barrage_adds_three_times_range() -> void:
	var result: Dictionary = DuelEngine.calculate(card("artillery", 0, 0, 0, 4, &"power", &"barrage"), 1, card("enemy", 0, 0, 0, 0, &"power"), 1, FixedRng.new([1.0]))
	eq(result.score, 18.0, "range times three added")
	eq(result.breakdown, ["Base: 6.00", "Level x1.00", "Type x1.00", "Barrage: range x3 added"], "exact skill label")


func test_unbreakable_ignores_disadvantage() -> void:
	var result: Dictionary = DuelEngine.calculate(card("titan", 0, 5, 0, 0, &"speed", &"unbreakable"), 1, card("enemy", 0, 0, 0, 0, &"power"), 1, FixedRng.new([1.0]))
	eq(result.score, 10.0, "own disadvantage ignored")
	eq(result.breakdown, ["Base: 10.00", "Level x1.00", "Type x1.00", "Unbreakable: disadvantage ignored"], "exact skill label")


func test_demolition_increases_power_and_reduces_hp_contribution() -> void:
	var result: Dictionary = DuelEngine.calculate(card("bomber", 10, 0, 0, 0, &"power", &"demolition"), 1, card("enemy", 0, 0, 0, 0, &"power"), 1, FixedRng.new([1.0]))
	eq(result.score, 4.095, "HP contribution reduced then final power increased")
	eq(result.breakdown, ["Base: 3.50", "Level x1.00", "Type x1.00", "Demolition: HP -10%, power +30%"], "exact skill label")


func test_duel_rolls_independently_and_returns_result() -> void:
	var player := {"card": card("player", 0, 5, 0, 0, &"power"), "level": 1}
	var enemy := {"card": card("enemy", 0, 5, 0, 0, &"power"), "level": 1}
	var rng := FixedRng.new([1.05, 0.95])
	var result: Dictionary = DuelEngine.duel(player, enemy, rng)
	eq(rng.calls, 2, "each side rolls independently")
	eq(result.player_score, 10.5, "player variation")
	eq(result.enemy_score, 9.5, "enemy variation")
	eq(result.winner, &"player", "winner")
	eq(result.prediction, &"balanced", "prediction uses pre-variation scores")
	eq(result.player_breakdown[-1], "Variation x1.050", "player variation breakdown")
	eq(result.enemy_breakdown[-1], "Variation x0.950", "enemy variation breakdown")


func test_duel_rounds_final_scores_to_one_decimal_and_can_draw() -> void:
	var player := {"card": card("player", 0, 1, 0, 0, &"power"), "level": 1}
	var enemy := {"card": card("enemy", 0, 1, 0, 0, &"power"), "level": 1}
	var result: Dictionary = DuelEngine.duel(player, enemy, FixedRng.new([1.03, 1.03]))
	eq(result.player_score, 2.1, "player rounded")
	eq(result.enemy_score, 2.1, "enemy rounded")
	eq(result.winner, &"draw", "equal rounded scores draw")


func test_prediction_thresholds() -> void:
	var base := card("base", 0, 5, 0, 0, &"power")
	eq(DuelEngine.prediction({"card": base, "level": 2}, {"card": base, "level": 1}), &"advantageous", "ratio at least 1.12")
	eq(DuelEngine.prediction({"card": base, "level": 1}, {"card": base, "level": 2}), &"risky", "ratio at most 0.88")
	eq(DuelEngine.prediction({"card": base, "level": 1}, {"card": base, "level": 1}), &"balanced", "middle ratio")


func test_prediction_balances_two_zero_scores() -> void:
	var zero := card("zero", 0, 0, 0, 0, &"power")
	eq(DuelEngine.prediction({"card": zero, "level": 1}, {"card": zero, "level": 1}), &"balanced", "zero versus zero has no advantage")


func test_prediction_is_advantageous_with_positive_score_against_zero() -> void:
	var positive := card("positive", 0, 1, 0, 0, &"power")
	var zero := card("zero", 0, 0, 0, 0, &"power")
	eq(DuelEngine.prediction({"card": positive, "level": 1}, {"card": zero, "level": 1}), &"advantageous", "positive score beats zero without division")
