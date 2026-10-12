# Headless Gameplay Systems Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build deterministic, headless Tiny Legion gameplay covering external card/wave data, stable unit identity, placement, shop and merging, tactical combat, rewards, and one complete gameplay integration path.

**Architecture:** Gameplay is implemented as directly instantiated `RefCounted` services with no scene, UI, autoload, animation, or rendering dependency. Immutable definitions come from validated JSON; mutable units have stable IDs; commands return structured dictionaries; every random choice uses an injected `RandomNumberGenerator`; battle advances one activation boundary at a time and emits plain event dictionaries for a future view layer.

**Tech Stack:** Godot 4.7.2, typed GDScript, JSON data files, existing dependency-free headless test runner.

## Global Constraints

- Target engine is Godot 4.7.2 on Windows desktop.
- Run every command from `C:\Users\User\Downloads\tiny-legion`.
- Godot executable is `C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe`.
- Indent GDScript with tabs.
- Complete `docs/superpowers/plans/2026-10-12-foundation-persistence.md` first. Its test harness provides `eq(actual, expected, message)` and `ok(condition, message)` and executes every suite listed in `tests/test_runner.gd`. Do not execute the superseded 2026-10-07 plan.
- Production gameplay scripts must not depend on `Node3D`, `Control`, scenes, animation, autoload singletons, or `main.gd`.
- All random behavior receives a `RandomNumberGenerator`; gameplay code must not call global `randi()` or `randomize()`.
- Stable unit IDs use `player-%06d` for purchased units and `wave-%02d-enemy-%02d` for generated enemies.
- Board coordinates use the complete 8x4 battlefield. Player placement is columns 0-3, enemy placement is columns 4-7, and rows are 0-3.
- At most four player units may be deployed. Roster capacity is supplied by the caller and is independent of the deployment cap.
- Starting run state is HP 100, coins 5, and wave 1. Coins cap at 20.
- Victory grants 8 coins. Enemy victory or draw removes 10 HP and grants 4 coins.
- Winning wave 10 ends the run. Losing or drawing wave 10 retries wave 10 if HP remains.
- Level 2 HP and attack are `round(base * 1.5)`; level 3 HP and attack are `round(base * 2.0)`. Initiative and attack range do not scale.
- Initiative order is descending initiative, then ascending stable unit ID.
- Movement is orthogonal and collision-blocked. Speed moves 3 cells, technique 2, and power 1.
- Type advantage is `power > speed > technique > power` and multiplies attack damage by 1.5.
- Taunt restricts attacks only when a living taunt enemy is currently in attack range.
- Splash deals 50% of the attacker's unmodified attack, rounded with `roundi`, to other enemies within Manhattan distance 1 of the primary target.
- Freeze skips exactly one activation.
- Poison adds 2 stacks; activation upkeep deals 2 and then 1 on consecutive activations, reducing the stack by 1 after each tick.
- Battle permits 50 complete rounds. If both sides remain after round 50, the outcome is draw; a lethal action on the final activation of round 50 takes precedence.
- Failed commands are atomic: state, offers, coins, roster, placement, action flags, and serial counters remain unchanged.
- Each production behavior follows RED, verify RED, GREEN, verify GREEN. Do not write production code before its named test has failed for the expected missing behavior.

---

## File Map

### Production and Data

- Create `data/cards.json`: authoritative definitions for the eight robot cards.
- Create `data/waves.json`: authoritative definitions for all ten waves.
- Modify `scripts/card_data.gd`: validate and expose card definitions without randomness.
- Modify `scripts/unit.gd`: stable runtime identity, scaled stats, statuses, and battle copies.
- Create `scripts/board_manager.gd`: max-four placement, bench derivation, auto-place, and isolated battle snapshots.
- Create `scripts/shop_manager.gd`: five slot offers, atomic purchases/rerolls, stable IDs, and deterministic exact-level merges.
- Modify `scripts/wave_manager.gd`: validate wave data and generate deterministic enemy units with injected RNG.
- Modify `scripts/battle_engine.gd`: tactical activation state machine, movement, attack, abilities, AI, death, victory, and draw.
- Create `scripts/reward_resolver.gd`: pure reward and wave-transition calculation.

### Tests

- Create `tests/test_card_data.gd`.
- Create `tests/test_unit.gd`.
- Create `tests/test_board_manager.gd`.
- Create `tests/test_shop_manager.gd`.
- Create `tests/test_wave_manager.gd`.
- Create `tests/test_battle_engine.gd`.
- Create `tests/test_reward_resolver.gd`.
- Create `tests/test_gameplay_integration.gd`.
- Modify `tests/test_runner.gd` after each task to register the new suite.

### Shared Command Result

Commands that can be rejected produce this shape:

```gdscript
{
	"ok": bool,
	"reason": StringName,
	"events": Array[Dictionary],
}
```

Successful commands use `reason == &""`. Rejected commands use a stable machine-readable reason and an empty event list. UI text and localization are outside this plan.

---

### Task 1: Validated Card Data

**Files:**
- Create: `data/cards.json`
- Modify: `scripts/card_data.gd`
- Create: `tests/test_card_data.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: Godot `FileAccess` and `JSON` only.
- Produces: `CardData.load_catalog(path: String = "res://data/cards.json") -> Dictionary`, `CardData.validate_catalog(raw: Variant, source_path: String) -> PackedStringArray`, `CardData.get_card(catalog: Dictionary, card_id: StringName) -> Dictionary`, and `CardData.cards_for_tiers(catalog: Dictionary, tiers: Array[int]) -> Array[Dictionary]`.
- `load_catalog` returns `{ "ok": bool, "cards": Dictionary, "errors": PackedStringArray }`, keyed by `StringName` card ID.

- [ ] **Step 1: Write failing catalog tests**

Create `tests/test_card_data.gd`:

```gdscript
extends "res://tests/test_base.gd"


func test_catalog_loads_eight_cards() -> void:
	var result := CardData.load_catalog()
	ok(result.ok, "catalog valid")
	eq(result.cards.size(), 8, "eight cards")
	eq(result.cards[&"drone"].ability, "freeze", "drone ability")


func test_catalog_rejects_duplicate_ids_with_source_field() -> void:
	var raw := {"cards": [_card("bot"), _card("bot")]}
	var errors := CardData.validate_catalog(raw, "memory://cards.json")
	ok(errors.size() == 1, "one duplicate error")
	ok(errors[0].contains("memory://cards.json"), "source included")
	ok(errors[0].contains("cards[1].id"), "field included")


func test_returned_card_cannot_mutate_catalog() -> void:
	var loaded := CardData.load_catalog()
	var card := CardData.get_card(loaded.cards, &"bot")
	card.max_hp = 999
	eq(CardData.get_card(loaded.cards, &"bot").max_hp, 8, "deep copy")


func test_tier_query_is_sorted_by_id() -> void:
	var cards := CardData.load_catalog().cards
	var result := CardData.cards_for_tiers(cards, [1])
	eq(result.map(func(card): return card.id), [&"bot", &"drone", &"sniper"], "stable order")


func _card(id: String) -> Dictionary:
	return {
		"id": id,
		"name_key": "unit.%s.name" % id,
		"tier": 1,
		"cost": 1,
		"max_hp": 3,
		"attack": 1,
		"initiative": 1,
		"attack_range": 1,
		"type": "speed",
		"ability": "",
	}
