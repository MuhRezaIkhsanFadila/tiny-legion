# Panduan Anggota 1: Membuat Gedung Kampus 3D

## Tujuan

Tugas kamu adalah membuat empat gedung low-poly sederhana yang akan mengelilingi
arena Tiny Legion:

| Posisi | Gedung | Nama file |
|---|---|---|
| Utara | Hukum | `scenes/campus_hukum.tscn` |
| Selatan | FTI | `scenes/campus_fti.tscn` |
| Timur | Studi Islam | `scenes/campus_studi_islam.tscn` |
| Barat | FISIP | `scenes/campus_fisip.tscn` |

Kamu tidak perlu membuat gameplay atau coding. Ketua tim akan memasukkan scene
gedung ke arena utama.

## Aplikasi yang Digunakan

- Godot Engine 4.7.2.
- Aplikasi screenshot bawaan Windows.
- Aplikasi gambar opsional untuk membuat referensi tata letak.

## File yang Boleh Diubah

Kamu hanya boleh mengubah isi folder:

`team_handoffs/01-campus/`

Jangan mengubah `main.gd`, `main.tscn`, `project.godot`, folder `scripts`, atau
folder tugas anggota lain.

## Struktur Scene Wajib

Setiap scene harus memiliki struktur berikut:

```text
CampusBuilding (Node3D)
├── Geometry (Node3D)
│   ├── MainBlock (MeshInstance3D)
│   ├── Roof (MeshInstance3D)
│   ├── Door (MeshInstance3D)
│   └── Windows (Node3D)
├── Sign (Node3D)
│   └── BuildingName (Label3D)
└── Decorations (Node3D)
```

Nama child boleh ditambah, tetapi root harus berupa `Node3D` bernama
`CampusBuilding`.

## Langkah Pengerjaan

### 1. Buka proyek di Godot

1. Jalankan Godot 4.7.2.
2. Import proyek Tiny Legion jika belum terlihat.
3. Pastikan versi editor yang dipakai adalah 4.7.2.

### 2. Buat scene gedung pertama

1. Klik **Scene > New Scene**.
2. Pilih **3D Scene**.
3. Ubah nama root menjadi `CampusBuilding`.
4. Tambahkan `Node3D` bernama `Geometry`.
5. Tambahkan `MeshInstance3D` di dalam `Geometry`.
6. Pada properti `Mesh`, pilih **New BoxMesh**.
7. Atur ukuran BoxMesh sebagai badan gedung.
8. Tambahkan BoxMesh lain untuk atap, pintu, jendela, dan pilar.
9. Tambahkan `Node3D` bernama `Sign`.
10. Tambahkan `Label3D` di dalam `Sign` dan isi nama gedung.
11. Tambahkan `Node3D` bernama `Decorations` untuk pohon atau ornamen sederhana.

### 3. Beri material dan warna

1. Pilih setiap `MeshInstance3D`.
2. Pada **Material Override**, pilih **New StandardMaterial3D**.
3. Atur `Albedo > Color`.
4. Gunakan maksimal 3-5 warna per gedung agar tetap low-poly.
5. Hindari material transparan dan shader rumit.

Saran identitas visual:

- Hukum: biru tua, simetris, dan memiliki pilar.
- FTI: ungu/cyan, modern, dan memiliki antena atau panel teknologi.
- Studi Islam: hijau, memiliki lengkungan atau kubah sederhana.
- FISIP: merah bata, bertingkat, dan memiliki banyak jendela.

### 4. Simpan scene

Simpan sesuai nama yang sudah ditentukan:

```text
team_handoffs/01-campus/scenes/campus_hukum.tscn
team_handoffs/01-campus/scenes/campus_fti.tscn
team_handoffs/01-campus/scenes/campus_studi_islam.tscn
team_handoffs/01-campus/scenes/campus_fisip.tscn
```

### 5. Buat referensi tata letak

Buat gambar `layout-reference.png` yang menunjukkan:

```text
                 HUKUM

       FISIP   [ LAPANGAN ]   STUDI ISLAM

                  FTI
```

Gambar boleh berupa screenshot sederhana atau diagram. Tujuannya agar ketua tim
tidak salah memasang arah gedung.

### 6. Isi manifest

Buka `manifest.csv`, lalu ubah status `NOT_STARTED` menjadi `DONE` setelah scene
selesai. Isi kolom `notes` dengan ciri visual gedung.

Contoh:

```csv
hukum,Hukum,north,scenes/campus_hukum.tscn,DONE,Gedung biru dengan empat pilar
```

## Batasan Teknis

- Jangan memasang script apa pun pada scene.
- Jangan menambahkan `Camera3D` atau `WorldEnvironment`.
- Jangan menambahkan UI berbasis `Control`.
- Jangan menambahkan gameplay collision atau navigation.
- Jangan memakai absolute path seperti `C:\Users\...` di resource.
- Jangan memasukkan file `.godot`, `.ctex`, `.exe`, atau ZIP ke folder hasil.
- Jangan membuat gedung terlalu tinggi atau lebar hingga menutupi lapangan.

## Cara Memeriksa Hasil

Untuk setiap scene:

1. Buka scene di Godot.
2. Pastikan tidak ada error merah di panel Output.
3. Jalankan scene dengan **F6** jika memungkinkan.
4. Putar viewport dan pastikan tidak ada bagian yang melayang.
5. Pastikan papan nama dapat dibaca dari depan.
6. Pastikan root bernama `CampusBuilding`.
7. Pastikan tidak ada script yang terpasang.

## Checklist Sebelum Mengumpulkan

- [ ] `campus_hukum.tscn` tersedia dan dapat dibuka.
- [ ] `campus_fti.tscn` tersedia dan dapat dibuka.
- [ ] `campus_studi_islam.tscn` tersedia dan dapat dibuka.
- [ ] `campus_fisip.tscn` tersedia dan dapat dibuka.
- [ ] Keempat gedung memiliki siluet yang berbeda.
- [ ] Keempat gedung memiliki papan nama.
- [ ] `layout-reference.png` tersedia.
- [ ] Semua baris `manifest.csv` berstatus `DONE`.
- [ ] Tidak ada file proyek utama yang ikut berubah.

## Cara Mengumpulkan

Kirim folder `01-campus` secara lengkap kepada ketua tim. Jangan hanya mengirim
file `.tscn`, karena resource atau material pendukung juga harus ikut terkirim.
