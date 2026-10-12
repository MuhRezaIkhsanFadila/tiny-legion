# Tiny Legion: Arcade Command Center UI Design

Tanggal: 2026-10-13
Status: Disetujui untuk implementasi

## Tujuan

Merombak seluruh tampilan vertical slice Tiny Legion agar layak dipresentasikan
pada resolusi dasar 1280x720 tanpa mengubah aturan gameplay. UI harus terasa
seperti game arcade tactical premium, bukan debug prototype.

## Arah Visual

Nama arah: **Arcade Command Center**.

- Background: navy-ungu gelap dengan vignette dan grid teknis halus.
- Surface: panel ungu berlapis dengan border tajam dan hard shadow.
- Movement: cyan.
- Enemy/target: pink.
- Active/reward: gold.
- HP/success: green.
- Glow hanya untuk fokus, target, dan feedback penting.
- Informasi penting tetap memakai teks, ikon, atau bentuk selain warna.

## Sistem Layout

- Resolusi dasar 1280x720 dengan container responsif.
- Safe margin konsisten 20-24 px.
- Header ringkas agar arena mendapat ruang terbesar.
- Spacing mengikuti kelipatan 4 atau 8 px.
- Tombol minimum 44 px dan memiliki state normal, hover, pressed, focus,
  disabled.
- Tipografi memiliki tiga peran: display untuk judul, sans tegas untuk kontrol,
  monospace untuk angka dan data.
- Jika font eksternal belum tersedia, gunakan font bawaan dengan hierarchy,
  weight, outline, dan spacing yang konsisten tanpa menunda implementasi.

## Layar

### Menu

- Logo besar dengan subtitle Campus Tactical Command.
- Siluet arena kampus abstrak menjadi latar, bukan area kosong.
- Tombol Main Baru, Lanjutkan, Bahasa, dan Keluar memiliki lebar sama.
- Informasi fitur ringkas berada dalam status strip, bukan teks lepas.

### Shop

- Lima kartu memiliki tinggi dan struktur seragam.
- Setiap kartu menampilkan portrait robot, nama, level/tier, ability badge,
  stat grid, harga, dan tombol beli.
- Roster ditampilkan sebagai tray yang mudah dipindai.
- Reroll dan Lanjut Penempatan berada pada action bar bawah.

### Placement

- Arena menjadi elemen terbesar.
- Gedung kampus menjadi bingkai arena; label arah ringkas dan tidak memakan
  lebar grid.
- Robot tidak menutupi level atau HP.
- Roster di sisi kanan menampilkan selection state yang jelas.
- Counter maksimal empat unit dan tombol Mulai Battle selalu terlihat.

### Battle

- Tiga kolom: unit aktif, arena, dan command deck.
- Initiative timeline ringkas berada pada panel unit aktif.
- Grid memperlihatkan kedalaman melalui warna sel, inset, dan border.
- Robot pseudo-3D memiliki shadow, HP bar, team marker, dan active chevron.
- Movement cell memakai cyan plus footprint; target memakai pink plus
  crosshair.
- Tombol Gerak, Serang, Batal, Akhiri Giliran memiliki hierarchy berbeda.
- Log aksi hanya menampilkan kejadian terbaru agar tidak memenuhi layar.

### Reward dan End Screen

- Result card menampilkan hasil, perubahan HP/koin, wave, dan pasukan.
- Win dan Game Over memakai composition yang sama dengan warna status berbeda.
- Tombol lanjutan tetap berada pada posisi konsisten.

## Motion

- Transisi fase menggunakan fade singkat.
- Robot menggunakan idle bob yang halus.
- Unit aktif menggunakan pulse lambat.
- Damage memakai flash dan floating number singkat.
- Hover tombol menggunakan perpindahan 1-2 px, bukan animasi berlebihan.
- Reduced-motion menghentikan bob/pulse tanpa mengubah alur permainan.

## Arsitektur Implementasi

- Gameplay state dan aturan di `main.gd` tetap menjadi sumber kebenaran vertical
  slice.
- Tambahkan helper theme/layout dan komponen presentasi tanpa menduplikasi aturan
  battle.
- `RobotToken` hanya menggambar visual dan tidak mengubah state unit.
- Setiap render fase membangun hierarchy container yang responsif.
- Data localization yang sudah ada tetap dipakai.

## Error dan Fallback

- Jika font atau aset dekorasi gagal dimuat, UI memakai font/shape bawaan dan
  tetap dapat dimainkan.
- Teks panjang dibungkus atau dipotong secara sadar; tidak boleh menutupi tombol.
- Pada viewport kecil, panel samping boleh menyempit tetapi action utama dan grid
  tidak boleh keluar layar.

## Verifikasi

- Main scene boot tanpa parser/runtime error.
- Smoke test yang ada tetap lulus.
- Semua layar dapat dirender pada 1280x720.
- Uji manual juga dilakukan pada 1366x768 dan 1920x1080.
- Menu, shop, placement, battle, reward, Win, dan Game Over memiliki theme yang
  konsisten.
- Tidak ada robot, teks, atau panel yang bertumpuk pada happy path.
- Mouse tetap dapat mengklik sel walau RobotToken berada di atasnya.
- Bahasa Indonesia dan Inggris tidak mematahkan layout utama.

## Di Luar Scope

- Model 3D eksternal dan Blender.
- Shader kompleks atau post-processing mahal.
- Redesign aturan battle, ekonomi, wave, atau save.
- Mobile dan touch layout.
