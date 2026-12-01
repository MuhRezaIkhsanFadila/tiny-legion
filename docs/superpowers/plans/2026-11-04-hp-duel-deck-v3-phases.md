# Tiny Legion V3 — staged design plan

Status: kontrak dan mockup tersedia; Stage 2–3 selesai di kode. Suite penuh **194/194 lulus** (16 suite, verifikasi 2026-11-11). Stage 4 masih sebagian.

## Stage 0 — combat shape and contract
Status: selesai pada spesifikasi; kontrak tim/replay sudah dipakai `scripts/combat_engine.gd` dan `scripts/team_battle_view.gd`.

- Team-of-five auto-battler, not a 1v1 duel.
- Two frontline and three backline positions per side.
- `simulate(player_team, enemy_team, seed)` accepts arrays of five unit-state dictionaries.
- Every combat event carries actor UID, target UID, HP, shield, energy, status deltas, and event kind.
- Result is gated until KO/end condition.

Acceptance: a renderer can replay a single deterministic event list without re-resolving combat.

## Stage 1 — mockup review
Status: mockup revisi tersedia; implementasi runtime sudah berjalan. Persetujuan visual final tidak diverifikasi ulang dalam pembaruan dokumen ini.

- `docs/ui/2026-11-04-hp-deck-v3-preview.html` is a self-contained interactive visual prototype.
- Shop supports buy, sell, bench-to-lineup swap, automatic three-copy merge, synergy updates, reroll, and explicit disabled reasons.
- Battle renders exactly five identifiable units per side, roster mirrors, front/back labels, HP/energy bars, KO state, pause/restart/speed/skip.
- Combat sequence is deterministic illustrative data only; it is explicitly not Godot engine output.

Acceptance for approval: preferred visual direction, card density, and battle readability accepted at 1280×720.

## Stage 2 — engine design and tests
Status: **selesai di kode** (verifikasi 2026-11-11). Implementasi ada di `scripts/combat_engine.gd`, `scripts/synergy.gd`, `scripts/card_run_state.gd`.

Evidence: `tests/test_combat_engine.gd` (29 tes), `tests/test_synergy.gd` (4 tes), `tests/test_team_battle_view.gd` (8 tes), plus aturan merge/purchase di `tests/test_card_run_state.gd`. Semua lulus di `194/194`.

Files expected: new combat/synergy scripts and tests; no mockup-only numbers copied blindly.

1. Define typed `UnitState`, `TeamState`, and `CombatEvent` data contracts.
2. Implement deterministic seeded 5v5 resolution against team arrays.
3. Implement target priority, HP/shield/energy/DOT/KO, action cap, and HP-ratio tiebreak.
4. Implement each active skill as a mechanical effect.
5. Implement unique-hero synergy and three-copy merge rules.
6. Add property tests for deterministic replay, no target on KO unit, valid HP range, and winner gate.

Acceptance: engine tests pass, same seed produces byte-equivalent event output, UI is not referenced by engine.

## Stage 3 — Godot screen integration
Status: **selesai di kode** (verifikasi 2026-11-11). `scripts/command_deck_view.gd` (toko, formasi, bench, sinergi), `scripts/team_battle_view.gd` (battle 5v5), dan alur `main.gd` (`show_shop` → `show_briefing` → `show_team_battle` → `show_team_result` → `show_reward`) sudah terpasang.

Evidence: `tests/test_team_flow.gd` (13 tes) menutup CTA formasi, beli/merge/reroll, sinergi, briefing, resolusi sekali, Continue, hadiah, dan champion. Suite penuh `194/194` lulus.

- Build shop, lineup, bench, synergy and battle components from approved mockup.
- Map final UI nodes to `CardDuelView` extensions and custom HP/arena components.
- UI replays engine event payloads only.
- Preserve existing test-driven node names where tests depend on them.

Acceptance: 1280×720 no Control overflow, injected mouse input passes shop flow, full game suite green.

## Stage 4 — balance and polish
Status: **sebagian** (verifikasi 2026-11-11). Angka engine sudah menggantikan angka mockup dan dikunci `tests/test_balance.gd` (6 tes, termasuk kejujuran prediksi). Stat unit runtime berasal dari engine. Simulasi balance kombinasi 5v5 serta persetujuan frame visual/reduced-motion belum dibuktikan pada verifikasi dokumen ini; suite hijau bukan bukti polish final.

- Replace all draft mockup HP/ATK values with engine values.
- Run balance simulation across card combinations.
- Tune contrast, reduced-motion behavior, and effect legibility using real rendered frames.

Acceptance: approved visual frames for prep/cast/settle/result; no mockup text claims values not backed by engine.
