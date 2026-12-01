extends SceneTree

const SUITES := [
	"res://tests/test_smoke.gd",
	"res://tests/test_card_duel_engine.gd",
	"res://tests/test_balance.gd",
	"res://tests/test_card_run_state.gd",
	"res://tests/test_save_manager.gd",
	"res://tests/test_card_duel_flow.gd",
	"res://tests/test_battle_visuals.gd",
	"res://tests/test_combat_engine.gd",
	"res://tests/test_synergy.gd",
	"res://tests/test_synergy_elements.gd",
	"res://tests/test_team_battle_view.gd",
	"res://tests/test_battle_polish.gd",
	"res://tests/test_card_elements.gd",
	"res://tests/test_element_status.gd",
	"res://tests/test_element_fx.gd",
	"res://tests/test_arena_campuses.gd",
	"res://tests/test_team_flow.gd",
	"res://tests/test_locale.gd",
	"res://tests/test_input_flow.gd",
	"res://tests/test_audio.gd",
	"res://tests/test_expanded_roster.gd",
	"res://tests/test_menu_motion.gd",
	"res://tests/test_menu_flow.gd",
	"res://tests/test_menu_keyboard.gd",
	"res://tests/test_briefing_preview.gd",
	"res://tests/test_ux_fixes.gd",
	"res://tests/test_locale_leaks.gd",
	"res://tests/test_settings.gd",
	"res://tests/test_deck_preset.gd",
	"res://tests/test_models_3d.gd",
	"res://tests/test_hero3d_roster.gd",
	"res://tests/test_menu_stage3d.gd",
	"res://tests/test_ui_tokens.gd",
	"res://tests/test_ui_motion.gd",
	"res://tests/test_meta_progress.gd",
	"res://tests/test_intro_sequence.gd",
	"res://tests/test_campaign_map_model.gd",
	"res://tests/test_meta_flow.gd",
	"res://tests/test_campaign_map_flow.gd",
	"res://tests/test_intro_flow.gd",
	"res://tests/test_economy.gd",
	"res://tests/test_mission_decks.gd",
	"res://tests/test_profile_view.gd",
	"res://tests/test_hero3d_unit.gd",
	"res://tests/test_hero3d_battle.gd",
	"res://tests/test_shop_polish.gd",
]

var assertions_failed := 0
var assertions_run := 0
var tests_run := 0
var tests_failed := 0
var current_test := ""

func _init() -> void:
	var filters := _filters()
	for path in SUITES:
		if filters.suite != "" and path.get_file().get_basename() != filters.suite:
			continue
		var suite = load(path).new()
		suite.runner = self
		for method in suite.get_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			if filters.test != "" and method_name != filters.test:
				continue
			current_test = "%s::%s" % [path.get_file().get_basename(), method_name]
			var before := assertions_failed
			var before_assertions := assertions_run
			suite.call(method_name)
			tests_run += 1
			if assertions_run == before_assertions:
				tests_failed += 1
				printerr("  %s: tidak ada assertion yang dijalankan (fungsi berhenti karena error?)" % current_test)
				print("FAIL " + current_test)
			elif assertions_failed == before:
				print("PASS " + current_test)
			else:
				tests_failed += 1
				print("FAIL " + current_test)
	print("%d/%d passed" % [tests_run - tests_failed, tests_run])
	quit(1 if tests_failed > 0 or tests_run == 0 else 0)

func record_assertion(condition: bool, message: String) -> void:
	assertions_run += 1
	if not condition:
		assertions_failed += 1
		printerr("  %s: %s" % [current_test, message])

func _filters() -> Dictionary:
	var result := {"suite": "", "test": ""}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--suite="):
			result.suite = arg.trim_prefix("--suite=")
		elif arg.begins_with("--test="):
			result.test = arg.trim_prefix("--test=")
	return result
