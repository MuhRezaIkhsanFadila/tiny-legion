class_name Synergy
extends RefCounted


static func compute(lineup: Array) -> Dictionary:
	var ids_by_type := {"power": {}, "technique": {}, "speed": {}}
	for entry in lineup:
		var card: Variant = entry.get("card", entry) if entry is Dictionary else null
		if not card is Dictionary:
			continue
		var id = card.get("id", "")
		var type = card.get("type", "")
		if not id is String or id.is_empty() or type not in ids_by_type:
			continue
		ids_by_type[type][id] = true
	var counts := {}
	var tiers := {}
	for type in ["power", "technique", "speed"]:
		counts[type] = ids_by_type[type].size()
		tiers[type] = 4 if counts[type] >= 4 else (2 if counts[type] >= 2 else 0)
	var labels: Array = []
	if tiers.power > 0:
		labels.append("POWER %d" % tiers.power)
	if tiers.technique > 0:
		labels.append("TECH %d" % tiers.technique)
	if tiers.speed > 0:
		labels.append("SPEED %d" % tiers.speed)
	return {
		"counts": counts,
		"tiers": tiers,
		"hp_bonus": 0.25 if tiers.power == 4 else (0.12 if tiers.power == 2 else 0.0),
		"atk_bonus": 0.30 if tiers.technique == 4 else (0.15 if tiers.technique == 2 else 0.0),
		"gauge_bonus": 16 if tiers.speed == 4 else (8 if tiers.speed == 2 else 0),
		"labels": labels,
	}


# --- Element synergy (PRD 4.6A) -------------------------------------------------
# Two distinct heroes sharing one element: that element's status effect +8%.
# Three or more distinct heroes: status effect +15% and status duration +1 round.
# Pure data only: no nodes, no UI, no global state, input is never mutated.

const ELEMENT_ORDER := ["api", "air", "udara", "tanah", "petir", "es", "logam", "cahaya"]
const ELEMENT_META_KEYS := ["dominant_element", "dominant_count", "active_elements"]
const ELEMENT_TWO_MULTIPLIER := 1.08
const ELEMENT_THREE_MULTIPLIER := 1.15


static func _card_of(entry: Variant) -> Dictionary:
	if not entry is Dictionary:
		return {}
	var card: Variant = entry.get("card", entry)
	return card if card is Dictionary else {}


static func _ordered_elements(counts_by_element: Dictionary) -> Array:
	var ordered: Array = []
	for element in ELEMENT_ORDER:
		if counts_by_element.has(element):
			ordered.append(element)
	for element in counts_by_element.keys():
		if element not in ordered:
			ordered.append(element)
	return ordered


# Returns one entry per element with two or more distinct heroes:
#   {element: {"count", "effect_multiplier", "duration_bonus"}, ...,
#    "dominant_element", "dominant_count", "active_elements"}
# Elements with a single hero are omitted. dominant_element is "" when no
# element reaches two heroes; ties resolve by ELEMENT_ORDER.
static func element_bonus(entries: Array) -> Dictionary:
	var ids_by_element := {}
	for entry in entries:
		var card: Dictionary = _card_of(entry)
		if card.is_empty():
			continue
		var id := str(card.get("id", ""))
		var element := str(card.get("element", "")).to_lower().strip_edges()
		if id.is_empty() or element.is_empty():
			continue
		if not ids_by_element.has(element):
			ids_by_element[element] = {}
		ids_by_element[element][id] = true
	var result := {}
	var active: Array = []
	var dominant := ""
	var dominant_count := 0
	for element in _ordered_elements(ids_by_element):
		var count: int = ids_by_element[element].size()
		if count < 2:
			continue
		active.append(element)
		result[element] = {
			"count": count,
			"effect_multiplier": ELEMENT_THREE_MULTIPLIER if count >= 3 else ELEMENT_TWO_MULTIPLIER,
			"duration_bonus": 1 if count >= 3 else 0,
		}
		if count > dominant_count:
			dominant = element
			dominant_count = count
	result["dominant_element"] = dominant
	result["dominant_count"] = dominant_count
	result["active_elements"] = active
	return result


# One UI-ready line per active element, e.g. "API 3 (+15%, +1T) · AIR 2 (+8%)".
# Empty string when no element synergy is active.
static func element_summary(entries: Array) -> String:
	var bonus: Dictionary = element_bonus(entries)
	var parts: Array = []
	for element in bonus.active_elements:
		var info: Dictionary = bonus[element]
		var percent: int = roundi((float(info.effect_multiplier) - 1.0) * 100.0)
		var part: String = "%s %d (+%d%%)" % [String(element).to_upper(), int(info.count), percent]
		if int(info.duration_bonus) > 0:
			part = part.substr(0, part.length() - 1) + ", +%dT)" % int(info.duration_bonus)
		parts.append(part)
	return " · ".join(parts)
