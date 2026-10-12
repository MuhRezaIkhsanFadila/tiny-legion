# Tiny Legion Foundation and Persistence Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a parser-clean, headlessly tested foundation that owns run state, Indonesian/English localization, independent settings, recoverable run saves, and new/continue orchestration.

**Architecture:** Pure `RefCounted` models and codecs hold JSON-safe data and validation, while small `Node` services own state transitions and filesystem effects. `AppCoordinator` is the only integration layer: it applies preferences, starts or restores runs, and saves immutable snapshots emitted at phase checkpoints; battle, shop, placement, and UI remain outside this plan and consume the exact APIs below.

**Tech Stack:** Godot 4.7.2, typed GDScript, JSON resource files, Godot `FileAccess`/`DirAccess`, custom dependency-free headless test runner, Windows PowerShell 5.1.

## Global Constraints

- Source of truth: `docs/superpowers/specs/2026-10-12-tiny-legion-2-5d-final-design.md`; it supersedes `README.md`, `kontrak.md`, and the 2026-10-07 plan.
- Target: Windows desktop and Godot 4.7.2; use `C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe` for every automated command.
- Initial run values are HP `100`, coins `5`, wave `1`; coins cap at `20`; win gives `8`; loss or draw removes `10` HP and gives `4`; the run has `10` waves.
- Persisted schema starts at version `1`. There is no fabricated version-0 migration; reject every version other than `1` with `error.save.unsupported_version`.
- Supported locales are exactly `id` and `en`; default locale is `id`; both catalogs must have identical keys; official building names remain unchanged in both languages.
- Settings are stored separately from run data and survive both `start_new_game()` and `delete_current_run()`.
- Run checkpoints are saved when entering Draft, after a successful purchase/reroll snapshot is committed, when Placement is confirmed, and after Reward is applied.
- A battle checkpoint stores the pre-battle placement only. Continuing it restarts battle; no current HP, status, activation, animation, or mid-turn data is saved.
- Terminal `win` and `game_over` saves may be loaded for the result screen but are not Continue-able: `can_continue()` returns `false` for either phase.
- Save replacement on Windows uses a recoverable `<main>.tmp` / `<main>.previous` rotation. Validate temporary content before rotation and restore `.previous` if promoting `.tmp` fails.
- Invalid main saves are moved byte-for-byte to `run.corrupt-<timestamp>.json`, are never overwritten, and do not prevent starting a new game.
- Runtime state must not depend on `Node3D`, scenes, animation, or UI. All test suites run with `--headless --script res://tests/test_runner.gd`.
- Autoload scripts do not declare `class_name`; reusable non-autoload models/codecs do.
- GDScript indentation uses tabs. Do not edit `scripts/battle_engine.gd`, `scripts/unit.gd`, `scripts/card_data.gd`, or `scripts/wave_manager.gd` in this plan.
- Godot can exit `0` while reporting parse errors. Parser verification must inspect output for `SCRIPT ERROR`, `Parse Error`, and `ERROR:`.

---

## Exact File Map

| Path | Action | Responsibility |
|---|---|---|
| `main.gd` | Modify | Parser-clean, side-effect-free bootstrap. |
| `tests/test_runner.gd` | Create | Select suites/methods, run tests, print summary, return process status. |
| `tests/test_base.gd` | Create | Assertions and deterministic temporary-directory cleanup. |
| `tests/test_smoke.gd` | Create | Harness and bootstrap smoke coverage. |
| `scripts/state/run_state.gd` | Create | JSON-safe run snapshot and deep copy. |
| `tests/test_run_state.gd` | Create | Run snapshot unit tests. |
| `scripts/state/game_state.gd` | Create | Legal phase transitions, economy, rewards, checkpoint signals. |
| `tests/test_game_state.gd` | Create | Transition/economy/checkpoint tests. |
| `data/localization/id.json` | Create | Indonesian foundation copy. |
| `data/localization/en.json` | Create | English foundation copy. |
| `scripts/localization/localization_manager.gd` | Create | Catalog validation, locale selection, lookup/interpolation. |
| `tests/test_localization_manager.gd` | Create | Locale parity and error tests. |
| `scripts/persistence/settings_store.gd` | Create | Independent locale/audio persistence. |
| `tests/test_settings_store.gd` | Create | Defaults, validation, and settings round-trip tests. |
| `scripts/persistence/run_save_codec.gd` | Create | Schema-v1 encoding and strict decoding. |
| `tests/test_run_save_codec.gd` | Create | Schema and reference-integrity tests. |
| `scripts/persistence/save_manager.gd` | Create | Temporary validation, previous-file rotation, corrupt backup. |
| `tests/test_save_manager.gd` | Create | Real filesystem transaction and corruption tests. |
| `scripts/app/app_coordinator.gd` | Create | New/continue/delete/locale operations and autosave wiring. |
| `tests/test_app_coordinator.gd` | Create | Foundation integration tests with injected services. |
| `project.godot` | Modify | Register foundation autoloads in dependency order. |

## Shared Contracts

The schema-v1 JSON shape is:

```json
{
  "schema_version": 1,
  "run_seed": 123456,
  "checkpoint_phase": "draft",
  "wave": 1,
  "player_hp": 100,
  "coins": 5,
  "units": [{"instance_id":"unit-000001","card_id":"bot","level":1}],
  "bench": ["unit-000001"],
  "placement": {"unit-000001":[0,2]},
  "shop_offers": ["bot", null, "guard", "drone", "sniper"]
}
```

Result dictionaries use one consistent shape:

```gdscript
{"ok": true, "value": value, "error_key": &"", "field": ""}
{"ok": false, "value": null, "error_key": &"error.save.invalid_field", "field": "placement.unit-000001"}
```

Future plans must use these boundaries:

- `ShopManager` calls `GameState.commit_draft_checkpoint(units, bench, shop_offers, coins)` only after a purchase or reroll succeeds.
- `BoardManager` keys placement by stable `instance_id` and passes it to `GameState.confirm_placement(placement)`.
- `BattleEngine` reports `&"player"`, `&"enemy"`, or `&"draw"`; the integration calls `GameState.enter_reward()` then `GameState.apply_reward(outcome)`.
- Battle setup reads `GameState.get_snapshot().placement`; when the checkpoint phase is `battle`, it starts a fresh battle from that placement.
- UI displays `LocalizationManager.text(error_key)` and never stores translated strings in state or saves.

---

### Task 1: Parser-Clean Bootstrap and Shared Headless Harness

**Files:**
- Modify: `main.gd:1-222`
- Create: `tests/test_base.gd`
- Create: `tests/test_smoke.gd`
- Create: `tests/test_runner.gd`

**Interfaces:**
- Consumes: Godot `SceneTree`, command-line user arguments after `--`.
- Produces: `TestBase.check(condition: bool, message: String) -> bool`, `eq(actual: Variant, expected: Variant, message: String) -> bool`, `make_temp_dir(name: String) -> String`, `remove_tree(path: String) -> void`; runner options `--suite=<file-stem>` and `--test=<method>`.

- [ ] **Step 1: Replace the invalid bootstrap and write a smoke suite before the runner exists**

Replace `main.gd` completely:

```gdscript
extends Node


func _ready() -> void:
	pass
```

Create `tests/test_base.gd`:

```gdscript
class_name TestBase
extends RefCounted

var runner: SceneTree

func check(condition: bool, message := "") -> bool:
	runner.record_assertion(condition, message)
	return condition

func eq(actual: Variant, expected: Variant, message := "") -> bool:
	return check(actual == expected, "%s (got %s, expected %s)" % [message, actual, expected])

func make_temp_dir(name: String) -> String:
	var path := "user://tests/%s-%d" % [name, Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	return path

func remove_tree(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute):
		return
	var dir := DirAccess.open(absolute)
	for file_name in dir.get_files():
		dir.remove(file_name)
	for child in dir.get_directories():
		remove_tree(path.path_join(child))
	DirAccess.remove_absolute(absolute)
```

Create `tests/test_smoke.gd`:

```gdscript
extends TestBase

func test_harness_runs() -> void:
	eq(1 + 1, 2, "arithmetic smoke test")

func test_main_script_loads() -> void:
	check(load("res://main.gd") != null, "main.gd must parse")
```

- [ ] **Step 2: Run the missing runner and verify the red state**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: nonzero exit and an error that `res://tests/test_runner.gd` cannot be loaded.

