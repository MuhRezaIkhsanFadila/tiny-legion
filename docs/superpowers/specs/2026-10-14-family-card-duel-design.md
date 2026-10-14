# Tiny Legion: Family-Friendly Card Duel Design

Tanggal: 2026-10-14
Status: Disetujui untuk implementasi
Target utama: pemain usia 10-15 tahun
Durasi satu run: 15-20 menit

## 1. Ringkasan

Tiny Legion berubah dari tactical grid movement menjadi game duel kartu satu
lawan satu. Setiap ronde, kartu musuh dibuka terlebih dahulu. Pemain memilih satu
kartu counter dari deck lima kartu. Game menghitung seluruh stat, matchup type,
level, dan skill, lalu menampilkan alasan hasil duel secara transparan.

Perubahan ini menghapus kendala kontrol grid dan membuat game mudah dimainkan
dengan hover, klik kartu, dan satu tombol konfirmasi. Tema tetap family friendly:
duel adalah turnamen robot kampus; robot dinonaktifkan, bukan mati.

## 2. Pilar Desain

- Mudah dipahami dalam kurang dari dua menit.
- Setiap keputusan memiliki konsekuensi yang dapat dijelaskan.
- Kartu lawan terlihat agar pemain dapat memilih counter, bukan menebak.
- Tidak ada kekerasan realistis, gore, atau bahasa kasar.
- Kalah tidak menghapus koleksi atau upgrade.
- Sesi lengkap selesai dalam 15-20 menit.
- UI memakai satu palet selaras dan tidak bergantung pada warna saja.

## 3. Alur Permainan

```text
MENU
  -> TOKO / PILIH DECK 5 KARTU
  -> BRIEFING MISI
  -> KARTU MUSUH DIBUKA
  -> PILIH KARTU COUNTER
  -> MULAI DUEL
  -> PERBANDINGAN STAT + SKILL
  -> HASIL RONDE
  -> PERTAMA MENANG 3 RONDE
  -> REWARD ATAU RETRY
  -> MISI BERIKUTNYA
  -> CHAMPION SETELAH MISI 5
```

## 4. Format Misi

Setiap misi menggunakan format best-of-five. Pemain atau musuh pertama yang
mencapai tiga kemenangan menyelesaikan misi. Deck pemain dan musuh masing-masing
berisi tepat lima kartu. Satu instance kartu hanya dapat digunakan satu kali
dalam satu misi.

Urutan ronde:

1. Kartu musuh berikutnya dibuka.
2. Pemain melihat stat, type, level, dan skill musuh.
3. UI menandai setiap kartu pemain sebagai `UNGGUL`, `SEIMBANG`, atau `BERISIKO`.
4. Pemain memilih satu kartu yang belum digunakan.
5. Pemain menekan `MULAI DUEL`.
6. Kedua kartu masuk ke arena duel.
7. Base power, modifier type, skill, dan variasi ditampilkan bertahap.
8. Pemenang mendapat satu poin.
9. Kedua kartu ditandai `USED`.
10. Jika skor sama, kedua kartu tetap used dan tidak ada poin.

## 5. Rumus Duel

```text
base_power =
    HP × 0.35
  + ATK × 2.0
  + Initiative × 1.25
  + Range × 1.5
```

Modifier level:

- Level 1: `×1.0`.
- Level 2: `×1.5`.
- Level 3: `×2.0`.

Matchup type:

```text
Power > Speed
Speed > Technique
Technique > Power
```

- Advantage: `+25%`.
- Disadvantage: `-15%`.
- Neutral: tidak ada modifier.
- Variasi akhir: `-5%` sampai `+5%` memakai RNG run yang dapat direproduksi.

Urutan kalkulasi:

1. Base power.
2. Multiplier level.
3. Modifier type.
4. Modifier skill.
5. Variasi RNG.
6. Final power dibulatkan satu desimal.

## 6. Skill Kartu

| Hero | Skill | Efek duel |
|---|---|---|
| Drone | Overclock | Nilai initiative dihitung dua kali |
| Bot | Bulwark | Kontribusi HP bertambah 30% |
| Sniper | Marksman | Kontribusi ATK +35% saat melawan Power |
| Blade | Cleave | Final power +20% |
| Guard | Fortress | Bonus type lawan dibatasi menjadi 10% |
| Artillery | Barrage | Tambah `Range × 3` ke power |
| Titan | Unbreakable | Mengabaikan modifier disadvantage |
| Bomber | Demolition | Final power +30%, kontribusi HP -10% |

Setiap hasil duel menampilkan breakdown kedua kartu sehingga pemain memahami
alasan menang atau kalah.

## 7. Lima Misi Kampus

| Misi | Lokasi | Karakter deck musuh | Level |
|---|---|---|---|
| 1 | Hukum | Tier 1, tutorial dan counter dasar | 1 |
| 2 | FISIP | Speed dan kombo initiative | 1 |
| 3 | Studi Islam | HP tinggi dan defense | 1-2 |
| 4 | FTI | Technique dan skill kuat | 2 |
| 5 | Lapangan Utama | Deck boss seimbang | 2-3 |

Misi pertama memberi rekomendasi counter. Setelah dua kekalahan misi
berturut-turut, pemain mendapat satu buff bantuan untuk percobaan berikutnya.

## 8. Ekonomi dan Progres

Awal run:

- HP markas 100.
- Koin 8.
- Tiga kartu tier 1 acak.
- Dua slot deck kosong.

Menang misi:

- Mendapat 6 koin.
- Pilih satu reward: upgrade satu kartu, tambah 4 koin, atau pulihkan 15 HP.
- Misi bertambah satu.

