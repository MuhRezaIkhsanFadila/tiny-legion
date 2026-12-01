class_name CardData
extends RefCounted

# Data template kartu robot untuk duel. Field: id, name, tier, cost, hp, atk, init, range, type, skill.
# type: "power" | "speed" | "technique"  (power > speed > technique > power)
# skill: "overclock" | "bulwark" | "marksman" | "cleave" | "fortress" | "barrage" | "unbreakable" | "demolition"
const CARDS := [
	{"id": "drone", "name": "Drone", "tier": 1, "cost": 1, "hp": 3, "atk": 1, "init": 6, "range": 1, "type": "speed", "skill": "overclock", "element": "udara"},
	{"id": "bot", "name": "Bot", "tier": 1, "cost": 2, "hp": 15, "atk": 2, "init": 3, "range": 1, "type": "power", "skill": "bulwark", "element": "tanah"},
	{"id": "sniper", "name": "Sniper", "tier": 1, "cost": 2, "hp": 6, "atk": 4, "init": 5, "range": 3, "type": "technique", "skill": "marksman", "element": "petir"},
	{"id": "racer", "name": "Racer", "tier": 1, "cost": 1, "hp": 4, "atk": 2, "init": 7, "range": 1, "type": "speed", "skill": "cleave", "element": "udara"},
	{"id": "wasp", "name": "Wasp", "tier": 1, "cost": 2, "hp": 5, "atk": 3, "init": 6, "range": 2, "type": "speed", "skill": "overclock", "element": "api"},
	{"id": "blade", "name": "Blade", "tier": 2, "cost": 3, "hp": 5, "atk": 5, "init": 6, "range": 1, "type": "speed", "skill": "cleave", "element": "cahaya"},
	{"id": "hammer", "name": "Hammer", "tier": 2, "cost": 3, "hp": 18, "atk": 4, "init": 2, "range": 1, "type": "power", "skill": "bulwark", "element": "tanah"},
	{"id": "guard", "name": "Guard", "tier": 2, "cost": 4, "hp": 31, "atk": 3, "init": 2, "range": 1, "type": "power", "skill": "fortress", "element": "logam"},
	{"id": "artillery", "name": "Artillery", "tier": 2, "cost": 4, "hp": 7, "atk": 5, "init": 4, "range": 3, "type": "technique", "skill": "barrage", "element": "air"},
	{"id": "turret", "name": "Turret", "tier": 2, "cost": 5, "hp": 7, "atk": 4, "init": 4, "range": 3, "type": "technique", "skill": "barrage", "element": "logam"},
	{"id": "titan", "name": "Titan", "tier": 3, "cost": 6, "hp": 28, "atk": 4, "init": 1, "range": 1, "type": "power", "skill": "unbreakable", "element": "es"},
	{"id": "bomber", "name": "Bomber", "tier": 3, "cost": 6, "hp": 10, "atk": 6, "init": 3, "range": 3, "type": "technique", "skill": "demolition", "element": "api"},
]


static func get_card(id: String) -> Dictionary:
	for c in CARDS:
		if c.id == id:
			return c
	return {}


static func random_card(pool: Array) -> Dictionary:
	if pool.is_empty():
		return {}
	return pool[randi() % pool.size()]


static func pool_by_tier(tiers: Array) -> Array:
	var result := []
	for c in CARDS:
		if c.tier in tiers:
			result.append(c)
	return result
