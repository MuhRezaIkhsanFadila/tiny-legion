# Panduan Deploy Situs "Tiny Legion" ke Netlify

Panduan ini untuk pemula. Situsnya statis (HTML/CSS/JS), jadi tidak perlu build. Ada tiga cara deploy: **A** (paling gampang, tanpa instal apa pun), **B** (paling andal, disarankan), dan **C** (otomatis dari GitHub, opsional).

> Ringkasnya: **file game `TinyLegion.exe` (±120 MB) JANGAN ditaruh di Netlify.** Unggah ke **GitHub Releases**, lalu arahkan tombol download ke sana. Alasannya ada di bagian [Batas & biaya](#7-batas--biaya-fakta-riset).

---

## 1. Struktur folder akhir

```
C:\Users\User\Downloads\tiny-legion\
├── project.godot
├── netlify.toml            <- dari folder deploy/, taruh DI SINI (root proyek)
├── deploy-netlify.bat      <- opsional, dari folder deploy/, taruh di root proyek
├── dist\
│   └── TinyLegion.exe      <- TIDAK di-deploy ke Netlify; diunggah ke GitHub Releases
└── web\                    <- folder yang dipublikasikan ("publish = web")
    ├── .gdignore           <- file kosong, wajib (lihat di bawah)
    ├── index.html
    ├── styles.css
    ├── main.js             <- isi DOWNLOAD_URL di sini
    ├── 404.html
    └── assets\
        ├── battle.webp, campus_*.webp, og.jpg, favicon.svg, ...
```

Catatan:

- **`netlify.toml` ada di root proyek, bukan di dalam `web\`.** Isinya `publish = "web"`. Semua path di file ini dihitung dari root proyek. Netlify CLI membaca `netlify.toml` dari root folder proyek, dan deploy Git juga membacanya dari root repo ([CLI get started](https://docs.netlify.com/api-and-cli-guides/cli-guides/get-started-with-cli/), [File-based configuration](https://docs.netlify.com/build/configure-builds/file-based-configuration/)).
- **`.gdignore`**: buat file kosong `web\.gdignore` supaya Godot tidak meng-import gambar situs ke game atau ke hasil export. Caranya dari Command Prompt di root proyek:
  ```bat
  type nul > web\.gdignore
  ```
- Jangan masukkan `TinyLegion.exe` ke dalam `web\` (kecuali memakai opsi cadangan di bagian 5).

---

## 2. Cara A: Netlify Drop (seret & lepas)

Cocok untuk percobaan pertama. Tidak perlu instal apa pun.

1. Pastikan `DOWNLOAD_URL` di `web\main.js` sudah diisi (lihat bagian 5). Kalau masih kosong, tombol hanya menampilkan "sedang disiapkan".
2. Buka **https://app.netlify.com/drop**.
3. Sebaiknya **login/daftar dulu**. Kalau tidak login, situs tetap tayang, tapi URL-nya dilindungi password sementara sampai Anda "claim" situs itu dengan mendaftar ([Get started with Drop](https://docs.netlify.com/start/get-started-with-drop/)).
4. Buka File Explorer, lalu **seret folder `web`** (foldernya, bukan isinya satu per satu) ke kotak Drop.
5. Tunggu sampai muncul URL berakhiran `.netlify.app`. Buka URL itu.
6. **Update berikutnya:** seret lagi folder `web` yang sudah diperbarui. Perubahan langsung tayang ke produksi ([Get started with Drop](https://docs.netlify.com/start/get-started-with-drop/)).

Keterbatasan Cara A:

- **`netlify.toml` di root proyek tidak ikut terunggah**, karena yang diseret hanya `web\`. Akibatnya header keamanan dan cache tidak terpasang. Halaman 404 **tetap jalan**, karena Netlify otomatis memakai `404.html` untuk path yang tidak ada ([Redirect options: custom 404](https://docs.netlify.com/manage/routing/redirects/redirect-options/#custom-404-page-handling)).
- Kalau Anda hanya memakai Cara A dan ingin header tetap terpasang, buat file teks `web\_headers` (tanpa ekstensi) berisi teks di bawah ini. Format `_headers` di folder publish didukung Netlify ([Custom headers](https://docs.netlify.com/manage/routing/headers/)). **Hapus file ini lagi** kalau Anda pindah ke Cara B/C, supaya header tidak dobel dengan `netlify.toml`.
  ```
  /*
    X-Content-Type-Options: nosniff
    Referrer-Policy: strict-origin-when-cross-origin
    X-Frame-Options: DENY
    Content-Security-Policy: frame-ancestors 'none'
    Permissions-Policy: camera=(), microphone=(), geolocation=(), payment=(), usb=()
  /assets/*
    Cache-Control: public, max-age=2592000
  ```
- Dokumentasi Drop: *"Deploys under 50MB work best, and individual files over 10MB may cause your deploy to get stuck. For larger projects, use the Netlify CLI."* ([sumber](https://docs.netlify.com/start/get-started-with-drop/)). Situs tanpa exe ukurannya hanya ratusan KB, jadi aman. Satu alasan lagi untuk tidak menaruh exe 120 MB di sini.

---

## 3. Cara B: Netlify CLI (disarankan)

### 3.1 Instal sekali saja

1. Instal **Node.js versi LTS** dari https://nodejs.org. Netlify CLI butuh Node.js **18.14.0 atau lebih baru** ([CLI get started](https://docs.netlify.com/api-and-cli-guides/cli-guides/get-started-with-cli/)).
2. Tutup lalu buka lagi **Command Prompt**. Cek instalasinya:
   ```bat
   node -v
   npm -v
   ```
3. Instal Netlify CLI:
   ```bat
   npm install -g netlify-cli
   netlify --version
   ```
4. Login. Browser akan terbuka; klik **Authorize**:
   ```bat
   netlify login
   ```

### 3.2 Deploy

Jalankan semua perintah dari **root proyek**:

```bat
cd /d C:\Users\User\Downloads\tiny-legion
```

**Deploy draft** (situs live tidak berubah, Anda dapat URL pratinjau):

```bat
netlify deploy --dir web
```

- Pada deploy pertama, CLI bertanya apakah mau menautkan ke situs yang sudah ada atau membuat situs baru. Pilih **buat proyek baru** (Create & configure a new project), pilih team, lalu isi nama (boleh dikosongkan).
- Setelah itu, CLI menyimpan ID situs di `.netlify\state.json` ([CLI get started](https://docs.netlify.com/api-and-cli-guides/cli-guides/get-started-with-cli/)). Deploy berikutnya otomatis ke situs yang sama.
- `netlify deploy` secara default membuat **draft deploy**. `--prod` mengirim ke produksi, dan `--dir` menentukan folder yang diunggah ([CLI: deploy](https://cli.netlify.com/commands/deploy)).

Buka **Website draft URL** yang muncul, lalu periksa situsnya. Kalau sudah oke, publish ke produksi:

```bat
netlify deploy --dir web --prod
```

**Pakai skrip:** taruh `deploy-netlify.bat` di root proyek, lalu klik dua kali. Skrip ini mengecek apakah CLI sudah terinstal, membuat draft, lalu bertanya apakah mau lanjut ke `--prod`.

> Draft deploy (dan Deploy Preview) **tidak memakai kredit**. Setiap deploy **produksi** memakai **15 kredit** ([How credits work](https://docs.netlify.com/manage/accounts-and-billing/billing/billing-for-credit-based-plans/how-credits-work/)). Jadi cek dulu di draft, lalu `--prod` hanya kalau sudah yakin.

---

## 4. Cara C: lewat GitHub (opsional, deploy otomatis)

Pakai cara ini kalau Anda ingin setiap `git push` otomatis memperbarui situs. Proyek ini **belum** punya git remote, jadi langkahnya:

1. Buat akun GitHub dan repositori baru (misalnya `tiny-legion`).
2. **Sebelum commit**, pastikan file `.gitignore` di root proyek berisi paling tidak:
   ```
   dist/
   *.exe
   .godot/
   .netlify/
   ```
   GitHub menolak push file di atas 100 MB ([About large files on GitHub](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github)). Exe 120 MB tidak boleh masuk ke riwayat git. Unggah exe hanya lewat **Releases** (bagian 5).
3. Hubungkan folder proyek ke repo dan push. Perintahnya akan ditampilkan GitHub setelah repo dibuat (`git init`, `git remote add origin ...`, `git push -u origin main`).
4. Di https://app.netlify.com, pilih **Add new project → Import an existing project → GitHub**, lalu pilih repo tersebut.
5. Netlify membaca `netlify.toml` di root repo (`publish = "web"`, tanpa build command). Biarkan pengaturan build kosong atau sesuai yang terbaca dari file.
6. Klik **Deploy**. Setiap kali Anda push ke branch utama, Netlify membuat deploy produksi baru, dan masing-masing memakai 15 kredit.

Alternatif lain: dari root repo lokal, jalankan `netlify init` ([CLI get started](https://docs.netlify.com/api-and-cli-guides/cli-guides/get-started-with-cli/)).

---

## 5. Memasang file exe & mengisi DOWNLOAD_URL

### Rekomendasi: GitHub Releases

Alasannya: batas per file **di bawah 2 GiB**, dan GitHub menyatakan *"There is no limit on the total size of a release, nor bandwidth usage."* ([About releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases)). Kuota Netlify Anda tetap utuh untuk halaman situs.

1. Login ke GitHub dan buat repositori **public**, misalnya `tiny-legion` (repo yang sama dengan Cara C) atau repo khusus `tiny-legion-releases`. Kalau repo masih kosong, centang **Add a README file** supaya repo punya commit pertama.
2. Di halaman repo, buka **Releases → Draft a new release** (atau **Create a new release**).
3. Isi **Tag** dengan `v1.0.0` (pilih "Create new tag"), dan judul misalnya `Tiny Legion v1.0.0`.
4. Seret `dist\TinyLegion.exe` ke area **Attach binaries**. Tunggu sampai unggahan 120 MB selesai.
5. Klik **Publish release**.
6. Link unduhan langsung ke rilis **terbaru** formatnya ([Linking to releases](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases)):
   ```
   https://github.com/<NAMA-USER>/<NAMA-REPO>/releases/latest/download/TinyLegion.exe
   ```
   Pada rilis berikutnya, **pakai nama file yang sama persis** (`TinyLegion.exe`) supaya link ini tetap mengarah ke versi terbaru.
7. Edit `web\main.js`:
   ```js
   const DOWNLOAD_URL = "https://github.com/NAMA-USER/tiny-legion/releases/latest/download/TinyLegion.exe";
   ```
8. Deploy ulang situs (Cara A/B/C).

### Alternatif

- **itch.io**: gratis dan populer untuk game indie ([itch.io creator FAQ](https://itch.io/docs/creators/faq)). Isi `DOWNLOAD_URL` dengan URL halaman game di itch.io, misalnya `https://NAMA.itch.io/tiny-legion`. Pengunjung akan mengunduh dari halaman itch.io, bukan langsung satu klik.
- **Google Drive**: tidak disarankan. Link "share" mengarah ke halaman pratinjau, bukan unduhan langsung, dan untuk file besar biasanya muncul halaman peringatan tambahan sebelum file bisa diunduh.

### Cadangan: exe langsung di Netlify (tidak disarankan)

Kalau tetap ingin melakukannya: salin exe ke `web\download\TinyLegion.exe`, isi `const DOWNLOAD_URL = "/download/TinyLegion.exe";`, lalu deploy **dengan Cara B (CLI)**, jangan Drop. `netlify.toml` sudah menyiapkan header `Content-Type: application/octet-stream` dan `Content-Disposition: attachment` untuk `/download/*`. Pahami dulu konsekuensi kuotanya di bagian 7.

---

## 6. Mengganti nama subdomain `*.netlify.app`

Nama proyek menentukan URL default. Contohnya, nama `tiny-legion` menghasilkan `https://tiny-legion.netlify.app` ([Customize project name](https://docs.netlify.com/manage/projects/customize-project-name-and-cover-image/)).

1. Buka https://app.netlify.com dan pilih proyek Anda.
2. Di **Project overview**, pilih **Customize → Manage project name and cover image**. Di beberapa tampilan, menu ini ada di **Project configuration → General → Project details → Change project name**.
3. Ketik nama baru, misalnya `tiny-legion` atau `tinylegion-game` kalau yang pertama sudah dipakai orang, lalu simpan.
4. URL lama tidak berlaku lagi. Perbarui link yang sudah Anda bagikan, dan jika `og:url` di `index.html` memakai URL absolut, perbarui juga.

---

## 7. Batas & biaya (fakta riset)

Diperiksa 1 Desember 2026. Angka bisa berubah, jadi cek ulang link sumbernya.

| Fakta | Sumber |
|---|---|
| Paket **Free**: **300 kredit/bulan**, *hard limit*, tanpa opsi beli tambahan (no auto recharge). Paket Free tidak pernah ditagih. | [Credit-based pricing plans](https://docs.netlify.com/manage/accounts-and-billing/billing/billing-for-credit-based-plans/credit-based-pricing-plans/) |
| Bandwidth web: **20 kredit per 1 GB**. Naik dari 10 kredit/GB pada pembaruan harga April 2026. | [Pricing plans](https://docs.netlify.com/manage/accounts-and-billing/billing/billing-for-credit-based-plans/credit-based-pricing-plans/), [Changelog 14 Apr 2026](https://www.netlify.com/changelog/2026-04-14-pricing-updates-april-2026/) |
| Deploy **produksi** = **15 kredit**. Deploy Preview/branch deploy = 0 kredit. Web request = 2 kredit per 10.000 request. | [How credits work](https://docs.netlify.com/manage/accounts-and-billing/billing/billing-for-credit-based-plans/how-credits-work/) |
| Jika kredit habis, **semua** proyek di akun dijeda dan pengunjung melihat halaman *"Site not available"* sampai saldo direset di siklus berikutnya. | [How credits work](https://docs.netlify.com/manage/accounts-and-billing/billing/billing-for-credit-based-plans/how-credits-work/) |
| Netlify Drop: deploy di bawah 50 MB paling lancar; file di atas 10 MB bisa membuat deploy macet; untuk proyek besar gunakan CLI. | [Get started with Drop](https://docs.netlify.com/start/get-started-with-drop/) |
| Batas ukuran per file untuk deploy CLI **tidak didokumentasikan** sebagai angka pasti. Staf Netlify di forum menyarankan file deploy sebaiknya tidak lebih dari 10 MB (Mei 2025). Staf juga menyarankan CLI (bukan drag-and-drop) untuk file 180 MB (Nov 2023). | [Forum: max object size](https://answers.netlify.com/t/what-is-the-maximum-allowed-object-size/145182), [Forum: upload 180 MB](https://answers.netlify.com/t/upload-file-180-mb-not-possible-in-netlify/107024) |
| Kebijakan: Netlify melarang pemakaian sebagai *"general-purpose file storage or distribution"*. Staf (2021) menyatakan file unduhan boleh selama situsnya memang membahas konten tersebut, dan file di atas 5 MB dilayani dari origin, bukan dari cache CDN, sehingga lebih lambat. | [Acceptable Use Policy](https://www.netlify.com/legal/acceptable-use-policy/), [Forum: hosting downloadable content](https://answers.netlify.com/t/hosting-downloadable-content-on-netlify/31295) |
| GitHub Releases: tiap aset di bawah 2 GiB, tanpa batas total ukuran rilis maupun bandwidth. | [About releases](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) |

**Hitungan kasar jika exe ditaruh di Netlify Free:**

- Ukuran exe 125.770.912 byte, sekitar 0,126 GB, sehingga satu unduhan memakan sekitar **2,5 kredit**.
- 300 kredit ÷ 20 kredit/GB = **15 GB per bulan**, atau sekitar **119 unduhan per bulan**. Itu pun dengan asumsi tidak ada deploy produksi dan tidak menghitung trafik halaman.
- Setiap deploy produksi (15 kredit) "memakan" sekitar 6 unduhan.
- Begitu kuota habis, **seluruh situs mati** sampai bulan berikutnya, bukan hanya tombol unduhnya.

Dengan GitHub Releases, situs Netlify hanya melayani beberapa ratus KB per kunjungan, sehingga kuota gratis cukup untuk ribuan kunjungan.

---

## 8. Checklist setelah deploy

- [ ] Halaman utama terbuka di `https://<nama>.netlify.app`, gambar dan favicon tampil, dan font Google termuat (tidak ada error CSP di Console DevTools, F12).
- [ ] **Tombol download** langsung mengunduh `TinyLegion.exe` (sekitar 120 MB). Tombol tidak boleh lagi menampilkan "sedang disiapkan"; kalau masih, berarti `DOWNLOAD_URL` kosong atau belum ikut ter-deploy.
- [ ] Coba buka link unduhan GitHub di jendela **Incognito** untuk memastikan repo publik dan bisa diunduh tanpa login.
- [ ] **404**: buka `https://<nama>.netlify.app/halaman-ngawur`. Yang tampil harus `404.html` milik situs, bukan halaman 404 bawaan Netlify.
- [ ] **Tampilan HP**: buka di ponsel sungguhan, atau di Chrome DevTools pilih *Toggle device toolbar* (Ctrl+Shift+M). Cek menu, teks, dan tombol tidak terpotong. Ingat: exe hanya untuk Windows, jadi pastikan situs memberi tahu hal itu kepada pengguna HP.
- [ ] **Header** (khusus Cara B/C): jalankan di Command Prompt `curl -I https://<nama>.netlify.app/`. Harus ada `x-content-type-options: nosniff`, `referrer-policy`, `x-frame-options: DENY`, dan `permissions-policy`. Untuk `curl -I https://<nama>.netlify.app/assets/og.jpg`, harus ada `cache-control: public, max-age=2592000`.
- [ ] Pratinjau link (og.jpg) saat URL dibagikan ke WhatsApp/Discord.
- [ ] Pada paket berbasis kredit, proyek bisa **private secara default** bila tim Anda mengaktifkannya ([Get started with Drop](https://docs.netlify.com/start/get-started-with-drop/)). Buka situs dari perangkat lain yang tidak login untuk memastikan situs publik.
- [ ] Pantau pemakaian kredit di dashboard Netlify (**Usage & billing**) pada minggu pertama.

---

## 9. Catatan SmartScreen (exe tanpa sertifikat)

`TinyLegion.exe` belum ditandatangani (*code signing*). Saat pemain membukanya, Windows kemungkinan besar menampilkan **"Windows protected your PC"** dan pemain harus klik **More info → Run anyway**. Menurut Microsoft:

- File tanpa tanda tangan memulai dari reputasi nol, **dan reputasi harus dibangun ulang untuk setiap versi baru**. Peringatan baru hilang setelah file punya riwayat unduhan yang cukup. Microsoft tidak menyebut ambang pasti, tetapi prosesnya *"can take several weeks and hundreds of clean installs"*.
- Bahkan file yang sudah ditandatangani pun bisa tetap memunculkan peringatan pada awalnya. Sertifikat EV juga tidak lagi otomatis melewati SmartScreen.
- Di Windows 11, **Smart App Control** (jika aktif) bisa memblokir file tanpa tanda tangan.

Sumber: [Microsoft Learn: SmartScreen reputation](https://learn.microsoft.com/windows/apps/package-and-deploy/smartscreen-reputation)

Saran untuk situs:

- Tulis di dekat tombol download, misalnya: *"Windows mungkin menampilkan peringatan SmartScreen karena game ini belum bersertifikat. Klik **More info → Run anyway**."*
- Cantumkan **hash SHA-256** file supaya pemain bisa memastikan file tidak diubah orang lain. Cara membuatnya di Command Prompt:
  ```bat
  certutil -hashfile dist\TinyLegion.exe SHA256
  ```
- Selalu unduh dari satu sumber resmi (link GitHub Releases yang sama) supaya reputasi file terkumpul di satu tempat.
