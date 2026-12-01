# Sisa Pekerjaan untuk Tim

Status acuan: 2026-11-16, artefak `dist/TinyLegion.exe` 118.086.096 byte (16:08).
Alur default `show_intro → show_menu → show_map → show_shop → show_briefing → show_team_battle → show_team_result → show_reward`;
suite penuh **421/421 tes lulus di 44 suite**, exit 0, tanpa `SCRIPT ERROR`.
Rincian per fase PRD ada di `docs/ui/fix-status-2026-11-16.md`.

## Sudah selesai

| Item | Bukti di repo | Paket |
|---|---|---|
| Token + gerak UI (F0) | `scripts/ui_tokens.gd`, `scripts/ui_motion.gd`; `tests/test_ui_tokens.gd`, `tests/test_ui_motion.gd` | UI |
| Pangkat komandan (F1) | `scripts/meta_progress.gd`: XP 30 + 10n (menang), 10 (kalah), 100 (tamat), 5 (kartu baru); kurva 80 + 40r; `RANK_CAP 10`; simpan atomik `user://meta_progress.json`; `tests/test_meta_progress.gd` | gameplay/meta |
| Intro sinematik (F2) | `scripts/intro_sequence.gd`: `FULL_DURATION 7.0`, `SHORT_DURATION 2.0`, `REDUCED_DURATION 1.5`; `tests/test_intro_sequence.gd`, `tests/test_intro_flow.gd` | UI |
| Panggung 3D menu (F3) | `scripts/menu_stage_3d.gd` `setup(reduce_motion, ids)`; `main.gd:436-439` memakai deck tersimpan; `tests/test_menu_stage3d.gd` | UI |
| Peta kampus + transisi battle (F4) | `scripts/campaign_map_model.gd`; hitung mundur 3-2-1 (`team_battle_view.gd` `COUNTDOWN_SECONDS 3.0`) + count-up; Esc di `main.gd:1595`; `tests/test_campaign_map_model.gd`, `test_campaign_map_flow.gd`; `team_handoffs/05-qa/evidence/f4-countdown.png` | UI/flow |
| Target sentuh + kontras (F5) | `tests/test_shop_polish.gd`, `tests/test_battle_polish.gd`; 10 PNG `f5-*.png` (menu/shop/briefing/battle/profile × 1280×720 & 1920×1080), overflow 0 | UI/QA |
| Ekonomi + sinergi + deck misi (F6) | `card_run_state.gd` `SELL_MULTIPLIERS [1,2,4]`, reroll 1 koin lalu +1; `synergy.gd` `element_bonus()`; `mission_data.gd` 5 misi × 6–7 kartu unik, misi 2 `Tempo Forum`; `tests/test_economy.gd`, `test_mission_decks.gd`, `test_synergy_elements.gd` | gameplay |
| Layar PROFIL | `scripts/profile_view.gd` `REWARD_RANKS [2,3,4,5,6,8,10]`, 21 key `PROFILE_*`, tombol menu `ProfileButton`; `tests/test_profile_view.gd` | UI |
| Lokalisasi ID/EN | **225 key** di `scripts/locale.gd` (204 + 21 `PROFILE_*`); `team_handoffs/02-localization/ui.csv` 225 baris, 0 duplikat, sinkron 1:1; `tests/test_locale.gd`, `test_locale_leaks.gd` | 02-localization |
| Empat kartu baru | `scripts/card_data.gd` 12 kartu (8 inti + Racer, Wasp, Hammer, Turret); `tests/test_expanded_roster.gd` | 04-balance |
| Pemetaan 12 GLB | `scripts/hero3d_roster.gd` `MODEL_MAP` 12 kartu → 12 berkas; 14 berkas `.glb` (7,3 MB) di `assets/models/`; `tests/test_hero3d_roster.gd`, `test_models_3d.gd` | 3D/aset |
| Audio | 18 aset (3 OGG + 15 WAV) di `assets/audio/`; bus `Music`+`SFX`; volume Musik/SFX di `scripts/settings_view.gd`; `tests/test_audio.gd`, `test_settings.gd` | 03-audio |
| Save atomik | `scripts/save_manager.gd` menulis `*.tmp`, `flush`, tutup, `rename_absolute`; karantina `.bak`; `tests/test_save_manager.gd` | save |
| Build Windows | `dist/TinyLegion.exe` 118.086.096 byte (16 Nov 16:08), `embed_pck`, x86_64 | rilis |

Dua item lama sudah tidak relevan karena kodenya hilang: `help_buff` dan Momentum tidak punya referensi di `scripts/` maupun `main.gd`. Jangan menghidupkannya kembali tanpa keputusan desain tertulis.

## Sisa pekerjaan nyata

| Item | Status nyata | Pemilik |
|---|---|---|
| Esc di layar hasil / hadiah / duel | Belum ada. Handler `main.gd:1595-1601` hanya menangani `shop`, `map`, `briefing`, `settings`, `help`, `profile`, dan jeda `battle` | 1 orang UI/flow |
| Fokus awal cara-main & pengaturan | Belum ada. Layar cara-main dibangun inline di `main.gd:573-581`; `settings_view.gd` tidak memanggil `grab_focus()` | 1 orang UI |
| Urutan Tab di battle | Belum diuji di jendela nyata. `tests/test_menu_keyboard.gd` hanya memeriksa prasyarat fokus karena berjalan di `SceneTree._init` | 1 orang QA/UI |
| Sinergi elemen +15% | Mustahil dengan katalog sekarang: maksimal 2 kartu per elemen, jadi hanya +8% yang bisa aktif | 1 orang gameplay |
| Keputusan refund bintang 3 | Tes lama diubah ×9 → ×4; `SELL_MULTIPLIERS_LEGACY [1,3,9]` disimpan tapi tidak dipakai | pemilik desain |
| QA final lintas-PC | Belum. Build 16 Nov baru diuji di satu PC (GTX 1650 Ti, Windows 11) | 1 orang QA |