Kalah misi:

- HP markas berkurang 15.
- Mendapat 3 koin bantuan.
- Misi tidak bertambah.
- Kembali ke toko dan mengulang misi yang sama.
- Koleksi dan upgrade tidak hilang.

HP mencapai 0 menghasilkan Game Over. Menang misi kelima menghasilkan
Tournament Champion.

## 9. Layar dan Kontrol

### Menu

- Main Baru.
- Lanjutkan.
- Cara Main.
- Bahasa.
- Keluar.
- Hero showcase dengan animasi idle ringan.

### Toko dan Deck

- Lima offer kartu.
- Detail stat, type, level, dan skill.
- Deck tray dengan counter `x/5`.
- Beli, reroll, tambah/hapus kartu dari deck.
- Mulai misi hanya aktif jika deck tepat lima kartu.

### Briefing

- Lokasi dan nomor misi.
- Karakter deck lawan.
- Reward.
- Deck pemain lima kartu.
- Tombol Siap Bertanding.

### Duel

- Scoreboard pemain dan musuh.
- Kartu musuh terlihat di tengah kanan.
- Lima kartu pemain di tray bawah.
- Hover kartu menampilkan prediksi `UNGGUL`, `SEIMBANG`, atau `BERISIKO`.
- Klik kartu memilih counter.
- Tombol Mulai Duel mengunci pilihan.
- Animasi perhitungan dapat dilewati dengan klik.
- Kartu used menjadi grayscale dengan label `USED`.

### Reward dan End

- Ringkasan skor misi.
- Reward choice setelah menang.
- Retry setelah kalah.
- Champion atau Game Over dengan statistik run.

## 10. Sistem Warna Final

| Peran | Nama | Hex |
|---|---|---|
| Background | Midnight Navy | `#090E14` |
| Arena | Deep Slate | `#111C24` |
| Panel | Steel Blue | `#182832` |
| Border | Mist Blue | `#36505B` |
| Teks utama | Soft White | `#EDF4F5` |
| Teks sekunder | Cool Gray | `#93A5AA` |
| Aksen utama | Aqua Cyan | `#4FD1C5` |
| Reward/level | Warm Amber | `#F2BE5C` |
| Player | Sky Blue | `#67B7E8` |
| Enemy | Soft Coral | `#E77C78` |
| HP/sukses | Mint Green | `#70D69B` |
| Bahaya | Muted Red | `#D95C65` |

Aturan penggunaan:

- 80% background dan panel netral.
- 15% teks utama/sekunder.
- 5% aksen status.
- Cyan hanya untuk selection, tombol utama, dan advantage.
- Amber hanya untuk reward, level, dan final score.
- Coral hanya untuk kartu musuh atau risiko.
- Green hanya untuk HP, heal, dan keberhasilan.
- Tidak ada ungu neon.
- Glow tipis hanya pada kartu terpilih.

Prediksi memakai ikon dan teks selain warna:

- `↑ UNGGUL` dengan Mint Green.
- `— SEIMBANG` dengan Warm Amber.
- `! BERISIKO` dengan Soft Coral.

## 11. Arsitektur

- `RunState`: HP, koin, misi, koleksi, deck aktif, streak kalah, RNG seed.
- `CardDuelEngine`: rumus base power, matchup, skill, variasi, dan hasil ronde.
- `MissionManager`: lima deck lawan, ronde, skor, reward, dan progres.
- `ShopManager`: offer, pembelian, upgrade, koleksi, dan validasi deck.
- `SaveManager`: checkpoint toko, sebelum misi, dan setelah reward.
- `main.gd`: perpindahan layar dan input; tidak menghitung duel.
- `HeroArt`: presentasi hero prosedural tanpa mengubah state.

Gameplay grid lama, movement, pathfinding, dan battle activation dihapus dari
alur utama setelah duel kartu aktif dan tervalidasi.

## 12. Error Handling

- Misi ditolak jika deck bukan tepat lima kartu.
- Kartu used tidak dapat dipilih lagi.
- Klik ganda tidak dapat menjalankan satu duel dua kali.
- Save rusak dicadangkan; Main Baru tetap tersedia.
- Data kartu/misi invalid menghasilkan pesan file dan field.
- Animasi gagal tidak membatalkan hasil duel.
- Pembelian gagal memberi alasan koin kurang atau koleksi penuh.
- Misi tidak dapat melebihi lima.

## 13. Pengujian

- Base power dan modifier level.
- Ketiga matchup type.
- Delapan skill.
- Variasi berada di rentang ±5% dan deterministik untuk seed sama.
- Satu kartu hanya dipakai sekali per misi.
- Tiga kemenangan menyelesaikan misi.
- Kalah mengurangi 15 HP, memberi 3 koin, dan tidak menaikkan misi.
- Menang misi kelima menghasilkan Champion.
- Deck harus tepat lima kartu.
- Save/load mempertahankan semua state run.
- Setiap layar dapat dirender pada 960x540, 1280x720, 1366x768, dan 1920x1080.
- Bahasa Indonesia dan Inggris tidak mematahkan layout.

## 14. Kriteria Selesai

- Run lima misi selesai dalam 15-20 menit.
- Kontrol hanya membutuhkan hover, klik kartu, dan konfirmasi.
- Pemain selalu memahami alasan hasil duel.
- Semua layar memakai palet final secara konsisten.
- Tidak ada grid movement dalam alur aktif.
- Menu, Continue, Shop, Briefing, Duel, Reward, Champion, dan Game Over bekerja.
- Auto-save dan dua bahasa bekerja.
- Seluruh test lulus dan build Windows dapat dibuka di komputer lain.
