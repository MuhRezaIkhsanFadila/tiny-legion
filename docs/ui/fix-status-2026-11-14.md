# Status perbaikan audit UI — 14 Nov 2026

Ringkasan tindak lanjut dari `audit-2026-11-11-ux.md` dan `audit-2026-11-11-visual.md`.
Semua angka tes diambil dari suite saat perubahan mendarat, bukan dari dokumen lama.

## Sudah diperbaiki

| ID | Masalah | Perbaikan | Bukti |
|---|---|---|---|
| UX-01 (P0) | Beli Racer/Wasp/Hammer/Turret potong koin tanpa kartu (`CARD_IDS` 8 dari 12) | `card_run_state.gd` memuat 12 id; pembelian selalu menambah atau merge | `tests/test_ux_fixes.gd::test_every_catalog_card_can_be_bought` |
| UX-02 (P0) | Heal di markas 100 HP menghanguskan hadiah | `apply_reward` menolak heal saat `hp >= 100`; kartu tampil nonaktif dengan alasan | `test_heal_reward_rejected_when_base_is_full`, `uxfix-reward-full-hp.png` |
| UX-03 (P1) | Teks "koleksi tetap tersimpan" bohong | Teks jadi "MAIN LAGI mengulang dari awal" | `test_end_screen_copy_is_truthful` |
| UX-04 (P1) | Layar kalah mengiklankan hadiah | Baris hadiah hanya dirender saat menang (node `ResultRewards`) | `test_engine_marks_rewards_only_on_win` |
| UX-05 (P1) | Tidak ada jalan mengeluarkan unit dari formasi | Tombol `KE CADANGAN` di rail, aktif hanya bila unit formasi dipilih | `test_bench_button_exists_and_can_remove_selected_unit` |
| UX-07 (P1) | Kartu tawaran hanya nama + tipe | Kartu 203×96 menampilkan `HP/ATK` dan `skill · INIT · RNG` sebelum membeli | `final-shop.png` |
| UX-09 (P1) | 14 tombol bergaya identik | `MULAI MISI / 5v5` diisi warna aksen, tombol lain outline | `final-shop.png` |
| V-01 (P0) | Badge status 7 px terpotong (`ETAL_SHIELD`) | 9 px, kotak 70×14, `clip_text=false`, token diringkas | `team_battle_view.gd` |
| V-04 (P1) | Disabled 1,53:1 (style bawaan Godot `1a1a1a`) | Style `disabled` eksplisit `e6eef4` + teks `5b7183` | `_probe_btn` → `bg=e6eef4` |
| V-03 (P1) | Window minimum 960×540 menyusutkan teks | Minimum 1152×648 | `project.godot` |

V-02 (skala tipe) diperbaiki sebagian: label battle naik dari 7–8 px ke 9–10 px, label toko minimal 11 px. Sisa label 9 px ada di kartu unit karena batas fisik kartu.

## Masih terbuka

1. `UnitMeta` 9 px tidak bisa naik ke 10 px tanpa melewati kartu (dikunci `test_card_content_stays_inside_each_unit_at_720p`).
2. V-06/V-07: sisa teks campur bahasa (`TOURNAMENT CHAMPION`, `GAME OVER`, nama kampus).
3. V-05: teks di atas backdrop masih 3,88:1 (judul menu).
4. UX-06/UX-08 belum disentuh: tidak ada layar pengaturan (volume, reduced motion), tidak ada pause di toko.
5. Ruang mati menu (858 px) dan lebar kartu hadiah belum dirapikan.

## Putaran kedua (14 Nov, 20:40)

| Item | Perbaikan |
|---|---|
| Layar pengaturan | `scripts/settings_view.gd`: slider Musik/SFX, toggle kurangi animasi, tombol tutup; persist `user://settings.cfg` |
| Ruang mati menu 858 px | Kolom kanan `MenuSpotlight` 708x272: progres legion (misi/HP/koin/kartu), 5 avatar, tip |
| Kebocoran EN | Log status elemen, nama kampus (Hukum/FISIP/Studi Islam/FTI/Lapangan Utama) lewat `Locale.place()` |
| Kebocoran ID | `TEAM_BATTLE_VICTORY/DEFEAT`, `END_*`, `DUEL_*`, `BRIEF_OPPONENT`, `TEAM_BATTLE_EYEBROW`, `TEAM_BATTLE_REVEAL_HINT`, `COMMON_SKIP` jadi Indonesia |
| `UnitMeta` 9 px | 10 px dengan teks padat `48/48 · EN0`, bar HP 5 px, label y=89; kartu tetap muat |
| Tes yang mengunci literal Inggris | `test_team_battle_view`, `test_card_duel_flow` sekarang membandingkan dengan `L.t(...)` |

## Verifikasi

- Suite: **256/256 passed**.
- `dist/TinyLegion.exe` diekspor ulang setelah semua perubahan.
- Hash save pemain tidak berubah: `eac6c05d…f57287`.