- [ ] **Step 3: Implement the shared runner**

Create `tests/test_runner.gd`:

```gdscript
extends SceneTree

const SUITES := [
	"res://tests/test_smoke.gd",
]

var assertions_failed := 0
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
			suite.call(method_name)
			tests_run += 1
			if assertions_failed == before:
				print("PASS " + current_test)
			else:
				tests_failed += 1
				print("FAIL " + current_test)
	print("%d/%d passed" % [tests_run - tests_failed, tests_run])
	quit(1 if tests_failed > 0 or tests_run == 0 else 0)

func record_assertion(condition: bool, message: String) -> void:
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
```

- [ ] **Step 4: Run smoke tests and parser verification**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_smoke
```

Expected: `2/2 passed`, exit code `0`.

Run:

```powershell
$output = & "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --editor --quit 2>&1; $code = $LASTEXITCODE; $output; if ($code -ne 0 -or ($output -match 'SCRIPT ERROR|Parse Error|ERROR:')) { exit 1 }
```

Expected: exit code `0` and no matching error text.

- [ ] **Step 5: Commit the harness boundary**

```powershell
git add main.gd tests/test_base.gd tests/test_smoke.gd tests/test_runner.gd
git commit -m "test: add headless foundation harness"
```

---

### Task 2: JSON-Safe RunState Snapshots

**Files:**
- Create: `scripts/state/run_state.gd`
- Create: `tests/test_run_state.gd`
- Modify: `tests/test_runner.gd:3-5`

**Interfaces:**
- Consumes: initial values supplied by `GameState`.
- Produces: `RunState.create_new(seed: int, initial_hp: int, initial_coins: int) -> RunState`, `copy() -> RunState`, `to_dictionary() -> Dictionary`; public fields exactly matching schema v1.

- [ ] **Step 1: Write failing snapshot tests and register the suite**

Create `tests/test_run_state.gd`:

```gdscript
extends TestBase

func test_new_snapshot_has_schema_defaults() -> void:
	var state := RunState.create_new(42, 100, 5)
	eq(state.schema_version, 1, "schema")
	eq(state.run_seed, 42, "seed")
	eq(state.checkpoint_phase, &"draft", "phase")
	eq(state.wave, 1, "wave")
	eq(state.player_hp, 100, "hp")
	eq(state.coins, 5, "coins")
	eq(state.shop_offers, [null, null, null, null, null], "five slots")

func test_copy_is_deep() -> void:
	var state := RunState.create_new(42, 100, 5)
	state.units = [{"instance_id": "unit-1", "card_id": "bot", "level": 1}]
	var cloned := state.copy()
	cloned.units[0].level = 2
	eq(state.units[0].level, 1, "nested unit must not alias")

func test_dictionary_uses_json_safe_coordinates() -> void:
	var state := RunState.create_new(42, 100, 5)
	state.placement = {"unit-1": Vector2i(0, 2)}
	eq(state.to_dictionary().placement, {"unit-1": [0, 2]}, "coordinate array")
	check(not state.to_dictionary().has("battle_hp"), "no battle runtime")
```

Add `"res://tests/test_run_state.gd"` to `SUITES` in `tests/test_runner.gd`.

- [ ] **Step 2: Run the suite and verify it fails**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_run_state
```

Expected: parse/load failure because global class `RunState` does not exist.

- [ ] **Step 3: Implement RunState**

Create `scripts/state/run_state.gd`:

```gdscript
class_name RunState
extends RefCounted

const SCHEMA_VERSION := 1

var schema_version := SCHEMA_VERSION
var run_seed: int
var checkpoint_phase: StringName = &"draft"
var wave := 1
var player_hp: int
var coins: int
var units: Array[Dictionary] = []
var bench: Array[String] = []
var placement: Dictionary = {}
var shop_offers: Array = [null, null, null, null, null]

static func create_new(seed: int, initial_hp: int, initial_coins: int) -> RunState:
	var state := RunState.new()
	state.run_seed = seed
	state.player_hp = initial_hp
	state.coins = initial_coins
	return state

func copy() -> RunState:
	var result := RunState.new()
	result.schema_version = schema_version
	result.run_seed = run_seed
	result.checkpoint_phase = checkpoint_phase
	result.wave = wave
	result.player_hp = player_hp
	result.coins = coins
	result.units = units.duplicate(true)
	result.bench = bench.duplicate()
	result.placement = placement.duplicate(true)
	result.shop_offers = shop_offers.duplicate(true)
	return result

func to_dictionary() -> Dictionary:
	var encoded_placement := {}
	for instance_id in placement:
		var cell: Vector2i = placement[instance_id]
		encoded_placement[instance_id] = [cell.x, cell.y]
	return {
		"schema_version": schema_version,
		"run_seed": run_seed,
		"checkpoint_phase": String(checkpoint_phase),
		"wave": wave,
		"player_hp": player_hp,
		"coins": coins,
		"units": units.duplicate(true),
		"bench": bench.duplicate(),
		"placement": encoded_placement,
		"shop_offers": shop_offers.duplicate(true),
	}
```

- [ ] **Step 4: Run focused and cumulative tests**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_run_state
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: `3/3 passed`, then `5/5 passed`.

- [ ] **Step 5: Commit RunState**

```powershell
git add scripts/state/run_state.gd tests/test_run_state.gd tests/test_runner.gd
git commit -m "feat: add serializable run snapshots"
```

---

### Task 3: GameState Transitions, Economy, and Checkpoints

**Files:**
- Create: `scripts/state/game_state.gd`
- Create: `tests/test_game_state.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: `RunState`; future shop/board/battle integrations described in Shared Contracts.
- Produces: signals `state_changed(snapshot: RunState)`, `phase_changed(phase: StringName)`, `economy_changed(player_hp: int, coins: int)`, `checkpoint_requested(reason: StringName, snapshot: RunState)`, `run_finished(result: StringName)`; methods `has_active_run() -> bool`, `start_new_run(seed: int) -> RunState`, `restore_run(snapshot: RunState) -> void`, `get_snapshot() -> RunState`, `enter_draft(shop_offers: Array) -> bool`, `commit_draft_checkpoint(units: Array[Dictionary], bench: Array[String], shop_offers: Array, coins: int) -> bool`, `enter_placement() -> bool`, `confirm_placement(placement: Dictionary) -> bool`, `enter_reward() -> bool`, `apply_reward(outcome: StringName) -> bool`, `abandon_run() -> void`.

- [ ] **Step 1: Write failing transition tests**

Create `tests/test_game_state.gd`:

```gdscript
extends TestBase
const GameStateScript := preload("res://scripts/state/game_state.gd")

func test_new_run_defaults_and_checkpoint() -> void:
	var game = GameStateScript.new()
	var events := []
	game.checkpoint_requested.connect(func(reason, snapshot): events.append([reason, snapshot]))
	var state = game.start_new_run(77)
	eq([state.player_hp, state.coins, state.wave], [100, 5, 1], "defaults")
	eq(events.size(), 1, "one checkpoint")
	eq(events[0][0], &"entered_draft", "reason")

func test_placement_requires_one_to_four_player_cells() -> void:
	var game = GameStateScript.new()
	game.start_new_run(1)
	game.enter_placement()
	check(not game.confirm_placement({}), "empty rejected")
	check(not game.confirm_placement({"u": Vector2i(4, 0)}), "enemy side rejected")
	check(game.confirm_placement({"u": Vector2i(3, 3)}), "legal placement")
	eq(game.get_snapshot().checkpoint_phase, &"battle", "battle checkpoint")

func test_rewards_and_terminal_rules() -> void:
	var game = GameStateScript.new()
	game.start_new_run(1)
	game.current.checkpoint_phase = &"battle"
	check(game.enter_reward(), "battle to reward")
	check(game.apply_reward(&"draw"), "draw accepted")
	eq([game.current.player_hp, game.current.coins, game.current.wave], [90, 9, 2], "draw loss reward")
	game.current.checkpoint_phase = &"reward"
	game.current.wave = 10
	check(game.apply_reward(&"player"), "final win")
	eq(game.current.checkpoint_phase, &"win", "terminal win")

func test_invalid_transition_does_not_mutate() -> void:
	var game = GameStateScript.new()
	game.start_new_run(1)
	var before := game.get_snapshot().to_dictionary()
	check(not game.apply_reward(&"bogus"), "invalid outcome")
	eq(game.get_snapshot().to_dictionary(), before, "unchanged")
