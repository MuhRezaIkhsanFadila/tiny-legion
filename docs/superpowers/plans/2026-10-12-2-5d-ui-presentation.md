# Tiny Legion 2.5D UI and Presentation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the complete direct-`Node3D` 2.5D arena and Pixel Arcade `CanvasLayer` interface, from one playable hero slice through all phases, without moving gameplay authority out of the headless systems.

**Architecture:** `BattleEngine` remains the source of truth and returns structured event dictionaries containing IDs and value snapshots. `BattleCoordinator` is the only adapter allowed to submit UI commands to the engine; it assigns presentation batch IDs and serializes copied events through `BattleView`, which owns visual models, animation, timeout recovery, highlighting, and input locking. `main.tscn` renders the arena directly under `Node3D` and the persistent `AppShell` under `CanvasLayer`; phase screens render snapshots and emit intent signals only.

**Tech Stack:** Godot 4.7.2, typed GDScript, `.tscn` scenes, `StandardMaterial3D`, `AnimationPlayer`/Tween, `Theme` resources, JSON visual configuration, and the dependency-free headless test runner established by the prerequisite plans.

## Global Constraints

- Source of truth: `docs/superpowers/specs/2026-10-12-tiny-legion-2-5d-final-design.md`.
- Execute the foundation plan and headless gameplay plan before this plan. Their exact public contracts are authoritative if a type annotation differs from an example below; adapt only the call site, never copy core logic into a view.
- Foundation dependency: project boot, `tests/test_runner.gd`, `tests/test_base.gd`, `RunState`, `GameState`, `LocalizationManager`, `SettingsStore`, `SaveManager`, and checkpoint infrastructure.
- Headless gameplay dependency: stable unit IDs, `BoardManager`, `ShopManager`, tactical `BattleEngine`, deterministic wave generation, legal-cell/target queries, command results, snapshots, and battle-result processing.
- Engine and console binary: Godot 4.7.2 at `C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe`.
- Project path: `C:\Users\User\Downloads\tiny-legion`.
- Target: Windows desktop; base viewport `1280x720`; no Android, web, touch controls, or free camera.
- Arena is a direct `Node3D` tree. Do not embed it in a `SubViewport`; HUD and phase UI live under a `CanvasLayer`.
- Logical board is exactly 8 columns by 4 rows. Only core systems validate movement, attack, placement, rewards, shop transactions, merging, and phase transitions.
- Presentation consumes immutable event/snapshot values. It must never retain mutable `Unit` objects or change HP, logical positions, statuses, action flags, initiative, coins, wave, roster, or phase.
- `BattleCoordinator` is the only presentation object allowed to call battle command methods. Screens emit intent signals to the coordinator.
- While a visual batch is active, gameplay input is locked. Every event has a timeout and a snap-to-final-state fallback; cosmetic failure must not deadlock play.
- UI style is Pixel Arcade: dark purple base, cyan movement, pink target/danger, yellow focus/reward, green HP, thick borders, hard shadows, and selective glow.
- Information must not depend on color alone. Movement uses a footprint marker, targets use a crosshair, active units use a chevron, and statuses use distinct icons/shapes.
- All visible text uses localization keys. Supported locales are exactly `id` and `en`; official campus building names are unchanged between locales.
- Keyboard focus and disabled state must be visible. Buttons-first battle input is required; pointer cell/unit selection is an additional path, not the only path.
- Hero visuals are generated from Godot primitives through one base scene and one controller. Do not create eight hero controller scripts.
- Use tabs for GDScript indentation. Tests must not depend on wall-clock animation duration: set `instant_playback = true` or inject a zero-duration animation policy.
- Do not add third-party addons. Do not add camera rotation, model-import pipelines, or presentation-owned gameplay caches.
- Every task starts RED, reaches GREEN, runs the relevant suite, then commits only the files named by that task.

## Prerequisite Contracts

This plan consumes the exact contracts from the two preceding plans. Before Task 1, verify these symbols compile:

```gdscript
# Foundation state is copied before the UI reads it.
GameState.get_snapshot() -> RunState
SettingsStore.load_settings() -> Dictionary
SettingsStore.save_settings(settings: Dictionary) -> Error
BoardManager.placements() -> Dictionary
BoardManager.place_unit(unit_id: String, cell: Vector2i) -> Dictionary
BoardManager.move_unit(unit_id: String, cell: Vector2i) -> Dictionary
BoardManager.remove_unit(unit_id: String) -> Dictionary
BoardManager.auto_place() -> Dictionary
BoardManager.can_start_battle() -> bool
ShopManager.get_offers() -> Array
ShopManager.buy_offer(slot_index: int, coins: int, roster: Array[Unit], roster_capacity: int, next_instance_serial: int) -> Dictionary
ShopManager.reroll(coins: int) -> Dictionary
BattleEngine.advance() -> Dictionary
BattleEngine.get_state() -> BattleEngine.State
BattleEngine.get_active_unit() -> Unit
BattleEngine.reachable_cells(unit_id: String) -> Array[Vector2i]
BattleEngine.legal_targets(unit_id: String) -> PackedStringArray
BattleEngine.player_move(unit_id: String, destination: Vector2i) -> Dictionary
BattleEngine.player_attack(unit_id: String, target_id: String) -> Dictionary
BattleEngine.player_end_turn(unit_id: String) -> Dictionary
BattleEngine.get_result() -> Dictionary
LocalizationManager.text(key: StringName, values := {}) -> String
LocalizationManager.set_locale(locale: StringName) -> bool
SaveManager.has_valid_run() -> bool
```

Required foundation signals:

```gdscript
GameState.phase_changed(phase: StringName)
GameState.state_changed(snapshot: RunState)
GameState.checkpoint_requested(reason: StringName, snapshot: RunState)
LocalizationManager.locale_changed(locale: StringName)
SettingsStore.settings_loaded(settings: Dictionary)
SettingsStore.settings_saved(settings: Dictionary)
```

The headless gameplay classes are `RefCounted` services and return command
results directly. A successful result has `ok == true` and an `events` array.
The coordinator deep-copies that array into `BattleEvent` objects, allocates a
monotonic presentation batch ID, and enqueues it. Do not add UI-only signals or
rename the authoritative gameplay methods.

If a prerequisite is absent, stop and execute the owning preceding-plan task. Do not create a UI-local substitute.

## Exact File Map

### Event and Orchestration

- Create `scripts/presentation/battle_event.gd`: immutable DTO copied from engine event dictionaries.
- Create `scripts/presentation/battle_coordinator.gd`: engine/view handshake and user-intent adapter.
- Create `tests/presentation/test_battle_event.gd`: DTO validation and deep-copy tests.
- Create `tests/presentation/test_battle_coordinator.gd`: command, batch, lock, and activation sequencing tests.

### World Presentation

- Create `scenes/world/arena.tscn`: board floor, camera, lights, and four building anchors.
- Create `scenes/world/battle_view.tscn`: arena, unit/effect roots, and presentation queue host.
- Create `scenes/world/hero_view.tscn`: one modular hero hierarchy and fallback token.
- Create `scenes/world/effects/projectile.tscn`: shared projectile primitive.
- Create `scripts/presentation/grid_view.gd`: 8x4 grid/world mapping and non-color selection markers.
- Create `scripts/presentation/hero_view.gd`: primitive assembly and animation entry points.
- Create `scripts/presentation/battle_view.gd`: model reconciliation and FIFO event playback.
- Create `scripts/presentation/projectile_view.gd`: projectile travel and completion signal.
- Create `scripts/presentation/hero_visual_repository.gd`: validated JSON config lookup and fallback.
- Create `data/hero_visuals.json`: eight visual-only hero definitions.
- Create `tests/presentation/test_grid_view.gd`: mapping/bounds tests.
- Create `tests/presentation/test_arena_scene.gd`: camera and anchor contract tests.
- Create `tests/presentation/test_hero_view.gd`: primitive/fallback/animation tests.
- Create `tests/presentation/test_battle_view.gd`: queue, timeout, lock, and reconciliation tests.
- Create `tests/presentation/test_hero_visuals.gd`: all eight config and silhouette-key tests.

### Campus Assets

- Create `scenes/world/buildings/campus_building.tscn`: shared primitive building shell.
- Create `scripts/presentation/campus_building.gd`: label and palette configuration.
- Create `scenes/world/buildings/hukum.tscn`: north silhouette.
- Create `scenes/world/buildings/fti.tscn`: south silhouette.
- Create `scenes/world/buildings/studi_islam.tscn`: east silhouette.
- Create `scenes/world/buildings/fisip.tscn`: west silhouette.

### UI Shell and Components

