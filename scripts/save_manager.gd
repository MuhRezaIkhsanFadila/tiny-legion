class_name SaveManager
extends RefCounted

# Checkpoint run ke JSON. Dipakai main.gd untuk autosave dan Continue.
# Berkas rusak / versi beda tidak pernah membuat game crash: dicadangkan ke .bak
# lalu dianggap tidak ada save.
#
# Penulisan ATOMIK: tulis ke "<path>.tmp", flush+tutup, lalu ganti berkas tujuan.
# Proses yang mati di tengah tulis tidak pernah meninggalkan save utama separuh;
# yang rusak paling banter berkas .tmp yang diabaikan.

const DEFAULT_PATH := "user://tiny_legion_save.json"
const BACKUP_SUFFIX := ".bak"
const TMP_SUFFIX := ".tmp"
const VERSION := 2


static func exists(path: String = DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path)


static func save_run(run_state: Variant, path: String = DEFAULT_PATH, extra: Dictionary = {}) -> bool:
	if run_state == null or not run_state.has_method("to_dictionary"):
		return false
	var payload := {
		"version": VERSION,
		"saved_at": Time.get_unix_time_from_system(),
		"run": run_state.to_dictionary(),
		"meta": extra,
	}
	var tmp := path + TMP_SUFFIX
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	file.close()
	# Ganti berkas tujuan dengan tmp yang sudah lengkap.
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_final := ProjectSettings.globalize_path(path)
	var err := DirAccess.rename_absolute(abs_tmp, abs_final)
	if err != OK:
		# Sebagian platform menolak rename ke berkas yang sudah ada: hapus dulu
		# lalu rename. Jendela waktu ini kecil dan hanya jalur fallback.
		if FileAccess.file_exists(abs_final):
			DirAccess.remove_absolute(abs_final)
		err = DirAccess.rename_absolute(abs_tmp, abs_final)
	if err != OK:
		# Gagal total: bersihkan tmp supaya tidak ada sampah separuh.
		if FileAccess.file_exists(abs_tmp):
			DirAccess.remove_absolute(abs_tmp)
		return false
	return true


static func load_run(path: String = DEFAULT_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_quarantine(path)
		return {}
	if int(parsed.get("version", 0)) != VERSION:
		_quarantine(path)
		return {}
	if not (parsed.get("run") is Dictionary):
		_quarantine(path)
		return {}
	return parsed


static func clear(path: String = DEFAULT_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func _quarantine(path: String) -> void:
	# Simpan salinan .bak supaya pemain/QA bisa memeriksa, lalu hapus save utama.
	var source := ProjectSettings.globalize_path(path)
	var backup := source + BACKUP_SUFFIX
	if FileAccess.file_exists(source):
		DirAccess.copy_absolute(source, backup)
		DirAccess.remove_absolute(source)
