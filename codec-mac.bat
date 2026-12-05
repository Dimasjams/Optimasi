@echo off
setlocal enabledelayedexpansion
REM Pasang codec video/gambar agar Windows bisa memutar format seperti macOS:
REM H.264 (bawaan), HEVC/H.265, AV1, VP9, MPEG-2, HEIC/HEIF, RAW kamera, ProRes (via K-Lite + FFmpeg).
REM Klik kanan > Run as administrator. Semua dari Microsoft Store / winget resmi.
REM Tampilan: progress bar, versi, penerbit, URL unduhan, folder unduh, folder pasang, durasi, ringkasan.
set "NAMA=codec-mac"
set "LOG=%~dp0log-perubahan.txt"
set "TOTAL=9"
set "LEBAR=30"
set "UNDUH=%TEMP%\WinGet"
set "STORE=C:\Program Files\WindowsApps"
set /a N=0, JOK=0, JADA=0, JGAGAL=0

REM --- warna ANSI (Windows 10/11) ---
for /f %%a in ('echo prompt $E^| cmd') do set "E=%%a"
set "C0=%E%[0m"
set "CB=%E%[1m"
set "CJ=%E%[96m"
set "CH=%E%[92m"
set "CK=%E%[93m"
set "CM=%E%[91m"
set "CA=%E%[90m"
title %NAMA% - persiapan

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo %CM%Jalankan file ini sebagai Administrator ^(klik kanan ^> Run as administrator^).%C0%
    pause
    exit /b 1
)

where winget >nul 2>&1
if %errorlevel% neq 0 (
    echo %CM%winget tidak ditemukan. Pasang "App Installer" dari Microsoft Store dulu.%C0%
    pause
    exit /b 1
)

for /f "tokens=*" %%v in ('winget --version') do set "WGV=%%v"
for /f "tokens=*" %%v in ('ver') do set "WINV=%%v"
call :jam TMULAI

call :garis
echo  %CB%%CJ%PEMASANG CODEC ALA MAC%C0%   %CA%%date% %time%%C0%
call :garis
echo  Windows          : %WINV%
echo  winget           : %WGV%
echo  Komputer / user  : %COMPUTERNAME% / %USERNAME%
echo  Jumlah paket     : %TOTAL%
echo.
echo  %CB%Ke mana file pergi?%C0%
echo  Unduhan winget   : %UNDUH%\^<ID^>.^<versi^>   %CA%^(file installer sementara^)%C0%
echo  Unduhan Store    : dikelola Microsoft Store   %CA%^(Delivery Optimization^)%C0%
echo  Codec Store      : %STORE%   %CA%^(folder terkunci sistem^)%C0%
echo  K-Lite           : C:\Program Files ^(x86^)\K-Lite Codec Pack
echo  FFmpeg           : %LOCALAPPDATA%\Microsoft\WinGet\Packages\Gyan.FFmpeg_*
echo  Log              : %LOG%
call :garis

call :log "============================================="
call :log "%date% %time%  -  %NAMA%.bat"
call :log "============================================="
call :log "[PROSES]" >nul

REM          deskripsi                                       ID paket                             sumber   cek-appx                          lokasi pasang                                   fungsi
call :pasang "HEVC / H.265"                                  9NMZLZ57R3T7                         msstore  Microsoft.HEVCVideoExtension      "%STORE%"                                       "Video iPhone/kamera modern (.mov .mp4 .mkv) - berbayar di Store bila belum ada"
call :pasang "AV1 Video"                                     9MVZQVXJBQ9V                         msstore  Microsoft.AV1VideoExtension       "%STORE%"                                       "Video AV1 (YouTube, Netflix, rekaman baru)"
call :pasang "VP9 Video"                                     9N4D0MSMP0PT                         msstore  Microsoft.VP9VideoExtensions      "%STORE%"                                       "Video WebM / YouTube"
call :pasang "Web Media"                                     9N5TDP8VCMHS                         msstore  Microsoft.WebMediaExtensions      "%STORE%"                                       "Ogg, Vorbis, Theora"
call :pasang "MPEG-2 Video"                                  9N95Q1ZZPMH4                         msstore  Microsoft.MPEG2VideoExtension     "%STORE%"                                       "DVD, .mpg, .ts siaran TV"
call :pasang "HEIF / HEIC"                                   9PMMSR1CGPWG                         msstore  Microsoft.HEIFImageExtension      "%STORE%"                                       "Foto iPhone (.heic)"
call :pasang "RAW kamera"                                    9NCTDW2W1BH8                         msstore  Microsoft.RawImageExtension       "%STORE%"                                       "Foto RAW .CR2 .NEF .ARW .DNG"
call :pasang "K-Lite Codec Pack Standard"                    CodecGuide.K-LiteCodecPack.Standard  winget   -                                 "C:\Program Files (x86)\K-Lite Codec Pack"     "Putar ProRes, MKV, FLAC, dll + MPC-HC player"
call :pasang "FFmpeg"                                        Gyan.FFmpeg                          winget   -                                 "%LOCALAPPDATA%\Microsoft\WinGet\Packages"     "Konversi/encode ProRes, HEVC lewat command line"

