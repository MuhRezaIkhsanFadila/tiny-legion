extends "res://tests/test_base.gd"

const Audio = preload("res://scripts/audio.gd")

func test_manifest_assets_are_present_and_imported() -> void:
	for id in Audio.MUSIC_IDS:
		var path: String = Audio.MUSIC_DIR + id + ".ogg"
		check(ResourceLoader.exists(path), "music imported: %s" % id)
		var stream = load(path)
		check(stream is AudioStreamOggVorbis, "music is OggVorbis: %s" % id)
		check(stream.get_length() >= 12.0, "music >=12 seconds: %s" % id)
	for id in Audio.SFX_IDS:
		var path: String = Audio.SFX_DIR + id + ".wav"
		check(ResourceLoader.exists(path), "SFX imported: %s" % id)
		var stream = load(path)
		check(stream is AudioStreamWAV, "SFX is WAV: %s" % id)
		check(stream.get_length() > 0.0 and stream.get_length() < 2.0, "SFX duration: %s" % id)

func test_headless_audio_does_not_create_players() -> void:
	if DisplayServer.get_name() != "headless":
		check(true, "headless-only invariant")
		return
	var host := Node.new()
	Audio.bind(host)
	Audio.play_music("music_menu")
	Audio.sfx("ui_confirm")
	eq(host.get_child_count(), 0, "headless mode remains silent")
	host.free()

func test_music_and_sfx_volume_controls_are_independent() -> void:
	Audio.set_music_volume(-18.0)
	Audio.set_sfx_volume(-9.0)
	eq(Audio.music_volume(), -18.0, "music independent volume")
	eq(Audio.sfx_volume(), -9.0, "SFX independent volume")
	Audio.set_music_volume(12.0)
	Audio.set_sfx_volume(-100.0)
	eq(Audio.music_volume(), 0.0, "music safe upper clamp")
	eq(Audio.sfx_volume(), -60.0, "SFX safe lower clamp")
	Audio.set_music_volume(Audio.MUSIC_DB)
	Audio.set_sfx_volume(Audio.SFX_DB)
