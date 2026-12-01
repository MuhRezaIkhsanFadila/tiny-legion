# Tiny Legion: Command Deck 5v5

Auto-battler kartu 5 lawan 5. Pemain membeli robot, menyusun formasi lima kartu, lalu menonton pertempuran otomatis melawan deck misi. Satu pertempuran menyelesaikan satu misi; lima misi kampus menuntaskan turnamen.

- 12 kartu robot: 8 inti (Drone, Bot, Sniper, Blade, Guard, Artillery, Titan, Bomber) ditambah Racer, Wasp, Hammer, dan Turret. Masing-masing punya tipe, skill, dan elemen sendiri.
- Formasi wajib lima kartu: dua garis depan, tiga garis belakang (mode pemula tiga kartu: 1 + 2).
- Tiga salinan kartu yang sama otomatis merge sampai bintang 3.
- Markas mulai dengan 100 HP. HP 0 berarti game over.
- Pangkat komandan lintas-run dengan hadiah kosmetik, dihitung dari XP tiap run.

## Alur main

1. **Intro** — sinematik 7,0 detik pada kunjungan pertama (versi pendek 2,0 detik, versi kurangi-animasi 1,5 detik). Bisa dilewati.
2. **Menu** — main baru, lanjutkan save, peta kampanye, profil, pengaturan, ganti bahasa, atau buka CARA MAIN.
3. **Peta kampus** — lima simpul misi beserta statusnya.
4. **Toko / command deck** — beli kartu, atur slot formasi, jual unit, reroll tawaran. Dua slot depan ditandai ikon sasaran (▲ depan biasa, ⛨ taunt power) karena baris depan diserang lebih dulu.
5. **Briefing intel** — deck lawan lima kartu terbuka SEBELUM deck dikunci. Tombol `KEMBALI KE TOKO` masih bisa dipakai untuk mengubah formasi; `MULAI PERTEMPURAN` yang mengunci misi.
6. **Pertempuran 5v5** — hitung mundur 3-2-1, lalu `show_team_battle` memutar replay `CombatEngine.simulate`; pemenang baru tampil setelah replay selesai. Esc menjeda replay.
7. **Hasil** — ringkasan unit selamat, koin, HP markas, dan jumlah aksi.
8. **Hadiah** — menang: +6 koin lalu pilih upgrade satu kartu, +4 koin, atau +15 HP (kecuali misi terakhir, langsung champion). Kalah: −15 HP markas dan +3 koin.
9. **Misi berikutnya** — kemenangan misi 5 menjadi champion; XP masuk ke pangkat komandan.

Jalur duel 1v1 lama (`show_duel`, `resolve_duel`, `record_duel`) masih ada di kode hanya untuk **Lanjutkan** pada save lama yang sudah berada di tengah misi. Jalur itu bukan alur default dan tidak dipakai run baru.

## Cara menjalankan

Build siap pakai:

```text
dist/TinyLegion.exe --resolution 1280x720
```

Dari folder proyek:

1. Klik dua kali `PLAY - Tiny Legion.bat` di folder proyek.
2. Atau lewat terminal:

```text
"C:/Users/User/Downloads/Godot_v4.7.2-stable_win64.exe" --path "C:/Users/User/Downloads/tiny-legion" --resolution 1280x720
```

3. Atau buka proyek di Godot lalu tekan **F5**.

Menjalankan executable Godot tanpa argumen membuka editor/Project Manager, bukan game. Jendela game debug berjudul `Tiny Legion (DEBUG)`, build rilis berjudul `Tiny Legion`.

## Status terverifikasi (2026-11-16, artefak 16:08)

| Hal | Status |
|---|---|
| Suite penuh | **421/421 tes lulus**, 44 suite terdaftar di `tests/test_runner.gd`, exit 0, tanpa `SCRIPT ERROR` |
| Alur default | intro → menu → peta kampus → toko → briefing → hitung mundur → pertempuran 5v5 → hasil → hadiah → misi berikutnya |
| Intro | `scripts/intro_sequence.gd`: beat penuh 7,0 dtk, pendek 2,0 dtk, kurangi animasi 1,5 dtk |
| Pangkat komandan | `scripts/meta_progress.gd`: XP menang misi n = 30 + 10n, kalah 10, tamat 100, kartu baru 5; kurva 80 + 40r; batas pangkat 10; simpan atomik `user://meta_progress.json` |
| Profil | `scripts/profile_view.gd`: pangkat, progres XP, **7 tingkat hadiah** kosmetik (pangkat 2, 3, 4, 5, 6, 8, 10), tombol kembali |
| Peta kampus | `scripts/campaign_map_model.gd`: 5 simpul + badge status |
| Sinergi elemen | `scripts/synergy.gd`: dua hero satu elemen memberi status +8%; tiga hero +15% dan durasi +1 ronde (belum bisa tercapai dengan katalog sekarang) |
| Kartu | 12 kartu; **12 GLB** dipetakan ke 12 kartu di `scripts/hero3d_roster.gd`, total 14 berkas `.glb` (7,3 MB) di `assets/models/` |
| Bahasa | ID/EN lewat `scripts/locale.gd` dengan **225 key**; `team_handoffs/02-localization/ui.csv` 225 baris data, sinkron 1:1 |
| Audio | 18 aset original (3 OGG musik + 15 WAV SFX) di `assets/audio/`; bus `Music`+`SFX`; volume Musik/SFX bisa diatur di layar pengaturan |
| Kampus | 4 PNG isometrik + `buildings-3d-sheet.png` + `layout-reference.png`; `manifest.csv` 4/4 `DONE`; arena runtime digambar isometrik dengan label netral `KAMPUS 1`–`KAMPUS 4` |
| Save | autosave + Lanjutkan; penulisan atomik `.tmp` → rename, save rusak dikarantina ke `.bak` |
| Build Windows | `dist/TinyLegion.exe` **118.086.096 byte**, 16 Nov 2026 16:08, template 4.7.2.stable, `embed_pck`, x86_64; boot di luar proyek tanpa error |

