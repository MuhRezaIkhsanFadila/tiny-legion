# Skill hero 2.5D — desain, belum implementasi

## Batas
Kode Godot tidak diubah. Preview berdiri sendiri: ../../ui/2026-11-03-hero-skills-3d-preview.html. Efek adalah ilustrasi, bukan simulasi damage/hasil engine. Angka skor demo 14.8/14.5 adalah placeholder visual, bukan hasil hitungan hero terpilih.

## Delapan hero
| Hero | Aturan engine tetap | Arah visual |
|---|---|---|
| Drone / Overclock | Bonus INIT ×0,9, sehingga kontribusi INIT dua kali | Afterimage bertingkat, streak arah gerak, cincin jam tipis |
| Bot / Bulwark | Bonus HP ×0,55 ×0,30 | Cangkang elipsoid dengan rusuk, jangkar lantai |
| Sniper / Marksman | Bonus ATK ×1,8 ×0,35 hanya vs Power | Laras, tracer, retikel di target; bonus kondisional harus diberi status aktif/nonaktif |
| Blade / Cleave | Skor ×1,18 | Pita tebasan dengan dua tepi, percikan ujung, gores lantai |
| Guard / Fortress | Keunggulan tipe lawan dibatasi ×1,10 | Tiga pelat pertahanan berlapis; jangan mengklaim blok damage nyata |
| Artillery / Barrage | Tambahan range ×2, bukan penggandaan seluruh skor | Tiga shell parabola dan impact elips pada target |
| Titan / Unbreakable | Modifier kerugian tipe menjadi ×1 | Kolom aura, shockwave lantai, orbit puing |
| Bomber / Demolition | Kurangi kontribusi HP 10%, lalu skor ×1,15 | Bola api bergradasi, puing berukuran menurut kedalaman, bekas lantai |

## Struktur minimum di Godot kelak
- BattleStage: arena, platform, posisi aktor dan satu timeline.
- HeroArt: siluet/pose, tanpa mutasi gameplay.
- BattleFx: VFX depan aktor, z_index 20, mouse_filter IGNORE.
- Gunakan anchor laras/kaki/target aktual, bukan jarak tetap 240 px.
- Gunakan arah normalized(target-source), bukan tanda facing yang berbeda antar skill.
- Warna hero mengikuti HeroArt.LOOKS; warna sisi dipakai sebagai outline/label, bukan menenggelamkan tubuh lawan.
- Status bonus kondisional datang dari hasil engine, bukan ditebak dari animasi.
- Tidak perlu Node3D, mesh, shader baru, sistem partikel umum, atau framework baru.

## Tokens
Warna dasar #060a0e, lantai #16262f, garis #2b4753, teks #edf4f5, muted #93a5aa; side player #4fd1c5, enemy #e77c78, emphasis #f2be5c. Spasi 4/8/12/16/24 px. Label 11–13 px, skor 22–24 px. Label memakai plat gelap dan tidak boleh menimpa kepala.

## Timeline
Preview standalone: intro 0,55 s, cast 1,15 s, settle 0,60 s. Ini demonstrasi satu hero, BUKAN pengganti timeline duel Godot 3,50 s. Integrasi mempertahankan durasi game sampai diuji. Sediakan skip, reduced motion dan tanpa screen flash berulang.

## Acceptance
1. Delapan hero dapat dipilih, efek berbeda berdasarkan bentuk, bukan warna saja.
2. Capture cast, impact, settle tiap hero; aktif/nonaktif Marksman/Unbreakable/Fortress diuji.
3. Sumber/target efek mengikuti posisi aktor pada semua ukuran viewport.
4. Identitas stage tetap sama sepanjang reveal; FINAL selalu terlihat meski tujuh baris.
5. Tidak ada overflow layar/logical viewport, klik tetap berfungsi, suite penuh lulus, save pemain tidak berubah oleh automation.
6. Preview bukan implementasi. Integrasi menunggu izin mengubah kode.
