# Audit Visual — Tiny Legion

**Tanggal audit:** 2026-11-14
**Cakupan:** 18 layar × 2 bahasa (ID/EN) + 5 layar × 6 ukuran window
**Snapshot kode yang diaudit (PIN):**

| berkas | sha256 (12) |
|---|---|
| `main.gd` | `de7b44a99f` |
| `scripts/team_battle_view.gd` | `9d3abfc391` |
| `scripts/command_deck_view.gd` | `54966fa4c9` |
| `scripts/locale.gd` | `edd743d731` |

Repo sedang disunting paralel saat audit (migrasi tema gelap → terang, mtime 19:37–19:43).
Semua angka di bawah diambil dari snapshot di atas, bukan dari working tree yang bergerak.
66 PNG di `docs/ui/audit-captures/vis-*.png` diregenerasi dari snapshot itu (19:45–19:48),
lewat harness windowed 1280×720 yang sudah dihapus setelah pemakaian.

**Batas audit (yang tidak saya ukur):** frame time / smoothness animasi, audio, isi gameplay,
kualitas rasa kontrol. Kontras dihitung dari hex kode dan diverifikasi sampel piksel hanya untuk
state yang punya latar solid (tombol disabled, label di atas backdrop, panel putih).

---

## Ringkasan

| severity | jumlah |
|---|---|
| P0 | 1 |
| P1 | 6 |
| P2 | 6 |
| P3 | 2 |

**Rentang kontras terburuk:** 1,53:1 (teks tombol beli nonaktif `#8299a8` di kotak `#bababa`) —
di bawah ambang WCAG AA 4,5:1 untuk teks normal. Pair terburuk lain: 2,20:1 (CONTINUE nonaktif),
2,22–3,88:1 (label halaman toko di atas backdrop), 2,54:1 (penanda "GARIS DEPAN" 8px).
Pair panel yang sehat: 6,06–13,81:1 (dim → ink di atas putih).

**Ketahanan layout:** 0 overflow di 6 ukuran window (1280×720, 960×540, 1600×900, 1920×1080,
1024×768, 1920×800). `stretch=canvas_items, aspect=expand` membuat lebar logis **tidak pernah
< 1280 px**, jadi yang terjadi di window kecil adalah **zoom-out**, bukan overflow — dan itu
justru masalah legibility (lihat V-03).

---

## Tabel temuan