call :jam TSELESAI
set /a TDUR=TSELESAI-TMULAI
if !TDUR! lss 0 set /a TDUR+=86400
set /a TMNT=TDUR/60, TDTK=TDUR%%60
set "N=%TOTAL%"
call :bar
title %NAMA% - selesai
echo.
call :garis
echo  %CB%RINGKASAN%C0%   !BAR! 100%%
call :garis
echo  %CH%Baru dipasang   : !JOK!%C0%
echo  %CJ%Sudah ada       : !JADA!%C0%
echo  %CM%Gagal           : !JGAGAL!%C0%
echo  Total waktu     : !TMNT! menit !TDTK! detik
echo  Sisa unduhan    : %UNDUH%   %CA%^(boleh dihapus untuk hemat ruang^)%C0%
echo  Log lengkap     : %LOG%
call :garis
call :log "Ringkasan: baru !JOK!, sudah ada !JADA!, gagal !JGAGAL!, waktu !TMNT!m !TDTK!d" >nul
call :log "Catatan: tutup lalu buka lagi aplikasi Media Player/Foto agar codec baru terbaca."
echo.
pause
exit /b 0

REM ================= fungsi =================

:pasang
REM %1 deskripsi  %2 ID  %3 sumber  %4 nama appx (- = cek lewat winget)  %5 lokasi pasang  %6 fungsi
set "DESK=%~1"
set "PID=%~2"
set "SRC=%~3"
set "APPX=%~4"
set "LOKASI=%~5"
set "FUNGSI=%~6"
set /a N+=1, PCT=N*100/TOTAL
call :bar
title [!N!/%TOTAL%] !PCT!%%  !DESK!
echo.
echo  %CB%[!N!/%TOTAL%]%C0% !BAR! %CB%!PCT!%%%C0%
echo  %CB%%CJ%!DESK!%C0%
echo  Fungsi       : !FUNGSI!
echo  ID paket     : !PID!
if /i "!SRC!"=="msstore" (echo  Sumber       : Microsoft Store) else (echo  Sumber       : repositori winget resmi)
echo  %CA%Mengambil info paket...%C0%
call :info
echo  Versi        : !V_VER!
echo  Penerbit     : !V_PUB!
if defined V_TIPE echo  Tipe install : !V_TIPE!
if defined V_URL echo  URL unduhan  : !V_URL!
if /i "!SRC!"=="msstore" (echo  Unduh ke     : dikelola Microsoft Store) else (echo  Unduh ke     : %UNDUH%\!PID!.!V_VER!)
echo  Pasang ke    : !LOKASI!

call :cek
if "!ADA!"=="1" goto :pasang_ada

call :jam T0
echo  %CK%Status       : mengunduh + memasang ^(progress winget di bawah^)...%C0%
echo  %CA%-----------------------------------------------------------%C0%
winget install --id !PID! -e -s !SRC! --silent --accept-package-agreements --accept-source-agreements
set "RC=!errorlevel!"
echo  %CA%-----------------------------------------------------------%C0%
call :jam T1
set /a DUR=T1-T0
if !DUR! lss 0 set /a DUR+=86400
if "!RC!"=="0" goto :pasang_ok
set /a JGAGAL+=1
echo  %CM%Status       : GAGAL ^(kode !RC!^) setelah !DUR! detik%C0%
if /i "!PID!"=="9NMZLZ57R3T7" echo  %CK%Saran        : HEVC berbayar - beli di Microsoft Store lalu jalankan ulang file ini.%C0%
call :log "  [GAGAL] !DESK!  ^(kode !RC!^)" >nul
exit /b

:pasang_ok
set /a JOK+=1
echo  %CH%Status       : BERHASIL dipasang dalam !DUR! detik%C0%
call :log "  [OK]    !DESK!  v!V_VER!  -^> !LOKASI!" >nul
exit /b

:pasang_ada
set /a JADA+=1
echo  %CJ%Status       : SUDAH TERPASANG - dilewati%C0%
call :log "  [ADA]   !DESK!" >nul
exit /b

:info
REM Baca versi, penerbit, tipe installer dan URL dari "winget show".
set "V_VER=-"
set "V_PUB=-"
set "V_TIPE="
set "V_URL="
for /f "tokens=1,* delims=:" %%A in ('winget show --id !PID! -e -s !SRC! --accept-source-agreements 2^>nul') do (
    for /f "tokens=*" %%K in ("%%A") do (
        if "%%K"=="Version" for /f "tokens=*" %%X in ("%%B") do set "V_VER=%%X"
        if "%%K"=="Publisher" for /f "tokens=*" %%X in ("%%B") do set "V_PUB=%%X"
        if "%%K"=="Installer Type" for /f "tokens=*" %%X in ("%%B") do set "V_TIPE=%%X"
        if "%%K"=="Installer Url" for /f "tokens=*" %%X in ("%%B") do set "V_URL=%%X"
    )
)
exit /b

:cek
REM Codec Store dicek lewat Get-AppxPackage, aplikasi biasa lewat "winget list".
set "ADA=0"
if "!APPX!"=="-" (
    winget list --id !PID! -e --accept-source-agreements >nul 2>&1
) else (
    powershell -NoProfile -Command "if (Get-AppxPackage !APPX!*) {exit 0} else {exit 1}" >nul 2>&1
)
if !errorlevel! equ 0 set "ADA=1"
exit /b

:bar
REM Progress bar berwarna: hijau = selesai, abu = sisa.
set /a ISI=N*LEBAR/TOTAL, SISA=LEBAR-ISI
set "S1="
set "S2="
for /l %%i in (1,1,!ISI!) do set "S1=!S1! "
for /l %%i in (1,1,!SISA!) do set "S2=!S2! "
set "BAR=%E%[42m!S1!%E%[100m!S2!%E%[0m"
exit /b

:jam
for /f "tokens=1-3 delims=:.," %%a in ("%time: =0%") do set /a "%~1=(1%%a-100)*3600+(1%%b-100)*60+(1%%c-100)"
exit /b

:garis
echo %CA%==================================================================%C0%
exit /b

:log
echo.%~1
>>"%LOG%" echo.%~1
exit /b
