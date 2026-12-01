# Pipeline 3D — Tiny Legion

Dokumen kerja untuk alur aset 3D (GLB) di proyek ini: dari unduhan CC0 sampai
tampil di layar menu. Semua angka di bawah diukur dari repo dan dari eksekusi
nyata, bukan perkiraan.

Status: 3 model uji terpasang, dipakai di panggung menu. Suite tes tetap 271/271
lulus setelah integrasi.

---

## 1. Ringkasan alur

| # | Tahap | Alat / berkas | Keluaran |
|---|---|---|---|
| 1 | Sumber | manifest publik `https://gobkit.com/api/free` (CC0 1.0, tanpa API key) | 397 URL GLB gratis |
| 2 | Unduh | `curl` ke `assets/models/` | 3 GLB uji, total 1,6 MB |
| 3 | Impor | Godot `--headless --path . --import` | `.glb.import` + tekstur, 0 error |
| 4 | Normalisasi skala | `2.0 / tinggi_ukur` per model | tinggi ±2 unit, kamera aman |
| 5 | Render / animasi | `SubViewport` + `AnimationPlayer` (`Idle`) | panggung 3D berputar halus |
| 6 | Integrasi | `main.gd` → `MenuStage3D` di panel kanan | tampil hanya di sesi non-headless |

Model uji (semua CC0 1.0, 7 klip: Idle, Walk, Run, Attack, Hit, Special, Death):

| Berkas | Ukuran | Tinggi asli (unit) | Skala ke target 2,0 |
|---|---|---|---|
| `TinToyRobot.glb` | 464 KB | 0,1716 | 11,7x |
| `WeldArmBot.glb` | 509 KB | 0,1569 | 12,8x |
| `TreadTrooperBot.glb` | 521 KB | 0,1863 | 10,7x |

Tinggi asli berada di rentang 0,157–0,186 satuan (skala glTF), jadi seluruh
model butuh pembesaran 10,7–12,8x. Jangan menaruh GLB apa adanya: tanpa
normalisasi, hero setinggi 17 cm di dunia 2 m.

---

## 2. Perintah persis

Semua dijalankan dari akar repo (`C:/Users/User/Downloads/tiny-legion`).

### 2.1 Unduh GLB dari manifest Gobkit

Ambil manifest dulu, lalu ambil URL apa adanya dari array `glbs[]` (jangan
menyusun URL sendiri — manifest menyatakan eksplisit agar URL dipakai verbatim).

```bash
curl -sS https://gobkit.com/api/free -o manifest.json

python -c "import json;print('\n'.join(u for u in json.load(open('manifest.json'))['glbs'] if 'TinToyRobot.glb' in u))"
# -> https://gobkit.com/freebies/human018/TinToyRobot.glb

curl -sS -o assets/models/TinToyRobot.glb   https://gobkit.com/freebies/human018/TinToyRobot.glb
curl -sS -o assets/models/WeldArmBot.glb    https://gobkit.com/freebies/human018/WeldArmBot.glb
curl -sS -o assets/models/TreadTrooperBot.glb https://gobkit.com/freebies/human018/TreadTrooperBot.glb
```

Ketiga URL di atas mengembalikan `HTTP/1.1 200 OK`. Ukuran hasil unduh harus
sama dengan tabel di bagian 1; kalau berbeda, unduhan terpotong.

### 2.2 Impor headless

```bash
"C:/Users/User/Downloads/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --import
```

Hasil yang benar: `.glb.import` dan `*_Texture.png` dibuat untuk tiap berkas,
0 error. Impor ini wajib sebelum `ResourceLoader.exists()` bisa melihat GLB;
tanpa langkah ini tes 3D gagal sebagai "berkas tidak ada".

### 2.3 Jalankan suite tes

```bash
"C:/Users/User/Downloads/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tests/test_runner.gd
```

Keluaran akhir yang diharapkan: `271/271 passed`, termasuk empat tes di
`tests/test_models_3d.gd`.

