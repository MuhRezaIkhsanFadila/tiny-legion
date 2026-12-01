# Spesifikasi Gedung Kampus — Referensi 2D Isometrik

Referensi gambar: `buildings-3d-sheet.png`, `building-hukum.png`, `building-fti.png`, `building-studi-islam.png`, `building-fisip.png`, dan `layout-reference.png`.

## Sistem gambar bersama

- **Kanvas arena:** 1280 x 720 px. Latar `#0a0e12`.
- **Satuan arena:** 1 unit = 38 px pada referensi layout 720p. Arena tengah = 14 x 14 unit.
- **Proyeksi 2D:** untuk titik dunia `(x, y, z)`, gunakan `screen_x = center_x + (x - y) * 0.866 * unit_px` dan `screen_y = base_y + (x + y) * 0.5 * unit_px - z * unit_px`. Sumbu `x` mengarah kanan-bawah, sumbu `y` mengarah kiri-bawah, `z` lurus ke atas.
- **Urutan gambar:** bayangan tanah buram → podium/alas → dinding sisi kiri-depan → dinding sisi kanan → atap → jendela/pintu/papan → dekorasi depan. Semua gedung memakai sudut kamera, unit, dan skala yang sama.
- **Pencahayaan datar:** bidang atap paling terang, dinding kiri/depan +5% terang dari warna utama, dinding kanan -20% gelap. Jendela harus diproyeksikan ke bidang dinding, bukan ditempel sebagai persegi layar.
- **Bayangan:** poligon footprint digeser `(+0.42, +0.30)` unit dari alas, warna hitam alpha 45–55%, blur kira-kira 7 px pada 720p.
- **Papan nama:** teks putih hangat `#edf4f5`, huruf tebal kapital, diletakkan pada bidang depan (`y` minimum) agar terbaca. Gunakan ukuran minimal 18 px pada layout 1280 x 720.

## Tabel implementasi

