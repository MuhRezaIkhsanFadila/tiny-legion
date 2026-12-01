# Handoff Lanjutan: Peta & Gedung Kampus ala UNISKA

Status per 19 Nov 2026. Aset dan kode sudah masuk ke project, tapi **belum pernah dijalankan di Godot**. Semua pengecekan di bawah dibuat di luar Godot, jadi verifikasi di Godot adalah tugas pertama.

## Yang sudah ada

| Bagian | File | Keterangan |
|---|---|---|
| Peta kampus 4K | `assets/campus/uniska_campus_map.png` (3840x1600) | Gedung keliling beratap genteng, halaman dan lapangan, parkiran motor, masjid, jalan, permukiman, sungai |
| Layar PETA KAMPUS | `scripts/campus_map_view.gd`, `main.gd` (`show_campaign_map()`) | 5 kartu misi menempel di gedungnya dengan pin dan garis |
| Gedung arena battle | `assets/campus/arena_{north,east,south,west}.png`, `scripts/arena_campuses.gd` | Menggantikan gedung prosedural; gedung lama jadi cadangan otomatis |
| Wallpaper UHD | `team_handoffs/01-campus/map-render/uniska_campus_map_uhd.png` (3840x2160) | Untuk poster/promo, tidak ikut build |
| Script render | `team_handoffs/01-campus/map-render/render_campus.py`, `arena_buildings.py` | Python 3 + Pillow + numpy; cara pakai di `README.md` |
| Cadangan | `.claude_tmp/main.gd.bak`, `.claude_tmp/arena_campuses.gd.bak` | Versi sebelum diubah |

Lokasi misi di peta: Hukum = sayap utara (lobi bergevel), FISIP = sayap barat, Studi Islam = sayap timur, FTI = sayap selatan, Lapangan Utama = lapangan tengah.

## Tugas — WAJIB (urut)

### 1. Import dan jalankan di editor
- [ ] Buka project di Godot 4.7.2. Pastikan 5 PNG di `assets/campus/` ter-import tanpa error. File `.import` sudah disiapkan dengan `mipmaps/generate=true`.
- [ ] Kalau editor menanyakan reload `main.gd` atau `scripts/arena_campuses.gd`, pilih **Reload**. Jangan simpan buffer lama, karena itu akan menimpa perubahan.
- [ ] Cek panel Output: tidak boleh ada parse error di `campus_map_view.gd` atau `arena_campuses.gd`.

### 2. Jalankan seluruh tes
```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd
```
- [ ] `test_campaign_map_flow.gd` lolos (5 `MapNode*`, 5 `MapNodeState*`, `MapBack`).
- [ ] `test_arena_campuses.gd` lolos. Geometri, alpha, label KAMPUS 1–4, dolly, dan shake tidak diubah, jadi mestinya tetap hijau.
- [ ] `test_locale_leaks.gd` lolos. Kartu peta sekarang menampilkan `"%d · %s"` dan nama misi.
- [ ] Bila ada yang merah, catat di `team_handoffs/05-qa/bugs/` sebelum diperbaiki.

### 3. Cek visual dan simpan bukti
Simpan screenshot ke `team_handoffs/05-qa/evidence/`:
- [ ] Layar PETA KAMPUS di 1280x720 dan 1920x1080, bahasa ID dan EN. Pastikan kartu tidak keluar dari bingkai, tidak saling tumpuk, dan teks "LAPANGAN UTAMA"/"MAIN FIELD" membungkus rapi.
- [ ] Layar peta saat misi 1 aktif, saat misi 3 aktif, dan saat kampanye tamat (semua TUNTAS).
- [ ] Arena battle di 1280x720 dan 1920x1080: gedung tidak tertutup HUD, papan KAMPUS 1–4 terbaca, gedung tetap di belakang kartu unit, dan getar/zoom saat skill masih jalan.
- [ ] Cek di mode reduced motion (Settings).

