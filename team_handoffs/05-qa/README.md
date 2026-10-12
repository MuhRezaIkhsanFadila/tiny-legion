# Panduan Anggota 5: QA dan Laporan Bug

## Tujuan

Tugas kamu adalah menguji build Tiny Legion, mencatat hasil setiap pengujian,
dan membuat laporan bug yang dapat direproduksi. Kamu tidak perlu coding dan
tidak boleh memperbaiki file game sendiri.

## Aplikasi yang Digunakan

- Build Windows Tiny Legion dari ketua tim.
- Microsoft Excel, Google Sheets, atau LibreOffice Calc.
- Snipping Tool untuk screenshot.
- Xbox Game Bar, OBS, atau perekam layar lain untuk video.
- Notepad atau VS Code untuk laporan Markdown.

## File yang Boleh Diubah

```text
team_handoffs/05-qa/test-matrix.csv
team_handoffs/05-qa/release-checklist.md
team_handoffs/05-qa/bugs/
team_handoffs/05-qa/evidence/
```

Jangan mengubah script, scene, data balance, localization, atau aset game.

## Sebelum Mulai Menguji

Minta informasi berikut dari ketua:

- File build atau executable.
- Build ID, misalnya `RC1`.
- Seed khusus jika ada.
- Daftar masalah yang sudah diketahui.
- Bagian yang harus diuji ulang.

Jangan mencampur hasil dari build yang berbeda. Jika ketua memberi RC2, buat
pengujian baru dan ubah Build ID menjadi RC2.

## Nilai Hasil Pengujian

Gunakan hanya nilai berikut pada kolom `result`:

- `NOT_RUN`: belum diuji.
- `PASS`: hasil sesuai requirement.
- `FAIL`: hasil salah dan ada bug.
- `BLOCKED`: tidak dapat diuji karena masalah lain.

## Langkah Pengerjaan

### 1. Siapkan lingkungan pengujian

Catat:

- Versi Windows.
- Resolusi layar.
- Apakah menggunakan mouse atau keyboard.
- Bahasa game.
- Build ID.

Jika memungkinkan, uji dari folder yang memiliki spasi, misalnya:

`C:\Games\Tiny Legion RC1\`

### 2. Isi test matrix

Buka `test-matrix.csv` dan jalankan satu baris pada satu waktu.

Contoh PASS:

```csv
QA-MENU-001,menu,Main Baru memulai run bersih,RC1,Windows 11,id,mouse,PASS,,,
```

Contoh FAIL:

```csv
QA-BATTLE-001,battle,Gerak lalu serang dapat dilakukan,RC1,Windows 11,id,mouse,FAIL,evidence/BUG-001.mp4,BUG-001,Tombol serang tetap aktif
```

Jangan menulis PASS hanya karena layar bisa dibuka. Lakukan tindakan yang
diminta dan periksa hasilnya.

### 3. Buat laporan untuk setiap bug

1. Salin `bugs/BUG-000-template.md`.
2. Ubah nama menjadi `BUG-001.md`, `BUG-002.md`, dan seterusnya.
3. Isi semua bagian.
4. Hubungkan bug ID dengan baris test matrix.

Contoh:

```markdown
# BUG-001: Tombol Serang Tetap Aktif

Severity: high
Status: open
Build ID: RC1
Environment: Windows 11 23H2, 1920x1080
Locale: id
Input: mouse
Save/seed: seed 12345
Test ID: QA-BATTLE-001

## Kondisi Awal

Blade mendapat giliran dan belum melakukan aksi.

## Langkah Reproduksi

1. Tekan tombol Serang.
2. Klik musuh yang disorot pink.
3. Tunggu animasi selesai.
4. Perhatikan tombol Serang.

## Hasil yang Diharapkan

Tombol Serang menjadi nonaktif.

## Hasil Sebenarnya

Tombol Serang masih aktif dan dapat ditekan lagi.

## Frekuensi

5/5.

## Bukti