- Create `assets/ui/pixel_arcade_theme.tres`: shared Pixel Arcade theme.
- Create `scenes/ui/app_shell.tscn`: persistent header, phase host, footer, notifications, modals.
- Create `scripts/ui/app_shell.gd`: phase scene switching and shared state rendering.
- Create `scenes/ui/components/stat_chip.tscn`: HP/coin/wave chip.
- Create `scenes/ui/components/card_offer.tscn`: shop offer component.
- Create `scenes/ui/components/bench_unit.tscn`: roster/bench component.
- Create `scenes/ui/components/initiative_item.tscn`: initiative entry.
- Create `scenes/ui/components/action_log_item.tscn`: localized event line.
- Create `tests/ui/test_app_shell.gd`: shell node/focus/phase-host tests.

### Phase Screens

- Create `scenes/ui/phases/placement_screen.tscn` and `scripts/ui/phases/placement_screen.gd`.
- Create `scenes/ui/phases/battle_screen.tscn` and `scripts/ui/phases/battle_screen.gd`.
- Create `scenes/ui/phases/menu_screen.tscn` and `scripts/ui/phases/menu_screen.gd`.
- Create `scenes/ui/phases/draft_screen.tscn` and `scripts/ui/phases/draft_screen.gd`.
- Create `scenes/ui/phases/reward_screen.tscn` and `scripts/ui/phases/reward_screen.gd`.
- Create `scenes/ui/phases/run_end_screen.tscn` and `scripts/ui/phases/run_end_screen.gd`.
- Create `scenes/ui/modals/settings_dialog.tscn` and `scripts/ui/modals/settings_dialog.gd`.
- Create `tests/ui/test_placement_screen.gd`, `tests/ui/test_battle_screen.gd`, `tests/ui/test_phase_screens.gd`, and `tests/ui/test_accessibility.gd`.

### Integration

- Modify `main.tscn`: compose direct 3D world, coordinator, and CanvasLayer shell.
- Modify `main.gd`: phase routing only.
- Modify `project.godot`: keyboard actions and viewport/stretch configuration.
- Modify the foundation localization table at its exact established path: add every key listed in Task 9 for both `id` and `en`.
- Create `tests/integration/test_presentation_phase_flow.gd`: deterministic Menu-to-Reward and end-state flows.
- Create `docs/qa/2-5d-visual-checklist.md`: exact manual visual/accessibility matrix.

---

### Task 1: Immutable BattleEvent DTO

