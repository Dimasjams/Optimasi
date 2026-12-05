@echo off
setlocal enabledelayedexpansion
REM Boost CPU tetap aktif, tapi tidak seagresif sebelumnya (EPP 10 -> 50). Klik kanan > Run as administrator.
set "NAMA=cpu-boost-halus"
set "LOG=%~dp0log-perubahan.txt"
set "MAXG=bc5038f7-23e0-4960-96da-33abaf5935ec"
set "MING=893dee8e-2bef-41e0-89c6-b55d0929964c"
set "EPPG=36687f9e-e3a5-4dbf-b1dc-15eb381c6863"
set "BSTG=be337238-0d82-4146-a960-4f3749d470c7"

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
call :log "[PROSES]"
call :langkah "Aktifkan power plan Balanced"                              powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e
call :langkah "Batas maksimum CPU = 100 persen (boost penuh)"             powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR %MAXG% 100
call :langkah "Batas minimum CPU = 5 persen (turun saat idle)"            powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR %MING% 5
call :langkah "Boost mode = 3 (Efficient Enabled)"                        powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR %BSTG% 3
call :langkah "EPP = 50 (boost tetap ada, tidak terlalu agresif)"         powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR %EPPG% 50
call :langkah "Terapkan pengaturan"                                       powercfg /setactive SCHEME_CURRENT

call :log " "
call :log "[SESUDAH]"
call :show

call :log " "
call :ringkasan
call :log "Selesai. Log disimpan di: %LOG%"
call :log "Untuk membatalkan: jalankan cpu-normal.bat (EPP kembali 10)"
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

:show
for /f "tokens=1,* delims=:" %%A in ('powercfg /getactivescheme') do call :log "  Power plan          :%%B"
call :nilai "Batas maks CPU persen " %MAXG%
call :nilai "Batas min CPU persen " %MING%
call :nilai "Boost mode 0 sampai 4 " %BSTG%
call :nilai "EPP 0 sama performa  " %EPPG%
exit /b

:nilai
set "D=tidak tersedia"
for /f "tokens=2 delims=:" %%B in ('powercfg /qh SCHEME_CURRENT SUB_PROCESSOR %~2 ^| findstr /C:"Current AC"') do for %%V in (%%B) do set /a D=%%V
call :log "  %~1: !D!"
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
