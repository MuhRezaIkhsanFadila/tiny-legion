# Panduan Anggota 3: Musik, Efek Suara, dan Lisensi

## Tujuan

Tugas kamu adalah menyediakan musik dan efek suara untuk Tiny Legion, sekaligus
memastikan semua audio legal untuk didistribusikan bersama build Windows.

Kamu tidak perlu coding dan tidak perlu memasang audio ke dalam scene. Ketua tim
akan mengintegrasikan file audio ke game.

## Aplikasi yang Digunakan

- Browser untuk mencari sumber audio.
- Audacity, Ocenaudio, atau editor audio lain jika perlu.
- Excel/Google Sheets/VS Code untuk mengisi manifest.

## File yang Boleh Diubah

Kamu hanya boleh mengubah isi:

`team_handoffs/03-audio/`

Jangan mengubah `project.godot`, scene, script, atau audio bus game.

## Daftar Audio Minimum

### Musik

```text
music/music_menu.ogg
music/music_battle.ogg
music/music_result.ogg
```

### Efek suara

```text
sfx/ui_confirm.wav
sfx/ui_cancel.wav
sfx/ui_error.wav
sfx/unit_move.wav
sfx/attack_melee.wav
sfx/attack_ranged.wav
sfx/ability_taunt.wav
sfx/ability_splash.wav
sfx/ability_freeze.wav
sfx/ability_poison.wav
sfx/unit_hit.wav
sfx/unit_death.wav
sfx/result_win.wav
sfx/result_lose.wav
sfx/result_draw.wav
```

## Sumber Audio

Sumber yang dapat dipertimbangkan:

- Audio buatan sendiri.
- Kenney Assets.
- Freesound dengan lisensi yang sesuai.
- OpenGameArt dengan lisensi yang sesuai.
- Pixabay Audio jika lisensinya memperbolehkan distribusi di game.

Jangan menggunakan:

- Audio dari YouTube tanpa izin tertulis.
- Audio dari game, film, anime, atau aplikasi lain.
- Audio yang tidak mencantumkan pembuat dan lisensi.
- Audio berlisensi non-commercial jika game mungkin dipublikasikan secara umum.
- Audio dengan lisensi yang melarang redistribusi.

## Langkah Pengerjaan

### 1. Pilih arah suara

Tiny Legion memakai gaya Pixel Arcade dengan robot low-poly. Audio sebaiknya:

- Energik tetapi tidak terlalu keras.
- Memiliki nuansa arcade atau elektronik.
- Battle music dapat di-loop.
- SFX pendek dan mudah dibedakan.
- Freeze, poison, splash, dan taunt memiliki karakter berbeda.

### 2. Unduh file dan catat sumber saat itu juga

Setelah mengunduh satu file:

1. Simpan URL halaman sumber.
2. Catat nama pembuat.
3. Catat nama lisensi.
4. Simpan bukti lisensi jika tersedia.
5. Jangan menunggu sampai semua file terkumpul karena sumber mudah terlupakan.

### 3. Edit audio jika diperlukan

Untuk musik:

1. Potong bagian kosong panjang.
2. Buat awal dan akhir yang dapat di-loop dengan halus.
3. Pastikan volume tidak clipping.
4. Export sebagai OGG Vorbis.

Untuk SFX:

1. Potong bagian kosong di awal dan akhir.
2. Gunakan durasi singkat, biasanya di bawah dua detik.
3. Pastikan suara tidak pecah.
4. Export sebagai WAV.

Jangan menimpa file sumber sebelum yakin. Simpan salinan sumber di luar folder
handoff jika diperlukan.

### 4. Gunakan nama file yang benar

Aturan nama:

- Huruf kecil.
- Tidak memakai spasi.
- Pisahkan kata dengan underscore.
- Sesuai nama yang tercantum dalam `audio_manifest.csv`.

Benar:

`attack_melee.wav`

Salah:

`Attack Melee FINAL 2.wav`

### 5. Isi audio manifest

Buka `audio_manifest.csv` dan isi kolom yang kosong.

Contoh audio eksternal:

```csv
ui_confirm,sfx,sfx/ui_confirm.wav,SFX,false,-6,https://example.com/sound,Author Name,CC0,Tombol konfirmasi
```

Contoh audio buatan sendiri:

```csv
ui_confirm,sfx,sfx/ui_confirm.wav,SFX,false,-6,,Nama Anggota,ORIGINAL,Dibuat sendiri
```

Arti kolom:

- `audio_id`: ID audio; jangan diubah.
- `category`: `music` atau `sfx`.
- `file_path`: posisi file dari folder tugas.
- `bus`: `Music` atau `SFX`.
- `loop`: `true` untuk musik yang di-loop, selain itu `false`.
- `default_db`: rekomendasi volume dari -60 sampai 0.
- `source_url`: URL sumber.
- `author`: pembuat asli.
- `license_id`: contoh `CC0`, `CC-BY-4.0`, atau `ORIGINAL`.
- `notes`: modifikasi atau fungsi audio.

### 6. Isi dokumen lisensi

Untuk setiap file, tambahkan bagian di `AUDIO_LICENSES.md`:

```markdown
## ui_confirm

- File: `sfx/ui_confirm.wav`
- Judul asli: UI Click 01
- Pembuat: Author Name
- URL sumber: https://example.com/sound
- Jenis lisensi: CC0
- URL lisensi: https://creativecommons.org/publicdomain/zero/1.0/
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Dipotong dan diturunkan volumenya
- Distribusi bersama game diizinkan: Ya
```

Jika audio original, tulis nama pembuat dan `ORIGINAL`.

## Cara Memeriksa Hasil

1. Putar setiap file sampai selesai.
2. Pastikan file tidak diam atau rusak.
3. Pastikan musik dapat di-loop tanpa jeda besar.
4. Pastikan suara tidak clipping.
5. Cocokkan setiap file dengan baris manifest.
6. Pastikan tidak ada file audio yang tidak tercatat.
7. Pastikan semua sumber dan lisensi lengkap.

## Checklist Sebelum Mengumpulkan

- [ ] Tiga file musik tersedia dalam format OGG.
- [ ] Semua SFX minimum tersedia dalam format WAV.
- [ ] Nama file memakai lowercase snake case.
- [ ] Semua file tercatat di `audio_manifest.csv`.
- [ ] Semua audio memiliki sumber dan pembuat.
- [ ] Semua audio memiliki lisensi yang jelas.
- [ ] `AUDIO_LICENSES.md` lengkap.
- [ ] Tidak ada audio dari game, film, atau YouTube tanpa izin.
- [ ] Tidak ada script atau scene yang ikut berubah.

## Cara Mengumpulkan

Kirim folder `03-audio` secara lengkap. Jangan mengirim audio tanpa manifest dan
lisensi karena ketua tim tidak dapat memasukkannya ke build.
