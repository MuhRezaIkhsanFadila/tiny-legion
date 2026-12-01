# Panduan Anggota 3: Audio Original dan Lisensi

## Tujuan

Menyediakan musik dan efek suara original untuk Tiny Legion beserta provenance dan lisensi yang jelas. Paket ini sudah diintegrasikan ke runtime.

## Isi paket

Musik OGG (3):

```text
music/music_menu.ogg    75 BPM, loop 4 bar
music/music_battle.ogg  124 BPM, loop 8 bar
music/music_result.ogg  96 BPM, loop 5 bar
```

Efek suara WAV (15):

```text
sfx/ui_confirm.wav      sfx/ui_cancel.wav       sfx/ui_error.wav
sfx/unit_move.wav       sfx/attack_melee.wav    sfx/attack_ranged.wav
sfx/ability_taunt.wav   sfx/ability_splash.wav  sfx/ability_freeze.wav
sfx/ability_poison.wav  sfx/unit_hit.wav        sfx/unit_death.wav
sfx/result_win.wav      sfx/result_lose.wav     sfx/result_draw.wav
```

Semua file sintesis prosedural original (Python/numpy), bukan unduhan dari bank audio. `audio_manifest.csv` mencatat `author = Sintesis prosedural (Hermes, Python)`, `license_id = ORIGINAL`, `source_url` kosong.

## Status nyata

| Hal | Keadaan |
|---|---|
| Aset di folder paket | 18 file (3 OGG + 15 WAV), semuanya ada |
| Manifest | `audio_manifest.csv`, 18 baris, path cocok dengan file |
| Lisensi | `AUDIO_LICENSES.md`, **18 bagian** lengkap (file, judul, pembuat, URL sumber, jenis lisensi, atribusi, modifikasi, izin distribusi) |
| Penyalinan ke proyek | sudah, di `assets/audio/music/` dan `assets/audio/sfx/` |
| Impor Godot | sudah, 18 berkas `.import` ada |
| Runtime | `scripts/audio.gd` membuat bus `Music` dan `SFX`, memuat aset, memutar musik per layar dan SFX per event |
| Build | ikut masuk `dist/TinyLegion.exe` 2026-11-11 21:15 (`embed_pck`) |

Pemetaan pemutaran di runtime:

| Layar / event | Suara |
|---|---|
| Menu | `music_menu` |
| Toko: beli, reroll, mulai misi | `ui_confirm` (gagal → `ui_error`) |
| Pertempuran | `music_battle`; `unit_hit`, `unit_death`, dan SFX skill saat replay |
| Hasil | `music_result` + `result_win` / `result_lose` / `result_draw` |

## Nama ability legacy = palet suara

`ability_taunt`, `ability_splash`, `ability_freeze`, `ability_poison` adalah nama warisan kontrak lama. Game 5v5 tidak punya mekanik taunt/splash/freeze/poison; skill yang ada: `overclock`, `bulwark`, `marksman`, `cleave`, `fortress`, `barrage`, `unbreakable`, `demolition`.

Keempat file itu dipetakan sebagai palet suara untuk skill nyata lewat `SKILL_SFX` di `scripts/team_battle_view.gd`: `bulwark`/`fortress` → `ability_taunt`, `barrage` → `ability_splash`, `unbreakable` → `ability_freeze`, `demolition` → `ability_poison`. Jangan menulis di manifest atau handoff bahwa kemampuan tersebut ada sebagai mekanik.

## Yang belum

- Belum ada UI pengaturan volume atau tombol mute. API `Audio.set_music_volume()`, `set_sfx_volume()`, `set_muted()` sudah tersedia dan teruji di `tests/test_audio.gd`, tetapi belum ada kontrol di layar.
- Verifikasi mendengar di mesin kedua ( speaker/headset berbeda) masuk lingkup QA final, belum dilakukan.

## Aturan

- Nama file huruf kecil, underscore, tanpa spasi.
- Jangan memakai audio tanpa sumber dan lisensi jelas.
- Jangan mengubah script, scene, audio bus, atau `project.godot` dari paket ini.
- Jangan menimpa file sumber setelah manifest dan lisensi diisi; bila file diganti, perbarui bagian lisensinya.

## Cara memeriksa

1. Putar setiap file sampai selesai; tidak diam, tidak rusak, tidak clipping.
2. Musik loop tanpa jeda besar.
3. Cocokkan setiap file dengan satu baris manifest dan satu bagian lisensi.
4. Pastikan tidak ada file audio yang tidak tercatat, dan tidak ada baris manifest tanpa file.
5. Jalankan `tests/test_audio.gd`; suite memeriksa keberadaan dan impor 18 aset serta independensi volume musik/SFX.

## Checklist

- [x] 3 OGG dan 15 WAV ada dan dapat diputar.
- [x] `audio_manifest.csv` 18 baris, path cocok dengan file.
- [x] `AUDIO_LICENSES.md` berisi 18 bagian lengkap.
- [x] Aset disalin ke `assets/audio/` dan diimpor Godot.
- [x] Audio terpasang di runtime dan ikut build 21:15.
- [ ] Kontrol volume di layar (belum, lihat bagian "Yang belum").

## Mengumpulkan

Paket sudah diterima integrator. Perubahan berikutnya (misalnya SFX untuk skill baru) dikirim sebagai revisi folder beserta pembaruan manifest dan lisensi.
