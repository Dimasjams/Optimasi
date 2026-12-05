@echo off
setlocal enabledelayedexpansion
REM Buat proxy ProRes 422 Proxy (setengah resolusi) untuk footage berat (mis. Sony H.264 4:2:2 4K)
REM agar preview DaVinci Resolve lancar. Tidak perlu Administrator.
REM Cara pakai : seret folder footage ke file ini, ATAU jalankan lalu tempel path folder.
REM Argumen 2  : folder tujuan proxy (opsional, default D:\Proxy\<nama folder>).
REM Proxy yang sudah ada dilewati, jadi aman dihentikan (Ctrl+C) lalu dilanjutkan lagi.
set "NAMA=proxy-resolve"
set "LOG=%~dp0log-perubahan.txt"
set "LEBAR=30"
set "DAFTAR=%TEMP%\proxy-daftar.txt"
set "INFO=%TEMP%\proxy-info.txt"
REM Format proxy: HEVC = H.265 4:2:0 10-bit via GPU NVENC, di-decode GPU (NVDEC) saat preview di Resolve.
REM               PRORES = ProRes 422 Proxy via CPU (cadangan bila NVENC tidak tersedia).
set "PROXYFMT=HEVC"
set /a PN=0, JOK=0, JADA=0, JGAGAL=0, MBSELESAI=0, MBDIKERJA=0, DTKKERJA=0

REM --- warna ANSI ---
for /f %%a in ('echo prompt $E^| cmd') do set "ESC=%%a"
set "C0=%ESC%[0m"
set "CB=%ESC%[1m"
set "CJ=%ESC%[96m"
set "CH=%ESC%[92m"
set "CK=%ESC%[93m"
set "CM=%ESC%[91m"
set "CA=%ESC%[90m"
title %NAMA% - persiapan

REM --- cari FFmpeg / ffprobe ---
set "FF="
for /f "delims=" %%p in ('where ffmpeg 2^>nul') do if not defined FF set "FF=%%p"
if not defined FF goto :tanpa_ffmpeg
for %%Q in ("%FF%") do set "FP=%%~dpQffprobe.exe"

REM --- folder sumber & tujuan ---
set "SRC=%~1"
if defined SRC goto :ada_src
echo.
echo  %CB%%CJ%Seret folder footage ke jendela ini lalu tekan Enter%C0%
echo  %CA%Contoh: E:\Media\2026\NamaProyek%C0%
set /p "SRC= Folder footage : "
:ada_src
set "SRC=%SRC:"=%"
if "%SRC:~-1%"=="\" set "SRC=%SRC:~0,-1%"
if not exist "%SRC%\" goto :src_salah
for %%d in ("%SRC%") do set "PROJ=%%~nxd"
REM --- encoder: cek NVENC, kalau tidak ada pakai ProRes ---
if /i "%PROXYFMT%"=="HEVC" (
    "%FF%" -hide_banner -v error -f lavfi -i color=black:s=256x256:d=0.1 -c:v hevc_nvenc -f null - >nul 2>&1
    if errorlevel 1 set "PROXYFMT=PRORES"
)
if /i "%PROXYFMT%"=="HEVC" (
    set "ENC=-c:v hevc_nvenc -preset p4 -tune hq -profile:v main10 -pix_fmt p010le -rc vbr -cq 23 -b:v 0 -maxrate 30M -bufsize 60M -g 25 -bf 0 -tag:v hvc1"
    set "FMTNAMA=H.265/HEVC 4:2:0 10-bit via GPU NVENC ^(preview di-decode GPU^)"
    set "DSTROOT=D:\Proxy-HEVC"
    set /a FAKTOR=12
) else (
    set "ENC=-c:v prores_ks -profile:v 0 -vendor apl0 -pix_fmt yuv422p10le"
    set "FMTNAMA=ProRes 422 Proxy via CPU"
    set "DSTROOT=D:\Proxy"
    set /a FAKTOR=45
)
set "DST=%~2"
if not defined DST set "DST=%DSTROOT%\%PROJ%"
set "DST=%DST:"=%"

REM --- daftar file video (folder Proxy dilewati) ---
echo  %CA%Memindai file video...%C0%
powershell -NoProfile -Command "$s=$env:SRC; Get-ChildItem -LiteralPath $s -Recurse -File | Where-Object { $_.Extension -match '^\.(mp4|mov|mxf|mts|m2ts|mkv)$' -and $_.FullName -notlike '*\Proxy\*' } | Sort-Object FullName | ForEach-Object { $_.FullName.Substring($s.Length+1) + '|' + [int][math]::Ceiling($_.Length/1MB) } | Set-Content -Encoding Oem $env:DAFTAR"
set /a PTOT=0, MBTOTAL=0
for /f "usebackq tokens=1,2 delims=|" %%a in ("%DAFTAR%") do set /a PTOT+=1, MBTOTAL+=%%b
if %PTOT% equ 0 goto :tanpa_video
set /a GBTOTAL=MBTOTAL/1024, GBPERKIRA=MBTOTAL*FAKTOR/100/1024+1
set "FREEGB=?"
for /f %%g in ('powershell -NoProfile -Command "try{[int]((Get-PSDrive '%DST:~0,1%' -ErrorAction Stop).Free/1GB)}catch{'?'}"') do set "FREEGB=%%g"
call :jam TMULAI

