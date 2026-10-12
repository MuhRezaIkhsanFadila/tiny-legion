# Panduan Anggota 4: Balance Hero dan Wave

## Tujuan

Tugas kamu adalah menilai dan menyesuaikan statistik delapan hero serta susunan
musuh pada sepuluh wave. Kamu tidak perlu coding. Semua usulan dilakukan melalui
CSV dan dibuktikan dengan playtest.

## Aplikasi yang Digunakan

- Microsoft Excel, Google Sheets, atau LibreOffice Calc.
- Build Tiny Legion yang diberikan ketua tim.
- Stopwatch atau timer untuk mencatat durasi run.

## File yang Boleh Diubah

```text
team_handoffs/04-balance/cards.csv
team_handoffs/04-balance/waves.csv
team_handoffs/04-balance/playtest-sessions.csv
team_handoffs/04-balance/balance-notes.md
```

Jangan mengubah script, scene, atau aturan engine.

## Aturan yang Tidak Boleh Diubah

| Aturan | Nilai tetap |
|---|---:|
| HP awal pemain | 100 |
| Koin awal | 5 |
| Koin maksimum | 20 |
| Reward menang | +8 koin |
| Kalah atau seri | -10 HP dan +4 koin |
| Harga reroll | 1 koin |
| Maksimal unit pemain | 4 |
| Total wave | 10 |
| Batas ronde | 50 |

Movement berdasarkan type juga tetap:

- `speed`: 3 kotak.
- `technique`: 2 kotak.
- `power`: 1 kotak.

Matchup tetap:

`power > speed > technique > power`

Bonus matchup adalah 1,5 kali damage.

## Memahami `cards.csv`

Contoh:

```csv
card_id,tier,cost,hp,attack,initiative,range,type,ability,notes
drone,1,1,3,1,7,1,speed,freeze,Robot murah dan cepat
```

Arti kolom:

- `card_id`: ID hero. Jangan diubah.
- `tier`: tingkat kelangkaan 1-3.
- `cost`: harga di shop.
- `hp`: HP dasar level 1.
- `attack`: damage dasar level 1.
- `initiative`: angka lebih besar bergerak lebih dahulu.
- `range`: jarak serang Manhattan.
- `type`: `power`, `speed`, atau `technique`.
- `ability`: `none`, `taunt`, `splash`, `freeze`, atau `poison`.
- `notes`: alasan atau fungsi hero.

Jangan menambah atau menghapus hero. IDs yang harus tetap ada:

```text
drone
bot
sniper
blade
guard
artillery
titan
bomber
```

## Memahami `waves.csv`

Satu baris mewakili satu musuh.

```csv
wave,slot,card_id,level,x,y,hp_multiplier,is_boss,notes
1,1,drone,1,4,0,1.0,false,Musuh pertama
```

Arti kolom:

- `wave`: nomor 1-10.
- `slot`: nomor musuh dalam wave; tidak boleh duplikat.
- `card_id`: hero yang dipakai musuh.
- `level`: level 1-3.
- `x`: kolom arena 4-7 untuk musuh.
- `y`: baris arena 0-3.
- `hp_multiplier`: tambahan multiplier HP untuk boss.
- `is_boss`: hanya `true` pada wave 10.
- `notes`: alasan komposisi.

Dua musuh dalam satu wave tidak boleh memiliki koordinat `(x,y)` yang sama.

## Langkah Pengerjaan

### 1. Pelajari baseline

Sebelum mengubah angka:

1. Baca seluruh `cards.csv`.
2. Baca seluruh `waves.csv`.
3. Catat fungsi setiap hero.
4. Jangan langsung mengubah banyak angka sekaligus.

### 2. Jalankan playtest baseline

Setelah menerima build dari ketua:

1. Catat `build_id`.
2. Catat seed jika game menampilkannya.
3. Pilih locale `id` atau `en`.
4. Mainkan sampai Win atau Game Over.
5. Catat wave terakhir, durasi, HP akhir, koin akhir, dan masalah.
6. Masukkan hasil ke `playtest-sessions.csv`.

Contoh:

```csv
PT-001,2026-10-15,Budi,RC1,12345,id,win,10,35,40,12,Boss terlalu mudah
```

### 3. Identifikasi masalah spesifik

Contoh masalah yang valid:

- Drone selalu mati sebelum sempat bertindak.
- Guard terlalu murah untuk HP yang dimiliki.
- Wave 5 jauh lebih sulit dibanding wave 4.
- Boss terlalu mudah dikalahkan dengan Sniper.

Masalah yang terlalu umum:

- Game kurang bagus.
- Hero tidak seimbang.
- Wave susah.

### 4. Ubah satu kelompok angka

Contoh:

1. Ubah HP Titan dari 25 menjadi 22.
2. Jangan sekaligus mengubah cost, attack, initiative, dan range Titan.
3. Jalankan playtest ulang.
4. Bandingkan hasil sebelum dan sesudah.

### 5. Catat alasan perubahan

Isi `balance-notes.md`:

```markdown
| Data | Nilai Lama | Nilai Usulan | Alasan/Playtest |
|---|---:|---:|---|
| Titan HP | 25 | 22 | Terlalu kuat pada PT-002 dan PT-004 |
```

### 6. Lengkapi minimum lima playtest

Minimum hasil yang dibutuhkan:

- Lima sesi playtest.
- Minimal satu run Indonesia.
- Minimal satu run Inggris.
- Minimal satu Win.
- Minimal satu Game Over.
- Semua draw dicatat.

## Batas Nilai

- `tier`: 1-3.
- `cost`: 1-20.
- `hp`: bilangan bulat positif.
- `attack`: bilangan bulat positif.
- `initiative`: bilangan bulat positif.
- `range`: 1-3.
- `level`: 1-3.
- `hp_multiplier`: lebih besar dari 0.
- Posisi musuh: `x=4..7`, `y=0..3`.

## Jangan Dikerjakan

- Jangan mengubah ekonomi inti.
- Jangan mengubah rumus damage.
- Jangan mengubah type matchup.
- Jangan mengubah movement tiap type.
- Jangan membuat hero kesembilan.
- Jangan membuat wave 11.
- Jangan mengubah cara ability bekerja.
- Jangan mengedit GDScript.

## Checklist Sebelum Mengumpulkan

- [ ] `cards.csv` berisi tepat delapan hero.
- [ ] Semua card ID tetap sama.
- [ ] `waves.csv` mencakup wave 1-10.
- [ ] Tidak ada slot atau koordinat duplikat dalam satu wave.
- [ ] Semua musuh berada pada kolom 4-7.
- [ ] Hanya wave 10 yang ditandai boss.
- [ ] Lima playtest sudah dicatat.
- [ ] Ada minimal satu Win dan satu Game Over.
- [ ] Semua perubahan dijelaskan di `balance-notes.md`.
- [ ] Tidak ada script atau scene yang ikut berubah.

## Cara Mengumpulkan

Kirim folder `04-balance` secara lengkap kepada ketua tim. Jangan hanya mengirim
angka final; data playtest dan alasan perubahan wajib ikut dikirim.
