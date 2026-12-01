extends RefCounted
## Pemetaan roster hero 3D: id kartu -> berkas GLB.
##
## Ini data, bukan UI. Stage 3D cukup memanggil model_for() sebelum memuat
## PackedScene. Tanpa `class_name` supaya berkas bisa dipreload lokal:
##     const Roster3D = preload("res://scripts/hero3d_roster.gd")
##
## Lisensi: semua model Gobkit (termasuk kandidat di bawah) berlisensi
## CC0 1.0 (public domain) menurut manifest resmi `https://gobkit.com/api/free`
## — bebas komersial maupun pribadi, tanpa atribusi. Tidak ada klaim lisensi
## lain di berkas ini.
##
## Status: 12 dari 12 kartu sudah memakai GLB nyata di assets/models, semuanya
## diunduh dari manifest Gobkit CC0 dan diimpor ulang dengan `--headless --import`.
## Medan "candidate" disimpan sebagai catatan asal-usul model, bukan rencana.

const MODEL_DIR := "res://assets/models/"
const TEST_MODELS := ["TinToyRobot", "WeldArmBot", "TreadTrooperBot"]

const CARD_DATA := preload("res://scripts/card_data.gd")
const UNIT_SCRIPT := preload("res://scripts/hero3d_unit.gd")
## Gaya hero aktif (PRD 4.7): true = mecha prosedural hero3d_unit.gd untuk 12
## kartu; false = kembali ke GLB Gobkit di MODEL_MAP. Satu saklar, tanpa hapus aset.
const USE_MECHA := true
## Satu wakil per arketipe bila panggung tidak diberi id kartu.
const MECHA_SHOWCASE := ["bot", "racer", "sniper"]

# Urutan kunci mengikuti urutan kartu di scripts/card_data.gd.
# "file"      : nama berkas di assets/models, "" bila belum ada GLB nyata.
# "candidate" : nama model Gobkit dari manifest gratis (semua CC0) yang paling
#               dekat dengan siluet/peran kartu; dipakai saat aset final dipilih.
# "reason"    : satu baris alasan pemilihan kandidat.
const MODEL_MAP := {
	"drone": {
		"file": "AndroidCommander.glb",
		"candidate": "AndroidCommander",
		"pack": "Gobkit Free Insect Pack Vol.1",
		"reason": "Serangga terbang kecil dan gesit, siluetnya paling dekat dengan drone pengintai.",
	},
	"bot": {
		"file": "WeldArmBot.glb",
		"candidate": "WeldArmBot",
		"pack": "Gobkit Free Character Pack Vol.18",
		"reason": "Robot industri berlengan las, sudah menjadi model uji untuk kartu frontline Bot.",
	},
	"sniper": {
		"file": "ArmySniper.glb",
		"candidate": "ArmySniper",
		"pack": "Gobkit Free Character Pack Vol.4",
		"reason": "Pose menembak jarak jauh dengan senapan panjang, cocok untuk kartu range 3.",
	},
	"racer": {
		"file": "MonoEyeRacer.glb",
		"candidate": "MonoEyeRacer",
		"pack": "Gobkit Free Character Pack Vol.18",
		"reason": "Robot bermata satu bersiluet pembalap, init 7 butuh bentuk yang ramping.",
	},
	"wasp": {
		"file": "LadyKnight.glb",
		"candidate": "LadyKnight",
		"pack": "Gobkit Free Insect Pack Vol.2",
		"reason": "Kumbang bertanduk agresif, pengganti terdekat untuk tawon penyerang cepat.",
	},
	"blade": {
		"file": "KendoHeavyweight.glb",
		"candidate": "KendoHeavyweight",
		"pack": "Gobkit Free Character Pack Vol.14",
		"reason": "Pesilat pedang dengan stance tebas, sejalan dengan skill cleave.",
	},
	"hammer": {
		"file": "BloodironJuggernaut.glb",
		"candidate": "BloodironJuggernaut",
		"pack": "Gobkit Free Character Pack Vol.10",
		"reason": "Rangka berat berpelat tebal, terbaca sebagai pemukul tier 2 dengan hp 18.",
	},
	"guard": {
		"file": "TreadTrooperBot.glb",
		"candidate": "TreadTrooperBot",
		"pack": "Gobkit Free Character Pack Vol.18",
		"reason": "Trooper bertrack yang lebar dan kokoh, pas untuk kartu fortress ber-hp 31.",
	},
	"artillery": {
		"file": "TruckTitan.glb",
		"candidate": "TruckTitan",
		"pack": "Gobkit Free Character Pack Vol.18",
		"reason": "Sasis kendaraan besar, cukup ruang untuk memasang laras barrage.",
	},
	"turret": {
		"file": "GoatNeckMech.glb",
		"candidate": "GoatNeckMech",
		"pack": "Gobkit Free Character Pack Vol.18",
		"reason": "Mech berleher panjang yang kaku, siluetnya terbaca sebagai senjata statis.",
	},
	"titan": {
		"file": "TinToyRobot.glb",
		"candidate": "TinToyRobot",
		"pack": "Gobkit Free Character Pack Vol.18",
		"reason": "Chassis kaleng gemuk dan berat, sudah terbukti di pipeline sebagai model uji titan.",
	},
	"bomber": {
		"file": "OrcPyromancer.glb",
		"candidate": "OrcPyromancer",
		"pack": "Gobkit Free Character Pack Vol.10",
		"reason": "Penyihir api dengan gerakan lempar, cocok untuk demolition berelemen api.",
	},
}