### 2.4 Render bukti (windowed)

Render butuh layar sungguhan; mode `--headless` tidak punya `Viewport` untuk
dibaca. Harness sementara `_cap_stage.gd` (extends `SceneTree`) menyediakan dua
mode: `probe` (headless, cetak dimensi) dan `capture` (windowed, simpan PNG).

```bash
# probe: ukur tinggi & AABB tiap GLB tanpa GPU
"C:/Users/User/Downloads/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://_cap_stage.gd

# capture: buka main.tscn, tunggu 45 frame, simpan PNG
"C:/Users/User/Downloads/Godot_v4.7.2-stable_win64_console.exe" --path . --script res://_cap_stage.gd -- capture
```

Simpan hasil ke `team_handoffs/05-qa/evidence/`. Bukti yang sudah ada di sana:
`gobkit-lineup.png`, `gobkit-tin-toy-robot.png`, `gobkit-weld-arm-bot.png`,
`gobkit-tread-trooper.png`, `menu-3d.png`.

---

## 3. Jebakan yang sudah ditemukan

| Gejala | Sebab | Perbaikan |
|---|---|---|
| Hero tampak 17 cm, kamera menembus mesh, layar jadi satu warna penuh | Skala milimeter: model glTF 0,157–0,186 unit untuk tinggi 2 m | `model.scale = Vector3.ONE * (2.0 / tinggi)`; skala 10,7–12,8x |
| Tinggi terbaca 142x lebih kecil, kamera berakhir di dalam mesh | `global_transform * mesh.get_aabb()` pada `MeshInstance3D` ber-skin membawa skala skeleton (0,0067 / rel_scale 0,01) | Ukur `mesh_instance.get_aabb().size.y * model.scale.y`, bukan transform global |
| Model sudah ditempel tapi ukuran salah / kamera salah posisi | Pengukuran dilakukan sebelum pohon scene siap | Tunggu 3 frame setelah `add_child`, baru ukur dan pasang kamera |
| Tes headless gagal atau hasil tidak deterministik karena 3D | `SubViewport` butuh GPU; di headless tidak ada hasil render | `main.gd` menambah `MenuStage3D` hanya bila `DisplayServer.get_name() != "headless"`; lima avatar 2D `MenuPortrait0-4` tetap dibuat (tes lama menghitungnya) lalu disembunyikan |
| Panggung 3D terasa sesak / hero terpotong | Panel kanan menu hanya 708x272 px; panggung di dalamnya 660x214 | Kamera `fov 34`, posisi `(0, 1.35, 3.9)`, tiga hero berjarak 1,3 unit mulai `x = -1,3`, `TARGET_HEIGHT 2.1` di panggung dan 2.0 di tes |

Catatan tambahan: `stretch = true` pada `SubViewportContainer` membuat isi
viewport ikut ukuran panel; jangan mengandalkan `viewport.size` sebagai ukuran
tampil sebenarnya.

---

## 4. Menambah hero baru

1. **Taruh berkas** di `assets/models/` dengan nama PascalCase, mis.
   `MyHero.glb`. Jangan ubah nama setelah `.import` dibuat.
2. **Impor**: jalankan perintah 2.2, pastikan 0 error.
3. **Ukur tinggi** dengan mode `probe` harness (2.4) atau `mesh.get_aabb().size.y`.
   Catat angkanya; jangan menebak dari tangkapan layar.
4. **Hitung skala**: `2.0 / tinggi`. Contoh: tinggi 0,1569 → skala 12,75x.
   Di panggung menu konstanta target adalah `TARGET_HEIGHT = 2.1`, di tes 2.0 —
   pakai salah satu secara konsisten, jangan campur dalam satu perbandingan.
5. **Daftarkan di roster**: `scripts/hero3d_roster.gd` memetakan id kartu
   (`scripts/card_data.gd`, 12 kartu) ke berkas GLB lewat medan `file`.
   Isi `file` dengan nama berkas, biarkan `candidate`/`reason` sebagai catatan
   asal model. `has_model()` dan `missing_cards()` akan ikut berubah.
