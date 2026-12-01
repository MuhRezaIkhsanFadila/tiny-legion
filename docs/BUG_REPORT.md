# Tiny Legion — Laporan Audit Bug

## Status terkini (verifikasi 2026-11-11)

Bagian lama di bawah adalah riwayat game grid/wave yang sudah dihapus pada 2026-10-28. Referensi grid 4x4, wave 1–10, placement, dan autoload lama tidak menggambarkan runtime 5v5 sekarang dan tidak boleh dipakai sebagai daftar kerja aktif.

Suite penuh yang dijalankan pada tanggal ini: **194/194 lulus** pada 16 suite.

| Sisa terbuka | Status saat ini |
|---|---|
| `help_buff` | Flag aktif setelah dua kekalahan beruntun, tetapi belum dipakai mekanik gameplay atau UI. |
| Save | `SaveManager.save_run()` menulis langsung ke berkas tujuan; belum ada tulis sementara lalu rename atomik. |
| Tes save korup | `test_corrupt_save_is_quarantined_not_crashing` lulus, tetapi Godot tetap mencetak `ERROR: Parse JSON failed. Error at line 0: Expected key` saat menguji JSON rusak. |

Tanggal: 2026-10-14
Lingkup: seluruh kode game (`main.gd`, `scripts/*.gd`) dan alur gameplay lengkap.
Status: P0/P1 utama dan rendering kritis sudah diperbaiki pada 2026-10-14.

## Status perbaikan

| Bug | Status |
|---|---|
| Wave 10 kalah menjadi wave 11 | FIXED - retry wave 10 |
| Tidak ada batas ronde | FIXED - draw pada ronde > 50 |
| Placement di zona musuh | FIXED - kolom 4-7 disabled + validasi logic |
| BATTLE berubah ke PLACEMENT | FIXED - render battle tanpa ubah fase |
| Continue reward selalu gagal | FIXED - outcome disimpan dalam save |
| Overclock gerak gratis mati | FIXED - flag `can_move_after_attack` |
| Freeze tidak menumpuk | FIXED - `frozen_turns` counter |
| Roster tanpa batas | FIXED - maksimum 8 unit |
| Arena tidak responsif | FIXED - cell size dihitung dari viewport |
| HP unit ganda | FIXED - angka duplikat dihapus |
| Stat header transparan | FIXED - panel gelap semi-transparan |
| Penempatan penuh tanpa feedback | FIXED - pesan maksimal 4 unit |
| Tanpa keyboard cancel | FIXED - `ui_cancel` / Escape |
| Skill tanpa deskripsi | FIXED - tooltip skill |
| Footer placeholder | FIXED - brand final |
| Reward tanpa next-wave info | FIXED |
| Musuh tidak memakai skill | OPEN - enhancement, bukan blocker |
| Shop offers tidak disimpan | OPEN - minor persistence |
| Kode visual mati | OPEN - cleanup |

Severity:
- **P0** = game tidak bisa dimainkan / merusak run.
- **P1** = gameplay salah secara logika.
- **P2** = UI/rendering jelek atau menyesatkan.
- **P3** = minor / polish.

---

## P0 — Menghalangi gameplay

### 1. Wave 10 kalah/seri menghasilkan Wave 11
`main.gd` `_continue_after_reward` (baris ~1330):
```
if player_hp <= 0: game over
if won and wave >= MAX_WAVES: win
wave += 1          <-- tetap jalan walau kalah di wave 10
open_shop()
```
Kalau pemain kalah di wave 10 tapi HP masih > 0, `wave` menjadi 11, shop dan HUD menampilkan "WAVE 11/10", dan wave 11 memakai rumus musuh di luar batas.
**Perbaikan:** kalah/seri di wave 10 harus mengulang wave 10 (retry), bukan naik ke 11.

### 2. Tidak ada batas ronde / kondisi seri (draw)
`_begin_activation` menambah `round_number` tanpa batas; tidak ada `MAX_ROUNDS`. Jika kedua sisi tidak saling menjangkau (atau unit tertentu terus lewat), battle tidak pernah selesai dan pemain tidak bisa keluar dari BATTLE.
**Perbaikan:** tambah `MAX_ROUNDS = 50`; saat `round_number > MAX_ROUNDS`, akhiri sebagai seri (draw) dan beri reward seperti kalah.

---

## P1 — Logika gameplay salah