```

Append `"res://tests/test_card_data.gd"` to `SUITES` in `tests/test_runner.gd`.

- [ ] **Step 2: Run the card tests and verify RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: FAIL because `CardData.load_catalog` and `validate_catalog` do not exist.

- [ ] **Step 3: Add the complete card data file**

Create `data/cards.json`:

```json
{
  "cards": [
    {"id":"drone","name_key":"unit.drone.name","tier":1,"cost":1,"max_hp":3,"attack":1,"initiative":7,"attack_range":1,"type":"speed","ability":"freeze"},
    {"id":"bot","name_key":"unit.bot.name","tier":1,"cost":2,"max_hp":8,"attack":2,"initiative":3,"attack_range":1,"type":"power","ability":""},
    {"id":"sniper","name_key":"unit.sniper.name","tier":1,"cost":2,"max_hp":4,"attack":3,"initiative":5,"attack_range":3,"type":"technique","ability":"poison"},
    {"id":"blade","name_key":"unit.blade.name","tier":2,"cost":3,"max_hp":6,"attack":5,"initiative":6,"attack_range":1,"type":"speed","ability":""},
    {"id":"guard","name_key":"unit.guard.name","tier":2,"cost":4,"max_hp":14,"attack":3,"initiative":2,"attack_range":1,"type":"power","ability":"taunt"},
    {"id":"artillery","name_key":"unit.artillery.name","tier":2,"cost":4,"max_hp":5,"attack":4,"initiative":4,"attack_range":3,"type":"technique","ability":"splash"},
    {"id":"titan","name_key":"unit.titan.name","tier":3,"cost":6,"max_hp":25,"attack":4,"initiative":1,"attack_range":1,"type":"power","ability":"taunt"},
    {"id":"bomber","name_key":"unit.bomber.name","tier":3,"cost":6,"max_hp":10,"attack":6,"initiative":3,"attack_range":3,"type":"technique","ability":"splash"}
  ]
}
```

- [ ] **Step 4: Replace the card catalog implementation**

Replace `scripts/card_data.gd` with:

```gdscript
class_name CardData
extends RefCounted

const REQUIRED := [&"id", &"name_key", &"tier", &"cost", &"max_hp", &"attack", &"initiative", &"attack_range", &"type", &"ability"]
const TYPES := [&"power", &"speed", &"technique"]
const ABILITIES := [&"", &"taunt", &"splash", &"freeze", &"poison"]


static func load_catalog(path := "res://data/cards.json") -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "cards": {}, "errors": PackedStringArray(["%s: cannot open" % path])}
	var json := JSON.new()
	var parse_error := json.parse(file.get_as_text())
	if parse_error != OK:
		return {"ok": false, "cards": {}, "errors": PackedStringArray(["%s: %s" % [path, json.get_error_message()]])}
	var errors := validate_catalog(json.data, path)
	if not errors.is_empty():
		return {"ok": false, "cards": {}, "errors": errors}
	var cards := {}
	for source in json.data.cards:
		var card: Dictionary = source.duplicate(true)
		card.id = StringName(card.id)
		card.type = StringName(card.type)
		card.ability = StringName(card.ability)
		cards[card.id] = card
	return {"ok": true, "cards": cards, "errors": PackedStringArray()}


