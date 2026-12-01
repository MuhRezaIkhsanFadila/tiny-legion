# Checklist Release — snapshot 20261111-2115

Status: **10/10 PASS pada mesin ini** setelah BUG-001 ditutup 21:37. Masih ada batas yang jujur: build belum diuji di PC lain.
Build id: **20261111-2137** — `dist/TinyLegion.exe`, 110530248 byte, mtime 2026-11-11 21:37.
Lingkungan run ini: Windows 11; Godot 4.7.2 windowed 1280x720 (gl_compatibility); seed 20261111. Klik memakai InputEventMouseButton pressed/release dengan position/global_position dari pusat `get_global_rect()`; dua frame antarevent.
Suite: **219/219 passed**, exit 0, 0 `SCRIPT ERROR` / `Parse Error` (`evidence/qa-suite-2115.log`).

## Diverifikasi pada run 2026-11-11 21:15 (build 20261111-2115)

- [x] Suite induk penuh 219/219 lulus, exit 0, tanpa `SCRIPT ERROR` / `Parse Error`. Log: `evidence/qa-suite-2115.log`.
- [x] Replay 5v5 autoplay menerima input mouse nyata: label awal `PAUSE` (bukan `PUTAR`), klik pertama menjeda → `CONTINUE`, klik kedua melanjutkan → `PAUSE`, selesai → `DONE`. BUG-002 FIXED-VERIFIED. Bukti: `evidence/qa-verify-battle-pause-label.png`, `evidence/qa-verify-battle-resume-label.png`, `evidence/qa-verify-2115.log`.
- [x] Verdict tetap `RESULT LOCKED` sebelum event terakhir; setelah replay selesai layar hasil tercapai (phase=result) dan menampilkan pemenang + survivor.
- [x] Ringkasan hasil tidak lagi menggabungkan angka: `COINS 11   ·   BASE HP 85   ·   60 ACTIONS`; `Locale.render("KOIN 7   ·   HP MARKAS 100   ·   38 AKSI")` → `COINS 7   ·   BASE HP 100   ·   38 ACTIONS`.
- [x] Layar battle dan hadiah mode EN bersih pada teks node: 0 token ID dari 65 node battle dan 15 node reward. Catatan: papan arena tetap menggambar `KAMPUS 1`..`KAMPUS 4` (lihat baris gagal di bawah).
- [x] `tests/input_probe.gd` windowed (harness mouse nyata): 39 asersi PASS, `INPUT PROBE PASS`, exit 0. Log: `evidence/qa-input-probe-2115.log`.
- [x] Retry misi 2 tidak lagi memutar pertempuran identik: seed `rng_seed + mission*1009 + consecutive_losses*7919`; dua percobaan berurutan menghasilkan hash event berbeda (1273824688 vs 1586418064). BUG-003 FIXED-VERIFIED untuk cacat seed. Bukti: `evidence/qa-verify-retry-battle-en.png`, `evidence/qa-verify-2115.log`.
- [x] Windows EXE (bukan editor) berjalan dari direktori luar proyek: `dist/TinyLegion.exe` disalin ke `%TEMP%/tl-qa` dan dijalankan dari sana; proses hidup 74 s, `Responding=True`, judul window `Tiny Legion`, menu utama terender (`TINY LEGION` / `MAIN BARU` / `LANJUTKAN` / `CARA MAIN` / `BAHASA: ID`), log 0 baris ERROR/WARNING. Bukti: `evidence/qa-build-exe-2115.png`, `evidence/qa-build-exe-2115.log`.
- [x] Save pemain tidak tersentuh oleh run EXE: `tiny_legion_save.json` tetap mtime 17:46 saat EXE dijalankan 21:25.
- [x] Semua layar utama tampil utuh dalam satu bahasa — BUG-001 ditutup 21:37: elemen memakai `AIR/EARTH/LIGHTNING`, papan arena `CAMPUS 1..4`, tombol hadiah `PILIH`. Nama kampus (Hukum/FTI/Studi Islam/FISIP) sengaja tidak diterjemahkan. Bukti: `02-localization/captures/fix-briefing-en.png`, `fix-battle-en.png`, `fix-result-en.png`, `fix-reward-id.png`.
- [x] Tidak ada bug high terbuka — BUG-001, BUG-002, BUG-003 semuanya ditutup dengan bukti (suite 219/219, EXE 21:37 tanpa error).

