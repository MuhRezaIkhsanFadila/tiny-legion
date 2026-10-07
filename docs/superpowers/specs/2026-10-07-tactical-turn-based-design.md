# Spec Desain — Tiny Legion: Tactical Turn-Based (Non-Auto)

Tanggal: 2026-10-07
Status: Draft untuk review
Pengubah utama: dari *auto-battler* menjadi *tactical turn-based*.

## 1. Tujuan

Mengubah inti pertarungan dari otomatis menjadi **kontrol penuh per unit**, supaya
pemain menyusun strategi dan berpikir untuk memenangkan tiap gelombang — bukan
sekadar menonton. Target pemain 11–15 tahun, jadi aturan harus jelas dan konkret.

## 2. Ruang Lingkup

Berubah:
- `battle_engine.gd`: dari 1 ronde otomatis per `tick()` menjadi **satu aktivasi unit
  per langkah**, menunggu input saat giliran unit pemain.
- Tambah autoload `GameState`, `BoardManager`, `ShopManager`.
- Tambah scene UI (menu, HUD, draft, placement, battle, reward, game over).
- Perluas kontrak signal.

Tetap (frozen, tidak diubah):
- `card_data.gd` — struktur & stat kartu.
- `unit.gd` — field dasar (boleh ditambah field runtime, lihat §6).
- `battle_engine.gd` interface publik: `start_battle()`, `tick()`, `player_pos()`,
  `enemy_pos()`, signal `unit_attacked/unit_moved/unit_died/battle_finished`.
- `wave_manager.gd` interface: `generate_wave(wave)`.

Di luar lingkup (bukan sekarang):
- Multiplayer/online.
- Ghost deck (stretch, dikerjakan setelah menang total stabil).
- Aset seni (task tim).

## 3. Model Permainan

### 3.1 Alur fase
```
MENU ─▶ DRAFT ─▶ PLACEMENT ─▶ BATTLE ─▶ REWARD ─┬─(menang & wave<10)─▶ DRAFT (wave+1)
                                                 ├─(kalah & hp>0)────▶ DRAFT (wave+1)
                                                 ├─(menang wave 10)──▶ WIN
                                                 └─(hp<=0)───────────▶ GAME OVER
```
- Nyawa awal 100, koin awal 5, koin maks 20.
- Menang: +8 koin. Kalah: −10 nyawa, +4 koin.
- Menang total: kalahkan bos wave 10.

### 3.2 Giliran: interleaved by initiative
- Semua unit (dua kubu) diurutkan menurun berdasarkan `init`.
- Unit dengan `init` tertinggi bertindak lebih dulu.
- Giliran milik **unit pemain** → tunggu input. Giliran unit **musuh** → AI bertindak, lalu lanjut.
- Setelah semua unit hidup bertindak → **ronde baru**: urutkan ulang, reset `has_moved`/`has_acted` tiap unit.
- Efek racun tetap ditick saat aktivasi unit yang terkena (perilaku lama, tidak diubah).

### 3.3 Aksi per unit
Satu aktivasi = **gerak (opsional) lalu serang (opsional jika ada target dalam range)**.
- Batas gerak diturunkan dari `type` kartu (tanpa ubah `card_data.gd`):
  - `speed` = 3, `technique` = 2, `power` = 1, tidak dikenal = 1.
- Gerak: 1 langkah = 1 kotak ortogonal (atas/bawah/kiri/kanan). Tidak boleh menembus
  kotak terisi atau keluar papan 8×4.
- Serang: setelah gerak, unit boleh menyerang satu musuh dengan jarak Manhattan ≤ `range`.
- Pemain boleh **melewati** gerak dan/atau serang, lalu akhiri giliran.

### 3.4 Aturan serangan (pakai logika yang sudah ada)
- `damage = round(atk × type_bonus)`, dengan matchup `power > speed > technique > power` (×1.5).
- Ability: `splash` (target + kotak sekitar), `freeze` (stun 1 giliran), `poison` (+2 racun/turn).
- `taunt`: bila ada unit taunt musuh dalam range, unit **wajib** menargetkan taunt itu.
- HP ≤ 0 → unit mati, kotak dibebaskan, signal `unit_died`.

