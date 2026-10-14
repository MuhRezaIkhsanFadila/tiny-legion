# Tiny Legion — Laporan Audit Bug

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

## Catatan metodologi

- Audit dilakukan dengan membaca seluruh `main.gd`, `scripts/arena_frame.gd`, `scripts/campus_building.gd`, `scripts/robot_token.gd`, `scripts/hero_art.gd`.
- Bug P0/P1 #1–#9 ditemukan dari pembacaan logika; #10–#20 dari analisis rendering/UI.
- Perbaikan P0/P1 disarankan dikerjakan lebih dulu dan dilindungi test alur (`tests/test_battle_flow.gd` sudah ada untuk battle; perlu test untuk wave-10-retry dan zona penempatan).