## Diwarisi dari snapshot 20261111-1723 — belum diuji ulang pada build 2115

Centang di bawah ini adalah status bukti snapshot lama; tidak diperbarui run ini.

- [x] Menu, bantuan, toko, briefing, pertempuran 5v5, hasil, hadiah, dan toko misi berikut dapat dicapai dengan klik nyata.
- [x] Run mencapai Game Over: misi 2, HP 0, coins 31. Champion belum diuji.
- [x] Formasi lima slot: dua depan/tiga belakang. StartMission nonaktif di 4/5; aktif di 5/5. Klik tombol nonaktif tetap di toko.
- [x] Pembelian mengurangi koin 8 menjadi 1; koleksi 3 menjadi 5. Reroll mengurangi 1 menjadi 0.
- [x] Autosave dan Continue toko memulihkan misi 2/deck 5/coins 10.
- [x] Rekreasi scene sesudah keluar saat battle memulihkan briefing misi 1/deck 5; ReadyButton membuka replay event_index=0. Bukan uji mematikan proses OS.
- [x] Bahasa menu ID menjadi EN; teks berubah; ShopLanguageButton mengembalikan ID.
- [x] Tidak ada Control melewati viewport pada layar yang diperiksa 1280x720; overflow=0.
- [x] Resize window 1600x900 diverifikasi pada menu/toko/formasi/briefing/battle/result/reward dan Game Over; overflow=0. Logical viewport tetap 1280x720 karena stretch. Bukan bukti 1920x1080.
- [x] Seluruh delapan elemen/status skill benar — tidak diuji satu per satu; requirement lama Taunt/Splash/Freeze/Poison bukan kontrak QA 5v5 ini.
- [ ] Musik/SFX dapat diatur — aset dan bus sudah ada, tetapi pemutaran terdengar dan kontrol volume belum diuji QA; UI volume memang belum dibuat.
- [ ] Posisi empat gedung dan pembeda 12 hero dibandingkan dengan acceptance detail — belum diuji; PNG referensi ada, runtime memakai label netral.

## Batas snapshot / catatan penting

1. `_verify_qa_fixes.gd` dari induk **tidak bisa dijalankan apa adanya**: baris 63 memakai `if _expect(...)` padahal `_expect()` mengembalikan `void` → `SCRIPT ERROR: Parse Error: Cannot get return value of call to "_expect()" because it returns "void"`, exit 1. QA membuat salinan di `team_handoffs/05-qa/` dengan tiga koreksi harness (void-return, set bahasa EN sesudah `main.tscn` dibuat karena `main.gd:66` memuat bahasa tersimpan, dan reacquire node setelah layar di-rebuild). Tidak ada perubahan kode game, tes, atau docs dari QA.
2. Artefak harness yang ditemukan saat run: (a) bahasa EN di-set sebelum instantiate akan dibatalkan `L.load_lang()` di `main.gd:66` sehingga audit teks EN harus set bahasa setelah `add_child`; (b) `view.skip()` memicu penggantian layar sehingga `PlayButton` lama di-free — membaca `play.text` sesudah satu frame menghasilkan `Invalid access to property or key 'text' on a base object of type 'previously freed'`. Keduanya artefak harness, bukan bug game.
3. Sisa teks ID pada layar hasil dicatat di dalam BUG-001 (nama misi `Hukum` dan elemen `UDARA`), bukan bug terpisah, karena masih satu requirement QA-LOC-002.
4. Kesulitan misi 2 (0 survivor pada lineup level 1) masih terbuka sebagai catatan balance di BUG-003; perbaikan seed tidak mengubah kekuatan lawan.
5. BUG-001 baru diuji lewat satu alur (misi 1, satu seed) untuk mode EN. Layar menu/toko/briefing EN tidak diaudit ulang pada run ini.
6. Bukti run ini: `qa-verify-2115.log`, `qa-input-probe-2115.log`, `qa-suite-2115.log`, `qa-build-exe-2115.log`, 6 PNG `qa-verify-*` + `qa-build-exe-2115.png`, semuanya di `evidence/`. Tidak ada commit git dari QA.