| Gedung / arah | Palet warna (hex) | Footprint (lebar x dalam x tinggi) | Tipe atap | Fitur dinding | Pola jendela | Dekorasi | Kunci siluet | Posisi / scale arena |
|---|---|---:|---|---|---|---|---|---|
| **Hukum / utara** | utama `#1d3350`; sisi gelap `#16273e`; pilar `#33587f`; atap `#0e1c2d`; aksen emas `#f2be5c`; kaca `#0a1420` | **4.4 x 3.0 x 3.05 u**; podium 5.8 x 4.0 x 0.26 u | Atap limas rendah warna navy gelap, overhang 0.22 u; pedimen segitiga di depan portiko | Fasad simetris lima pilar silinder; entablature/pedimen tengah; pintu ganda gelap di tengah; dua lampu emas | Empat bukaan tinggi 0.44 x 0.90 u pada fasad depan, empat 0.44 x 0.90 u di sisi kanan; ambang terang tipis | Dua pohon bundar kiri/kanan belakang, dua pohon kecil; undakan masuk 3 tingkat | **Pedimen klasik dengan lima pilar simetris** | Tengah sisi **utara**, pusat `(0, -8.8, 0)`; rotasi layar 0°; scale `1.00`; muka/papan ke arena (ke selatan) |
| **FTI / selatan** | utama `#2b2145`; menara `#382b56`; cyan `#4fd1c5`; panel `#16222b`; logam `#93a5aa`; kaca `#0d1420`; beacon `#ff7b6b` | **4.0 x 3.3 x 6.0 u**; podium 4.8 x 4.0 x 0.22 u | Atap datar berpanel surya; dek menara 1.9 x 1.9 u; antena sampai tinggi 6.0 u | Massa slab 3 lantai dengan menara offset kiri; tiga strip lantai cyan; sirip vertikal di sisi kanan; kanopi masuk cyan | Grid fasad depan 7 kolom x 3 baris, modul 0.40 x 0.22 u; sisi kanan 5 kolom x 3 baris, modul 0.44 x 0.22 u | Tiga panel surya, tiang antena dengan dua crossbar dan beacon merah, dua pohon kecil | **Menara teknologi offset, antena, dan garis cyan terang** | Tengah sisi **selatan**, pusat `(0, +8.8, 0)`; rotasi layar 0°; scale `1.00`; muka/papan ke arena (ke utara) |
| **Studi Islam / timur** | utama `#1d4534`; hijau kubah `#2f9e6b`; hijau gelap `#217a52`; trim `#a8e6c1`; emas `#f2be5c`; bukaan `#0c1f18` | **4.2 x 3.4 x 3.60 u**; podium 5.0 x 4.0 x 0.22 u | Atap datar rendah dengan drum 1.62 x 1.62 u; kubah faceted radius 0.98 u, tinggi 0.72 u; dua kubah kecil sudut | Lima lengkung runcing di fasad depan; empat di sisi kanan; portal/iwan tengah menonjol 1.50 x 0.44 u; dua menara ramping portal | Bukaan lengkung runcing gelap: depan 5 x (0.34 x 1.00 u), kanan 4 x (0.32 x 0.96 u); bukan persegi | Dua menara kecil dengan finial emas, finial kubah tengah, tiga palem | **Kubah hijau tengah dengan lengkung portal dan dua menara** | Tengah sisi **timur**, pusat `(+8.9, 0, 0)`; rotasi layar 0°; scale `1.00`; muka/papan ke arena (ke barat) |
| **FISIP / barat** | bata `#7a3f31`; lis `#94513e`; sisi gelap `#5f2f24`; atap `#52281f`; kaca `#1b100d`; jendela nyala `#f2be5c` | **3.9 x 3.15 x 3.98 u**; podium 4.6 x 3.7 x 0.20 u | Atap datar/parapet 0.16 u, dengan ruang servis persegi dan tabung kecil | Blok empat lantai; lis horizontal 0.10 u di setiap garis lantai; tangga eksternal menempel di sisi kanan; kanopi masuk | Depan 5 kolom x 4 lantai, modul 0.52 x 0.40 u; sisi kanan 4 kolom x 4 lantai, modul 0.48 x 0.40 u; garis mullion vertikal di tengah tiap modul; nyalakan 3–4 jendela acak | Tangga servis 6 anak tangga, unit atap, satu pohon bundar | **Menara bata empat lantai penuh jendela dan tangga samping** | Tengah sisi **barat**, pusat `(-8.9, 0, 0)`; rotasi layar 0°; scale `1.00`; muka/papan ke arena (ke timur) |

## Langkah bentuk yang bisa langsung dipakai di `Control` 2D

1. Tentukan `unit_px = 38 * arena_scale`; gambar tiap footprint sebagai belah ketupat dari empat titik hasil proyeksi.
2. Untuk setiap balok, gambar top face, face depan-kiri (`y` minimum), lalu face kanan (`x` maksimum). Gunakan `z` tinggi dari tabel.
3. Tempel jendela sebagai poligon empat titik pada bidang yang sama dengan dinding: fasad depan memakai koordinat `(x, y_min, z)`; sisi kanan memakai `(x_max, y, z)`.
4. Buat teks nama setelah dinding dan sebelum dekorasi. Bila teks perspektif sulit, gunakan papan persegi panjang yang mengikuti bidang dinding lalu teks horizontal di tengah papan; kontras lebih penting daripada distorsi perspektif.
5. Bangun properti khas terakhir: lima pilar Hukum; strip cyan/antenna FTI; lengkung dan kubah Studi Islam; grid jendela/tangga FISIP. Jangan mengubah footprint atau scale untuk mengejar detail.
6. Untuk implementasi arena, gunakan posisi relatif pada tabel. Jika koordinat permainan memakai piksel langsung, kalikan koordinat posisi dengan `unit_px`; pertahankan gedung di luar footprint arena 14 x 14 unit.

## Batas keterbacaan

- Papan nama wajib: `HUKUM`, `FTI`, `STUDI ISLAM`, `FISIP`.
- Jangan gunakan jendela lebih kecil dari lebar 7 px pada tampilan 1280 x 720; gabungkan modul saat kamera mengecil.
- Antena FTI boleh dipangkas pada 5.4 u jika area arena sempit, tetapi panel cyan dan beacon merah harus tetap ada.
- Detail pohon/palem hanya aksen; jangan sampai melebihi tinggi atap utama atau menutupi papan nama.
