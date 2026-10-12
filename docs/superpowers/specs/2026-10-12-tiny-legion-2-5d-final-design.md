# Tiny Legion 2.5D Tactical: Final Design

Tanggal: 2026-10-12
Status: Disetujui untuk perencanaan implementasi
Target: Windows desktop, Godot 4.7.2

## 1. Ringkasan

Tiny Legion adalah game tactical turn-based untuk Windows. Pemain membeli kartu
unit, menyusun maksimal empat robot pada grid 8x4, lalu mengendalikan setiap unit
berdasarkan urutan initiative. Satu run terdiri dari sepuluh wave.

Presentasi game memakai pendekatan 2.5D: arena dan robot dirender sebagai dunia
3D dengan kamera tetap, sedangkan aturan tetap menggunakan grid 2D dan seluruh
HUD memakai `Control` Godot. Arah visualnya Pixel Arcade dengan warna tegas,
panel berbingkai, bayangan keras, dan efek yang dipakai secara selektif.

Game mendukung Bahasa Indonesia dan Inggris, auto-save pada checkpoint fase,
serta ekspor executable Windows. Pemain utama mengerjakan sekitar 70% bagian
inti dan integrasi. Lima anggota lain mengerjakan tugas terisolasi sekitar 6%
per orang.

Dokumen ini menjadi sumber kebenaran untuk implementasi. Ia menggantikan arah
auto-battler di `README.md` dan `kontrak.md`, serta memperjelas draft tactical
sebelumnya.

## 2. Tujuan dan Batas

### 2.1 Tujuan

- Menyediakan run lengkap dari menu hingga menang atau game over.
- Memberikan kontrol taktis per unit dengan aturan yang mudah dipahami.
- Menghadirkan robot low-poly yang terasa hidup di atas arena berbasis grid.
- Menonjolkan identitas kampus melalui empat gedung di sekeliling lapangan.
- Menjaga state gameplay terpisah dari rendering agar dapat diuji headless.
- Menghasilkan build Windows yang dapat dipasang dan dimainkan di komputer lain.

### 2.2 Ruang lingkup versi pertama

- Menu utama, pengaturan, kredit, dan keluar.
- Draft, placement, battle, reward, win, dan game over.
- Delapan tipe hero robot dan sepuluh wave.
- Shop lima kartu, reroll, bench, dan penggabungan tiga unit sama.
- Battle turn-based pada grid 8x4 dengan maksimal empat unit pemain.
- Hero low-poly modular dengan animasi dasar.
- UI Bahasa Indonesia dan Inggris.
- Auto-save dan lanjutkan run.
- Audio, balancing, QA, dan ekspor Windows.

### 2.3 Di luar ruang lingkup

- Multiplayer atau ghost deck.
- Android, web, dan kontrol sentuh.
- Kamera bebas atau eksplorasi gedung.
- Save slot manual.
- Pertarungan yang dapat dilanjutkan dari tengah giliran.
- Model karakter eksternal yang membutuhkan pipeline rig terpisah.

## 3. Alur Permainan

```text
MENU -> DRAFT -> PLACEMENT -> BATTLE -> REWARD
          ^                              |
          |------ wave berikutnya -------|

REWARD wave 10 menang -> WIN
REWARD dengan HP 0    -> GAME OVER
```

### 3.1 Menu

Menu menyediakan:

- `Main Baru`, yang menghapus run lama setelah konfirmasi.
- `Lanjutkan`, hanya aktif jika save run valid tersedia.
- `Pengaturan`, untuk bahasa dan volume.
- `Kredit`.
- `Keluar`.

Pilihan bahasa dan audio disimpan terpisah dari run sehingga tidak hilang saat
pemain memulai permainan baru.

### 3.2 Draft

- Shop menampilkan lima kartu.
- Pembelian mengurangi koin sesuai harga kartu dan memindahkan unit ke bench.
- Reroll berharga satu koin dan mengganti semua offer yang belum dibeli.
- Pembelian ditolak jika koin tidak cukup atau kapasitas roster penuh.
- Pemain dapat selesai belanja dan masuk ke placement kapan saja.

### 3.3 Placement

- Papan logis berukuran 8x4.
- Area placement pemain adalah empat kolom sebelah kiri.
- Maksimal empat unit pemain dapat diturunkan ke battle.
- Unit lain tetap di bench.
- Pemain dapat menempatkan, memindahkan, menarik kembali, atau menyusun unit
  secara otomatis.
- `Mulai Battle` hanya aktif jika setidaknya satu unit telah ditempatkan.

### 3.4 Battle

- Semua unit hidup diurutkan dari initiative tertinggi ke terendah pada awal
  ronde.
- Unit pemain menunggu input. Unit musuh dikendalikan AI.
- Dalam satu aktivasi, unit dapat melakukan satu gerakan opsional, lalu satu
  serangan opsional.
