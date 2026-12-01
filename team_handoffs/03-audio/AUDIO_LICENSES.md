# Lisensi Audio Tiny Legion

Seluruh 18 aset audio di folder ini dibuat sendiri (original) khusus untuk Tiny
Legion. Tidak ada rekaman, sampel, loop, atau komposisi pihak ketiga; tidak ada
generator musik eksternal. Bunyi dihasilkan lewat sintesis Python/numpy
(osilator sinus, saw/triangle aditif berband-limit, noise terfilter, pitch
glide, FM, dan amplop), musik di-encode dengan ffmpeg/libvorbis q=5, efek suara
diekspor sebagai WAV PCM 16-bit 44,1 kHz. Semua file dinormalisasi ke puncak
-4,5 sampai -3,0 dBFS sehingga tidak clipping.

Ketentuan lisensi: karya original milik proyek Tiny Legion; penggunaan,
modifikasi, dan redistribusi bersama build game (termasuk komersial) diizinkan;
atribusi tidak diwajibkan. Karena dibuat sendiri, tidak ada URL sumber maupun
URL lisensi eksternal.

## music_menu

- File: `music/music_menu.ogg`
- Judul asli: Tiny Legion - Menu Pad
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: pad saw 3 suara detune, arpeggio pluck, bass sinus, progresi Am-F-C-G 75 BPM, 4 bar = 12,8 detik; fade tepi 12 ms agar mulai/berakhir di zero crossing; normalisasi -4,0 dBFS; encode OGG Vorbis q=5 stereo 44,1 kHz.
- Distribusi bersama game diizinkan: Ya

## music_battle

- File: `music/music_battle.ogg`
- Judul asli: Tiny Legion - Battle Circuit
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: kick pitch-drop, snare noise bandpass, hi-hat highpass, bass saw 8th, stab akor, motif lead, fill 16th; 124 BPM, 8 bar = 15,48 detik; fade tepi 12 ms; normalisasi -4,0 dBFS; encode OGG Vorbis q=5 stereo 44,1 kHz.
- Distribusi bersama game diizinkan: Ya

## music_result

- File: `music/music_result.ogg`
- Judul asli: Tiny Legion - Warm Resolve
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: pad lowpass hangat, lonceng partial, arpeggio pluck, bass sinus, progresi C-G-Am-F-C 96 BPM, 5 bar = 12,5 detik; ditutup pada tonik; fade tepi 12 ms; normalisasi -4,5 dBFS; encode OGG Vorbis q=5 stereo 44,1 kHz.
- Distribusi bersama game diizinkan: Ya

## ui_confirm

- File: `sfx/ui_confirm.wav`
- Judul asli: Tiny Legion - UI Confirm Chime
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: klik noise highpass 12 ms + dua lonceng E6/A6 berjarak 55 ms; 0,36 detik; normalisasi -3,0 dBFS; fade 3 ms; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## ui_cancel

- File: `sfx/ui_cancel.wav`
- Judul asli: Tiny Legion - UI Cancel Blip
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: sinus + harmonik 2/3 dengan glide eksponensial 880 Hz ke 430 Hz, lowpass 4,2 kHz, klik 6 ms; 0,24 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## ui_error

- File: `sfx/ui_error.wav`
- Judul asli: Tiny Legion - UI Error Buzz
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: saw 110 Hz + sub 55 Hz + detune 1%, lowpass 900 Hz, AM 26 Hz, saturasi ringan; 0,46 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## unit_move

- File: `sfx/unit_move.wav`
- Judul asli: Tiny Legion - Mechanical Step
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: thump chirp 120 ke 70 Hz, servo noise bandpass 240-2600 Hz, tick 2,38 kHz; 0,26 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## attack_melee

- File: `sfx/attack_melee.wav`
- Judul asli: Tiny Legion - Melee Metal Punch
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: thud 150 ke 58 Hz, resonansi inharmonik 523/781/1287/2110/3090 Hz, noise bandpass 1,5-6 kHz, transient 10 ms; 0,40 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## attack_ranged

- File: `sfx/attack_ranged.wav`
- Judul asli: Tiny Legion - Laser Zap
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: chirp 2600 ke 240 Hz dengan FM 90 Hz melemah, harmonik 2/3, ekor noise highpass, saturasi ringan; 0,52 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## ability_taunt

- File: `sfx/ability_taunt.wav`
- Judul asli: Tiny Legion - Taunt Horn Swell
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: saw 55/82,41/110 Hz dengan vibrato 5,2 Hz, noise breath, filter bergerak 420-880 Hz, serangan 0,28 detik; 1,35 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## ability_splash

- File: `sfx/ability_splash.wav`
- Judul asli: Tiny Legion - Splash Burst
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: noise lowpass bergerak 7 kHz ke 360 Hz, burst 400-2500 Hz, thump 160 ke 62 Hz, tiga droplet; 1,05 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## ability_freeze

- File: `sfx/ability_freeze.wav`
- Judul asli: Tiny Legion - Glass Freeze Shimmer
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: enam partial inharmonik 2637-8181 Hz dengan decay/fase berbeda, udara highpass 5,2 kHz, dasar 1318,5 Hz; 1,25 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## ability_poison

- File: `sfx/ability_poison.wav`
- Judul asli: Tiny Legion - Poison Bubble Drone
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: drone 62 Hz dengan wobble 0,7/1,9 Hz, triangle 124 Hz, gurgle lowpass 340 Hz termodulasi, empat gelembung; 1,50 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## unit_hit

- File: `sfx/unit_hit.wav`
- Judul asli: Tiny Legion - Unit Hit
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: thud 160 ke 65 Hz, klik bandpass 1,2-5 kHz 18 ms, resonansi 420 Hz; 0,22 detik; normalisasi -3,22 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## unit_death

- File: `sfx/unit_death.wav`
- Judul asli: Tiny Legion - Power Down Sweep
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: sweep 640 ke 42 Hz dengan harmonik 2/3/5, tremolo melambat 28 ke 7 Hz, noise bandpass, lowpass 2,4 kHz, saturasi ringan; 1,15 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## result_win

- File: `sfx/result_win.wav`
- Judul asli: Tiny Legion - Victory Triad
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: empat lonceng C5-E5-G5-C6 berjarak 100 ms, sparkle highpass 6 kHz; 1,00 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## result_lose

- File: `sfx/result_lose.wav`
- Judul asli: Tiny Legion - Defeat Minor Fall
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: tiga lonceng turun A4-F4-D4 dengan timbre gelap, pad triangle D3 lowpass 700 Hz; 1,15 detik; normalisasi -3,0 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya

## result_draw

- File: `sfx/result_draw.wav`
- Judul asli: Tiny Legion - Neutral Draw Fifths
- Pembuat: Sintesis prosedural (Hermes, Python)
- URL sumber: Tidak ada (dibuat sendiri lewat sintesis; tanpa sampel eksternal)
- Jenis lisensi: ORIGINAL
- URL lisensi: Tidak ada (karya original untuk proyek Tiny Legion)
- Teks atribusi: Tidak diperlukan
- Modifikasi yang dilakukan: Disintesis dari nol: dua lonceng E5 dan B5 (kuint, netral) berjarak 220 ms, noise lowpass 3 kHz; 0,78 detik; normalisasi -3,08 dBFS; WAV PCM16 mono.
- Distribusi bersama game diizinkan: Ya
