# Rencana tahap — elemen hero + arena 4 kampus

Mengacu ke `docs/superpowers/specs/2026-11-04-element-skills-arena-design.md`.
Aturan: satu tahap = satu perubahan yang bisa diuji, suite harus hijau sebelum lanjut. UI layar ditunda.

## Hasil verifikasi implementasi
- E0 selesai: data elemen delapan hero ada di `scripts/card_data.gd` dan tercakup `tests/test_card_elements.gd`.
- E1 selesai: status elemen diterapkan di `scripts/combat_engine.gd` dan tercakup `tests/test_element_status.gd`.
- E2–E4 selesai: `scripts/element_fx.gd`, `scripts/arena_campuses.gd`, serta integrasi di `scripts/team_battle_view.gd` tersedia dan tercakup tes FX/arena/view.
- E5 selesai: alur default `main.gd` menjalankan battle 5v5 melalui `show_team_battle`, hasilnya diselesaikan `resolve_team_battle`, lalu masuk hasil/hadiah.
- Runner utama mencakup semua suite baru dan pada 2026-11-11 melaporkan **194/194 lulus** pada 16 suite. Angka 153/158 serta lima kegagalan adalah riwayat integrasi parsial, bukan status sekarang.
- Poles visual arena dan kejelasan dampak elemental tetap pekerjaan lanjutan; itu bukan kegagalan tahap E0–E5.

## E0 — Data elemen
Status: selesai.
Kerjakan: `scripts/card_data.gd` (tambah field `element`), tes `tests/test_card_elements.gd`.
Tes: 8 hero punya elemen dari daftar `petir|air|udara|api|tanah|logam|es|cahaya`; tidak ada duplikat; `get_card` mengembalikan elemen.
Selesai bila: suite hijau, tidak ada konsumen lama yang rusak.

## E1 — Status elemental di engine
Status: selesai.
Kerjakan: `scripts/combat_engine.gd`, `tests/test_element_status.gd`.
Tambahan event: `status`, `element`, `applied` (nama status), plus teks log.
Aturan: satu status aktif per unit, durasi 2 aksi target, tidak menumpuk, tidak mematikan.
Tes: tiap elemen memasang status; kedaluwarsa tepat; status baru menimpa; 29 tes engine lama tetap lulus tanpa diubah.

## E2 — Kontrak geometri VFX
Status: selesai.
Kerjakan: `scripts/battle_fx.gd` (fungsi `element_geometry`), `tests/test_element_fx.gd`.
Catatan bukti: implementasi runtime berada di `scripts/element_fx.gd`, bukan berkas target awal di atas.
Tes: 8 elemen mengembalikan geometri valid, arah dari pelaku ke target, semua titik di dalam panggung, elemen tak dikenal jatuh ke default aman.

## E3 — Layer FX elemental
Status: selesai.
Kerjakan: `scripts/battle_fx.gd` (8 fungsi gambar), tes frame deterministik.
Catatan bukti: layer elemental runtime berada di `scripts/element_fx.gd` dan dipasang oleh `scripts/team_battle_view.gd`.
Tes/capture: frame tiap skill pada waktu tetap, tidak ada `ERROR`/`SCRIPT ERROR`, efek berada di atas sprite.

## E4 — Arena 4 kampus
Status: selesai (poles visual lanjutan terpisah).
Kerjakan: `scripts/arena_campuses.gd` (baru), `scripts/battle_stage.gd` (parallax + depth-sort), `tests/test_arena_campuses.gd`.
Catatan bukti: arena tim aktual memakai `scripts/team_battle_view.gd`, bukan stage duel lama.
Tes: empat blok kampus ada (utara/timur/selatan/barat), urutan gambar belakang→unit→efek, unit tidak tertutup, tidak overflow 720p, parallax bergerak dalam batas.
Capture: tiga frame (intro, skill, settle).

## E5 — Sambung ke alur
Status: selesai.
Kerjakan: layar battle di `main.gd` memakai stage baru; satu pertandingan penuh menang dan kalah; save tidak berubah.
Tes: harness input nyata + kampanye; bandingkan SHA-256 save sebelum/sesudah.

## Yang sengaja belum dikerjakan
- Desain layar shop/deck/result.
- 3D penuh (SubViewport + Camera3D) sampai E4 dinilai.
- Balance final elemen; angka awal hanya usulan.

## Perkiraan
E0–E1: 25–40 menit. E2–E3: 35–50 menit. E4: 25–35 menit. E5: 20–30 menit. Total ±2–2,5 jam kerja terarah, belum termasuk penilaian visual berulang.