| ID | Area | Sev | Temuan (angka) | Usulan konkret | Effort |
|---|---|---|---|---|---|
| V-01 | Pertempuran — label status | **P0** | Label status di kartu unit: `font_size 7`, kotak `45×11`, `clip_text=true`. Teks mentah kunci internal: `"SH 19 GUARD METAL_SHIELD"` lebar **97 px** di kotak 45 px → terpotong jadi `ETAL_SHIELD`; `LIGHT_ATTACK` 50 px/45 px → `GHT_ATTACK`; `EARTH_GAUGE` 50 px/45 px. 3 kejadian per replay, terlihat di `vis-battle_finish-id.png`. Kunci tampil dengan garis bawah (bukan bahasa manusia) | Ganti jadi ikon status 10×10 + tooltip; bila tetap teks: `fs 11`, lebar ≥ 96 px, maks 2 baris, dan map kunci → label (`METAL_SHIELD` → `PERISAI LOGAM` / `METAL SHIELD`) lewat locale | S |
| V-02 | Tipografi — skala | **P1** | **17 ukuran** dipakai: 7, 8, 9, 10, 11, 12, 13, 14, 15, 18, 19, 20, 24, 26, 28, 30, 46. **890 dari 2.324 label (38%) < 11 px.** Per layar: `battle_start` 41/55 (75%), `battle_finish` 50/64 (78%), `shop_filled` 29/63 (46%), `shop_empty` 12/51 (24%). Tema baru (`default_font_size 13`, Button 14) hanya dipakai `main.gd`; `command_deck_view.gd` dan `team_battle_view.gd` masih hardcode 7–13 | Skala 6 langkah **11 / 13 / 16 / 20 / 26 / 46** (line-height 16/18/22/28/36/64). Larang < 11 px. Battle: nama 11, elemen 11, HP 11, status ≥ 10; shop: meta 11, nama 13, angka koin 30 → 26 | M |
| V-03 | Ketahanan — window minimum | **P1** | Window minimum project 960×540. Karena `canvas_items + expand`, 960×540 tetap logis 1280×720 → semua teks mengecil 0,75×: 8 px → **6 px fisik**, cap-height terukur **5–6 px** di `vis-battle_start-id-w960x540.png` (digit `242/242` dan `EN 0` hanya terbaca saat diperbesar) | Naikkan `min_width/min_height` ke 1280×720, atau tambah setelan "UI Scale" (100/125/150%) dan larang teks < 11 px supaya 11 px × 0,75 = 8,25 px masih terbaca | S |
| V-04 | Kontras — state disabled | **P1** | Tombol beli nonaktif: teks `#8299a8` di kotak `#bababa` = **1,53:1** (diukur dari PNG: bg dominan `(186,186,186)`, tinta `(130,153,168)`). CONTINUE nonaktif: `#9ab0bd` di `#f1f5f9` = **2,20:1**. Di `shop_zero` ada 5 tombol beli + REROLL + MULAI MISI dalam state ini; di `menu_empty` CONTINUE | Satu resep disabled: bg `#e8eef2`, border `#b9c9d4`, teks `#5b7180` (≈4,6:1). Alasan penolakan jangan hanya warna: tambah ikon gembok + label 11 px "KOIN KURANG" di luar tombol | S |
| V-05 | Kontras — teks di atas backdrop/arena | **P1** | Label yang duduk langsung di backdrop toko (bukan di panel putih) kini gelap-di-atas-gelap: brand `#00625e` **2,22:1**, HUD `#3d5b6d` **3,01:1**, judul `#12303f` **3,88:1**, subjudul `2,75:1` (patch latar bebas-teks di `vis-shop_filled-id.png`). Penanda lane `Color(teal,0.55)` 8 px di atas arena `#eaf6ff` = **2,54:1** (kanan: coral 0.55 = 2,54:1) | Akar masalah ada di `command_backdrop.gd::_draw_gradient`: gradien sudah terang (`#bfe7ff/#eaf9ff/#cfe9ff`) tetapi masih menumpuk poligon gelap hardcoded `Color(0.07,0.17,0.20,0.55)` → `Color(0.01,0.03,0.05,0.20)`. Ganti 4 warna poligon itu ke `Color(0.10,0.30,0.36,0.12)` dan vignette `0,14/0,18` → `0,05/0,06`, atau pindahkan label halaman ke dalam panel. Penanda lane: teal 100% (7,22:1) atau chip 20 px | S |
| V-06 | Bahasa — EN bocor ID | **P1** | Log tempur EN menampilkan **"Status elemen aktif"** dan **"Status elemen berakhir"** (`combat_engine.gd:265,324`, hardcoded, tidak lewat locale). Layar EN lain menampilkan lokasi kampus ID: **FISIP, Hukum, FTI, Studi Islam, Lapangan Utama** (`mission_data.gd`, tidak ada key locale) — mis. judul briefing EN `MISSION 2 · FISIP` dan subjudul toko `FISIP · Momentum Forum / Pick a robot...` | Tambah `MISI_LOKASI_1..5` (id/en) + `STATUS_ELEMENT_ON/OFF`, dan bungkus semua `event.text` dengan `L.render()` sebelum ditampilkan | S |
| V-07 | Bahasa — ID bocor EN | **P1** | Layar ID menampilkan: `TOURNAMENT CHAMPION`, `GAME OVER`, `MISSION 5 · HP 72` (subjudul champion), `OPPONENT STYLE · Momentum Forum · Speed and initiative combos` (BRIEF_OPPONENT id == en), tipe `POWER/SPEED/TECHNIQUE`, skill `BULWARK/MARKSMAN/FORTRESS/CLEAVE/OVERCLOCK`, nama misi `Orientation Circuit / Momentum Forum` | Putuskan batas: nama misi + nama skill = proper noun (biarkan). Sisanya ID: `JUARA TURNAMEN`, `PERMAINAN BERAKHIR`, `MISI 5 · HP 72`, `GAYA LAWAN · …`; tipe → `KEKUATAN / KECEPATAN / TEKNIK` (atau ikon + singkatan 3 huruf) | S |
| V-08 | Motion — rebuild & umpan balik | **P2** | Setiap aksi toko memanggil `show_shop()` → fade **0,22 s** (0,11 keluar + 0,11 masuk) + bangun ulang seluruh node; umpan balik hasil aksi hanya **satu baris 11 px di y=691** (6 px dari tepi bawah, di atas backdrop gelap). Entrance menu total **0,645 s** (delay terakhir 0,485 + fade 0,16), stagger portrait **55 ms**, slide judul 12 px/160 ms. Replay: 0,70 s/event → 54 aksi (`AKSI 0 / 54`) = **37,8 s** pada 1×. Reveal hasil 0,45 s/baris | Feedback di tempat: kilat border kartu 160 ms + toast 13 px, 24 px dari tepi bawah, 2,5 s; fade 0,22 s hanya untuk pindah layar, bukan rebuild. Entrance cukup 0,48 s (stagger 60 ms). Sediakan **reduced motion** (lihat token) | M |
| V-09 | Spasi & grid | **P2** | **11 nilai `separation`** (2, 4, 5, 6, 8, 10, 12, 14, 16, 20, 28), **6 radius** (3, 4, 5, 6, 8, 12), **6 margin** (12, 26, 32, 40, 56, 64). Toko memakai koordinat absolut: Formation `[26,140,878,354]`, CommandRail `[918,140,336,354]`, Bench `[26,504,1228,66]`, Offers `[26,580,1228,105]`, OfferCard0 `[39,610,203,66]`, Reroll `[1100,610,143,66]` — semua `mod 8 ≠ 0` (26→2, 140→4, 918→6, 610→2). Hanya 2 dari 11 separation kelipatan 8 | Grid 4 px dengan rhythm 8: spacing **4/8/12/16/24/32/48/64**; radius **4/8/12**; margin layar 32/24, menu 64/48. Toko: x=32, kolom 880 + gutter 16 + rail 336, semua y kelipatan 8 | M |
| V-10 | Layout — ruang mati | **P2** | Tinta terakhir per layar (1280×720): menu x=**422** → **858 px (67%) kosong** di kanan; reward `980×213` → 300 px kanan + **507 px bawah** kosong; champion/game over `778×179` → 502×541 kosong; howto `842×282` → 438 px bawah; result_win `1174×390` → 330 px bawah. Di 1728×720 (window 1920×800): menu menyisakan **1.306 px**, toko **498 px** (panel absolut tidak ikut melebar) | Menu: isi kolom kanan dengan peta misi/roster besar, atau skala kolom 1,15×. Layar hasil: panel ringkasan 720×360 di tengah + baris reward, bukan teks yang menempel kiri. Toko: anchor kanan untuk rail saat lebar logis > 1280 | M |
| V-11 | Layout — kartu hadiah | **P2** | Lebar tiga kartu hadiah **466 / 260 / 260 px** (min 260) karena hint 14 px "Naikkan level 1 kartu…" (462 px) meregangkan kartu pertama; tombol PILIH ikut jadi **462 / 256 / 256**. Grid 3 kolom jadi tidak rata di layar `reward` ID maupun EN | Kunci lebar 3×280 (atau `1fr 1fr 1fr`), hint `autowrap` maks 2 baris, tinggi kartu 112 | S |
| V-12 | Warna semantik | **P2** | 4 keluarga aksen punya 2+ hex berbeda: cyan `#4fd1c5` vs teal `#4fe3c1` (ΔE76 **14,2**), amber `#f2be5c` vs gold `#f3c96e` (**7,1** — praktis warna yang sama, dua nama), coral `#e77c78` vs `#ff8f7d` (**10,3**), green `#70d69b` vs `#8ce9d1` (**21,3**). Coral dipakai untuk 4 makna sekaligus: musuh, kalah, tipe `power`, dan status terblokir. Ada **70 literal hex unik** (134 pemakaian) di 11 berkas `.gd` | 1 token per makna: player `#00625e`, warn/currency `#94420a`, danger `#a8380a`, success `#15803d`, info `#2b6cb0`. Tipe pakai ramp terpisah & desaturasi: power `#b4643f`, speed `#4f7f79`, technique `#4a6d8c` + bentuk ikon, supaya coral bebas untuk "berbahaya" | M |
| V-13 | Aset — avatar prosedural | **P2** | Muzzle senjata = `64 × min(w,h)/110` dari pusat. Pada portrait menu 116×116 → **67,5 px** dari pusat, sedangkan radius cincin `0,46×116 = 53,4 px` → **14,1 px di luar cincin**, **9,5 px di luar kotak** (gap antar portrait 6 px, jadi menembus cincin tetangga 0,9 px). Terlihat di `vis-menu_save-id.png`: laras sniper masuk ke lingkaran blade. Pada tile hasil 56×56 overflow **+4,6 px**. Di kartu tempur 100×50 aman (masih di dalam) | `clip_contents = true` pada HeroArt **atau** clamp muzzle ke `0,42 × min(w,h)`; skala senjata 0,85 saat `w < 128`. Biaya: 1 konstanta + 2 baris | S |
| V-14 | Aset — elemen & kampus | **P3** | Di kartu unit, elemen hanya **titik r=3,6 px (7,2 px)** berwarna + teks 8 px; 8 elemen berbagi 1 bentuk. Petir `#ffe066` vs cahaya `#fff1a8` hanya ΔE **25,9**. Arena selalu memberi plat `KAMPUS 1–4` (4 siluet tetap: gate/dome/stands/lab) sementara misi bernama FISIP / FTI / Hukum | Pakai 8 siluet yang sudah ada di `ElementFx.SILHOUETTES` (swirl/shards/bolt/star/hex/wave/crystal/flame) sebagai ikon 10 px di kartu; plat kampus ambil dari `mission.location` | M |
| V-15 | Layout — asimetri briefing/result | **P3** | Briefing: caption elemen hanya di bawah 5 kartu lawan (y=345); kartu pemain tidak punya (langsung `POWER` di y=466). Tombol SIAP BERTANDING di `x=988..1248` sementara kolom konten berakhir x≈760, dan 468 px bawah kosong. Result: tile survivor 176×118 dengan teks 2 baris 11 px, baris hadiah 13 px, lalu 330 px kosong | Samakan anatomi kartu (caption elemen di kedua baris), taruh CTA di kolom konten (x=32) atau kanan-bawah yang sejajar, dan isi ruang kanan result dengan panel ringkasan | S |