### 3. Penempatan bisa di zona musuh
`build_arena` (mode placement, `show_units=false`) TIDAK men-disable sel kolom 4–7, dan `_placement_cell_clicked` tidak memvalidasi `x < 4`. Pemain bisa menaruh unit di sisi kanan arena (zona musuh), yang membuat battle dimulai dengan unit pemain di area musuh.
**Perbaikan:** tolak klik jika `pos.x >= 4` (dan beri feedback), atau nonaktifkan tombol sel x>=4 saat placement.

### 4. `_render_current_phase` menimpa fase BATTLE menjadi PLACEMENT
`main.gd` `_render_current_phase` (baris ~356):
```
"BATTLE":
    phase = "PLACEMENT"
    _render_placement()
```
Setiap kali bahasa diganti (atau path ini dipanggil saat fase BATTLE), battle aktif dibuang dan pemain kembali ke placement, padahal tidak ada tombol ganti bahasa di battle. Latent tetapi salah.
**Perbaikan:** jangan ubah `phase` di `_render_current_phase`; battle tidak boleh di-render ulang sebagai placement.

### 5. Continue dari save REWARD selalu menampilkan "GAGAL"
`_render_current_phase` untuk "REWARD" memanggil `_render_reward(false)` (pasti kalah). `serialize_run` menyimpan `phase = "REWARD"` setelah menang atau kalah, tetapi hasil menang/kalah tidak disimpan. Pemain yang menang lalu keluar, kemudian Continue, akan melihat layar "GAGAL" meskipun hasilnya menang.
**Perbaikan:** simpan `won` (atau outcome) pada save dan teruskan ke `_render_reward`, atau jangan jadikan REWARD sebagai checkpoint yang bisa di-Continue.

### 6. Skill OVERCLOCK: "gerak gratis" tidak berfungsi
`player_use_skill` menetapkan `active_unit.moved = false` untuk overclock, tetapi di akhir selalu menetapkan `active_unit.attacked = true`. Karena `_legal_moves` mensyaratkan `not attacked`, gerak gratis yang dijanjikan tidak pernah bisa dipakai.
**Perbaikan:** untuk overclock, biarkan `attacked` tetap `false` atau pisahkan aturan gerak, atau ubah deskripsi skill.

### 7. Freeze tidak menumpuk
`_attack` menetapkan `target.frozen = true` (boolean), sehingga freeze kedua pada unit yang sama menimpa tanpa efek. Poison menumpuk (+2), freeze tidak.
**Perbaikan:** gunakan `frozen_turns` int dan konsumsi per aktivasi, konsisten dengan poison.

### 8. Musuh tidak memakai skill
AI `_enemy_action` hanya gerak + serang dasar; `skill_cd` dan skill musuh tidak pernah dipicu. Ini membuat musuh lebih lemah dari pemain secara asimetris.
**Perbaikan (opsional):** biarkan AI memakai skill saat cooldown = 0, atau eksplisit menyatakan skill hanya milik pemain.

### 9. Roster tanpa batas kapasitas
`_buy_shop_slot` tidak membatasi jumlah unit di roster. Pemain bisa membeli unit tanpa batas; hanya 4 yang dipakai di battle, sisanya menggantung. Spec awal menyebut kapasitas roster.
**Perbaikan:** tentukan `MAX_ROSTER` (mis. 8) dan tampilkan pesan jika penuh.

---

## P2 — UI / rendering

### 10. Arena memakai ukuran sel tetap 68px
`build_arena` memakai `cell_size = 68.0` tetap. Dengan `content_scale_mode = CANVAS_ITEMS` dan aspect `EXPAND`, saat jendela berubah rasio (bukan 16:9), canvas diregangkan non-uniform sehingga arena/robot terlihat gepeng. `validate_layout_size` hanya angka, tidak benar-benar mengatur layout.
**Perbaikan:** hitung `cell_size` dari ukuran viewport/konten yang tersedia, atau gunakan aspect KEEP dengan letterbox yang disengaja, atau scale factor seragam.

### 11. Dua indikator HP bertumpuk pada unit arena
`build_arena` menambahkan `Label` "HP %d" di posisi (-6, 20), sementara `RobotToken` menggambar HP bar sendiri di bawah token. Hasilnya HP muncul ganda/bertumpuk dan salah satu tidak terbaca.
**Perbaikan:** pilih satu: hapus label angka, atau hapus bar dalam `RobotToken` untuk mode arena.

### 12. Stat header tanpa latar panel
`_stat` memakai `_box(Color("0a0e1200"), ...)` (alpha 0), jadi HP/koin/wave tampak seperti teks mengambang tanpa wadah, kurang terbaca pada latar terang. Satu aksen header saja (`header` punya panel, stat tidak).
**Perbaikan:** beri fill gelap lembut pada panel stat agar konsisten dengan sisa UI.