echo.
call :garis
echo  %CB%%CJ%PEMBUAT PROXY UNTUK DAVINCI RESOLVE%C0%   %CA%%date% %time%%C0%
call :garis
echo  Sumber footage   : %SRC%
echo  Tujuan proxy     : %CB%%DST%%C0%
echo  Jumlah file      : %PTOT%  ^(~%GBTOTAL% GB^)
echo  Format proxy     : %FMTNAMA%
echo                     setengah resolusi ^(4K -^> 1080p^), audio PCM, timecode ikut
echo  Perkiraan ukuran : ~%GBPERKIRA% GB   ^|   Ruang kosong %DST:~0,2% : %FREEGB% GB
echo  FFmpeg           : %FF%
echo  Log              : %LOG%
echo  %CA%Decode 4:2:2 dikerjakan CPU, jadi wajar kalau kipas CPU naik selama proses.%C0%
call :garis
if not "%FREEGB%"=="?" if %FREEGB% lss %GBPERKIRA% echo  %CM%PERINGATAN: ruang kosong %DST:~0,2% kurang dari perkiraan ukuran proxy.%C0%
set "MULAI="
set /p "MULAI= Tekan Enter untuk mulai, atau ketik N untuk batal: "
if /i "%MULAI%"=="N" exit /b 0

call :log "============================================="
call :log "%date% %time%  -  %NAMA%.bat"
call :log "============================================="
>>"%LOG%" echo   Sumber: %SRC%
>>"%LOG%" echo   Tujuan: %DST%

for /f "usebackq tokens=1,2 delims=|" %%a in ("%DAFTAR%") do call :proses "%%a" %%b

REM --- ringkasan ---
call :jam TSELESAI
set /a TDUR=TSELESAI-TMULAI
if !TDUR! lss 0 set /a TDUR+=86400
set /a TMNT=TDUR/60, TDTK=TDUR%%60, PN=PTOT
call :bar
title %NAMA% - selesai
echo.
call :garis
echo  %CB%RINGKASAN%C0%   !PBAR! %CB%100%%%C0%
call :garis
echo  %CH%Proxy baru dibuat : !JOK!%C0%
echo  %CJ%Sudah ada         : !JADA!%C0%
echo  %CM%Gagal             : !JGAGAL!%C0%
echo  Total waktu       : !TMNT! menit !TDTK! detik
echo  Folder proxy      : %DST%
call :garis
echo  %CB%Langkah di DaVinci Resolve:%C0%
echo   1. Media Pool: pilih semua klip, klik kanan ^> Link Proxy Media...
echo   2. Pilih folder: %DST%
echo   3. Menu Playback ^> Proxy Handling ^> Prefer Proxies
echo   %CA%Render/Deliver tetap memakai file 4K asli secara otomatis.%C0%
call :garis
>>"%LOG%" echo Ringkasan: baru !JOK!, sudah ada !JADA!, gagal !JGAGAL!, waktu !TMNT!m !TDTK!d
echo.
pause
exit /b 0

REM ================= fungsi =================

:proses
REM %1 path relatif file, %2 ukuran MB
set "REL=%~1"
set /a MB=%2, PN+=1, PPCT=PN*100/PTOT
set "IN=%SRC%\%~1"
set "OUT=%DST%\%~1"
for %%x in ("!OUT!") do (set "OUTDIR=%%~dpx" & set "OUT=%%~dpnx.mov" & set "FILE=%%~nxx")
call :bar
title [!PN!/!PTOT!] !PPCT!%%  !FILE!
echo.
echo  %CB%[!PN!/!PTOT!]%C0% !PBAR! %CB%!PPCT!%%%C0%  %CK%!FILE!%C0%
echo  Folder       : !REL!
call :probe
echo  Video asli   : !P_W!x!P_H! !P_FPS!fps  !P_CODEC! !P_PROF!  !P_PIX!
echo  Durasi       : !P_DUR! detik   Ukuran : !MB! MB   Timecode : !P_TC!
echo  Proxy ke     : !OUT!

if exist "!OUT!" goto :proses_ada