```

Register `test_game_state.gd` in `SUITES`.

- [ ] **Step 2: Run tests and verify missing implementation failure**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_game_state
```

Expected: load failure because `scripts/state/game_state.gd` does not exist.

- [ ] **Step 3: Implement GameState**

Create `scripts/state/game_state.gd`:

```gdscript
extends Node

signal state_changed(snapshot: RunState)
signal phase_changed(phase: StringName)
signal economy_changed(player_hp: int, coins: int)
signal checkpoint_requested(reason: StringName, snapshot: RunState)
signal run_finished(result: StringName)

const INITIAL_HP := 100
const INITIAL_COINS := 5
const MAX_COINS := 20
const WIN_REWARD := 8
const LOSS_REWARD := 4
const LOSS_HP := 10
const FINAL_WAVE := 10
const PHASES := [&"draft", &"placement", &"battle", &"reward", &"win", &"game_over"]

var current: RunState

func has_active_run() -> bool:
	return current != null

func start_new_run(seed: int) -> RunState:
	current = RunState.create_new(seed, INITIAL_HP, INITIAL_COINS)
	_emit_state()
	_checkpoint(&"entered_draft")
	return get_snapshot()

func restore_run(snapshot: RunState) -> void:
	current = snapshot.copy()
	_emit_state()

func get_snapshot() -> RunState:
	return current.copy() if current != null else null

func enter_draft(shop_offers: Array) -> bool:
	if current == null or shop_offers.size() != 5:
		return false
	current.checkpoint_phase = &"draft"
	current.shop_offers = shop_offers.duplicate(true)
	_emit_state()
	_checkpoint(&"entered_draft")
	return true

func commit_draft_checkpoint(units: Array[Dictionary], bench: Array[String], shop_offers: Array, coins: int) -> bool:
	if current == null or current.checkpoint_phase != &"draft" or shop_offers.size() != 5 or coins < 0 or coins > MAX_COINS:
		return false
	current.units = units.duplicate(true)
	current.bench = bench.duplicate()
	current.shop_offers = shop_offers.duplicate(true)
	current.coins = coins
	_emit_state()
	_checkpoint(&"draft_transaction")
	return true

func enter_placement() -> bool:
	if current == null or current.checkpoint_phase != &"draft":
		return false
	current.checkpoint_phase = &"placement"
	_emit_state()
	return true

func confirm_placement(value: Dictionary) -> bool:
	if current == null or current.checkpoint_phase != &"placement" or value.is_empty() or value.size() > 4:
		return false
	var occupied := {}
	for instance_id in value:
		var cell: Variant = value[instance_id]
		if not cell is Vector2i or cell.x < 0 or cell.x > 3 or cell.y < 0 or cell.y > 3 or occupied.has(cell):
			return false
		occupied[cell] = true
	current.placement = value.duplicate(true)
	current.checkpoint_phase = &"battle"
	_emit_state()
	_checkpoint(&"placement_confirmed")
	return true

func enter_reward() -> bool:
	if current == null or current.checkpoint_phase != &"battle":
		return false
	current.checkpoint_phase = &"reward"
	_emit_state()
	return true

func apply_reward(outcome: StringName) -> bool:
	if current == null or current.checkpoint_phase != &"reward" or outcome not in [&"player", &"enemy", &"draw"]:
		return false
	if outcome == &"player":
		current.coins = mini(MAX_COINS, current.coins + WIN_REWARD)
		if current.wave == FINAL_WAVE:
			current.checkpoint_phase = &"win"
			_finish(&"player")
			return true
	else:
		current.player_hp = maxi(0, current.player_hp - LOSS_HP)
		current.coins = mini(MAX_COINS, current.coins + LOSS_REWARD)
		if current.player_hp == 0:
			current.checkpoint_phase = &"game_over"
			_finish(outcome)
			return true
	current.wave += 1
	current.checkpoint_phase = &"draft"
	_emit_state()
	_checkpoint(&"reward_applied")
	return true

func abandon_run() -> void:
	current = null

func _finish(result: StringName) -> void:
	_emit_state()
	_checkpoint(&"run_finished")
	run_finished.emit(result)

func _checkpoint(reason: StringName) -> void:
	checkpoint_requested.emit(reason, get_snapshot())

func _emit_state() -> void:
	state_changed.emit(get_snapshot())
	phase_changed.emit(current.checkpoint_phase)
	economy_changed.emit(current.player_hp, current.coins)
```

- [ ] **Step 4: Add edge cases, then run all tests**

Append to `tests/test_game_state.gd`:

```gdscript
func test_placement_rejects_duplicate_cells_and_five_units() -> void:
	var game = GameStateScript.new()
	game.start_new_run(1)
	game.enter_placement()
	check(not game.confirm_placement({"u1":Vector2i(0,0), "u2":Vector2i(0,0)}), "duplicate cell")
	check(not game.confirm_placement({"u1":Vector2i(0,0), "u2":Vector2i(1,0), "u3":Vector2i(2,0), "u4":Vector2i(3,0), "u5":Vector2i(0,1)}), "five units")

func test_win_caps_coins_and_zero_hp_ends_run() -> void:
	var game = GameStateScript.new()
	game.start_new_run(1)
	game.current.checkpoint_phase = &"reward"
	game.current.wave = 10
	game.current.coins = 18
	game.apply_reward(&"player")
	eq(game.current.coins, 20, "coin cap")
	game.start_new_run(2)
	game.current.checkpoint_phase = &"reward"
	game.current.player_hp = 5
	game.apply_reward(&"enemy")
	eq(game.current.checkpoint_phase, &"game_over", "zero hp terminal")
	eq(game.current.player_hp, 0, "hp clamped")

func test_draft_commit_emits_one_checkpoint() -> void:
	var game = GameStateScript.new()
	game.start_new_run(1)
	var count := [0]
	game.checkpoint_requested.connect(func(_reason, _snapshot): count[0] += 1)
	check(game.commit_draft_checkpoint([], [], ["bot", null, "guard", "drone", "sniper"], 4), "commit")
	eq(count[0], 1, "one checkpoint")
```

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: every registered test prints `PASS`, final count equals the number of `test_` methods, exit code `0`.

- [ ] **Step 5: Commit GameState**

```powershell
git add scripts/state/game_state.gd tests/test_game_state.gd tests/test_runner.gd
git commit -m "feat: add run phase and reward state"
```

---

### Task 4: Indonesian and English Localization

**Files:**
- Create: `data/localization/id.json`
- Create: `data/localization/en.json`
- Create: `scripts/localization/localization_manager.gd`
- Create: `tests/test_localization_manager.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: JSON object of string keys to string values.
- Produces: signals `locale_changed(locale: StringName)`, `catalog_error(file_path: String, field: String, message: String)`; `load_catalogs(paths: Dictionary = DEFAULT_PATHS) -> bool`, `set_locale(locale: StringName) -> bool`, `get_locale() -> StringName`, `text(key: StringName, values: Dictionary = {}) -> String`, `has_key(key: StringName, locale: StringName = current_locale) -> bool`, `validate_key_parity() -> Dictionary`.

- [ ] **Step 1: Create equal catalogs and failing behavior tests**

Create both JSON files with exactly these keys; use these respective values:

```json
{"menu.new_game":"Main Baru","menu.continue":"Lanjutkan","menu.settings":"Pengaturan","menu.credits":"Kredit","menu.quit":"Keluar","phase.draft":"Draft","phase.placement":"Penempatan","phase.battle":"Battle","phase.reward":"Hadiah","phase.win":"Menang","phase.game_over":"Game Over","result.player":"Menang","result.enemy":"Kalah","result.draw":"Seri","error.save.corrupt":"Save rusak dipindahkan ke backup.","error.save.invalid_field":"Field save tidak valid: {field}","error.save.unsupported_version":"Versi save tidak didukung.","error.save.write_failed":"Save gagal ditulis.","error.settings.invalid":"Pengaturan tidak valid.","error.localization.invalid_catalog":"File localization tidak valid.","ability.taunt":"Taunt","ability.splash":"Splash","ability.freeze":"Freeze","ability.poison":"Poison","building.north":"Hukum","building.south":"FTI","building.east":"Studi Islam","building.west":"FISIP"}
```

```json
{"menu.new_game":"New Game","menu.continue":"Continue","menu.settings":"Settings","menu.credits":"Credits","menu.quit":"Quit","phase.draft":"Draft","phase.placement":"Placement","phase.battle":"Battle","phase.reward":"Reward","phase.win":"Victory","phase.game_over":"Game Over","result.player":"Victory","result.enemy":"Defeat","result.draw":"Draw","error.save.corrupt":"The corrupt save was moved to a backup.","error.save.invalid_field":"Invalid save field: {field}","error.save.unsupported_version":"This save version is not supported.","error.save.write_failed":"The save could not be written.","error.settings.invalid":"The settings are invalid.","error.localization.invalid_catalog":"The localization file is invalid.","ability.taunt":"Taunt","ability.splash":"Splash","ability.freeze":"Freeze","ability.poison":"Poison","building.north":"Hukum","building.south":"FTI","building.east":"Studi Islam","building.west":"FISIP"}
```

Create `tests/test_localization_manager.gd`:

```gdscript
extends TestBase
const LocalizationScript := preload("res://scripts/localization/localization_manager.gd")

