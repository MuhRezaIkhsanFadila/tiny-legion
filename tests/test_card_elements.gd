extends "res://tests/test_base.gd"

const ELEMENTS := ["petir", "air", "udara", "api", "tanah", "logam", "es", "cahaya"]
const EXPECTED := {
	"drone": "udara",
	"bot": "tanah",
	"sniper": "petir",
	"blade": "cahaya",
	"guard": "logam",
	"artillery": "air",
	"titan": "es",
	"bomber": "api",
	"racer": "udara",
	"wasp": "api",
	"hammer": "tanah",
	"turret": "logam",
}
# Delapan hero inti memakai satu elemen unik per hero. Empat kartu tambahan
# adalah varian bertema: boleh meminjam elemen hero inti.
const CORE_ELEMENTS := ["drone", "bot", "sniper", "blade", "guard", "artillery", "titan", "bomber"]


func test_every_card_has_a_known_element() -> void:
	var data = load("res://scripts/card_data.gd")
	eq(data.CARDS.size(), 12, "roster size")
	for card in data.CARDS:
		check(card.has("element"), "%s has element field" % card.id)
		check(str(card.get("element", "")) in ELEMENTS, "%s element '%s' is known" % [card.id, card.get("element", "")])


func test_element_mapping_matches_the_roster_table() -> void:
	var data = load("res://scripts/card_data.gd")
	for id in EXPECTED.keys():
		var card: Dictionary = data.get_card(id)
		check(not card.is_empty(), "%s exists" % id)
		eq(str(card.get("element", "")), EXPECTED[id], "%s element" % id)


func test_no_two_heroes_share_one_element() -> void:
	var data = load("res://scripts/card_data.gd")
	var seen := {}
	for id in CORE_ELEMENTS:
		var element := str(data.get_card(id).get("element", ""))
		check(not seen.has(element), "%s element %s is unique among core heroes" % [id, element])
		seen[element] = id


func test_get_card_exposes_element_for_every_id() -> void:
	var data = load("res://scripts/card_data.gd")
	for id in EXPECTED.keys():
		var card: Dictionary = data.get_card(id)
		eq(str(card.get("element", "")), EXPECTED[id], "get_card(%s) carries element" % id)
	check(data.get_card("tidak-ada").is_empty(), "unknown card stays empty")
