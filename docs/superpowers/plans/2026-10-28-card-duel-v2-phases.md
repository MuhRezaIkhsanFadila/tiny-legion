# Tiny Legion Card Duel v2 — Implementation Plan (3 tahap)

> **For agentic workers:** kerjakan tahap berurutan. Setiap tugas dimulai dari tes
> yang gagal (RED), lalu implementasi (GREEN), lalu jalankan seluruh suite.

**Goal:** memperbaiki ekonomi kartu, menambah kedalaman keputusan, dan
menyelesaikan scope rilis tanpa merusak 60 tes yang sudah hijau.

**Sumber kebenaran:** `docs/superpowers/specs/2026-10-28-card-duel-v2-design.md`

**Tech stack:** Godot 4.7.2, GDScript bertipe, test runner tanpa dependensi.

## Global Constraints

- Setiap tugas: tes gagal dulu, lalu implementasi, lalu `60+ tes hijau`.
- Nama fungsi publik yang dipakai `main.gd` tidak berubah tanpa alasan.
- Tidak ada string literal UI baru sebelum Tahap 3 selesai (hindari dua kali kerja).
- Angka kartu hanya boleh diubah kalau properti keseimbangan tetap lulus.
- Semua perubahan dicatat di `docs/BUG_REPORT.md` bagian status.

---

## Tahap 1 — Balance v2 (prioritas tertinggi)

> **Status: SELESAI 2026-10-28.** Task 1.1–1.5 selesai; suite 66/66 hijau.

### Task 1.1: Tes keseimbangan yang gagal

**Files:** Create `tests/test_balance.gd`, modify `tests/test_runner.gd`.

Lima properti:
1. Kekuatan absolut tidak menurun dengan cost (toleransi 10%).
2. Skor per koin menurun dengan cost.
3. Tidak ada kartu menang lebih dari 5 dari 7 matchup.
4. Tidak ada kartu menang kurang dari 2 dari 7 matchup.
5. Prediksi jujur: `UNGGUL` menang walau variasi terburuk, `BERISIKO` kalah
   walau variasi terbaik.

Verifikasi RED: dijalankan dengan kode v1, minimal properti 1, 3, dan 4 gagal.

### Task 1.2: Rumus v2 di mesin duel

**Files:** Modify `scripts/card_duel_engine.gd`.

- `HP_WEIGHT 0.55`, `ATK_WEIGHT 1.8`, `INIT_WEIGHT 0.9`, `RANGE_WEIGHT 0.8`.
- `DISADVANTAGE 0.75`.
- Cleave `×1.18`, Barrage `Range × 2.0`, Demolition `×1.15` (label diperbarui).
- Fortress dan Unbreakable tidak berubah nilainya.

### Task 1.3: Tabel kartu v2

**Files:** Modify `scripts/card_data.gd` (stat 8 kartu sesuai spec bagian 4,
komentar skill diperbarui).

### Task 1.4: Perbarui tes mesin yang mengunci angka v1

**Files:** Modify `tests/test_card_duel_engine.gd`.

Angka harapan baru dihitung ulang dari rumus v2; label breakdown disesuaikan
(`Barrage: range x2 added`, `Demolition: HP -10%, power +15%`).

### Task 1.5: Verifikasi Tahap 1

- Suite penuh hijau (`--script res://tests/test_runner.gd`).
- Simulasi tabel spec cocok dengan keluaran mesin.

---

## Tahap 2 — Kedalaman Duel

> **Status: BELUM DIMULAI.**

### Task 2.1: Momentum di mesin

**Files:** Modify `scripts/card_duel_engine.gd`, `tests/test_card_duel_engine.gd`.

- Tambah parameter opsional `player_boost: bool` pada `duel()`; final power
  pemain `×1.20`, label `Momentum x1.20` masuk breakdown.
- Tes gagal dulu: boost mengubah pemenang pada matchup tipis, dan boost dua kali
  tidak menumpuk (state dijaga `CardRunState`).

### Task 2.2: Momentum di state run

**Files:** Modify `scripts/card_run_state.gd`, `tests/test_card_run_state.gd`.

- Field `momentum_available: bool`, di-reset per misi, dikonsumsi satu kali,
  ikut terserialisasi.
- Tes: tidak bisa dipakai dua kali, kembali setelah misi berikutnya.

### Task 2.3: Empat kartu baru + deck misi 4–5

**Files:** Modify `scripts/card_data.gd`, `scripts/mission_data.gd`,
`tests/test_balance.gd`.

- Racer, Wasp, Hammer, Turret (spec 5.2) memakai skill yang sudah ada.
- Deck misi 4 dan 5 memakai kartu baru; properti keseimbangan 12 kartu lulus.
- Kata kunci deck tetap 5 kartu per misi.

### Task 2.4: Tombol Momentum di layar duel

**Files:** Modify `main.gd`, `tests/test_card_duel_flow.gd`.

- Satu tombol toggle `MOMENTUM` sebelum konfirmasi, nonaktif setelah dipakai.
- Tes alur: menyalakan Momentum tercermin di hasil breakdown dan state.

---

## Tahap 3 — Scope Rilis

> **Status: BELUM DIMULAI.**

### Task 3.1: Save/Continue

**Files:** Create `scripts/save_manager.gd`, modify `main.gd`,
create `tests/test_save_manager.gd`.

- JSON ke `user://tiny_legion_save.json`, cadangan `.bak` saat rusak.
- Autosave setelah toko, sebelum misi, setelah reward.
- Tes: round-trip penuh, save rusak ditolak, save versi lama diabaikan.

### Task 3.2: Lokalisasi ID/EN

**Files:** Create `scripts/locale.gd`, modify `main.gd`, create `tests/test_locale.gd`.

- Semua teks UI lewat kunci; tes memastikan setiap kunci punya `id` dan `en`
  tidak kosong dan kunci yang dipakai `main.gd` ada di kamus.

### Task 3.3: Menu lengkap + Cara Main

**Files:** Modify `main.gd`, `tests/test_card_duel_flow.gd`.

- `MAIN BARU`, `LANJUTKAN`, `CARA MAIN`, `BAHASA`, `KELUAR`.
- `LANJUTKAN` hanya aktif bila save valid.

### Task 3.4: Hapus alur grid

**Files:** delete `scripts/battle_engine.gd`, `scripts/unit.gd`,
`scripts/wave_manager.gd`, `scripts/arena_frame.gd`, `scripts/robot_token.gd`,
`scripts/campus_building.gd`, `scripts/state/run_state.gd`,
`scripts/arcade_backdrop.gd`, `tests/test_battle_flow.gd`,
`tests/test_run_state.gd`; modify `tests/test_runner.gd`.

### Task 3.5: Build Windows

- Preset export Windows x86_64, output `dist/TinyLegion.exe`.
- Verifikasi exe dijalankan (bukan hanya dibuat).
- Bila template export tidak tersedia, catat sebagai gagal eksplisit.

---

## Self-Review

- [ ] Setiap properti keseimbangan punya tes yang gagal sebelum implementasi.
- [ ] Tidak ada angka kartu di `main.gd` (semua dari `CardData`).
- [ ] Save memuat bahasa dan Momentum.
- [ ] File grid benar-benar terhapus, bukan hanya tidak dipakai.
- [ ] Suite penuh hijau di akhir setiap tahap.
