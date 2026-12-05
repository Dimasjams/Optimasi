@echo off
setlocal enabledelayedexpansion
REM Uninstall Glary Utilities lalu hapus semua sisanya (service, task, registry, folder).
REM Klik kanan file ini > Run as administrator.
set "NAMA=hapus-glary"
set "LOG=%~dp0log-perubahan.txt"
set "PF=C:\Program Files (x86)\Glary Utilities"
set "CF=C:\Program Files (x86)\Common Files\Glarysoft"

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
call :daftar

call :log " "
call :log "[PROSES 1/6] Uninstaller resmi Glary"
call :maju "Jalankan uninstaller resmi Glary"
if exist "%PF%\uninst.exe" (
    echo.
    echo   Jendela uninstaller Glary akan terbuka. Ikuti sampai selesai.
    start "" /wait "%PF%\uninst.exe"
    echo.
    echo   Setelah uninstaller Glary benar-benar selesai, tekan tombol apa saja di sini.
    pause >nul
    call :log "  [OK]    Uninstaller resmi dijalankan"
) else (
    call :log "  [-]     Uninstaller tidak ada, lanjut pembersihan manual"
)

call :log " "
call :log "[PROSES 2/6] Hentikan proses dan service"
call :maju "Hentikan proses Glary"
powershell -NoProfile -Command "Get-Process | Where-Object { $_.Path -like '*Glary*' } | Stop-Process -Force" >nul 2>&1
call :log "  [OK]    Proses Glary yang berjalan dihentikan"
call :hapussvc GUBootService
call :hapussvc GUMemfilesService
call :hapussvc GUPMService

call :log " "
call :log "[PROSES 3/6] Hapus scheduled task"
call :hapustask GlaryInitialize
call :hapustask GlaryOneClickOptimizer

call :log " "
call :log "[PROSES 4/6] Hapus registry"
call :hapusreg "Menu klik kanan (file)"   "HKLM\SOFTWARE\Classes\*\shellex\ContextMenuHandlers\Glary Utilities"
call :hapusreg "Menu klik kanan (folder)" "HKLM\SOFTWARE\Classes\Folder\shellex\ContextMenuHandlers\Glary Utilities"
call :hapusreg "Menu klik kanan (drive)"  "HKLM\SOFTWARE\Classes\Drive\shellex\ContextMenuHandlers\Glary Utilities"
call :hapusreg "Pengaturan user"          "HKCU\Software\GlarySoft"
call :hapusreg "Pengaturan sistem"        "HKLM\SOFTWARE\WOW6432Node\GlarySoft"
call :hapusreg "Entri daftar uninstall"   "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Glary Utilities"

call :log " "
call :log "[PROSES 5/6] Restart Explorer (melepas DLL menu klik kanan Glary)"
taskkill /f /im explorer.exe >nul 2>&1
timeout /t 2 /nobreak >nul
start "" explorer.exe
call :log "  [OK]    Explorer dimulai ulang"
timeout /t 3 /nobreak >nul

call :log " "
call :log "[PROSES 6/6] Hapus folder dan shortcut"
call :hapusdir  "Folder program"          "%PF%"
call :hapusdir  "Common Files\Glarysoft"  "%CF%"
call :hapusdir  "AppData\Roaming\GlarySoft" "%APPDATA%\GlarySoft"
call :hapusdir  "ProgramData\GlarySoft"   "%ProgramData%\GlarySoft"
call :hapusdir  "Menu Start"              "%ProgramData%\Microsoft\Windows\Start Menu\Programs\Glary Utilities"
call :hapusfile "Shortcut Desktop"        "%PUBLIC%\Desktop\Glary Utilities.lnk"

call :log " "
call :log "[SESUDAH]"
call :daftar

call :log " "
call :ringkasan
call :log "Selesai. Log: %LOG%"
call :log "Jika masih ada [ADA] di atas, restart komputer lalu jalankan file ini sekali lagi."
echo.
pause
exit /b 0