func test_catalog_parity_and_switching() -> void:
	var manager = LocalizationScript.new()
	check(manager.load_catalogs(), "catalogs load")
	check(manager.validate_key_parity().ok, "same keys")
	eq(manager.text(&"menu.continue"), "Lanjutkan", "default id")
	check(manager.set_locale(&"en"), "switch")
	eq(manager.text(&"menu.continue"), "Continue", "english")

func test_invalid_locale_and_missing_key_are_visible() -> void:
	var manager = LocalizationScript.new()
	manager.load_catalogs()
	check(not manager.set_locale(&"fr"), "unsupported")
	eq(manager.get_locale(), &"id", "unchanged")
	eq(manager.text(&"missing.key"), "[missing:missing.key]", "sentinel")

func test_named_interpolation() -> void:
	var manager = LocalizationScript.new()
	manager.load_catalogs()
	eq(manager.text(&"error.save.invalid_field", {"field": "wave"}), "Field save tidak valid: wave", "format")
```

Register the suite.

- [ ] **Step 2: Run and verify the manager is missing**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_localization_manager
```

Expected: load failure for `res://scripts/localization/localization_manager.gd`.

- [ ] **Step 3: Implement catalog loading and lookup**

Create `scripts/localization/localization_manager.gd`:

```gdscript
extends Node

signal locale_changed(locale: StringName)
signal catalog_error(file_path: String, field: String, message: String)

const SUPPORTED_LOCALES := [&"id", &"en"]
const DEFAULT_LOCALE := &"id"
const DEFAULT_PATHS := {&"id": "res://data/localization/id.json", &"en": "res://data/localization/en.json"}

var current_locale: StringName = DEFAULT_LOCALE
var catalogs := {}

func load_catalogs(paths: Dictionary = DEFAULT_PATHS) -> bool:
	var loaded := {}
	for locale in SUPPORTED_LOCALES:
		var path: String = paths.get(locale, "")
		if path == "" or not FileAccess.file_exists(path):
			catalog_error.emit(path, String(locale), "missing file")
			return false
		var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not value is Dictionary:
			catalog_error.emit(path, "root", "expected object")
			return false
		for key in value:
			if not value[key] is String:
				catalog_error.emit(path, String(key), "expected string")
				return false
		loaded[locale] = value
	catalogs = loaded
	var parity := validate_key_parity()
	if not parity.ok:
		catalog_error.emit("", "keys", JSON.stringify(parity.missing_by_locale))
		return false
	return true

func set_locale(locale: StringName) -> bool:
	if locale not in SUPPORTED_LOCALES:
		return false
	current_locale = locale
	locale_changed.emit(locale)
	return true

func get_locale() -> StringName:
	return current_locale

func text(key: StringName, values: Dictionary = {}) -> String:
	if not has_key(key):
		return "[missing:%s]" % key
	var result: String = catalogs[current_locale][String(key)]
	for name in values:
		result = result.replace("{%s}" % name, str(values[name]))
	return result

func has_key(key: StringName, locale: StringName = current_locale) -> bool:
	return catalogs.has(locale) and catalogs[locale].has(String(key))

func validate_key_parity() -> Dictionary:
	var missing := {"id": [], "en": []}
	if not catalogs.has(&"id") or not catalogs.has(&"en"):
		return {"ok": false, "missing_by_locale": missing}
	for key in catalogs[&"id"]:
		if not catalogs[&"en"].has(key): missing.en.append(key)
	for key in catalogs[&"en"]:
		if not catalogs[&"id"].has(key): missing.id.append(key)
	return {"ok": missing.id.is_empty() and missing.en.is_empty(), "missing_by_locale": missing}
```

- [ ] **Step 4: Run localization and cumulative tests**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_localization_manager
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: localization suite passes, then all registered tests pass; both catalogs contain the same 28 keys.

- [ ] **Step 5: Commit localization**

```powershell
git add data/localization scripts/localization/localization_manager.gd tests/test_localization_manager.gd tests/test_runner.gd
git commit -m "feat: add Indonesian and English localization"
```

---

### Task 5: Independent Settings Persistence

**Files:**
- Create: `scripts/persistence/settings_store.gd`
- Create: `tests/test_settings_store.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: JSON file path, locales `id`/`en`, volume values `0.0..1.0`.
- Produces: `configure_path(path: String) -> void`, `load_settings() -> Dictionary`, `save_settings(settings: Dictionary) -> Error`, `validate_settings(value: Variant) -> Dictionary`; signals `settings_loaded(settings: Dictionary)`, `settings_saved(settings: Dictionary)`, `settings_error(error_key: StringName)`.

- [ ] **Step 1: Write failing settings tests**

Create `tests/test_settings_store.gd` with these concrete tests:

```gdscript
extends TestBase
const SettingsScript := preload("res://scripts/persistence/settings_store.gd")

func test_missing_file_returns_defaults() -> void:
	var store = SettingsScript.new()
	var root := make_temp_dir("settings-default")
	store.configure_path(root.path_join("settings.json"))
	eq(store.load_settings(), store.DEFAULT_SETTINGS, "defaults")
	remove_tree(root)

func test_round_trip_and_validation() -> void:
	var store = SettingsScript.new()
	var root := make_temp_dir("settings-roundtrip")
	store.configure_path(root.path_join("settings.json"))
	var value := {"locale":"en", "master_volume":0.5, "music_volume":0.25, "sfx_volume":0.75}
	eq(store.save_settings(value), OK, "save")
	eq(store.load_settings(), value, "round trip")
	check(not store.validate_settings({"locale":"fr"}).ok, "locale rejected")
	check(not store.validate_settings({"master_volume":1.1}).ok, "volume rejected")
	remove_tree(root)
```

Register the suite, then run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_settings_store
```

Expected: load failure for `res://scripts/persistence/settings_store.gd`.

- [ ] **Step 2: Implement the settings store**

Create `scripts/persistence/settings_store.gd`:

```gdscript
extends Node

signal settings_loaded(settings: Dictionary)
signal settings_saved(settings: Dictionary)
signal settings_error(error_key: StringName)

const DEFAULT_SETTINGS := {"locale":"id", "master_volume":1.0, "music_volume":1.0, "sfx_volume":1.0}
var settings_path := "user://settings.json"

func configure_path(path: String) -> void:
	settings_path = path

func load_settings() -> Dictionary:
	if not FileAccess.file_exists(settings_path):
		var defaults := DEFAULT_SETTINGS.duplicate()
		settings_loaded.emit(defaults)
		return defaults
	var checked := validate_settings(JSON.parse_string(FileAccess.get_file_as_string(settings_path)))
	if not checked.ok:
		settings_error.emit(&"error.settings.invalid")
		return DEFAULT_SETTINGS.duplicate()
	settings_loaded.emit(checked.value)
	return checked.value

func save_settings(settings: Dictionary) -> Error:
	var checked := validate_settings(settings)
	if not checked.ok:
		settings_error.emit(&"error.settings.invalid")
		return ERR_INVALID_DATA
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(settings_path.get_base_dir()))
	var file := FileAccess.open(settings_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(checked.value))
	file.close()
	settings_saved.emit(checked.value)
	return OK

func validate_settings(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {"ok":false, "value":null, "error_key":&"error.settings.invalid", "field":"root"}
	var result := DEFAULT_SETTINGS.duplicate()
	result.merge(value, true)
	if result.locale not in ["id", "en"]:
		return {"ok":false, "value":null, "error_key":&"error.settings.invalid", "field":"locale"}
	for field in ["master_volume", "music_volume", "sfx_volume"]:
		if not result[field] is float and not result[field] is int:
			return {"ok":false, "value":null, "error_key":&"error.settings.invalid", "field":field}
		result[field] = float(result[field])
		if result[field] < 0.0 or result[field] > 1.0:
			return {"ok":false, "value":null, "error_key":&"error.settings.invalid", "field":field}
	return {"ok":true, "value":result, "error_key":&"", "field":""}
```

