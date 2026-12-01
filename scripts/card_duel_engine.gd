class_name CardDuelEngine
extends RefCounted

const HP_WEIGHT := 0.55
const ATK_WEIGHT := 1.8
const INIT_WEIGHT := 0.9
const RANGE_WEIGHT := 0.8
const ADVANTAGE := 1.25
const DISADVANTAGE := 0.75
const LEVEL_MULTIPLIERS := [1.0, 1.5, 2.0]


static func calculate_base(card: Dictionary) -> float:
	return card.hp * HP_WEIGHT + card.atk * ATK_WEIGHT + card.init * INIT_WEIGHT + card.range * RANGE_WEIGHT


static func type_modifier(type: StringName, opposing_type: StringName) -> float:
	if (type == &"power" and opposing_type == &"speed") or (type == &"speed" and opposing_type == &"technique") or (type == &"technique" and opposing_type == &"power"):
		return ADVANTAGE
	if (opposing_type == &"power" and type == &"speed") or (opposing_type == &"speed" and type == &"technique") or (opposing_type == &"technique" and type == &"power"):
		return DISADVANTAGE
	return 1.0


static func calculate(card: Dictionary, level: int, opposing_card: Dictionary, _opposing_level: int, _rng: Variant) -> Dictionary:
	var base := calculate_base(card)
	var level_modifier: float = LEVEL_MULTIPLIERS[level - 1]
	var matchup := type_modifier(card.type, opposing_card.type)
	var skill: StringName = card.skill
	var opposing_skill: StringName = opposing_card.skill
	var score := base
	var skill_labels: Array[String] = []
	# Catatan nilai per baris: pembaca harus bisa menelusuri Base -> FINAL.
	var skill_notes: Array[String] = []

	match skill:
		&"overclock":
			var overclock_bonus: float = card.init * INIT_WEIGHT
			score += overclock_bonus
			skill_labels.append("Overclock: initiative x2")
			skill_notes.append("+%.2f" % overclock_bonus)
		&"bulwark":
			var bulwark_bonus: float = card.hp * HP_WEIGHT * 0.3
			score += bulwark_bonus
			skill_labels.append("Bulwark: HP +30%")
			skill_notes.append("+%.2f" % bulwark_bonus)
		&"marksman":
			if opposing_card.type == &"power":
				var marksman_bonus: float = card.atk * ATK_WEIGHT * 0.35
				score += marksman_bonus
				skill_labels.append("Marksman: ATK +35% vs Power")
				skill_notes.append("+%.2f" % marksman_bonus)
		&"barrage":
			var barrage_bonus: float = card.range * 2.0
			score += barrage_bonus
			skill_labels.append("Barrage: range x2 added")
			skill_notes.append("+%.2f" % barrage_bonus)
		&"demolition":
			var demolition_penalty: float = card.hp * HP_WEIGHT * 0.1
			score -= demolition_penalty
			skill_labels.append("Demolition: HP -10%, power +15%")
			skill_notes.append("-%.2f, x1.15" % demolition_penalty)

	if opposing_skill == &"fortress" and matchup == ADVANTAGE:
		matchup = 1.10
		skill_labels.push_front("Fortress: opponent advantage capped")
		skill_notes.push_front("cap x1.10")
	elif skill == &"unbreakable" and matchup == DISADVANTAGE:
		matchup = 1.0
		skill_labels.append("Unbreakable: disadvantage ignored")
		skill_notes.append("abai x0.75")

	score *= level_modifier * matchup
	if skill == &"cleave":
		score *= 1.18
		skill_labels.append("Cleave: power +18%")
		skill_notes.append("x1.18")
	elif skill == &"demolition":
		score *= 1.15

	var breakdown := ["Base: %.2f" % base, "Level x%.2f" % level_modifier, "Type x%.2f" % matchup]
	var notes := ["", "", ""]
	breakdown.append_array(skill_labels)
	notes.append_array(skill_notes)
	return {"score": score, "breakdown": breakdown, "notes": notes}


static func duel(player: Dictionary, enemy: Dictionary, rng: Variant) -> Dictionary:
	var player_result := calculate(player.card, player.level, enemy.card, enemy.level, rng)
	var enemy_result := calculate(enemy.card, enemy.level, player.card, player.level, rng)
	var player_variation: float = rng.randf_range(0.95, 1.05)
	var enemy_variation: float = rng.randf_range(0.95, 1.05)
	var player_score: float = snappedf(player_result.score * player_variation, 0.1)
	var enemy_score: float = snappedf(enemy_result.score * enemy_variation, 0.1)
	var winner: StringName = &"draw"
	if player_score > enemy_score:
		winner = &"player"
	elif enemy_score > player_score:
		winner = &"enemy"
	player_result.breakdown.append("Variation x%.3f" % player_variation)
	enemy_result.breakdown.append("Variation x%.3f" % enemy_variation)
	player_result.notes.append("")
	enemy_result.notes.append("")
	return {
		"player_score": player_score,
		"enemy_score": enemy_score,
		"player_breakdown": player_result.breakdown,
		"enemy_breakdown": enemy_result.breakdown,
		"player_notes": player_result.notes,
		"enemy_notes": enemy_result.notes,
		"winner": winner,
		"prediction": _prediction_from_scores(player_result.score, enemy_result.score),
	}


static func prediction(player: Dictionary, enemy: Dictionary) -> StringName:
	var player_result := calculate(player.card, player.level, enemy.card, enemy.level, null)
	var enemy_result := calculate(enemy.card, enemy.level, player.card, player.level, null)
	return _prediction_from_scores(player_result.score, enemy_result.score)


static func _prediction_from_scores(player_score: float, enemy_score: float) -> StringName:
	if enemy_score <= 0.0:
		return &"advantageous" if player_score > 0.0 else &"balanced"
	var ratio := player_score / enemy_score
	if ratio >= 1.12:
		return &"advantageous"
	if ratio <= 0.88:
		return &"risky"
	return &"balanced"
