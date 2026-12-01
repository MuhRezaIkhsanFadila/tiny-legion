# Tiny Legion — skill elemental per hero + arena 4 kampus

Status: **rencana**, belum ada kode diubah. UI/desain layar ditunda sesuai permintaan; dokumen ini hanya menetapkan aturan main, bahasa visual efek, dan urutan kerja.

## 1. Keputusan yang diusulkan

| Hal | Usulan | Alasan |
|---|---|---|
| Elemen | 8 elemen, satu per hero | tiap hero punya identitas efek sendiri, tanpa perlu hero baru |
| Pengaruh gameplay | 1 status ringan per elemen | menambah kedalaman tanpa merusak balance 29 tes engine yang sudah lulus |
| Tampilan 3D | 2.5D diperkuat (kamera, parallax, depth-sort) | aset masih prosedural 2D; hasil "ala 3D" tanpa risiko render 3D penuh |
| Arena | 4 menara kampus mengelilingi arena (utara/timur/selatan/barat) | permintaan Reza; berfungsi sebagai latar berparalaks, bukan gameplay |
| UI | ditunda | sesuai instruksi: "masalah ui design nanti saja dulu" |

## 2. Elemen dan skill

Nama skill lama dipertahankan agar engine, tes, dan save tidak berubah. Elemen menambah **status + bahasa efek**, bukan mengganti mekanik inti.

| Hero | Elemen | Skill (tetap) | Efek inti (sudah ada) | Tambahan elemental |
|---|---|---|---|---|
| Drone | Udara | Overclock | aksi ganda, gauge +50 | Hembus: gauge diri +10, garis angin |
| Bot | Tanah | Bulwark | perisai 35% HP, 3 aksi | Remuk: gauge target −10 |
| Sniper | Petir | Marksman | tembakan ×2,2 menembus perisai | Kejut: target kena −15 gauge |
| Blade | Cahaya | Cleave | serangan ×1,3 + bleed | Kilau: serangan berikut +10% |
| Guard | Logam | Fortress | damage −40%, pantul 20% | Keras: perisai diri +8% HP |
| Artillery | Air | Barrage | 2 tembakan tambahan 60% | Basah: ATK target −8% (2 aksi) |
| Titan | Es | Unbreakable | heal 25%, bersihkan DOT, sekali bertahan 1 HP | Beku: gauge target −20 |
| Bomber | Api | Demolition | serangan ×1,4 + burn 8% HP | Bara: burn +1 aksi |

Catatan: semua angka tambahan adalah **usulan awal**; wajib diuji dan disetel lewat tes properti, bukan diklaim balance final.

### Aturan status
- Satu unit hanya bisa punya satu status elemental; status baru menimpa yang lama.
- Durasi 2 aksi milik target, dihitung seperti DOT yang sudah ada.
- Status tidak menumpuk dan tidak bisa mematikan sendiri; hanya DOT yang boleh mematikan.
- Elemen tidak mengubah segitiga POWER > SPEED > TECHNIQUE.

## 3. Tampilan "ala 3D"

Tahap 1 (wajib): 2.5D yang sudah ada dinaikkan.
- Lantai perspektif + garis konvergen, bayangan elips yang mengecil sesuai kedalaman.
- Tiga lapis parallax: depan (partikel), tengah (arena + unit), belakang (4 kampus + langit).
- Kamera maya: dolly-in saat skill, shake saat benturan, hit-stop 60–90 ms, vignette.
- Unit diurutkan berdasarkan `y` (depth-sort) supaya badan depan menutup yang belakang.
- Efek selalu di `z_index` di atas sprite (pelajaran dari V2: `_draw` induk tertutup anak).

Tahap 2 (opsional, hanya jika tahap 1 dinilai kurang): `SubViewport` + `Camera3D` + `Sprite3D` billboard untuk 10 unit, lantai `MeshInstance3D`, kampus sebagai kotak/CSG sederhana, `WorldEnvironment` untuk kabut. Ini menambah biaya render dan tes; jangan dipilih sebelum tahap 1 selesai dan dinilai.