- Pemain boleh melewati salah satu atau kedua aksi dengan `Akhiri Giliran`.
- Satu langkah gerak adalah satu sel ortogonal. Unit tidak dapat menembus sel
  terisi atau keluar arena.
- Jangkauan gerak berdasarkan tipe: `speed=3`, `technique=2`, `power=1`.
- Serangan legal jika target hidup, merupakan lawan, berada dalam Manhattan
  range, dan memenuhi aturan taunt.
- Matchup tipe adalah `power > speed > technique > power` dengan bonus 1,5x.
- Ability versi pertama: `taunt`, `splash`, `freeze`, dan `poison`.
- Pertarungan selesai jika salah satu kubu habis atau batas 50 ronde tercapai.
- Hasil draw diperlakukan seperti kalah untuk reward, tetapi ditampilkan sebagai
  hasil seri kepada pemain.

### 3.5 Reward dan progres run

- Menang memberi delapan koin.
- Kalah atau seri mengurangi sepuluh HP dan memberi empat koin.
- Koin dibatasi maksimal 20.
- Tidak ada upgrade gratis setelah menang.
- Jika wave 10 dimenangkan, run berakhir di layar Win.
- Jika HP mencapai nol, run berakhir di layar Game Over.
- Jika run belum berakhir, wave bertambah dan pemain kembali ke Draft.

### 3.6 Upgrade

- Tiga unit dengan card ID dan level sama otomatis menjadi satu unit level
  berikutnya.
- Tiga unit level 1 menjadi satu unit level 2 dengan stat 1,5x.
- Tiga unit level 2 menjadi satu unit level 3 dengan stat 2x dari stat dasar.
- Level 3 adalah level maksimum.
- Penggabungan mempertahankan satu unit dan menghapus dua salinan lain secara
  deterministik.

## 4. Arena 2.5D

### 4.1 Tata letak

Arena berupa lapangan di tengah empat gedung kampus:

| Arah | Gedung |
|---|---|
| Utara | Hukum |
| Selatan | FTI |
| Timur | Studi Islam |
| Barat | FISIP |

Grid 8x4 adalah satu-satunya area yang dapat dimasuki unit. Gedung merupakan
batas dan bingkai visual. Setiap gedung memakai siluet low-poly yang berbeda dan
papan nama besar. Dekorasi tidak boleh menutupi sel, unit, highlight, atau
proyektil.

### 4.2 Kamera dan grid

- Kamera 3D tetap menggunakan sudut isometrik ringan.
- Grid gameplay menggunakan `Vector2i`; tampilan memetakan setiap koordinat ke
  posisi dunia yang deterministik.
- Kamera tidak dapat diputar oleh pemain.
- Arena tetap terbaca pada viewport dasar 1280x720 dan ketika jendela diubah.
- Sel legal, target, unit aktif, dan status menggunakan kombinasi warna, outline,
  ikon, atau pola. Informasi penting tidak boleh bergantung pada warna saja.

### 4.3 Hero low-poly modular

Delapan hero dibangun dari primitive Godot melalui satu scene dasar modular.
Konfigurasi hero menentukan bentuk kepala dan badan, warna, senjata, ukuran,
serta efek ability. Setiap hero harus memiliki siluet yang dapat dibedakan.

Animasi minimum:

- Idle ringan.
- Berjalan dari sel ke sel.
- Serangan melee atau ranged.
- Terkena hit.
- Mati.
- Freeze dan poison sebagai efek status.

Jika model atau konfigurasi hero gagal dimuat, `BattleView` menampilkan token
robot fallback. Kegagalan kosmetik tidak boleh membuat battle tidak dapat
dimainkan.

## 5. UI dan Interaksi

### 5.1 Arah visual

Gaya Pixel Arcade memakai dasar ungu gelap, cyan untuk movement, pink untuk
target atau bahaya, kuning untuk fokus dan reward, serta hijau untuk HP. Panel
memakai border tebal dan hard shadow. Glow hanya dipakai untuk unit aktif, sel
legal, target legal, dan feedback reward agar hierarchy tetap jelas.

### 5.2 Shell UI

Semua fase memakai shell konsisten:

- Header berisi HP, koin, wave, bahasa aktif, dan pengaturan.
- Area utama berisi konten fase.
- Footer berisi petunjuk kontekstual dan aksi utama.
- Semua teks menggunakan localization key.
- Fokus keyboard dan state disabled harus terlihat.

### 5.3 Layar

| Layar | Konten utama |
|---|---|
| Menu | Logo, Main Baru, Lanjutkan, Pengaturan, Kredit, Keluar |
| Draft | Lima kartu, detail stat/ability, Beli, reroll, bench, progres merge |
| Placement | Arena, bench, penghitung 0/4, pindah/hapus, auto-place, Mulai Battle |
| Battle | Arena dominan, unit aktif, initiative timeline, action log, tombol aksi |
| Reward | Hasil, perubahan HP/koin, ringkasan pasukan, Lanjut |
| Win/Game Over | Statistik run, Main Lagi, Menu |

