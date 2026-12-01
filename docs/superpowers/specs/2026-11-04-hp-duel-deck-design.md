# Tiny Legion v3 — duel berbasis HP, skill aktif, deck ala Magic Chess

Status: pengguna memilih **tim 5 lawan 5 otomatis**, bukan duel 1 lawan 1. Mockup V3 sudah direvisi dan diuji sebagai preview; **menunggu persetujuan desain sebelum implementasi runtime**. Kode Godot tidak berubah. Menggantikan duel skor instan v2.

## Koreksi lingkup setelah pilihan pengguna
- Kelima hero tiap tim tampil bersama di arena; setiap unit punya HP, energy, target dan status sendiri.
- Dua slot depan melindungi tiga slot belakang. Target normal memprioritaskan unit depan hidup; skill tertentu boleh menyerang belakang.
- Pemenang baru diumumkan ketika seluruh unit satu tim KO. Batas aksi tim mencegah pertarungan tanpa akhir; saat batas tercapai gunakan persentase total HP tersisa.
- API simulasi akhir menerima dua array lineup, bukan satu kartu per sisi. Event menyertakan UID pelaku dan target serta delta HP/perisai/energy.
- Sinergi menghitung identitas hero berbeda per tipe; salinan hero yang sama tidak menggandakan hitungan.
- Angka HP/ATK dalam mockup adalah ilustrasi desain, belum balance final dan bukan hasil engine.
- Kontrak di bawah dikoreksi ke array tim 5v5. Preview menampilkan 10 unit dan roster yang sesuai. Combat preview adalah ilustrasi draft, bukan output engine.

## Masalah v2
- Hasil ronde langsung diketahui dari satu skor; tidak ada pertarungan.
- Skill hanya pengali skor; pemain tidak pernah melihat skill bekerja.
- Deck = daftar lima kartu tanpa ekonomi, duplikat, atau sinergi.
- Semua layar memakai panel gelap yang sama; tidak ada hierarki visual.

## Aturan inti v3

### 1. HP dan pertarungan bertahap
- Setiap hero punya HP maksimum: `30 + hp * 6`, dikali level (×1,0 / ×1,25 / ×1,5) dan bonus sinergi.
- Duel disimulasikan penuh oleh engine sebelum ditampilkan, tetapi UI memutar hasilnya per kejadian: serangan, skill, damage-over-time, perisai, KO. Pemain tidak melihat pemenang sampai HP salah satu pihak 0.
- Urutan aksi memakai action gauge: tiap tick `gauge += init`; yang mencapai 100 bertindak. Init tinggi = lebih sering menyerang.
- Damage = `atk * tipe * variasi(0,9–1,1)`, dibulatkan. Tipe tetap POWER > SPEED > TECHNIQUE > POWER dengan ×1,25 / ×0,75.
- Batas 60 aksi; jika tercapai, pemenang = HP tersisa (persen) lebih tinggi. Seri hanya jika keduanya 0 di aksi yang sama.
- Kejadian (event) berbentuk: `{t, actor, kind, damage, hp, energy, text}` dengan `kind` di `attack|skill|dot|shield|heal|ko`.

### 2. Skill aktif (energy 100)
Energy +25 per aksi sendiri, +10 saat menerima damage. Skill otomatis menyala saat penuh.

| Hero | Skill | Efek nyata |
|---|---|---|
| Drone | Overclock | Aksi ganda seketika; gauge +50% |
| Bot | Bulwark | Perisai 35% HP maks selama 3 aksi |
| Sniper | Marksman | Tembakan berikut ×2,2, menembus perisai, +25% lagi vs POWER |
| Blade | Cleave | Serangan ×1,3 + bleed 3 damage selama 3 aksi |
| Guard | Fortress | Damage masuk −40% selama 3 aksi, memantulkan 20% |
| Artillery | Barrage | Dua tembakan tambahan 60% ke target |
| Titan | Unbreakable | Sembuh 25% HP, bersihkan DOT; sekali per duel bertahan di 1 HP |
| Bomber | Demolition | Serangan ×1,4 + bakar 8% HP maks selama 3 aksi |

