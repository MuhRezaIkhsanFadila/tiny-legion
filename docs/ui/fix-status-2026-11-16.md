# Status perbaikan UI + PRD — 16 Nov 2026

Ringkasan status fase PRD F0–F6 dan layar PROFIL setelah putaran kerja 16 Nov 2026.
Semua angka diambil dari repo dan dari suite yang dijalankan ulang pada 16 Nov 16:08,
bukan dari dokumen lama (`docs/ui/fix-status-2026-11-14.md` sudah historis).

## Angka acuan (terverifikasi 16 Nov 2026)

| Hal | Nilai | Cara cek |
|---|---|---|
| Suite penuh | **421/421 tes lulus, 44 suite, exit 0** | `C:/Users/User/Downloads/Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_runner.gd` |
| Build Windows | `dist/TinyLegion.exe` **118.086.096 byte**, 16 Nov 16:08 | `ls -l dist/` |
| Kamus lokalisasi | **225 key** (204 non-`PROFILE_*` + 21 `PROFILE_*`), 0 duplikat | `scripts/locale.gd`, `const KEYS` |
| `team_handoffs/02-localization/ui.csv` | **225 baris data** + 1 header, urut sama dengan file, 0 duplikat, 0 selisih teks | regenerate dari `KEYS` lalu diff byte-per-byte → identik |
| Aset 3D | 14 berkas `.glb` di `assets/models/` (7,3 MB); **12** di antaranya dipetakan ke 12 kartu | `scripts/hero3d_roster.gd` `MODEL_MAP` |
| Bukti visual F5 | 10 PNG `team_handoffs/05-qa/evidence/f5-*.png` (menu/shop/briefing/battle/profile × 1280×720 & 1920×1080) | `ls f5-*.png` |

Catatan: angka "246 key" dan "ui.csv 234 baris" yang beredar di catatan kerja **tidak cocok**
dengan repo. Hitungan nyata: 225 key = 225 baris. `wc -l ui.csv` melaporkan 234 karena 4 sel
(`SHOP_REROLL`, `SHOP_BENCH`, `SHOP_BENCH_CARD`, `SHOP_STARS`) memuat baris baru di dalam sel
ber-kutip; jumlah record CSV tetap 225.

## Status per fase PRD

| Fase | Isi | Status | Bukti di repo |
|---|---|---|---|
| F0 | Token UI + gerak UI | selesai | `scripts/ui_tokens.gd`, `scripts/ui_motion.gd`; `tests/test_ui_tokens.gd`, `tests/test_ui_motion.gd` |
| F1 | Pangkat/meta progres | selesai | `scripts/meta_progress.gd`: `XP_WIN_BASE 30` + `XP_WIN_PER_MISSION 10`, `XP_LOSS 10`, `XP_RUN_COMPLETE 100`, `XP_FIRST_CARD 5`, kurva `XP_RANK_BASE 80` + `XP_RANK_STEP 40`, `RANK_CAP 10`; `tests/test_meta_progress.gd`, `tests/test_meta_flow.gd` |
| F2 | Intro sinematik | selesai | `scripts/intro_sequence.gd`: `FULL_DURATION 7.0`, `SHORT_DURATION 2.0`, `REDUCED_DURATION 1.5`, `FULL_BEATS`/`SHORT_BEATS`/`REDUCED_BEATS`; `tests/test_intro_sequence.gd`, `tests/test_intro_flow.gd` |
| F3 | Panggung 3D menu reaktif deck | selesai | `scripts/menu_stage_3d.gd` `setup(reduce_motion, ids)`; `main.gd:436-439` memanggil dengan `_menu_stage_cards(saved)`; `tests/test_menu_stage3d.gd` |
| F4 | Peta kampus + transisi battle | selesai | `scripts/campaign_map_model.gd` (5 simpul + badge status), `scripts/team_battle_view.gd` `COUNTDOWN_SECONDS 3.0` + count-up, Esc di `main.gd:1595`; `tests/test_campaign_map_model.gd`, `tests/test_campaign_map_flow.gd`, `tests/test_menu_keyboard.gd`; `team_handoffs/05-qa/evidence/f4-countdown.png` |
| F5 | Target sentuh ≥44 px + kontras | selesai | `tests/test_shop_polish.gd` (`test_every_shop_button_reaches_minimum_touch_height`, `test_shop_text_contrast_on_white_panel`, `test_no_shop_text_is_clipped_in_either_language`), `tests/test_battle_polish.gd`; 10 PNG `f5-*.png`, semuanya overflow 0 |
| F6 | Ekonomi + sinergi + deck misi | selesai kecuali satu temuan | `scripts/card_run_state.gd` `SELL_MULTIPLIERS [1,2,4]`, `REROLL_BASE_COST 1` (naik 1 tiap reroll), `scripts/synergy.gd` `element_bonus()`, `scripts/mission_data.gd` 5 misi dengan 6–7 kartu unik per deck; `tests/test_economy.gd`, `tests/test_mission_decks.gd`, `tests/test_synergy_elements.gd`; `team_handoffs/05-qa/evidence/f6-shop-synergy.png` |
| PROFIL (di luar F0–F6) | Layar profil komandan | selesai | `scripts/profile_view.gd` `REWARD_RANKS [2,3,4,5,6,8,10]` (7 tingkat hadiah, kosmetik); `main.gd` fase `&"profile"` + tombol `ProfileButton`; 21 key `PROFILE_*`; `tests/test_profile_view.gd` |

