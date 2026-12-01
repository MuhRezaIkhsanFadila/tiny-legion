class_name MetaProgress
extends RefCounted

# Pangkat Komandan: progres lintas-run, terpisah dari save run dan settings.
# Hadiah pangkat murni kosmetik (tema, bingkai, starter deck, gelar); tidak
# pernah mengunci kartu.
#
# Penulisan ATOMIK meniru scripts/save_manager.gd: tulis "<path>.tmp",
# flush + tutup, lalu ganti berkas tujuan. Gagal tulis tidak menyentuh berkas
# lama; berkas rusak dikarantina ke "<path>.bak" dan dianggap progres baru.

const DEFAULT_PATH := "user://meta_progress.json"
const BACKUP_SUFFIX := ".bak"
const TMP_SUFFIX := ".tmp"
const VERSION := 1

const RANK_MIN := 1
const RANK_CAP := 10

# Sumber XP.
const XP_WIN_BASE := 30
const XP_WIN_PER_MISSION := 10
const XP_LOSS := 10
const XP_RUN_COMPLETE := 100
const XP_FIRST_CARD := 5

# Kurva: XP dari pangkat r ke r+1 = 80 + 40*r.
const XP_RANK_BASE := 80
const XP_RANK_STEP := 40

var version: int = VERSION
var xp_total: int = 0
var rank: int = RANK_MIN
var unlocks: Array[String] = []
var cards_seen: Array[String] = []
var intro_seen: bool = false
var runs_completed: int = 0

# Jalur simpan. Kosong = DEFAULT_PATH, dan saat headless/test dialihkan ke
# scratch supaya profil pemain tidak tersentuh.
var meta_path: String = ""

static var _scratch_path := ""


# --- Jalur ---
static func resolve_path() -> String:
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script"):
		if _scratch_path == "":
			_scratch_path = "user://tests/meta-progress-%d.json" % Time.get_ticks_usec()
		return _scratch_path
	return DEFAULT_PATH


func path() -> String:
	if meta_path != "":
		return meta_path
	return MetaProgress.resolve_path()


# --- Sumber XP ---
static func xp_win(mission_n: int) -> int:
	# Menang misi n -> 30 + 10*n.
	return XP_WIN_BASE + XP_WIN_PER_MISSION * mission_n


static func xp_loss() -> int:
	return XP_LOSS


static func xp_champion_bonus() -> int:
	return XP_RUN_COMPLETE


static func xp_first_card() -> int:
	return XP_FIRST_CARD


# --- Kurva pangkat ---
static func xp_to_next(r: int) -> int:
	# XP untuk naik dari pangkat r ke r+1; 0 saat sudah di batas.
	if r >= RANK_CAP:
		return 0
	return XP_RANK_BASE + XP_RANK_STEP * r


static func _curve(total_xp: int) -> Dictionary:
	# Jalan kurva sekali: pangkat + sisa XP di dalam pangkat.
	var r := RANK_MIN
	var remaining := maxi(total_xp, 0)
	while r < RANK_CAP:
		var need := xp_to_next(r)
		if remaining >= need:
			remaining -= need
			r += 1
		else:
			break
	return {"rank": r, "xp_in_rank": remaining}


static func rank_from_total(total_xp: int) -> int:
	return int(_curve(total_xp)["rank"])


static func xp_into_current_rank(total_xp: int) -> int:
	return int(_curve(total_xp)["xp_in_rank"])


static func xp_span_current_rank(total_xp: int) -> int:
	return xp_to_next(rank_from_total(total_xp))


# --- Hadiah kosmetik per pangkat ---
static func rewards_for_rank(r: int) -> Array[String]:
	var out: Array[String] = []
	match r:
		2:
			out = ["theme_dusk"]
		3:
			out = ["starter_b"]
		4:
			out = ["avatar_frame"]
		5:
			out = ["intro_spark"]
		6:
			out = ["starter_c"]
		8:
			out = ["arena_theme"]
		10:
			out = ["title_commander", "frame_gold"]
	return out


