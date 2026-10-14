# Task 2 Card Duel Report

## Status

Implemented pure five-mission card run state and mission definitions without modifying `main.gd` or active grid UI.

## Changes

- Added deterministic starters `starter-drone`, `starter-bot`, and `starter-sniper`; active deck starts empty and requires exactly five unique owned UIDs.
- Added mission start, one-use-per-mission tracking, scoring, retry, help buff, reward, champion, and game-over transitions.
- Added five concrete missions, each with exactly five existing card-level entries.
- Added one-time upgrade, coin, and heal rewards with invalid UID and level-3 upgrade rejection.
- Added JSON-safe dictionary serialization with atomic validation before restore.
- Added the Task 2 suite to the test runner.

## TDD Evidence

- Defaults/deck RED: missing `res://scripts/card_run_state.gd`; GREEN: 3/3 focused tests.
- Progression/missions RED: missing `res://scripts/mission_data.gd`; GREEN: 8/8 focused tests.
- Serialization RED: missing `rng_seed` and `to_dictionary`; GREEN: 10/10 focused tests.

## Verification

- Focused: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd -- --suite=test_card_run_state` => 10/10 passed.
- Full: `Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd` => 45/45 passed.

## Concerns

- The custom runner reports uncaught GDScript errors as passing tests. RED output was inspected directly, and final focused/full output is clean without script errors.
- Mission names and English theme strings were not specified verbatim in the design; this task defines stable concrete values matching each required location and deck character.

## Important Findings Fix

- Added explicit `deck`, `active`, `reward`, `retry`, `champion`, and `game_over` lifecycle states. Mission and duel commands now reject invalid phases, preventing repeated resolution awards.
- Whitelisted `player`, `enemy`, and `draw`; unknown outcomes return false before any mutation.
- Added `add_card(card_id, level)` with catalog and integer-level validation plus deterministic `card-4`, `card-5`, and subsequent UIDs. Tests no longer mutate the collection directly.
- Made deserialization reject floating-point values rather than truncating them. JSON-safe integer fields use canonical decimal strings because Godot parses JSON numbers as floats.
- Added atomic cross-field restore checks for lifecycle, terminal state, reward state, score bounds, score/resolved-duel consistency, used-card count, and unique owned deck references.
- Added focused regressions covering lifecycle gates, repeated awards, terminal commands, invalid outcomes, collection progression, strict integers, and malformed cross-field saves.

## Fix TDD Evidence

- RED: focused output contained `Nonexistent function 'add_card'` and dependent script errors.
- Intermediate GREEN: 14/15 passed; round-trip exposed Godot JSON numbers becoming floats.
- Final focused verification: 15/15 passed with no `ERROR` or `SCRIPT ERROR` output.

## Serialization Edge-Case Fix

- Successful `upgrade`, `coins`, and `heal` rewards now clear score, enemy index, and used-card transients before entering the deck lifecycle. Each resulting runtime state is covered by a direct dictionary restore round trip.
- An exhausted five-card mission now resolves by score. A higher player score follows normal win handling; a tie or lower score follows normal loss handling, including HP, coins, consecutive losses, help buff, retry, and game-over behavior.
- Restore now accepts generated UIDs only in canonical `card-N` form and requires `next_uid` to exceed every owned generated suffix, preventing restored allocation collisions.
- `set_deck` now accepts changes only in `deck` or `retry` lifecycle states and rejects active, reward, champion, and game-over states.
- Restore now requires `help_buff` to equal `consecutive_losses >= 2`.

## Edge-Case TDD Evidence

- RED: focused suite failed deck lifecycle checks, five-draw resolution, all three reward round trips, unsafe `next_uid`, noncanonical UID, and help-buff consistency checks.
- GREEN: focused suite reached 19/19 after shared mission resolution and restore invariants were implemented.

## Terminal Restore Predicate Fix

- Champion restore now matches runtime win resolution: mission five accepts either three player wins or an exhausted five-card deck where the player score is strictly higher than the enemy score.
- Added a runtime mission-five `2-1` result with two draws and verified the champion state restores and round trips.
- Deck lifecycle restore now requires fully clean mission transients: zero scores, zero enemy index, and no used UIDs. Pending reward remains prohibited by lifecycle consistency.
- Restore now requires exactly one canonical mapping for each starter identity: `starter-drone` to `drone`, `starter-bot` to `bot`, and `starter-sniper` to `sniper`.
- Added atomic rejection tests for stale deck transients, swapped starter mappings, missing starters, and duplicate starter UIDs.

## Final TDD Evidence

- RED: focused suite reported 19/22, failing exhausted champion restore, stale deck transient rejection, and starter identity validation.
- GREEN: focused suite reached 22/22 after aligning restore predicates with runtime behavior.

## Fresh Run Restore Fix

- `from_dictionary` now accepts an empty deck only for a clean `deck` lifecycle, allowing a freshly constructed run and initial shop state to round trip.
- Deck lifecycle states still reject partial deck sizes from one through four; all active, reward, retry, champion, and game-over states continue to require exactly five cards.
- RED: focused suite reported 23/24 because the fresh empty-deck state could not restore.
- GREEN: focused suite reached 24/24 after making deck-size validation lifecycle-aware.
