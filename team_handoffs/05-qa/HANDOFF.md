# Handoff Anggota 5: QA

## Kondisi berkas

- `test-matrix.csv`: 10 baris, semua `NOT_RUN`, `build_id` kosong. Requirement-nya masih versi lama (empat unit, Gerak/Serang/End Turn manual) dan belum cocok dengan battle 5v5 otomatis.
- `release-checklist.md`: belum ada centang; butir masih menyebut empat unit dan Taunt/Splash/Freeze/Poison.
- `evidence/`: 19 PNG (menu, cara main, shop, briefing, battle, result, reward, game over; `id` dan `en`) plus `qa-windowed-run.log` dengan header `BUILD 20261111-1704`.
- `bugs/`: hanya template `BUG-000-template.md`.

## Build

- `dist/TinyLegion.exe` ada (sekitar 109 MB) dan `dist/export-attempt2.log` berakhir `DONE`.
- Belum ada sesi QA bertanda build id, jadi build belum dinyatakan lolos.
- Belum diuji di komputer lain.

## Langkah berikut

1. Tulis ulang requirement test-matrix untuk alur 5v5 (shop, briefing, battle otomatis, reward, champion/game over).
2. Jalankan uji mouse nyata per baris, isi build id dan path bukti.
3. Pisahkan baris headless dan jangan pakai untuk PASS visual.
4. Perbarui release-checklist hanya dari hasil yang benar-benar dijalankan.