### 13. Kode mati / tidak terpakai
- `_building_label` dan `_side_building` tidak lagi dipanggil setelah arena digabung (digantikan `build_arena`).
- `hero_art.gd` `draw_round_rect` tidak pernah dipakai.
- `create_campus_building`/`CampusBuilding.gd` tidak lagi dipanggil di placement/battle (digantikan `ArenaFrame`), masih dipakai hanya oleh test lama.
- `skill_desc`, `validate_layout_size` tidak digunakan di alur nyata.
**Perbaikan:** hapus atau hubungkan ke fitur nyata (mis. tampilkan `skill_desc` sebagai tooltip).

### 14. Tidak ada feedback saat penempatan penuh (4/4)
Saat sudah 4 unit dan pemain mencoba menaruh unit ke-5, `_placement_cell_clicked` diam-diam mengabaikan klik. Tidak ada pesan.
**Perbaikan:** tampilkan pesan "Maksimal 4 unit" di footer.

### 15. Ganti bahasa hanya di menu, tanpa indikasi pada layar lain
Tidak ada tombol bahasa di dalam game; jika ditekan, `_render_current_phase` punya bug P1 #4. Informasi bahasa aktif hanya tombol itu sendiri.

---

## P3 — Minor / polish

### 16. Overclock target `null` bisa menulis pesan "membekukan -"
Jika drone memakai overclock tanpa target legal (seharusnya diblokir `can_use_skill`, tetapi ada celah), pesan menampilkan "-".

### 17. `save_run` tidak menyimpan offers toko
Spec menyebut shop offers ikut disimpan. Saat ini Continue me-roll shop baru. Tidak fatal, tetapi tidak sesuai rencana.

### 18. Tidak ada keyboard/ESC untuk batal
`cancel` hanya tombol; tidak ada binding `Esc` atau `battle_*` action di `project.godot`. Kontrol keyboard yang direncanakan belum ada.

### 19. Pesan footer default masih "Tiny Legion tactical prototype"
`_build_shell` menulis teks placeholder bahasa Inggris yang tidak lewat localization key dan tidak sesuai brand final.

### 20. Reward tidak menampilkan wave tujuan berikutnya
Setelah menang wave 1, layar reward menampilkan "WAVE 1 SELESAI" dan tombol LANJUT, tetapi tidak menjelaskan akan masuk wave 2. Minor UX.

---

## Ringkasan prioritas perbaikan

1. **P0 #1** — wave 10 kalah → retry, bukan wave 11.
2. **P0 #2** — tambah batas ronde + seri.
3. **P1 #3** — blokir penempatan di zona musuh (kolom 4–7).
4. **P1 #5** — simpan hasil menang/kalah untuk Continue reward.
5. **P1 #4** — jangan menimpa fase BATTLE.
6. **P1 #6** — perbaiki logika gerak gratis overclock.
7. **P1 #7** — freeze menumpuk.
8. **P2 #11** — rapikan indikator HP unit.
9. **P2 #10** — ukuran arena responsif.
10. **P2 #12** — panel stat header.

---

## Audit v2 (2026-10-28) — Ekonomi Kartu

Audit ulang terhadap mesin duel menemukan ekonomi terbalik: kartu tier 3 lebih
lemah dari kartu tier 1.

| Kartu | Cost | Skor netral v1 | Skor per koin | Menang |
|---|---|---|---|---|
| Drone | 1 | 22,05 | 22,05 | 5/7 |
| Titan | 6 | 19,50 | 3,25 | 4/7 |
| Bot | 2 | 12,89 | 6,45 | 0/7 |
| Guard | 4 | 14,90 | 3,72 | 1/7 |
| Blade | 3 | 25,32 | 8,44 | 6/7 |

Status: FIXED pada 2026-10-28 (Tahap 1 spec v2).

- Rumus baru: HP ×0,55, ATK ×1,8, Init ×0,9, Range ×0,8; disadvantage 0,75;
  Cleave ×1,18; Barrage range ×2; Demolition ×1,15.
- Stat 8 kartu disesuaikan; hasilnya kekuatan absolut naik mengikuti cost
  (Drone 15,1 → Titan 28,1) dan efisiensi koin turun (15,05 → 4,00).
- Tidak ada kartu di luar rentang 2–5 kemenangan; Bot 0/7 → 2/7, Guard 1/7 →
  3/7, Blade 6/7 → 4/7.
- Dikunci oleh `tests/test_balance.gd` (6 tes, termasuk kejujuran prediksi).
- Suite: 66/66 lulus.