# --- Mutasi ---
func add_xp(amount: int) -> Dictionary:
	var before := rank
	xp_total = maxi(xp_total + amount, 0)
	var after := int(MetaProgress._curve(xp_total)["rank"])
	rank = after

	var fresh: Array[String] = []
	if after > before:
		for r in range(before + 1, after + 1):
			for unlock_id in MetaProgress.rewards_for_rank(r):
				if unlocks.has(unlock_id):
					continue
				unlocks.append(unlock_id)
				if not fresh.has(unlock_id):
					fresh.append(unlock_id)

	return {
		"xp_gained": amount,
		"rank_before": before,
		"rank_after": after,
		"ranked_up": after > before,
		"unlocks": fresh,
		# Alias lama yang masih dibaca main.gd dan tests/test_meta_flow.gd.
		"gained": amount,
		"old_rank": before,
		"new_rank": after,
		"new_rewards": fresh,
	}


func rank_progress() -> Dictionary:
	var curve := MetaProgress._curve(xp_total)
	var r: int = curve["rank"]
	var in_rank: int = curve["xp_in_rank"]
	var needed := MetaProgress.xp_to_next(r)
	var ratio := 1.0 if needed <= 0 else clampf(float(in_rank) / float(needed), 0.0, 1.0)
	return {
		"rank": r,
		"xp_in_rank": in_rank,
		"xp_needed": needed,
		"ratio": ratio,
	}


func unlock_list() -> Array[String]:
	return unlocks.duplicate()


func has_unlock(unlock_id: String) -> bool:
	return unlocks.has(unlock_id)


func mark_card_seen(card_id: String) -> bool:
	# True hanya saat kartu pertama kali terlihat; +5 XP sekali per profil.
	if card_id.is_empty() or cards_seen.has(card_id):
		return false
	cards_seen.append(card_id)
	add_xp(XP_FIRST_CARD)
	return true


func mark_intro_seen() -> void:
	intro_seen = true


func record_run_completed() -> void:
	runs_completed += 1


func record_run(won: bool, missions: int, champion: bool = false) -> Dictionary:
	runs_completed += 1
	var gained := MetaProgress.xp_win(missions) if won else MetaProgress.xp_loss()
	if won and champion:
		gained += XP_RUN_COMPLETE
	var result := add_xp(gained)
	result["won"] = won
	result["missions"] = missions
	result["champion"] = champion
	result["runs_completed"] = runs_completed
	result["saved"] = save()
	return result


# --- Serialisasi ---
func to_dictionary() -> Dictionary:
	return {
		"version": version,
		"xp_total": xp_total,
		"rank": rank,
		"unlocks": unlocks.duplicate(),
		"cards_seen": cards_seen.duplicate(),
		"intro_seen": intro_seen,
		"runs_completed": runs_completed,
	}


func from_dictionary(data: Variant) -> bool:
	var parsed := MetaProgress._parse(data)
	if parsed == null:
		return false
	_adopt(parsed)
	return true


static func _parse(data: Variant) -> MetaProgress:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	for key in ["version", "xp_total", "rank", "unlocks", "cards_seen", "intro_seen", "runs_completed"]:
		if not data.has(key):
			return null
	if int(data["version"]) != VERSION:
		return null
	for key in ["xp_total", "rank", "runs_completed"]:
		if typeof(data[key]) != TYPE_INT and typeof(data[key]) != TYPE_FLOAT:
			return null
	if typeof(data["unlocks"]) != TYPE_ARRAY or typeof(data["cards_seen"]) != TYPE_ARRAY:
		return null
	if typeof(data["intro_seen"]) != TYPE_BOOL:
		return null

	var mp := MetaProgress.new()
	mp.xp_total = maxi(int(data["xp_total"]), 0)
	mp.rank = clampi(int(data["rank"]), RANK_MIN, RANK_CAP)
	mp.intro_seen = bool(data["intro_seen"])
	mp.runs_completed = maxi(int(data["runs_completed"]), 0)
	for value in data["unlocks"]:
		if typeof(value) == TYPE_STRING and not mp.unlocks.has(value):
			mp.unlocks.append(value)
	for value in data["cards_seen"]:
		if typeof(value) == TYPE_STRING and not mp.cards_seen.has(value):
			mp.cards_seen.append(value)
	return mp


