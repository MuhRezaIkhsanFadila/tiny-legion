# Bukti QA

Simpan screenshot, video, dan log di sini. Nama file memakai awalan area dan fase,
misalnya `qa-menu-id.png`, `qa-result-win-en.png`, `qa-windowed-run.log`.

Aturan:

- Screenshot memperlihatkan seluruh jendela game, bukan potongan panel.
- Sebutkan build id dan resolusi di baris test-matrix yang memakai bukti ini.
- Log windowed harus memuat baris `BUILD <id>` seperti pada `qa-windowed-run.log`
  (`BUILD 20261111-1704`).
- Bukti headless disimpan terpisah dan tidak dipakai sebagai bukti tampilan.

File yang ada sekarang berasal dari build `20261111-1704`, tetapi belum
dihubungkan ke satu pun baris `test-matrix.csv`.
