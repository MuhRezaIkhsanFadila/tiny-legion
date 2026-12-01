# Panduan Anggota 2: Teks Indonesia dan Inggris

## Tujuan

Menyiapkan seluruh teks game dalam Bahasa Indonesia (`id`) dan Bahasa Inggris (`en`) untuk alur 5v5: menu, cara main, shop, briefing, battle, result, reward, champion/game over.

## Sumber kebenaran

`scripts/locale.gd` berisi `const KEYS` dengan 117 key, tiap key `{"id": ..., "en": ...}`.

- `ui.csv` menyalin 117 key yang sama dengan kolom `keys,id,en`.
- `review-checklist.csv` punya 117 baris dengan kolom `key,screen,reviewed_id,reviewed_en,length_ok,notes`.
- Key baru harus ditambahkan integrator ke `locale.gd` lebih dulu; jangan mengarang key yang tidak ada di kode.

## Placeholder

Kode memakai format GDScript `%d` dan `%s`, bukan `{amount}`. Jumlah dan jenis token wajib sama pada `id` dan `en`.

Benar:

```csv
MENU_SAVED_RUN,MISI %d · HP %d · KOIN %d,MISSION %d · HP %d · COINS %d
```

Salah (token Inggris kurang satu):

```csv
MENU_SAVED_RUN,MISI %d · HP %d · KOIN %d,MISSION %d · COINS %d
```

## Istilah tetap

| Konsep | Indonesia | Inggris |
|---|---|---|
| Shop | Toko | Shop |
| Formation | Formasi | Formation |
| Frontline | Garis depan | Frontline |
| Backline | Garis belakang | Backline |
| Mission | Misi | Mission |
| Coins | Koin | Coins |
| Base HP | HP markas | Base HP |
| Upgrade | Upgrade | Upgrade |
| Merge | Menyatu | Merge |
| Stars | Bintang | Stars |

Nama gedung Hukum, FTI, Studi Islam, FISIP tidak diterjemahkan.

## Cek visual, bukan panjang string

`length_ok=true` hanya boleh diisi setelah teks dilihat langsung di layar:

1. Jalankan game windowed pada 1280x720 dan 1920x1080.
2. Buka menu, cara main, shop, briefing, battle, result, reward, champion, game over untuk `id`, lalu ulangi untuk `en`.
3. Pastikan tidak ada teks terpotong, tumpang tindih, atau keluar panel.
4. Tulis layar dan resolusi yang diperiksa di kolom `notes`, misalnya `1280x720 menu+reward ok; 1920x1080 battle ok`.

String pendek tetap bisa terpotong oleh panel sempit; pengukuran jumlah karakter bukan bukti.

## Status saat ini (2026-11-11)

- `ui.csv`: 117 baris, tanpa key duplikat, tanpa sel kosong, key identik dengan `locale.gd`.
- `review-checklist.csv`: 117 baris, semua flag `true`, tetapi kolom `notes` kosong sehingga tidak ada catatan layar/resolusi yang diperiksa.
- Artinya konsistensi data sudah, verifikasi visual belum terbukti. Jangan menyebut lokalisasi "lulus uji tampilan" sampai poin cek visual dijalankan.

## Aturan teknis

- Key unik, huruf kapital dan underscore.
- Tidak ada sel `id` atau `en` kosong, tanpa spasi di awal/akhir, tanpa line break.
- Teks berisi koma harus dibungkus tanda kutip CSV.
- File UTF-8, delimiter koma.

## Checklist

- [ ] 117 key di `ui.csv` sama dengan `locale.gd`.
- [ ] Token `%d`/`%s` sejenis dan sejumlah pada kedua bahasa.
- [ ] Tidak ada key duplikat atau sel kosong.
- [ ] Tiap key punya baris di `review-checklist.csv`.
- [ ] Flag `length_ok` didukung catatan layar dan resolusi.
- [ ] Nama gedung tidak diterjemahkan.

## Mengumpulkan

Kirim folder `02-localization` kepada integrator. Sebutkan key yang perlu ditambah atau diubah di `locale.gd`; anggota tidak mengedit script.