### 3.5 Kondisi selesai
- Satu kubu habis → `battle_finished(winner)` (`"player"` / `"enemy"`).
- Batas `MAX_ROUNDS` (mis. 50) tercapai → `"draw"`.
- Hasil battle diteruskan ke `GameState.apply_reward(winner)`.

## 4. Arsitektur Teknis

### 4.1 Autoload (`project.godot`)
| Autoload | Script | Peran |
|---|---|---|
| `GameState` | `game_state.gd` | fase, ronde, nyawa, koin, wave, hasil |
| `BattleEngine` | `battle_engine.gd` | simulasi taktis + state input |
| `BoardManager` | `board.gd` | grid penempatan 4×4 pemain |
| `ShopManager` | `shop.gd` | draft/toko + upgrade |

### 4.2 `BattleEngine` — perubahan state
Field baru:
```
var units: Array[Unit]          # semua unit di papan
var order: Array[Unit]          # urutan aktivasi ronde ini
var order_index: int            # unit yang sedang/akan bertindak
var awaiting_input: bool        # true = menunggu aksi pemain
var round_count: int
var cells: Dictionary           # Vector2i -> Unit (dipertahankan)
```
Metode baru:
```
get_active_unit() -> Unit
begin_next_activation() -> void     # dipanggil internal oleh tick()
player_move(unit, to_pos) -> bool
player_attack(unit, target) -> bool
end_activation() -> void            # akhiri giliran unit aktif, maju ke berikutnya
player_end_turn() -> void           # alias end_activation() untuk UI
```
`tick()` (dipertahankan, semantik baru):
- Maju satu langkah aktivasi.
- Jika unit aktif milik pemain → set `awaiting_input = true`, emit `await_player_input(unit)`, berhenti.
- Jika unit aktif milik musuh → jalankan AI (`_ai_action`), lalu `end_activation()`.
- Jika ronde selesai → mulai ronde baru.

AI musuh: reuse `_priority_targets`, `_nearest`, `_dist`, `_move_toward`, `_attack`,
`_type_bonus`, `_apply_ability` yang sudah ada.

### 4.3 `GameState`
```
var phase: int            # enum Phase { MENU, DRAFT, PLACEMENT, BATTLE, REWARD, GAME_OVER, WIN }
var player_hp: int = 100
var coins: int = 5
var wave: int = 1
var winner: String = ""
var hand: Array = []

set_phase(phase) -> void
apply_reward(winner) -> void      # +8 / -10 hp +4
add_coin(n) -> void               # clamp ke COIN_MAX
spend_coin(n) -> bool             # false jika koin kurang
next_wave() -> void
reset_run() -> void
is_game_over() -> bool
```
Konstanta: `HP_START=100`, `COIN_START=5`, `COIN_MAX=20`, `COIN_WIN=8`, `COIN_LOSE=4`,
`HP_LOSS=10`, `WAVES_TOTAL=10`.

### 4.4 `BoardManager` (`board.gd`)
```
var grid: Dictionary     # Vector2i -> Unit
place_unit(card_id, pos) -> bool
move_unit(unit_id, pos) -> bool
remove_unit(unit_id) -> bool
get_units() -> Array
clear() -> void
```
- Posisi lewat `BattleEngine.player_pos(x, y)`.
- emisi `board_updated(units)` setiap perubahan.

### 4.5 `ShopManager` (`shop.gd`)
```
var offers: Array        # 5 kartu
roll_shop() -> void      # isi offers
buy_card(card_id) -> bool
reroll() -> bool         # GameState.spend_coin(1) lalu roll_shop()
```
- `buy_card` memanggil `GameState.spend_coin(cost)`, lalu menaruh kartu ke `GameState.hand`.
- Upgrade otomatis: 3 kartu `id` sama → 1 unit lv2; 3 lv2 → 1 lv3 (stat ×1.5 / ×2, `unit.gd` sudah dukung).

