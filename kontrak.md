# Tiny Legion: Auto Battle Arena — Kontrak Project

> **STATUS HISTORIS — TIDAK BERLAKU UNTUK RUNTIME SEKARANG.** Kontrak grid 4x4/wave ini sudah digantikan oleh `docs/superpowers/specs/2026-11-04-hp-duel-deck-design.md` dan `docs/superpowers/specs/2026-11-04-element-skills-arena-design.md`. Jangan gunakan dokumen ini untuk implementasi 5v5 baru.
>
> Bagian yang tidak berlaku: deskripsi dan alur grid 4x4/wave 1–10 (bagian 1–2), pembagian kerja grid (bagian 3), model `BOARD` 4x4 dan `WAVE` (bagian 4), seluruh autoload `GameState`/`BattleEngine`/`BoardManager`/`ShopManager`/`WaveManager` serta fungsi/signal terkait (bagian 5), angka ekonomi dan daftar hero Scout/Warrior/Archer/Berserker/Knight/Mage/Golem/Dragon (bagian 6), milestone grid (bagian 7), dan klaim export Windows (bagian 8). Isi di bawah dipertahankan sebagai arsip.

> Dokumen kesepakatan tim. Jangan diubah isi "Kontrak" (struktur data & nama fungsi) tanpa kesepakatan semua, biar nggak tabrakan.

## 1. Deskripsi

Game auto-battler 2D. Pemain membangun deck kartu, menyusun pasukan di grid 4x4, lalu pasukannya bertarung otomatis melawan gelombang musuh (bot) yang makin sulit. **Offline, single-player vs bot.**

## 2. Alur Main

```
MULAI (nyawa 100, koin 5)
   │
   ▼
[1] DRAFT     — beli kartu dari toko (5 kartu acak, bisa reroll 1 koin)
   │
   ▼
[2] PLACEMENT — taruh unit ke grid 4x4 (maks 16 unit)
   │
   ▼
[3] BATTLE    — auto-battle, unit jalan sendiri by initiative
   │
   ▼
[4] REWARD    — menang: +8 koin + upgrade; kalah: -10 nyawa, +4 koin
   │
   ├── Menang ─▶ wave berikutnya (lebih susah), balik ke [1]
   └── Kalah ──▶ nyawa berkurang, balik ke [1] (nyawa 0 = GAME OVER)
```

**Menang total**: kalahin bos wave 10.

## 3. Tim (6 orang)

| Kelompok | Anggota | Tanggung jawab |
|---|---|---|
| Solo | **Leader** | Battle engine + lead (review, merge, koordinasi) |
| 2 orang | — | Board 4x4 + placement + shop/ekonomi |
| 3 orang | — | UI (1) + Art (1) + Musuh/wave (1) |

## 4. Data Model (entitas)

- **CARD** (template): `id, nama, cost, hp_max, atk, initiative, range, ability, tier, sprite`
- **UNIT** (instance di board): `id, card_id, level, hp_current, pos(x,y), owner_id, status`
- **PLAYER**: `id, nama, hp, koin`
- **BOARD**: grid 4x4, berisi UNIT (maks 16)
- **DECK**: daftar card yang dimiliki pemain
- **SHOP**: 5 kartu yang ditawarkan tiap draft
- **WAVE**: `no, enemies[], reward_koin`
- **MATCH**: `phase (DRAFT/PLACEMENT/BATTLE/REWARD), round, winner`

## 5. Kontrak Fungsi & Signal

### Autoload (singleton)
| Autoload | Pemilik |
|---|---|
| `GameState` | Solo (lead) |
| `BattleEngine` | Solo (lead) |
| `BoardManager` | 2 orang |
| `ShopManager` | 2 orang |
| `WaveManager` | 3 orang (musuh) |

### Fungsi
```gdscript
GameState.set_phase(phase)
ShopManager.roll_shop()
ShopManager.buy_card(card_id)
BoardManager.place_unit(card_id, pos)
BoardManager.move_unit(unit_id, pos)
BattleEngine.start_battle(board_player, board_enemy)
BattleEngine.tick()
GameState.apply_reward(winner)
```

### Signal
```gdscript
phase_changed(phase)
shop_updated(cards)
board_updated(units)
coin_changed(koin)
battle_finished(winner)
```

### Aturan
- Semua perubahan state lewat **signal**, nggak baca variabel kelompok lain langsung.
- Nama di atas **case-sensitive** & wajib sama persis.

## 6. Desain Game (angka inti)

| Hal | Nilai |
|---|---|
| Nyawa awal | 100 |
| Koin awal | 5 |
| Koin menang / kalah | +8 / +4 |
| Reroll toko | 1 koin |
| Nyawa hilang saat kalah | -10 |
| Koin maks disimpan | 20 |

### 8 Kartu Unit
| # | Nama | Tier | Cost | HP | ATK | Init | Range | Ability |
|---|---|---|---|---|---|---|---|---|
| 1 | Scout | 1 | 1 | 3 | 1 | 7 | 1 | — |
| 2 | Warrior | 1 | 2 | 8 | 2 | 3 | 1 | — |
| 3 | Archer | 1 | 2 | 4 | 3 | 5 | 3 | — |
| 4 | Berserker | 2 | 3 | 6 | 5 | 6 | 1 | — |
| 5 | Knight | 2 | 4 | 14 | 3 | 2 | 1 | Taunt |
| 6 | Mage | 2 | 4 | 5 | 4 | 4 | 3 | Splash |
| 7 | Golem | 3 | 6 | 25 | 4 | 1 | 1 | Taunt |
| 8 | Dragon | 3 | 6 | 10 | 6 | 3 | 3 | Splash |

### Ability
- **Taunt**: musuh dipaksa serang unit ini duluan.
- **Splash**: serangan kena target + 1 kotak sekitar.

### Upgrade
- 3 kartu sama → level 2 (stat ×1.5)
- 3 level 2 → level 3 (stat ×2)

### Wave (skala musuh)
| Wave | Musuh | Stat |
|---|---|---|
| 1–2 | 2 unit | tier 1 |
| 3–4 | 3 unit | tier 1–2 |
| 5–6 | 4 unit | tier 2 |
| 7–9 | 5 unit | tier 2–3 |
| 10 | 6 unit (bos) | tier 3 ×1.5 |

### Combat Loop
1. Urutkan unit hidup by initiative (besar → kecil).
2. Tiap unit: ada musuh di range → serang; nggak → maju 1 kotak.
3. HP ≤ 0 → mati.
4. Ulangi sampai satu sisi habis.

## 7. Milestone 4 Minggu

| Minggu | Target |
|---|---|
| 1 | Grid + beli kartu + unit muncul di layar |
| 2 | Auto-battle jalan (initiative + AI) + wave |
| 3 | UI jadi + reward/upgrade + ghost deck |
| 4 | Polish, balance, testing, siap demo |

**Aturan**: setelah minggu 3 JANGAN tambah fitur baru.

## 8. Tech

- Godot 4 (GDScript), 2D
- Export ke Windows `.exe` (~20–40 MB)
