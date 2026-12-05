@echo off
setlocal enabledelayedexpansion
REM Membatalkan cpu-editing.bat: kembali ke power plan Balanced, throttle & prioritas aplikasi dikembalikan normal.
REM Power plan "Video Editing" tetap disimpan (tidak aktif) agar bisa dipilih lagi kapan saja.
REM Klik kanan > Run as administrator.
set "NAMA=cpu-editing-batal"
set "LOG=%~dp0log-perubahan.txt"
set "PLAN=ed17ed17-5d00-4c0d-a11e-000000000001"
set "BAL=381b4222-f694-41f0-9685-ff5bb260df2e"
set "ADB=C:\Program Files\Adobe"
set "IFEO=HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options"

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
for /f "tokens=1,* delims=:" %%A in ('powercfg /getactivescheme') do call :log "  [SEBELUM] Power plan:%%B"
call :log " "
call :log "[PROSES]"
call :langkah "Aktifkan kembali power plan Balanced"   powercfg /setactive %BAL%
call :throttle "DaVinci Resolve"    "C:\Program Files\Blackmagic Design\DaVinci Resolve\Resolve.exe"
call :throttle "After Effects"      "%ADB%\Adobe After Effects 2026\Support Files\AfterFX.exe"
call :throttle "Premiere Pro"       "%ADB%\Adobe Premiere Pro 2026\Adobe Premiere Pro.exe"
call :throttle "Media Encoder"      "%ADB%\Adobe Media Encoder 2026\Adobe Media Encoder.exe"
call :throttle "Blender"            "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
call :throttle "Cinema 4D"          "C:\Program Files\Maxon Cinema 4D 2026\Cinema 4D.exe"
call :throttle "Photoshop"          "%ADB%\Adobe Photoshop 2026\Photoshop.exe"
call :throttle "Illustrator"        "%ADB%\Adobe Illustrator 2026\Support Files\Contents\Windows\Illustrator.exe"
call :hapusreg "Prioritas DaVinci Resolve"  "%IFEO%\Resolve.exe\PerfOptions"
call :hapusreg "Prioritas After Effects"    "%IFEO%\AfterFX.exe\PerfOptions"
call :hapusreg "Prioritas Premiere Pro"     "%IFEO%\Adobe Premiere Pro.exe\PerfOptions"
call :hapusreg "Prioritas Media Encoder"    "%IFEO%\Adobe Media Encoder.exe\PerfOptions"
call :hapusreg "Prioritas Blender"          "%IFEO%\blender.exe\PerfOptions"
call :hapusreg "Prioritas Cinema 4D"        "%IFEO%\Cinema 4D.exe\PerfOptions"

call :log " "
call :log "[SESUDAH]"
for /f "tokens=1,* delims=:" %%A in ('powercfg /getactivescheme') do call :log "  Power plan:%%B"
call :log " "
call :ringkasan
call :log "Selesai. Power plan Video Editing tetap tersedia di Control Panel > Power Options bila ingin dipakai lagi."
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
REM Kembalikan Power Throttling aplikasi ke pengaturan otomatis Windows.
    call :maju "Throttle normal: %~1"
if not exist "%~2" (call :log "  [-]     %~1 tidak terpasang" & exit /b)
powercfg /powerthrottling reset /path "%~2" >nul 2>&1
if !errorlevel! equ 0 (call :log "  [OK]    %~1 kembali otomatis") else (call :log "  [GAGAL] Throttle %~1")
exit /b

:hapusreg
    call :maju "%~1"
reg query "%~2" >nul 2>&1
if !errorlevel! neq 0 (call :log "  [-]     %~1 sudah tidak ada" & exit /b)
reg delete "%~2" /f >nul 2>&1
if !errorlevel! equ 0 (call :log "  [OK]    %~1 dihapus") else (call :log "  [GAGAL] %~1")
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
