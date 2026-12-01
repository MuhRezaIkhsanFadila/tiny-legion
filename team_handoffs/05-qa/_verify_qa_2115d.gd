extends SceneTree

# Verifikasi ulang BUG-001 / BUG-002 / BUG-003 pada build 20261111-2115 (run 2).
# Koreksi dibanding harness induk (_verify_qa_fixes.gd):
#   1) `_expect()` mengembalikan void sehingga `if _expect(...)` gagal parse.
#   2) Bahasa EN di-set SESUDAH main scene dibuat: main.gd:66 memanggil
#      L.load_lang() di _init dan mengembalikan bahasa ke id.
#   3) Setelah skip, layar battle diganti layar hasil; label akhir dibaca
#      sebelum frame berikutnya, bukan dari node yang sudah di-free.
#   4) Audit EN menyertakan token elemen (UDARA/TANAH/PETIR/LOGAM/CAHAYA/ES).
# BUG-003 diuji pada misi 2 (kasus asli) dengan dua percobaan berurutan.
# Tangkapan layar ditulis ke team_handoffs/05-qa/evidence/.

const L = preload("res://scripts/locale.gd")

var game
var failures := 0

const ID_TOKENS := [
	"HIDUP", "LEWATI", "AKSI", "KAMU", "GARIS", "MARKAS", "KOIN", "SELAMAT",
	"PILIH", "LANJUT", "KEMBALI", "MISI", "CADANGAN", "JUAL", "TEMPATKAN",
	"SINERGI", "HADIAH", "MENANG", "BERTAHAN", "SERI", "TIDAK", "BELI",
	"PERTEMPURAN", "SELESAI", "DIPILIH", "Naikkan", "Tambah", "Bekal",
	"Hukum", "UDARA", "TANAH", "PETIR", "LOGAM", "CAHAYA",
]


func _init() -> void:
	call_deferred("_run")


func _expect(condition: bool, message: String) -> void:
	if condition:
		print("PASS ", message)
	else:
		failures += 1
		printerr("FAIL ", message)


func _shot(name: String) -> void:
	var image: Image = root.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://team_handoffs/05-qa/evidence/%s.png" % name))


func _frames(count: int = 2) -> void:
	for _index in range(count):
		await process_frame


func _click(id: String) -> bool:
	var control := game.screen.find_child(id, true, false) as Control
	if control == null:
		_expect(false, "%s exists for real mouse click" % id)
		return false
	var center: Vector2 = control.get_global_rect().get_center()
	for is_pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = is_pressed
		event.position = center
		event.global_position = center
		Input.parse_input_event(event)
		await _frames(2)
	return true


func _collect_texts(node: Node, out: Array) -> void:
	for child in node.get_children():
		if child is Label or child is Button or child is RichTextLabel:
			var text: String = str(child.text)
			if text.strip_edges() != "":
				out.append(text.replace("\n", " / "))
		_collect_texts(child, out)


func _audit_en(screen_name: String) -> Array:
	var texts: Array = []
	if game.screen == null:
		_expect(false, "%s screen exists for EN text audit" % screen_name)
		return texts
	_collect_texts(game.screen, texts)
	var leftovers: Array = []
	for text in texts:
		var padded := " %s " % str(text)
		for token in ID_TOKENS:
			if padded.contains(" %s " % token):
				leftovers.append("%s<-%s" % [text, token])
	print("TEXTS_%s %d nodes" % [screen_name, texts.size()])
	for text in texts:
		print("  [%s] %s" % [screen_name, text])
	print("ID_LEFTOVERS_%s %s" % [screen_name, str(leftovers)])
	_expect(leftovers.is_empty(), "%s has no Indonesian leftovers in EN mode" % screen_name)
	return texts


func _replay_sig(tag: String) -> String:
	var replay: Dictionary = game.team_replay
	var player: Array = replay.get("player", [])
	var events: Array = replay.get("events", [])
	var sum_hp := 0
	for unit in player:
		if unit is Dictionary:
			sum_hp += int(unit.get("hp", 0))
	var events_hash: int = str(events).hash()
	var sig := "%s/actions=%d/hp=%d/events=%d/hash=%d" % [
		str(replay.get("winner", "?")), int(replay.get("actions", 0)), sum_hp, events.size(), events_hash,
	]
	print("REPLAY_%s %s" % [tag, sig])
	return sig


