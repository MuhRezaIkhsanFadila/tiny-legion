# Panduan Anggota 1: Referensi Visual Kampus

## Tujuan

Menyediakan empat PNG referensi gedung kampus bergaya isometrik 3D, satu contact sheet, satu layout arah, dan spesifikasi bangunan. Ini paket **referensi seni**, bukan scene Godot.

Arena runtime digambar prosedural oleh `scripts/arena_campuses.gd` (Control 2D, bukan `Node3D`). Kontrak lama yang meminta `campus_*.tscn` sudah tidak berlaku; `scenes/` hanya peninggalan dan tidak diisi.

## Arah gedung

| Arah | Gedung | File gambar |
|---|---|---|
| Utara | Hukum | `building-hukum.png` |
| Selatan | FTI | `building-fti.png` |
| Timur | Studi Islam | `building-studi-islam.png` |
| Barat | FISIP | `building-fisip.png` |

## Isi folder sekarang

| Berkas | Isi | Status |
|---|---|---|
| `building-hukum.png`, `building-fti.png`, `building-studi-islam.png`, `building-fisip.png` | Render isometrik 1000×780 per gedung | ada |
| `buildings-3d-sheet.png` | Contact sheet keempat gedung, 2524×856 | ada |
| `layout-reference.png` | Arah gedung dan lapangan pada 1280×720 | ada |
| `building-spec.md` | Proyeksi, palet hex, footprint, atap, jendela, posisi arena | ada |
| `manifest.csv` | `building_id,official_name,direction,scene_path,status,notes,path_png` | 4/4 `DONE` |

## Status nyata

- `manifest.csv` berstatus `DONE` untuk keempat gedung dan memuat `path_png` yang cocok dengan file di folder ini.
- Kolom `scene_path` **sengaja kosong**: paket ini bukan scene 3D dan tidak perlu `.tscn`. Kosong di sini bukan pekerjaan tertunda.
- Runtime arena sudah isometrik 3D: atap miring, sisi gelap, bayangan, dan tangga, digambar di `scripts/arena_campuses.gd`. Label tetap netral `KAMPUS 1` (utara, gate), `KAMPUS 2` (timur, dome), `KAMPUS 3` (selatan, stands), `KAMPUS 4` (barat, lab).
- Nama Hukum/FTI/Studi Islam/FISIP belum dipasang di runtime. PNG juga belum dipakai sebagai tekstur atau sprite; runtime menggambar geometri sendiri, bukan menempel gambar.
- Keputusan memakai nama resmi atau tekstur PNG ada di integrator, bukan di paket ini.

## Pekerjaan lanjutan (opsional)

1. Jaga konsistensi kamera, proyeksi, unit, dan skala keempat gambar dengan `building-spec.md` bila ada revisi.
2. Perbarui `building-spec.md` saat bentuk berubah dan `manifest.csv` saat status berubah.
3. Bila integrator meminta nama resmi di arena, serahkan usulan teks; perubahan `SIGNS` tetap di runtime, bukan di folder ini.

## Batasan

- Jangan membuat `.tscn`, script, `project.godot`, atau file build dari folder ini.
- Jangan menaruh `.import`, `.godot`, `.exe`, atau ZIP di folder ini.
- Gunakan path relatif; jangan `C:\Users\...`.
- 3–5 warna per gedung, tanpa transparansi atau shader rumit.

## Checklist

- [x] Empat PNG ada dan dapat dibuka (1000×780).
- [ ] Siluet keempat gedung berbeda dan terbaca — perlu tinjauan visual terakhir.
- [x] Contact sheet (2524×856) dan `layout-reference.png` (1280×720) ada.
- [x] `manifest.csv` mencerminkan keadaan nyata: 4/4 `DONE`, `path_png` terisi, `scene_path` kosong.
- [x] Tidak ada klaim integrasi yang berlebihan: runtime isometrik, label masih netral, PNG belum dipakai sebagai tekstur.

## Mengumpulkan

Paket ini sudah diterima integrator dan dipakai sebagai acuan geometri arena. Perubahan berikutnya dikirim ulang sebagai revisi folder, bukan commit.
