# Panduan Anggota 5: QA, Bukti, dan Bug

## Tujuan

Menguji build Tiny Legion, mencatat hasil per baris, dan menulis bug yang dapat direproduksi. Tidak memperbaiki kode.

## Dua jalur uji, jangan dicampur

| Jalur | Cara | Bukti yang sah |
|---|---|---|
| Mouse nyata | Build windowed (`dist/TinyLegion.exe` atau jalan dari editor), input pengguna asli | Screenshot seluruh jendela + log dengan build id |
| Headless | `--headless --script res://tests/test_runner.gd` | Log tes otomatis; hanya membuktikan logika, bukan UI |

Tulis jalur di kolom `input` (`mouse`, `keyboard`, `headless`). Baris headless tidak boleh berstatus PASS untuk requirement visual.

## Nilai hasil

- `NOT_RUN`: belum dijalankan.
- `PASS`: aksi dilakukan dan hasilnya diperiksa pada build yang tercatat.
- `FAIL`: hasil salah, wajib punya `bug_id`.
- `BLOCKED`: tidak bisa diuji karena build/fitur belum ada; tulis alasannya di `notes`.

## Bukti wajib

- Setiap FAIL dan setiap PASS visual butuh file di `evidence/` dan `build_id` terisi.
- Screenshot harus memperlihatkan seluruh jendela game pada resolusi yang dicatat.
- Log contoh: `evidence/qa-windowed-run.log` yang dibuka dengan baris `BUILD 20261111-1704`.

## Jangan mencentang lintas-PC tanpa tes

`dist/TinyLegion.exe` ada dan `dist/export-attempt2.log` berakhir `DONE`, tetapi belum ada sesi QA yang mencatat build id. Jangan mencentang "berjalan di komputer lain", "tanpa Godot Editor", atau "siap rilis" tanpa benar-benar menjalankannya. Jika belum diuji, tandai `NOT_RUN` atau `BLOCKED` dengan alasan.

## Cakupan minimum (game 5v5)

- Menu: Main Baru, Lanjutkan, Cara Main, bahasa, audio, keluar.
- Shop: beli, koin tidak cukup, reroll 1 koin, merge otomatis 3 salinan menjadi bintang 2 lalu 3, jual.
- Briefing: deck lawan 5 slot, 2 depan 3 belakang, hadiah misi.
- Battle: 5v5 berjalan otomatis, skill 8 hero, elemen, skip, jeda.
- Result: pemenang, unit selamat, aksi.
- Reward: 6 koin lalu pilih upgrade / +4 koin / +15 HP; kalah -15 HP dan +3 koin.
- Champion setelah misi 5, Game Over saat HP markas 0.
- Save/Continue setelah shop, battle, reward; keluar saat battle.
- Locale `id` dan `en`; audio; 1280x720 dan 1920x1080.

## Status saat ini

- `test-matrix.csv`: 10 baris, semua `NOT_RUN`, `build_id` kosong. Requirement masih warisan desain lama — "maksimal empat unit", "Gerak lalu serang", "End Turn" — yang tidak cocok dengan battle 5v5 otomatis. Perlu ditulis ulang oleh pemilik CSV sebelum dijalankan.
- `release-checklist.md`: belum ada centang, tetapi butirnya masih menyebut empat unit serta Taunt/Splash/Freeze/Poison.
- `evidence/`: 19 PNG dan 1 log dari build `20261111-1704`, belum dihubungkan ke baris test-matrix mana pun.
- Build Windows ada di `dist/`, bukan berarti sudah lolos QA.

## Bug

Salin `bugs/BUG-000-template.md` menjadi `BUG-001.md` dan seterusnya. Isi: build id, environment, locale, input, kondisi awal, langkah reproduksi, hasil diharapkan, hasil sebenarnya, frekuensi, bukti. Severity: `blocker`, `high`, `medium`, `low`.

## Jangan

- Memperbaiki kode atau aset.
- Mengubah PASS/FAIL setelah bug ditemukan tanpa uji ulang.
- Menghapus bug lama; ubah status setelah diperbaiki dan diuji ulang.
- Mencampur hasil antar build.

## Checklist

- [ ] Setiap baris yang dijalankan punya `build_id`, environment, locale, dan input.
- [ ] Setiap FAIL punya `bug_id` dan bukti.
- [ ] PASS visual didukung screenshot dan log.
- [ ] `id` dan `en` diuji terpisah.
- [ ] Mouse nyata dan headless dicatat di baris berbeda.
- [ ] `release-checklist.md` diisi sesuai hasil nyata, bukan target.

## Mengumpulkan

Kirim folder `05-qa` lengkap. Sebutkan build id yang diuji dan butir yang masih `BLOCKED`.