**P0:** V-01 · **P1:** V-02, V-03, V-04, V-05, V-06, V-07 · **P2:** V-08 … V-13 · **P3:** V-14, V-15

---

## 3 hal yang sudah kuat

1. **Palet panel & kontras teks utama.** Di dalam panel putih, semua pasangan yang dipakai lolos
   jauh di atas ambang: ink `#12303f` **13,81:1**, teal `#00625e` 7,22:1, gold `#94420a` 6,90:1,
   coral `#a8380a` 6,49:1, muted `#3d5b6d` 7,20:1, dim `#476775` 6,06:1. Hierarki warna
   (ink > muted > dim) konsisten di toko, briefing, hasil, hadiah, dan akhir run.
2. **Ketahanan layout terhadap resize.** Enam ukuran window diuji, **0 node keluar viewport**:
   1280×720, 960×540, 1600×900, 1920×1080, 1024×768 (logis 1280×960), 1920×800 (logis 1728×720).
   Karena `expand`, lebar logis tidak pernah turun di bawah 1280 px; konten terlebar adalah
   transport tempur `[988,582,280,128]` → tepi 1268, jadi **12 px** dari batas logis, dan
   `Formation` toko berhenti di 1254 → **26 px**. Tidak ada overflow, dan batasnya terukur.