- [ ] **Step 3: Add corruption and partial-default tests**

Append to `tests/test_settings_store.gd`:

```gdscript
func test_corrupt_file_returns_defaults() -> void:
	var store = SettingsScript.new()
	var root := make_temp_dir("settings-corrupt")
	var path := root.path_join("settings.json")
	store.configure_path(path)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	eq(store.load_settings(), store.DEFAULT_SETTINGS, "corrupt fallback")
	remove_tree(root)

func test_missing_volume_fields_receive_defaults() -> void:
	var store = SettingsScript.new()
	var checked := store.validate_settings({"locale":"en"})
	check(checked.ok, "partial settings accepted")
	eq(checked.value, {"locale":"en", "master_volume":1.0, "music_volume":1.0, "sfx_volume":1.0}, "defaults merged")
```

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_settings_store
```

Expected: all settings tests pass and no file outside each temporary directory changes.

- [ ] **Step 4: Run all tests**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: every test passes with exit code `0`.

- [ ] **Step 5: Commit settings persistence**

```powershell
git add scripts/persistence/settings_store.gd tests/test_settings_store.gd tests/test_runner.gd
git commit -m "feat: persist locale and audio settings"
```

---

### Task 6: Strict Schema-v1 Run Save Codec

**Files:**
- Create: `scripts/persistence/run_save_codec.gd`
- Create: `tests/test_run_save_codec.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: schema-v1 dictionaries and `RunState`.
- Produces: `RunSaveCodec.encode(snapshot: RunState) -> Dictionary`, `decode(value: Variant) -> Dictionary`, `validate_current(value: Variant) -> Dictionary`; all results follow Shared Contracts.

- [ ] **Step 1: Write failing codec tests**

Create `tests/test_run_save_codec.gd`:

```gdscript
extends TestBase

func valid_data() -> Dictionary:
	return {"schema_version":1,"run_seed":7,"checkpoint_phase":"battle","wave":2,"player_hp":90,"coins":9,"units":[{"instance_id":"u1","card_id":"bot","level":1}],"bench":[],"placement":{"u1":[0,1]},"shop_offers":["bot",null,"guard","drone","sniper"]}

func test_round_trip_restores_vectors() -> void:
	var codec := RunSaveCodec.new()
	var result := codec.decode(valid_data())
	check(result.ok, "valid")
	eq(result.value.placement.u1, Vector2i(0, 1), "vector restored")
	eq(codec.encode(result.value), valid_data(), "round trip")

func test_rejects_unknown_version_and_references() -> void:
	var codec := RunSaveCodec.new()
	var future := valid_data(); future.schema_version = 2
	eq(codec.decode(future).error_key, &"error.save.unsupported_version", "version")
	var bad := valid_data(); bad.bench = ["missing"]
	eq(codec.decode(bad).field, "bench.0", "reference")

func test_rejects_invalid_placement_and_shop_shape() -> void:
	var codec := RunSaveCodec.new()
	var bad := valid_data(); bad.placement.u1 = [4, 0]
	check(not codec.decode(bad).ok, "enemy column")
	bad = valid_data(); bad.shop_offers = ["bot"]
	check(not codec.decode(bad).ok, "five slots required")
```

Register the suite and run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_run_save_codec
```

Expected: parse failure because global class `RunSaveCodec` does not exist.

- [ ] **Step 2: Implement complete validation and decoding**

Create `scripts/persistence/run_save_codec.gd`:

```gdscript
class_name RunSaveCodec
extends RefCounted

const CURRENT_VERSION := 1
const PHASES := ["draft", "placement", "battle", "reward", "win", "game_over"]

func encode(snapshot: RunState) -> Dictionary:
	return snapshot.to_dictionary()

func decode(value: Variant) -> Dictionary:
	var checked := validate_current(value)
	if not checked.ok: return checked
	var state := RunState.new()
	state.schema_version = value.schema_version
	state.run_seed = value.run_seed
	state.checkpoint_phase = StringName(value.checkpoint_phase)
	state.wave = value.wave
	state.player_hp = value.player_hp
	state.coins = value.coins
	state.units.assign(value.units.duplicate(true))
	state.bench.assign(value.bench.duplicate())
	for id in value.placement:
		state.placement[id] = Vector2i(value.placement[id][0], value.placement[id][1])
	state.shop_offers = value.shop_offers.duplicate(true)
	return _ok(state)

func validate_current(value: Variant) -> Dictionary:
	if not value is Dictionary: return _bad("root")
	if not value.has("schema_version") or not value.schema_version is int: return _bad("schema_version")
	if value.schema_version != CURRENT_VERSION: return _bad("schema_version", &"error.save.unsupported_version")
	var required := ["run_seed","checkpoint_phase","wave","player_hp","coins","units","bench","placement","shop_offers"]
	for field in required:
		if not value.has(field): return _bad(field)
	if not value.run_seed is int: return _bad("run_seed")
	if not value.checkpoint_phase is String or value.checkpoint_phase not in PHASES: return _bad("checkpoint_phase")
	if not value.wave is int or value.wave < 1 or value.wave > 10: return _bad("wave")
	if not value.player_hp is int or value.player_hp < 0 or value.player_hp > 100: return _bad("player_hp")
	if not value.coins is int or value.coins < 0 or value.coins > 20: return _bad("coins")
	if not value.units is Array: return _bad("units")
	var ids := {}
	for i in value.units.size():
		var unit: Variant = value.units[i]
		if not unit is Dictionary: return _bad("units.%d" % i)
		for field in ["instance_id", "card_id", "level"]:
			if not unit.has(field): return _bad("units.%d.%s" % [i, field])
		if not unit.instance_id is String or unit.instance_id == "" or ids.has(unit.instance_id): return _bad("units.%d.instance_id" % i)
		if not unit.card_id is String or unit.card_id == "": return _bad("units.%d.card_id" % i)
		if not unit.level is int or unit.level < 1 or unit.level > 3: return _bad("units.%d.level" % i)
		ids[unit.instance_id] = true
	if not value.bench is Array: return _bad("bench")
	var bench_ids := {}
	for i in value.bench.size():
		if not value.bench[i] is String or not ids.has(value.bench[i]) or bench_ids.has(value.bench[i]): return _bad("bench.%d" % i)
		bench_ids[value.bench[i]] = true
	if not value.placement is Dictionary or value.placement.size() > 4: return _bad("placement")
	var occupied := {}
	for id in value.placement:
		var cell: Variant = value.placement[id]
		if not ids.has(id): return _bad("placement.%s" % id)
		if not cell is Array or cell.size() != 2 or not cell[0] is int or not cell[1] is int: return _bad("placement.%s" % id)
		if cell[0] < 0 or cell[0] > 3 or cell[1] < 0 or cell[1] > 3: return _bad("placement.%s" % id)
		var key := "%d,%d" % cell
		if occupied.has(key): return _bad("placement.%s" % id)
		occupied[key] = true
	if not value.shop_offers is Array or value.shop_offers.size() != 5: return _bad("shop_offers")
	for i in value.shop_offers.size():
		if value.shop_offers[i] != null and (not value.shop_offers[i] is String or value.shop_offers[i] == ""): return _bad("shop_offers.%d" % i)
	return _ok(value)

func _ok(value: Variant) -> Dictionary:
	return {"ok":true, "value":value, "error_key":&"", "field":""}

func _bad(field: String, key: StringName = &"error.save.invalid_field") -> Dictionary:
	return {"ok":false, "value":null, "error_key":key, "field":field}
