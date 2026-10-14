# Family Card Duel Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the active grid-combat loop with a five-mission, best-of-five counter-card duel game that is easy to control for players aged 10-15.

**Architecture:** `CardDuelEngine` is a pure `RefCounted` calculator with deterministic RNG. `CardRunState` owns collection, five-card deck, mission, economy, round usage, and score. `main.gd` becomes a phase renderer/controller and delegates every duel calculation to the engine. Existing `HeroArt` remains presentation-only.

**Tech Stack:** Godot 4.7.2, typed GDScript, procedural `Control` drawing, JSON-safe dictionaries, existing dependency-free test runner.

## Global Constraints

- Source of truth: `docs/superpowers/specs/2026-10-14-family-card-duel-design.md`.
- Target age is 10-15; primary controls are hover, click card, and confirm.
- One run contains exactly five missions and targets 15-20 minutes.
- Each mission is best-of-five; first to three wins.
- Deck contains exactly five card instances; each may be used once per mission.
- Opponent card is visible before player selection.
- All duel calculations are deterministic for the same seed.
- Active UI uses only the final Midnight Navy/Aqua Cyan/Warm Amber palette.
- Grid movement must not remain in the active game flow after migration.
- Keep Indonesian and English support, autosave, and procedural HeroArt.
- Every task begins with a failing test and ends with the full test suite and clean boot.

## File Map

- Create `scripts/card_duel_engine.gd`: power formula, type, eight skill modifiers, prediction, deterministic result.
- Create `scripts/card_run_state.gd`: run economy, collection/deck, mission and round progression, JSON serialization.
- Create `scripts/mission_data.gd`: five mission definitions and deterministic enemy decks.
- Create `scripts/card_duel_view.gd`: visual card component with HeroArt, stat, badges, prediction, and used state.
- Replace `main.gd`: menu, shop/deck, briefing, duel, round result, reward, champion/game over.
- Create `tests/test_card_duel_engine.gd`.
- Create `tests/test_card_run_state.gd`.
- Create `tests/test_card_duel_flow.gd`.
- Modify `tests/test_runner.gd`.
- Update `docs/BUG_REPORT.md` after grid code is retired.

---

### Task 1: Pure Card Duel Engine

**Files:**
- Create: `scripts/card_duel_engine.gd`
- Create: `tests/test_card_duel_engine.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes card dictionaries with `id,hp,atk,init,range,type,skill` and instance level.
- Produces `calculate(card, level, opposing_card, opposing_level, rng) -> Dictionary`, `duel(player, enemy, rng) -> Dictionary`, and `prediction(player, enemy) -> StringName`.

- [ ] **Step 1: Write failing formula and matchup tests**

```gdscript
func test_base_power_formula() -> void:
	var result := Engine.calculate_base({"hp":8,"atk":2,"init":3,"range":1})
	eq(result, 12.05, "8*.35 + 2*2 + 3*1.25 + 1*1.5")

func test_power_beats_speed() -> void:
	eq(Engine.type_modifier(&"power", &"speed"), 1.25, "advantage")
	eq(Engine.type_modifier(&"speed", &"power"), 0.85, "disadvantage")
```

- [ ] **Step 2: Run RED**

Run suite `test_card_duel_engine`; expected missing-script failure.

- [ ] **Step 3: Implement formula, type, and level**

Use constants `HP_WEIGHT=0.35`, `ATK_WEIGHT=2.0`, `INIT_WEIGHT=1.25`, `RANGE_WEIGHT=1.5`, `ADVANTAGE=1.25`, `DISADVANTAGE=0.85`, and level multipliers `[1.0,1.5,2.0]`. Return breakdown values before variation.

- [ ] **Step 4: Add failing tests for all eight skills**

Each skill test isolates one modifier. Guard/Fortress changes an opponent advantage from `1.25` to `1.10`; Titan/Unbreakable changes its own disadvantage from `0.85` to `1.0`. Assert exact numeric breakdown labels.

- [ ] **Step 5: Implement skill modifiers and deterministic ±5% variation**

`duel()` rolls each side independently with `rng.randf_range(0.95,1.05)`, returns both final scores, breakdown arrays, winner `player|enemy|draw`, and prediction based on pre-variation score ratio: `>=1.12 advantageous`, `<=0.88 risky`, else balanced.

- [ ] **Step 6: Verify and commit**

Run focused and full suites, then commit `feat: add deterministic card duel engine`.

---

### Task 2: Five-Mission Run State

**Files:**
- Create: `scripts/card_run_state.gd`
- Create: `scripts/mission_data.gd`
- Create: `tests/test_card_run_state.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes the card catalog and duel outcome.
- Produces collection/deck commands, exactly-five validation, mission start, used cards, score, reward, retry, champion/game-over, `to_dictionary`, and `from_dictionary`.

- [ ] **Step 1: Write failing defaults and deck tests**

Assert HP 100, coins 8, mission 1, three starter cards, deck slots five, rejection below/above five, one-use-per-mission, and stable instance IDs.

- [ ] **Step 2: Implement state and deck commands**

