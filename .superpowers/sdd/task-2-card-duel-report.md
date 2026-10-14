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