```

- [ ] **Step 3: Add exhaustive boundary tests**

Append to `tests/test_run_save_codec.gd`:

```gdscript
func test_numeric_boundaries() -> void:
	var codec := RunSaveCodec.new()
	for pair in [["wave",0],["wave",11],["player_hp",-1],["player_hp",101],["coins",-1],["coins",21]]:
		var bad := valid_data(); bad[pair[0]] = pair[1]
		eq(codec.decode(bad).field, pair[0], "%s=%s" % pair)

func test_duplicate_ids_bench_and_cells() -> void:
	var codec := RunSaveCodec.new()
	var bad := valid_data(); bad.units.append({"instance_id":"u1","card_id":"drone","level":1})
	eq(codec.decode(bad).field, "units.1.instance_id", "duplicate unit")
	bad = valid_data(); bad.bench = ["u1", "u1"]
	eq(codec.decode(bad).field, "bench.1", "duplicate bench")
	bad = valid_data(); bad.units.append({"instance_id":"u2","card_id":"drone","level":1}); bad.placement.u2 = [0,1]
	eq(codec.decode(bad).field, "placement.u2", "duplicate cell")

func test_unit_levels_root_and_offer_types() -> void:
	var codec := RunSaveCodec.new()
	for level in [0, 4]:
		var bad := valid_data(); bad.units[0].level = level
		eq(codec.decode(bad).field, "units.0.level", "level")
	eq(codec.decode([]).field, "root", "root type")
	var accepted := valid_data(); accepted.shop_offers = [null, null, null, null, null]
	check(codec.decode(accepted).ok, "null offers")
	var rejected := valid_data(); rejected.shop_offers[0] = 42
	eq(codec.decode(rejected).field, "shop_offers.0", "offer type")
```

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_run_save_codec
```

Expected: every codec test passes.

- [ ] **Step 4: Run cumulative tests**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: all pass with no parser errors.

- [ ] **Step 5: Commit codec**

```powershell
git add scripts/persistence/run_save_codec.gd tests/test_run_save_codec.gd tests/test_runner.gd
git commit -m "feat: validate run save schema v1"
```

---

### Task 7: Recoverable Transactional SaveManager

**Files:**
- Create: `scripts/persistence/save_manager.gd`
- Create: `tests/test_save_manager.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: `RunSaveCodec`, configurable run path, timestamp callable, and optional rename callable for deterministic filesystem-failure tests.
- Produces: `configure(path: String, clock: Callable = Callable(), rename: Callable = Callable()) -> void`, `has_valid_run() -> bool`, `save_run(snapshot: RunState) -> Error`, `load_run() -> Dictionary`, `delete_run() -> Error`; signals `run_saved(path: String)`, `run_loaded(snapshot: RunState)`, `save_error(error_key: StringName, detail: Dictionary)`, `corrupt_save_backed_up(backup_path: String)`.

- [ ] **Step 1: Write failing filesystem tests**

Create `tests/test_save_manager.gd`:

```gdscript
extends TestBase
const SaveScript := preload("res://scripts/persistence/save_manager.gd")

func manager_at(root: String):
	var manager = SaveScript.new()
	manager.configure(root.path_join("run.json"), func(): return "20261012-120000")
	return manager

func test_save_and_load_round_trip() -> void:
	var root := make_temp_dir("save-roundtrip")
	var manager = manager_at(root)
	eq(manager.save_run(RunState.create_new(9, 100, 5)), OK, "save")
	var loaded := manager.load_run()
	check(loaded.ok, "load")
	eq(loaded.value.run_seed, 9, "seed")
	check(not FileAccess.file_exists(root.path_join("run.json.tmp")), "tmp removed")
	remove_tree(root)

func test_corrupt_save_moves_original_bytes() -> void:
	var root := make_temp_dir("save-corrupt")
	var path := root.path_join("run.json")
	var file := FileAccess.open(path, FileAccess.WRITE); file.store_string("{broken"); file.close()
	var manager = manager_at(root)
	var result := manager.load_run()
	check(not result.ok, "rejected")
	var backup := root.path_join("run.corrupt-20261012-120000.json")
	eq(FileAccess.get_file_as_string(backup), "{broken", "bytes retained")
	check(not FileAccess.file_exists(path), "main moved")
	remove_tree(root)
```

Register and run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_save_manager
```

Expected: load failure for `res://scripts/persistence/save_manager.gd`.

- [ ] **Step 2: Implement validated tmp/previous rotation**

Create `scripts/persistence/save_manager.gd`:

```gdscript
extends Node

signal run_saved(path: String)
signal run_loaded(snapshot: RunState)
signal save_error(error_key: StringName, detail: Dictionary)
signal corrupt_save_backed_up(backup_path: String)

var run_path := "user://run.json"
var timestamp_provider: Callable
var rename_provider: Callable
var codec := RunSaveCodec.new()

func configure(path: String, clock: Callable = Callable(), rename: Callable = Callable()) -> void:
	run_path = path
	timestamp_provider = clock
	rename_provider = rename

func has_valid_run() -> bool:
	if not FileAccess.file_exists(run_path): return false
	var decoded := codec.decode(JSON.parse_string(FileAccess.get_file_as_string(run_path)))
	return decoded.ok and decoded.value.checkpoint_phase not in [&"win", &"game_over"]

func save_run(snapshot: RunState) -> Error:
	var encoded := codec.encode(snapshot)
	var checked := codec.validate_current(encoded)
	if not checked.ok: return _fail(ERR_INVALID_DATA, checked)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(run_path.get_base_dir()))
	var temporary := run_path + ".tmp"
	var previous := run_path + ".previous"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null: return _fail(FileAccess.get_open_error(), {"field":"tmp_open"})
	file.store_string(JSON.stringify(encoded))
	file.close()
	var reread := codec.decode(JSON.parse_string(FileAccess.get_file_as_string(temporary)))
	if not reread.ok:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		return _fail(ERR_INVALID_DATA, reread)
	_remove_if_exists(previous)
	if FileAccess.file_exists(run_path):
		var rotate := _rename(run_path, previous)
		if rotate != OK: return _fail(rotate, {"field":"rotate_previous"})
	var promote := _rename(temporary, run_path)
	if promote != OK:
		if FileAccess.file_exists(previous): _rename(previous, run_path)
		return _fail(promote, {"field":"promote_tmp"})
	var final_check := codec.decode(JSON.parse_string(FileAccess.get_file_as_string(run_path)))
	if not final_check.ok:
		_remove_if_exists(run_path)
		if FileAccess.file_exists(previous): _rename(previous, run_path)
		return _fail(ERR_INVALID_DATA, final_check)
	_remove_if_exists(previous)
	run_saved.emit(run_path)
	return OK

func load_run() -> Dictionary:
	if not FileAccess.file_exists(run_path): return _result(false, null, &"error.save.invalid_field", "missing")
	var decoded := codec.decode(JSON.parse_string(FileAccess.get_file_as_string(run_path)))
	if not decoded.ok:
		var backup := _corrupt_path()
		var moved := _rename(run_path, backup)
		if moved == OK: corrupt_save_backed_up.emit(backup)
		save_error.emit(&"error.save.corrupt", {"backup_path": backup, "field": decoded.field})
		return {"ok":false,"value":null,"error_key":&"error.save.corrupt","field":decoded.field,"backup_path":backup}
	run_loaded.emit(decoded.value.copy())
	return {"ok":true,"value":decoded.value,"error_key":&"","field":"","backup_path":""}

func delete_run() -> Error:
	for path in [run_path, run_path + ".tmp", run_path + ".previous"]:
		_remove_if_exists(path)
	return OK

func _corrupt_path() -> String:
	var stamp := timestamp_provider.call() if timestamp_provider.is_valid() else Time.get_datetime_string_from_system().replace(":", "")
	var candidate := run_path.get_base_dir().path_join("run.corrupt-%s.json" % stamp)
	var suffix := 1
	while FileAccess.file_exists(candidate):
		candidate = run_path.get_base_dir().path_join("run.corrupt-%s-%d.json" % [stamp, suffix])
		suffix += 1
	return candidate

func _rename(from: String, to: String) -> Error:
	if rename_provider.is_valid(): return rename_provider.call(from, to)
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))

func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _fail(code: Error, detail: Dictionary) -> Error:
	save_error.emit(&"error.save.write_failed", detail)
	return code

func _result(ok: bool, value: Variant, key: StringName, field: String) -> Dictionary:
	return {"ok":ok,"value":value,"error_key":key,"field":field,"backup_path":""}
```

