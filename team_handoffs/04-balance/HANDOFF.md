# Handoff Anggota 4: Balance

## Data

- `cards.csv`: 8 hero, 12 kolom, nilainya sama dengan `scripts/card_data.gd`.
- `missions.csv`: 25 baris (5 misi x 5 slot), menggantikan `waves.csv` yang sudah dihapus.
- `playtest-sessions.csv`: 30 sesi, `tester = simulasi engine (bot)`, build `site-b7d2bcc+godot4.7.2`, seed 1001/2002/3003.

## Hasil ukur

- Profil progresif menang 15/15 sesi.
- Profil hemat kalah 4 dari 5 misi; misi 1 menang lewat batas aksi.
- 15/30 sesi berakhir di batas 60 aksi dan diputus rasio HP, bukan KO.
- Misi 5: pemain 18% HP sisa vs musuh 15%, selisih tipis.

## Terbuka

- 10 usulan di `balance-notes.md` belum diterapkan ke kode.
- Sesi hanya bot; belum ada sesi pemain manusia.
- `range` tidak dipakai `combat_engine.gd`, jadi sniper/artillery bertarung seperti unit jarak 1.

## Untuk integrator

Perubahan angka harus lewat `CardData`/`MissionData`; setelah diterapkan, jalankan ulang simulasi dan perbarui CSV agar tidak ada CSV yang menyimpang dari kode.
