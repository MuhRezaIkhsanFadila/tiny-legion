# Panduan Anggota 4: Balance 8 Hero dan 5 Misi

## Tujuan

Menilai dan menyesuaikan statistik delapan hero serta komposisi lima misi 5v5, dengan bukti sesi simulasi dan alasan perubahan. Tidak perlu coding.

## Data sebenarnya

- `scripts/card_data.gd`: 8 kartu — `drone`, `bot`, `sniper`, `blade`, `guard`, `artillery`, `titan`, `bomber`. Field: `id,name,tier,cost,hp,atk,init,range,type,skill,element`.
- `scripts/mission_data.gd`: 5 misi, masing-masing 5 slot musuh — Orientation Circuit (Hukum), Momentum Forum (FISIP), Fortress Seminar (Studi Islam), Technique Lab (FTI), Campus Championship (Lapangan Utama).
- `cards.csv`: 8 baris. `missions.csv`: 25 baris. `waves.csv` sudah dihapus dan tidak boleh dibuat lagi.

## Aturan tetap (jangan diusulkan berubah)

| Aturan | Nilai |
|---|---|
| HP markas | 100 |
| Koin awal | 8 |
| Ukuran deck | 5 kartu: 2 baris depan, 3 baris belakang |
| Menang | +6 koin, lalu pilih satu: upgrade 1 kartu / +4 koin / +15 HP |
| Kalah | -15 HP markas, +3 koin |
| Game over | HP markas 0 |
| Jumlah misi | 5 |
| Level kartu | 1–3, dari hadiah upgrade |
| Bintang kartu | 1–3, dari merge otomatis 3 salinan (bukan hadiah) |
| Jual kartu | cost x1 / x3 / x9 sesuai bintang |

Skill dan elemen tiap hero mengikuti `CardData`: `overclock` (udara), `bulwark` (tanah), `marksman` (petir), `cleave` (cahaya), `fortress` (logam), `barrage` (air), `unbreakable` (es), `demolition` (api). Jangan menyebut taunt/splash/freeze/poison sebagai ability aktif.

## cards.csv

Kolom: `card_id,name,tier,cost,hp,attack,initiative,range,type,skill,element,notes`. `card_id` tidak boleh diubah dan tidak boleh ada hero kesembilan.

## missions.csv

Kolom: `mission,mission_name,location,slot,card_id,level,is_boss,notes`. Satu baris = satu unit musuh.

- `slot` 1–5 unik per misi; slot 1–2 baris depan, slot 3–5 baris belakang.
- `level` 1–3.
- `is_boss` hanya `true` pada misi 5.

Batas nilai: `tier` 1–3, `cost` 1–20, `range` 1–3, `hp`/`attack`/`initiative` bilangan bulat positif.

## Sesi uji adalah simulasi bot

`playtest-sessions.csv` berisi 30 sesi keluaran engine: 5 misi x 3 seed (1001, 2002, 3003) x 2 profil deck (progresif dan hemat). Kolom `tester` berisi `simulasi engine (bot)`.

Ini bukan survei, bukan kuesioner, bukan tes pemain manusia. Jangan menulis "responden", "hasil survei", atau "penguji manusia". Jika kelak ada sesi manual, isi kolom `tester` apa adanya.

## Cara kerja

1. Baca `cards.csv` dan `missions.csv`.
2. Jalankan simulasi atau sesi build nyata, catat `build_id` dan seed.
3. Ubah satu kelompok angka per iterasi, bukan seluruh kartu sekaligus.
4. Jalankan ulang, bandingkan metrik: pemenang, jumlah aksi, unit selamat, sisa HP.
5. Catat alasan di `balance-notes.md`.

## Status saat ini

- `cards.csv` identik dengan `CardData.CARDS` pada semua field statistik; `missions.csv` 25 baris.
- 30 sesi simulasi bertanggal 2026-11-11, semuanya lewat engine.
- `balance-notes.md` mencatat 9 masalah terbuka, termasuk 15/30 sesi berakhir di batas 60 aksi dan misi 5 diputus rasio HP.
- 10 usulan perubahan sudah ditulis, belum satu pun diterapkan ke kode. Jangan menyebut balance "selesai" atau "terbukti seimbang".

## Jangan

- Mengubah ekonomi, rumus damage, atau `Synergy.compute()`.
- Menambah hero ke-9 atau misi ke-6.
- Mengedit `.gd`, tes, atau CSV paket lain.
- Mengubah batas aksi engine tanpa persetujuan integrator.

## Checklist

- [ ] Tepat 8 kartu, ID tidak berubah.
- [ ] `mission_data.gd` dan `missions.csv` sama-sama 5 misi x 5 slot.
- [ ] Tidak ada slot duplikat per misi.
- [ ] Semua perubahan dijelaskan di `balance-notes.md`.
- [ ] Sesi uji ditandai sebagai simulasi engine bila memang bot.
- [ ] Tidak ada script atau scene yang berubah.

## Mengumpulkan

Kirim folder `04-balance` lengkap dengan CSV dan catatan. Usulan angka baru berlaku setelah integrator menerapkannya ke kode.