- [ ] **Step 3: Add replacement and terminal tests**

Append to `tests/test_save_manager.gd`:

```gdscript
func test_second_save_replaces_first_and_cleans_previous() -> void:
	var root := make_temp_dir("save-replace")
	var manager = manager_at(root)
	manager.save_run(RunState.create_new(1, 100, 5))
	manager.save_run(RunState.create_new(2, 100, 5))
	eq(manager.load_run().value.run_seed, 2, "latest save")
	check(not FileAccess.file_exists(root.path_join("run.json.previous")), "previous cleaned")
	remove_tree(root)

func test_invalid_snapshot_does_not_replace_main() -> void:
	var root := make_temp_dir("save-invalid")
	var manager = manager_at(root)
	manager.save_run(RunState.create_new(1, 100, 5))
	var invalid := RunState.create_new(2, 100, 5); invalid.coins = 21
	eq(manager.save_run(invalid), ERR_INVALID_DATA, "invalid rejected")
	eq(manager.load_run().value.run_seed, 1, "old main retained")
	remove_tree(root)

func test_terminal_saves_load_but_cannot_continue() -> void:
	var root := make_temp_dir("save-terminal")
	var manager = manager_at(root)
	for phase in [&"win", &"game_over"]:
		var state := RunState.create_new(1, 100, 5); state.checkpoint_phase = phase
		manager.save_run(state)
		check(manager.load_run().ok, "%s loads" % phase)
		check(not manager.has_valid_run(), "%s cannot continue" % phase)
	remove_tree(root)

func test_missing_save_is_not_valid() -> void:
	var root := make_temp_dir("save-missing")
	var manager = manager_at(root)
	check(not manager.has_valid_run(), "missing invalid")
	check(not manager.load_run().ok, "missing load fails")
	remove_tree(root)
```

Append the deterministic promotion-failure test:

```gdscript
func test_promotion_failure_restores_previous_main() -> void:
	var root := make_temp_dir("save-promote-failure")
	var path := root.path_join("run.json")
	var manager = manager_at(root)
	manager.save_run(RunState.create_new(1, 100, 5))
	var real_rename := func(from: String, to: String) -> Error:
		if from.ends_with(".tmp"): return ERR_CANT_CREATE
		return DirAccess.rename_absolute(ProjectSettings.globalize_path(from), ProjectSettings.globalize_path(to))
	manager.configure(path, func(): return "fixed", real_rename)
	eq(manager.save_run(RunState.create_new(2, 100, 5)), ERR_CANT_CREATE, "promotion fails")
	eq(manager.load_run().value.run_seed, 1, "previous restored")
	remove_tree(root)

func test_corrupt_backup_never_overwrites_existing_backup() -> void:
	var root := make_temp_dir("save-corrupt-collision")
	var existing := root.path_join("run.corrupt-fixed.json")
	var backup := FileAccess.open(existing, FileAccess.WRITE); backup.store_string("old"); backup.close()
	var main := FileAccess.open(root.path_join("run.json"), FileAccess.WRITE); main.store_string("new-corrupt"); main.close()
	var manager = manager_at(root); manager.load_run()
	eq(FileAccess.get_file_as_string(existing), "old", "existing backup retained")
	eq(FileAccess.get_file_as_string(root.path_join("run.corrupt-fixed-1.json")), "new-corrupt", "new suffix")
	remove_tree(root)
```

- [ ] **Step 4: Run focused and cumulative tests**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_save_manager
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: focused and cumulative suites pass; temporary test trees are removed.

- [ ] **Step 5: Commit SaveManager**

```powershell
git add scripts/persistence/save_manager.gd tests/test_save_manager.gd tests/test_runner.gd
git commit -m "feat: add recoverable run save rotation"
```

---

### Task 8: AppCoordinator Autosave and Continue Flow

**Files:**
- Create: `scripts/app/app_coordinator.gd`
- Create: `tests/test_app_coordinator.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: injected objects exposing the exact `LocalizationManager`, `SettingsStore`, `SaveManager`, and `GameState` APIs.
- Produces: `configure(localization, settings, saves, game) -> void`, `initialize() -> void`, `can_continue() -> bool`, `start_new_game(seed: int) -> bool`, `continue_game() -> bool`, `delete_current_run() -> bool`, `change_locale(locale: StringName) -> bool`; signals `continue_availability_changed(available: bool)`, `operation_failed(error_key: StringName)`.

- [ ] **Step 1: Write failing coordinator integration tests**

Create `tests/test_app_coordinator.gd` using real service scripts and a temporary root:

```gdscript
extends TestBase
const CoordinatorScript := preload("res://scripts/app/app_coordinator.gd")
const GameScript := preload("res://scripts/state/game_state.gd")
const LocalizationScript := preload("res://scripts/localization/localization_manager.gd")
const SettingsScript := preload("res://scripts/persistence/settings_store.gd")
const SaveScript := preload("res://scripts/persistence/save_manager.gd")

func test_new_continue_and_preferences_are_independent() -> void:
	var root := make_temp_dir("coordinator")
	var localization = LocalizationScript.new(); localization.load_catalogs()
	var settings = SettingsScript.new(); settings.configure_path(root.path_join("settings.json"))
	var saves = SaveScript.new(); saves.configure(root.path_join("run.json"), func(): return "fixed")
	var game = GameScript.new()
	var coordinator = CoordinatorScript.new(); coordinator.configure(localization, settings, saves, game)
	coordinator.initialize()
	check(coordinator.change_locale(&"en"), "locale")
	check(coordinator.start_new_game(88), "new game")
	check(coordinator.can_continue(), "draft continues")
	game.abandon_run()
	check(coordinator.continue_game(), "restore")
	eq(game.current.run_seed, 88, "restored seed")
	check(coordinator.delete_current_run(), "delete run")
	eq(settings.load_settings().locale, "en", "settings survive")
	remove_tree(root)
```

Register and run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_app_coordinator
```

Expected: load failure for `res://scripts/app/app_coordinator.gd`.

- [ ] **Step 2: Implement coordinator dependency wiring**

Create `scripts/app/app_coordinator.gd`:

```gdscript
extends Node

signal continue_availability_changed(available: bool)
signal operation_failed(error_key: StringName)

var localization_manager
var settings_store
var save_manager
var game_state
var initialized := false

func configure(localization, settings, saves, game) -> void:
	localization_manager = localization
	settings_store = settings
	save_manager = saves
	game_state = game

func _ready() -> void:
	if localization_manager == null:
		configure(LocalizationManager, SettingsStore, SaveManager, GameState)
	initialize()

func initialize() -> void:
	if initialized: return
	initialized = true
	if localization_manager.catalogs.is_empty() and not localization_manager.load_catalogs():
		operation_failed.emit(&"error.localization.invalid_catalog")
	var settings: Dictionary = settings_store.load_settings()
	localization_manager.set_locale(StringName(settings.locale))
	game_state.checkpoint_requested.connect(_on_checkpoint_requested)
	continue_availability_changed.emit(can_continue())

func can_continue() -> bool:
	return save_manager.has_valid_run()

func start_new_game(seed: int) -> bool:
	if save_manager.delete_run() != OK:
		operation_failed.emit(&"error.save.write_failed")
		return false
	game_state.start_new_run(seed)
	return FileAccess.file_exists(save_manager.run_path)

func continue_game() -> bool:
	var loaded: Dictionary = save_manager.load_run()
	if not loaded.ok:
		operation_failed.emit(loaded.error_key)
		return false
	if loaded.value.checkpoint_phase in [&"win", &"game_over"]:
		return false
	game_state.restore_run(loaded.value)
	return true

func delete_current_run() -> bool:
	if save_manager.delete_run() != OK: return false
	game_state.abandon_run()
	continue_availability_changed.emit(false)
	return true

func change_locale(locale: StringName) -> bool:
	if not localization_manager.set_locale(locale): return false
	var settings: Dictionary = settings_store.load_settings()
	settings.locale = String(locale)
	return settings_store.save_settings(settings) == OK

func _on_checkpoint_requested(_reason: StringName, snapshot: RunState) -> void:
	if save_manager.save_run(snapshot) != OK:
		operation_failed.emit(&"error.save.write_failed")
	continue_availability_changed.emit(can_continue())
```

- [ ] **Step 3: Add checkpoint and terminal integration tests**