static func validate_catalog(raw: Variant, source_path: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if not raw is Dictionary or not raw.has("cards") or not raw.cards is Array:
		return PackedStringArray(["%s: cards must be an array" % source_path])
	var seen := {}
	for i in range(raw.cards.size()):
		var card = raw.cards[i]
		var prefix := "%s: cards[%d]" % [source_path, i]
		if not card is Dictionary:
			errors.append("%s must be an object" % prefix)
			continue
		for field in REQUIRED:
			if not card.has(field):
				errors.append("%s.%s is required" % [prefix, field])
		if errors.size() > 0 and REQUIRED.any(func(field): return not card.has(field)):
			continue
		var id := String(card.id)
		if id.is_empty() or seen.has(id):
			errors.append("%s.id must be unique and non-empty" % prefix)
		seen[id] = true
		for field in [&"tier", &"cost", &"max_hp", &"attack", &"initiative", &"attack_range"]:
			if not card[field] is int or int(card[field]) < (0 if field == &"initiative" else 1):
				errors.append("%s.%s has an invalid integer value" % [prefix, field])
		if int(card.get("tier", 0)) not in [1, 2, 3]:
			errors.append("%s.tier must be 1, 2, or 3" % prefix)
		if StringName(card.get("type", "")) not in TYPES:
			errors.append("%s.type is invalid" % prefix)
		if StringName(card.get("ability", "")) not in ABILITIES:
			errors.append("%s.ability is invalid" % prefix)
	return errors


static func get_card(catalog: Dictionary, card_id: StringName) -> Dictionary:
	return catalog.get(card_id, {}).duplicate(true)


static func cards_for_tiers(catalog: Dictionary, tiers: Array[int]) -> Array[Dictionary]:
	var ids := catalog.keys()
	ids.sort()
	var result: Array[Dictionary] = []
	for id in ids:
		if int(catalog[id].tier) in tiers:
			result.append(catalog[id].duplicate(true))
	return result
```

- [ ] **Step 5: Verify GREEN and the full suite**

Run the command from Step 2.

Expected: all registered tests pass, exit code 0, and the final line ends with `passed`.

- [ ] **Step 6: Commit the card data slice**

```powershell
git add data/cards.json scripts/card_data.gd tests/test_card_data.gd tests/test_runner.gd
git commit -m "feat: add validated card catalog"
```

---

### Task 2: Stable Unit Runtime Model

**Files:**
- Modify: `scripts/unit.gd`
- Create: `tests/test_unit.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: one validated card dictionary from `CardData`.
- Produces: `Unit.new(instance_id: String, card: Dictionary, owner: StringName, level: int = 1)`, `reset_activation() -> void`, `reset_for_battle(spawn: Vector2i) -> void`, `battle_copy(spawn: Vector2i) -> Unit`, `take_damage(amount: int) -> int`, and `is_enemy_of(other: Unit) -> bool`.
- Runtime fields are `instance_id`, `card_id`, `owner`, `level`, `hp`, `max_hp`, `attack`, `initiative`, `attack_range`, `unit_type`, `ability`, `position`, `alive`, `stunned_turns`, `poison_stacks`, `has_moved`, and `has_attacked`.

- [ ] **Step 1: Write failing identity and scaling tests**

Create `tests/test_unit.gd`:

```gdscript
extends "res://tests/test_base.gd"

func test_unit_has_stable_identity_and_level_two_stats() -> void:
	var cards: Dictionary = CardData.load_catalog().cards
	var unit := Unit.new("player-000007", cards[&"bot"], &"player", 2)
	eq(unit.instance_id, "player-000007", "stable id")
	eq(unit.card_id, &"bot", "card id")
	eq(unit.max_hp, 12, "8 x 1.5")
	eq(unit.attack, 3, "2 x 1.5")


func test_battle_copy_is_runtime_independent() -> void:
	var cards: Dictionary = CardData.load_catalog().cards
	var roster_unit := Unit.new("player-000001", cards[&"guard"], &"player", 1)
	var battle_unit := roster_unit.battle_copy(Vector2i(0, 1))
	battle_unit.take_damage(5)
	eq(roster_unit.hp, 14, "roster hp unchanged")
	eq(battle_unit.hp, 9, "battle hp changed")
	eq(battle_unit.instance_id, roster_unit.instance_id, "identity preserved")


func test_poison_and_freeze_reset_for_new_battle() -> void:
	var cards: Dictionary = CardData.load_catalog().cards
	var unit := Unit.new("player-000001", cards[&"drone"], &"player", 1)
	unit.poison_stacks = 2
	unit.stunned_turns = 1
	unit.take_damage(99)
	unit.reset_for_battle(Vector2i(1, 2))
	eq(unit.hp, unit.max_hp, "full hp")
	eq(unit.poison_stacks, 0, "poison reset")
	eq(unit.stunned_turns, 0, "freeze reset")
	ok(unit.alive, "alive")
```

Append `"res://tests/test_unit.gd"` to `SUITES`.

- [ ] **Step 2: Run tests and verify RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: FAIL because the existing constructor has no stable ID and `battle_copy` does not exist.

- [ ] **Step 3: Replace the runtime unit implementation**

Replace `scripts/unit.gd` with:

```gdscript
class_name Unit
extends RefCounted

var instance_id: String
var card_id: StringName
var owner: StringName
var level: int
var hp: int
var max_hp: int
var attack: int
var initiative: int
var attack_range: int
var unit_type: StringName
var ability: StringName
var position := Vector2i(-1, -1)
var alive := true
var stunned_turns := 0
var poison_stacks := 0
var has_moved := false
var has_attacked := false
var _card: Dictionary


func _init(p_instance_id: String, card: Dictionary, p_owner: StringName, p_level := 1) -> void:
	assert(not p_instance_id.is_empty())
	assert(p_owner in [&"player", &"enemy"])
	assert(p_level in [1, 2, 3])
	instance_id = p_instance_id
	_card = card.duplicate(true)
	card_id = StringName(card.id)
	owner = p_owner
	level = p_level
	var multiplier := 1.0 if level == 1 else (1.5 if level == 2 else 2.0)
	max_hp = roundi(int(card.max_hp) * multiplier)
	hp = max_hp
	attack = roundi(int(card.attack) * multiplier)
	initiative = int(card.initiative)
	attack_range = int(card.attack_range)
	unit_type = StringName(card.type)
	ability = StringName(card.ability)


func reset_activation() -> void:
	has_moved = false
	has_attacked = false


func reset_for_battle(spawn: Vector2i) -> void:
	hp = max_hp
	alive = true
	stunned_turns = 0
	poison_stacks = 0
	position = spawn
	reset_activation()


func battle_copy(spawn: Vector2i) -> Unit:
	var copy := Unit.new(instance_id, _card, owner, level)
	copy.reset_for_battle(spawn)
	return copy


func take_damage(amount: int) -> int:
	assert(amount >= 0)
	var before := hp
	hp = maxi(0, hp - amount)
	alive = hp > 0
	return before - hp


func is_enemy_of(other: Unit) -> bool:
	return owner != other.owner
```

- [ ] **Step 4: Verify GREEN**

Run the command from Step 2.

Expected: all suites pass and exit code is 0.

- [ ] **Step 5: Commit the unit model**

```powershell
git add scripts/unit.gd tests/test_unit.gd tests/test_runner.gd
git commit -m "feat: add stable unit runtime identity"
```

---

### Task 3: Placement, Bench, and Battle Snapshots

**Files:**
- Create: `scripts/board_manager.gd`
- Create: `tests/test_board_manager.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: player roster `Array[Unit]` with unique IDs.
- Produces: `set_roster(units: Array[Unit]) -> Dictionary`, `place_unit(instance_id: String, position: Vector2i) -> Dictionary`, `move_unit(instance_id: String, position: Vector2i) -> Dictionary`, `remove_unit(instance_id: String) -> Dictionary`, `auto_place() -> Dictionary`, `reconcile_roster(units: Array[Unit]) -> Dictionary`, `placements() -> Dictionary`, `deployed_ids() -> PackedStringArray`, `bench_ids() -> PackedStringArray`, `can_start_battle() -> bool`, and `create_player_battle_snapshot() -> Array[Unit]`.

- [ ] **Step 1: Write failing placement tests**

Create `tests/test_board_manager.gd`:

```gdscript
extends "res://tests/test_base.gd"

const BoardManagerScript := preload("res://scripts/board_manager.gd")


func test_rejects_fifth_deployed_unit_without_mutation() -> void:
	var board = BoardManagerScript.new()
	var roster := _roster(5)
	board.set_roster(roster)
	for i in range(4):
		ok(board.place_unit(roster[i].instance_id, Vector2i(i, 0)).ok, "place %d" % i)
	var before := board.placements()
	var result := board.place_unit(roster[4].instance_id, Vector2i(0, 1))
	ok(not result.ok, "fifth rejected")
	eq(result.reason, &"placement_full", "specific reason")
	eq(board.placements(), before, "atomic rejection")


func test_snapshot_does_not_mutate_roster() -> void:
	var board = BoardManagerScript.new()
	var roster := _roster(1)
	board.set_roster(roster)
	board.place_unit(roster[0].instance_id, Vector2i(0, 0))
	var snapshot := board.create_player_battle_snapshot()
	snapshot[0].take_damage(3)
	eq(roster[0].hp, roster[0].max_hp, "roster isolated")


func test_auto_place_uses_id_then_row_major_cells() -> void:
	var board = BoardManagerScript.new()
	var roster := _roster(5)
	board.set_roster(roster)
	board.auto_place()
	eq(board.deployed_ids(), PackedStringArray(["player-000001", "player-000002", "player-000003", "player-000004"]), "stable ids")
	eq(board.placements()["player-000004"], Vector2i(3, 0), "row-major placement")


func _roster(count: int) -> Array[Unit]:
	var cards: Dictionary = CardData.load_catalog().cards
	var result: Array[Unit] = []
	for i in range(count):
		result.append(Unit.new("player-%06d" % (i + 1), cards[&"bot"], &"player", 1))
	return result
```

Append the suite to `tests/test_runner.gd`.

- [ ] **Step 2: Verify RED**

Run the full test command.

Expected: FAIL because `scripts/board_manager.gd` is missing.

- [ ] **Step 3: Implement BoardManager**

Create `scripts/board_manager.gd`:

```gdscript
extends RefCounted

const MAX_DEPLOYED := 4
var _roster := {}
var _placements := {}


func set_roster(units: Array[Unit]) -> Dictionary:
	var next := {}
	for unit in units:
		if unit.owner != &"player" or unit.instance_id.is_empty() or next.has(unit.instance_id):
			return _fail(&"invalid_roster")
		next[unit.instance_id] = unit
	_roster = next
	_reconcile()
	return _ok()


func place_unit(instance_id: String, position: Vector2i) -> Dictionary:
	if not _roster.has(instance_id):
		return _fail(&"unknown_unit")
	if not _inside(position):
		return _fail(&"outside_player_zone")
	if _placements.has(instance_id):
		return _fail(&"already_deployed")
	if _placements.size() >= MAX_DEPLOYED:
		return _fail(&"placement_full")
	if position in _placements.values():
		return _fail(&"cell_occupied")
	_placements[instance_id] = position
	return _ok([{"type": &"unit_placed", "unit_id": instance_id, "position": position}])


func move_unit(instance_id: String, position: Vector2i) -> Dictionary:
	if not _placements.has(instance_id):
		return _fail(&"not_deployed")
	if not _inside(position):
		return _fail(&"outside_player_zone")
	if _placements[instance_id] == position:
		return _ok()
	if position in _placements.values():
		return _fail(&"cell_occupied")
	var from: Vector2i = _placements[instance_id]
	_placements[instance_id] = position
	return _ok([{"type": &"unit_repositioned", "unit_id": instance_id, "from": from, "to": position}])


func remove_unit(instance_id: String) -> Dictionary:
	if not _placements.has(instance_id):
		return _fail(&"not_deployed")
	var from: Vector2i = _placements[instance_id]
	_placements.erase(instance_id)
	return _ok([{"type": &"unit_benched", "unit_id": instance_id, "from": from}])


func auto_place() -> Dictionary:
	var ids := _roster.keys()
	ids.sort()
	var cells: Array[Vector2i] = []
	for y in range(4):
		for x in range(4):
			cells.append(Vector2i(x, y))
	for id in ids:
		if _placements.size() >= MAX_DEPLOYED:
			break
		if _placements.has(id):
			continue
		for cell in cells:
			if cell not in _placements.values():
				_placements[id] = cell
				break
	return _ok([{"type": &"auto_placed", "placements": placements()}])


func reconcile_roster(units: Array[Unit]) -> Dictionary:
	var result := set_roster(units)
	if result.ok:
		result.events = [{"type": &"placement_reconciled", "placements": placements()}]
	return result


func placements() -> Dictionary:
	return _placements.duplicate(true)


func deployed_ids() -> PackedStringArray:
	var ids := PackedStringArray(_placements.keys())
	ids.sort()
	return ids


func bench_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for id in _roster.keys():
		if not _placements.has(id):
			ids.append(id)
	ids.sort()
	return ids


func can_start_battle() -> bool:
	return not _placements.is_empty()


func create_player_battle_snapshot() -> Array[Unit]:
	var result: Array[Unit] = []
	for id in deployed_ids():
		result.append(_roster[id].battle_copy(_placements[id]))
	return result


func _reconcile() -> void:
	for id in _placements.keys():
		if not _roster.has(id):
			_placements.erase(id)


func _inside(position: Vector2i) -> bool:
	return position.x >= 0 and position.x < 4 and position.y >= 0 and position.y < 4


func _ok(events: Array[Dictionary] = []) -> Dictionary:
	return {"ok": true, "reason": &"", "events": events}


func _fail(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason, "events": []}
```

- [ ] **Step 4: Add edge-case tests**

Add tests for unknown ID, occupied cells, columns 4-7, negative coordinates, remove-to-bench, preserving existing legal placements during auto-place, `can_start_battle`, and merge reconciliation. Use the public methods above and assert the rejected operation leaves `placements()` equal to a snapshot taken before the command.

- [ ] **Step 5: Run RED for each edge case, then GREEN with no production expansion unless the named test requires it**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected after the final edge-case cycle: all tests pass with exit code 0.

- [ ] **Step 6: Commit placement**

```powershell
git add scripts/board_manager.gd tests/test_board_manager.gd tests/test_runner.gd
git commit -m "feat: add deterministic four-unit placement"
```

---

### Task 4: Transactional Shop and Exact-Level Merge

**Files:**
- Create: `scripts/shop_manager.gd`
- Create: `tests/test_shop_manager.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: validated card catalog and injected `RandomNumberGenerator`.
- Produces: `open_shop() -> Array`, `get_offers() -> Array`, `buy_offer(slot_index: int, coins: int, roster: Array[Unit], roster_capacity: int, next_serial: int) -> Dictionary`, and `reroll(coins: int) -> Dictionary`.
- Purchase result includes `coins`, `roster`, `offers`, `next_serial`, `merge_events`, plus standard `ok`, `reason`, and `events`.

- [ ] **Step 1: Write failing transactional tests**

Create `tests/test_shop_manager.gd` with fixtures using `rng.seed = 12345`, then add these tests:

```gdscript
extends "res://tests/test_base.gd"

const ShopScript := preload("res://scripts/shop_manager.gd")


func test_insufficient_coins_does_not_consume_offer() -> void:
	var shop = _shop(CardData.load_catalog().cards)
	shop.open_shop()
	var before := shop.get_offers()
	var result := shop.buy_offer(0, 0, [], 8, 1)
	ok(not result.ok, "rejected")
	eq(result.reason, &"insufficient_coins", "reason")
	eq(shop.get_offers(), before, "offers unchanged")
	eq(result.next_serial, 1, "serial unchanged")


func test_three_exact_level_units_merge_using_lowest_id() -> void:
	var cards: Dictionary = CardData.load_catalog().cards
	var shop = _shop({&"bot": cards[&"bot"]})
	shop.open_shop()
	var roster: Array[Unit] = [
		Unit.new("player-000003", cards[&"bot"], &"player", 1),
		Unit.new("player-000001", cards[&"bot"], &"player", 1),
	]
	var result := shop.buy_offer(0, 20, roster, 8, 4)
	ok(result.ok, "purchase succeeds")
	eq(result.roster.size(), 1, "three become one")
	eq(result.roster[0].instance_id, "player-000001", "lowest id survives")
	eq(result.roster[0].level, 2, "level two")
	eq(result.merge_events[0].removed_ids, PackedStringArray(["player-000003", "player-000004"]), "exact removals")


func test_mixed_levels_do_not_merge() -> void:
	var cards: Dictionary = CardData.load_catalog().cards
	var shop = _shop({&"bot": cards[&"bot"]})
	shop.open_shop()
	var roster: Array[Unit] = [
		Unit.new("player-000001", cards[&"bot"], &"player", 1),
		Unit.new("player-000002", cards[&"bot"], &"player", 2),
	]
	var result := shop.buy_offer(0, 20, roster, 8, 3)
	eq(result.roster.size(), 3, "all retained")
	eq(result.merge_events.size(), 0, "no merge")


func _shop(catalog: Dictionary):
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	return ShopScript.new(catalog, rng)
```

Append the suite to the runner.

- [ ] **Step 2: Run and verify RED**

Run the full suite.

Expected: FAIL because `scripts/shop_manager.gd` does not exist.

- [ ] **Step 3: Implement atomic offers and merge**

Create `scripts/shop_manager.gd`:

```gdscript
extends RefCounted

const SLOT_COUNT := 5
const REROLL_COST := 1
var _catalog: Dictionary
var _rng: RandomNumberGenerator
var _offers: Array = []


func _init(catalog: Dictionary, rng: RandomNumberGenerator) -> void:
	_catalog = catalog
	_rng = rng


func open_shop() -> Array:
	_offers = _roll()
	return get_offers()


func get_offers() -> Array:
	return _offers.duplicate(true)


func buy_offer(slot_index: int, coins: int, roster: Array[Unit], roster_capacity: int, next_serial: int) -> Dictionary:
	var base := {"coins": coins, "roster": roster.duplicate(), "offers": get_offers(), "next_serial": next_serial, "merge_events": [], "events": []}
	if slot_index < 0 or slot_index >= _offers.size():
		return _failure(base, &"invalid_slot")
	if _offers[slot_index] == null:
		return _failure(base, &"offer_empty")
	var card: Dictionary = _offers[slot_index]
	if coins < int(card.cost):
		return _failure(base, &"insufficient_coins")
	if roster.size() >= roster_capacity:
		return _failure(base, &"roster_full")
	var new_roster: Array[Unit] = roster.duplicate()
	var new_id := "player-%06d" % next_serial
	new_roster.append(Unit.new(new_id, card, &"player", 1))
	var merge_events := _merge_all(new_roster)
	var new_offers := get_offers()
	new_offers[slot_index] = null
	_offers = new_offers
	return {
		"ok": true,
		"reason": &"",
		"coins": coins - int(card.cost),
		"roster": new_roster,
		"offers": get_offers(),
		"next_serial": next_serial + 1,
		"merge_events": merge_events,
		"events": [{"type": &"offer_bought", "slot": slot_index, "unit_id": new_id}],
	}


func reroll(coins: int) -> Dictionary:
	if coins < REROLL_COST:
		return {"ok": false, "reason": &"insufficient_coins", "coins": coins, "offers": get_offers(), "events": []}
	_offers = _roll()
	return {"ok": true, "reason": &"", "coins": coins - REROLL_COST, "offers": get_offers(), "events": [{"type": &"shop_rerolled"}]}


func _roll() -> Array:
	var ids := _catalog.keys()
	ids.sort()
	var result := []
	for slot in range(SLOT_COUNT):
		result.append(_catalog[ids[_rng.randi_range(0, ids.size() - 1)]].duplicate(true))
	return result


func _merge_all(roster: Array[Unit]) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var changed := true
	while changed:
		changed = false
		var keys := []
		for unit in roster:
			var key := "%s:%d" % [unit.card_id, unit.level]
			if unit.level < 3 and key not in keys:
				keys.append(key)
		keys.sort()
		for key in keys:
			var parts := key.split(":")
			var group: Array[Unit] = roster.filter(func(unit): return String(unit.card_id) == parts[0] and unit.level == int(parts[1]))
			group.sort_custom(func(a: Unit, b: Unit): return a.instance_id < b.instance_id)
			if group.size() < 3:
				continue
			var survivor := group[0]
			var removed := PackedStringArray([group[1].instance_id, group[2].instance_id])
			roster.erase(group[1])
			roster.erase(group[2])
			var index := roster.find(survivor)
			roster[index] = Unit.new(survivor.instance_id, _catalog[survivor.card_id], &"player", survivor.level + 1)
			events.append({"survivor_id": survivor.instance_id, "removed_ids": removed, "new_level": survivor.level + 1})
			changed = true
			break
	roster.sort_custom(func(a: Unit, b: Unit): return a.instance_id < b.instance_id)
	return events


func _failure(base: Dictionary, reason: StringName) -> Dictionary:
	base.ok = false
	base.reason = reason
	return base
```

- [ ] **Step 4: Add and pass merge matrix tests**

Add separate tests for four copies leaving one level-2 and one level-1 unit, six copies producing two level-2 units, nine level-1 copies cascading to one level-3 unit, three level-2 copies becoming one level-3, level-3 units never merging, full-roster rejection preserving the offer, duplicate offer slots consuming only the selected slot, and same seed producing identical offers.

Run after each test is added. Expected RED is an assertion failure naming that matrix case; implement only the smallest correction in `_merge_all` or transaction validation, then expect the full suite to pass.

- [ ] **Step 5: Commit shop behavior**

```powershell
git add scripts/shop_manager.gd tests/test_shop_manager.gd tests/test_runner.gd
git commit -m "feat: add transactional shop and deterministic merge"
```

---

### Task 5: External Wave Data and Injected RNG

**Files:**
- Create: `data/waves.json`
- Modify: `scripts/wave_manager.gd`
- Create: `tests/test_wave_manager.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: validated card catalog and injected RNG.
- Produces: `WaveManager.load_waves(path: String = "res://data/waves.json") -> Dictionary`, `validate_waves(raw: Variant, source_path: String) -> PackedStringArray`, `generate_wave(wave_number: int, waves: Dictionary, catalog: Dictionary, rng: RandomNumberGenerator) -> Dictionary`, and `wave_info(wave_number: int, waves: Dictionary) -> Dictionary`.

- [ ] **Step 1: Write failing deterministic wave tests**

Create tests asserting ten sequential definitions, stable composition for equal seeds, unique stable enemy IDs, unique enemy-side positions, level 2 at wave 8, and level scaling before the wave-10 1.5 HP multiplier.

Use this exact core assertion:

```gdscript
func test_same_seed_generates_same_wave() -> void:
	var cards := CardData.load_catalog().cards
	var waves := WaveManager.load_waves().waves
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 77
	b.seed = 77
	var first := WaveManager.generate_wave(7, waves, cards, a).units
	var second := WaveManager.generate_wave(7, waves, cards, b).units
	eq(first.map(func(unit): return unit.card_id), second.map(func(unit): return unit.card_id), "same composition")
	eq(first.map(func(unit): return unit.instance_id), second.map(func(unit): return unit.instance_id), "same ids")
```

- [ ] **Step 2: Verify RED**

Run the full test command.

Expected: FAIL because the existing manager has no loader and uses global RNG.

- [ ] **Step 3: Create all ten wave definitions**

Create `data/waves.json`:

```json
{"waves":[
  {"wave":1,"count":2,"tiers":[1],"level":1,"hp_multiplier":1.0,"is_boss":false},
  {"wave":2,"count":2,"tiers":[1],"level":1,"hp_multiplier":1.0,"is_boss":false},
  {"wave":3,"count":3,"tiers":[1,2],"level":1,"hp_multiplier":1.0,"is_boss":false},
  {"wave":4,"count":3,"tiers":[1,2],"level":1,"hp_multiplier":1.0,"is_boss":false},
  {"wave":5,"count":4,"tiers":[2],"level":1,"hp_multiplier":1.0,"is_boss":false},
  {"wave":6,"count":4,"tiers":[2],"level":1,"hp_multiplier":1.0,"is_boss":false},
  {"wave":7,"count":5,"tiers":[2,3],"level":1,"hp_multiplier":1.0,"is_boss":false},
  {"wave":8,"count":5,"tiers":[2,3],"level":2,"hp_multiplier":1.0,"is_boss":false},
  {"wave":9,"count":5,"tiers":[2,3],"level":2,"hp_multiplier":1.0,"is_boss":false},
  {"wave":10,"count":6,"tiers":[3],"level":2,"hp_multiplier":1.5,"is_boss":true}
]}
```

- [ ] **Step 4: Replace wave generation**

Replace `scripts/wave_manager.gd` with a `class_name WaveManager extends RefCounted` implementation that parses JSON exactly as CardData does, indexes definitions by wave number, rejects any sequence other than 1 through 10, and generates units using this concrete loop:

```gdscript
static func generate_wave(wave_number: int, waves: Dictionary, catalog: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if not waves.has(wave_number):
		return {"ok": false, "reason": &"unknown_wave", "units": []}
	var definition: Dictionary = waves[wave_number]
	var pool := CardData.cards_for_tiers(catalog, Array(definition.tiers, TYPE_INT, "", null))
	var units: Array[Unit] = []
	for i in range(int(definition.count)):
		var card: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		var id := "wave-%02d-enemy-%02d" % [wave_number, i + 1]
		var unit := Unit.new(id, card, &"enemy", int(definition.level))
		unit.max_hp = roundi(unit.max_hp * float(definition.hp_multiplier))
		unit.hp = unit.max_hp
		unit.position = Vector2i(4 + int(i / 4), i % 4)
		units.append(unit)
	return {"ok": true, "reason": &"", "units": units}
```

Validation must reject missing fields, counts outside 1-16, tiers outside 1-3, levels outside 1-3, non-positive multipliers, duplicate/gapped wave numbers, and `is_boss == true` on waves 1-9 or false on wave 10. `wave_info` returns a duplicate of the indexed definition and must not consume RNG.

- [ ] **Step 5: Verify GREEN and commit**

Run the full suite. Expected: all tests pass, exit code 0.

```powershell
git add data/waves.json scripts/wave_manager.gd tests/test_wave_manager.gd tests/test_runner.gd
git commit -m "feat: add deterministic wave definitions"
```

---

### Task 6: Tactical Battle Core, Movement, Attack, and End Turn

**Files:**
- Modify: `scripts/battle_engine.gd`
- Create: `tests/test_battle_engine.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: independent battle-copy arrays with stable IDs and full-board positions.
- Produces: `start_battle(player_units: Array[Unit], enemy_units: Array[Unit]) -> Dictionary`, `advance() -> Dictionary`, `get_active_unit() -> Unit`, `get_round_number() -> int`, `get_activation_order() -> PackedStringArray`, `get_unit(id: String) -> Unit`, `get_unit_at(position: Vector2i) -> Unit`, `reachable_cells(id: String) -> Array[Vector2i]`, `legal_targets(id: String) -> PackedStringArray`, `player_move(id: String, destination: Vector2i) -> Dictionary`, `player_attack(attacker_id: String, target_id: String) -> Dictionary`, `player_end_turn(active_id: String) -> Dictionary`, and `get_result() -> Dictionary`.

- [ ] **Step 1: Write RED tests for activation order and input boundary**

Create `tests/test_battle_engine.gd` with a helper that builds Units from the catalog. Add tests proving descending initiative, ID tie-break, player activation waiting, `advance()` rejection while waiting, and stale active IDs not ending another unit's turn.

```gdscript
func test_equal_initiative_uses_stable_id() -> void:
	var engine = BattleEngineScript.new()
	var late := _unit("player-000002", &"bot", &"player", Vector2i(0, 0))
	var early := _unit("player-000001", &"bot", &"player", Vector2i(0, 1))
	var enemy := _unit("wave-01-enemy-01", &"titan", &"enemy", Vector2i(7, 3))
	ok(engine.start_battle([late, early], [enemy]).ok, "start")
	eq(engine.get_activation_order()[0], "player-000001", "id tie-break")


func test_stale_end_turn_does_not_skip_next_activation() -> void:
	var engine = _started_two_player_engine()
	engine.advance()
	var first_id: String = engine.get_active_unit().instance_id
	ok(engine.player_end_turn(first_id).ok, "first ended")
	engine.advance()
	ok(not engine.player_end_turn(first_id).ok, "stale id rejected")
```

- [ ] **Step 2: Verify RED**

Run the full suite.

Expected: FAIL because the current engine is an automatic tick simulation.

- [ ] **Step 3: Replace lifecycle and state fields**

Replace `scripts/battle_engine.gd` with a `class_name BattleEngine extends RefCounted` state machine using:

```gdscript
enum State { IDLE, READY, AWAITING_PLAYER, FINISHED }
const COLS := 8
const ROWS := 4
const MAX_ROUNDS := 50
const MOVE_BY_TYPE := {&"speed": 3, &"technique": 2, &"power": 1}
const TYPE_MATCHUP := {&"power": &"speed", &"speed": &"technique", &"technique": &"power"}

var _state := State.IDLE
var _units := {}
var _cells := {}
var _order := PackedStringArray()
var _order_index := 0
var _round := 0
var _active_id := ""
var _result := {}
```

`start_battle` first validates non-empty sides, unique IDs, owners, positions, occupancy, player columns 0-3, enemy columns 4-7, and living units into local dictionaries. Only after all checks pass assign fields, set round 1, and call `_build_order()`.

```gdscript
func _build_order() -> void:
	var living: Array[Unit] = []
	for unit in _units.values():
		if unit.alive:
			living.append(unit)
	living.sort_custom(func(a: Unit, b: Unit):
		if a.initiative != b.initiative:
			return a.initiative > b.initiative
		return a.instance_id < b.instance_id)
	_order = PackedStringArray(living.map(func(unit): return unit.instance_id))
	_order_index = 0
```

`advance()` must process one enemy activation or expose one player activation, never recurse. At activation start call `reset_activation()`. `player_end_turn(active_id)` validates state and exact active ID, clears `_active_id`, increments `_order_index`, sets state READY, and calls `_finish_or_round()`.

- [ ] **Step 4: Write RED movement tests**

Add separate tests for speed 3, technique 2, power 1, no diagonal movement, no traversal through occupied cells, routing around blockers, rejecting a second move, and rejecting movement after attack. Assert failed movement leaves cells and flags unchanged.

Expected RED: missing `reachable_cells` or rejected legal destinations.

- [ ] **Step 5: Implement breadth-first movement**

Implement `reachable_cells` with a queue of positions and distance dictionary. Use directions `[Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]`, reject occupied and out-of-bounds neighbors, omit origin, then sort results by `y` and `x`. `player_move` validates awaiting state, ID, `has_moved == false`, `has_attacked == false`, and destination membership before updating `_cells` and returning one `unit_moved` event.

- [ ] **Step 6: Write RED attack and end-turn tests**

Add tests for Manhattan range, ally rejection, dead target rejection, type advantage rounding, attack once, movement then attack, attack closing movement, skipping both actions, and immediate final-enemy victory.

Use this exact type test:

```gdscript
func test_power_advantage_rounds_one_point_five_damage() -> void:
	var engine = _adjacent_engine(&"guard", &"drone")
	engine.advance()
	var target := engine.get_unit("wave-01-enemy-01")
	var result := engine.player_attack("player-000001", target.instance_id)
	ok(result.ok, "attack")
	eq(target.hp, 3 - roundi(3 * 1.5), "rounded advantage")
```

- [ ] **Step 7: Implement legal targets and primary damage**

`legal_targets` filters living enemies by Manhattan range, then restricts the result to in-range taunts if any exist, and sorts IDs. `player_attack` validates active ID and target membership, computes `roundi(attacker.attack * 1.5)` only when `TYPE_MATCHUP[attacker.unit_type] == target.unit_type`, sets `has_attacked`, applies damage, records a `damage` event, resolves death immediately, then calls the ability hook implemented in Task 7. If a side is empty, finish before accepting another command.

- [ ] **Step 8: Verify GREEN and commit battle core**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: activation, movement, attack, and end-turn tests all pass.

```powershell
git add scripts/battle_engine.gd tests/test_battle_engine.gd tests/test_runner.gd
git commit -m "feat: add tactical battle activation core"
```

---

### Task 7: Abilities, Upkeep, Enemy AI, Death, and Draw

**Files:**
- Modify: `scripts/battle_engine.gd`
- Modify: `tests/test_battle_engine.gd`

**Interfaces:**
- Consumes: BattleEngine command and event contracts from Task 6.
- Produces: ability events, deterministic enemy activations, immediate death cleanup, and terminal result `{ "outcome": StringName, "rounds": int, "player_survivors": int, "enemy_survivors": int }`.

- [ ] **Step 1: Write RED ability tests**

Add one focused test per behavior:

```gdscript
func test_poison_ticks_two_then_one() -> void:
	var engine = _poison_fixture()
	engine.advance()
	engine.player_attack("player-000001", "wave-01-enemy-01")
	engine.player_end_turn("player-000001")
	_advance_until_id(engine, "wave-01-enemy-01")
	var enemy := engine.get_unit("wave-01-enemy-01")
	eq(enemy.poison_stacks, 1, "first tick consumed one")
	var hp_after_two := enemy.hp
	_complete_round(engine)
	_advance_until_id(engine, "wave-01-enemy-01")
	eq(enemy.hp, hp_after_two - 1, "second tick deals one")
	eq(enemy.poison_stacks, 0, "poison expires")


func test_freeze_skips_exactly_one_activation() -> void:
	var engine = _freeze_fixture()
	_apply_freeze_and_reach_target(engine)
	eq(engine.get_last_events()[-1].type, &"activation_skipped", "first skipped")
	_complete_round(engine)
	_advance_until_id(engine, "wave-01-enemy-01")
	ok(engine.get_last_events().all(func(event): return event.type != &"activation_skipped"), "next activation runs")
```

Also add tests proving splash is 50% of unmodified attack, excludes the primary target and allies, uses Manhattan distance 1, can kill multiple units, and emits one death event per victim. Add taunt tests for one in-range taunt, multiple in-range taunts sorted by ID, and a distant taunt that does not restrict targeting.

- [ ] **Step 2: Verify ability RED**

Run the full suite.

Expected: FAIL on missing ability events or status upkeep.

- [ ] **Step 3: Implement explicit ability and upkeep order**

Add `_apply_ability(attacker, target, events)`:

```gdscript
match attacker.ability:
	&"splash":
		var victims: Array[Unit] = _living_enemies(attacker.owner).filter(
			func(unit): return unit.instance_id != target.instance_id and _distance(unit.position, target.position) <= 1)
		victims.sort_custom(func(a: Unit, b: Unit): return a.instance_id < b.instance_id)
		for victim in victims:
			_apply_damage(attacker.instance_id, victim, roundi(attacker.attack * 0.5), &"splash", events)
	&"freeze":
		target.stunned_turns += 1
		events.append({"type": &"status_applied", "target_id": target.instance_id, "status": &"freeze", "amount": 1})
	&"poison":
		target.poison_stacks += 2
		events.append({"type": &"status_applied", "target_id": target.instance_id, "status": &"poison", "amount": 2})
```

At activation start, apply poison damage first and decrement by one; resolve death; if alive and `stunned_turns > 0`, decrement it, emit `activation_skipped`, finish that activation, and do not run player input or AI.

- [ ] **Step 4: Write RED deterministic AI tests**

Add tests proving AI attacks without moving when possible, otherwise chooses among reachable cells by minimum distance to the nearest enemy and then lower `y`, lower `x`; moves its full allowance when beneficial; routes around blockers; recalculates attack after movement; obeys in-range taunt; and performs only one activation per `advance()`.

- [ ] **Step 5: Implement AI as reachable-cell selection**

Use the same BFS as player movement. Include the origin among AI candidates, choose nearest enemy by Manhattan distance then ID, sort candidate cells by resulting target distance then `y` then `x`, move to the first candidate, recalculate legal targets, attack the nearest legal target by distance then ID, and finish the activation.

- [ ] **Step 6: Write RED death and round-limit tests**

Add tests for poison death before input, immediate cell release after any lethal damage, victory emitted exactly once, round-50 victory taking precedence, and draw only after every activation in round 50 completes.

For the draw fixture, use two custom card dictionaries with attack 0, range 1, movement-blocking positions, and valid type values so neither side can deal damage. Drive exactly 50 rounds and assert round 51 never begins.

- [ ] **Step 7: Implement death cleanup and terminal precedence**

`_apply_damage` calls `take_damage`, appends damage, and on death erases the exact occupied cell and appends one `unit_died` event. `_finish_or_round` checks side elimination before round limit. When the last activation in round 50 ends and both sides live, call `_finish(&"draw")`; otherwise increment round, rebuild order, and remain READY. `_finish` is idempotent and stores the result once.

- [ ] **Step 8: Verify GREEN and commit complete battle behavior**

Run the full suite.

Expected: all battle tests pass with no parser/runtime errors and exit code 0.

```powershell
git add scripts/battle_engine.gd tests/test_battle_engine.gd
git commit -m "feat: add battle abilities AI and outcomes"
```

---

### Task 8: Pure Reward and Wave Progression

**Files:**
- Create: `scripts/reward_resolver.gd`
- Create: `tests/test_reward_resolver.gd`
- Modify: `scripts/state/game_state.gd`
- Modify: `tests/test_game_state.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: current HP, coins, wave, and battle outcome.
- Produces: `RewardResolver.resolve(player_hp: int, coins: int, wave: int, outcome: StringName) -> Dictionary`; updates `GameState.apply_reward(outcome)` to delegate all economy/progression calculation to this resolver and only apply the returned fields/signals/checkpoint.

- [ ] **Step 1: Write failing reward matrix tests**

Create `tests/test_reward_resolver.gd`:

```gdscript
extends "res://tests/test_base.gd"

const Rewards := preload("res://scripts/reward_resolver.gd")


func test_starting_state_win_advances_and_rewards() -> void:
	var result := Rewards.resolve(100, 5, 1, &"player")
	eq(result.hp_after, 100, "hp unchanged")
	eq(result.coins_after, 13, "plus eight")
	eq(result.wave_after, 2, "next wave")
	eq(result.next_phase, &"draft", "continue")


func test_draw_uses_loss_economy_but_preserves_outcome() -> void:
	var result := Rewards.resolve(100, 5, 3, &"draw")
	eq(result.outcome, &"draw", "draw retained")
	eq(result.hp_after, 90, "minus ten")
	eq(result.coins_after, 9, "plus four")


func test_wave_ten_loss_retries_if_hp_remains() -> void:
	var result := Rewards.resolve(20, 5, 10, &"enemy")
	eq(result.wave_after, 10, "retry final wave")
	eq(result.next_phase, &"draft", "continue")


func test_wave_ten_win_is_terminal() -> void:
	var result := Rewards.resolve(100, 18, 10, &"player")
	eq(result.coins_after, 20, "coin cap")
	ok(result.terminal, "terminal")
	eq(result.next_phase, &"win", "win phase")
```

Append the suite to the runner.

- [ ] **Step 2: Verify RED**

Run the full suite.

Expected: FAIL because `reward_resolver.gd` is missing.

- [ ] **Step 3: Implement the pure resolver**

Create `scripts/reward_resolver.gd`:

```gdscript
class_name RewardResolver
extends RefCounted

const MAX_HP := 100
const MAX_COINS := 20
const WIN_COINS := 8
const LOSS_COINS := 4
const LOSS_HP := 10
const FINAL_WAVE := 10


static func resolve(player_hp: int, coins: int, wave: int, outcome: StringName) -> Dictionary:
	if player_hp < 0 or player_hp > MAX_HP or coins < 0 or coins > MAX_COINS or wave < 1 or wave > FINAL_WAVE:
		return {"ok": false, "reason": &"invalid_run_state"}
	if outcome not in [&"player", &"enemy", &"draw"]:
		return {"ok": false, "reason": &"invalid_outcome"}
	var hp_after := player_hp
	var coins_after := coins
	if outcome == &"player":
		coins_after = mini(MAX_COINS, coins + WIN_COINS)
	else:
		hp_after = maxi(0, player_hp - LOSS_HP)
		coins_after = mini(MAX_COINS, coins + LOSS_COINS)
	var phase := &"draft"
	var terminal := false
	var wave_after := wave
	if hp_after == 0:
		phase = &"game_over"
		terminal = true
	elif outcome == &"player" and wave == FINAL_WAVE:
		phase = &"win"
		terminal = true
	elif wave < FINAL_WAVE:
		wave_after += 1
	return {
		"ok": true,
		"reason": &"",
		"outcome": outcome,
		"hp_before": player_hp,
		"hp_after": hp_after,
		"hp_delta": hp_after - player_hp,
		"coins_before": coins,
		"coins_after": coins_after,
		"coins_delta": coins_after - coins,
		"wave_before": wave,
		"wave_after": wave_after,
		"terminal": terminal,
		"next_phase": phase,
	}
```

- [ ] **Step 4: Add and pass invalid-state and HP-zero tests**

Add tests for coin cap, HP clamping, HP zero taking precedence over wave continuation, invalid outcome, wave 0, wave 11, coins 21, and HP 101. Verify rejected results contain only `ok == false` and the specific reason and do not manufacture next-state fields.

Also extend `tests/test_game_state.gd` with a wave-10 loss fixture and assert it
retries wave 10. Replace the arithmetic inside `GameState.apply_reward()` with:

```gdscript
var resolved := RewardResolver.resolve(current.player_hp, current.coins, current.wave, outcome)
if not resolved.ok:
	return false
current.player_hp = resolved.hp_after
current.coins = resolved.coins_after
current.wave = resolved.wave_after
current.checkpoint_phase = resolved.next_phase
economy_changed.emit(current.player_hp, current.coins)
phase_changed.emit(current.checkpoint_phase)
if resolved.terminal:
	run_finished.emit(resolved.outcome)
else:
	checkpoint_requested.emit(&"reward_applied", current.copy())
state_changed.emit(current.copy())
return true
```

Keep the public `GameState.apply_reward()` API from the foundation plan so save
and UI callers do not change. The resolver is now the only implementation of
reward amounts, caps, wave advancement, and wave-10 retry behavior.

- [ ] **Step 5: Verify GREEN and commit**

Run the full suite. Expected: all tests pass.

```powershell
git add scripts/reward_resolver.gd scripts/state/game_state.gd tests/test_reward_resolver.gd tests/test_game_state.gd tests/test_runner.gd
git commit -m "feat: add pure run reward resolution"
```

---

### Task 9: Deterministic Headless Gameplay Integration

**Files:**
- Create: `tests/test_gameplay_integration.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: every public interface from Tasks 1-8.
- Produces: an automated proof that identical seeds produce identical shop offers, wave composition, battle events, outcome, and reward while roster state remains isolated from battle state.

- [ ] **Step 1: Write the failing end-to-end test**

Create `tests/test_gameplay_integration.gd`:

```gdscript
extends "res://tests/test_base.gd"

const BoardScript := preload("res://scripts/board_manager.gd")
const ShopScript := preload("res://scripts/shop_manager.gd")
const BattleScript := preload("res://scripts/battle_engine.gd")


func test_seeded_shop_to_reward_is_repeatable() -> void:
	var first := _run_once(424242)
	var second := _run_once(424242)
	eq(first, second, "same seed gives identical run")
	ok(first.reward.ok, "reward resolved")
	ok(first.roster_full_health, "battle snapshot isolated")


func _run_once(seed: int) -> Dictionary:
	var cards := CardData.load_catalog().cards
	var waves := WaveManager.load_waves().waves
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var shop = ShopScript.new(cards, rng)
	var offers := shop.open_shop()
	var slot := _first_affordable_slot(offers, 5)
	var purchase := shop.buy_offer(slot, 5, [], 8, 1)
	assert(purchase.ok)
	var board = BoardScript.new()
	assert(board.set_roster(purchase.roster).ok)
	assert(board.auto_place().ok)
	var player_units := board.create_player_battle_snapshot()
	var wave_result := WaveManager.generate_wave(1, waves, cards, rng)
	assert(wave_result.ok)
	var battle = BattleScript.new()
	assert(battle.start_battle(player_units, wave_result.units).ok)
	var event_log: Array = []
	while battle.get_result().is_empty():
		var step := battle.advance()
		event_log.append_array(step.events)
		if battle.get_state() == BattleScript.State.AWAITING_PLAYER:
			var active: Unit = battle.get_active_unit()
			var targets := battle.legal_targets(active.instance_id)
			if not targets.is_empty():
				event_log.append_array(battle.player_attack(active.instance_id, targets[0]).events)
			else:
				var cells := battle.reachable_cells(active.instance_id)
				if not cells.is_empty():
					event_log.append_array(battle.player_move(active.instance_id, cells[0]).events)
			event_log.append_array(battle.player_end_turn(active.instance_id).events)
	var outcome: StringName = battle.get_result().outcome
	var reward := RewardResolver.resolve(100, purchase.coins, 1, outcome)
	return {
		"offers": offers.map(func(card): return card.id),
		"purchased": purchase.roster[0].card_id,
		"wave": wave_result.units.map(func(unit): return unit.card_id),
		"events": event_log,
		"battle": battle.get_result(),
		"reward": reward,
		"roster_full_health": purchase.roster.all(func(unit): return unit.hp == unit.max_hp),
	}


func _first_affordable_slot(offers: Array, coins: int) -> int:
	for i in range(offers.size()):
		if int(offers[i].cost) <= coins:
			return i
	return -1
```

Append the suite to `tests/test_runner.gd`.

- [ ] **Step 2: Run and verify RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: the integration test fails on the first incomplete contract exposed between systems, while the focused unit suites remain green.

- [ ] **Step 3: Fix only cross-system contract mismatches**

Align exact result keys and typed arrays with the interfaces in this plan. Do not add UI, autoload, save, localization, rendering, or animation code. Re-run after each correction until the integration test passes.

- [ ] **Step 4: Add merge-to-placement integration coverage**

Add a test that places the eventual lowest-ID merge survivor, buys the third exact-level copy, passes `purchase.roster` to `board.reconcile_roster`, and asserts the survivor remains placed while both removed IDs are absent from deployed and bench IDs.

- [ ] **Step 5: Run complete verification**

Run tests:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: every registered test passes and process exit code is 0.

Run parser/import verification:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --editor --quit
```

Expected: exit code 0 with no parser errors in `data`, `scripts`, or `tests`. If the pre-existing `main.gd` line `yapextends Node` still causes this project-wide check to fail, record that known out-of-scope parser defect and run the test command as the authoritative headless verification; do not edit `main.gd` in this plan.

Check headless boundaries:

```powershell
rg -n "Node3D|Control|AnimationPlayer|Tween|PackedScene|\.tscn" scripts/card_data.gd scripts/unit.gd scripts/board_manager.gd scripts/shop_manager.gd scripts/wave_manager.gd scripts/battle_engine.gd scripts/reward_resolver.gd
```

Expected: no matches.

Check RNG discipline:

```powershell
rg -n "\brandi\(|\brandomize\(" scripts/card_data.gd scripts/shop_manager.gd scripts/wave_manager.gd scripts/battle_engine.gd
```

Expected: no matches.

- [ ] **Step 6: Commit the integration proof**

```powershell
git add tests/test_gameplay_integration.gd tests/test_runner.gd
git commit -m "test: verify deterministic headless gameplay flow"
```

---

## Final Verification

- [ ] Run the full headless suite twice and confirm identical output:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd
```

Expected: both runs report the same test count, all tests pass, and both exit with code 0.

- [ ] Inspect the implementation diff before integration:

```powershell
git status --short
```

Expected: only files listed in this plan contain intentional headless-system changes.

## Self-Review

**Spec coverage:** Card and wave data are external and validated; units have stable IDs and isolated battle copies; placement enforces the player zone and maximum four; shop failures are atomic; merge groups by exact card ID and level with deterministic survivor selection; battle covers initiative, optional move then attack, end turn, deterministic AI, all four abilities, immediate death, victory, and 50-round draw; reward covers starting HP 100, starting coins 5, caps, wave progression, terminal outcomes, and wave-10 retry; integration proves seeded repeatability without rendering.

**Placeholder scan:** Every task names exact files, public signatures, test assertions, production behavior, commands, expected failures, expected passes, and commit commands. No deferred gameplay branch is left unspecified.

**Type consistency:** Stable IDs are `String`; card/type/ability/outcome/reason values are `StringName`; positions are `Vector2i`; catalogs and indexed waves are `Dictionary`; unit collections are `Array[Unit]`; command event lists are `Array[Dictionary]`. `BattleEngine` and integration tests use the same ID-based movement, attack, and end-turn APIs.

**Execution note:** The commit commands are plan steps for the future implementer. Creating this document does not execute them.