Risiko yang harus dijaga: `gl_compatibility` di mesin Reza; hindari shader berat, `glow` global, dan bayangan real-time.

## 4. VFX per elemen

Semua digambar dengan `draw_*` (tanpa aset), satu fungsi per elemen, dipanggil dari layer FX.

| Elemen | Bentuk | Warna inti |
|---|---|---|
| Petir | garis patah bercabang, inti putih, kilat layar 40 ms | `#ffe066` / putih |
| Air | pita melengkung, cipratan, riak elips di lantai | `#67b7e8` |
| Udara | busur pusaran, garis debu, afterimage | `#9fe8d8` |
| Api | lidah api berlapis, bara naik, distorsi panas | `#e8895a` |
| Tanah | pecahan batu, cincin debu, retakan lantai | `#b08a5a` |
| Logam | percikan gesekan, kilau pelat, garis tajam | `#c9d6dd` |
| Es | kristal segitiga, kabut dingin, retak kaca | `#9fd8ff` |
| Cahaya | berkas lurus, lens flare, cincin terang | `#ffe9b0` |

Kontrak teknis: setiap skill mengembalikan geometri (`source`, `target`, `direction`, `element`) agar bisa diuji tanpa render; tes memverifikasi 8 elemen punya fungsi berbeda, arah benar, dan tidak ada efek di luar panggung.

## 5. Arena 4 kampus

Komposisi (1280×720, arena utama di tengah):
- **Belakang (utara):** siluet Menara Rektorat + gapura, dua lampu sorot.
- **Kiri (barat):** gedung lab / kelas bertingkat.
- **Kanan (timur):** masjid kampus dengan kubah.
- **Depan (selatan):** tribun penonton rendah + pagar; tidak menutupi unit.
- Nama pada papan: `KAMPUS 1–4` (nama resmi menyusul dari Reza; jangan mengarang nama fakultas).
- Semua latar digambar lebih gelap dan kurang kontras dari unit; tidak boleh menyaingi HP bar.
- Parallax bergerak 4–8 px saat kamera dolly; tidak ada animasi yang mengalihkan perhatian dari log aksi.

## 6. Urutan kerja (TDD, tiap tahap harus hijau)

| Tahap | Isi | Tes | Status |
|---|---|---|---|
| E0 | Data elemen per hero (`card_data.gd`) | 8 hero punya elemen valid, tidak ada elemen asing | belum |
| E1 | Status elemental di `combat_engine.gd` | tiap status terpasang, berdurasi, kedaluwarsa, tidak menumpuk; 29 tes lama tetap hijau | belum |
| E2 | Kontrak geometri VFX per elemen | 8 fungsi, arah source→target, batas panggung | belum |
| E3 | Layer FX elemental | frame deterministik tiap skill, tidak ada error render | belum |
| E4 | Latar 4 kampus + parallax + depth-sort | urutan gambar benar, tidak menutupi unit, tidak overflow 720p | belum |
| E5 | Sambung ke alur game | satu pertandingan penuh menang dan kalah | belum |

UI layar (shop/deck/result) **tidak** termasuk urutan ini; dikerjakan setelah Reza meninjau hasil E4.

## 7. Kriteria terima

1. Tiap hero punya elemen dan efek visual yang bisa dibedakan tanpa membaca nama.
2. Status elemental muncul di event replay dan kedaluwarsa tepat waktu.
3. Suite penuh hijau; tidak ada tes lama yang dilonggarkan.
4. Arena menampilkan 4 bangunan kampus dan tidak menutupi 10 unit.
5. Tidak ada `SCRIPT ERROR` saat 8 skill diputar berurutan.
6. Save pemain tidak berubah selama pengujian.

## 8. Pertanyaan yang perlu dijawab Reza

1. Nama resmi 4 kampus UNISKA yang mau ditulis di papan skor?
2. Cukup 2.5D diperkuat, atau lanjut ke 3D penuh (SubViewport + Camera3D)?
3. Setuju elemen dipakai sebagai status ringan, bukan pengganti mekanik skill yang sudah ada?