Append to `tests/test_app_coordinator.gd`:

```gdscript
func test_checkpoints_save_and_battle_resume_uses_placement() -> void:
	var root := make_temp_dir("coordinator-checkpoints")
	var localization = LocalizationScript.new(); localization.load_catalogs()
	var settings = SettingsScript.new(); settings.configure_path(root.path_join("settings.json"))
	var saves = SaveScript.new(); saves.configure(root.path_join("run.json"), func(): return "fixed")
	var game = GameScript.new()
	var coordinator = CoordinatorScript.new(); coordinator.configure(localization, settings, saves, game); coordinator.initialize()
	var count := [0]; saves.run_saved.connect(func(_path): count[0] += 1)
	coordinator.start_new_game(5)
	game.commit_draft_checkpoint([], [], [null,null,null,null,null], 5)
	game.enter_placement(); game.confirm_placement({"u1":Vector2i(0,0)})
	eq(count[0], 3, "draft, transaction, placement")
	var encoded := JSON.parse_string(FileAccess.get_file_as_string(root.path_join("run.json")))
	eq(encoded.placement.u1, [0,0], "pre-battle placement")
	check(not encoded.has("battle_hp"), "no runtime battle data")
	remove_tree(root)

func test_terminal_and_corrupt_saves_are_not_continueable() -> void:
	var root := make_temp_dir("coordinator-terminal")
	var localization = LocalizationScript.new(); localization.load_catalogs()
	var settings = SettingsScript.new(); settings.configure_path(root.path_join("settings.json"))
	var saves = SaveScript.new(); saves.configure(root.path_join("run.json"), func(): return "fixed")
	var game = GameScript.new()
	var coordinator = CoordinatorScript.new(); coordinator.configure(localization, settings, saves, game); coordinator.initialize()
	var terminal := RunState.create_new(1,100,5); terminal.checkpoint_phase = &"win"; saves.save_run(terminal)
	check(not coordinator.can_continue(), "terminal hidden")
	check(not coordinator.continue_game(), "terminal rejected")
	var file := FileAccess.open(root.path_join("run.json"), FileAccess.WRITE); file.store_string("{broken"); file.close()
	var errors := []; coordinator.operation_failed.connect(func(key): errors.append(key))
	check(not coordinator.continue_game(), "corrupt rejected")
	eq(errors[-1], &"error.save.corrupt", "localized error key")
	remove_tree(root)
```

- [ ] **Step 4: Run focused and cumulative tests**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_app_coordinator
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: focused and cumulative suites pass and every temporary directory is cleaned.

- [ ] **Step 5: Commit AppCoordinator**

```powershell
git add scripts/app/app_coordinator.gd tests/test_app_coordinator.gd tests/test_runner.gd
git commit -m "feat: coordinate checkpoints and continue flow"
```

---

### Task 9: Autoload Wiring and End-to-End Verification

**Files:**
- Modify: `project.godot:17-20`
- Modify: `tests/test_smoke.gd`

**Interfaces:**
- Consumes: all services from Tasks 4-8.
- Produces: globals `LocalizationManager`, `SettingsStore`, `SaveManager`, `GameState`, `AppCoordinator`, while preserving existing `BattleEngine`.

- [ ] **Step 1: Add a failing autoload smoke test**

Append to `tests/test_smoke.gd`:

```gdscript
func test_foundation_autoloads_are_registered() -> void:
	for singleton_name in ["LocalizationManager", "SettingsStore", "SaveManager", "GameState", "AppCoordinator", "BattleEngine"]:
		check(runner.root.get_node_or_null(singleton_name) != null, "%s autoload" % singleton_name)
```

Run before editing `project.godot`:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_smoke --test=test_foundation_autoloads_are_registered
```

Expected: `FAIL test_smoke::test_foundation_autoloads_are_registered` because only `BattleEngine` is registered.

- [ ] **Step 2: Register autoloads in dependency order**

Replace the `[autoload]` block in `project.godot` with:

```ini
[autoload]

LocalizationManager="*res://scripts/localization/localization_manager.gd"
SettingsStore="*res://scripts/persistence/settings_store.gd"
SaveManager="*res://scripts/persistence/save_manager.gd"
GameState="*res://scripts/state/game_state.gd"
AppCoordinator="*res://scripts/app/app_coordinator.gd"
BattleEngine="*res://scripts/battle_engine.gd"
```

- [ ] **Step 3: Run the complete automated suite**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: every test reports `PASS`, summary is `N/N passed`, exit code `0`.

- [ ] **Step 4: Verify parser and main-scene boot by inspecting logs**

Run:

```powershell
$output = & "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --editor --quit 2>&1; $code = $LASTEXITCODE; $output; if ($code -ne 0 -or ($output -match 'SCRIPT ERROR|Parse Error|ERROR:')) { exit 1 }
```

Expected: exit code `0`; no `SCRIPT ERROR`, `Parse Error`, or `ERROR:`.

Run:

```powershell
$output = & "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --quit-after 3 2>&1; $code = $LASTEXITCODE; $output; if ($code -ne 0 -or ($output -match 'SCRIPT ERROR|Parse Error|ERROR:')) { exit 1 }
```

Expected: the main scene initializes and exits without errors or launching the legacy auto-battle demo.

- [ ] **Step 5: Review scope and commit integration**

Run:

```powershell
git diff --check
git status --short
git diff -- main.gd project.godot scripts/state scripts/localization scripts/persistence scripts/app data/localization tests
```

Expected: no whitespace errors; only plan-scoped implementation files appear in the reviewed diff. Do not stage unrelated existing files.

```powershell
git add main.gd project.godot scripts/state scripts/localization scripts/persistence scripts/app data/localization tests
git commit -m "feat: wire foundation persistence services"
```

---

## Final Acceptance Checklist

- [ ] `main.gd` and all project scripts parse under Godot 4.7.2 with no error text.
- [ ] The test runner can execute all tests, one suite, or one method and fails the process when a test fails.
- [ ] `RunState` deep-copies nested values and emits only schema-v1 JSON-safe data.
- [ ] `GameState` enforces legal phase changes, rewards, wave 10 Win, HP-zero Game Over, and exact checkpoint emission.
- [ ] Indonesian and English catalogs load, have identical keys, preserve official building names, and expose visible missing-key output.
- [ ] Locale and three volume settings round-trip independently from run data.
- [ ] The codec rejects malformed fields, broken references, duplicate IDs/cells, and every schema version except `1`.
- [ ] `SaveManager` validates temporary data before rotation, restores `.previous` after promotion failure, and backs up corrupt bytes without overwriting them.
- [ ] A battle checkpoint restores pre-battle placement without mid-turn state.
- [ ] Terminal saves load for result display but are not Continue-able.
- [ ] `AppCoordinator` persists all four required checkpoint categories and does not erase settings when replacing/deleting a run.
- [ ] All tests pass headlessly and both parser/boot log checks pass.

## Deferred Dependencies

- Card IDs are checked as nonempty strings here; the card-data plan must add registry membership validation without changing the codec API.
- Stable unit IDs are persisted here; the shop/roster plan must generate deterministic run-local IDs and retain them through merges.
- `ShopManager` owns purchase, reroll, roster-capacity, and merge validation; it commits only successful outcomes through `commit_draft_checkpoint()`.
- `BoardManager` owns placement edits and auto-place; this foundation validates only the final one-to-four-unit snapshot.
- `BattleEngine` owns tactical actions and outcomes; it must not add runtime fields to `RunState`.
- Full UI copy will expand both locale catalogs in lockstep; the parity test remains the gate.

## Self-Review

- **Spec coverage:** This standalone plan covers the test harness and model foundation from implementation order steps 1-2, save/localization requirements in section 7, foundation error behavior in section 8, and the relevant automated criteria in section 9. Battle, shop, placement editing, rendering, audio, and Windows export remain separate testable plans.
- **Ambiguities resolved:** HP `100`, coins `5`, schema-v1 baseline with unknown-version rejection, recoverable Windows rotation, and terminal saves excluded from Continue are all explicit global constraints and tested behavior.
- **Type consistency:** `RunState`, result dictionaries, checkpoint reasons, phases, outcome names, and every cross-plan method use one spelling and type throughout.
- **Placeholder scan:** Every task identifies exact files, interfaces, red/green commands, implementation content, expected results, and a commit boundary.
