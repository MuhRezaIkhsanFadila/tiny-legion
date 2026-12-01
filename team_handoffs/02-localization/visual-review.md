# Visual Review Lokalisasi ID/EN

Tanggal: 2026-11-11
Build: working tree `C:/Users/User/Downloads/tiny-legion` (Godot 4.7.2, renderer gl_compatibility)
Resolusi jendela: `--resolution 1280x720`, viewport logis 1280x720 (dilaporkan `root.get_visible_rect() = (0,0 1280x720)`)
Harness: `_loc_capture.gd` (sementara, sudah dihapus). Seed tetap `424242`, save `user://tests/loc_capture.json`.
Bukti: 14 PNG di `team_handoffs/02-localization/captures/`, semuanya 1280x720 (tekstur mentah juga 1280x720, tanpa resize).

Tidak ada `SCRIPT ERROR`, `Parse Error`, maupun `WARNING` saat proses capture. 14/14 PNG tersimpan (`err=0`).

## Ringkasan

Status: **tidak lulus bersih**. Teks Inggris sudah menutupi hampir semua layar, tetapi 4 string Indonesia masih muncul di layar EN (elemen `UDARA`/`TANAH`/`PETIR`, dan label arena `KAMPUS 1`–`KAMPUS 4`). Di sisi ID, 3 tombol masih berbahasa Inggris (`CHOOSE`). Satu cacat layout lama (judul panel bench tertutup chip pertama) muncul di kedua bahasa. Tidak ada teks yang terpotong (ter-truncate) pada 14 tangkapan.

| Layar | ID | EN |
|---|---|---|
| menu | bersih | bersih |
| cara main | bersih | bersih |
| toko | temuan layout: judul `CADANGAN / Klik untuk memilih` tertutup chip unit pertama | temuan layout sama: `BENCH / Click to select` tertutup chip pertama |
| briefing | bersih | **sisa ID**: caption elemen `UDARA`, `TANAH`, `PETIR` |
| pertempuran | bersih (`KAMPUS 1`–`4` memang teks ID) | **sisa ID**: `KAMPUS 1`, `KAMPUS 2`, `KAMPUS 3`, `KAMPUS 4` |
| hasil | bersih | **sisa ID**: `UDARA` di tiap tile unit selamat |
| hadiah | **sisa EN**: tombol `CHOOSE` (3x); hint kartu 1 mepet border kanan (tidak terpotong) | bersih (hint kartu 1 juga mepet border) |

## Sisa teks Indonesia di layar EN

Kutipan persis dari PNG:

1. `briefing-en.png` — caption di bawah lima kartu deck lawan:
   - `UDARA · SPEED`
   - `TANAH · POWER`
   - `PETIR · TECHNIQUE`
   - `UDARA · SPEED`
   - `TANAH · POWER`
2. `result-en.png` — baris stat di kedua tile unit selamat:
   - `HP 15/48 · UDARA`
   - `HP 48/48 · UDARA`
3. `battle-en.png` — label gedung di arena: `KAMPUS 1`, `KAMPUS 2`, `KAMPUS 3`, `KAMPUS 4`
4. `battle-en.png` — nama misi/lokasi masih Indonesia: `MISSION 1 · Hukum` (lihat catatan kebijakan di bawah)

Penyebab di kode (dibaca, tidak diubah):

- `main.gd:591` — caption elemen briefing memakai `str(card_data.get("element","")).to_upper()`, bukan `L.t("ELEMENT_" + ...)`.
- `main.gd:536` — baris `HP %d/%d · %s` di tile hasil juga memakai `str(unit.element).to_upper()`.
- `scripts/arena_campuses.gd:6` — `SIGNS = {"north": "KAMPUS 1", ...}` hardcoded.

Bukti bahwa ini inkonsistensi, bukan keterbatasan terjemahan: di `battle-en.png` kartu unit sudah benar menampilkan `+ AIR`, `+ EARTH`, `+ LIGHTNING` (lewat `L.t("ELEMENT_*")`, `scripts/team_battle_view.gd:1135`), sementara briefing dan hasil memakai string mentah. Jadi elemen yang sama tampil `AIR` di arena tetapi `UDARA` di briefing/hasil pada build yang sama.

Catatan kebijakan: nama gedung (`Hukum`, `FISIP`, `Studi Islam`, `FTI`, `Lapangan Utama`) memang tidak diterjemahkan menurut `team_handoffs/02-localization/README.md`, jadi `Hukum` di layar EN bukan cacat. `Lapangan Utama` (misi 5) belum terlihat di tangkapan ini karena hanya misi 1 yang direkam.

## Sisa teks Inggris di layar ID

Tidak diminta eksplisit, tetapi ditemukan dan dicatat apa adanya:

