@echo off
setlocal enabledelayedexpansion
REM Optimasi CPU khusus video editing & motion graphics (Resolve, After Effects, Premiere, Blender, C4D).
REM Membuat power plan terpisah "Video Editing" (salinan Balanced) lalu mengaktifkannya:
REM   EPP 0, boost Aggressive, tanpa core parking, HDD tidak tidur, PCIe tanpa hemat daya, PC tidak sleep saat render.
REM Aplikasi editing: tidak di-throttle Windows saat jendelanya di belakang + prioritas Above Normal.
REM Klik kanan > Run as administrator. Untuk membatalkan: jalankan cpu-editing-batal.bat
set "NAMA=cpu-editing"
set "LOG=%~dp0log-perubahan.txt"
set "PLAN=ed17ed17-5d00-4c0d-a11e-000000000001"
set "BAL=381b4222-f694-41f0-9685-ff5bb260df2e"
set "SP=54533251-82be-4824-96c1-47b60b740d00"
set "MAXG=bc5038f7-23e0-4960-96da-33abaf5935ec"
set "MING=893dee8e-2bef-41e0-89c6-b55d0929964c"
set "EPPG=36687f9e-e3a5-4dbf-b1dc-15eb381c6863"
set "BSTG=be337238-0d82-4146-a960-4f3749d470c7"
set "PRKG=0cc5b647-c1df-4637-891a-dec35c318583"
set "SD=0012ee47-9041-4b5d-9b77-535fba8b1442"
set "DISKG=6738e2c4-e8a5-4a42-b16a-e040e769756e"
set "SPCI=501a4d13-42af-4429-9fd1-a8218c268e20"
set "ASPMG=ee12f906-d277-404b-b6da-e5fa1a576df5"
set "SUSB=2a737441-1930-4402-8d77-b2bebba308a3"
set "USBG=48e6b7a6-50f5-4782-a5d4-53bb8f07e226"
set "SSLP=238c9fa8-0aad-41ed-83f4-97be242c8f20"
set "SLPG=29f6c1db-86da-48c5-9fdb-f2b67b1f44da"
set "ADB=C:\Program Files\Adobe"

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Jalankan file ini sebagai Administrator ^(klik kanan ^> Run as administrator^).
    pause
    exit /b 1
)

call :awal
call :log "============================================="
call :log "%date% %time%  -  %NAMA%.bat"
call :log "============================================="
call :log " "
call :log "[SEBELUM]"
call :show

call :log " "
call :log "[PROSES] Power plan Video Editing"
call :maju "Siapkan power plan Video Editing (salinan Balanced)"
powercfg /query %PLAN% >nul 2>&1
if !errorlevel! equ 0 (
    call :log "  [ADA]   Power plan Video Editing sudah ada, dipakai ulang"
) else (
    powercfg /duplicatescheme %BAL% %PLAN% >nul 2>&1
    if !errorlevel! equ 0 (call :log "  [OK]    Power plan Video Editing dibuat") else (call :log "  [GAGAL] Membuat power plan Video Editing")
)
call :langkah "Beri nama plan: Video Editing"                             powercfg /changename %PLAN% "Video Editing" "Performa penuh untuk editing video dan motion graphics"
call :langkah "Batas maksimum CPU = 100 persen"                           powercfg /setacvalueindex %PLAN% %SP% %MAXG% 100
call :langkah "Batas minimum CPU = 50 persen (respon timeline cepat)"     powercfg /setacvalueindex %PLAN% %SP% %MING% 50
call :langkah "EPP = 0 (utamakan performa, clock naik seketika)"          powercfg /setacvalueindex %PLAN% %SP% %EPPG% 0
call :langkah "Boost mode = 2 (Aggressive)"                               powercfg /setacvalueindex %PLAN% %SP% %BSTG% 2
call :langkah "Core parking mati (8 core / 16 thread selalu siap)"        powercfg /setacvalueindex %PLAN% %SP% %PRKG% 100
call :langkah "HDD tidak tidur (media di E: tidak jeda saat scrubbing)"   powercfg /setacvalueindex %PLAN% %SD% %DISKG% 0
call :langkah "PCIe tanpa hemat daya (GPU dan NVMe tanpa jeda bangun)"    powercfg /setacvalueindex %PLAN% %SPCI% %ASPMG% 0
call :langkah "USB selective suspend mati (drive eksternal / panel)"      powercfg /setacvalueindex %PLAN% %SUSB% %USBG% 0
call :langkah "Sleep = tidak pernah (render panjang tidak terputus)"      powercfg /setacvalueindex %PLAN% %SSLP% %SLPG% 0
call :langkah "Aktifkan power plan Video Editing"                         powercfg /setactive %PLAN%

