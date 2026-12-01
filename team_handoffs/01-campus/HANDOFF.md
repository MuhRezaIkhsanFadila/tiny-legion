# Handoff Anggota 1: Referensi Kampus

## Status: selesai

| Item | Keadaan |
|---|---|
| Empat PNG gedung | ada, 1000×780: `building-hukum.png` (utara), `building-fti.png` (selatan), `building-studi-islam.png` (timur), `building-fisip.png` (barat) |
| Contact sheet | `buildings-3d-sheet.png`, 2524×856 |
| Layout arah | `layout-reference.png`, 1280×720 |
| Spesifikasi | `building-spec.md`: proyeksi, palet hex, footprint, atap, jendela, posisi arena |
| Manifest | `manifest.csv`, 4/4 `DONE`, `path_png` terisi |
| Runtime | arena isometrik 3D di `scripts/arena_campuses.gd` |

## Soal `scene_path` kosong

`scene_path` kosong untuk keempat baris dan itu **bukan** pekerjaan tertunda. Paket ini referensi seni 2D; tidak ada scene `Node3D` yang perlu dibuat. Folder `scenes/` hanya peninggalan kontrak lama dan tidak diisi.

## Yang belum, dan memang di luar paket

- Nama resmi Hukum/FTI/Studi Islam/FISIP belum dipasang di runtime. Label masih netral `KAMPUS 1`–`KAMPUS 4` lewat `SIGNS` di `scripts/arena_campuses.gd`.
- PNG belum dipakai sebagai tekstur atau sprite. Arena menggambar atap miring, sisi gelap, bayangan, dan tangga secara prosedural, mengikuti referensi ini.

## Untuk integrator

- Ganti label ke nama resmi cukup dengan mengubah `SIGNS`; cek agar tidak bertabrakan dengan label HUD dan tetap terbaca pada 1280×720.
- Bila ingin tekstur PNG, itu perubahan runtime: muat `res://team_handoffs/01-campus/...` atau salin ke `assets/`, lalu sesuaikan `_draw_*` di `arena_campuses.gd`. Ukuran arena tidak perlu berubah.
- Jangan mengubah `manifest.csv` menjadi `NOT_STARTED`; keempat gedung sudah selesai digambar.