`evidence/BUG-001.mp4`
```

### 4. Tentukan severity

Gunakan panduan:

| Severity | Arti |
|---|---|
| blocker | Game tidak dapat dijalankan atau run tidak dapat dilanjutkan |
| high | Gameplay utama salah, save hilang, crash, atau hasil battle salah |
| medium | Fitur dapat digunakan tetapi ada masalah nyata atau workaround |
| low | Masalah visual kecil, typo, atau polish |

Jangan memberi severity blocker hanya karena tampilan kurang bagus.

### 5. Simpan bukti

Simpan di folder `evidence/`:

```text
BUG-001-before.png
BUG-001-after.png
BUG-001.mp4
BUG-002.log
```

Screenshot sebaiknya memperlihatkan seluruh jendela game dan keadaan yang salah.
Video sebaiknya dimulai sebelum langkah pertama dan berhenti setelah bug muncul.

### 6. Uji semua bagian utama

Minimum area yang harus diuji:

#### Menu

- Main Baru.
- Continue tanpa dan dengan save.
- Pengaturan.
- Kredit.
- Keluar.

#### Draft

- Membeli kartu.
- Koin tidak cukup.
- Reroll.
- Offer yang sudah dibeli.
- Merge tiga unit sama.

#### Placement

- Menempatkan unit.
- Memindahkan unit.
- Menghapus unit dari arena.
- Auto-place.
- Maksimal empat unit.
- Battle tidak dapat dimulai dengan nol unit.

#### Battle

- Initiative.
- Gerak.
- Serang.
- Batal.
- Akhiri Giliran.
- Taunt, Splash, Freeze, dan Poison.
- Kematian unit.
- Menang, kalah, dan seri.
- Klik cepat tidak menjalankan aksi dua kali.

#### Save

- Save setelah Draft.
- Save setelah pembelian.
- Save setelah Placement.
- Save setelah Reward.
- Keluar saat battle lalu Continue.
- Continue memulai battle dari awal, bukan tengah giliran.

#### Bahasa

- Seluruh layar dalam Indonesia.
- Seluruh layar dalam Inggris.
- Tidak ada teks terpotong.
- Nama gedung tetap sama.

#### Visual dan audio

- UI pada 1280x720 dan 1920x1080.
- Empat gedung berada di arah yang benar.
- Delapan hero dapat dibedakan.
- Movement, target, dan unit aktif tidak bergantung pada warna saja.
- Musik dan SFX dapat diatur terpisah.

#### Build Windows

- ZIP dapat diekstrak.
- EXE dapat dibuka dengan double-click.
- Game berjalan tanpa Godot Editor.
- Game berjalan dari folder dengan spasi.
- Save tersimpan dan dapat dimuat kembali.

### 7. Isi release checklist

Centang `release-checklist.md` hanya jika benar-benar sudah diuji pada build yang
sama. Jika ada bug blocker atau high, jangan centang release sebagai selesai.

## Aturan Laporan Bug

Laporan bug harus menjawab:

1. Build mana yang diuji?
2. Kondisi awalnya apa?
3. Langkah tepat untuk memunculkannya apa?
4. Apa hasil yang seharusnya terjadi?
5. Apa yang benar-benar terjadi?
6. Seberapa sering masalah muncul?
7. Apa bukti visual atau log-nya?

Laporan seperti `game error`, `battle rusak`, atau `tombol tidak jalan` tidak
dapat diterima karena tidak dapat direproduksi.

## Jangan Dikerjakan

- Jangan memperbaiki kode atau scene sendiri.
- Jangan mengubah angka hero atau wave.
- Jangan mengubah hasil test menjadi PASS setelah menemukan bug.
- Jangan menghapus bug lama; ubah status setelah diperbaiki dan diuji ulang.
- Jangan mencampur hasil RC1 dan RC2.
- Jangan menguji tanpa mencatat locale dan input method.

## Checklist Sebelum Mengumpulkan

- [ ] Semua baris wajib di test matrix telah dijalankan.
- [ ] Setiap FAIL memiliki bug ID.
- [ ] Setiap bug memiliki langkah reproduksi.
- [ ] Setiap bug mencantumkan Build ID.
- [ ] Bug visual memiliki screenshot atau video.
- [ ] Indonesia dan Inggris sudah diuji.
- [ ] Mouse dan keyboard sudah diuji.
- [ ] Save/Continue sudah diuji.
- [ ] Build Windows diuji di komputer lain jika tersedia.
- [ ] Release checklist diisi sesuai hasil nyata.

## Cara Mengumpulkan

Kirim folder `05-qa` secara lengkap kepada ketua tim. Jangan mengubah nama file
bukti setelah nama tersebut ditulis dalam laporan bug.
