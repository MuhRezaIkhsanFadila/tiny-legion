# Catatan Balance — Tiny Legion

Build uji: `snapshot-20261111-2115` (Godot 4.7.2.stable.official.ed1daf0bf).
Sumber data: `scripts/card_data.gd` (12 kartu), `scripts/mission_data.gd` (5 misi x 5 slot).
Mesin uji: `scripts/combat_engine.gd` + `scripts/synergy.gd`, dijalankan lewat probe
sementara `_bal_probe.gd` di root repo (sudah dihapus setelah dipakai, lihat bagian Validasi).

## Metode

- 30 sesi simulasi engine: 5 misi x 3 seed (1001, 2002, 3003) x 2 profil deck.
- Profil **progresif**: deck dibangun dari tier rendah ke tinggi, satu pembelian per misi
  dan satu upgrade level per kemenangan (lihat buku besar koin).
- Profil **hemat**: tidak pernah membeli tier 2/3; deck tetap
  `bot, drone, sniper, drone, bot` level 1 di semua misi. Ini batas bawah kesulitan.
- Kedua tim memakai bonus `Synergy.compute()` seperti `main.gd` (bonus dipasang di
  `entry.bonus`, `CombatEngine.unit_state` menggabungkannya), baris depan = slot 1-2,
  baris belakang = slot 3-5. Tidak ada bonus yang dihitung manual.
- Metrik tiap sesi: pemenang, jumlah aksi, unit pemain selamat, sisa HP agregat kedua tim.
  Semua angka di `playtest-sessions.csv` adalah keluaran engine, bukan perkiraan.
- Seed di CSV adalah seed mentah yang diberikan ke `simulate()`. Di game seed efektif
  adalah `rng_seed + mission*1009 + consecutive_losses*7919` (`main.gd:462`).

### Buku besar koin (dasar pemilihan deck profil progresif)

| Misi | Pembelian | Biaya | Koin sebelum -> sesudah | Upgrade dipilih | Deck |
|---|---|---:|---|---|---|
| 1 | drone, bot | 3 | 8 -> 5 (+6 = 11) | bot L2 | bot1, drone1, sniper1, drone1, bot1 |
| 2 | blade | 3 | 11 -> 8 (+6 = 14) | blade L2 | bot2, drone1, blade1, sniper1, drone1 |
| 3 | guard | 4 | 14 -> 10 (+6 = 16) | sniper L2 | guard1, bot2, blade2, sniper1, drone1 |
| 4 | artillery | 4 | 16 -> 12 (+6 = 18) | guard L2 | guard1, bot2, blade2, sniper2, artillery1 |
| 5 | titan | 6 | 18 -> 12 (menang = champion, tanpa reward) | - | titan1, guard2, blade2, sniper2, artillery1 |

Deck di CSV adalah deck sesudah upgrade misi sebelumnya; pembelian misi berjalan baru
masuk deck pada misi berikutnya. Karena itu deck misi 1 masih `bot1, drone1, sniper1,
drone1, bot1` dan deck misi 4 memakai sniper L2.

## Hasil Ukur (30 sesi)

Distribusi: **18 menang pemain, 12 menang musuh, 0 seri**.
**15 dari 30 sesi berhenti di batas 60 aksi** dan diputus rasio HP: M1 (6 sesi),
M3 (6 sesi), M5 profil progresif (3 sesi).

| Misi | Profil progresif | Profil hemat |
|---|---|---|
| 1 Orientation Circuit | menang 3/3, 60 aksi (batas), 3 unit hidup, HP 219/218/218 dari 402 (54%) vs musuh 120/402 (30%), 1 unit musuh hidup | menang 3/3, 60 aksi (batas), angka identik karena deck sama |
| 2 Momentum Forum | menang 3/3, 39/41/40 aksi (KO), 5 unit hidup, HP 246/240/240 dari 372 | kalah 3/3, 34/35/35 aksi, 0 unit hidup, musuh 5 unit |
| 3 Fortress Seminar | menang 3/3, 60 aksi (batas), 5 unit hidup, HP 577-579 dari 622 (93%), musuh sisa 2 unit | kalah 3/3, 60 aksi (batas), 3 unit hidup, HP 181-186 dari 402 (46%) vs musuh 611-620 dari 920 (67%) |
| 4 Technique Lab | menang 3/3, 38 aksi (KO), 4 unit hidup, HP 425 dari 667 | kalah 3/3, 32/33/33 aksi, 0 unit hidup, musuh 4 unit |
| 5 Campus Championship | menang 3/3, 60 aksi (batas), 4 unit hidup, HP 258/361/236 dari 781 (33/46/30%), musuh sisa 1 unit, 282/270/281 dari 1119 (25/24/25%) | kalah 3/3, 38/38/39 aksi, 0 unit hidup, musuh 5 unit |

