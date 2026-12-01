@echo off
setlocal
REM ============================================================
REM  deploy-netlify.bat - deploy situs Tiny Legion ke Netlify
REM  Letakkan file ini di root proyek (sejajar folder web\ dan
REM  netlify.toml), lalu klik dua kali atau jalankan dari CMD.
REM ============================================================

REM Pindah ke folder tempat skrip ini berada (= root proyek).
cd /d "%~dp0"

where netlify >nul 2>nul
if errorlevel 1 (
  echo.
  echo [GAGAL] Netlify CLI belum terinstal / tidak ditemukan di PATH.
  echo   1. Instal Node.js LTS dari https://nodejs.org  ^(minimal versi 18.14^)
  echo   2. Buka Command Prompt BARU, lalu jalankan:
  echo        npm install -g netlify-cli
  echo        netlify login
  echo   3. Jalankan skrip ini lagi.
  echo.
  pause
  exit /b 1
)

if not exist "web\index.html" (
  echo.
  echo [GAGAL] web\index.html tidak ditemukan.
  echo Jalankan skrip ini dari root proyek tiny-legion ^(yang berisi folder web\^).
  echo.
  pause
  exit /b 1
)

echo.
echo === Langkah 1: deploy DRAFT (tidak mengubah situs live) ===
echo Jika ditanya, pilih opsi Create ^& configure a new project untuk deploy pertama,
echo atau pilih situs yang sudah ada.
echo.
call netlify deploy --dir web --message "draft dari deploy-netlify.bat"
if errorlevel 1 (
  echo.
  echo [GAGAL] Deploy draft gagal. Baca pesan di atas.
  echo Belum login? Jalankan: netlify login
  echo.
  pause
  exit /b 1
)

echo.
echo Buka "Website draft URL" di atas dan periksa situsnya
echo ^(tombol download, tampilan HP, halaman 404^).
echo.
set "LANJUT="
set /p "LANJUT=Lanjut publish ke PRODUKSI (--prod)? Ketik y lalu Enter [y/N]: "
if /i not "%LANJUT%"=="y" (
  echo Dibatalkan. Situs live tidak berubah.
  pause
  exit /b 0
)

echo.
echo === Langkah 2: deploy PRODUKSI ===
call netlify deploy --dir web --prod --message "produksi dari deploy-netlify.bat"
if errorlevel 1 (
  echo.
  echo [GAGAL] Deploy produksi gagal. Baca pesan di atas.
  pause
  exit /b 1
)

echo.
echo Selesai. Situs live ada di "Production URL" di atas.
pause
endlocal