## Sudah selesai (daftar ringkas)

- Token warna/ukuran terpusat (`ui_tokens.gd`) dan helper animasi (`ui_motion.gd`); reduced motion dihormati intro, menu, panggung 3D.
- Pangkat komandan lintas-run: XP menang misi n = 30 + 10n, kalah 10, tamat 100, kartu baru 5; kurva 80 + 40r; batas pangkat 10; menulis `user://meta_progress.json` secara atomik (`.tmp` → rename, karantina `.bak`).
- Layar PROFIL: pangkat, progres XP, 7 tingkat hadiah kosmetik, tombol KEMBALI dengan fokus awal (`profile_view.gd:228`).
- Intro: 3 varian durasi (7,0 / 2,0 / 1,5 dtk), bisa dilewati, ditandai `intro_seen` di meta progres.
- Peta kampus: 5 simpul misi dengan badge status; hitung mundur 3-2-1 sebelum replay, count-up waktu tempur, Esc menjeda battle.
- Panggung 3D menu memakai model dari deck tersimpan (bukan daftar tetap).
- Ekonomi toko: nilai jual `cost × [1, 2, 4]` untuk bintang 1/2/3, reroll 1 koin lalu +1 per reroll berikutnya dalam ronde yang sama, deck misi 6–7 kartu unik, misi 2 menjadi `Tempo Forum`.
- Lokalisasi: 225 key ID/EN, `ui.csv` sinkron 1:1, tidak ada teks `id` ganda.
- Save: penulisan atomik di `scripts/save_manager.gd` (`.tmp` → `rename_absolute`), validasi versi dan karantina `.bak`.

## Sisa pekerjaan (perilaku keyboard)

| Layar | Yang belum ada | Bukti |
|---|---|---|
| Hasil (`team_result`) | Esc tidak menutup/melanjutkan layar | handler Esc `main.gd:1595-1601` hanya menangani `shop`, `map`, `briefing`, `settings`, `help`, `profile`, dan jeda `battle` |
| Hadiah (`reward`) | Esc tidak menutup layar | idem; fase `reward` tidak ada di daftar |
| Duel 1v1 (`card_duel_view.gd`) | Tanpa handler Esc sama sekali | `grep KEY_ESCAPE` hanya menemukan `main.gd` dan `intro_sequence.gd` |
| Cara main (`help`) | Tidak ada fokus awal; tombol pertama belum di-`grab_focus()` | layar dibangun inline di `main.gd:573-581` |
| Pengaturan (`settings_view.gd`) | Tidak ada fokus awal | `settings_view.gd` tidak memanggil `grab_focus()` (bandingkan `profile_view.gd:228`) |
| Battle (urutan Tab) | Urutan Tab belum diuji di jendela nyata | `tests/test_menu_keyboard.gd` hanya memeriksa prasyarat fokus (`focus_mode != FOCUS_NONE`, `disabled`) karena berjalan di `SceneTree._init` tanpa frame; urutan Tab butuh sesi windowed |

## Tiga temuan terbuka

1. **Sinergi elemen +15% tidak mungkin tercapai.** `scripts/synergy.gd` memberi `ELEMENT_THREE_MULTIPLIER 1.15` + durasi +1 ronde pada 3 hero berbeda satu elemen, tetapi katalog 12 kartu hanya punya maksimal **2** kartu per elemen: udara 2 (Drone, Racer), tanah 2 (Bot, Hammer), api 2 (Wasp, Bomber), logam 2 (Guard, Turret), sedangkan petir/air/cahaya/es masing-masing 1. Yang bisa aktif hanya +8% (`ELEMENT_TWO_MULTIPLIER 1.08`). Pilihan: tambah kartu ke-3 pada satu elemen, atau turunkan ambang tiga-hero.
2. **Misi 2 berganti nama menjadi `Tempo Forum`.** `scripts/mission_data.gd:14` — lokasi `FISIP`, tema speed/initiative, deck 6 kartu unik. Nama lama tidak lagi ada di kode; label lokasi tetap lewat `Locale.place()` sehingga tidak bocor mentah di mode EN.
3. **Tes lama refund bintang 3 diubah dari ×9 ke ×4.** `tests/test_card_run_state.gd:466` sekarang mengharapkan `coins_before + 4`; `card_run_state.gd` memakai `SELL_MULTIPLIERS_ACTIVE = [1, 2, 4]` sedangkan tabel lama `[1, 3, 9]` disimpan sebagai `SELL_MULTIPLIERS_LEGACY` tanpa dipakai. Konsekuensi: menjual unit bintang 3 jauh lebih murah daripada build sebelumnya; perlu keputusan pemilik desain apakah ini final.

## Tidak diverifikasi hari ini

- Ekspor ulang build: ukuran dan waktu `16:08` diambil dari artefak di `dist/`, bukan dari ekspor baru.
- Uji windowed (Tab, Esc, fokus) di build rilis: belum dijalankan ulang; hanya perilaku headless yang terkunci tes.