func _run() -> void:
	# --- BUG-001 bagian kamus/format -----------------------------------------
	L.set_lang("en")
	var rendered: String = L.render("KOIN 7   ·   HP MARKAS 100   ·   38 AKSI")
	print("RENDER_EN [", rendered, "]")
	_expect(rendered.contains("COINS 7"), "EN result summary keeps coin number")
	_expect(rendered.contains("100"), "EN result summary keeps base HP number")
	_expect(rendered.contains("38"), "EN result summary keeps action count")
	_expect(not rendered.contains("710038"), "BUG-001: numbers are no longer concatenated")
	_expect(rendered.count("·") == 2, "BUG-001: separators survive translation")

	game = load("res://main.tscn").instantiate()
	game.save_path = "user://tests/verify-%d.json" % Time.get_ticks_usec()
	game.test_seed = 20261111
	root.add_child(game)
	await _frames(2)
	L.set_lang("en")  # main.gd _init memuat bahasa tersimpan (id), jadi set sesudahnya.
	print("LANG_ACTIVE ", L.get_lang())
	game.start_new_game()
	await _frames(2)
	game.add_test_cards_and_fill_deck()
	game.start_mission()
	await _frames(2)
	game.show_team_battle()
	await _frames(4)
	_shot("qa-verify-battle-en")
	_audit_en("BATTLE")

	# --- BUG-002: label transport harus jujur --------------------------------
	var play: Button = game.screen.find_child("PlayButton", true, false)
	_expect(play != null, "transport button exists")
	if play != null:
		_expect(str(play.text) in ["JEDA", "PAUSE"], "BUG-002: autoplay shows pause label, got %s" % play.text)
		_shot("qa-verify-battle-pause-label")
		var view = game.screen.find_child("TeamBattleView", true, false)
		_expect(view != null, "TeamBattleView exists")
		if view != null:
			print("REPLAY_T0 event_index=%d paused=%s finished=%s label=%s" % [view.event_index, str(view.paused), str(view.finished), str(play.text)])
			await _click("PlayButton")
			_expect(view.paused, "real PlayButton click pauses the running replay")
			play = game.screen.find_child("PlayButton", true, false)
			_expect(play != null and str(play.text) in ["LANJUT", "CONTINUE"], "BUG-002: paused shows resume label, got %s" % (str(play.text) if play != null else "<freed>"))
			_shot("qa-verify-battle-resume-label")
			await _click("PlayButton")
			_expect(not view.paused, "second real PlayButton click resumes the replay")
			play = game.screen.find_child("PlayButton", true, false)
			_expect(play != null and str(play.text) in ["JEDA", "PAUSE"], "BUG-002: resumed shows pause label, got %s" % (str(play.text) if play != null else "<freed>"))

			var skip_button := game.screen.find_child("SkipButton", true, false) as Control
			_expect(skip_button != null, "SkipButton exists")
			if skip_button != null:
				view.skip()
				_expect(view.finished, "skip() finishes the replay")
				_expect(str(play.text) in ["SELESAI", "DONE"], "BUG-002: finished shows done label, got %s" % str(play.text))
				await _frames(6)

	# --- layar hasil + reward dalam EN ---------------------------------------
	_expect(game.phase == &"result", "finished replay reaches the result screen, phase=%s" % str(game.phase))
	_shot("qa-verify-result-en")
	var result_texts := _audit_en("RESULT")
	var summary := ""
	for text in result_texts:
		var line := str(text)
		if line.contains("COINS") and line.contains("HP") and (line.contains("ACTIONS") or line.contains("AKSI")):
			summary = line
	print("RESULT_SUMMARY [", summary, "]")
	_expect(not summary.is_empty(), "result summary line found in EN")
	_expect(not summary.contains("710038"), "BUG-001: result summary numbers not concatenated")
	_expect(summary.count("·") == 2, "BUG-001: result summary keeps two separators")

	game.show_reward()
	await _frames(3)
	_shot("qa-verify-reward-en")
	_audit_en("REWARD")

	# --- BUG-003: retry misi 2 harus menghasilkan replay berbeda -------------
	print("STATE_BEFORE_RETRY mission=%d losses=%d lifecycle=%s" % [
		int(game.run_state.mission), int(game.run_state.consecutive_losses), str(game.run_state.lifecycle),
	])
	game.run_state.mission = 2
	_expect(game.start_mission(), "start mission 2 for the retry seed check")
	await _frames(2)
	game.show_team_battle()
	await _frames(4)
	var sig_a := _replay_sig("M2_ATTEMPT1")
	game.run_state.resolve_team_battle(&"enemy")
	print("LOSS_FORCED consecutive_losses=%d lifecycle=%s hp=%d" % [int(game.run_state.consecutive_losses), str(game.run_state.lifecycle), int(game.run_state.hp)])
	game.retry_mission()
	await _frames(2)
	_expect(game.start_mission(), "start mission 2 again after a loss")
	await _frames(2)
	game.show_team_battle()
	await _frames(4)
	var sig_b := _replay_sig("M2_ATTEMPT2")
	_shot("qa-verify-retry-battle-en")
	print("RETRY_SEED rng_seed=%d mission=%d attempt=%d" % [int(game.run_state.rng_seed), int(game.run_state.mission), int(game.run_state.consecutive_losses)])
	_expect(sig_a != sig_b, "BUG-003: mission-2 retry after a loss replays a different battle")

	print("VERIFY %s" % ("PASS" if failures == 0 else "FAIL (%d)" % failures))
	quit(0 if failures == 0 else 1)