Belum dikerjakan (Tahap 2–3): Momentum, 4 kartu baru, save/Continue,
lokalisasi ID/EN, menu lengkap, penghapusan kode grid, build Windows.

## Audit UI v2 + harness tes (2026-10-28)

Ditemukan dari review mockup `docs/ui/2026-10-28-ui-v2-preview.html` dan kode toko
di `main.gd`.

| ID | Bug | Status |
|---|---|---|
| BUG-UI-01 | Badge harga di pojok kartu menimpa huruf pertama nama ("…ot" untuk Bot) dan duplikat dengan harga di tombol | FIXED — harga dihapus dari kartu, hanya di tombol |
| BUG-UI-02 | Toko menampilkan kartu level 2 (seolah menjual kartu naik level) | FIXED — toko hanya level 1; level naik dari duplikat |
| BUG-UI-03 | Tombol beli: kartu 4 koin mati sementara kartu 3 koin hidup, tanpa alasan | FIXED — `main.gd` menyetel `disabled = coins < cost`; mockup menampilkan alasan "koin kurang" |
| BUG-UI-04 | Tooltip skill masih angka v1: Cleave +20%, Barrage Range ×3, Demolition +30% | FIXED — +18%, ×2, +15%; dikunci `test_skill_tooltips_match_engine_numbers` |
| BUG-TEST-01 | Test runner menghitung PASS untuk fungsi tes yang berhenti karena error runtime sebelum assertion | FIXED — runner mencatat `assertions_run`; tes tanpa assertion otomatis FAIL |

Bukti BUG-TEST-01: tes sementara dengan `10 / zero` sebelum assertion menghasilkan
`FAIL _tmp_silent::test_errors_before_asserting: tidak ada assertion yang dijalankan`,
lalu berkas sementaranya dihapus.

Suite setelah perbaikan: 68/68 lulus (sebelumnya 66, dua tes baru).

## Sesi UI v2 + rilis (2026-10-28, lanjutan)

| ID | Bug / pekerjaan | Status |
|---|---|---|
| BUG-SHOP-01 | `_offer_for_card` memakai `mini(cost, 2)`: semua kartu dijual maksimal 2 koin sehingga Titan (6) seharga 2 | FIXED — harga = `cost` kartu; fixture tes diberi koin cukup |
| BUG-SHOP-02 | Reroll bisa menawarkan kartu yang sama dua kali | FIXED — `_random_offer` menghindari duplikat bila katalog cukup |
| BUG-UI-05 | Layout duel 720p: dua baris kartu 250 px membuat tombol bawah terpotong | FIXED — mode kompak `138×196` untuk kartu arena/tray/briefing |
| BUG-UI-06 | Briefing memakai `scale` 0.62/0.78 yang tidak mengurangi ruang container | FIXED — diganti mode kompak |
| FEAT-01 | Save/Continue belum ada | DONE — `scripts/save_manager.gd`, autosave toko/sebelum misi/setelah hadiah, Continue di menu |
| FEAT-02 | UI masih tombol teks polos | DONE — komponen kartu v2, HUD chip, toko berbentuk kartu, duel 3 kolom, hasil 2 kolom |
| CLEAN-01 | 8 berkas kode grid + 2 tes lama tidak terpakai | DONE — dihapus; `hero_art.gd` dipertahankan |

Verifikasi akhir: **73/73 tes lulus**, boot tanpa `SCRIPT ERROR`, dan lima
screenshot layar (toko, toko penuh, briefing, duel, hasil) diperiksa visual.

Sisa pekerjaan tim: `docs/HANDOFF-SISA.md` (Momentum, 4 kartu baru, lokalisasi
ID/EN + Cara Main, build Windows) — sekitar 15–20% total.

## Sesi uji-main mandiri (2026-10-28, lanjutan)

Diuji dengan playthrough otomatis: setiap layar dikunjungi, screenshot disimpan,
dan semua `Control` diperiksa terhadap batas viewport 1280x720.

