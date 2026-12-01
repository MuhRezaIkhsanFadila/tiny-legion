# Tiny Legion: Card Duel v2 Design

Tanggal: 2026-10-28
Status: Disetujui untuk implementasi bertahap
Menggantikan sebagian: `2026-10-14-family-card-duel-design.md` (bagian 5, 6, dan 12)
Target pemain: usia 10-15 tahun

## 1. Ringkasan

Duel kartu v1 sudah berjalan penuh (60/60 tes lulus) tetapi punya tiga masalah
terukur:

1. **Ekonomi terbalik.** Skor Titan (6 koin) hanya 19,5 sementara Drone (1 koin)
   22,05; Bot kalah di 7 dari 7 matchup dan Guard menang 1 dari 7. Pemain yang
   membeli kartu mahal justru melemah.
2. **Keputusan terlalu tipis.** Kartu musuh terlihat dan prediksi selalu
   ditampilkan, sehingga pilihan optimal selalu kelihatan.
3. **Scope rilis belum selesai.** Belum ada save/Continue, lokalisasi ID/EN,
   menu lengkap, pembersihan kode grid, dan build Windows.

v2 memperbaiki ketiganya dalam tiga tahap yang tidak saling memblokir.

## 2. Prinsip Desain

- Kartu mahal harus **lebih kuat secara absolut**, kartu murah **lebih efisien
  per koin**. Slot deck terbatas lima, jadi keduanya punya alasan dipakai.
- Tidak ada kartu yang menang lebih dari 5 dari 7 matchup, dan tidak ada kartu
  yang menang kurang dari 2 dari 7.
- Modifier tipe harus tetap menentukan di semua tier: selisih kekuatan antar
  kartu dibatasi maksimum 1,8x.
- Prediksi harus **jujur**: label `UNGGUL` tidak boleh kalah walaupun variasi
  RNG terburuk terjadi, dan `BERISIKO` tidak boleh menang pada variasi terbaik.
- Semua perubahan tetap dapat dijelaskan ke pemain lewat breakdown.

## 3. Rumus v2

```text
base_power =
    HP × 0.55
  + ATK × 1.8
  + Initiative × 0.9
  + Range × 0.8
```

Perubahan dari v1: HP naik (0.35 → 0.55) agar kartu tank berfungsi, ATK turun
(2.0 → 1.8), Initiative turun (1.25 → 0.9), Range turun (1.5 → 0.8) agar kartu
jarak jauh tidak otomatis menang.

Modifier level (tidak berubah): `×1.0`, `×1.5`, `×2.0`.

Matchup tipe (tidak berubah arah, hanya besar):

| Relasi | Modifier v1 | Modifier v2 |
|---|---|---|
| Advantage | ×1.25 | ×1.25 |
| Disadvantage | ×0.85 | ×0.75 |

Skill v2:

| Skill | Efek v2 |
|---|---|
| Overclock | Tambah `Initiative × 0.9` (initiative dihitung dua kali) |
| Bulwark | Kontribusi HP +30% |
| Marksman | ATK +35% saat melawan Power |
| Cleave | Final power ×1.18 |
| Fortress | Bonus advantage lawan dibatasi menjadi ×1.10 |
| Barrage | Tambah `Range × 2.0` |
| Unbreakable | Abaikan modifier disadvantage |
| Demolition | Final power ×1.15, kontribusi HP −10% |

Urutan kalkulasi tidak berubah: base → level → tipe → skill → variasi RNG
(±5%, dibulatkan satu desimal).

## 4. Tabel Kartu v2

| Kartu | Tipe | Cost | HP | ATK | Init | Range | Skill |
|---|---|---|---|---|---|---|---|
| Drone | speed | 1 | 3 | 1 | 6 | 1 | Overclock |
| Bot | power | 2 | 15 | 2 | 3 | 1 | Bulwark |
| Sniper | technique | 2 | 6 | 4 | 5 | 3 | Marksman |
| Blade | speed | 3 | 5 | 5 | 6 | 1 | Cleave |
| Guard | power | 4 | 31 | 3 | 2 | 1 | Fortress |
| Artillery | technique | 4 | 7 | 5 | 4 | 3 | Barrage |
| Titan | power | 6 | 35 | 4 | 1 | 1 | Unbreakable |
| Bomber | technique | 6 | 10 | 6 | 3 | 3 | Demolition |

Hasil simulasi v2 (skor netral, tanpa matchup lawan):

| Kartu | Cost | Skor netral | Skor/koin | Menang |
|---|---|---|---|---|
| Drone | 1 | 15,1 | 15,05 | 3/7 |
| Bot | 2 | 17,8 | 8,91 | 2/7 |
| Sniper | 2 | 17,4 | 8,70 | 2/7 |
| Blade | 3 | 21,2 | 7,06 | 4/7 |
| Guard | 4 | 25,1 | 6,26 | 3/7 |
| Artillery | 4 | 24,9 | 6,21 | 5/7 |
| Titan | 6 | 28,1 | 4,69 | 5/7 |
| Bomber | 6 | 24,0 | 4,00 | 4/7 |

