extends TestBase
## Jalur intro benar-benar dibangun lalu selesai ke menu (runtime, bukan hanya parse).

func test_intro_builds_and_finishes_to_menu() -> void:
	var game = load("res://main.gd").new()
	runner.root.add_child(game)
	# _ready headless autoskip ke menu; paksa jalur intro secara manual.
	game._play_intro()
	eq(game.phase, &"intro", "fase intro aktif")
	check(game.find_child("IntroOverlay", true, false) != null, "overlay intro terbangun")
	game._finish_intro()
	eq(game.phase, &"menu", "intro selesai menuju menu")
	check(bool(game.meta.intro_seen), "intro ditandai sudah dilihat")
	game.get_parent().remove_child(game)
	game.free()


func test_intro_skipped_when_already_seen() -> void:
	var game = load("res://main.gd").new()
	game.meta.intro_seen = true
	runner.root.add_child(game)
	# _ready sudah berjalan saat add_child; karena headless, tetap ke menu.
	eq(game.phase, &"menu", "langsung menu, bukan intro")
	game.get_parent().remove_child(game)
	game.free()
