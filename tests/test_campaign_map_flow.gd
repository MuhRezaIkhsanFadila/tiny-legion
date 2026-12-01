extends TestBase
## Layar peta kampus terbangun dari CampaignMapModel: lima simpul + tombol kembali.

func test_map_screen_builds_five_nodes() -> void:
	var game = load("res://main.gd").new()
	game.show_campaign_map()
	var nodes: Array = game.find_children("MapNode*", "PanelContainer", true, false)
	eq(nodes.size(), 5, "peta menampilkan lima simpul")
	var states: Array = game.find_children("MapNodeState*", "Label", true, false)
	eq(states.size(), 5, "tiap simpul punya badge status")
	check(game.find_child("MapBack", true, false) != null, "tombol kembali ada")
	game.free()
