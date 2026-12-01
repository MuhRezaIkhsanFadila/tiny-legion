class_name CombatEngine
extends RefCounted

const LEVEL := [1.0, 1.25, 1.5]
const STARS := [1.0, 1.4, 1.8]
const BEATS := {"power": "speed", "speed": "technique", "technique": "power"}


static func unit_state(entry: Dictionary, synergy_bonus: Dictionary) -> Dictionary:
	var card: Dictionary = entry.get("card", {})
	var bonus: Dictionary = entry.get("bonus", {}).duplicate()
	bonus.merge(synergy_bonus, true)
	var scale: float = LEVEL[clampi(int(entry.get("level", 1)), 1, 3) - 1] * STARS[clampi(int(entry.get("stars", 1)), 1, 3) - 1]
	var hp: int = maxi(1, roundi((30.0 + float(card.get("hp", 0)) * 6.0) * scale * (1.0 + float(bonus.get("hp_bonus", 0.0)))))
	var skill: String = card.get("skill", "")
	return {
		"uid": entry.get("uid", ""), "card_id": card.get("id", ""),
		"name": card.get("name", card.get("id", "")), "type": String(card.get("type", "")).to_lower(),
		"skill": skill, "element": String(card.get("element", "")).to_lower(), "row": entry.get("row", "front"), "max_hp": hp, "hp": hp,
		"atk": maxi(0, roundi((float(card.get("atk", 0)) * 3.0 + 4.0) * scale * (1.0 + float(bonus.get("atk_bonus", 0.0))))),
		"init": float(card.get("init", 1)), "energy": 0, "shield": 0, "alive": true,
		"revives": 1 if skill == "unbreakable" else 0, "statuses": [], "element_status": {}, "element_status_fresh": false,
		"gauge": 0.0, "gauge_bonus": float(bonus.get("gauge_bonus", 0.0)),
		"shield_turns": 0, "shield_fresh": false, "fortress_turns": 0, "fortress_fresh": false, "charged": false,
	}


static func simulate(player_lineup: Array, enemy_lineup: Array, seed: int) -> Dictionary:
	var player: Array = []
	var enemy: Array = []
	for entry in player_lineup:
		var unit: Dictionary = unit_state(entry, entry.get("synergy_bonus", {}))
		unit.team = "player"
		player.append(unit)
	for entry in enemy_lineup:
		var unit: Dictionary = unit_state(entry, entry.get("synergy_bonus", {}))
		unit.team = "enemy"
		enemy.append(unit)
	var all: Array = player + enemy
	var events: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var actions: int = 0
	while actions < 60 and _alive(player) > 0 and _alive(enemy) > 0:
		var actor: Dictionary = {}
		for unit in all:
			if unit.alive and float(unit.gauge) >= 100.0 and (actor.is_empty() or float(unit.gauge) > float(actor.gauge)):
				actor = unit
		if actor.is_empty():
			var progressing: bool = false
			for unit in all:
				if unit.alive:
					var gain: float = maxf(0.0, float(unit.init) + float(unit.gauge_bonus))
					unit.gauge += gain
					progressing = progressing or gain > 0.0
			if not progressing:
				break
			continue
		actions += 1
		actor.gauge -= 100.0
		_dot_start(events, actions, actor)
		if not actor.alive or _alive(player) == 0 or _alive(enemy) == 0:
			continue
		_expire_defenses(actor, events, actions)
		actor.energy = mini(100, int(actor.energy) + 25)
		var opponents: Array = enemy if actor.team == "player" else player
		var target: Dictionary = _target(opponents, actor.skill == "marksman")
		if int(actor.energy) >= 100 and not String(actor.skill).is_empty():
			actor.energy = 0
			_cast(events, actions, actor, target, opponents, rng)
		else:
			var charged: bool = actor.charged
			actor.charged = false
			var mult: float = 2.2 * (1.25 if target.type == "power" else 1.0) if charged else 1.0
			_strike(events, actions, actor, target, rng, mult, "attack", charged)
	var p: Dictionary = _totals(player)
	var e: Dictionary = _totals(enemy)
	var winner: StringName = &"draw"
	if int(p.alive) > 0 and int(e.alive) == 0:
		winner = &"player"
	elif int(e.alive) > 0 and int(p.alive) == 0:
		winner = &"enemy"
	else:
		var left: int = int(p.hp) * int(e.max_hp)
		var right: int = int(e.hp) * int(p.max_hp)
		if left > right:
			winner = &"player"
		elif right > left:
			winner = &"enemy"
	var end: Dictionary = _event(actions, "end", {}, {}, 0, "Pertempuran selesai")
	end.winner = winner
	events.append(end)
	return {"events": events, "player": player, "enemy": enemy, "winner": winner, "actions": actions,
		"player_hp": p.hp, "enemy_hp": e.hp, "player_max_hp": p.max_hp, "enemy_max_hp": e.max_hp,
		"player_alive": p.alive, "enemy_alive": e.alive}


static func _alive(units: Array) -> int:
	var count: int = 0
	for unit in units:
		if unit.alive:
			count += 1
	return count


