extends RefCounted

# Manajer audio Tiny Legion. Aset hasil kerja tim (03-audio) disalin ke
# res://assets/audio/. Kalau file tidak ada atau sesi berjalan headless,
# semua fungsi jadi no-op: build tanpa audio tetap jalan dan tes tidak berubah.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_IDS := ["music_menu", "music_battle", "music_result"]
const SFX_IDS := [
	"ui_confirm", "ui_cancel", "ui_error", "unit_move", "attack_melee",
	"attack_ranged", "ability_taunt", "ability_splash", "ability_freeze",
	"ability_poison", "unit_hit", "unit_death", "result_win", "result_lose",
	"result_draw",
]
const MUSIC_DB := -14.0
const SFX_DB := -6.0

static var _host: Node
static var _music_player: AudioStreamPlayer
static var _sfx_players: Array[AudioStreamPlayer] = []
static var _music_cache: Dictionary = {}
static var _sfx_cache: Dictionary = {}
static var _current_music := ""
static var _muted := false
static var _music_volume := MUSIC_DB
static var _sfx_volume := SFX_DB
static var _buses_ready := false


static func bind(host: Node) -> void:
	_host = host
	if not _audio_available():
		return
	_ensure_buses()
	if _music_player == null:
		_music_player = AudioStreamPlayer.new()
		_music_player.name = "MusicPlayer"
		_music_player.bus = "Music"
		_music_player.volume_db = MUSIC_DB
		_host.add_child(_music_player)
	if _sfx_players.is_empty():
		for index in range(4):
			var player := AudioStreamPlayer.new()
			player.name = "SfxPlayer%d" % index
			player.bus = "SFX"
			player.volume_db = SFX_DB
			_host.add_child(player)
			_sfx_players.append(player)


static func play_music(id: String) -> void:
	if not _audio_available() or _host == null:
		return
	if _current_music == id and _music_player != null and _music_player.playing:
		return
	var stream: AudioStream = _load_stream(MUSIC_DIR + id + ".ogg", _music_cache)
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	if _music_player == null:
		return
	_music_player.stream = stream
	if _music_player.is_inside_tree():
		_music_player.play()
	else:
		# Node baru ditempelkan frame ini: mainkan begitu masuk pohon.
		_music_player.call_deferred("play")
	_current_music = id


static func stop_music() -> void:
	if _music_player != null:
		_music_player.stop()
	_current_music = ""


static func sfx(id: String) -> void:
	if not _audio_available() or _host == null or _muted or _sfx_players.is_empty():
		return
	var stream: AudioStream = _load_stream(SFX_DIR + id + ".wav", _sfx_cache)
	if stream == null:
		return
	for player in _sfx_players:
		if not player.playing:
			player.stream = stream
			player.play()
			return
	# Semua pemutar sedang dipakai: pakai yang pertama, SFX pendek jadi aman.
	_sfx_players[0].stream = stream
	_sfx_players[0].play()


static func music_volume() -> float:
	return _music_volume


static func sfx_volume() -> float:
	return _sfx_volume


static func set_music_volume(db: float) -> void:
	_music_volume = clampf(db, -60.0, 0.0)
	if _music_player != null:
		_music_player.volume_db = _music_volume


static func set_sfx_volume(db: float) -> void:
	_sfx_volume = clampf(db, -60.0, 0.0)
	for player in _sfx_players:
		player.volume_db = _sfx_volume


static func set_muted(muted: bool) -> void:
	_muted = muted
	var index := AudioServer.get_bus_index("SFX")
	if index >= 0:
		AudioServer.set_bus_mute(index, muted)


static func is_muted() -> bool:
	return _muted


static func current_music() -> String:
	return _current_music


static func music_available() -> bool:
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(MUSIC_DIR))


static func has_assets() -> bool:
	for id in ["music_menu", "music_battle", "music_result"]:
		if not FileAccess.file_exists(MUSIC_DIR + id + ".ogg"):
			return false
	return true


static func _audio_available() -> bool:
	return DisplayServer.get_name() != "headless"


static func _ensure_buses() -> void:
	if _buses_ready:
		return
	_buses_ready = true
	for name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, name)
		AudioServer.set_bus_send(index, "Master")


static func _load_stream(path: String, cache: Dictionary) -> AudioStream:
	if cache.has(path):
		return cache[path]
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	cache[path] = stream
	return stream