3. **Disiplin motion.** Entrance menu selesai **0,645 s** (bukan 1–2 s), stagger 55 ms, slide
   hanya 12 px; bob avatar **±2 px / 3,93 s** (1,6 rad/s); scan latar alpha maks **0,08** dengan
   pita 86 px pada 8 s (≈ 9 px/s); parallax 0,1 px/s (6 px/menit) — praktis tak terasa. Tidak ada
   shake di menu. Semua state akhir deterministik dan bisa di-skip (replay punya SKIP 1×–8×).

---

## Design token usulan

**Palet (peran → hex, semua lolos ≥ 4,5:1 di atas permukaannya)**

| peran | hex | dipakai di |
|---|---|---|
| `bg` | `#eaf6ff` | halaman |
| `surface` | `#ffffff` | panel, kartu, tombol |
| `surface-alt` | `#f2f9ff` | header panel, baris zebra |
| `line` | `#d6e9f7` | border 1 px |
| `line-strong` | `#a8d5f2` | border 2 px, fokus |
| `ink` | `#12303f` | teks utama (13,81:1) |
| `ink-muted` | `#3d5b6d` | meta (7,20:1) |
| `ink-dim` | `#476775` | hint (6,06:1) — **jangan pakai alpha < 0,95** |
| `player` | `#00625e` | aksi utama, sisi pemain |
| `warn` | `#94420a` | koin, hadiah, perhatian |
| `danger` | `#a8380a` | musuh, kalah, aksi terblokir |
| `success` | `#15803d` | HP, menang, misi selesai |
| `info` | `#2b6cb0` | netral informatif |
| `disabled-bg` / `disabled-line` / `disabled-ink` | `#e8eef2` / `#b9c9d4` / `#5b7180` | state nonaktif (4,6:1) |

