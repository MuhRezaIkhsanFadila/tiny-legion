extends "res://tests/test_base.gd"

const SaveManagerScript = preload("res://scripts/save_manager.gd")
const CardRunStateScript = preload("res://scripts/card_run_state.gd")


func _state() -> Variant:
	var state = CardRunStateScript.new()
	state.add_card("sniper")
	state.add_card("titan")
	state.coins = 11
	state.hp = 85
	state.mission = 2
	return state


func _path(name: String) -> String:
	return "user://tests/%s-%d.json" % [name, Time.get_ticks_usec()]


func test_round_trip_restores_every_run_field() -> void:
	var path := _path("save-roundtrip")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var original = _state()
	check(SaveManagerScript.save_run(original, path), "save ditulis")
	var loaded: Dictionary = SaveManagerScript.load_run(path)
	check(not loaded.is_empty(), "save bisa dibaca")
	var restored = CardRunStateScript.new()
	eq(restored.from_dictionary(loaded.run), true, "state dipulihkan")
	eq(restored.coins, original.coins, "koin sama")
	eq(restored.hp, original.hp, "hp sama")
	eq(restored.mission, original.mission, "misi sama")
	eq(restored.collection.size(), original.collection.size(), "koleksi sama")
	eq(restored.to_dictionary(), original.to_dictionary(), "seluruh field sama")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_missing_save_is_not_an_error() -> void:
	eq(SaveManagerScript.load_run(_path("tidak-ada")).is_empty(), true, "save tidak ada menghasilkan kosong")


func test_corrupt_save_is_quarantined_not_crashing() -> void:
	var path := _path("save-rusak")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ bukan json }")
	file.close()
	eq(SaveManagerScript.load_run(path).is_empty(), true, "save rusak diabaikan")
	var absolute := ProjectSettings.globalize_path(path)
	eq(FileAccess.file_exists(absolute), false, "save rusak dipindahkan")
	eq(FileAccess.file_exists(absolute + SaveManagerScript.BACKUP_SUFFIX), true, "cadangan .bak dibuat")
	DirAccess.remove_absolute(absolute + SaveManagerScript.BACKUP_SUFFIX)


func test_version_mismatch_is_rejected() -> void:
	var path := _path("save-versi")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "run": {"hp": 10}}))
	file.close()
	eq(SaveManagerScript.load_run(path).is_empty(), true, "versi lama ditolak")
	var absolute := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(absolute):
		DirAccess.remove_absolute(absolute)
	if FileAccess.file_exists(absolute + SaveManagerScript.BACKUP_SUFFIX):
		DirAccess.remove_absolute(absolute + SaveManagerScript.BACKUP_SUFFIX)


func test_save_atomic_leaves_no_tmp() -> void:
	var path := _path("save-atomic")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	check(SaveManagerScript.save_run(_state(), path), "save ditulis")
	var absolute := ProjectSettings.globalize_path(path)
	eq(FileAccess.file_exists(absolute), true, "berkas final ada")
	eq(FileAccess.file_exists(absolute + SaveManagerScript.TMP_SUFFIX), false, "tidak ada .tmp tertinggal")
	DirAccess.remove_absolute(absolute)


func test_save_overwrites_previous() -> void:
	var path := _path("save-overwrite")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var a = _state(); a.coins = 3
	check(SaveManagerScript.save_run(a, path), "tulis pertama")
	var b = _state(); b.coins = 42
	check(SaveManagerScript.save_run(b, path), "tulis kedua")
	var loaded: Dictionary = SaveManagerScript.load_run(path)
	check(not loaded.is_empty(), "bisa dibaca")
	eq(int(loaded.run.coins), 42, "isi terbaru menang")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