| ID | Bug | Status |
|---|---|---|
| BUG-LAYOUT-01 | Briefing menaruh dua deck (5+5 kartu kompak) berdampingan: lebar >1400 px, kartu terpotong dan tombol SIAP BERTANDING terdorong keluar layar | FIXED — dua baris terpisah dengan kartu mini 104x150 |
| BUG-LAYOUT-02 | Layar duel butuh 732 px di viewport 720 px; bagian bawah terpotong 12 px | FIXED — kartu kompak 138x182, margin 12 px, jarak body 6 px |
| BUG-LAYOUT-03 | `scale` dipakai untuk mengecilkan kartu di briefing (tidak mengurangi ruang container) | FIXED — mode `mini` di `CardDuelView` |
| BUG-SAVE-01 | Tes menulis dan MENGHAPUS save pemain sungguhan (pernah menghapus progres pemain) | FIXED — `main.gd` punya `save_path`; tes memakai `user://tests/*` |
| BUG-SAVE-02 | `OS.has_feature("headless")` bernilai **false** di Godot 4.7 walau `--headless`, jadi pengalihan save di mode tes tidak pernah jalan | FIXED — pakai `DisplayServer.get_name() == "headless"` |
| BUG-SAVE-03 | Tes Continue memanggil `game.free()` dua kali sehingga fungsi tes berhenti di tengah | FIXED |
| BUG-UI-07 | Menu menampilkan chip HUD run default (KOIN 8) padahal save pemain KOIN 0 | FIXED — HUD disembunyikan di fase menu |
| BUG-UI-08 | Layar champion/game over hanya punya satu tombol | FIXED — MENU + MAIN LAGI |

Verifikasi: `playthrough` otomatis melaporkan `overflow=0` untuk shop, shop_full,
briefing, duel, result, reward, champion, dan game_over; 73/73 tes lulus; md5 save
pemain identik sebelum dan sesudah menjalankan seluruh suite.

## Bug kritis input duel (2026-10-28)

| ID | Bug | Status |
|---|---|---|
| BUG-DUEL-01 | **Tidak bisa masuk pertandingan.** `_on_card_hovered` → `_render_duel_cards` → `show_duel` → `_new_screen` memanggil `add_child()` di dalam callback sinyal mouse. Godot menolak: `Parent node is busy setting up children`. Layar baru tidak pernah terpasang, jadi kartu tidak bisa dipilih dan tombol MULAI DUEL tetap mati | FIXED — hover hanya memperbarui kartu yang ada (`_render_duel_cards` tanpa rebuild layar) + slot pilihan `SelectedSlot` digambar ulang terpisah |
| BUG-SAVE-04 | Skrip uji windowed (`--script`) memakai save pemain dan menimpanya | FIXED — run dengan `--script` dialihkan ke `user://tests/autorun-*.json` |

Regresi dikunci `test_hover_does_not_rebuild_duel_screen` (hover tidak mengganti
layar/kartu, dan memilih kartu langsung mengaktifkan MULAI DUEL).

Bukti perbaikan (event mouse nyata, bukan `pressed.emit()`):
`E2E phase=duel selected=starter-drone confirm_disabled=false → final phase=result → E2E_RESULT OK`.

Catatan: tes unit sebelumnya tidak menangkap bug ini karena memanggil fungsi
langsung tanpa melewati jalur input; screenshot statis juga tidak menangkapnya.
Suite sekarang **74/74**.

## Panggung duel pseudo-3D (2026-10-28)

| ID | Temuan | Status |
|---|---|---|
| FEAT-03 | Hasil ronde hanya menampilkan angka, tanpa pertarungan | DONE — `scripts/battle_stage.gd` (arena perspektif, platform, bayangan, sorot) + `scripts/battle_fx.gd` (skill per kartu + benturan) |
| BUG-FX-01 | Efek benturan tidak terlihat karena `_draw()` induk digambar **di bawah** anak (sprite robot menutupi) | FIXED — FX dipindah ke node anak `z_index 20` |
| BUG-FX-02 | Dependensi melingkar `battle_stage` ⇄ `battle_fx` (parse error "Could not find type BattleStage") | FIXED — FX tidak lagi mengetik `BattleStage`, memakai konstanta lokal |
| BUG-FX-03 | Label skill pemain keluar panggung (y negatif) karena robot pemain lebih besar | FIXED — posisi label diklem ke dalam panggung |
| BUG-FX-04 | WARNING `_set_size` karena menyetel size pada node ber-anchor full-rect | FIXED — ukuran diserahkan ke anchor |

Suite: **75/75**, `OVERFLOW=0` pada layar hasil.

## Catatan metodologi

- Audit dilakukan dengan membaca seluruh `main.gd`, `scripts/arena_frame.gd`, `scripts/campus_building.gd`, `scripts/robot_token.gd`, `scripts/hero_art.gd`.
- Bug P0/P1 #1–#9 ditemukan dari pembacaan logika; #10–#20 dari analisis rendering/UI.
- Perbaikan P0/P1 disarankan dikerjakan lebih dulu dan dilindungi test alur (`tests/test_battle_flow.gd` sudah ada untuk battle; perlu test untuk wave-10-retry dan zona penempatan).