### 4. Export ulang build
- [ ] Ikuti `docs/BUILD-WINDOWS.md` untuk export `dist/TinyLegion.exe`. Build yang ada sekarang (18 Nov) belum berisi aset baru.
- [ ] Jalankan `.exe` hasil export dan pastikan peta serta gedung arena muncul. Ini mengecek bahwa PNG benar-benar ter-pack, bukan dibaca dari folder.
- [ ] Catat ukuran `.exe` baru. PNG peta menambah sekitar 6–7 MB.

### 5. Rapikan
- [ ] Hapus folder `.claude_tmp/` setelah semua oke.
- [ ] Commit file baru: `assets/campus/`, `scripts/campus_map_view.gd`, `team_handoffs/01-campus/map-render/`, plus perubahan `main.gd` dan `scripts/arena_campuses.gd`.
- [ ] Perbarui `team_handoffs/01-campus/README.md`, `HANDOFF.md`, dan `manifest.csv`. Bagian "PNG belum dipakai sebagai tekstur" sudah tidak berlaku.

## Tugas — PERLU KEPUTUSAN TIM

- [ ] **Nama gedung di arena.** Arena masih memakai label netral KAMPUS 1–4, dan tes `test_arena_campuses.gd` memang mewajibkan itu. Kalau mau diganti HUKUM/FTI/STUDI ISLAM/FISIP (kunci `CAMPUS_NAME_*` sudah ada di `scripts/locale.gd`), tesnya ikut diubah.
- [ ] **Nama dan logo UNISKA.** Gambar sengaja dibuat tanpa teks dan tanpa logo, cuma "gaya" UNISKA. Kalau mau menulis nama atau memasang logo kampus asli, minta izin pihak kampus dulu.
- [ ] **Gedung arena per misi.** Sekarang keempat gedung arena sama di semua misi. Opsi: gedung yang sesuai lokasi misi ditampilkan paling menonjol, misalnya misi FTI menaruh FTI di utara.
- [ ] **Harmoni warna.** Gedung bergaya siang hari (krem dan genteng), sementara lantai arena bertema neon gelap. Opsi: render versi malam (lampu jendela menyala, langit gelap) lewat parameter `SUN` dan grading di `render_campus.py`.

## Tugas — OPSIONAL / POLES

- [ ] Kartu misi di peta belum bisa diklik atau dipilih dengan keyboard/controller. Bisa dijadikan tombol yang membuka briefing misi.
- [ ] Tiang portico di lobi Hukum tertutup dinding (bug render kecil di `portico()`).
- [ ] Penanda masjid di peta (titik kuning) belum berlabel. Tambah tooltip atau label kecil "MASJID".
- [ ] Siluet kampus di `scripts/command_backdrop.gd` (latar menu) dan `CampusBackdrop` di `scripts/intro_sequence.gd` masih gaya neon lama. Bisa diselaraskan pakai `render_campus.py`.
- [ ] Tambah tes baru: `CampusMapView.ANCHORS` punya kelima lokasi `MissionData`, kartu tetap di dalam bingkai peta pada 1152x648 sampai 1920x1080, dan `ArenaCampuses.art_for()` mengembalikan tekstur untuk keempat sisi.
- [ ] Untuk PC kentang: pertimbangkan versi peta 2560 px atau kompresi VRAM. Sekarang peta 4K lossless memakai sekitar 33 MB VRAM dengan mipmap.

## Catatan teknis

- Kalau gambar gagal dimuat, kode tidak crash. Peta jatuh ke denah sederhana dan arena jatuh ke gedung prosedural lama.
- Kalau `render_campus.py` dirender ulang dengan tata letak berbeda, salin isi `anchors.json` ke konstanta `ANCHORS` di `scripts/campus_map_view.gd`.
- Ukuran kotak gedung arena dikunci oleh tes (`complexes()`). Jangan ubah rasio PNG arena tanpa menyesuaikan `TARGETS` di `arena_buildings.py`.