func _adopt(other: MetaProgress) -> void:
	version = other.version
	xp_total = other.xp_total
	rank = other.rank
	unlocks = other.unlocks.duplicate()
	cards_seen = other.cards_seen.duplicate()
	intro_seen = other.intro_seen
	runs_completed = other.runs_completed


func _reset() -> void:
	version = VERSION
	xp_total = 0
	rank = RANK_MIN
	unlocks = []
	cards_seen = []
	intro_seen = false
	runs_completed = 0


# --- Persistensi ---
func save() -> bool:
	return MetaProgress._write_atomic(path(), JSON.stringify(to_dictionary()))


func load_or_create() -> MetaProgress:
	var loaded := MetaProgress._load_file(path())
	if loaded != null:
		_adopt(loaded)
		return self
	_reset()
	save()
	return self


static func load_progress() -> MetaProgress:
	var loaded := MetaProgress._load_file(MetaProgress.resolve_path())
	if loaded == null:
		return MetaProgress.new()
	return loaded


static func _load_file(p: String) -> MetaProgress:
	if not FileAccess.file_exists(p):
		return null
	var file := FileAccess.open(p, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK:
		_quarantine(p)
		return null
	var parsed: Variant = json.data
	if not (parsed is Dictionary):
		_quarantine(p)
		return null
	var result := MetaProgress._parse(parsed)
	if result == null:
		_quarantine(p)
		return null
	return result


static func _write_atomic(p: String, text: String) -> bool:
	var tmp := p + TMP_SUFFIX
	var abs_final := ProjectSettings.globalize_path(p)
	var abs_tmp := ProjectSettings.globalize_path(tmp)

	var dir := abs_final.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)

	# 1. Tulis lengkap ke .tmp lebih dulu.
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	file.close()
	if not FileAccess.file_exists(tmp):
		return false

	# 2. Simpan isi lama untuk rollback bila penggantian gagal.
	var had_previous := FileAccess.file_exists(p)
	var previous := ""
	if had_previous:
		var old := FileAccess.open(p, FileAccess.READ)
		if old != null:
			previous = old.get_as_text()
			old.close()

	# 3. Ganti berkas tujuan dengan .tmp yang sudah lengkap.
	var err := DirAccess.rename_absolute(abs_tmp, abs_final)
	if err != OK:
		if had_previous and FileAccess.file_exists(p):
			DirAccess.remove_absolute(abs_final)
		err = DirAccess.rename_absolute(abs_tmp, abs_final)
	if err != OK:
		if FileAccess.file_exists(abs_tmp):
			DirAccess.remove_absolute(abs_tmp)
		if had_previous and not FileAccess.file_exists(p):
			_write_plain(p, previous)
		return false
	return true


static func _write_plain(p: String, text: String) -> void:
	var file := FileAccess.open(p, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.flush()
	file.close()


static func _quarantine(p: String) -> void:
	# Salin ke .bak supaya berkas rusak bisa diperiksa, lalu singkirkan yang asli.
	var abs_final := ProjectSettings.globalize_path(p)
	var abs_bak := ProjectSettings.globalize_path(p + BACKUP_SUFFIX)
	if not FileAccess.file_exists(abs_final):
		return
	if FileAccess.file_exists(abs_bak):
		DirAccess.remove_absolute(abs_bak)
	DirAccess.rename_absolute(abs_final, abs_bak)