### 4.6 Daftar Signal final
| Sumber | Signal | Payload |
|---|---|---|
| BattleEngine | `unit_attacked` | (attacker, target, dmg, ability) |
| BattleEngine | `unit_moved` | (unit, from, to) |
| BattleEngine | `unit_died` | (unit) |
| BattleEngine | `battle_finished` | (result: Dictionary) |
| BattleEngine | `await_player_input` | (unit) **baru** |
| BattleEngine | `activation_changed` | (unit) **baru** |
| GameState | `phase_changed` | (phase) **baru** |
| GameState | `coin_changed` | (coins) **baru** |
| GameState | `hp_changed` | (hp) **baru** |
| GameState | `wave_changed` | (wave) **baru** |
| GameState | `game_over` | (winner) **baru** |
| BoardManager | `board_updated` | (units) **baru** |
| ShopManager | `shop_updated` | (offers) **baru** |
| ShopManager | `purchase_failed` | (reason: String) **baru** |

Aturan: semua perubahan state lewat signal; tidak ada pembacaan variabel lintas
kelompok secara langsung.

## 5. Alur Input UI (Battle)

1. UI dengar `await_player_input(unit)` → aktifkan unit, sorot kotak yang bisa dicapai.
2. Pemain klik kotak tujuan → `BattleEngine.player_move(unit, to)` → sorot target dalam range.
3. Pemain klik musuh → `BattleEngine.player_attack(unit, target)`.
4. Pemain klik "Akhiri Giliran" → `player_end_turn()`.
5. UI panggil `tick()` untuk lanjut ke aktivasi berikutnya.
6. Animasi memakai `unit_attacked/unit_moved/unit_died`.

## 6. Data Model

`Unit` (tambahan runtime, tidak mengubah field frozen):
```
var has_moved: bool = false
var has_acted: bool = false
```
`CARD`, `UNIT`, `PLAYER`, `BOARD`, `DECK`, `SHOP`, `WAVE`, `MATCH` — sesuai `kontrak.md` §4,
dengan `MATCH.phase` kini dipakai nyata.

## 7. Pembagian Kerja

Yang dikerjakan otomatis (AI):
- `game_state.gd`, `board.gd`, `shop.gd`, konversi `battle_engine.gd`, semua scene UI,
  wiring signal, `project.godot`.

3 task untuk tim:
1. **Art & animasi** — 8 sprite robot + idle/attack/move/death + FX + aset UI.
2. **Balance & tuning** — stat 8 kartu, scaling wave, bos wave 10, `balance.md`.
3. **QA + packaging** — testing manual, pelaporan bug, export `.exe`.

Alasan: 3 task itu butuh gambar, judgement playtest, dan eksekusi manual — di luar
kemampuan otomatis.

## 8. Urutan Implementasi

1. `GameState` + signal dasar.
2. Konversi `BattleEngine` ke taktis (state aktivasi + input).
3. `BoardManager`.
4. `ShopManager`.
5. Scene UI + wiring signal.
6. Integrasi end-to-end (menu → 10 wave → win/lose) + `project.godot` autoload.

## 9. Kriteria Selesai (Acceptance)

- [ ] Bisa main penuh: MENU → DRAFT → PLACEMENT → BATTLE → REWARD → sampai WIN/GAME OVER.
- [ ] Tiap giliran unit pemain menunggu input; unit musuh dijalankan AI.
- [ ] Gerak mengikuti batas `type`; serang mengikuti `range` + matchup + ability.
- [ ] 3 kartu sama → lv2; 3 lv2 → lv3.
- [ ] Koin terpotong lewat `GameState.spend_coin`; koin tidak melebihi 20.
- [ ] Nyawa 0 → GAME OVER; bos wave 10 tumbang → WIN.
- [ ] Semua perubahan state lewat signal (tidak ada akses langsung lintas sistem).

## 10. Risiko

- **Beban UI naik** — input per-unit + highlight. Mitigasi: UI sederhana (klik kotak, sorot warna).
- **Perubahan kontrak** — `kontrak.md` §6 Combat Loop lama harus mengganti. Mitigasi: update `kontrak.md` bersamaan dengan spec ini.
- **Balance taktis** — tactical bisa jadi terlalu panjang. Mitigasi: `MAX_ROUNDS` + tuning oleh tim.
- **`card_data.gd` frozen + `move` dari `type`** — kalau nanti butuh batas gerak beda per kartu, perlu rapat.