static func _totals(units: Array) -> Dictionary:
	var result: Dictionary = {"hp": 0, "max_hp": 0, "alive": _alive(units)}
	for unit in units:
		result.hp += int(unit.hp)
		result.max_hp += int(unit.max_hp)
	return result


static func _target(units: Array, marksman: bool = false) -> Dictionary:
	if marksman:
		for unit in units:
			if unit.alive and unit.row == "front" and unit.type == "power":
				return unit
	for row in ["front", "back"]:
		for unit in units:
			if unit.alive and unit.row == row:
				return unit
	return {}


static func _event(t: int, kind: String, actor: Dictionary, target: Dictionary, damage: int, text: String) -> Dictionary:
	return {"t": t, "kind": kind, "team": actor.get("team", ""),
		"actor": actor.get("uid", ""), "actor_name": actor.get("name", ""),
		"target": target.get("uid", ""), "target_name": target.get("name", ""),
		"damage": damage, "hp": target.get("hp", 0), "max_hp": target.get("max_hp", 0),
		"shield": target.get("shield", 0), "energy": actor.get("energy", 0),
		"target_energy": target.get("energy", 0), "text": text}


static func _type_multiplier(a: String, b: String) -> float:
	if BEATS.get(a, "") == b and not b.is_empty():
		return 1.25
	if BEATS.get(b, "") == a and not a.is_empty():
		return 0.75
	return 1.0


static func _strike(events: Array, t: int, actor: Dictionary, target: Dictionary, rng: RandomNumberGenerator, mult: float = 1.0, kind: String = "attack", pierce: bool = false) -> void:
	if target.is_empty() or not target.alive or not actor.alive:
		return
	var element_mult := 1.0
	var actor_status: Dictionary = actor.get("element_status", {})
	if String(actor_status.get("kind", "")) == "wet":
		element_mult *= 0.92
	if String(actor_status.get("kind", "")) == "light_attack":
		element_mult *= 1.1
		actor.element_status = {}
	var total_mult: float = mult * element_mult
	var raw: int = maxi(0, roundi(float(actor.atk) * total_mult * _type_multiplier(actor.type, target.type) * rng.randf_range(0.9, 1.1)))
	_damage(events, t, actor, target, raw, kind, pierce, true, {"mult": total_mult, "charged": pierce, "skill": actor.skill})


static func _damage(events: Array, t: int, actor: Dictionary, target: Dictionary, raw: int, kind: String, pierce: bool, reflect: bool, extra: Dictionary = {}) -> void:
	var reduction: float = 0.4 if int(target.fortress_turns) > 0 and kind != "dot" else 0.0
	var damage: int = maxi(0, roundi(raw * (1.0 - reduction)))
	var before: int = target.shield
	var absorbed: int = 0 if pierce else mini(int(target.shield), damage)
	target.shield -= absorbed
	var hp_damage: int = damage - absorbed
	var saved: bool = hp_damage >= int(target.hp) and int(target.revives) > 0
	if saved:
		target.revives -= 1
		target.hp = 1
	else:
		target.hp = maxi(0, int(target.hp) - hp_damage)
	if raw > 0:
		target.energy = mini(100, int(target.energy) + 10)
	var event: Dictionary = _event(t, kind, actor, target, raw, "Terkena serangan" if kind != "dot" else "Luka berlanjut")
	event.merge(extra, true)
	event.merge({"shield_before": before, "absorbed": absorbed, "hp_damage": hp_damage, "reduction": reduction, "saved": saved}, true)
	events.append(event)
	if int(target.hp) == 0:
		target.alive = false
		events.append(_event(t, "ko", actor, target, 0, "Robot tumbang"))
	if reflect and reduction > 0.0 and raw > 0 and actor.alive:
		_damage(events, t, target, actor, roundi(raw * 0.2), "attack", false, false, {"reflected": true})


static func _expire_defenses(actor: Dictionary, events: Array = [], t: int = 0) -> void:
	_expire_element(actor, events, t)
	# A buff applied during this action is not consumed by the same action.
	if bool(actor.shield_fresh):
		actor.shield_fresh = false
	elif int(actor.shield_turns) > 0:
		actor.shield_turns -= 1
		if int(actor.shield_turns) == 0:
			actor.shield = 0
	if bool(actor.fortress_fresh):
		actor.fortress_fresh = false
	elif int(actor.fortress_turns) > 0:
		actor.fortress_turns -= 1


static func _dot_start(events: Array, t: int, actor: Dictionary) -> void:
	for status in actor.statuses.duplicate():
		if not actor.alive:
			break
		var source: Dictionary = {"uid": status.source, "name": status.source_name, "team": status.team, "energy": 0}
		_damage(events, t, source, actor, status.damage, "dot", true, false, {"status": status.kind})
		status.turns -= 1
		if int(status.turns) <= 0:
			actor.statuses.erase(status)