6. **Tambah ke panggung** bila perlu tampil di menu: `MODELS` di
   `scripts/menu_stage_3d.gd`.
7. **Tambah tes** di `tests/test_models_3d.gd`: masukkan nama ke `MODELS`,
   lalu pastikan tiga hal — `ResourceLoader.exists()`, `AnimationPlayer` dengan
   >= 7 klip (termasuk `Idle`, `Attack`, `Death`), dan tinggi setelah skala
   dalam 0,05 dari target. Jalankan suite (2.3) sampai `271/271`.

Aturan pengukuran yang sama berlaku untuk semua hero: AABB dari resource mesh
dikali skala node, setelah node masuk pohon scene.

---

## 5. Batasan saat ini

| Batasan | Dampak |
|---|---|
| Baru 3 model uji | Ketiganya robot generik; belum tentu jadi aset final |
| 9 dari 12 kartu belum punya GLB | `hero3d_roster.gd` menyimpan kandidat Gobkit (belum diunduh); kartu tersebut belum bisa tampil 3D |
| Animasi belum dipakai di pertempuran | Panggung menu hanya memutar klip `Idle`; `Attack`/`Hit`/`Death` belum disambungkan ke layar pertempuran |
| Ukuran build bertambah | `assets/models/` = 1,6 MB; ekspor terakhir (`dist/TinyLegion.exe`, 110 MB, 14 Nov) dibuat sebelum aset 3D masuk, jadi build belum mencerminkan tambahan ini |
| Panggung 3D tidak diuji di headless | Bug render hanya tertangkap lewat harness windowed, bukan suite otomatis |
| Harness render bersifat sementara | `_cap_stage.gd` ditandai "hapus setelah verifikasi"; belum ada pengganti permanen |

---

## 6. Rujukan

| Berkas | Isi |
|---|---|
| `assets/models/README.md` | daftar 3 model uji, ukuran, 7 klip, catatan skala dan AABB |
| `scripts/menu_stage_3d.gd` | panggung `SubViewport` 660x214, kamera, lampu, pemutaran `Idle`, `_model_height()` |
| `scripts/hero3d_roster.gd` | peta id kartu → GLB, `has_model()`, `missing_cards()`, `summary()` |
| `scripts/card_data.gd` | 12 kartu roster (id, tier, hp, atk, range) |
| `tests/test_models_3d.gd` | 4 tes: impor + klip, mesh + AABB, normalisasi skala, README CC0 |
| `main.gd` | gerbang `DisplayServer.get_name() != "headless"`, penyembunyian `MenuPortrait*` |
| `_cap_stage.gd` | harness probe/capture untuk angka dan bukti PNG |
| `team_handoffs/05-qa/evidence/` | bukti render `gobkit-*.png`, `menu-3d.png` |

Lisensi aset: **CC0 1.0** (public domain) menurut manifest
`https://gobkit.com/api/free` — bebas komersial dan pribadi, tanpa atribusi.
Kredit tidak wajib: "Models by Gobkit — https://gobkit.com".

---

## Kalau mau lanjut

| # | Langkah | Ukuran selesai |
|---|---|---|
| 1 | Unduh 9 GLB kandidat dari `hero3d_roster.gd`, isi medan `file`, jalankan impor + suite | `missing_cards()` kosong, 12 kartu punya GLB, `271/271` tetap lulus |
| 2 | Sambungkan klip `Attack`/`Hit`/`Death` ke layar pertempuran lewat `AnimationPlayer`, dengan tes baru di `tests/` | Animasi terlihat saat serangan, ada tes yang mengunci nama klip |
| 3 | Ganti `_cap_stage.gd` dengan skrip render permanen di `tools/` + ekspor ulang Windows, catat delta ukuran build | Satu perintah render terdokumentasi, build baru memuat 1,6 MB aset |