Tipe (ramp terpisah, desaturasi, **bukan** warna semantik):
`power #b4643f` · `speed #4f7f79` · `technique #4a6d8c`.

**Skala tipe — 6 langkah**

| step | px | line-height | pakai |
|---|---|---|---|
| `caption` | 11 | 16 | meta kartu, hint, label elemen |
| `body` | 13 | 18 | teks isi, nama unit |
| `label` | 16 | 22 | tombol, judul panel |
| `subhead` | 20 | 28 | verdict, judul kartu |
| `title` | 26 | 36 | judul layar |
| `display` | 46 | 64 | judul menu |

Aturan: CAPS ≤ 13 px pakai tracking +0,04 em; tidak ada teks < 11 px; satu layar maks 4 step.

**Spacing (basis 4, rhythm 8)**

`4 · 8 · 12 · 16 · 24 · 32 · 48 · 64`
Margin layar 32/24 (menu 64/48); padding panel 16; padding kartu 12; gap dalam grup 8;
gap antar-seksi 16; tinggi kontrol 32 (kecil) / 44 (utama).

**Radius**

`4` chip & tag · `8` tombol & kartu · `12` panel besar · `999` pill.

**Motion**

| token | durasi | pakai |
|---|---|---|
| `instant` | 0 ms | reduced motion: semua transisi |
| `micro` | 90 ms | hover/press, kilat border |
| `short` | 160 ms | fade elemen, toast masuk |
| `base` | 220 ms | ganti layar (total, 110+110) |
| `entrance` | 480 ms | menu, stagger 60 ms, slide ≤ 12 px |
| `step` | 700 ms | satu event replay (1×) |
| `reveal` | 450 ms | satu baris hasil |

**Reduced motion** (simpan di `user://tiny_legion_settings.json` yang sudah ada):
matikan bob avatar, blink, scan band, vignette pulse, parallax; transisi 0 ms; replay tetap
memakai `step` karena itu kontrol gameplay, bukan dekorasi.

---

## Lampiran A — sebaran ukuran font (aktual, snapshot)

| px | jumlah label | catatan |
|---|---|---|
| 7 | 10 | label status tempur (terpotong) |
| 8 | 324 | tag elemen, hint roster, speed |
| 9 | 214 | eyebrow, tipe kartu |
| 10 | 342 | meta kartu, stats |
| 11 | 610 | caption briefing, notice |
| 12 | 350 | chip HUD, body kecil |
| 13 | 132 | body |
| 14 | 110 | tombol (tema) |
| 15 | 98 | subjudul |
| 18 | 24 | total HP roster |
| 19 | 14 | brand toko |
| 20 | 18 | verdict kartu hadiah |
| 24 | 10 | verdict hasil |
| 26 | 30 | judul layar |
| 28 | 14 | headline toko |
| 30 | 14 | angka koin |
| 46 | 10 | judul menu |

Total 2.324 label; 890 (38%) < 11 px.

## Lampiran B — kontras terukur

| pasangan | rasio | status |
|---|---|---|
| teks beli nonaktif `#8299a8` / kotak `#bababa` | **1,53** | gagal (AA) |
| CONTINUE nonaktif `#9ab0bd` / `#f1f5f9` | **2,20** | gagal |
| brand toko `#00625e` / backdrop | **2,22** | gagal |
| lane "GARIS DEPAN" `teal@0.55` / `#eaf6ff` | **2,54** | gagal |
| subjudul toko `#3d5b6d` / backdrop | **2,75** | gagal |
| HUD toko `#3d5b6d` / backdrop | **3,01** | gagal |
| judul toko `#12303f` / backdrop | **3,88** | gagal (teks besar: lolos 3:1) |
| hint `dim@0.85` / putih | 4,30 | marginal, gagal untuk 8–9 px |
| dim `#476775` / putih | 6,06 | lolos |
| coral `#a8380a` / putih | 6,49 | lolos |
| gold `#94420a` / putih | 6,90 | lolos |
| muted `#3d5b6d` / putih | 7,20 | lolos |
| teal `#00625e` / putih | 7,22 | lolos |
| ink `#12303f` / putih | 13,81 | lolos |