### 5.4 Input battle

1. Unit aktif ditentukan engine dan disorot otomatis.
2. `Gerak`/`Move` masuk ke mode movement dan menampilkan sel legal berwarna cyan
   dengan pola langkah.
3. Klik sel legal menjalankan perpindahan dan menonaktifkan aksi gerak.
4. `Serang`/`Attack` masuk ke mode target dan menampilkan target legal dengan
   outline pink.
5. Klik target legal menjalankan serangan dan menonaktifkan aksi serang.
6. `Batal`/`Cancel` keluar dari mode pemilihan jika aksi belum dilakukan.
7. `Akhiri Giliran`/`End Turn` selalu tersedia selama engine menunggu pemain.
8. Saat animasi berjalan, input gameplay dikunci sampai `BattleView` memberi
   tanda selesai.

## 6. Arsitektur

### 6.1 Modul inti

| Modul | Tanggung jawab |
|---|---|
| `GameState` | Fase, HP, koin, wave, roster, bench, pengaturan, transisi run |
| `BattleEngine` | Initiative, movement, attack, ability, kematian, hasil battle |
| `BoardManager` | Placement maksimal empat unit dan snapshot pasukan |
| `ShopManager` | Offer, pembelian, reroll, roster, dan merge tiga unit |
| `SaveManager` | Checkpoint, serialisasi, validasi, migrasi, load, backup |
| `LocalizationManager` | Locale `id`/`en` dan lookup key teks |
| `BattleView` | Model, posisi dunia, animasi, proyektil, highlight, kamera |
| UI fase | Input pengguna dan rendering state melalui interface/signal |

`BattleEngine` tidak boleh bergantung pada Node 3D, animasi, atau scene UI.
Perubahan state lintas sistem menggunakan method publik dan signal. Data kartu,
wave, localization, audio, dan konfigurasi hero dipisahkan dari kode engine.

### 6.2 Alur battle

```text
UI action
  -> BattleEngine validation and state update
  -> structured signal/event
  -> BattleView animation
  -> animation completed
  -> UI unlock or next activation
```

Engine adalah sumber kebenaran. Tampilan tidak mengubah HP, posisi logis, status,
atau urutan aktivasi secara langsung.

### 6.3 Data unit

Setiap instance unit minimal menyimpan:

- ID instance unik.
- Card ID.
- Owner.
- Level.
- HP saat ini dan HP maksimum.
- Attack, initiative, range, type, dan ability.
- Posisi grid.
- Status hidup, stunned, poison, sudah bergerak, dan sudah menyerang.

## 7. Save dan Localization

### 7.1 Auto-save

Checkpoint dibuat:

- Saat masuk Draft.
- Setelah transaksi pembelian atau reroll berhasil.
- Saat Placement dikonfirmasi.
- Setelah Reward selesai diterapkan.

Jika aplikasi ditutup saat battle, `Lanjutkan` memulai ulang battle dari snapshot
placement sebelum battle. Save tidak menyimpan kondisi tengah giliran atau
animasi.

Save JSON menyimpan:

- Versi skema.
- Seed RNG run.
- Fase checkpoint.
- Wave, HP, dan koin.
- Roster, bench, level, dan placement.
- Offer shop yang masih aktif.

Penulisan dilakukan ke file sementara, divalidasi, lalu menggantikan save utama.
Save rusak dipindahkan ke backup dan tidak ditimpa. Game menampilkan pesan serta
tetap menyediakan Main Baru.

### 7.2 Localization

- Locale yang didukung hanya `id` dan `en`.
- Bahasa dapat diganti dari menu atau pengaturan dalam game.
- Seluruh label, petunjuk, error, ability, dan hasil memakai key terpusat.
- Test memastikan kedua locale memiliki key yang sama.
- Nama gedung tetap memakai nama resmi pada kedua bahasa.

## 8. Penanganan Error

- Pembelian gagal memberi alasan spesifik: koin kurang, offer kosong, atau
  roster penuh.
- Placement ilegal tidak mengubah state dan memberi feedback pada zona legal.
- Aksi battle ilegal ditolak engine tanpa memulai animasi.
- Input dikunci selama animasi dan dibuka kembali walau animasi fallback dipakai.
- Model hero yang gagal dimuat diganti token fallback.
- Data kartu, wave, atau localization yang invalid dilaporkan saat startup dengan
  nama file dan field bermasalah.
- Save invalid dicadangkan; game tidak crash dan tidak menimpa data asal.
- Event battle tidak boleh diproses dua kali akibat klik cepat.

