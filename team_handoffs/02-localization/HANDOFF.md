# Handoff Anggota 2: Lokalisasi

## Tersedia

- `ui.csv`: 117 baris `keys,id,en`, sama dengan `const KEYS` di `scripts/locale.gd`.
- `review-checklist.csv`: 117 baris, semua flag `true`, `notes` kosong.

## Hasil pemeriksaan data

- 0 key duplikat, 0 sel kosong, 0 key di luar `locale.gd`.
- Token format memakai `%d`/`%s`; tidak ada placeholder `{...}`.

## Belum terbukti

- Belum ada catatan layar/resolusi untuk flag `length_ok`, jadi pemotongan teks di UI belum diverifikasi secara visual.
- Perlu putaran windowed 1280x720 dan 1920x1080 untuk `id` dan `en`.

## Untuk integrator

Key baru wajib ditambahkan ke `locale.gd` sebelum masuk `ui.csv`. Jika ada key yang dihapus dari kode, hapus juga dari `ui.csv` dan checklist agar tidak jadi baris yatim.
