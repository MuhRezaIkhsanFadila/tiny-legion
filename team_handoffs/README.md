# Paket Handoff Tim Tiny Legion

Game saat ini adalah duel robot **5v5** melawan bot: 2 unit baris depan dan 3 unit baris belakang. Alur: `menu → shop → briefing → battle → result → reward → champion/gameover`.

## Ownership disjoint

| Paket | Folder yang boleh diubah | Isi tanggung jawab |
|---|---|---|
| 01-campus | `team_handoffs/01-campus/` | Referensi visual kampus, contact sheet, layout, manifest |
| 02-localization | `team_handoffs/02-localization/` | Teks ID/EN dan checklist pemeriksaan terjemahan |
| 03-audio | `team_handoffs/03-audio/` | Audio original, manifest, provenance, lisensi |
| 04-balance | `team_handoffs/04-balance/` | Data 12 kartu, 5 misi, catatan balance, sesi simulasi |
| 05-qa | `team_handoffs/05-qa/` | Matriks QA, bukti, laporan bug |

Anggota content hanya mengubah folder paketnya sendiri. **Integrator utama** boleh mengubah runtime, `main.gd`, scene, dan `project.godot`, lalu memutuskan apakah aset paket dipakai. Anggota paket tidak mengubah runtime, `scripts/`, tes, atau folder paket lain.

## Status paket (2026-11-11, build 21:15)

| Paket | Status | Bukti |
|---|---|---|
| 01-campus | **Selesai** | 4 PNG isometrik + contact sheet + layout + spec; `manifest.csv` 4/4 `DONE`; arena runtime digambar isometrik dengan label netral `KAMPUS 1`–`KAMPUS 4` |
| 02-localization | **Selesai** | 159 key di `scripts/locale.gd`; `ui.csv` dan `review-checklist.csv` sinkron; tombol JEDA/LANJUT/SELESAI benar |
| 03-audio | **Selesai** | 18 aset original, 18 bagian lisensi, sudah disalin ke `assets/audio/` beserta `.import`, diputar runtime lewat bus `Music`/`SFX` |
| 04-balance | **Selesai konten** | 12 kartu di `scripts/card_data.gd`; misi 4–5 memakai varian; `test_balance` dan `test_expanded_roster` hijau |
| 05-qa | **Sebagian** | Build 21:15 lolos run di satu PC; QA final lintas-PC dan resolusi lain belum |

Angka acuan yang harus dipakai saat menulis laporan: suite **219/219 pada 19 suite**, **159 key** lokalisasi, **12 kartu**, **18 aset audio**, **4/4 kampus**, build `dist/TinyLegion.exe` **110.529.240 byte** (2026-11-11 21:15).

## Sisa pekerjaan

| Item | Status | Pemilik |
|---|---|---|
| Momentum 5v5 | Nol implementasi; aturan efek belum disetujui | gameplay |
| UI volume audio | API ada, kontrol di layar belum | UI/audio |
| QA final lintas-PC | Belum | 05-qa |
| Save atomik | Belum; tulis langsung ke file | gameplay/save |
| `help_buff` | Flag tanpa efek | gameplay |

Rincian per item, kriteria selesai, dan berkas milik ada di `docs/HANDOFF-SISA.md`.

## Aturan bersama

- Pakai angka dan ID dari kode/data yang ada sekarang, bukan `kontrak.md` lama (grid 4x4, wave 10, giliran manual, autoload).
- Bedakan empat status: `ada di folder`, `tercatat di manifest`, `diintegrasikan runtime`, `teruji`.
- Rujuk manifest, CSV, log, dan bukti yang benar-benar ada. Jangan mengubah status atau mencentang checklist untuk melengkapi laporan.
- Handoff bukan commit atau push. Kirim folder paket kepada integrator untuk ditinjau.

Baca `README.md` dan `HANDOFF.md` di tiap folder sebelum bekerja; keduanya memuat batas ownership dan status nyata paket.
