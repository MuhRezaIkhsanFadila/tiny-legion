# Arcade Command Center UI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the prototype presentation on every playable screen with a consistent, responsive Arcade Command Center interface while preserving the current gameplay, autosave, localization, and robot-token behavior.

**Architecture:** Add one presentation-only `ArcadeBackdrop` custom control and centralize reusable visual construction in `main.gd` helpers. Existing phase render methods continue to consume the same state, but use responsive containers, shared panel/card styles, and compact arena chrome. `RobotToken` remains a passive `Control`; no gameplay rule moves into presentation code.

**Tech Stack:** Godot 4.7.2, typed GDScript, procedural `Control` drawing, `StyleBoxFlat`, container-based responsive UI, existing dependency-free smoke runner.

## Global Constraints

- Source of truth: `docs/superpowers/specs/2026-10-13-arcade-command-center-ui-design.md`.
- Preserve all current gameplay, save, localization, wave, shop, placement, and battle behavior.
- Base viewport is 1280x720; also remain usable at 1366x768 and 1920x1080.
- Do not add external fonts, addons, models, or shader dependencies.
- Use the approved palette: dark navy-purple surfaces, cyan movement, pink enemy/target, gold active/reward, green HP.
- Important information must not rely on color alone.
- `RobotToken.mouse_filter` remains `MOUSE_FILTER_IGNORE` so grid buttons receive input.
- New behavior follows RED-GREEN: add a focused smoke assertion, observe failure, implement, then run all smoke tests and strict boot verification.
- GDScript uses tabs.

## File Map

- Create `scripts/arcade_backdrop.gd`: presentation-only background grid, vignette bands, corner accents, and arena glow.
- Modify `scripts/robot_token.gd`: sharper HD geometry, owner badge, readable HP bar, and reduced overlap.
- Modify `main.gd`: shared visual helpers and all phase layouts.
- Modify `tests/test_smoke.gd`: visual factory and phase-render smoke coverage.
- Modify `project.godot`: minimum window size and viewport stretch behavior if required by responsive verification.

---

### Task 1: Shared HD Visual System

**Files:**
- Create: `scripts/arcade_backdrop.gd`
- Modify: `main.gd`
- Modify: `scripts/robot_token.gd`
- Modify: `tests/test_smoke.gd`

**Interfaces:**
- Consumes: existing `COLORS`, `_box()`, `_button()`, `_title()`, and `create_robot_token()`.
- Produces: `create_hd_panel(accent: Color, minimum := Vector2.ZERO) -> PanelContainer`, `create_section_header(title: String, kicker := "") -> VBoxContainer`, `create_badge(text: String, color: Color) -> Label`, and `create_backdrop(mode: StringName) -> Control`.

- [ ] **Step 1: Write the failing visual-system test**

Append to `tests/test_smoke.gd`:

```gdscript
func test_hd_visual_factories_exist() -> void:
	var game = load("res://main.tscn").instantiate()
	check(game.has_method("create_hd_panel"), "HD panel factory exists")
	check(game.has_method("create_section_header"), "section header factory exists")
	check(game.has_method("create_backdrop"), "backdrop factory exists")
	if game.has_method("create_hd_panel"):
		var panel = game.create_hd_panel(Color("4ee8e8"), Vector2(240, 120))
		check(panel is PanelContainer, "factory returns panel")
		eq(panel.custom_minimum_size, Vector2(240, 120), "minimum retained")
		panel.free()
	game.free()
```

- [ ] **Step 2: Run RED**

Run:

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_smoke
```

Expected: the new test fails because the three factories do not exist.

- [ ] **Step 3: Implement backdrop and factories**

Create `scripts/arcade_backdrop.gd`:

```gdscript
class_name ArcadeBackdrop
extends Control

var mode: StringName = &"menu"

