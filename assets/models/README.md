# Model 3D uji coba — Gobkit (CC0)

Tiga robot ini diunduh untuk menguji pipeline GLB → Godot, bukan aset final.
Sumber: manifest publik `https://gobkit.com/api/free` (tanpa API key, tanpa login).

| Berkas | Ukuran | Klip animasi |
|---|---|---|
| `TinToyRobot.glb` | 464 KB | Idle, Walk, Run, Attack, Hit, Special, Death |
| `WeldArmBot.glb` | 509 KB | sama (7 klip) |
| `TreadTrooperBot.glb` | 521 KB | sama (7 klip) |

Lisensi: **CC0 1.0** — bebas dipakai komersial maupun pribadi, tanpa atribusi.
Kredit (tidak wajib): "Models by Gobkit — https://gobkit.com".

## Catatan teknis hasil uji

1. Tinggi asli model ±0,16–0,19 satuan (glTF meter), padahal di layar butuh ~2 m.
   Skala yang dipakai: 10,7–12,8× per model, atau `2.0 / tinggi` bila dihitung otomatis.
2. Jangan mengukur tinggi lewat `global_transform * mesh.get_aabb()` pada
   `MeshInstance3D` ber-skin: transform-nya membawa skala skeleton (0,0067) sehingga
   tinggi terbaca 142× lebih kecil dan kamera berakhir di dalam mesh (render jadi
   satu warna penuh).
3. Ukur dari `mesh_instance.get_aabb().size.y * model.scale.y`, tunggu 3 frame
   setelah `add_child`, baru pasang kamera.