Misi dengan hasil seragam di keenam sesi: **M1 selalu menang pemain**, dan itu lewat rasio
HP, bukan KO. M2-M5 selalu menang untuk profil progresif dan selalu kalah untuk profil
hemat, jadi hasil ditentukan satu pembelian kartu, bukan variasi seed.

### Tujuan dan Hasil Ukur

| Tujuan | Target | Hasil ukur (30 sesi) | Status |
|---|---|---|---|
| Misi bisa diselesaikan pemain yang bermain wajar | 5/5 misi menang dengan profil progresif | 15/15 sesi progresif menang | tercapai |
| Misi memberi tekanan nyata | minimal 4 dari 5 misi bisa dikalahkan | 4/5 misi kalah dengan profil hemat (M2-M5) | tercapai |
| Pertarungan berakhir dengan KO, bukan batas aksi | 0 sesi menyentuh batas 60 aksi | 15/30 sesi (M1, M3, M5-progresif) menyentuh batas 60 aksi dan diputus rasio HP | gagal |
| Misi 1 ramah pemula tetapi mengajarkan counter | menang tanpa terasa mustahil, ada unit musuh tumbang | menang 6/6, tetapi 60 aksi dan 1 unit musuh masih hidup | gagal sebagian |
| Bos misi 5 menuntut margin, bukan keberuntungan | selisih jelas (lebih dari 1 unit atau lebih dari 25% HP) | 1 unit musuh hidup; selisih rasio HP 8/22/5 poin (33-46% vs 24-25%) | belum tercapai penuh |
| Hasil tidak bergantung pada satu lemparan RNG | variasi antar seed di bawah 10% | M2-M4 variasi HP 0-9 poin; M5 variasi HP pemain 236-361 dari 781 = 16% | gagal di M5 |
| Durasi pertarungan naik bertahap | 30-50 aksi, misi akhir paling panjang | 32-41 aksi pada sesi KO; 60 aksi pada M1, M3, M5-progresif | gagal |

Koreksi terhadap catatan versi sebelumnya: klaim "variasi HP antar seed 0-15 poin
(maksimal 3,7%)" tidak cocok dengan CSV-nya sendiri (M5 progresif 258/361/236). Angka
yang benar: variasi terbesar ada di M5, 125 poin HP = 16% dari 781.

### Reproduksibilitas terhadap CSV lama

Probe dijalankan ulang dari kondisi final (titan hp 28, turret hp7/atk4/init4) dan
menghasilkan **30 baris identik dengan CSV sebelumnya pada semua kolom kecuali
`build_id`**. Artinya CSV lama tidak basi: angkanya sudah keluar dari stat final.
Bukti silang dari total HP efektif musuh: M5 = 1119 (titan 333; dengan hp 35 hasilnya 403
dan total 1190) dan M4 = 608 (turret 101; dengan hp 9 totalnya 623). CSV lama sudah
memuat 1119 dan 608, jadi tidak ada sisa angka titan 35 atau turret lama. Yang berubah
di iterasi ini hanya `build_id` -> `snapshot-20261111-2115`.

### Retry setelah kalah (dicatat, kode tidak diubah)

`main.gd:462` memakai `rng_seed + mission*1009 + consecutive_losses*7919`, jadi retry
memutar pertempuran dengan seed berbeda. Diuji 3 attempt (rng_seed 1001) untuk deck hemat:

| Misi | attempt 0 | attempt 1 | attempt 2 |
|---|---|---|---|
| 3 | seed 4028, enemy, 60 aksi, HP pemain 183/402 | seed 11947, enemy, 60 aksi, 182/402 | seed 19866, enemy, 60 aksi, 166/402 |
| 5 | seed 6046, enemy, 38 aksi, musuh 977/1119 | seed 13965, enemy, 39 aksi, musuh 988/1119 | seed 21884, enemy, 39 aksi, musuh 981/1119 |

