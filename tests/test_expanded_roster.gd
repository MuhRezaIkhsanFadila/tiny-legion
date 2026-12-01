extends "res://tests/test_base.gd"

const Data = preload("res://scripts/card_data.gd")
const Missions = preload("res://scripts/mission_data.gd")
const CombatEngine = preload("res://scripts/combat_engine.gd")
const Art = preload("res://scripts/hero_art.gd")
const VARIANTS := ["racer", "wasp", "hammer", "turret"]

func test_variants_have_valid_complete_data() -> void:
	eq(Data.CARDS.size(), 12, "expanded catalog")
	for id in VARIANTS:
		var c: Dictionary = Data.get_card(id)
		check(not c.is_empty(), id + " exists")
		for field in ["cost", "hp", "atk", "init", "range"]:
			check(int(c.get(field, 0)) > 0, id + " positive " + field)
		check(str(c.type) in ["speed", "power", "technique"], id + " type")

func test_every_mission_has_five_valid_entries() -> void:
	eq(Missions.MISSIONS.size(), 5, "five missions")
	for m in Missions.MISSIONS:
		eq(m.enemy_deck.size(), 5, "five enemy slots")
		for e in m.enemy_deck:
			check(not Data.get_card(e.card_id).is_empty(), "valid enemy ID")
			check(e.level >= 1 and e.level <= 3, "valid level")

func test_late_missions_use_variants() -> void:
	var m4: Dictionary = Missions.get_mission(4)
	var m5: Dictionary = Missions.get_mission(5)
	eq(m4.enemy_deck[0].card_id, "turret", "M4 turret")
	eq(m4.enemy_deck[1].card_id, "wasp", "M4 wasp")
	eq(m5.enemy_deck[2].card_id, "hammer", "M5 hammer")
	eq(m5.enemy_deck[3].card_id, "turret", "M5 turret")

func test_every_card_runs_in_typed_engine_lineups() -> void:
	for c in Data.CARDS:
		var p: Array[Dictionary] = [{"uid":"p", "card":c, "level":1, "stars":1, "row":"front", "bonus":{}}]
		var e: Array[Dictionary] = [{"uid":"e", "card":Data.get_card("bot"), "level":1, "stars":1, "row":"front", "bonus":{}}]
		var r: Dictionary = CombatEngine.simulate(p, e, 1001)
		check(r.winner in ["player", "enemy", "draw"], c.id + " valid simulation")
		check(not r.events.is_empty(), c.id + " produces events")

func test_variants_have_distinct_portraits_and_equipment() -> void:
	var builds := {}
	var weapons := {}
	for id in VARIANTS:
		check(Art.LOOKS.has(id), id + " explicit portrait, no bot fallback")
		var art: HeroArt = Art.new()
		art.configure(Data.get_card(id), 1, "player")
		var style: Dictionary = art.look()
		check(style.weapon != "none", id + " equipment")
		builds[style.build] = true
		weapons[style.weapon] = true
		eq(art.card.id, id, "configure preserves hero")
		art.free()
	eq(builds.size(), 4, "four distinct silhouettes")
	eq(weapons.size(), 4, "four distinct equipment types")