## 9. Pengujian dan Acceptance Criteria

### 9.1 Test otomatis headless

- Default state, ekonomi, reward, dan transisi fase.
- Shop, reroll, batas roster, serta merge level 1 dan level 2.
- Placement legal, pindah/hapus, auto-place, dan batas empat unit.
- Initiative, ronde, movement, collision, range, matchup, dan end turn.
- Taunt, splash, freeze, poison, kematian, menang, kalah, dan draw.
- Wave 10, Win, HP nol, dan Game Over.
- Serialize/deserialize, save atomik, data rusak, dan migrasi versi.
- Kesetaraan key localization Indonesia dan Inggris.
- Satu integrasi run deterministik dari menu sampai reward battle.

### 9.2 QA manual

- Semua layar pada 1280x720 dan beberapa ukuran jendela.
- Flow sepuluh wave tanpa dead-end.
- Mouse dan keyboard pada semua tombol serta mode battle.
- Animasi hero, projectile, hit, death, freeze, dan poison.
- Semua teks dalam dua bahasa tanpa terpotong.
- Resume dari setiap checkpoint, termasuk keluar saat battle.
- Audio mixer dan pengaturan volume.
- Build Windows pada komputer selain mesin pengembang.

### 9.3 Kriteria selesai

- Run lengkap dapat dimainkan dari menu sampai Win atau Game Over.
- Maksimal empat unit dapat ditempatkan dan dikendalikan secara taktis.
- Semua aturan combat dan ability tervalidasi oleh test.
- Shop, reroll, ekonomi, dan merge tiga unit bekerja konsisten.
- Auto-save dapat dilanjutkan dan save rusak tidak menyebabkan crash.
- Bahasa Indonesia dan Inggris lengkap.
- Arena menampilkan empat gedung pada posisi yang disetujui.
- Delapan hero mempunyai identitas visual dan animasi minimum.
- Tidak ada parser error atau runtime error pada happy path.
- Seluruh test otomatis lulus.
- Executable Windows dapat dijalankan di komputer lain.

## 10. Pembagian Tim

### 10.1 Pemilik utama: sekitar 70%

Pemilik utama mengerjakan:

- Arsitektur dan integrasi semua scene.
- Seluruh manager dan engine inti.
- UI utama semua fase.
- Arena 2.5D, kamera, grid, hero modular, dan animasi.
- Test otomatis, integrasi hasil tim, dan ekspor Windows.

### 10.2 Lima tugas terisolasi: sekitar 6% per anggota

| Anggota | Tugas | Hasil penyerahan |
|---|---|---|
| 1 | Dekorasi kampus | Empat aset/scene Hukum, FTI, Studi Islam, FISIP; satu referensi layout |
| 2 | Localization | Tabel seluruh key UI dalam Bahasa Indonesia dan Inggris |
| 3 | Audio | File musik/SFX, tabel penggunaan, volume, sumber, dan lisensi |
| 4 | Balance | Tabel stat delapan hero, konfigurasi sepuluh wave, catatan playtest |
| 5 | QA | Checklist, laporan bug dengan reproduksi, bukti visual, hasil uji build |

### 10.3 Aturan integrasi manual

- Setiap anggota hanya mengubah folder atau template tugasnya.
- Anggota tidak mengedit scene utama, manager, atau engine.
- Nama file dan format data mengikuti template yang diberikan pemilik utama.
- Semua hasil diperiksa sebelum dimasukkan ke proyek.
- Hasil yang tidak lolos checklist dikembalikan untuk diperbaiki tanpa mengubah
  sistem inti.

## 11. Urutan Implementasi Tingkat Tinggi

1. Test harness dan model data.
2. GameState, localization, dan save checkpoint.
3. BattleEngine taktis lengkap melalui test headless.
4. Shop, roster merge, dan placement.
5. Vertical slice battle 2.5D dengan satu hero modular.
6. Shell UI serta flow Menu sampai Reward.
7. Delapan konfigurasi hero, ability visual, dan sepuluh wave.
8. Integrasi aset kampus, localization, audio, serta balance dari tim.
9. QA, perbaikan, dan build Windows.

## 12. Risiko dan Mitigasi

- **Scope 3D terlalu besar:** gunakan satu rig/scene modular berbasis primitive,
  bukan delapan model dan controller terpisah.
- **UI arcade mengganggu keterbacaan:** batasi glow dan gunakan indikator bentuk
  selain warna.
- **Animasi menahan game:** engine tetap sinkron; BattleView memiliki timeout dan
  fallback completion.
- **Save berubah selama pengembangan:** sertakan versi skema dan migrasi eksplisit.
- **Hasil anggota tidak kompatibel:** gunakan template dan folder terisolasi,
  kemudian integrasikan hanya setelah review.
- **Battle terlalu panjang:** batasi empat unit pemain dan 50 ronde.
