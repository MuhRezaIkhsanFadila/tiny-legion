# Task 3 Card Duel Report

## Status

Implemented the active card-duel UI and a playable five-card flow from shop through mission result, reward, retry, champion, and game over.

## Changes

- Replaced `main.gd` with the card-duel phase controller while preserving `main.tscn`, `project.godot`, and legacy grid helper files.
- Added a five-offer shop, affordable two-card onboarding, one-click deck toggles, and exact-five mission gating.
- Added briefing, deterministic enemy reveal, counter selection, prediction, duplicate-input protection, score breakdown, rewards, retry, and run-end screens.
- Added `CardDuelView` with `HeroArt`, level/type/stats, skill tooltip, prediction label, selection styling, and used overlay.
- Updated the catalog with explicit duel types and canonical skills, including Guard `fortress` and Titan `unbreakable`.
- Applied the final navy/slate/cyan/amber/coral palette from the approved specification.
- Retired old grid-controller tests from the active runner without deleting their scripts or test files.

## TDD Evidence

- RED: focused test failed because `res://scripts/card_duel_view.gd` did not exist.
- Intermediate GREEN exposed clean-checkout global-class parsing, result-transition type handling, and stale smoke teardown defects.
- GREEN: focused flow reached 4/4 with clean output after explicit dependencies and guarded transitions.

## Verification

- Focused: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd -- --suite=test_card_duel_flow` => 4/4 passed.
- Full: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd` => 48/48 passed.
- Boot: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --editor --quit` => exit 0.

## Production Full-Flow Test Fix

- Replaced injected winner usage in the deterministic win/loss full-flow tests with rendered production controls and fixed RNG seeds.
- Before New Game, tests inject only deterministic shop offer IDs. Collection and deck state are then built through rendered Buy and Deck Toggle controls using normal starting coins.
- The win path uses seed `1103`, two purchased Titans, and the three starters. Every round selects through `CardDuelView.chosen`, confirms through the rendered button, traverses result progression, claims the coin reward through the rendered reward card, and verifies the mission-two shop.
- The loss path uses seed `2207`, two purchased Drones, and the three starters. It resolves a deterministic four-round 0-3 loss, traverses result continuation and retry buttons, and verifies HP deduction and unchanged mission.
- Both paths assert player and enemy used UID counts and terminal score. No winner is injected in either full-flow assertion.
- `complete_current_mission_for_test` remains because separate reward setup, repeated game-over, and five-mission champion tests still consume it; the reviewed full-flow tests no longer do.

## Production Full-Flow TDD Evidence

- RED: production-button traversal initially failed because the helper had already consumed terminal progression; the seeded loss fixture also proved its actual terminal round count is four, not three.
- GREEN: focused suite reached 15/15 after aligning assertions with the verified engine outcomes and traversing reward/retry controls from their rendered screens.

## Production Full-Flow Verification

- Focused: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd -- --suite=test_card_duel_flow` => 15/15 passed.
- Full: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd` => 59/59 passed.
- Boot: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --editor --quit` => exit 0.

## Five-Offer Shop and UI Flow Fix

- Shop now renders exactly five named `OfferCard` panels. A successful purchase replaces its slot immediately from the deterministic run RNG and a paid reroll regenerates all five offers.
- Added stable `NewGameButton`, `BuyButton`, `DeckToggle`, `StartMission`, `ReadyButton`, and existing `ConfirmDuel` names/meta for integration coverage.
- Full-flow setup now presses New Game, buys two cards, toggles five collection cards into the deck, verifies Start Mission disabled below five and enabled at exactly five, then presses Start Mission and Ready.
- Full-flow rounds no longer call `choose_card` or `resolve_duel` directly; they emit the rendered card choice and press Confirm, Skip, and progression controls.

## Five-Offer TDD Evidence

- RED: rendered integration tests failed on missing named controls and zero `OfferCard` panels. The existing purchase path also reduced the offer array to four.
- GREEN: focused suite reached 16/16 after deterministic replenishment, reroll, and rendered-control flow were implemented.

## Five-Offer Verification

- Focused: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd -- --suite=test_card_duel_flow` => 16/16 passed.
- Full: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd` => 60/60 passed.
- Boot: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --editor --quit` => exit 0.

## Result Progression Fix

- Incomplete result reveal now exposes only `SKIP`; `NEXT ROUND`, `CLAIM REWARD`, and terminal `CONTINUE` controls are created only after the final stage or skip.
- Result callbacks carry a reveal generation and validate both generation and active phase, so delayed callbacks no-op after leaving the result screen.
- The resolution guard remains active through state recording and result-screen construction. A direct transition hook regression attempts synchronous re-entry and proves only one duel is recorded before the guard clears.
- Split the prior conditional full-flow test into deterministic win and loss paths. Win applies a reward and reaches the next-mission shop; loss verifies HP deduction, unchanged mission, and retry shop.
- Timed-stage coverage now drives Base, Level, Type, Skill, Variation, and Final in order and checks progression remains gated until completion.
- Prediction presentation now has named `PredictionIcon` and `PredictionText` labels, preserving icon-plus-text accessibility independently of color.

## Result Progression TDD Evidence

- RED: focused tests reported missing transition hook/generation APIs, missing named progression controls, and missing prediction icon/text labels.
- GREEN: focused suite reached 15/15 after adding guarded result generations, delayed control creation, and split prediction labels.

## Result Progression Verification

- Focused: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd -- --suite=test_card_duel_flow` => 15/15 passed.
- Full: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd` => 59/59 passed.
- Boot: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --editor --quit` => exit 0.

## Concerns

- Task 4 still owns atomic save/continue, complete localization, desktop resize contracts, and deletion of retired grid helpers.
- Result breakdown is fully shown immediately. The required skip-safe information is present, but staged timing is intentionally minimal to keep headless behavior deterministic.

## Important Findings Fix

- Reward presentation now uses three visually distinct bordered cards. Upgrade opens an eligible-card chooser and applies only to the selected UID.
- Card selection immediately rerenders the cyan selected border. `CardDuelView.configure()` guards signal connections against duplication.
- Predictions are hidden by default and shown only for the hovered or selected card through the new `hovered(uid, active)` signal.
- Production results reveal base, level, type, skill, variation, and final score in timed stages. Skip reveals all stages immediately; headless tests use deterministic instant mode unless testing the staged path explicitly.
- Briefing now displays all five player cards, explicit opponent style, and reward copy matching upgrade, coin, and heal choices.
- Enemy UIDs are tracked as used and rendered with the same used-state contract when shown again.
- Added independent flow coverage for reward selection, visual selection, single confirm activation, score UI, staged reveal/skip, briefing content, loss/game over, and mission-five champion.

## Fix TDD Evidence

- RED: focused suite reported missing reward, selection, staged-result, briefing, terminal-flow, and view-query contracts; briefing failed its five-card assertion.
- Intermediate GREEN: rerendering during card/button signals exposed a freed-emitter error; screen disposal changed to deferred destruction.
- GREEN: focused suite reached 11/11 with clean output.

## Fix Verification

- Focused: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd -- --suite=test_card_duel_flow` => 11/11 passed.
- Full: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd` => 55/55 passed.
- Boot: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --editor --quit` => exit 0.
