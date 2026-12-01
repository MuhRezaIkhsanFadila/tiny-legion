class_name CampaignMapModel
extends RefCounted

# Model peta kampus: menghitung status 5 node misi untuk UI.
# Membaca data dari MissionData, tidak hardcode daftar misi.

const MissionData = preload("res://scripts/mission_data.gd")

# Jumlah node = jumlah misi di MissionData (diharapkan 5).
static func node_count() -> int:
	return MissionData.MISSIONS.size()

# Jepit nilai misi ke rentang 1..node_count().
static func _clamp_mission(current_mission:int) -> int:
	var count := node_count()
	if count <= 0:
		return 0
	return clampi(current_mission, 1, count)

# Bangun daftar node misi beserta status masing-masing.
static func build_nodes(current_mission:int, run_active:bool) -> Array:
	var nodes := []
	var count := node_count()
	# Jika kampanye selesai (melewati jumlah misi), semua node "done".
	var finished := current_mission > count
	var current := _clamp_mission(current_mission)
	for i in range(count):
		var index := i + 1
		var mission := MissionData.get_mission(index)
		var state : StringName
		if finished or index < current:
			# Misi sebelum misi saat ini, atau kampanye tuntas.
			state = &"done"
		elif index == current:
			# Node saat ini: "active" bila run berjalan, selain itu "next" (preview).
			if run_active:
				state = &"active"
			else:
				state = &"next"
		else:
			# Misi setelahnya masih terkunci.
			state = &"locked"
		nodes.append({
			"index": index,
			"name": String(mission.get("name", "")),
			"location": String(mission.get("location", "")),
			"theme": String(mission.get("theme", "")),
			"state": state,
		})
	return nodes

# Label progres, mis. "MISI 3/5".
static func progress_label(current_mission:int) -> String:
	var count := node_count()
	var current := current_mission
	if current > count:
		current = count
	elif current < 1:
		current = 1
	return "MISI %d/%d" % [current, count]

# True bila kampanye sudah tuntas (melewati jumlah misi).
static func is_complete(current_mission:int) -> bool:
	return current_mission > node_count()