## Lampiran C — geometri layar (1280×720, ID)

| layar | rect kunci | tinta terakhir |
|---|---|---|
| menu | `MenuActions [64,318,420,323]`, `ContinueCard [64,318,420,113]`, `MenuRoster [64,190,1152,116]` | x=422, y=671 |
| toko | `Formation [26,140,878,354]`, `CommandRail [918,140,336,354]`, `Bench [26,504,1228,66]`, `Offers [26,580,1228,105]`, `OfferCard0 [39,610,203,66]`, `Reroll [1100,610,143,66]` | x=1230, y=707 |
| briefing | `Hud [32,12,1216,23]`, `ScreenTitle [32,45,1216,36]`, `ScreenBody [32,123,1216,585]` | x=1180, y=579 |
| tempur | `Arena [194,50,892,522]`, `LogPanel [12,582,964,128]`, `Transport [988,582,280,128]` | x=1264, y=676 |
| hasil | `ResultSurvivors [32,209,1216,118]`, `SurvivorUnit0 [32,209,176,118]` | x=1174, y=390 |
| hadiah | `RewardUpgrade [32,123,466,104]`, `RewardCoins [514,123,260,104]`, `RewardHeal [790,123,260,104]` | x=980, y=213 |

## Lampiran D — matrix resize (overflow)

| window | viewport logis | overflow | catatan |
|---|---|---|---|
| 1280×720 | 1280×720 | 0 | baseline |
| 960×540 | 1280×720 | 0 | zoom 0,75× (8 px → 6 px) |
| 1600×900 | 1280×720 | 0 | zoom 1,25× |
| 1920×1080 | 1280×720 | 0 | zoom 1,5× |
| 1024×768 (4:3) | 1280×960 | 0 | +240 px tinggi kosong |
| 1920×800 (21:9) | 1728×720 | 0 | +448 px lebar kosong (toko), menu 1.306 px |

## Lampiran E — inventori PNG

`docs/ui/audit-captures/vis-<layar>-<lang>.png` — 18 layar × 2 bahasa:
`menu_empty`, `menu_save`, `howto`, `shop_empty`, `shop_filled`, `shop_poor`, `shop_zero`,
`briefing`, `battle_start`, `battle_mid`, `battle_finish`, `result_win`, `result_lose`, `reward`,
`upgrade`, `upgrade_all3`, `game_over`, `champion`.

Bukti resize: `vis-<layar>-id-w<lebar>x<tinggi>.png` untuk `menu_save`, `shop_filled`, `briefing`,
`battle_start`, `result_win` pada 960×540, 1280×720, 1600×900, 1920×1080, 1024×768, 1920×800.

## Lampiran F — cara reproduksi

Harness sementara (sudah dihapus) berupa `extends SceneTree` di root repo:
instans `main.gd` → untuk tiap skenario set `run_state` + panggil builder (`_build_shop`,
`show_briefing`, `show_team_battle`, `show_team_result`, `show_reward`, `open_upgrade_selection`,
`show_run_end`) → `await RenderingServer.frame_post_draw` → `save_png`. Metrik diambil dengan
menelusuri semua `Control`/`Label`/`Button`: `get_global_rect()`, `font_size`,
`get_combined_minimum_size()`, lebar teks `font.get_string_size()`, tinggi baris `font.get_height()`,
dan kotak tinta hasil alignment. Verifikasi ulang:

```
Godot_v4.7.2-stable_win64_console.exe --path <repo> -s _vis_probe.gd
```

Catatan: karena repo disunting paralel, angka di dokumen ini sah untuk snapshot dengan hash di
bagian atas. Bila `main.gd` / `team_battle_view.gd` berubah lagi, jalankan harness pada snapshot
baru sebelum memakai angka ini sebagai baseline.
