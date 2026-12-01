# Peta Kampus ala UNISKA (HD / 4K)

Peta isometrik kampus bergaya UNISKA Banjarmasin: gedung kuliah berkeliling
beratap genteng merah, halaman tengah dengan lapangan dan parkiran motor,
masjid berkubah hijau di pojok barat daya, jalan raya, permukiman, dan sungai.
Gambar tanpa teks; label misi dipasang di Godot supaya ikut bahasa.

| Berkas | Ukuran | Dipakai di |
|---|---|---|
| `assets/campus/uniska_campus_map.png` | 3840x1600 | layar PETA KAMPUS (`scripts/campus_map_view.gd`) |
| `team_handoffs/01-campus/map-render/uniska_campus_map_uhd.png` | 3840x2160 | poster / wallpaper / promo (tidak masuk build) |
| `team_handoffs/01-campus/map-render/render_campus.py` | - | render ulang (Python 3 + Pillow + numpy) |
| `team_handoffs/01-campus/map-render/anchors.json` | - | posisi pin misi, ternormalisasi |

## Render ulang

    python3 render_campus.py uniska_campus_map.png 3840 1600 2 anchors.json
    python3 render_campus.py uniska_campus_map_uhd.png 3840 2160 2 anchors_uhd.json 150

Argumen: `OUT W H SUPERSAMPLE [anchors.json] [tinggi_fokus_meter]`.
Kalau tata letak gedung diubah, salin angka `anchors.json` ke `ANCHORS`
di `scripts/campus_map_view.gd`.

Lokasi misi -> gedung: Hukum = sayap utara (lobi bergevel), FISIP = sayap barat,
Studi Islam = sayap timur, FTI = sayap selatan, Lapangan Utama = lapangan tengah.

## Gedung arena battle (KAMPUS 1-4)

`arena_buildings.py` merender empat PNG transparan untuk `scripts/arena_campuses.gd`:

| Sisi | File | Isi |
|---|---|---|
| utara (KAMPUS 1) | `assets/campus/arena_north.png` | sayap kuliah + lobi bergevel hijau |
| timur (KAMPUS 2) | `assets/campus/arena_east.png` | masjid kubah hijau + menara |
| selatan (KAMPUS 3) | `assets/campus/arena_south.png` | sayap panjang dua lantai |
| barat (KAMPUS 4) | `assets/campus/arena_west.png` | sayap kuliah memanjang ke belakang |

    python3 arena_buildings.py ../../../assets/campus

Bila PNG hilang, arena kembali ke gedung prosedural lama secara otomatis.