Perintah verifikasi:

```text
C:/Users/User/Downloads/Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd
```

Jalankan dari folder proyek (`--path .`). Filter satu suite atau satu tes:

```text
... --script res://tests/test_runner.gd -- --suite=test_shop_polish
... --script res://tests/test_runner.gd -- --test=test_shop_text_contrast_on_white_panel
```

Catatan teknis: teks UI di call site masih literal Indonesia, lalu diterjemahkan saat render oleh `Locale.render()`. Angka suite di dokumen historis bukan status pengujian sekarang. Perilaku keyboard yang belum ada (Esc di layar hasil/hadiah/duel, fokus awal di layar cara-main dan pengaturan, urutan Tab di battle) dicatat di `docs/ui/fix-status-2026-11-16.md`.

## Berkas baru (putaran 16 Nov 2026)

| Berkas | Isi |
|---|---|
| `scripts/ui_tokens.gd`, `scripts/ui_motion.gd` | token warna/ukuran dan helper gerak UI |
| `scripts/meta_progress.gd` | pangkat komandan, XP, hadiah kosmetik, simpan atomik |
| `scripts/intro_sequence.gd` | sinematik intro tiga varian durasi |
| `scripts/profile_view.gd` | layar PROFIL |
| `scripts/campaign_map_model.gd` | model peta kampus 5 simpul |
| `scripts/menu_stage_3d.gd` | panggung 3D menu yang reaktif terhadap deck |
| `scripts/hero3d_roster.gd` | peta 12 kartu ke 12 berkas GLB |
| `tests/test_ui_tokens.gd`, `tests/test_ui_motion.gd` | token dan gerak UI |
| `tests/test_meta_progress.gd`, `tests/test_meta_flow.gd` | pangkat, XP, alur naik pangkat |
| `tests/test_intro_sequence.gd`, `tests/test_intro_flow.gd` | beat intro dan penanda `intro_seen` |
| `tests/test_campaign_map_model.gd`, `tests/test_campaign_map_flow.gd` | peta kampus |
| `tests/test_profile_view.gd` | layar profil |
| `tests/test_menu_stage3d.gd`, `tests/test_hero3d_roster.gd`, `tests/test_models_3d.gd` | panggung 3D dan pemetaan GLB |
| `tests/test_synergy_elements.gd` | sinergi elemen |
| `tests/test_economy.gd`, `tests/test_mission_decks.gd` | ekonomi jual/reroll dan deck misi |
| `tests/test_shop_polish.gd`, `tests/test_battle_polish.gd`, `tests/test_menu_keyboard.gd` | target sentuh, kontras, keyboard |
| `docs/ui/fix-status-2026-11-16.md` | status F0–F6, sisa keyboard, 3 temuan terbuka |

## Teknologi

- Godot 4.7.2, GDScript bertipe, UI dan arena prosedural.
- Audio original hasil sintesis (OGG/WAV); model 3D GLB CC0 Gobkit (12 dipakai dari 14 berkas).
- Offline, single-player melawan bot.

## Dokumen

| Dokumen | Isi |
|---|---|
| `docs/superpowers/specs/2026-11-04-hp-duel-deck-design.md` | kontrak desain aktif: HP, skill aktif, deck, ekonomi |
| `docs/superpowers/specs/2026-11-04-element-skills-arena-design.md` | elemen per hero, status elemental, arena 4 kampus |
| `docs/superpowers/plans/2026-11-04-hp-duel-deck-v3-phases.md` | rencana bertahap 5v5 beserta status per tahap |
| `docs/superpowers/plans/2026-11-04-element-arena-phases.md` | rencana E0–E5 elemen dan arena |
| `docs/3d-pipeline.md` | pipeline GLB ke Godot, skala, pengukuran AABB |
| `docs/BUILD-WINDOWS.md` | catatan ekspor Windows dan riwayat ukuran build |
| `docs/HANDOFF-SISA.md` | status terbaru: yang sudah selesai dan sisa pekerjaan nyata |
| `docs/ui/fix-status-2026-11-16.md` | status per fase PRD F0–F6 + temuan terbuka |
| `docs/ui/fix-status-2026-11-14.md` | status putaran audit UI sebelumnya (historis) |
| `docs/BUG_REPORT.md` | riwayat audit bug + status terbuka sekarang |
| `kontrak.md` | kontrak grid 4x4/wave lama, historis dan sudah digantikan |
| `team_handoffs/` | paket tugas tim; status per paket ada di `team_handoffs/README.md` |
