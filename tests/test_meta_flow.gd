extends TestBase
## Tes alur: wiring XP/pangkat di main.gd benar-benar memberi dan menyimpan XP.

const MetaProgressScript = preload("res://scripts/meta_progress.gd")


func _fresh_game() -> Object:
	# Mulai dari scratch meta yang bersih supaya tiap tes berdiri sendiri.
	MetaProgressScript._scratch_path = ""
	return load("res://main.gd").new()


func test_win_awards_xp_by_formula_and_persists() -> void:
	var game = _fresh_game()
	var before: int = game.meta.xp_total
	game.run_state.mission = 2
	game._award_run_xp(&"reward")
	eq(game.meta.xp_total - before, MetaProgressScript.xp_win(2), "XP menang = rumus misi")
	var reloaded = MetaProgressScript.load_progress()
	eq(reloaded.xp_total, game.meta.xp_total, "XP tersimpan di meta_path")
	game.free()


func test_loss_awards_small_xp() -> void:
	var game = _fresh_game()
	var before: int = game.meta.xp_total
	game._award_run_xp(&"game_over")
	eq(game.meta.xp_total - before, MetaProgressScript.xp_loss(), "XP kalah = rumus kalah")
	eq(game.meta.runs_completed, 1, "run selesai tercatat saat game over")
	game.free()


func test_champion_adds_bonus_and_counts_run() -> void:
	var game = _fresh_game()
	var before: int = game.meta.xp_total
	game.run_state.mission = 5
	game._award_run_xp(&"champion")
	eq(game.meta.xp_total - before, MetaProgressScript.xp_win(5) + MetaProgressScript.xp_champion_bonus(), "XP champion = menang + bonus")
	eq(game.meta.runs_completed, 1, "champion menambah run selesai")
	game.free()


func test_big_xp_ranks_up_and_flag_set() -> void:
	var game = _fresh_game()
	# Dorong XP cukup untuk melewati pangkat 1->2 dalam sekali menang misi tinggi
	# berulang; cukup verifikasi add_xp melaporkan ranked_up saat melewati batas.
	var span: int = MetaProgressScript.xp_to_next(1)
	game.last_xp_award = game.meta.add_xp(span + 5)
	check(game.meta.rank >= 2, "pangkat naik setelah melewati batas")
	check(bool(game.last_xp_award.get("ranked_up", false)), "flag ranked_up aktif")
	game.free()
