# Panduan Anggota 2: Bahasa Indonesia dan Inggris

## Tujuan

Tugas kamu adalah menyiapkan seluruh tulisan Tiny Legion dalam Bahasa Indonesia
dan Bahasa Inggris. Kamu tidak perlu coding. Hasil tugas akan dibaca oleh sistem
localization Godot.

## Aplikasi yang Digunakan

Pilih salah satu:

- Microsoft Excel.
- Google Sheets.
- LibreOffice Calc.
- VS Code atau editor teks lain yang mendukung UTF-8.

## File yang Boleh Diubah

Kamu hanya boleh mengubah:

```text
team_handoffs/02-localization/ui.csv
team_handoffs/02-localization/review-checklist.csv
team_handoffs/02-localization/HANDOFF.md
```

Jangan mengubah script, scene, atau folder anggota lain.

## Memahami `ui.csv`

Format file:

```csv
keys,id,en
MENU_NEW_GAME,Main Baru,New Game
MENU_CONTINUE,Lanjutkan,Continue
```

Arti kolom:

- `keys`: ID yang dipakai kode game. Jangan diubah.
- `id`: tulisan Bahasa Indonesia.
- `en`: tulisan Bahasa Inggris.

## Langkah Pengerjaan

### 1. Buka file sebagai CSV UTF-8

Jika memakai Excel atau LibreOffice:

1. Buka `ui.csv`.
2. Pastikan delimiter yang dipakai adalah koma.
3. Pastikan encoding adalah UTF-8.
4. Jangan mengubah urutan kolom `keys,id,en`.

Jika memakai Google Sheets:

1. Import `ui.csv` ke spreadsheet kosong.
2. Kerjakan terjemahan.
3. Download kembali sebagai **Comma-separated values (.csv)**.
4. Pastikan nama file tetap `ui.csv`.

### 2. Lengkapi semua kategori teks

Tambahkan dan terjemahkan teks untuk:

- Menu utama dan konfirmasi Main Baru.
- Pengaturan bahasa dan audio.
- Shop, pembelian, reroll, dan pesan kegagalan.
- Placement dan batas empat unit.
- Battle, aksi Gerak/Serang/Batal/Akhiri Giliran.
- Nama status dan ability.
- Action log battle.
- Reward, Win, dan Game Over.
- Pesan save, load, dan save rusak.
- Nama dan deskripsi delapan hero.
- Kredit dan lisensi audio.

Contoh baris tambahan:

```csv
MENU_CONFIRM_NEW_GAME,Hapus permainan lama dan mulai baru?,Delete the previous run and start a new one?
ERROR_NOT_ENOUGH_COINS,Koin tidak cukup,Not enough coins
PLACEMENT_UNIT_LIMIT,Maksimal empat unit,Maximum four units
BATTLE_SELECT_MOVE,Pilih kotak tujuan,Select a destination
BATTLE_SELECT_TARGET,Pilih target serangan,Select an attack target
RESULT_COINS_GAINED,Mendapat {amount} koin,Gained {amount} coins
CARD_DRONE_NAME,Drone,Drone
CARD_DRONE_DESCRIPTION,Robot cepat dengan efek Freeze,A fast robot with Freeze
ABILITY_FREEZE_DESCRIPTION,Melewatkan satu giliran target,Skips the target's next turn
```

### 3. Jaga placeholder

Placeholder adalah teks dalam kurung kurawal, misalnya `{amount}` atau `{wave}`.
Placeholder harus sama pada kedua bahasa.

Benar:

```csv
HEADER_WAVE,Wave {wave}/10,Wave {wave}/10
```

Salah:

```csv
HEADER_WAVE,Wave {wave}/10,Wave 1/10
```

### 4. Gunakan gaya bahasa yang konsisten

Gunakan kata berikut secara konsisten:

| Konsep | Indonesia | Inggris |
|---|---|---|
| Move | Gerak | Move |
| Attack | Serang | Attack |
| End Turn | Akhiri Giliran | End Turn |
| Shop | Toko | Shop |
| Placement | Penempatan | Placement |
| Coins | Koin | Coins |
| Wave | Wave | Wave |

Jangan menerjemahkan nama resmi berikut:

- Hukum
- FTI
- Studi Islam
- FISIP

### 5. Periksa panjang tulisan

Gunakan teks tombol yang singkat. Hindari terjemahan panjang seperti:

`Silakan menekan tombol ini untuk mengakhiri giliran unit sekarang`

Gunakan:

`Akhiri Giliran`

### 6. Isi review checklist

Setelah satu key diperiksa, isi `review-checklist.csv`:

```csv
MENU_NEW_GAME,menu,true,true,true,
```

Arti nilai:

- `reviewed_id=true`: Bahasa Indonesia sudah diperiksa.
- `reviewed_en=true`: Bahasa Inggris sudah diperiksa.
- `length_ok=true`: teks cukup pendek untuk UI.
- `notes`: catatan jika ada keputusan khusus.

Tambahkan satu baris checklist untuk setiap key di `ui.csv`.

## Aturan Teknis

- Setiap key harus unik.
- Key menggunakan huruf kapital dan underscore.
- Tidak boleh ada sel terjemahan kosong.
- Jangan menambah spasi di awal atau akhir teks.
- Jangan memasukkan line break di dalam sel.
- Jangan mengubah nama key yang sudah ada.
- Jangan memakai koma di dalam teks kecuali teks dibungkus tanda kutip CSV.
- Jangan mengubah format placeholder.

## Cara Memeriksa Hasil

1. Urutkan kolom key dan cari key yang duplikat.
2. Cari sel kosong pada kolom `id` dan `en`.
3. Cari semua `{...}` dan bandingkan placeholder kedua bahasa.
4. Pastikan nama gedung sama persis pada kedua bahasa.
5. Buka CSV dengan editor teks dan pastikan tidak rusak menjadi satu kolom.
6. Pastikan file tersimpan dalam UTF-8.

## Checklist Sebelum Mengumpulkan

- [ ] Semua key memiliki Bahasa Indonesia.
- [ ] Semua key memiliki Bahasa Inggris.
- [ ] Tidak ada key duplikat.
- [ ] Placeholder kedua bahasa sama.
- [ ] Nama gedung tidak diterjemahkan.
- [ ] Semua baris ada di `review-checklist.csv`.
- [ ] Semua kolom review bernilai `true`.
- [ ] File tersimpan sebagai CSV UTF-8.
- [ ] Tidak ada script atau scene yang ikut berubah.

## Cara Mengumpulkan

Kirim folder `02-localization` kepada ketua tim. Sertakan catatan jika ada istilah
yang perlu diputuskan bersama.