static func _add_dot(actor: Dictionary, target: Dictionary, kind: String, damage: int) -> void:
	if target.alive:
		target.statuses.append({"kind": kind, "turns": 3, "damage": damage, "source": actor.uid, "source_name": actor.name, "team": actor.team})


static func _cast(events: Array, t: int, actor: Dictionary, target: Dictionary, opponents: Array, rng: RandomNumberGenerator) -> void:
	match String(actor.skill):
		"cleave", "demolition":
			var cleave: bool = actor.skill == "cleave"
			_strike(events, t, actor, target, rng, 1.3 if cleave else 1.4, "skill")
			_add_dot(actor, target, "bleed" if cleave else "burn", 3 if cleave else roundi(float(target.max_hp) * 0.08))
		"barrage":
			var others: Array = []
			for unit in opponents:
				if unit.alive and unit.uid != target.uid and others.size() < 2:
					others.append(unit)
			_strike(events, t, actor, target, rng, 1.0, "skill")
			for unit in others:
				_strike(events, t, actor, unit, rng, 0.6)
		_:
			var cast: Dictionary = _event(t, "skill", actor, actor, 0, "Mengaktifkan kemampuan")
			cast.skill = actor.skill
			events.append(cast)
			match String(actor.skill):
				"overclock":
					actor.gauge += 50.0
					for i in range(2):
						var next: Dictionary = _target(opponents)
						_strike(events, t, actor, next, rng)
				"bulwark":
					actor.shield = roundi(float(actor.max_hp) * 0.35)
					actor.shield_turns = 3
					actor.shield_fresh = true
					events.append(_event(t, "shield", actor, actor, 0, "Perisai aktif"))
				"fortress":
					actor.fortress_turns = 3
					actor.fortress_fresh = true
				"marksman":
					actor.charged = true
				"unbreakable":
					actor.statuses.clear()
					var amount: int = roundi(float(actor.max_hp) * 0.25)
					actor.hp = mini(int(actor.max_hp), int(actor.hp) + amount)
					var heal: Dictionary = _event(t, "heal", actor, actor, 0, "Memulihkan daya")
					heal.amount = amount
					events.append(heal)
	_element_cast(events, t, actor, target)


static func _apply_element_status(target: Dictionary, element: String, kind: String) -> void:
	target.element_status = {"kind": kind, "element": element, "turns": 2}
	target.element_status_fresh = true


static func _element_event(events: Array, t: int, actor: Dictionary, target: Dictionary, element: String, status: String) -> void:
	var event: Dictionary = _event(t, "status", actor, target, 0, "Status elemen aktif")
	event.merge({"element": element, "status": status, "applied": status, "turns": 2}, true)
	events.append(event)


static func _element_cast(events: Array, t: int, actor: Dictionary, target: Dictionary) -> void:
	var element := String(actor.get("element", ""))
	if element.is_empty() or not actor.alive:
		return
	match element:
		"udara":
			actor.gauge += 10.0
			_apply_element_status(actor, element, "air_gauge")
			_element_event(events, t, actor, actor, element, "air_gauge")
		"tanah", "petir", "es":
			if target.is_empty() or not target.alive:
				return
			var amount := 10.0 if element == "tanah" else 15.0 if element == "petir" else 20.0
			target.gauge = maxf(0.0, float(target.gauge) - amount)
			_apply_element_status(target, element, "earth_gauge" if element == "tanah" else "lightning_gauge" if element == "petir" else "ice_gauge")
			_element_event(events, t, actor, target, element, String(target.element_status.kind))
		"cahaya":
			_apply_element_status(actor, element, "light_attack")
			_element_event(events, t, actor, actor, element, "light_attack")
		"logam":
			var shield_amount: int = roundi(float(actor.max_hp) * 0.08)
			actor.shield = maxi(int(actor.shield), shield_amount)
			_apply_element_status(actor, element, "metal_shield")
			_element_event(events, t, actor, actor, element, "metal_shield")
		"air":
			if target.is_empty() or not target.alive:
				return
			_apply_element_status(target, element, "wet")
			_element_event(events, t, actor, target, element, "wet")
		"api":
			if target.is_empty() or not target.alive:
				return
			var burns: Array = []
			for i in range(target.statuses.size() - 1, -1, -1):
				if String(target.statuses[i].kind) == "burn":
					burns.append(i)
					break
			for index in burns:
				target.statuses[index].turns += 1
			_apply_element_status(target, element, "fire_burn")
			_element_event(events, t, actor, target, element, "fire_burn")


static func _expire_element(actor: Dictionary, events: Array = [], t: int = 0) -> void:
	var status: Dictionary = actor.get("element_status", {})
	if status.is_empty():
		return
	if bool(actor.get("element_status_fresh", false)):
		actor.element_status_fresh = false
		return
	status.turns -= 1
	if int(status.turns) <= 0:
		actor.element_status = {}
		if not events.is_empty():
			var expired: Dictionary = _event(t, "status", actor, actor, 0, "Status elemen berakhir")
			expired.merge({"element": status.get("element", ""), "status": status.get("kind", ""), "applied": "", "expired": true, "turns": 0}, true)
			events.append(expired)