func configure(value: StringName) -> void:
	mode = value
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	draw_rect(bounds, Color("0b0712"))
	for y in range(0, int(size.y), 32):
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.28, 0.18, 0.38, 0.13), 1)
	for x in range(0, int(size.x), 32):
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.28, 0.18, 0.38, 0.13), 1)
	var accent := Color("4ee8e8") if mode in [&"placement", &"battle"] else Color("72449a")
	draw_line(Vector2(0, 4), Vector2(size.x, 4), accent, 3)
	draw_line(Vector2(0, size.y - 5), Vector2(size.x, size.y - 5), accent.darkened(0.35), 2)
```

In `main.gd`, add public factories with the exact signatures above. Panels use a dark fill, 2 px border, 5 px corner radius, 12 px content margins, and a 4 px accent strip implemented as a child `ColorRect`. Section headers contain an optional uppercase monospace-style kicker and 22 px title.

- [ ] **Step 4: Refine RobotToken without changing input or state**

Keep `configure()` unchanged. Increase internal shape contrast, reserve the bottom 9 px for HP, draw owner text `P`/`E` in a small corner badge, and clamp geometry inside its current 58x62 minimum. Do not add gameplay calls or button input.

- [ ] **Step 5: Run GREEN and boot verification**

Run the smoke command, then:

```powershell
$output = & "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --quit-after 3 2>&1
if ($LASTEXITCODE -ne 0 -or ($output -match 'SCRIPT ERROR|Parse Error|ERROR:')) { $output; exit 1 }
```

Expected: every smoke test passes and boot emits no matched errors.

- [ ] **Step 6: Commit**

```powershell
git add scripts/arcade_backdrop.gd scripts/robot_token.gd main.gd tests/test_smoke.gd
git commit -m "feat: add Arcade Command Center visual system"
```

---

### Task 2: Rebuild Every Phase Layout

**Files:**
- Modify: `main.gd`
- Modify: `tests/test_smoke.gd`

**Interfaces:**
- Consumes: Task 1 factories and every existing public gameplay method.
- Produces: `render_phase_for_test(target_phase: String) -> Control`, allowing headless scene-tree validation without altering game state rules.

- [ ] **Step 1: Write failing all-phase render test**

Append:

```gdscript
func test_every_phase_builds_hd_layout() -> void:
	var game = load("res://main.tscn").instantiate()
	runner.add_child(game)
	await runner.process_frame
	for target in ["MENU", "DRAFT", "PLACEMENT", "BATTLE", "REWARD", "WIN", "GAME OVER"]:
		var phase_root: Control = game.render_phase_for_test(target)
		check(phase_root != null, "%s renders" % target)
		check(phase_root.get_meta("hd_layout", false), "%s marks HD layout" % target)
	game.queue_free()
```

- [ ] **Step 2: Run RED**

Expected: FAIL because `render_phase_for_test` and HD layout metadata do not exist.

- [ ] **Step 3: Rebuild Menu and Shop**

Menu structure:

```text
MenuRoot (MarginContainer, hd_layout=true)
└── HBoxContainer
    ├── HeroColumn (logo, subtitle, feature chips, arena schematic)
    └── CommandPanel (New, Continue, Language, Quit)
