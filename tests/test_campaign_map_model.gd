extends TestBase

# Pengujian untuk CampaignMapModel.

const CampaignMapModel = preload("res://scripts/campaign_map_model.gd")

# node_count() == 5 dan data berasal dari MissionData.
func test_node_count_and_source() -> void:
	eq(CampaignMapModel.node_count(), 5, "harus ada 5 node")
	var nodes := CampaignMapModel.build_nodes(1, true)
	eq(nodes.size(), 5, "build_nodes menghasilkan 5 entri")
	eq(nodes[0].location, "Hukum", "node pertama lokasi Hukum")
	eq(nodes[4].location, "Lapangan Utama", "node terakhir Lapangan Utama")
	eq(nodes[0].index, 1, "index 1-based pada node pertama")
	eq(nodes[4].index, 5, "index 5 pada node terakhir")

# build_nodes(1, true): node1 active, sisanya locked.
func test_build_first_active() -> void:
	var nodes := CampaignMapModel.build_nodes(1, true)
	eq(nodes[0].state, &"active", "node1 active")
	for i in range(1, 5):
		eq(nodes[i].state, &"locked", "node%d locked" % (i + 1))
	# Pastikan tidak ada yang done.
	var any_done := false
	for n in nodes:
		if n.state == &"done":
			any_done = true
	check(not any_done, "tidak ada node done saat misi 1")

# build_nodes(3, true): 1,2 done; 3 active; 4,5 locked.
func test_build_mid_active() -> void:
	var nodes := CampaignMapModel.build_nodes(3, true)
	eq(nodes[0].state, &"done", "node1 done")
	eq(nodes[1].state, &"done", "node2 done")
	eq(nodes[2].state, &"active", "node3 active")
	eq(nodes[3].state, &"locked", "node4 locked")
	eq(nodes[4].state, &"locked", "node5 locked")

# build_nodes(3, false): 1,2 done; 3 next; 4,5 locked.
func test_build_mid_preview() -> void:
	var nodes := CampaignMapModel.build_nodes(3, false)
	eq(nodes[0].state, &"done", "node1 done")
	eq(nodes[1].state, &"done", "node2 done")
	eq(nodes[2].state, &"next", "node3 next (preview)")
	eq(nodes[3].state, &"locked", "node4 locked")
	eq(nodes[4].state, &"locked", "node5 locked")

# build_nodes(6, true): semua done (kampanye tuntas).
func test_build_complete_all_done() -> void:
	var nodes := CampaignMapModel.build_nodes(6, true)
	eq(nodes.size(), 5, "tetap 5 node")
	for i in range(5):
		eq(nodes[i].state, &"done", "node%d done saat tuntas" % (i + 1))

# progress_label menjepit dengan benar.
func test_progress_label() -> void:
	eq(CampaignMapModel.progress_label(3), "MISI 3/5", "label misi 3")
	eq(CampaignMapModel.progress_label(99), "MISI 5/5", "label dijepit ke 5")
	eq(CampaignMapModel.progress_label(0), "MISI 1/5", "label dijepit ke 1")

# is_complete sesuai batas.
func test_is_complete() -> void:
	check(CampaignMapModel.is_complete(6), "misi 6 berarti tuntas")
	check(not CampaignMapModel.is_complete(5), "misi 5 belum tuntas")
	check(not CampaignMapModel.is_complete(1), "misi 1 belum tuntas")