if not exist "!OUTDIR!" mkdir "!OUTDIR!" >nul 2>&1
set "TCARG="
if not "!P_TC!"=="-" set "TCARG=-timecode !P_TC!"
call :jam T0
echo  %CK%Status       : membuat proxy... ^(frame / fps / waktu / speed di bawah^)%C0%
"%FF%" -hide_banner -v error -stats -y -i "!IN!" -map 0:v:0 -map 0:a? !ENC! -vf "scale=trunc(iw/4)*2:trunc(ih/4)*2" -c:a pcm_s16le -map_metadata 0 !TCARG! -f mov "!OUT!.part"
set "RC=!errorlevel!"
call :jam T1
set /a DUR=T1-T0
if !DUR! lss 0 set /a DUR+=86400
if !DUR! lss 1 set /a DUR=1
if not "!RC!"=="0" goto :proses_gagal
move /y "!OUT!.part" "!OUT!" >nul
set /a JOK+=1, MBSELESAI+=MB, MBDIKERJA+=MB, DTKKERJA+=DUR
for %%z in ("!OUT!") do set "OSZ=%%~zz"
set "OMB=!OSZ:~0,-6!"
if not defined OMB set "OMB=0"
set "SPD=-"
if not "!P_DUR!"=="-" set /a SPD10=P_DUR*10/DUR & set "SPD=!SPD10:~0,-1!.!SPD10:~-1!x"
if "!SPD:~0,1!"=="." set "SPD=0!SPD!"
call :eta
echo  %CH%Status       : BERHASIL dalam !DUR! detik  ^(kecepatan !SPD! realtime, proxy ~!OMB! MB^)%C0%
echo  %CA%Sisa waktu   : sekitar !ETA!%C0%
call :log "  [OK]    !REL!  ^(!DUR! dtk^)" >nul
exit /b

:proses_ada
set /a JADA+=1, MBSELESAI+=MB
echo  %CJ%Status       : proxy SUDAH ADA - dilewati%C0%
call :log "  [ADA]   !REL!" >nul
exit /b

:proses_gagal
set /a JGAGAL+=1, MBSELESAI+=MB
if exist "!OUT!.part" del /f /q "!OUT!.part" >nul 2>&1
echo  %CM%Status       : GAGAL ^(kode !RC!^) - lihat pesan FFmpeg di atas%C0%
call :log "  [GAGAL] !REL!  ^(kode !RC!^)" >nul
exit /b

:probe
REM Ambil info video asli dengan ffprobe.
set "P_CODEC=-" & set "P_PROF=" & set "P_PIX=" & set "P_W=?" & set "P_H=?" & set "P_FPS=?" & set "P_DUR=-" & set "P_TC=-"
"%FP%" -v error -select_streams v:0 -show_entries stream=codec_name,profile,pix_fmt,width,height,r_frame_rate:stream_tags=timecode:format=duration:format_tags=timecode -of default=nw=1 "!IN!" > "%INFO%" 2>nul
for /f "usebackq tokens=1,* delims==" %%k in ("%INFO%") do (
    if "%%k"=="codec_name" set "P_CODEC=%%l"
    if "%%k"=="profile" set "P_PROF=%%l"
    if "%%k"=="pix_fmt" set "P_PIX=%%l"
    if "%%k"=="width" set "P_W=%%l"
    if "%%k"=="height" set "P_H=%%l"
    if "%%k"=="r_frame_rate" for /f "tokens=1,2 delims=/" %%f in ("%%l") do if not "%%g"=="0" set /a P_FPS=%%f/%%g
    if "%%k"=="duration" for /f "tokens=1 delims=." %%d in ("%%l") do set "P_DUR=%%d"
    if "%%k"=="TAG:timecode" set "P_TC=%%l"
)
exit /b

:eta
REM Perkiraan sisa waktu = sisa MB x (detik kerja / MB dikerjakan).
set "ETA=-"
if !MBDIKERJA! leq 0 exit /b
set /a SISAMB=MBTOTAL-MBSELESAI
if !SISAMB! lss 0 set /a SISAMB=0
set /a ETADTK=SISAMB*DTKKERJA/MBDIKERJA, ETAM=ETADTK/60, ETAS=ETADTK%%60
set "ETA=!ETAM! menit !ETAS! detik"
exit /b

:bar
set /a ISI=PN*LEBAR/PTOT, SISA=LEBAR-ISI
if !SISA! lss 0 set /a SISA=0
set "S1="
set "S2="
for /l %%i in (1,1,!ISI!) do set "S1=!S1! "
for /l %%i in (1,1,!SISA!) do set "S2=!S2! "
set "PBAR=%ESC%[42m!S1!%ESC%[100m!S2!%ESC%[0m"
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

:tanpa_ffmpeg
echo %CM%FFmpeg tidak ditemukan. Jalankan codec-mac.bat dulu untuk memasangnya.%C0%
pause
exit /b 1

:src_salah
echo %CM%Folder tidak ditemukan: %SRC%%C0%
pause
exit /b 1

:tanpa_video
echo %CK%Tidak ada file video ^(mp4/mov/mxf/mts/m2ts/mkv^) di: %SRC%%C0%
pause
exit /b 0