---

## 1. Keyboard: Esc di hasil, hadiah, dan duel (UI/flow, 1 orang)

**Status:** belum ada. Esc hanya bekerja di menu, peta, toko, briefing, pengaturan, cara-main, profil, dan jeda battle.

**Berkas milik:** `main.gd`, `scripts/card_duel_view.gd`, `tests/test_input_flow.gd`.

Yang dikerjakan:

1. `_unhandled_input` di `main.gd`: tambah fase `result` dan `reward` ke jalur Esc. Hasil → kembali ke peta atau menu (pilih satu, lalu konsisten dengan tombol yang ada); hadiah → setara tombol lanjut.
2. `card_duel_view.gd`: tambah handler Esc yang memancarkan sinyal keluar yang sama dengan tombol kembali.
3. Tes headless: panggil handler langsung (bukan lewat `Input.parse_input_event`) karena tes berjalan tanpa frame.

Kriteria selesai: Esc di tiga layar itu tidak meninggalkan state menggantung, dan suite penuh hijau.

---

## 2. Fokus awal cara-main dan pengaturan (UI, 1 orang)

**Status:** layar cara-main tidak punya tombol berfokus awal; `settings_view.gd` tidak memanggil `grab_focus()`. Layar PROFIL sudah benar (`profile_view.gd:228`).

**Berkas milik:** `main.gd`, `scripts/settings_view.gd`, `tests/test_menu_keyboard.gd`.

Yang dikerjakan:

1. Cara-main: `call_deferred("grab_focus")` pada tombol kembali, mengikuti pola `profile_view.gd:228`.
2. Pengaturan: sama, pada slider atau tombol tutup.
3. Perluas tes prasyarat fokus ke kedua layar (nama node + `focus_mode != FOCUS_NONE`).

---

## 3. Urutan Tab di battle (QA/UI, 1 orang)

**Status:** belum diuji. Tes keyboard berjalan di `SceneTree._init` sehingga `grab_focus()`/`find_next_valid_focus()` tidak bisa dipakai.

**Berkas milik:** `tests/test_menu_keyboard.gd`, `scripts/team_battle_view.gd`.

Yang dikerjakan: jalankan build windowed, catat urutan Tab antar tombol transport battle, lalu kunci urutannya di tes berbasis frame (atau dokumentasikan sebagai batasan bila harness tidak memungkinkan). Simpan tangkapan/log di `team_handoffs/05-qa/`.

---

## 4. Sinergi elemen +15% (gameplay, 1 orang)

**Status:** kode sudah benar (`synergy.gd` `ELEMENT_THREE_MULTIPLIER 1.15`, durasi +1 ronde), tetapi tidak bisa dicapai. Katalog 12 kartu: udara 2, tanah 2, api 2, logam 2, petir 1, air 1, cahaya 1, es 1.

Pilihan: tambah kartu ke-3 pada satu elemen (`card_data.gd` + GLB + key nama), atau turunkan ambang tiga-hero. Jangan menurunkan ambang tanpa memperbarui `tests/test_synergy_elements.gd` dan teks UI `ELEMENT_*`.

---

## 5. Keputusan refund bintang 3 (desain)

`tests/test_card_run_state.gd:466` mengharapkan `coins_before + 4` (tabel `[1,2,4]`), sedangkan tabel lama `[1,3,9]` masih ada sebagai `SELL_MULTIPLIERS_LEGACY`. Tetapkan satu angka, hapus konstanta yang tidak dipakai, dan perbarui tes ekonomi.

---

## 6. QA Final Lintas-PC (QA, 1 orang)

**Status:** build 16 Nov baru jalan di satu PC.

1. Jalankan `dist/TinyLegion.exe` di minimal dua PC (satu tanpa GPU diskret) dan satu resolusi 1920×1080.
2. Mainkan satu run penuh: intro → peta → 5 misi → champion, termasuk satu kalah untuk menguji −15 HP markas.
3. Catat audio, layout ID/EN, tombol JEDA/LANJUT/SELESAI, dan perilaku keyboard.
4. Simpan tangkapan layar + log ke `team_handoffs/05-qa/`; buka bug di `docs/BUG_REPORT.md` bila ada.

---

## Aturan kerja

Berkas tes dan view yang tercantum pada lebih dari satu tugas harus diedit bergantian. Gameplay menangani mekanik/view; UI/teks hanya menangani penerjemahannya. Integrator menggabungkan perubahan dan menjaga registry `tests/test_runner.gd`.

- Tes dulu (RED), implementasi kemudian (GREEN), lalu seluruh `tests/test_runner.gd` harus hijau.
- Runner menghitung FAIL bila fungsi tes berhenti karena error sebelum satu assertion jalan. Jangan matikan perilaku itu.
- Jangan menambah literal UI baru tanpa mencatatnya untuk tugas lokalisasi, dan tanpa entri baru di `scripts/locale.gd` + `team_handoffs/02-localization/ui.csv`.
- Semua angka kartu lewat `CardData`, bukan ditulis di `main.gd`.
- Jangan menyentuh jalur 1v1 lama kecuali untuk menjaga Continue save lama, dan jangan mengklaim implementasi selesai tanpa menjalankan suite penuh.