Retry memang menghasilkan battle berbeda (HP dan aksi bergeser), tetapi pemenang tetap
sama di 6 sampel ini. Retry menggeser damage, bukan memperbaiki matchup yang kalah.

## Perubahan

Dua baris sudah **DITERAPKAN** pada iterasi roster 12 kartu: `titan.hp` 35 -> 28 dan
`turret` hp9/atk6/init3 -> hp7/atk4/init4. Semua baris lain adalah **USULAN yang belum
diterapkan**; tidak ada kode atau data yang diubah pada iterasi ini.

| Data | Nilai sekarang | Nilai usulan | Status | Alasan / sesi pendukung |
|---|---:|---:|---|---|
| `guard.hp` | 31 (HP efektif 216) | 26 (186) | USULAN | PS-013..015: pemain 5/5 unit hidup di 93% HP setelah 60 aksi, 2 guard/bot musuh masih berdiri; 216 HP butuh sekitar 12 pukulan blade L2 (19 damage) |
| misi 3 slot 4 | guard L2 | artillery L2 | USULAN | M3 total HP musuh 920 dengan ATK rendah; dua guard + dua bot membuat misi jadi adu tembok (PS-013..018) |
| `titan.hp` | 28 (HP efektif 198) | - | DITERAPKAN | sebelumnya 35 (240); titan L3 sendirian menyerap 403 HP efektif dan membuat bos berakhir di batas aksi |
| misi 5 slot 2 level | bomber L3 | bomber L2 | USULAN | PS-025..027: total HP musuh 1119 vs pemain 781; bos hanya diputus tiebreak |
| `bomber.cost` | 6 | 5 | USULAN | duel per koin 3,57; tidak ada alasan ekonomi membeli bomber selain slot terakhir |
| `titan.cost` | 6 | 5 | USULAN | duel per koin 4,05 (turun dari 4,69 setelah hp 28); pemain membelinya karena HP, bukan damage |
| `artillery.cost` | 4 | 3 | USULAN | duel per koin 4,71 dengan `range` 3 yang tidak dipakai `combat_engine.gd` |
| `sniper.init` | 5 | 4 | USULAN | sniper biaya 2 punya duel per koin 8,70 dan menembak baris belakang lewat `marksman` |
| misi 1 slot 5 | bot L1 baris belakang | sniper L1 baris belakang | USULAN | PS-001..006: 2 bot + 2 drone + 1 sniper terlalu pasif, tidak pernah KO |
| `turret` hp/atk/init | 7/4/4 | - | DITERAPKAN | sebelumnya 9/6/3; duel per koin turret kini 3,41, terendah dari 12 kartu (lihat masalah #8) |
| Batas aksi pertarungan | 60 aksi (engine) | 45 aksi + sudden death | USULAN, butuh persetujuan ketua tim | 15/30 sesi diputus rasio HP; menyentuh `combat_engine.gd` |

## Masalah yang Ditemukan

| # | Masalah | Sesi pendukung | Usulan |
|---|---|---|---|
| 1 | 15 dari 30 sesi berakhir di batas 60 aksi, pemenang ditentukan rasio HP bukan KO | PS-001..006 (M1), PS-013..018 (M3), PS-025..027 (M5) | turunkan HP guard/titan; evaluasi batas aksi di engine |
| 2 | Misi 1 tidak pernah KO: 6/6 sesi 60 aksi, 1 unit musuh hidup, HP pemain 54% vs musuh 30% | PS-001..006 | ganti satu bot baris belakang dengan sniper |
| 3 | Misi 3 adu tembok: progresif menang 5/5 unit di 93% HP tetapi musuh sisa 2 unit setelah 60 aksi; hemat kalah lewat rasio HP padahal 3 unit masih hidup | PS-013..015, PS-016..018 | kurangi satu guard musuh, ganti artillery; `guard.hp` 31 -> 26 |
| 4 | Jurang antar profil: M2 progresif menang 5/5 unit dalam 39-41 aksi, hemat kalah 0/5 dalam 34-35 aksi; tidak ada hasil tengah | PS-007..009 vs PS-010..012; PS-022..024 | naikkan ATK musuh M2 sedikit atau turunkan biaya blade; uji profil "beli 1 kartu" |
| 5 | Bos M5 tetap diputus tiebreak: 33/46/30% vs 25/24/25% HP, 1 unit musuh hidup; variasi seed 125 poin HP (16%) melebihi target 10% | PS-025..027 | bomber L3 -> L2; kalau masih seri perlu aturan sudden death |
| 6 | Seed hampir tidak berpengaruh di M1-M4 (variasi 0-9 poin HP, aksi bergeser 1-2), tetapi berpengaruh di M5 (16%) | PS-001..003, PS-007..009, PS-025..027 | jangan pakai seed sebagai alat uji variasi di M1-M4; uji variasi lewat komposisi deck |
| 7 | Ekonomi longgar: pemasukan 8 + 4x6 = 32 koin, pembelian wajar 20 koin, sisa 12 koin tanpa sink. `coins` tidak dibatasi kode walau README menyebut maksimum 20 | buku besar koin; deck M5 menyisakan 12 koin | turunkan reward menang ke +4, atau tambah sink |
| 8 | Nilai per koin tidak rata: drone 9,65 dan sniper 8,70 vs turret 3,41, bomber 3,57, titan 4,05. Setelah tuning, turret jadi kartu termahal per poin | tabel lampiran | sesuaikan biaya tier 2/3; turret cost 5 -> 4 perlu ditinjau ulang |
| 9 | `range` tidak dipakai `combat_engine.gd` (hanya `card_duel_engine.gd`); sniper dan artillery bertarung seperti unit jarak 1 di simulasi 5v5 | semua sesi; artillery M4 hanya 4/5 unit selamat | pakai `range` di engine, atau turunkan biaya unit jarak jauh |
| 10 | Retry memutar battle berbeda tetapi tidak mengubah pemenang pada 6 sampel (M3, M5, attempt 0-2) | tabel retry di atas | retry tidak boleh jadi jalan keluar dari matchup yang kalah; perbaiki datanya, bukan seed-nya |

## Lampiran: Nilai Statistik per Kartu

`hp_eff` = 30 + hp x 6 dan `atk_eff` = atk x 3 + 4 (formula `CombatEngine.unit_state`
level 1 bintang 1). `duel_base` = `CardDuelEngine.calculate_base`
(0,55 hp + 1,8 atk + 0,9 init + 0,8 range). Dihitung dari `CardData.CARDS` saat ini.

| card | tier | cost | hp_eff | atk_eff | duel_base | duel per koin | hp_eff per koin |
|---|---:|---:|---:|---:|---:|---:|---:|
| drone | 1 | 1 | 48 | 7 | 9,65 | 9,65 | 48,0 |
| bot | 1 | 2 | 120 | 10 | 15,35 | 7,68 | 60,0 |
| sniper | 1 | 2 | 66 | 16 | 17,40 | 8,70 | 33,0 |
| racer | 1 | 1 | 54 | 10 | 12,90 | 12,90 | 54,0 |
| wasp | 1 | 2 | 60 | 13 | 15,15 | 7,58 | 30,0 |
| blade | 2 | 3 | 60 | 19 | 17,95 | 5,98 | 20,0 |
| hammer | 2 | 3 | 138 | 16 | 19,70 | 6,57 | 46,0 |
| guard | 2 | 4 | 216 | 13 | 25,05 | 6,26 | 54,0 |
| artillery | 2 | 4 | 72 | 19 | 18,85 | 4,71 | 18,0 |
| turret | 2 | 5 | 72 | 16 | 17,05 | 3,41 | 14,4 |
| titan | 3 | 6 | 198 | 16 | 24,30 | 4,05 | 33,0 |
| bomber | 3 | 6 | 90 | 22 | 21,40 | 3,57 | 15,0 |

## Berkas dan Status

- `cards.csv`: 12 baris, kolom `card_id,name,tier,cost,hp,attack,initiative,range,type,skill,element,notes`.
  Nilai statistik identik dengan `CardData.CARDS` (0 mismatch, termasuk `titan.hp` 28).
  Tiga baris (racer, hammer, bomber) sebelumnya punya koma tanpa kutip di `notes` sehingga
  terbaca sebagai 13 kolom; sudah dikutip ulang, teks tidak berubah.
- `missions.csv`: 25 baris (5 misi x 5 slot), cocok dengan `MissionData.MISSIONS` (0 mismatch).
- `playtest-sessions.csv`: 30 sesi engine, `build_id` `snapshot-20261111-2115`, tanggal
  2026-11-11, tester `simulasi engine (bot)`.
- `waves.*.translation` (7 file) masih yatim karena `waves.csv` dihapus; belum dihapus
  karena milik alur lokalisasi.
- `README.md` dan `HANDOFF.md` di folder ini masih menyebut 10 wave, koin awal 5, menang
  +8 koin, kalah -10 HP, maksimal 4 unit, dan reroll 1 koin. Semua angka itu tidak cocok
  dengan kode saat ini (5 misi, koin awal 8, menang +6, kalah -15 HP, 5 unit). Tidak
  diubah karena di luar empat berkas tugas.

## Migrasi roster 8 -> 12 dan tuning v3

Runtime sekarang memiliki 12 kartu: delapan hero inti dan empat varian `racer`, `wasp`,
`hammer`, `turret`. Kebijakan kemenangan inti tetap 2..5 dari 7 matchup. Untuk katalog
12 kartu, rasio yang sama dihitung ulang menjadi `ceil(2/7 * 11) = 4` dan
`floor(5/7 * 11) = 7`; assertion proporsi ini hidup di `tests/test_balance.gd`, bukan
angka longgar yang menggantikan kebijakan lama.

Tuning yang diterapkan setelah simulasi formula `CardDuelEngine`: `turret` `hp 9 -> 7`,
`atk 6 -> 4`, `init 3 -> 4` (neutral 26.85 -> 23.05), sehingga kartu cost 6 `bomber`
(23.98) tidak lagi lebih lemah dari cost 5 turret pada ambang 90%. `titan.hp` `35 -> 28`
(neutral 28.15 -> 24.30; `duel_base` runtime 24,30) mengurangi dominasi tier 3. Hasil
12 kartu: semua memenuhi power monotonic 90%, efisiensi koin menurun berdasarkan cost,
dan kemenangan 4..7 dari 11; core tetap 2..5 dari 7.

| Kartu | Neutral | Menang / 11 |
|---|---:|---:|
| drone | 15.05 | 4 |
| bot | 17.83 | 4 |
| sniper | 17.40 | 4 |
| racer | 15.22 | 5 |
| wasp | 20.55 | 6 |
| blade | 21.18 | 7 |
| hammer | 22.67 | 5 |
| guard | 25.05 | 7 |
| artillery | 24.85 | 7 |
| turret | 23.05 | 5 |
| titan | 24.30 | 6 |
| bomber | 23.98 | 6 |

Verifikasi lama (catatan, tidak dijalankan ulang di iterasi ini): balance 8/8,
card_elements 4/4, expanded_roster 5/5. Full suite melaporkan 214/214, tetapi ada runtime
error di `test_card_duel_flow.gd:14` karena `EXPECTED_SKILLS` belum mencakup racer, jadi
PASS tes itu bukan bukti valid. Iterasi ini tidak menyentuh tes.

## Validasi

```
$ C:/Users/User/Downloads/Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://_bal_probe.gd
Godot Engine v4.7.2.stable.official.ed1daf0bf
###CARD ...    12 baris
###MISSION ... 25 baris
###SESSION ... 30 baris
#contoh  ###SESSION  1  progresif  Bot L1 > Drone L1 > Sniper L1 > Drone L1 > Bot L1  player  1001  60  3  219  402  1  120  402
#contoh  ###RETRY    5  1  13965  enemy  39  0  402  988  1119
```

Probe `_bal_probe.gd` dihapus setelah eksekusi. Verifikasi ulang dengan Python
(`csv.reader` / `csv.DictReader`):

```
playtest-sessions.csv: 30 baris data, 30 session_id unik, 0 sel kosong pada 11 kolom wajib
cards.csv: 12 baris, 12 kolom seragam, 0 mismatch terhadap CardData (12 kartu)
missions.csv: 25 baris, 8 kolom seragam, 0 mismatch terhadap MissionData (25 slot)
```

TDD: iterasi ini hanya regenerasi data uji dan catatan; tidak ada tes, kode, atau rumus
engine yang diubah, dan tidak ada assertion yang dihapus.