- `reward-id.png` — ketiga tombol kartu hadiah bertuliskan `CHOOSE` (hardcoded di `main.gd:1014`). Judul layar lain sudah ID (`PILIH SATU HADIAH`), jadi tombolnya menonjol sebagai sisa Inggris.
- Layar pilih kartu upgrade (tidak termasuk 7 layar yang diminta) memakai judul hardcoded `CHOOSE A ROBOT` / `UPGRADE ONE ELIGIBLE CARD` (`main.gd:968`) — belum direkam, berpotensi sama.
- Bukan cacat tapi perlu diketahui: `shop-id.png` menampilkan `Level 2 ×1.25 · Level 3 ×1.5` dan nama tipe `POWER 0/4`, `TECHNIQUE 0/4`, `SPEED 0/4` — string ini memang sama di kedua bahasa di `locale.gd` (`SHOP_STARS`, `SHOP_TYPE_PROGRESS`). `battle-id.png` menampilkan `COMBAT LOG · 5 TERAKHIR` dan `SKIP`, juga karena teks ID-nya sendiri berisi kata Inggris (`TEAM_BATTLE_LOG`, `COMMON_SKIP`).

## Masalah layout

1. **Judul panel bench tertutup chip unit (ID dan EN, layar toko).**
   Label `CADANGAN / Klik untuk memilih` (ID) dan `BENCH / Click to select` (EN) ada di tree dan terlihat `visible`, tetapi tidak tampil di PNG. Terukur: label di `(39,515)` ukuran `146x49`, sedangkan panel chip pertama di `(27,505)` ukuran `153x54` dan digambar setelahnya, jadi menutupi label sepenuhnya. Bukan masalah lokalisasi; teks hilang di kedua bahasa.
2. **Hint kartu hadiah pertama mepet border kanan (ID dan EN).**
   `reward-id.png`: panel `RewardUpgrade` di `x=32` lebar 466, label hint di `x=34` lebar 462 dan lebar teks tepat 462 — sisa jarak ke garis border hanya ~4–6 px. Tidak terpotong (huruf terakhir `5` pada `×1.5` utuh, ada gap ke garis border), tetapi padding kanan nol dan secara visual terlihat menempel. Kartu 2 dan 3 normal; kartu 3 berakhir di `x≈1011`, masih 269 px dari tepi layar.
3. Tidak ada teks yang keluar viewport: probe geometri atas semua `Label`/`Button` (teks-lebar vs rect, dan rect vs 1280x720) melaporkan bersih untuk menu, cara main, briefing, pertempuran, hasil, dan hadiah pada kedua bahasa. Dua temuan mentah di toko (`Level 2 ×1.25 ...`, `CADANGAN ...`) adalah positif palsu karena string dua baris diukur sebagai satu baris; setelah dicek per baris keduanya masuk panel.
4. Catatan kecil: label footer toko duduk di `y=691` tinggi 22 (batas bawah 713 dari 720) — masih di dalam layar, tetapi margin bawah hanya 7 px.

## Cakupan yang tidak diperiksa

- Layar `champion`, `game over`, `MISSION LOST`, pilih kartu upgrade, dan jalur duel 1v1 (`show_duel`) tidak termasuk 7 layar yang diminta.
- Hanya 1280x720 yang direkam; 1536x864 fisik / 1920x1080 tidak diuji ulang.
- Notice toko yang hanya muncul setelah aksi (mis. `%s MASUK ARSENAL`, `%s → POSISI %s %d`) tidak terekam karena layar toko ditangkap tanpa aksi; string tersebut tidak ada di `locale.gd`, jadi kemungkinan besar tetap Indonesia di EN, tetapi belum dibuktikan lewat PNG.

## Putusan

- ID: layout aman (tidak ada teks terpotong, semua tombol di dalam layar), tetapi layar hadiah masih menyisakan tombol Inggris `CHOOSE`.
- EN: layout aman, tetapi belum bebas teks Indonesia — `UDARA`/`TANAH`/`PETIR` (briefing, hasil) dan `KAMPUS 1`–`4` (pertempuran) masih muncul.


## Perbaikan setelah review (2026-11-11 21:37)

Temuan di atas sudah ditindaklanjuti di kode, dan bukti baru diambil ulang lewat harness windowed:

| Temuan | Perbaikan | Bukti baru |
|---|---|---|
| `UDARA/TANAH/PETIR` di briefing + tile survivor (EN) | `main.gd` memakai `_element_text()` → `L.t("ELEMENT_*")` | `captures/fix-briefing-en.png`, `fix-result-en.png` |
| `KAMPUS 1..4` di arena battle (EN) | `arena_campuses.gd` memakai `L.t("CAMPUS_*")`, label netral tetap | `captures/fix-battle-en.png` |
| `CHOOSE`/`CHOOSE A ROBOT` di mode ID | key `COMMON_CHOOSE`, `UPGRADE_PICK_TITLE/SUBTITLE` | `captures/fix-reward-id.png` |
| Label `CADANGAN` tertutup kartu bench | ScrollContainer dipindah ke host absolut panel, bukan diregangkan PanelContainer | `captures/fix-shop-id.png`, `fix-shop-en.png` |

Nama kampus `Hukum/FTI/Studi Islam/FISIP` tetap tidak diterjemahkan sesuai keputusan desain, jadi kemunculannya di mode EN bukan cacat.