**Files:**
- Create: `scripts/presentation/battle_event.gd`
- Create: `tests/presentation/test_battle_event.gd`
- Modify: `tests/test_runner.gd` (register `test_battle_event.gd` using the runner's established suite mechanism)

**Interfaces:**
- Consumes: engine event dictionaries with keys `sequence`, `type`, `actor_id`, `target_ids`, `from_cell`, `to_cell`, `amount`, `ability`, and `payload`.
- Produces: `BattleEvent.from_dict(source: Dictionary) -> BattleEvent`, read-only accessors, `to_dict() -> Dictionary`, and `is_valid() -> bool`.
- Invariant: arrays and dictionaries are deep-copied at construction and when returned; no `Unit` or `Node` reference is accepted.

- [ ] **Step 1: Write the RED test for value copying and validation**

Create `tests/presentation/test_battle_event.gd`:

```gdscript
extends "res://tests/test_base.gd"

const BattleEvent := preload("res://scripts/presentation/battle_event.gd")


func test_from_dict_deep_copies_nested_values() -> void:
	var source := {
		"sequence": 2,
		"type": &"damage",
		"actor_id": &"hero-1",
		"target_ids": [&"enemy-1"],
		"from_cell": Vector2i(1, 1),
		"to_cell": Vector2i(2, 1),
		"amount": 3,
		"ability": &"poison",
		"payload": {"status": {"turns": 2}},
	}
	var event = BattleEvent.from_dict(source)
	source.target_ids.append(&"enemy-2")
	source.payload.status.turns = 99
	eq(event.target_ids(), [&"enemy-1"], "target IDs are copied")
	eq(event.payload().status.turns, 2, "nested payload is copied")
	ok(event.is_valid(), "complete event is valid")


func test_rejects_object_payloads() -> void:
	var source := {
		"sequence": 0, "type": &"move", "actor_id": &"hero-1",
		"target_ids": [], "from_cell": Vector2i.ZERO,
		"to_cell": Vector2i.RIGHT, "amount": 0, "ability": &"",
		"payload": {"forbidden": Node.new()},
	}
	var event = BattleEvent.from_dict(source)
	ok(not event.is_valid(), "Node payload is invalid")
```

- [ ] **Step 2: Run the isolated test and verify RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_event
```

Expected: nonzero exit code with `Cannot open file 'res://scripts/presentation/battle_event.gd'` or `BattleEvent.from_dict` missing.

- [ ] **Step 3: Implement the immutable value object**

Create `scripts/presentation/battle_event.gd`:

```gdscript
class_name BattleEvent
extends RefCounted

var _sequence: int
var _type: StringName
var _actor_id: StringName
var _target_ids: Array[StringName]
var _from_cell: Vector2i
var _to_cell: Vector2i
var _amount: int
var _ability: StringName
var _payload: Dictionary
var _valid: bool


static func from_dict(source: Dictionary) -> BattleEvent:
	var event := BattleEvent.new()
	var required := ["sequence", "type", "actor_id", "target_ids", "from_cell", "to_cell", "amount", "ability", "payload"]
	event._valid = required.all(func(key): return source.has(key)) and not _contains_object(source)
	if not event._valid:
		return event
	event._sequence = int(source.sequence)
	event._type = StringName(source.type)
	event._actor_id = StringName(source.actor_id)
	event._target_ids.assign(Array(source.target_ids, TYPE_STRING_NAME, &"", null).duplicate(true))
	event._from_cell = source.from_cell
	event._to_cell = source.to_cell
	event._amount = int(source.amount)
	event._ability = StringName(source.ability)
	event._payload = source.payload.duplicate(true)
	return event


static func _contains_object(value: Variant) -> bool:
	if value is Object:
		return true
	if value is Dictionary:
		return value.values().any(_contains_object)
	if value is Array:
		return value.any(_contains_object)
	return false


func is_valid() -> bool: return _valid
func sequence() -> int: return _sequence
func type() -> StringName: return _type
func actor_id() -> StringName: return _actor_id
func target_ids() -> Array[StringName]: return _target_ids.duplicate()
func from_cell() -> Vector2i: return _from_cell
func to_cell() -> Vector2i: return _to_cell
func amount() -> int: return _amount
func ability() -> StringName: return _ability
func payload() -> Dictionary: return _payload.duplicate(true)


func to_dict() -> Dictionary:
	return {
		"sequence": _sequence, "type": _type, "actor_id": _actor_id,
		"target_ids": target_ids(), "from_cell": _from_cell,
		"to_cell": _to_cell, "amount": _amount, "ability": _ability,
		"payload": payload(),
	}
```

- [ ] **Step 4: Register the suite and verify GREEN**

Add `res://tests/presentation/test_battle_event.gd` through the runner's established suite registry, then run the Step 2 command.

Expected: exit code `0`, both test names report `PASS`, and summary ends with `2/2 passed` for the filtered suite.

- [ ] **Step 5: Run the complete headless suite**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
```

Expected: exit code `0`, no parser errors, and final summary reports all registered tests passed.

- [ ] **Step 6: Commit**

```powershell
git add scripts/presentation/battle_event.gd tests/presentation/test_battle_event.gd tests/test_runner.gd
git commit -m "feat: add immutable battle presentation events"
```

---

### Task 2: GridView Mapping and Non-Color Markers

**Files:**
- Create: `scripts/presentation/grid_view.gd`
- Create: `tests/presentation/test_grid_view.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: logical `Vector2i` cells only.
- Produces: `grid_to_world(cell: Vector2i) -> Vector3`, `world_to_grid(point: Vector3) -> Vector2i`, `is_inside(cell: Vector2i) -> bool`, `show_move_cells(cells)`, `show_target_cells(cells)`, `show_active_cell(cell)`, and `clear_markers()`.
- Invariant: mapping is deterministic and camera-independent; markers combine color with shape.

- [ ] **Step 1: Write RED mapping tests**

Create `tests/presentation/test_grid_view.gd`:

```gdscript
extends "res://tests/test_base.gd"

const GridView := preload("res://scripts/presentation/grid_view.gd")


func test_grid_is_centered_and_round_trips() -> void:
	var grid := GridView.new()
	eq(grid.grid_to_world(Vector2i(0, 0)), Vector3(-5.6, 0.0, -2.4), "north-west center")
	eq(grid.grid_to_world(Vector2i(7, 3)), Vector3(5.6, 0.0, 2.4), "south-east center")
	for y in range(4):
		for x in range(8):
			var cell := Vector2i(x, y)
			eq(grid.world_to_grid(grid.grid_to_world(cell)), cell, "round trip %s" % cell)


func test_bounds_are_exactly_eight_by_four() -> void:
	var grid := GridView.new()
	ok(grid.is_inside(Vector2i(7, 3)), "last cell inside")
	ok(not grid.is_inside(Vector2i(8, 3)), "column eight outside")
	ok(not grid.is_inside(Vector2i(7, 4)), "row four outside")
```

- [ ] **Step 2: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_grid_view
```

Expected: nonzero exit code because `grid_view.gd` does not exist.

- [ ] **Step 3: Implement exact mapping and marker API**

Create `scripts/presentation/grid_view.gd`:

```gdscript
class_name GridView
extends Node3D

const COLS := 8
const ROWS := 4
const CELL_SIZE := 1.6
const INVALID_CELL := Vector2i(-1, -1)

var _marker_root := Node3D.new()


func _ready() -> void:
	_marker_root.name = "Markers"
	add_child(_marker_root)


func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLS and cell.y >= 0 and cell.y < ROWS


func grid_to_world(cell: Vector2i) -> Vector3:
	return Vector3((cell.x - 3.5) * CELL_SIZE, 0.0, (cell.y - 1.5) * CELL_SIZE)


func world_to_grid(point: Vector3) -> Vector2i:
	var cell := Vector2i(roundi(point.x / CELL_SIZE + 3.5), roundi(point.z / CELL_SIZE + 1.5))
	return cell if is_inside(cell) else INVALID_CELL


func show_move_cells(cells: Array[Vector2i]) -> void:
	_replace_markers(cells, Color("28d7e5"), &"footprint")


func show_target_cells(cells: Array[Vector2i]) -> void:
	_replace_markers(cells, Color("ff4f9a"), &"crosshair")


func show_active_cell(cell: Vector2i) -> void:
	_replace_markers([cell], Color("ffd84a"), &"chevron")


func clear_markers() -> void:
	for child in _marker_root.get_children():
		child.queue_free()


func _replace_markers(cells: Array[Vector2i], color: Color, shape: StringName) -> void:
	clear_markers()
	for cell in cells:
		if not is_inside(cell):
			continue
		var marker := MeshInstance3D.new()
		marker.name = "%s_%d_%d" % [shape, cell.x, cell.y]
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.32 if shape == &"footprint" else 0.52
		mesh.bottom_radius = mesh.top_radius
		mesh.height = 0.025
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.emission_enabled = true
		material.emission = color * 0.45
		mesh.material = material
		marker.mesh = mesh
		marker.position = grid_to_world(cell) + Vector3.UP * 0.03
		marker.set_meta("indicator_shape", shape)
		_marker_root.add_child(marker)
```

- [ ] **Step 4: Add marker semantics test and verify GREEN**

Append a test that adds `GridView` to the test tree, calls each `show_*`, awaits one process frame, and asserts child metadata equals `footprint`, `crosshair`, and `chevron` respectively. Register the suite and run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_grid_view
```

Expected: exit code `0`, three tests pass, with no orphan-node warning.

- [ ] **Step 5: Commit**

```powershell
git add scripts/presentation/grid_view.gd tests/presentation/test_grid_view.gd tests/test_runner.gd
git commit -m "feat: add deterministic 3d grid presentation"
```

---

### Task 3: Arena, Fixed Camera, and Four Campus Anchors

**Files:**
- Create: `scenes/world/arena.tscn`
- Create: `tests/presentation/test_arena_scene.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: `GridView` from Task 2.
- Produces node paths `%GridView`, `%BattleCamera`, `%NorthHukum`, `%SouthFTI`, `%EastStudiIslam`, and `%WestFISIP`.
- Invariant: anchors are outside the playable rectangle and camera input cannot rotate the rig.

- [ ] **Step 1: Write RED scene-contract test**

```gdscript
extends "res://tests/test_base.gd"

const ArenaScene := preload("res://scenes/world/arena.tscn")


func test_arena_contract_and_anchor_directions() -> void:
	var arena = ArenaScene.instantiate()
	runner.add_child(arena)
	ok(arena.get_node("GridView") is GridView, "grid view exists")
	ok(arena.get_node("CameraRig/BattleCamera") is Camera3D, "camera exists")
	ok(arena.get_node("CampusAnchors/NorthHukum").position.z < -4.0, "Hukum north")
	ok(arena.get_node("CampusAnchors/SouthFTI").position.z > 4.0, "FTI south")
	ok(arena.get_node("CampusAnchors/EastStudiIslam").position.x > 7.0, "Studi Islam east")
	ok(arena.get_node("CampusAnchors/WestFISIP").position.x < -7.0, "FISIP west")
	arena.queue_free()
```

- [ ] **Step 2: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_arena_scene
```

Expected: nonzero exit code because `arena.tscn` is absent.

- [ ] **Step 3: Create the direct 3D arena scene**

Create `scenes/world/arena.tscn` with this exact structural core; create the floor material and box mesh as subresources in the same file:

```tscn
[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://scripts/presentation/grid_view.gd" id="1_grid"]

[sub_resource type="StandardMaterial3D" id="FloorMaterial"]
albedo_color = Color(0.075, 0.047, 0.16, 1)
roughness = 0.82

[sub_resource type="BoxMesh" id="FloorMesh"]
material = SubResource("FloorMaterial")
size = Vector3(13.2, 0.2, 6.8)

[node name="Arena" type="Node3D"]

[node name="Floor" type="MeshInstance3D" parent="."]
position = Vector3(0, -0.12, 0)
mesh = SubResource("FloorMesh")

[node name="GridView" type="Node3D" parent="."]
unique_name_in_owner = true
script = ExtResource("1_grid")

[node name="CampusAnchors" type="Node3D" parent="."]
[node name="NorthHukum" type="Marker3D" parent="CampusAnchors"]
unique_name_in_owner = true
position = Vector3(0, 0, -5.2)
[node name="SouthFTI" type="Marker3D" parent="CampusAnchors"]
unique_name_in_owner = true
position = Vector3(0, 0, 5.2)
[node name="EastStudiIslam" type="Marker3D" parent="CampusAnchors"]
unique_name_in_owner = true
position = Vector3(8.0, 0, 0)
[node name="WestFISIP" type="Marker3D" parent="CampusAnchors"]
unique_name_in_owner = true
position = Vector3(-8.0, 0, 0)

[node name="CameraRig" type="Node3D" parent="."]
rotation_degrees = Vector3(-48, 0, 0)
[node name="BattleCamera" type="Camera3D" parent="CameraRig"]
unique_name_in_owner = true
position = Vector3(0, 0, 15.5)
projection = 1
size = 16.0
current = true

[node name="KeyLight" type="DirectionalLight3D" parent="."]
rotation_degrees = Vector3(-55, -35, 0)
light_energy = 1.25
shadow_enabled = true

[node name="FillLight" type="DirectionalLight3D" parent="."]
rotation_degrees = Vector3(-35, 145, 0)
light_color = Color(0.28, 0.83, 0.95, 1)
light_energy = 0.45
```

- [ ] **Step 4: Register and run GREEN scene tests**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_arena_scene
```

Expected: exit code `0` and the arena contract test reports `PASS`.

Then run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --editor --path "C:\Users\User\Downloads\tiny-legion" --quit
```

Expected: test suite exits `0`; import exits `0` with no missing resource or parser errors.

- [ ] **Step 5: Commit**

```powershell
git add scenes/world/arena.tscn tests/presentation/test_arena_scene.gd tests/test_runner.gd
git commit -m "feat: add fixed-camera campus arena"
```

---

### Task 4: One-Hero Modular Primitive Vertical Slice and Fallback

**Files:**
- Create: `scenes/world/hero_view.tscn`
- Create: `scripts/presentation/hero_view.gd`
- Create: `scripts/presentation/hero_visual_repository.gd`
- Create: `data/hero_visuals.json` (initially one `bot` record plus `_fallback`)
- Create: `tests/presentation/test_hero_view.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes unit snapshot `{instance_id, card_id, owner, level, hp, max_hp, cell, statuses}` and visual-only configuration.
- Produces `configure(unit_snapshot, visual_config) -> Error`, `play_idle()`, `play_move(path, sequence)`, `play_attack(target, sequence)`, `play_hit(amount, sequence)`, `play_death(sequence)`, `set_status(id, enabled)`, `set_active(enabled)`, `snap_to_world(position)`, and signal `animation_finished(sequence)`.
- Invariant: invalid or missing config displays `FallbackToken` and every animation entry point still completes.

- [ ] **Step 1: Write RED fallback and primitive tests**

```gdscript
extends "res://tests/test_base.gd"

const HeroScene := preload("res://scenes/world/hero_view.tscn")


func test_bot_builds_primitive_silhouette() -> void:
	var hero = HeroScene.instantiate()
	runner.add_child(hero)
	var error: Error = hero.configure(_unit_snapshot(&"bot"), {
		"body_shape": "box", "head_shape": "sphere", "weapon_shape": "blaster",
		"primary": "#7048E8", "secondary": "#26D9E8", "accent": "#FFD84A",
		"body_scale": [0.8, 1.0, 0.55], "head_scale": [0.58, 0.42, 0.58],
	})
	eq(error, OK, "valid config")
	ok(hero.get_node("VisualRoot/Parts").get_child_count() >= 7, "body uses modular parts")
	ok(not hero.get_node("VisualRoot/FallbackToken").visible, "fallback hidden")
	hero.queue_free()


func test_invalid_config_uses_fallback_and_completes() -> void:
	var hero = HeroScene.instantiate()
	runner.add_child(hero)
	var sequences: Array[int] = []
	hero.animation_finished.connect(func(sequence): sequences.append(sequence))
	eq(hero.configure(_unit_snapshot(&"missing"), {}), ERR_INVALID_DATA, "invalid config reported")
	ok(hero.get_node("VisualRoot/FallbackToken").visible, "fallback visible")
	hero.instant_playback = true
	hero.play_attack(Vector3.RIGHT, 7)
	await runner.process_frame
	eq(sequences, [7], "fallback attack completes")
	hero.queue_free()


func _unit_snapshot(card_id: StringName) -> Dictionary:
	return {"instance_id": &"unit-1", "card_id": card_id, "owner": &"player", "level": 1,
		"hp": 8, "max_hp": 8, "cell": Vector2i.ZERO, "statuses": []}
```

- [ ] **Step 2: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_hero_view
```

Expected: nonzero exit code because `hero_view.tscn` is absent.

- [ ] **Step 3: Create the base scene and concrete one-hero builder**

Create this scene tree in `scenes/world/hero_view.tscn`:

```text
HeroView (Node3D) [hero_view.gd]
├── SelectionRoot (Node3D)
│   ├── SelectionRing (MeshInstance3D)
│   └── ActiveChevron (MeshInstance3D)
├── VisualRoot (Node3D)
│   ├── Parts (Node3D)
│   └── FallbackToken (MeshInstance3D: CapsuleMesh)
├── StatusRoot (Node3D)
│   ├── FreezeStatus (MeshInstance3D)
│   └── PoisonStatus (MeshInstance3D)
└── AnimationPlayer
```

Implement `scripts/presentation/hero_view.gd` so `_build_parts()` creates one torso, one head, two arms, two legs, and one weapon with `BoxMesh`, `SphereMesh`, `CapsuleMesh`, or `CylinderMesh`. Use `_material(Color)` to create local materials. The animation methods must use tweens only on `VisualRoot` transforms and call this single completion helper:

```gdscript
signal animation_finished(sequence: int)

@export var instant_playback := false
var _unit_id: StringName


func _complete(sequence: int) -> void:
	animation_finished.emit.call_deferred(sequence)


func play_move(path: Array[Vector3], sequence: int) -> void:
	if instant_playback or path.is_empty():
		if not path.is_empty(): global_position = path.back()
		_complete(sequence)
		return
	var tween := create_tween()
	for point in path:
		tween.tween_property(self, "global_position", point, 0.14)
	tween.finished.connect(func(): _complete(sequence), CONNECT_ONE_SHOT)


func play_attack(target: Vector3, sequence: int) -> void:
	look_at(Vector3(target.x, global_position.y, target.z), Vector3.UP)
	if instant_playback:
		_complete(sequence)
		return
	var origin := $VisualRoot.position
	var tween := create_tween()
	tween.tween_property($VisualRoot, "position", origin + Vector3(0, 0, -0.22), 0.08)
	tween.tween_property($VisualRoot, "position", origin, 0.12)
	tween.finished.connect(func(): _complete(sequence), CONNECT_ONE_SHOT)
```

Create `hero_visual_repository.gd` with `load_file(path := "res://data/hero_visuals.json") -> Error`, `get_config(card_id) -> Dictionary`, and fallback to `_fallback`. The initial JSON must define `_fallback` and `bot` with all fields used in the test.

- [ ] **Step 4: Verify one-hero GREEN**

Register the suite and run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_hero_view
```

Expected: exit code `0`, primitive and fallback tests pass, and no orphan nodes remain.

- [ ] **Step 5: Commit**

```powershell
git add scenes/world/hero_view.tscn scripts/presentation/hero_view.gd scripts/presentation/hero_visual_repository.gd data/hero_visuals.json tests/presentation/test_hero_view.gd tests/test_runner.gd
git commit -m "feat: add modular primitive hero presentation"
```

---

### Task 5: BattleView FIFO Queue, Timeouts, Fallback, and Input Lock

**Files:**
- Create: `scenes/world/battle_view.tscn`
- Create: `scripts/presentation/battle_view.gd`
- Create: `tests/presentation/test_battle_view.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes: immutable `BattleEvent` arrays and detached engine snapshots.
- Produces signals `batch_started(batch_id)`, `event_finished(batch_id, sequence)`, `batch_finished(batch_id)`, `queue_idle`, `input_lock_changed(locked)`, and methods `initialize(snapshot)`, `reconcile(snapshot)`, `enqueue_batch(batch_id, events) -> bool`, marker methods, `set_instant_playback(enabled)`, and `is_queue_busy()`.
- Invariant: duplicate batches are rejected, batches and events are FIFO, timeout always reconciles to event final values, and lock is held until queue idle.

- [ ] **Step 1: Write RED FIFO/duplicate/timeout tests**

```gdscript
extends "res://tests/test_base.gd"

const BattleViewScene := preload("res://scenes/world/battle_view.tscn")
const BattleEvent := preload("res://scripts/presentation/battle_event.gd")


func test_batches_are_fifo_and_duplicates_are_rejected() -> void:
	var view = BattleViewScene.instantiate()
	runner.add_child(view)
	view.set_instant_playback(true)
	var completed: Array[int] = []
	view.batch_finished.connect(func(id): completed.append(id))
	ok(view.enqueue_batch(10, [_event(0, &"activation_started")]), "first accepted")
	ok(view.enqueue_batch(11, [_event(0, &"activation_started")]), "second accepted")
	ok(not view.enqueue_batch(10, [_event(0, &"activation_started")]), "duplicate rejected")
	await view.queue_idle
	eq(completed, [10, 11], "FIFO completion")
	ok(not view.is_queue_busy(), "queue idle")
	view.queue_free()


func test_unknown_event_times_out_and_unlocks() -> void:
	var view = BattleViewScene.instantiate()
	runner.add_child(view)
	view.event_timeout_seconds = 0.01
	var locks: Array[bool] = []
	view.input_lock_changed.connect(func(value): locks.append(value))
	view.enqueue_batch(12, [_event(0, &"unknown_cosmetic")])
	await view.queue_idle
	eq(locks, [true, false], "lock always released")
	view.queue_free()


func _event(sequence: int, type: StringName) -> BattleEvent:
	return BattleEvent.from_dict({"sequence": sequence, "type": type, "actor_id": &"hero-1",
		"target_ids": [], "from_cell": Vector2i.ZERO, "to_cell": Vector2i.ZERO,
		"amount": 0, "ability": &"", "payload": {}})
```

- [ ] **Step 2: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_view
```

Expected: nonzero exit code because the scene is absent.

- [ ] **Step 3: Create BattleView scene and queue implementation**

Scene tree:

```text
BattleView (Node3D) [battle_view.gd]
├── Arena (arena.tscn)
├── Units (Node3D)
├── Projectiles (Node3D)
└── Effects (Node3D)
```

Implement the queue core exactly once in `battle_view.gd`:

```gdscript
signal batch_started(batch_id: int)
signal event_finished(batch_id: int, sequence: int)
signal batch_finished(batch_id: int)
signal queue_idle
signal input_lock_changed(locked: bool)

@export var event_timeout_seconds := 1.25
var _pending: Array[Dictionary] = []
var _seen_batches: Dictionary = {}
var _playing := false
var _instant := false
var _models: Dictionary = {}


func enqueue_batch(batch_id: int, events: Array) -> bool:
	if _seen_batches.has(batch_id):
		return false
	_seen_batches[batch_id] = true
	var copied: Array[BattleEvent] = []
	for source in events:
		var event: BattleEvent = source if source is BattleEvent else BattleEvent.from_dict(source)
		if not event.is_valid():
			return false
		copied.append(BattleEvent.from_dict(event.to_dict()))
	copied.sort_custom(func(a, b): return a.sequence() < b.sequence())
	_pending.append({"id": batch_id, "events": copied})
	if not _playing:
		_drain.call_deferred()
	return true


func _drain() -> void:
	if _playing:
		return
	_playing = true
	input_lock_changed.emit(true)
	while not _pending.is_empty():
		var batch: Dictionary = _pending.pop_front()
		batch_started.emit(batch.id)
		for event: BattleEvent in batch.events:
			await _play_with_timeout(event)
			event_finished.emit(batch.id, event.sequence())
		batch_finished.emit(batch.id)
	_playing = false
	input_lock_changed.emit(false)
	queue_idle.emit()


func _play_with_timeout(event: BattleEvent) -> void:
	if _instant:
		_apply_final_state(event)
		await get_tree().process_frame
		return
	var completed := false
	_play_event(event, func(): completed = true)
	var timeout := get_tree().create_timer(event_timeout_seconds)
	while not completed and timeout.time_left > 0.0:
		await get_tree().process_frame
	if not completed:
		_apply_final_state(event)


func set_instant_playback(enabled: bool) -> void:
	_instant = enabled


func is_queue_busy() -> bool:
	return _playing or not _pending.is_empty()
```

`_play_event()` must dispatch only visual operations for `activation_started`, `move`, `attack`, `damage`, `status_applied`, `death`, and `battle_finished`. Unknown types intentionally wait for timeout. `_apply_final_state()` snaps model transform/visibility/status using event values; it never calls `BattleEngine`.

- [ ] **Step 4: Add snapshot reconciliation test and verify GREEN**

Add a test that initializes one unit snapshot, enqueues a move to `(2, 1)`, drains in instant mode, and asserts the hero's world position equals `%GridView.grid_to_world(Vector2i(2, 1))`. Register and run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_view
```

Expected: exit code `0`, three queue tests pass, lock sequence is exactly `[true, false]`.

- [ ] **Step 5: Run parser/import verification**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --editor --path "C:\Users\User\Downloads\tiny-legion" --quit
```

Expected: exit `0`; no invalid scene, cyclic dependency, or parser error.

- [ ] **Step 6: Commit**

```powershell
git add scenes/world/battle_view.tscn scripts/presentation/battle_view.gd tests/presentation/test_battle_view.gd tests/test_runner.gd
git commit -m "feat: serialize battle presentation events"
```

---

### Task 6: BattleCoordinator Command and Batch Handshake

**Files:**
- Create: `scripts/presentation/battle_coordinator.gd`
- Create: `tests/presentation/test_battle_coordinator.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes prerequisite `BattleEngine` contract and Task 5 `BattleView` contract.
- Produces `bind(engine, view)`, `begin_next_activation()`, `request_move(destination)`, `request_attack(target_id)`, `request_end_turn()`, `cancel_selection()`, signals `player_controls_changed(enabled)`, `command_rejected(reason_key)`, and `selection_changed(mode)`.
- Invariant: coordinator calls `engine.advance()` only to begin/continue activations and only when no visual batch is active. Move and attack batch completion returns control to the same active unit; only End Turn or an AI activation continues to the next activation. Successful command `events` are copied into one presentation batch; rapid repeat commands are rejected while locked; coordinator contains no legality calculations.

- [ ] **Step 1: Write RED handshake test with fakes**

Create fakes inside `test_battle_coordinator.gd`: a fake engine records calls and emits prerequisite signals; a fake view records enqueued batches and emits `batch_finished`. Assert:

```gdscript
func test_move_waits_for_batch_before_advance() -> void:
	var engine := FakeEngine.new()
	var view := FakeView.new()
	var coordinator := BattleCoordinator.new()
	coordinator.bind(engine, view)
	engine.active_id = &"hero-1"
	engine.command_result = {"ok": true, "reason": &"", "events": [_event_dict()]}
	ok(coordinator.request_move(Vector2i(1, 0)), "accepted command")
	eq(engine.advance_calls, 0, "does not advance before visuals")
	eq(view.enqueued_ids, [1], "returned events passed to view")
	view.batch_finished.emit(1)
	eq(engine.advance_calls, 0, "move keeps the same activation")
```

The fake `player_move` must record `unit_id` and destination and return
`command_result`; it must not implement movement rules. Add tests for an empty
successful move event array (unlock immediately, but deferred), a rejected
result, End Turn continuing only after its batch, a player activation returned
by `advance()` unlocking without another advance, and an enemy activation result
continuing only after its visual batch.

- [ ] **Step 2: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_coordinator
```

Expected: nonzero exit because `battle_coordinator.gd` does not exist.

- [ ] **Step 3: Implement the coordinator state machine**

```gdscript
class_name BattleCoordinator
extends Node

signal player_controls_changed(enabled: bool)
signal command_rejected(reason_key: StringName)
signal selection_changed(mode: StringName)

var _engine: Node
var _view: Node
var _locked := true
var _pending_batch := -1
var _next_batch_id := 1
var _advance_after_batch := false


func bind(engine: Node, view: Node) -> void:
	_engine = engine
	_view = view
	_view.batch_finished.connect(_on_batch_finished)
	_view.input_lock_changed.connect(_on_view_lock_changed)


func begin_next_activation() -> void:
	if _locked or _view.is_queue_busy():
		return
	_locked = true
	var result: Dictionary = _engine.advance()
	_present_result(result, _engine.get_state() != _engine.State.AWAITING_PLAYER)


func request_move(destination: Vector2i) -> bool:
	if _locked:
		return false
	return _accept(_engine.player_move(_engine.get_active_unit().instance_id, destination), false)


func request_attack(target_id: StringName) -> bool:
	if _locked:
		return false
	return _accept(_engine.player_attack(_engine.get_active_unit().instance_id, target_id), false)


func request_end_turn() -> bool:
	if _locked:
		return false
	return _accept(_engine.player_end_turn(_engine.get_active_unit().instance_id), true)


func cancel_selection() -> void:
	selection_changed.emit(&"none")


func _accept(result: Dictionary, continue_activation_flow: bool) -> bool:
	if not result.get("ok", false):
		command_rejected.emit(StringName(result.get("reason", "error.command_rejected")))
		return false
	_locked = true
	player_controls_changed.emit(false)
	_present_result(result, continue_activation_flow)
	return true


func _present_result(result: Dictionary, continue_activation_flow: bool) -> void:
	var events: Array = result.get("events", [])
	if events.is_empty():
		_finish_without_batch.call_deferred(continue_activation_flow)
		return
	_advance_after_batch = continue_activation_flow
	_pending_batch = _next_batch_id
	_next_batch_id += 1
	_view.enqueue_batch(_pending_batch, events)


func _finish_without_batch(continue_activation_flow: bool) -> void:
	_locked = false
	player_controls_changed.emit(true)
	if continue_activation_flow:
		begin_next_activation.call_deferred()


func _on_batch_finished(batch_id: int) -> void:
	if batch_id != _pending_batch:
		return
	_pending_batch = -1
	var should_advance := _advance_after_batch
	_advance_after_batch = false
	_locked = false
	player_controls_changed.emit(true)
	if should_advance:
		begin_next_activation.call_deferred()


func _on_view_lock_changed(locked: bool) -> void:
	if locked:
		_locked = true
		player_controls_changed.emit(false)
```

- [ ] **Step 4: Add rapid-click and rejection tests; verify GREEN**

Assert a second request before completion makes no engine call, and a rejected command emits the exact engine `reason_key` without enqueuing a batch. Register and run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_coordinator
```

Expected: exit `0`; handshake, rapid-click, and rejection tests all pass.

- [ ] **Step 5: Commit**

```powershell
git add scripts/presentation/battle_coordinator.gd tests/presentation/test_battle_coordinator.gd tests/test_runner.gd
git commit -m "feat: coordinate battle commands and presentation"
```

---

### Task 7: Pixel Arcade Theme and Persistent AppShell

**Files:**
- Create: `assets/ui/pixel_arcade_theme.tres`
- Create: `scenes/ui/components/stat_chip.tscn`
- Create: `scenes/ui/app_shell.tscn`
- Create: `scripts/ui/app_shell.gd`
- Create: `tests/ui/test_app_shell.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes `GameState.get_snapshot()`, localization, settings, and a phase-to-`PackedScene` map supplied by `main.gd`.
- Produces `show_phase(phase, context)`, `show_message(key, replacements)`, `set_primary_action(control)`, `open_settings()`, and `%PhaseHost`.
- Invariant: shell renders state only, translates keys at render time, and restores keyboard focus after modal close.

- [ ] **Step 1: Write RED shell contract/focus test**

Instantiate `app_shell.tscn`; assert unique nodes `HpChip`, `CoinChip`, `WaveChip`, `LocaleButton`, `SettingsButton`, `PhaseHost`, `ContextHint`, `StatusMessage`, and `ModalLayer`. Call `show_phase()` with a fixture screen whose first button has metadata `initial_focus=true`; after one frame assert `get_viewport().gui_get_focus_owner()` is that button.

- [ ] **Step 2: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_app_shell
```

Expected: nonzero exit because `app_shell.tscn` is absent.

- [ ] **Step 3: Create the theme resource**

Define in `pixel_arcade_theme.tres`:

```text
Theme colors: font_color=#F7F1FF, font_disabled_color=#817596,
font_focus_color=#FFD84A, font_hover_color=#FFFFFF
Button normal: #241342, 4 px border #57338B, 6 px hard shadow offset
Button hover: #34205B, border #28D7E5
Button pressed: #18102D, border #FF4F9A
Button focus: 4 px yellow outline
Panel: #160C2B, 4 px border #4C2B78, 8 px hard shadow
Minimum Button height: 48 px; default font size: 18; title size: 28
```

Use `StyleBoxFlat` subresources with `corner_radius_* = 0`; do not use blur or rounded-card styling.

- [ ] **Step 4: Create AppShell structure and rendering**

```text
AppShell (Control) [theme=pixel_arcade_theme.tres, app_shell.gd]
├── Background (ColorRect)
├── SafeArea (MarginContainer)
│   └── Layout (VBoxContainer)
│       ├── HeaderPanel (PanelContainer)
│       │   └── HeaderRow (HBoxContainer)
│       │       ├── HpChip
│       │       ├── CoinChip
│       │       ├── WaveChip
│       │       ├── Spacer
│       │       ├── LocaleButton
│       │       └── SettingsButton
│       ├── PhaseHost (Control)
│       └── FooterPanel (PanelContainer)
│           └── FooterRow (HBoxContainer)
│               ├── ContextHint
│               ├── StatusMessage
│               └── PrimaryActionHost
├── NotificationLayer (Control)
└── ModalLayer (Control)
```

`show_phase()` must free the prior phase, instantiate the supplied packed scene, pass a deep-copied context through `render(context)`, and focus the first node in group `initial_focus` after one frame. `render_header(snapshot)` formats through localization keys such as `hud.hp`, never hard-coded labels.

- [ ] **Step 5: Verify GREEN and 1280x720 minimum sizes**

Extend the test to set viewport size `1280x720`, assert the phase host has positive size and all header chips fit inside `SafeArea`. Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_app_shell
```

Expected: exit `0`; scene contract, focus, and minimum-size tests pass.

- [ ] **Step 6: Commit**

```powershell
git add assets/ui/pixel_arcade_theme.tres scenes/ui/components/stat_chip.tscn scenes/ui/app_shell.tscn scripts/ui/app_shell.gd tests/ui/test_app_shell.gd tests/test_runner.gd
git commit -m "feat: add pixel arcade application shell"
```

---

### Task 8: Placement and Battle Screens with Buttons-First Input

**Files:**
- Create: `scenes/ui/components/bench_unit.tscn`
- Create: `scenes/ui/components/initiative_item.tscn`
- Create: `scenes/ui/components/action_log_item.tscn`
- Create: `scenes/ui/phases/placement_screen.tscn`
- Create: `scripts/ui/phases/placement_screen.gd`
- Create: `scenes/ui/phases/battle_screen.tscn`
- Create: `scripts/ui/phases/battle_screen.gd`
- Create: `tests/ui/test_placement_screen.gd`
- Create: `tests/ui/test_battle_screen.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Placement consumes board/roster snapshots and emits `place_requested(unit_id, cell)`, `move_requested(unit_id, cell)`, `remove_requested(unit_id)`, `auto_place_requested`, and `start_battle_requested`.
- Battle consumes engine snapshots/coordinator state and emits `move_mode_requested`, `attack_mode_requested`, `cancel_requested`, and `end_turn_requested`; it calls coordinator only through wiring supplied by `main.gd`.
- Invariant: no screen calculates legal cells, targets, deployment count, damage, rewards, or next phase.

- [ ] **Step 1: Write RED intent-only placement tests**

Instantiate placement with a snapshot containing two bench units and zero deployed. Assert Start Battle is disabled from snapshot `can_start=false`; press Auto Place and assert only `auto_place_requested` emits. Render a second snapshot with `deployed_count=1`, `can_start=true`; assert Start Battle becomes enabled and emits `start_battle_requested` once.

- [ ] **Step 2: Write RED buttons-first battle tests**

Render battle state with `controls_enabled=true`, `can_move=true`, `can_attack=true`. Assert `MoveButton`, `AttackButton`, `CancelButton`, and `EndTurnButton` are keyboard-focusable. Press Move and assert `move_mode_requested`; render `mode="move"` and assert the footer/help key is `battle.hint.choose_move` and movement indicator contains both text/icon metadata `footprint`.

- [ ] **Step 3: Run RED suites**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_placement_screen
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_screen
```

Expected: both commands exit nonzero because scenes are absent.

- [ ] **Step 4: Implement Placement screen**

Scene structure:

```text
PlacementScreen (Control)
├── SidePanel (PanelContainer)
│   ├── Title
│   ├── DeployedCounter
│   ├── BenchList
│   ├── RemoveButton
│   └── AutoPlaceButton
├── ArenaInstruction (Label)
└── StartBattleButton
```

`render(snapshot)` must rebuild bench components from copied values, display `placement.count` with `{current, max}`, set `StartBattleButton.disabled = not snapshot.can_start`, and set initial focus to the first bench unit or Auto Place when bench is empty. Cell choices come from GridView selection plus BoardManager responses, not local bounds checks.

- [ ] **Step 5: Implement Battle screen**

Scene structure:

```text
BattleScreen (Control)
├── InitiativePanel
│   └── InitiativeList
├── ActiveUnitPanel
│   ├── ActiveName
│   ├── ActiveHp
│   └── StatusIcons
├── ActionLogPanel
│   └── ActionLog
└── ActionBar
    ├── MoveButton
    ├── AttackButton
    ├── CancelButton
    └── EndTurnButton
```

`render(snapshot)` uses booleans `controls_enabled`, `can_move`, and `can_attack` supplied by coordinator/engine snapshots. `_unhandled_input()` maps `battle_move`, `battle_attack`, `ui_cancel`, and `battle_end_turn` to the same button handlers; it must call `get_viewport().set_input_as_handled()` only when an enabled action is submitted.

- [ ] **Step 6: Verify GREEN and no local rules**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_placement_screen
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_screen
```

Expected: both exit `0`; intent signals fire once; disabled states follow fixture snapshots. Search:

```powershell
rg -n "damage|range|coin|reward|PLAYER_COLS|MAX_ROUNDS" scripts/ui scripts/presentation
```

Expected: no gameplay calculation in screen/view files; matches are limited to localized display field names or comments documenting prohibition.

- [ ] **Step 7: Commit**

```powershell
git add scenes/ui/components/bench_unit.tscn scenes/ui/components/initiative_item.tscn scenes/ui/components/action_log_item.tscn scenes/ui/phases/placement_screen.tscn scripts/ui/phases/placement_screen.gd scenes/ui/phases/battle_screen.tscn scripts/ui/phases/battle_screen.gd tests/ui/test_placement_screen.gd tests/ui/test_battle_screen.gd tests/test_runner.gd
git commit -m "feat: add placement and tactical battle screens"
```

---

### Task 9: Menu, Draft, Reward, End Screens, Localization, and Settings

**Files:**
- Create: `scenes/ui/components/card_offer.tscn`
- Create: `scenes/ui/phases/menu_screen.tscn`
- Create: `scripts/ui/phases/menu_screen.gd`
- Create: `scenes/ui/phases/draft_screen.tscn`
- Create: `scripts/ui/phases/draft_screen.gd`
- Create: `scenes/ui/phases/reward_screen.tscn`
- Create: `scripts/ui/phases/reward_screen.gd`
- Create: `scenes/ui/phases/run_end_screen.tscn`
- Create: `scripts/ui/phases/run_end_screen.gd`
- Create: `scenes/ui/modals/settings_dialog.tscn`
- Create: `scripts/ui/modals/settings_dialog.gd`
- Create: `tests/ui/test_phase_screens.gd`
- Create: `tests/ui/test_accessibility.gd`
- Modify: foundation localization table and `tests/test_runner.gd`

**Interfaces:**
- Menu emits `new_run_requested`, `continue_requested`, `settings_requested`, `credits_requested`, and `exit_requested`.
- Draft emits `buy_requested(slot_index)`, `reroll_requested`, and `placement_requested`.
- Reward emits `continue_requested` once; RunEnd emits `play_again_requested` and `menu_requested`.
- Settings emits `setting_changed(key, value)` and `closed`; it does not write files directly.
- Invariant: visible strings are localization keys, and screens render outcomes supplied by state systems without applying them.

- [ ] **Step 1: Write RED phase and localization-key tests**

Instantiate every scene and assert exact initial focus: Menu `NewGameButton`, Draft first enabled offer or `ContinueButton`, Reward `ContinueButton`, RunEnd `PlayAgainButton`, Settings `LocaleOption`. Assert Continue in Menu mirrors fixture `has_valid_save`. Press Reward Continue twice rapidly and assert one signal due to immediate button disable.

- [ ] **Step 2: Write RED accessibility test**

Traverse every visible `Button`, `OptionButton`, and `HSlider`; assert it has non-empty `tooltip_text` or accessible description metadata, `focus_mode == Control.FOCUS_ALL`, and visible focus style from the shared theme. Assert status icons have metadata `semantic_shape`, not color alone.

- [ ] **Step 3: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_phase_screens
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_accessibility
```

Expected: nonzero exits because scenes are absent.

- [ ] **Step 4: Build all four phase screens and settings modal**

Use these exact primary controls:

```text
Menu: NewGameButton, ContinueButton, SettingsButton, CreditsButton, ExitButton
Draft: OfferList (five CardOffer instances), DetailPanel, BenchList, RerollButton, ContinueButton
Reward: ResultTitle, HpDelta, CoinDelta, ArmySummary, ContinueButton
RunEnd: ResultTitle, RunStats, PlayAgainButton, MenuButton
Settings: LocaleOption, MasterSlider, MusicSlider, SfxSlider,
          ReducedMotionCheck, HighContrastCheck, UiScaleOption, CloseButton
```

Every `_on_*_pressed` emits one intent signal. `settings_dialog.gd` stores the opener `Control`, grabs focus on open, and restores opener focus after close. UI scale options are exactly `1.0`, `1.15`, and `1.3`.

- [ ] **Step 5: Add exact localization keys in Indonesian and English**

Add matching entries for:

```text
app.title, menu.new_game, menu.continue, menu.settings, menu.credits, menu.exit,
menu.confirm_new_run, hud.hp, hud.coins, hud.wave, draft.title, draft.buy,
draft.reroll, draft.continue, draft.bench, draft.merge_progress,
placement.title, placement.count, placement.auto_place, placement.remove,
placement.start_battle, battle.move, battle.attack, battle.cancel,
battle.end_turn, battle.hint.choose_move, battle.hint.choose_target,
battle.status.freeze, battle.status.poison, reward.win, reward.loss,
reward.draw, reward.continue, end.win, end.game_over, end.play_again,
end.menu, settings.title, settings.locale, settings.master_volume,
settings.music_volume, settings.sfx_volume, settings.reduced_motion,
settings.high_contrast, settings.ui_scale, settings.close,
error.command_rejected, error.save_corrupt, error.model_fallback
```

Use the prerequisite localization parity test to require exact key equality between `id` and `en`.

- [ ] **Step 6: Verify GREEN in both locales**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_phase_screens
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_accessibility
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_localization
```

Expected: all commands exit `0`; no missing-key marker appears; every phase has a focus owner after one frame in both locales.

- [ ] **Step 7: Commit**

```powershell
git add scenes/ui/components/card_offer.tscn scenes/ui/phases scenes/ui/modals scripts/ui/phases scripts/ui/modals tests/ui/test_phase_screens.gd tests/ui/test_accessibility.gd tests/test_runner.gd
git add localization
git commit -m "feat: add localized run phase interfaces"
```

If the foundation plan stores translations outside `localization/`, replace only the second `git add` with that exact established path.

---

### Task 10: Eight Hero Configs, Status Effects, Projectile, and Campus Buildings

**Files:**
- Modify: `data/hero_visuals.json`
- Create: `scenes/world/effects/projectile.tscn`
- Create: `scripts/presentation/projectile_view.gd`
- Create: `scenes/world/buildings/campus_building.tscn`
- Create: `scripts/presentation/campus_building.gd`
- Create: `scenes/world/buildings/hukum.tscn`
- Create: `scenes/world/buildings/fti.tscn`
- Create: `scenes/world/buildings/studi_islam.tscn`
- Create: `scenes/world/buildings/fisip.tscn`
- Modify: `scenes/world/arena.tscn`
- Modify: `scripts/presentation/hero_view.gd`
- Modify: `scripts/presentation/battle_view.gd`
- Create: `tests/presentation/test_hero_visuals.gd`
- Modify: `tests/presentation/test_arena_scene.gd`, `tests/presentation/test_battle_view.gd`, and `tests/test_runner.gd`

**Interfaces:**
- Visual repository produces a config for each card ID: `drone`, `bot`, `sniper`, `blade`, `guard`, `artillery`, `titan`, `bomber`.
- Projectile produces `launch(from, to, style, sequence)` and signal `finished(sequence)`.
- Campus building produces `configure(official_name, palette, silhouette) -> Error`.
- Invariant: config controls cosmetics only; attack range, damage, ability application, and status duration remain engine-owned.

- [ ] **Step 1: Write RED eight-config/silhouette test**

Load the repository and assert every required ID returns a valid config. Build each HeroView and collect silhouette key `(body_shape, head_shape, weapon_shape, body_scale)`; assert all eight keys are unique. Assert `attack_style` is one of `melee`, `projectile`, and `lob`, and `ability_effect` is one of `none`, `freeze`, `poison`, `taunt`, and `splash`.

- [ ] **Step 2: Write RED projectile/status/building tests**

In instant mode, launch projectile sequence 9 and assert deferred `finished(9)`. Configure hero freeze and poison statuses and assert both use different `semantic_shape` metadata. Instantiate arena and assert each campus anchor has exactly one building child with official display name.

- [ ] **Step 3: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_hero_visuals
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_view
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_arena_scene
```

Expected: nonzero results for missing seven configs, projectile scene, and building instances.

- [ ] **Step 4: Complete the eight visual records**

Use these exact visual identities in `hero_visuals.json`:

```json
{
  "drone": {"body_shape":"sphere","head_shape":"visor","weapon_shape":"arc","body_scale":[0.72,0.55,0.72],"attack_style":"projectile","ability_effect":"freeze","primary":"#2BD9E8","secondary":"#28306E","accent":"#F5F7FF"},
  "bot": {"body_shape":"box","head_shape":"sphere","weapon_shape":"blaster","body_scale":[0.8,1.0,0.55],"attack_style":"melee","ability_effect":"none","primary":"#7048E8","secondary":"#26D9E8","accent":"#FFD84A"},
  "sniper": {"body_shape":"capsule","head_shape":"visor","weapon_shape":"rifle","body_scale":[0.55,1.05,0.5],"attack_style":"projectile","ability_effect":"poison","primary":"#4A5A83","secondary":"#8BE36B","accent":"#FF4F9A"},
  "blade": {"body_shape":"wedge","head_shape":"crest","weapon_shape":"blade","body_scale":[0.62,0.92,0.5],"attack_style":"melee","ability_effect":"none","primary":"#E94E9B","secondary":"#3D1E67","accent":"#28D7E5"},
  "guard": {"body_shape":"box","head_shape":"flat","weapon_shape":"shield","body_scale":[1.0,0.92,0.7],"attack_style":"melee","ability_effect":"taunt","primary":"#3753A4","secondary":"#B7C5FF","accent":"#FFD84A"},
  "artillery": {"body_shape":"cylinder","head_shape":"dome","weapon_shape":"cannon","body_scale":[0.88,0.78,0.88],"attack_style":"lob","ability_effect":"splash","primary":"#6D3A91","secondary":"#FF8A4C","accent":"#FFE65A"},
  "titan": {"body_shape":"box","head_shape":"dome","weapon_shape":"fists","body_scale":[1.18,1.22,0.82],"attack_style":"melee","ability_effect":"taunt","primary":"#313747","secondary":"#8B94A8","accent":"#28D7E5"},
  "bomber": {"body_shape":"sphere","head_shape":"crest","weapon_shape":"bomb_rack","body_scale":[0.96,0.86,0.96],"attack_style":"lob","ability_effect":"splash","primary":"#922E65","secondary":"#FF4F9A","accent":"#FFD84A"}
}
```

Retain the `_fallback` record created in Task 4. Add any missing required `head_scale` as `[0.58,0.42,0.58]` during repository normalization, not as gameplay data.

- [ ] **Step 5: Implement projectile, statuses, and four primitive buildings**

Projectile uses a `MeshInstance3D` and Tween; instant mode snaps to destination and emits deferred completion. Freeze uses a cyan diamond/ice-ring marker; poison uses three green bubbles/hex marker. Buildings share `campus_building.gd` but each `.tscn` has a distinct primitive silhouette: Hukum columns, FTI stepped technology blocks, Studi Islam dome/minaret, FISIP wide civic facade. Labels are `Label3D`, billboard disabled, with official names `Hukum`, `FTI`, `Studi Islam`, and `FISIP`.

- [ ] **Step 6: Instance buildings at exact anchors and verify GREEN**

Instance each building as the sole child of its Task 3 anchor. Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_hero_visuals
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_battle_view
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_arena_scene
```

Expected: exit `0`; eight unique silhouette keys, projectile completion, two status shapes, and all four building assertions pass.

- [ ] **Step 7: Commit**

```powershell
git add data/hero_visuals.json scenes/world/effects scripts/presentation/projectile_view.gd scenes/world/buildings scripts/presentation/campus_building.gd scenes/world/arena.tscn scripts/presentation/hero_view.gd scripts/presentation/battle_view.gd tests/presentation tests/test_runner.gd
git commit -m "feat: complete heroes effects and campus arena"
```

---

### Task 11: Main Composition, Settings Application, Deterministic Phase Integration, and Visual QA

**Files:**
- Modify: `main.tscn`
- Modify: `main.gd`
- Modify: `project.godot`
- Create: `tests/integration/test_presentation_phase_flow.gd`
- Create: `docs/qa/2-5d-visual-checklist.md`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes all prerequisite state managers plus Tasks 2-10 presentation contracts.
- Produces a complete direct-3D/CanvasLayer application composition and deterministic integration test fixture.
- Invariant: `main.gd` routes phase/intents and requests manager operations; it never reproduces legality, economy, reward, AI, save, or merge rules.

- [ ] **Step 1: Write RED composition and phase-flow test**

The integration suite loads `main.tscn` with deterministic fixture repositories, sets BattleView instant mode, and drives public UI signals:

```gdscript
func test_menu_to_reward_keeps_engine_authoritative() -> void:
	var app = preload("res://main.tscn").instantiate()
	runner.add_child(app)
	app.enable_test_mode(12345)
	await runner.process_frame
	app.get_node("UIRoot/AppShell/PhaseHost/MenuScreen").new_run_requested.emit()
	await _wait_phase(app, GameState.PHASE_DRAFT)
	app.submit_test_purchase(0)
	app.request_placement_phase()
	await _wait_phase(app, GameState.PHASE_PLACEMENT)
	app.submit_test_auto_place()
	app.request_battle_start()
	await _wait_phase(app, GameState.PHASE_BATTLE)
	await app.run_deterministic_battle_commands()
	await _wait_phase(app, GameState.PHASE_REWARD)
	eq(GameState.get_snapshot().wave, 1, "reward does not advance until continue")
	ok(not app.get_node("WorldRoot/BattleView").is_queue_busy(), "visual queue drained")
	app.queue_free()
```

Test-only helpers may sequence fixture commands but must call the same public coordinator/manager methods as UI. They may not set HP, position, coins, winner, or phase directly.

- [ ] **Step 2: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_presentation_phase_flow
```

Expected: nonzero exit because main composition and helpers are not wired.

- [ ] **Step 3: Compose the direct world and CanvasLayer shell**

Replace `main.tscn` with this structure:

```text
Main (Node) [main.gd]
├── WorldRoot (Node3D)
│   └── BattleView (battle_view.tscn)
├── BattleCoordinator (Node) [battle_coordinator.gd]
├── UIRoot (CanvasLayer)
│   └── AppShell (app_shell.tscn)
└── TransitionLayer (CanvasLayer, layer=20)
    └── FadeRect (ColorRect)
```

`main.gd::_ready()` creates the `BattleEngine`, `BoardManager`, and `ShopManager`
service instances, binds the coordinator to the engine and `BattleView`, connects
screen intent signals, renders `GameState.get_snapshot()`, and calls
`_show_phase(GameState.current.checkpoint_phase)`. `_show_phase()` controls
BattleView visibility: visible only for Placement and Battle. Checkpoints are
requested through the `GameState` methods established by the foundation plan;
`AppCoordinator` performs the actual save.

- [ ] **Step 4: Apply settings without changing queue semantics**

After `SettingsStore.settings_loaded` or `settings_saved`, apply:

```gdscript
func _apply_settings(snapshot: Dictionary) -> void:
	$WorldRoot/BattleView.set_reduced_motion(bool(snapshot.reduced_motion))
	$UIRoot/AppShell.set_high_contrast(bool(snapshot.high_contrast))
	$UIRoot/AppShell.set_ui_scale(float(snapshot.ui_scale))
```

The foundation settings schema initially contains locale and volume. Extend
`SettingsStore.DEFAULT_SETTINGS` in this task with `reduced_motion=false`,
`high_contrast=false`, and `ui_scale=1.0`, then extend its existing validation
tests to allow only UI scales `1.0`, `1.15`, and `1.3`. Reduced motion changes
animation duration, not event order or completion. High contrast changes theme
overrides, not semantic colors/labels. Locale change rerenders the current phase
from its last copied snapshot.

- [ ] **Step 5: Add exact keyboard actions and display settings**

Modify `project.godot` to retain `1280x720`, add stretch mode `canvas_items`, and define `battle_move`, `battle_attack`, `battle_end_turn`, and `toggle_settings`. Bind defaults `M`, `A`, `E`, and `Escape`; retain standard `ui_*` actions. Do not bind destructive new-run or purchase actions to global shortcuts.

- [ ] **Step 6: Add deterministic end-state integration cases**

Add tests that use headless-plan fixtures to cover:

1. Menu -> Draft -> Placement -> Battle -> Reward -> Draft.
2. Wave 10 win -> Win screen, with no Draft transition.
3. HP 10 loss/draw -> Game Over screen.
4. Close/reload during Battle -> restored pre-battle Placement snapshot.
5. Two rapid reward Continue presses -> one reward completion/phase transition.
6. Every batch leaves input unlocked or transitions to a noninteractive phase.

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd -- --suite=test_presentation_phase_flow
```

Expected: exit `0`, six integration tests pass.

- [ ] **Step 7: Create the manual visual QA checklist**

Create `docs/qa/2-5d-visual-checklist.md` with checkboxes for every combination below:

```text
Viewports: 1280x720, 1600x900, 1920x1080, 1024x768
Locales: id, en
Input: mouse-only, keyboard-only
Accessibility: default, reduced motion, high contrast, UI scale 1.3
Battle visuals: move footprints, target crosshairs, active chevron, focus outline,
freeze icon, poison icon, projectile, hit, death, fallback token, timeout recovery
Arena: all 32 cells visible; units/markers unobscured; Hukum north; FTI south;
Studi Islam east; FISIP west; official labels legible
Heroes: eight distinct silhouettes at levels 1, 2, 3; no model overlaps neighboring cells
Phases: Menu, Draft, Placement, Battle, Reward, Win, Game Over, Settings modal
Text: no clipping, missing keys, raw localization keys, or unreadable disabled labels
```

For each row require `Pass/Fail`, viewport, locale, input, screenshot path, and issue ID. This is a rendered/manual gate because headless tests cannot prove readability or silhouette quality.

- [ ] **Step 8: Run complete verification**

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --version
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --editor --path "C:\Users\User\Downloads\tiny-legion" --quit
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" -s res://tests/test_runner.gd
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --quit-after 120
```

Expected:

```text
4.7.2.stable.official.ed1daf0bf
editor import exit code 0 with no parser/resource errors
all registered tests passed, exit code 0
main-scene smoke run exits 0 with no runtime errors
```

Then run visible QA:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --path "C:\Users\User\Downloads\tiny-legion"
```

Expected: complete the checklist with no unresolved critical/high issue and no dead-end across a deterministic ten-wave run.

- [ ] **Step 9: Commit**

```powershell
git add main.tscn main.gd project.godot tests/integration/test_presentation_phase_flow.gd tests/test_runner.gd docs/qa/2-5d-visual-checklist.md
git commit -m "feat: integrate complete 2.5d tactical presentation"
```

---

## Dependency and Execution Order

1. Complete the foundation plan, including a parsing project, test runner, localization/settings/save managers, and phase state.
2. Complete the headless gameplay plan, including tactical commands, immutable snapshot values, deterministic fixtures, and all core tests.
3. Execute Tasks 1-3 to establish the DTO, mapping, and arena contract.
4. Execute Tasks 4-6 to deliver the one-hero playable battle slice and reliable engine/view handshake.
5. Execute Tasks 7-9 to deliver the shared shell and all phase interfaces.
6. Execute Task 10 for visual breadth only after the one-hero slice passes.
7. Execute Task 11 for full integration and rendered QA.

Tasks 1-6 are the critical presentation seam. Do not start eight-hero polish or campus decoration while batch timeout recovery, duplicate rejection, or input locking is failing.

## Self-Review

**Spec coverage:**

- Direct `Node3D` arena and fixed camera: Tasks 2-3 and 11.
- Four campus buildings at official directions: Tasks 3 and 10.
- Modular primitive hero, minimum animation entry points, and fallback: Tasks 4 and 10.
- Immutable structured events and presentation-only state: Tasks 1 and 5.
- FIFO queue, input lock, timeout, fallback completion, and duplicate protection: Task 5.
- Engine/view completion handshake: Task 6.
- Pixel Arcade shell and colors: Task 7.
- Placement and buttons-first tactical battle UI: Task 8.
- Menu, Draft, Reward, Win/Game Over, and Settings: Task 9.
- Indonesian/English localization and matching keys: Task 9.
- Keyboard focus, non-color indicators, reduced motion, contrast, and UI scale: Tasks 2, 7-9, and 11.
- Eight distinct hero visual configurations, statuses, and projectiles: Task 10.
- Deterministic phase integrations, battle restart checkpoint, and manual visual QA: Task 11.
- No duplicated gameplay rules: global constraints, prerequisite contracts, Tasks 5-6, Task 8 search gate, and Task 11 integration contract.

**Type consistency:** `BattleEvent` accessors are used by `BattleView`; `BattleView.enqueue_batch(batch_id, events) -> bool` is used by `BattleCoordinator`; `batch_finished(batch_id)` gates `BattleEngine.advance_activation()`; screens emit intents and receive copied snapshots. `Vector2i` is the only logical position type and `GridView` is the only grid-to-world mapper.

**Headless boundary:** DTO validation, mapping, scene contracts, queue order, timeout recovery, coordinator sequencing, focus, localization parity, and deterministic phase flow are automated. Camera composition, material appearance, text clipping, building occlusion, silhouette quality, perceived motion, and final Windows rendering remain explicit manual checks in `docs/qa/2-5d-visual-checklist.md`.

**Scope check:** Gameplay rules, persistence implementation, economy, merge behavior, AI, battle legality, reward calculation, and phase transition validation remain owned by the two preceding plans. This plan adds presentation adapters and tests their boundaries rather than implementing parallel rules.