static var _card_order_cache: Array = []


## Id kartu dalam urutan card_data.gd. Dipakai agar keluaran fungsi deterministik.
static func card_ids() -> Array:
	if not _card_order_cache.is_empty():
		return _card_order_cache.duplicate()
	var ids := []
	for card in CARD_DATA.CARDS:
		ids.append(card.id)
	_card_order_cache = ids
	return ids.duplicate()


## Entri peta untuk satu kartu, atau {} bila id tidak dikenal.
static func entry_for(card_id: String) -> Dictionary:
	if not MODEL_MAP.has(card_id):
		return {}
	return MODEL_MAP[card_id]


## Path res:// ke GLB kartu, atau "" bila kartu belum punya berkas nyata.
static func model_for(card_id: String) -> String:
	var entry := entry_for(card_id)
	if entry.is_empty():
		return ""
	var file: String = entry.file
	if file == "":
		return ""
	return MODEL_DIR + file


## True hanya bila kartu punya GLB yang benar-benar ada di disk.
static func has_model(card_id: String) -> bool:
	var path := model_for(card_id)
	if path == "":
		return false
	return FileAccess.file_exists(path) or ResourceLoader.exists(path)


## Id kartu yang belum punya GLB nyata, urut sesuai card_data.gd.
static func missing_cards() -> Array:
	var result := []
	for card_id in card_ids():
		if not has_model(card_id):
			result.append(card_id)
	return result


## Nama model Gobkit yang direncanakan untuk kartu, "" bila tidak ada.
static func candidate_for(card_id: String) -> String:
	var entry := entry_for(card_id)
	if entry.is_empty():
		return ""
	return entry.candidate


## Ringkasan cakupan aset. Hanya hitungan, tanpa asumsi lisensi.
static func summary() -> Dictionary:
	var total := card_ids().size()
	var missing := missing_cards()
	var with_candidate := 0
	for card_id in MODEL_MAP.keys():
		if candidate_for(card_id) != "":
			with_candidate += 1
	return {
		"total": total,
		"mapped": total - missing.size(),
		"missing": missing.size(),
		"pending_candidates": with_candidate,
		"test_models": TEST_MODELS.duplicate(),
	}


## Hero mecha untuk satu kartu, atau null bila id tidak dikenal.
static func build_hero(card_id: String) -> Node3D:
	for card in CARD_DATA.CARDS:
		if str(card.id) == card_id:
			return UNIT_SCRIPT.for_card(card)
	return null
