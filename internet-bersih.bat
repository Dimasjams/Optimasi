@echo off
setlocal enabledelayedexpansion
REM Membersihkan file hosts dari entri blokir, flush DNS, dan rapikan DNS. Klik kanan > Run as administrator.
set "NAMA=internet-bersih"
set "LOG=%~dp0log-perubahan.txt"
set "HOSTS=%windir%\System32\drivers\etc\hosts"
set "BAK=%~dp0hosts-cadangan"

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
call :log "[SEBELUM]  Entri aktif di file hosts (akan dihapus):"
call :tampil
call :log " "
call :log "[PROSES]"

attrib -s -h -r "%HOSTS%" >nul 2>&1
call :hasil "Lepas atribut Hidden/System/ReadOnly dari hosts"

if not exist "%BAK%" mkdir "%BAK%"
for /f %%T in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd-HHmmss"') do set "STAMP=%%T"
copy /y "%HOSTS%" "%BAK%\hosts-!STAMP!.bak" >nul 2>&1
call :hasil "Cadangkan hosts ke %BAK%\hosts-!STAMP!.bak"

findstr /b /c:"#" "%HOSTS%" > "%TEMP%\hosts.baru"
call :hasil "Ambil baris komentar saja dari hosts"

copy /y "%TEMP%\hosts.baru" "%HOSTS%" >nul 2>&1
call :hasil "Tulis hosts bersih (semua entri blokir dihapus)"

ipconfig /flushdns >nul 2>&1
call :hasil "Bersihkan cache DNS"

powershell -NoProfile -Command "Set-DnsClientServerAddress -InterfaceAlias 'Ethernet' -ServerAddresses ('1.1.1.1','1.0.0.1')" >nul 2>&1
call :hasil "DNS Ethernet = 1.1.1.1 dan 1.0.0.1 (entri 0.0.0.0 dibuang)"

call :log " "
call :log "[SESUDAH]  Entri aktif di file hosts:"
call :tampil
call :log " "
call :ringkasan
call :log "Selesai. Log: %LOG%"
call :log "Untuk memulihkan hosts lama: salin file dari %BAK% ke %HOSTS%"
echo.
pause
exit /b 0

:hasil
set "RC=!errorlevel!"
    call :maju "%~1"
if "!RC!"=="0" (call :log "  [OK]    %~1") else (call :log "  [GAGAL] %~1")
exit /b

:tampil
set "N=0"
for /f "usebackq delims=" %%L in (`findstr /r /v /b /c:"#" /c:"^$" "%HOSTS%"`) do (
    set /a N+=1
    echo     %%L
    >>"%LOG%" echo     %%L
)
call :log "  (jumlah entri: !N!)"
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
