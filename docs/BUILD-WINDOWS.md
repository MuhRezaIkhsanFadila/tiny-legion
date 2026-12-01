# Windows Build — Tiny Legion

- Engine: Godot `4.7.2.stable.official.ed1daf0bf`
- Template resmi: `Godot_v4.7.2-stable_export_templates.tpz` (`4.7.2.stable`)
- Sumber template: https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
- Instalasi template: `C:/Users/User/AppData/Roaming/Godot/export_templates/4.7.2.stable/`
- Template terverifikasi: `windows_release_x86_64.exe` (105 MB)

## Riwayat build

| Waktu | Artefak | Ukuran | Isi | Status |
|---|---|---|---|---|
| 2026-11-11 17:14 | `dist/TinyLegion.exe` | 109.757.512 byte (105 MB) | build rilis pertama: 8 kartu, tanpa audio, lokalisasi belum lengkap | lolos run di luar editor |
| 2026-11-11 21:15 | `dist/TinyLegion.exe` | 110.529.240 byte (105 MB) | 12 kartu + varian, 18 aset audio, 159 key lokalisasi | digantikan |
| 2026-11-11 21:37 | `dist/TinyLegion.exe` | 110.530.248 byte (105 MB) | perbaikan terakhir lokalisasi 11 Nov | digantikan |
| **2026-11-16 16:08** | `dist/TinyLegion.exe` | **118.086.096 byte (113 MB)** | intro, pangkat komandan, peta kampus, layar profil, sinergi elemen, 12 GLB (14 berkas), 225 key | **build aktif** |

## Build aktif: 2026-11-16 16:08

Perubahan yang masuk sejak build 21:37:

1. **Aset 3D masuk ke PCK.** `assets/models/` berisi 14 berkas `.glb` (7,3 MB) beserta `.import` dan tekstur PNG-nya; **12** di antaranya dipetakan ke 12 kartu di `scripts/hero3d_roster.gd` (`HerculesBeetle.glb` dan `Hoverfly.glb` belum dipetakan). Preset memakai `export_filter="all_resources"`, jadi seluruh 14 GLB ikut dalam PCK tertanam meski baru 12 dipakai.
2. **Intro sinematik** (`scripts/intro_sequence.gd`): 7,0 dtk penuh, 2,0 dtk untuk kunjungan berikutnya, 1,5 dtk saat kurangi-animasi.
3. **Pangkat komandan + layar PROFIL** (`scripts/meta_progress.gd`, `scripts/profile_view.gd`), dengan simpan terpisah `user://meta_progress.json`.
4. **Peta kampus + hitung mundur battle** (`scripts/campaign_map_model.gd`, `scripts/team_battle_view.gd`).
5. **Sinergi elemen** (`scripts/synergy.gd`) dan **ekonomi jual/reroll** baru (`scripts/card_run_state.gd`: `[1,2,4]`, reroll 1 lalu +1).
6. **Lokalisasi 225 key** (204 + 21 `PROFILE_*`); `team_handoffs/02-localization/ui.csv` 225 baris, sinkron 1:1.

Selisih +7.555.848 byte terhadap build 21:37 konsisten dengan tambahan GLB + tekstur di dalam PCK.

Perintah:

```bash
C:/Users/User/Downloads/Godot_v4.7.2-stable_win64_console.exe --headless --path C:/Users/User/Downloads/tiny-legion --export-release "Windows Desktop" dist/TinyLegion.exe
```

Hasil: berhasil (`exit 0`), tanpa `SCRIPT ERROR`, tanpa `Parse Error`.

### Ekspor terpisah dari tes

Ekspor dan suite tes adalah dua langkah berbeda dan **tidak boleh dijalankan bersamaan**:

- Ekspor butuh waktu **±175 detik (≈ 3 menit)** di mesin ini, dominan dari import/paket GLB + tekstur. Jangan menyimpulkan ekspor gagal hanya karena tidak ada output selama beberapa menit.
- Suite penuh dijalankan terpisah dan selesai lebih cepat: `--headless --script res://tests/test_runner.gd` → **421/421 tes lulus di 44 suite, exit 0**.
- `tests/*` dikecualikan preset (`exclude_filter`), jadi hasil ekspor tidak membuktikan suite hijau; jalankan keduanya sebelum mengumumkan rilis.

## Preset

`export_presets.cfg` berisi preset `Windows Desktop` dengan `export_filter="all_resources"`, `exclude_filter="dist/*,docs/*,tests/*,team_handoffs/*,_*.gd"`, `binary_format/embed_pck=true`, arsitektur `x86_64`, output `dist/TinyLegion.exe`, dan enkripsi nonaktif.

## Verifikasi run di luar editor (build 16:08)

Dijalankan dari direktori kerja di luar proyek dengan executable absolut:

```bash
C:/Users/User/Downloads/tiny-legion/dist/TinyLegion.exe --headless --quit-after 90
```

Hasil 16 Nov: `exit 0`, 2 baris log (versi engine + OpenGL), **0** `ERROR`, 0 `SCRIPT ERROR`, 0 `Parse Error`.

Uji jendela nyata pada build ini belum diulang; verifikasi windowed terakhir tercatat untuk build 2026-11-11 21:15 (jendela `Tiny Legion` berstatus `Responding=True`, tanpa `SCRIPT ERROR`).

## Reproduksi

1. Pastikan template `4.7.2.stable` ada pada `C:/Users/User/AppData/Roaming/Godot/export_templates/4.7.2.stable/` dan memuat `windows_release_x86_64.exe`.
2. Pastikan `assets/audio/` berisi 18 file dan `assets/models/` berisi 14 `.glb` beserta `.import` + teksturnya; buka proyek sekali di editor bila `.import` belum ada.
3. Jalankan perintah export di atas dari `C:/Users/User/Downloads/tiny-legion`; beri waktu ±175 detik.
4. Jalankan `dist/TinyLegion.exe` dari direktori kerja di luar proyek; cek log bebas `SCRIPT ERROR` dan model 3D tampil di menu dan battle.
5. Jalankan suite penuh sebagai langkah terpisah dari folder proyek.

## Riwayat build 2026-11-11 21:15 dan 21:37

- 21:15 — 110.529.240 byte: 12 kartu + varian, 18 aset audio, 159 key lokalisasi. Re-export karena katalog naik dari 8 ke 12 kartu, audio terpasang, dan lokalisasi bertambah.
- 21:37 — 110.530.248 byte (+1.008 byte): perbaikan terakhir lokalisasi (label elemen, papan `CAMPUS`, tombol hadiah) dan pemisahan label bench. Suite saat itu 219/219 lulus.
- Keduanya sudah digantikan build 16 Nov; tidak ada salinan terpisah yang disimpan di repo.

## Riwayat build 2026-11-11 17:14

Build rilis pertama yang berhasil, dipertahankan sebagai pembanding.

- Artefak: `dist/TinyLegion.exe`, 109.757.512 byte (105 MB).
- Isi: 8 kartu inti, tanpa audio, lokalisasi sebagian, preset `Windows Desktop` x86_64 + `embed_pck`.
- Verifikasi: dijalankan di luar editor; jendela `Tiny Legion` merespons, tanpa `SCRIPT ERROR`; uji `--headless --quit-after 180` keluar `0`.
- Digantikan oleh build 21:15; tidak ada salinan terpisah yang disimpan di repo.