```

Shop structure:

```text
ShopRoot (VBoxContainer, hd_layout=true)
├── SectionHeader
├── OfferRow (five equal card panels)
├── RosterTray (horizontal chips)
└── ActionBar (coins hint, reroll, placement)
```

Cards must use one portrait slot, one name row, ability badge, 2x2 stat grid, and bottom purchase button. No card may grow based on text length; labels use clipping or wrapping.

- [ ] **Step 4: Rebuild Placement and Battle**

Placement uses a 72/28 arena/sidebar split. Battle uses a 20/58/22 split. Replace wide side-building labels with compact frame plates positioned above/below/along the arena. Grid cells use square minimums calculated from available 720p height, keeping action buttons visible.

For movement and target markers, append `⌁` and `⌖` text outside the RobotToken drawing. Active cells retain gold outline and chevron. Sidebars are wrapped in HD panels and use scroll containers only when roster/timeline exceeds available height.

- [ ] **Step 5: Rebuild Reward and Run End**

Use centered result card with outcome kicker, large title, three stat chips, army summary, and one consistent bottom action area. Win uses gold/green; Game Over uses pink; both retain identical dimensions.

- [ ] **Step 6: Implement test render adapter**

`render_phase_for_test()` prepares minimum fixture state only when required, calls the real phase renderer, sets `hd_layout=true` on the phase root added under `content`, and returns that root. It must not write save files or change production gameplay rules.

- [ ] **Step 7: Run GREEN and commit**

Run all smoke tests and strict boot verification. Expected: all phase roots render and boot remains clean.

```powershell
git add main.gd tests/test_smoke.gd
git commit -m "feat: rebuild all screens with HD arcade layouts"
```

---

### Task 3: Responsive Polish and Final Verification

**Files:**
- Modify: `main.gd`
- Modify: `project.godot`
- Modify: `tests/test_smoke.gd`
- Create: `docs/qa/arcade-command-center-checklist.md`

**Interfaces:**
- Consumes: completed HD phase renderers.
- Produces: `validate_layout_size(viewport_size: Vector2i) -> Dictionary` returning `{ "ok": bool, "minimum_button_height": float, "content_overflow": bool }` for supported desktop sizes.

- [ ] **Step 1: Write failing responsive contract test**

```gdscript
func test_hd_layout_contract_supports_desktop_sizes() -> void:
	var game = load("res://main.tscn").instantiate()
	for size in [Vector2i(1280,720), Vector2i(1366,768), Vector2i(1920,1080)]:
		var result: Dictionary = game.validate_layout_size(size)
		check(result.ok, "%s supported" % size)
		check(result.minimum_button_height >= 44.0, "buttons remain usable")
		check(not result.content_overflow, "main content remains inside viewport")
	game.free()
```

- [ ] **Step 2: Run RED**

Expected: FAIL because `validate_layout_size()` does not exist.

- [ ] **Step 3: Implement responsive contract**

Add minimum window size 960x540 to `project.godot`; keep viewport 1280x720 and `canvas_items` stretch. `validate_layout_size()` rejects widths below 960 or heights below 540, reports the shared 44 px button minimum, and checks computed safe area against header/footer plus phase minimums. Phase layouts use expansion flags instead of absolute positioning except the decorative menu schematic.

- [ ] **Step 4: Create manual QA checklist**

`docs/qa/arcade-command-center-checklist.md` lists every phase at 1280x720, 1366x768, and 1920x1080; ID/EN; mouse click-through on tokens; disabled/hover/focus states; save/continue; and screenshots for Menu, Shop, Placement, Battle, Reward, Win, Game Over.

- [ ] **Step 5: Run complete verification**

```powershell
& "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --script res://tests/test_runner.gd -- --suite=test_smoke
$output = & "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Users\User\Downloads\tiny-legion" --quit-after 3 2>&1
if ($LASTEXITCODE -ne 0 -or ($output -match 'SCRIPT ERROR|Parse Error|ERROR:')) { $output; exit 1 }
git diff --check
```

Expected: all smoke tests pass, boot is clean, and no whitespace errors are reported.

- [ ] **Step 6: Open visible build and complete checklist**

```powershell
Start-Process -FilePath "C:\Users\User\Downloads\Godot_v4.7.2-stable_win64_console.exe" -ArgumentList @("--path", "C:\Users\User\Downloads\tiny-legion")
```

Exercise the real Menu -> Shop -> Placement -> Battle -> Reward path and record results in the checklist.

- [ ] **Step 7: Commit**

```powershell
git add main.gd project.godot tests/test_smoke.gd docs/qa/arcade-command-center-checklist.md
git commit -m "fix: polish responsive Arcade Command Center UI"
```

## Self-Review

- Spec coverage: theme, all seven screens, responsive desktop sizes, localization, click-through, animation restraint, and verification are assigned to Tasks 1-3.
- Placeholder scan: no deferred implementation or unspecified validation remains.
- Type consistency: all new public helpers and their test calls use the same signatures.
- Scope: no gameplay, economy, battle, wave, or save rules are changed.