Use `CardRunState extends RefCounted`. Collection items contain `uid,card_id,level`. Deck contains UIDs. `set_deck` rejects duplicates and any size other than five.

- [ ] **Step 3: Write failing mission progression tests**

Assert three points wins, loss deducts 15 HP and gives 3 coins without mission increment, win gives 6 coins, mission five win returns champion, HP zero returns game_over, and two consecutive losses expose help buff.

- [ ] **Step 4: Implement five missions and reward choices**

`MissionData` returns exact mission name/location/theme and five enemy card-level entries. Reward choices apply `upgrade`, `coins`, or `heal` once.

- [ ] **Step 5: Write serialization tests and implement JSON-safe save**

Round-trip all fields including RNG seed, collection, deck, mission, score, used UIDs, enemy index, and pending reward. Invalid references fail without partial restore.

- [ ] **Step 6: Verify and commit**

Commit `feat: add five-mission card run state`.

---

### Task 3: Card Duel UI and Complete Playable Flow

**Files:**
- Create: `scripts/card_duel_view.gd`
- Replace: `main.gd`
- Create: `tests/test_card_duel_flow.gd`
- Modify: `tests/test_smoke.gd`
- Modify: `tests/test_runner.gd`

**Interfaces:**
- Consumes `CardDuelEngine`, `CardRunState`, `MissionData`, HeroArt, and existing save/settings paths.
- Produces public phase methods `show_menu`, `show_shop`, `show_briefing`, `show_duel`, `resolve_duel`, `show_round_result`, `show_reward`, and `show_run_end`.

- [ ] **Step 1: Write failing full-flow contract test**

Instantiate main scene, call New Game, fill/select deck, start mission, assert enemy card visible, choose unused card, resolve duel, assert both UIDs marked used, drive results to mission completion, apply reward, and verify next mission shop. Use fixed seed.

- [ ] **Step 2: Build reusable visual card**

`CardDuelView` displays HeroArt, card name, level, type, HP/ATK/INIT/RANGE grid, skill badge+tooltip, selected border, prediction icon/text, and USED overlay. Public `configure(instance,card,mode,prediction)` and signal `chosen(uid)`.

- [ ] **Step 3: Replace menu and shop/deck screens**

Keep final palette. Shop shows five offers and collection/deck tray. Deck toggle uses one click. Start Mission disabled until exactly five cards. Remove all placement/grid controls from active UI.

- [ ] **Step 4: Implement briefing and duel screens**

Briefing shows mission name, opponent style, reward, and player deck. Duel shows enemy card first, unused player cards at bottom, prediction on hover/selection, and Confirm button. Disable duplicate input while resolving.

- [ ] **Step 5: Implement result animation and breakdown**

Display base, level, type, skill, variation, and final score in sequence. Allow click Skip to reveal all. Mark both cards used. Show round score and next-round button.

- [ ] **Step 6: Implement mission reward, retry, champion, game over**

Win presents three reward cards. Loss deducts HP and returns to shop on Retry. Mission five victory shows Champion.

- [ ] **Step 7: Verify and commit**

Run all tests and clean boot, then commit `feat: replace grid game with playable card duel flow`.

---

### Task 4: Save, Localization, Cleanup, and Release Gate

**Files:**
- Modify: `main.gd`
- Modify: `project.godot`
- Modify: `tests/test_card_duel_flow.gd`
- Modify: `tests/test_smoke.gd`
- Modify: `docs/BUG_REPORT.md`
- Delete after no references: `scripts/arena_frame.gd`, `scripts/campus_building.gd`, `scripts/robot_token.gd`

**Interfaces:**
- Consumes completed card-duel flow.
- Produces atomic autosave checkpoints, Continue, complete ID/EN copy, desktop resize contract, and zero active references to grid combat.

- [ ] **Step 1: Write failing save/continue and locale tests**

Round-trip shop, briefing, duel-before-resolution, reward, and retry checkpoints. Assert duel Continue resumes at card-selection boundary, not mid-animation.

- [ ] **Step 2: Implement autosave and corruption fallback**

Write `.tmp`, parse/validate, then replace main save. Preserve corrupt save as `.corrupt.json`. Save at shop entry, mission start, and reward completion.

- [ ] **Step 3: Complete localization keys**

All visible strings use `tr_key`; ID and EN have equal key sets. Building and mission names remain official.

- [ ] **Step 4: Remove grid-flow code and files**

Search for `Vector2i`, `ArenaFrame`, movement methods, placement methods, and battle activation. Remove unreachable grid code only after card flow tests are green.

- [ ] **Step 5: Final verification**

Run all suites, strict boot, `git diff --check`, visible run through one full mission, and resize at 960x540, 1280x720, and 1920x1080.

- [ ] **Step 6: Update bug report and commit**

Mark retired grid bugs resolved-by-redesign and commit `fix: finalize family card duel migration`.

## Self-Review

- Spec coverage: formula, all eight skills, five missions, economy, UI, save, localization, cleanup, and verification each map to a task.
- Placeholder scan: no deferred implementation language remains.
- Type consistency: all tasks consume the same card instance shape and engine result dictionaries.
- Migration safety: grid code is deleted only after new full-flow and save tests pass.