Properti yang dikunci oleh tes: kekuatan absolut tidak menurun dengan cost
(toleransi 10%), efisiensi koin menurun dengan cost, tidak ada kartu di luar
rentang 2–5 kemenangan, dan prediksi jujur di semua 56 matchup berurutan.

## 5. Tahap 2 — Kedalaman Duel

### 5.1 Momentum (satu kali per misi)

Pemain mendapat satu token Momentum per misi. Sebelum menekan `MULAI DUEL`,
pemain dapat menyalakan Momentum untuk ronde itu: final power kartu pemain
×1.20. Token hilang setelah dipakai dan tidak kembali sampai misi berikutnya.

Alasan: menciptakan keputusan "pakai sekarang untuk amankan poin, atau simpan
untuk ronde penentuan". Kontrol tetap satu tombol toggle.

Musuh pada misi 4 dan 5 juga memiliki satu Momentum, dan memakainya pada ronde
saat musuh tertinggal skor.

### 5.2 Empat Kartu Baru (total 12)

Tujuannya menyeimbangkan distribusi tipe (v1: 3 power, 3 technique, 2 speed)
dan memperkaya toko. Kartu baru memakai skill yang sudah ada supaya mesin duel
tidak berubah.

| Kartu | Tipe | Cost | HP | ATK | Init | Range | Skill |
|---|---|---|---|---|---|---|---|
| Racer | speed | 1 | 4 | 2 | 7 | 1 | Cleave |
| Wasp | speed | 2 | 5 | 3 | 6 | 2 | Overclock |
| Hammer | power | 3 | 18 | 4 | 2 | 1 | Bulwark |
| Turret | technique | 5 | 9 | 6 | 3 | 3 | Barrage |

Angka final ditentukan lewat tes keseimbangan yang sama seperti v2 (boleh
disesuaikan bila gagal properti 2–5 kemenangan).

### 5.3 Deck Misi 4–5

Deck musuh misi 4 dan 5 memakai kartu baru, dan misi 5 memakai Titan + Hammer
sebagai inti boss.

## 6. Tahap 3 — Menyelesaikan Scope Rilis

### 6.1 Save / Continue

- Berkas: `user://tiny_legion_save.json`.
- Titik autosave: setelah transaksi toko, sebelum misi dimulai, setelah reward.
- Menu `LANJUTKAN` aktif hanya jika save valid.
- Save rusak atau tidak kompatibel: berkas dicadangkan ke `.bak`, pemain
  mendapat pesan, `MAIN BARU` tetap tersedia.
- Yang disimpan: HP markas, koin, nomor misi, koleksi + level, deck, skor misi,
  kartu used, streak kalah, seed RNG, bahasa aktif.

### 6.2 Lokalisasi ID/EN

- Berkas: `scripts/locale.gd` berisi kamus kunci → {id, en}.
- Semua teks UI lewat kunci, tidak ada string literal di `main.gd`.
- Bahasa default Indonesia; tombol `BAHASA` ada di menu dan di dalam layar
  toko; pilihan disimpan di save.

### 6.3 Menu Lengkap

`MAIN BARU`, `LANJUTKAN`, `CARA MAIN`, `BAHASA`, `KELUAR`, plus layar Cara Main
berisi 4 langkah singkat.

### 6.4 Pembersihan Kode Grid

Dihapus karena tidak dipakai alur aktif: `scripts/battle_engine.gd`,
`scripts/unit.gd`, `scripts/wave_manager.gd`, `scripts/arena_frame.gd`,
`scripts/robot_token.gd`, `scripts/campus_building.gd`,
`scripts/state/run_state.gd`, `scripts/arcade_backdrop.gd`,
`tests/test_battle_flow.gd`, `tests/test_run_state.gd`.
`scripts/hero_art.gd` dipertahankan (dipakai `card_duel_view.gd`).

### 6.5 Build Windows

Preset export Windows x86_64, dijalankan dari `dist/`, dan diverifikasi bisa
dibuka di luar editor. Bila template export belum terpasang, tahap ini
dilaporkan gagal secara eksplisit, bukan dianggap selesai.

## 7. Kriteria Selesai per Tahap

Tahap 1 (balance):
- Rumus, skill, dan tabel kartu v2 aktif.
- `tests/test_balance.gd` lulus dengan lima properti di bagian 4.
- Seluruh tes lama diperbarui ke rumus v2 dan tetap hijau.

Tahap 2 (kedalaman):
- Momentum dihitung mesin, satu kali per misi, tercermin di breakdown.
- 12 kartu lolos properti keseimbangan.
- Deck misi 4–5 memakai kartu baru.

Tahap 3 (rilis):
- Continue memulihkan run persis setelah restart.
- Semua teks punya pasangan ID/EN dan layout tidak pecah di 960×540.
- File grid terhapus dan tesnya ikut terhapus.
- Build Windows terverifikasi atau dilaporkan gagal.

## 8. Pengujian Tambahan

- Tes keseimbangan dijalankan sebagai bagian dari suite utama.
- Tes duel memakai RNG tetap untuk hasil deterministik.
- Tes save memutar state penuh dan menolak save rusak.
- Tes lokalisasi memastikan setiap kunci punya dua bahasa dan tidak ada yang
  kosong.
