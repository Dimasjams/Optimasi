@echo off
setlocal enabledelayedexpansion
REM Flush dan refresh jaringan versi aman: TANPA reset TCP/IP dan TANPA reset firewall.
REM Klik kanan file ini > Run as administrator.
set "NAMA=flush-network-aman"
set "LOG=%~dp0log-perubahan.txt"
set "ADAPTER=Ethernet"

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

ipconfig /flushdns >nul 2>&1
call :hasil "Bersihkan cache DNS"

netsh winsock reset >nul 2>&1
call :hasil "Reset katalog Winsock (berlaku penuh setelah restart)"

ipconfig /release "%ADAPTER%" >nul 2>&1
call :hasil "Lepas alamat IP adapter %ADAPTER%"

ipconfig /renew "%ADAPTER%" >nul 2>&1
call :hasil "Minta alamat IP baru untuk %ADAPTER%"

ipconfig /registerdns >nul 2>&1
call :hasil "Daftarkan ulang DNS"

netsh interface set interface "%ADAPTER%" admin=disable >nul 2>&1
call :hasil "Matikan adapter %ADAPTER%"
timeout /t 3 /nobreak >nul
netsh interface set interface "%ADAPTER%" admin=enable >nul 2>&1
call :hasil "Nyalakan adapter %ADAPTER%"

call :log "  Menunggu koneksi kembali (10 detik)..."
timeout /t 10 /nobreak >nul

call :log " "
call :log "[SESUDAH]"
call :show

call :log " "
call :log "Dilewati dengan sengaja: reset TCP/IP dan reset firewall."
call :ringkasan
call :log "Selesai. Log: %LOG%"
call :log "Disarankan restart komputer agar reset Winsock berlaku penuh."
echo.
pause
exit /b 0

:hasil
set "RC=!errorlevel!"
    call :maju "%~1"
if "!RC!"=="0" (call :log "  [OK]    %~1") else (call :log "  [GAGAL] %~1")
exit /b

:show
for /f "usebackq delims=" %%L in (`powershell -NoProfile -Command "$c=Get-NetIPConfiguration -InterfaceAlias '%ADAPTER%' -ErrorAction SilentlyContinue; if($c){'  Adapter : '+$c.InterfaceAlias; '  IPv4    : '+($c.IPv4Address.IPAddress -join ', '); '  Gateway : '+($c.IPv4DefaultGateway.NextHop -join ', '); '  DNS     : '+((Get-DnsClientServerAddress -InterfaceAlias '%ADAPTER%' -AddressFamily IPv4).ServerAddresses -join ', ')} else {'  Adapter %ADAPTER% tidak ditemukan'}; '  Internet: '+$(if(Test-Connection 1.1.1.1 -Count 1 -Quiet){'terhubung'}else{'TIDAK terhubung'})"`) do (
    echo %%L
    >>"%LOG%" echo %%L
)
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