call :log " "
call :log "[PROSES] Aplikasi editing tidak di-throttle saat di belakang"
call :throttle "DaVinci Resolve"    "C:\Program Files\Blackmagic Design\DaVinci Resolve\Resolve.exe"
call :throttle "After Effects"      "%ADB%\Adobe After Effects 2026\Support Files\AfterFX.exe"
call :throttle "Premiere Pro"       "%ADB%\Adobe Premiere Pro 2026\Adobe Premiere Pro.exe"
call :throttle "Media Encoder"      "%ADB%\Adobe Media Encoder 2026\Adobe Media Encoder.exe"
call :throttle "Blender"            "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
call :throttle "Cinema 4D"          "C:\Program Files\Maxon Cinema 4D 2026\Cinema 4D.exe"
call :throttle "Photoshop"          "%ADB%\Adobe Photoshop 2026\Photoshop.exe"
call :throttle "Illustrator"        "%ADB%\Adobe Illustrator 2026\Support Files\Contents\Windows\Illustrator.exe"

call :log " "
call :log "[PROSES] Prioritas CPU Above Normal saat aplikasi dibuka"
call :prioritas "DaVinci Resolve"   Resolve.exe
call :prioritas "After Effects"     AfterFX.exe
call :prioritas "Premiere Pro"      "Adobe Premiere Pro.exe"
call :prioritas "Media Encoder"     "Adobe Media Encoder.exe"
call :prioritas "Blender"           blender.exe
call :prioritas "Cinema 4D"         "Cinema 4D.exe"

call :log " "
call :log "[SESUDAH]"
call :show

call :log " "
call :ringkasan
call :log "Selesai. Log disimpan di: %LOG%"
call :log "Tutup lalu buka lagi aplikasi editing agar prioritas baru berlaku."
call :log "Untuk membatalkan: jalankan cpu-editing-batal.bat"
echo.
pause
exit /b 0

:langkah
    call :maju "%~1"
set "DESK=%~1"
shift
%1 %2 %3 %4 %5 %6 %7 %8 >nul 2>&1
if !errorlevel! equ 0 (call :log "  [OK]    !DESK!") else (call :log "  [GAGAL] !DESK!  ^(kode !errorlevel!^)")
exit /b

:throttle
REM Matikan Power Throttling (EcoQoS) untuk satu aplikasi; dilewati bila aplikasinya tidak terpasang.
    call :maju "Tanpa throttle: %~1"
if not exist "%~2" (call :log "  [-]     %~1 tidak terpasang" & exit /b)
powercfg /powerthrottling disable /path "%~2" >nul 2>&1
if !errorlevel! equ 0 (call :log "  [OK]    %~1 tidak di-throttle") else (call :log "  [GAGAL] Throttle %~1")
exit /b

:prioritas
REM Prioritas CPU Above Normal (CpuPriorityClass 6) setiap kali aplikasi dijalankan.
    call :maju "Prioritas Above Normal: %~1"
reg add "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\%~2\PerfOptions" /v CpuPriorityClass /t REG_DWORD /d 6 /f >nul 2>&1
if !errorlevel! equ 0 (call :log "  [OK]    %~1 = Above Normal") else (call :log "  [GAGAL] Prioritas %~1")
exit /b

:show
for /f "tokens=1,* delims=:" %%A in ('powercfg /getactivescheme') do call :log "  Power plan          :%%B"
call :nilai "Batas maks CPU persen " %SP% %MAXG%
call :nilai "Batas min CPU persen  " %SP% %MING%
call :nilai "EPP 0 sama performa   " %SP% %EPPG%
call :nilai "Boost mode 0 sampai 4 " %SP% %BSTG%
call :nilai "Core aktif min persen " %SP% %PRKG%
call :nilai "HDD tidur detik 0=tdk " %SD% %DISKG%
call :nilai "PCIe hemat daya 0=mati" %SPCI% %ASPMG%
call :nilai "Sleep detik 0=tidak   " %SSLP% %SLPG%
exit /b

:nilai
set "D=tidak tersedia"
for /f "tokens=2 delims=:" %%B in ('powercfg /qh SCHEME_CURRENT %~2 %~3 ^| findstr /C:"Current AC"') do for %%V in (%%B) do set /a D=%%V
call :log "  %~1: !D!"
exit /b