REM ---------- daftar yang dicek sebelum dan sesudah ----------
:daftar
call :cekdir  "Folder program"            "%PF%"
call :cekdir  "Common Files\Glarysoft"    "%CF%"
call :cekdir  "AppData\Roaming\GlarySoft" "%APPDATA%\GlarySoft"
call :cekdir  "ProgramData\GlarySoft"     "%ProgramData%\GlarySoft"
call :cekdir  "Menu Start"                "%ProgramData%\Microsoft\Windows\Start Menu\Programs\Glary Utilities"
call :cekdir  "Shortcut Desktop"          "%PUBLIC%\Desktop\Glary Utilities.lnk"
call :cekreg  "Registry HKCU GlarySoft"   "HKCU\Software\GlarySoft"
call :cekreg  "Registry HKLM GlarySoft"   "HKLM\SOFTWARE\WOW6432Node\GlarySoft"
call :cekreg  "Entri uninstall"           "HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Glary Utilities"
call :cekreg  "Menu klik kanan"           "HKLM\SOFTWARE\Classes\*\shellex\ContextMenuHandlers\Glary Utilities"
call :ceksvc  GUBootService
call :ceksvc  GUMemfilesService
call :ceksvc  GUPMService
call :cektask GlaryInitialize
call :cektask GlaryOneClickOptimizer
exit /b

:cekdir
if exist "%~2" (call :log "  [ADA]   %~1") else (call :log "  [-]     %~1")
exit /b

:cekreg
reg query "%~2" >nul 2>&1
if !errorlevel! equ 0 (call :log "  [ADA]   %~1") else (call :log "  [-]     %~1")
exit /b

:ceksvc
sc query "%~1" >nul 2>&1
if !errorlevel! equ 0 (call :log "  [ADA]   Service %~1") else (call :log "  [-]     Service %~1")
exit /b

:cektask
schtasks /query /tn "%~1" >nul 2>&1
if !errorlevel! equ 0 (call :log "  [ADA]   Task %~1") else (call :log "  [-]     Task %~1")
exit /b

REM ---------- penghapus ----------
:hapussvc
    call :maju "Service %~1"
sc query "%~1" >nul 2>&1
if !errorlevel! neq 0 (call :log "  [-]     Service %~1 sudah tidak ada" & exit /b)
sc stop "%~1" >nul 2>&1
timeout /t 2 /nobreak >nul
sc delete "%~1" >nul 2>&1
if !errorlevel! equ 0 (call :log "  [OK]    Service %~1 dihapus") else (call :log "  [GAGAL] Service %~1")
exit /b

:hapustask
    call :maju "Task %~1"
schtasks /query /tn "%~1" >nul 2>&1
if !errorlevel! neq 0 (call :log "  [-]     Task %~1 sudah tidak ada" & exit /b)
schtasks /delete /tn "%~1" /f >nul 2>&1
if !errorlevel! equ 0 (call :log "  [OK]    Task %~1 dihapus") else (call :log "  [GAGAL] Task %~1")
exit /b

:hapusreg
    call :maju "%~1"
reg query "%~2" >nul 2>&1
if !errorlevel! neq 0 (call :log "  [-]     %~1 sudah tidak ada" & exit /b)
reg delete "%~2" /f >nul 2>&1
if !errorlevel! equ 0 (call :log "  [OK]    %~1 dihapus") else (call :log "  [GAGAL] %~1")
exit /b

:hapusdir
    call :maju "%~1"
if not exist "%~2" (call :log "  [-]     %~1 sudah tidak ada" & exit /b)
rd /s /q "%~2" >nul 2>&1
if exist "%~2" (call :log "  [GAGAL] %~1 (sebagian file masih terkunci)") else (call :log "  [OK]    %~1 dihapus")
exit /b

:hapusfile
    call :maju "%~1"
if not exist "%~2" (call :log "  [-]     %~1 sudah tidak ada" & exit /b)
del /f /q "%~2" >nul 2>&1
if exist "%~2" (call :log "  [GAGAL] %~1") else (call :log "  [OK]    %~1 dihapus")
exit /b

REM ================= tampilan progress =================
REM Jumlah langkah dihitung otomatis dari baris "call :langkah/:hasil/:hapus*/:rdkosong/:maju" di file ini.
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
for /f %%c in ('findstr /r /c:"^call :langkah " /c:"^call :hasil " /c:"^call :hapus" /c:"^call :rdkosong " /c:"^call :maju " "%~f0" ^| find /c /v ""') do set /a PTOT=%%c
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