### 3. Deck ala Magic Chess
- Toko menawarkan 5 unit; beli = salinan masuk koleksi. Biaya sesuai tier.
- Tiga salinan `card_id` + bintang sama otomatis merge: 2★ (+40% HP/ATK), 3★ (+80%). Maksimal 3★.
- Jual unit = kembalikan biaya dasar; unit hasil merge dijual seharga 3× biaya.
- Lineup 5 slot. Slot menentukan baris: 2 depan (target utama), 3 belakang.
- Sinergi dihitung dari tipe unik di lineup:
  - POWER 2: +12% HP · POWER 4: +25% HP
  - SPEED 2: +8 gauge awal · SPEED 4: +16
  - TECHNIQUE 2: +15% ATK · TECHNIQUE 4: +30% ATK
- Ekonomi: menang +6 koin, kalah +3, jual unit, reroll 1 koin. Tidak ada bunga (disederhanakan).

### 4. Alur layar
`MENU → SHOP & LINEUP → BRIEFING (lawan + sinergi) → BATTLE (HP berjalan) → RESULT (KO) → REWARD → misi berikutnya`.

## API kontrak (implementasi)

```gdscript
# scripts/combat_engine.gd (kontrak desain, belum diimplementasikan)
static func max_hp(unit: Dictionary, synergy: Dictionary) -> int
static func simulate(player_team: Array[Dictionary], enemy_team: Array[Dictionary], seed: int) -> Dictionary
# Each team: exactly 5 {uid, card_id, level, stars, slot, hp_bonus, atk_bonus, gauge_bonus}
# slot 0..1 front; slot 2..4 back. Unique UID even for duplicate card_id.
# return: {events:Array[Dictionary], teams:{player:Array,enemy:Array}, winner:StringName, actions:int}
# Event: {index, actor_uid, target_uid, kind, hp_delta, shield_delta, energy_delta,
#         actor_state, target_state, statuses, text}
# UI exposes winner only after replay reaches KO/end condition.

# scripts/synergy.gd
static func compute(lineup: Array) -> Dictionary
# return: {counts:{power,speed,technique}, tiers:{...}, hp_bonus, atk_bonus, gauge_bonus, labels:Array[String]}
```

Engine harus deterministik untuk seed sama dan tidak menyentuh UI. UI hanya memutar `events`.

## Token visual v3
| Peran | Nilai |
|---|---|
| Latar | gradasi `#070d14 → #0d1a24`, garis horizon `#1d3a47` |
| Panel | `#101d27` dengan border `#26414e`, sudut 10 px |
| Aksen pemain | `#4fd1c5` |
| Aksen lawan | `#e77c78` |
| Aksen hadiah/skill | `#f2be5c` |
| Teks | `#eef6f7`, muted `#8fa3aa` |
| HP tinggi / sedang / rendah | `#70d69b` / `#f2be5c` / `#e77c78` |
| Bintang | `#ffd166` |
| Spasi | 4/8/12/16/24/32 |
| Tipografi | judul 26–30 px, angka HP 22 px, label 11–13 px, body 13–14 px |

Aturan visual: setiap kartu punya pita tipe berwarna, potret besar, bintang di header, dan stat sebagai chip. Battle memakai dua roster lima unit mengapit arena 10 siluet (2 depan/3 belakang), HP bar, log aksi, serta putar/jeda/ulang/kecepatan/lewati di bawah. Tidak ada layar yang hanya deretan teks.

## Pemetaan node Godot
| Elemen | Node |
|---|---|
| Latar gradasi | `Control._draw()` + `draw_rect` bertingkat |
| Panel | `PanelContainer` + `StyleBoxFlat` (border, radius, shadow) |
| Kartu unit | `CardDuelView` diperluas: pita tipe, bintang, chip stat |
| Bar HP | `Control` kustom `HpBar` (draw), animasi `tween` nilai |
| Log aksi | `VBoxContainer` di `ScrollContainer`, maks 6 baris terakhir |
| Sinergi | `HBoxContainer` chip, aktif = border terang |
| Tombol utama | `Button` dengan stylebox terisi aksen, min 44 px |

## Kriteria terima
1. Duel tidak menampilkan pemenang sebelum HP 0; event terlihat satu per satu, `LEWATI` mempercepat.
2. Delapan skill punya efek mekanis berbeda dan muncul di log + VFX arena.
3. Merge 3 salinan bekerja, bintang tampil di kartu dan stat naik.
4. Sinergi menghitung tipe unik dan bonusnya benar; chip menampilkan tier aktif.
5. Tidak ada layar overflow pada 1280×720; suite penuh lulus; save pemain tidak berubah.
6. UI memakai token di atas, bukan panel seragam v2.

## Di luar lingkup
Posisi grid penuh seperti Magic Chess (hanya baris depan/belakang), item equipment, interest ekonomi, dan PvP online.