REM ================= tampilan progress =================
REM Jumlah langkah dihitung otomatis dari baris "call :langkah/:hasil/:hapus*/:rdkosong/:maju/:throttle/:prioritas" di file ini.
:awal
for /f %%a in ('echo prompt $E^| cmd') do set "ESC=%%a"
set "C0=!ESC![0m"
set "CB=!ESC![1m"
set "CJ=!ESC![96m"
set "CH=!ESC![92m"
set "CK=!ESC![93m"
set "CM=!ESC![91m"
set "CA=!ESC![90m"
set /a PN=0, JOK=0, JGAGAL=0, JLEWAT=0, FASE=0, LEBAR=30, PTOT=0
for /f %%c in ('findstr /r /c:"^call :langkah " /c:"^call :hasil " /c:"^call :hapus" /c:"^call :rdkosong " /c:"^call :maju " /c:"^call :throttle " /c:"^call :prioritas " "%~f0" ^| find /c /v ""') do set /a PTOT=%%c
if !PTOT! lss 1 set /a PTOT=1
call :jam TMULAI
title %NAMA% - mulai
echo !CA!==================================================================!C0!
echo  !CB!!CJ!%NAMA%.bat!C0!   !CA!%date% %time%!C0!
echo  Komputer / user : %COMPUTERNAME% / %USERNAME%
echo  Jumlah langkah  : !PTOT!
echo  Log             : %LOG%
echo !CA!==================================================================!C0!
exit /b

:maju
set /a PN+=1, PPCT=PN*100/PTOT
if !PPCT! gtr 100 set /a PPCT=100
set "FASE=1"
set "MD=%~1"
call :jam TLANGKAH
call :bar
title [!PN!/!PTOT!] !PPCT!%%  !MD!
echo.
echo  !CB![!PN!/!PTOT!]!C0! !PBAR! !CB!!PPCT!%%!C0!  !CK!!MD!!C0!
exit /b

:ringkasan
call :jam TSELESAI
set /a TDUR=TSELESAI-TMULAI
if !TDUR! lss 0 set /a TDUR+=86400
set /a TMNT=TDUR/60, TDTK=TDUR%%60
set /a PN=PTOT
call :bar
set "FASE=0"
title %NAMA% - selesai
echo.
echo !CA!==================================================================!C0!
echo  !CB!RINGKASAN!C0!   !PBAR! !CB!100%%!C0!
echo !CA!==================================================================!C0!
echo  !CH!Berhasil            : !JOK!!C0!
echo  !CA!Dilewati / tidak ada: !JLEWAT!!C0!
echo  !CM!Gagal               : !JGAGAL!!C0!
echo  Total waktu         : !TMNT! menit !TDTK! detik
echo !CA!==================================================================!C0!
>>"%LOG%" echo Ringkasan: berhasil !JOK!, dilewati !JLEWAT!, gagal !JGAGAL!, waktu !TMNT!m !TDTK!d
exit /b

:bar
REM Progress bar berwarna: hijau = selesai, abu = sisa.
set /a ISI=PN*LEBAR/PTOT, SISA=LEBAR-ISI
if !SISA! lss 0 set /a SISA=0
set "S1="
set "S2="
for /l %%i in (1,1,!ISI!) do set "S1=!S1! "
for /l %%i in (1,1,!SISA!) do set "S2=!S2! "
set "PBAR=!ESC![42m!S1!!ESC![100m!S2!!ESC![0m"
exit /b

:jam
for /f "tokens=1-3 delims=:.," %%a in ("%time: =0%") do set /a "%~1=(1%%a-100)*3600+(1%%b-100)*60+(1%%c-100)"
exit /b

:log
REM Tampil berwarna di layar ([OK] hijau, [GAGAL] merah, [-] abu, [ADA] biru), polos di file log.
set "LT=%~1"
set "WC="
if "!LT:~0,9!"=="[SESUDAH]" set "FASE=0"
if "!LT:~2,4!"=="[OK]" set "WC=!CH!"
if "!LT:~2,7!"=="[GAGAL]" set "WC=!CM!"
if "!LT:~2,3!"=="[-]" set "WC=!CA!"
if "!LT:~2,5!"=="[ADA]" set "WC=!CJ!"
if "!FASE!"=="1" if "!LT:~2,4!"=="[OK]" set /a JOK+=1
if "!FASE!"=="1" if "!LT:~2,7!"=="[GAGAL]" set /a JGAGAL+=1
if "!FASE!"=="1" if "!LT:~2,3!"=="[-]" set /a JLEWAT+=1
echo.!WC!%~1!C0!
>>"%LOG%" echo.%~1
exit /b
