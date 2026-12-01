# Handoff Anggota 3: Audio

## Status: selesai dan terpasang

| Item | Keadaan |
|---|---|
| Musik | 3 OGG: `music_menu` (75 BPM, loop 4 bar), `music_battle` (124 BPM, loop 8 bar), `music_result` (96 BPM, loop 5 bar) |
| SFX | 15 WAV pendek: UI, gerak, serang, hit, death, result, dan empat nama ability legacy |
| Manifest | `audio_manifest.csv`, 18 baris, semua `ORIGINAL`, author "Sintesis prosedural (Hermes, Python)" |
| Lisensi | `AUDIO_LICENSES.md`, 18 bagian lengkap; tidak ada sampel pihak ketiga |
| Integrasi | 18 file disalin ke `assets/audio/music/` dan `assets/audio/sfx/`, 18 `.import` ada, dimuat `scripts/audio.gd` lewat bus `Music`+`SFX` |
| Build | ikut `dist/TinyLegion.exe` 2026-11-11 21:15 |

Pemutaran: musik menu/battle/result berganti per layar; SFX pada beli, reroll, mulai misi, hasil, hit, KO, dan skill saat replay pertempuran.

## Yang belum

- UI pengaturan volume/mute belum ada. Mesinnya siap: `Audio.set_music_volume(db)`, `Audio.set_sfx_volume(db)`, `Audio.set_muted(bool)`.
- Verifikasi mendengar di PC kedua belum; itu bagian QA final lintas-PC, bukan pekerjaan audio.

## Catatan penamaan

`ability_taunt/splash/freeze/poison` hanya nama file palet suara. Pemetaan `SKILL_SFX` memakainya untuk skill nyata (`bulwark`/`fortress` → taunt, `barrage` → splash, `unbreakable` → freeze, `demolition` → poison), bukan sebagai mekanik. Skill game saat ini `overclock`, `bulwark`, `marksman`, `cleave`, `fortress`, `barrage`, `unbreakable`, `demolition`; jangan menyiratkan mekanik lama ada di 5v5.

## Untuk integrator

- Aset sudah ada di `assets/audio/`; jangan salin ulang tanpa memperbarui manifest dan lisensi.
- Bila menambah skill baru, tambahkan SFX ke `SFX_IDS` dan `_skill_sfx()` di `scripts/audio.gd`, lalu perbarui `audio_manifest.csv` dan `AUDIO_LICENSES.md`.
- Bangun ulang `dist/TinyLegion.exe` setelah perubahan audio; build 21:15 belum memuat perubahan audio berikutnya.
