@echo off
REM Menu Optimasi - memilih skrip lalu menjalankannya sebagai Administrator.
REM Dipasang oleh installer; bisa juga dijalankan langsung dari folder repo.
setlocal enabledelayedexpansion
set "DIR=%~dp0"
if "%DIR:~-1%"=="\" set "DIR=%DIR:~0,-1%"
for /f %%a in ('echo prompt $E^| cmd') do set "ESC=%%a"
set "C0=%ESC%[0m"  & set "CJ=%ESC%[92m" & set "CB=%ESC%[96m"
set "CK=%ESC%[90m" & set "CP=%ESC%[93m" & set "CM=%ESC%[91m"

:menu
cls
title Optimasi 1.0.0.0
echo.
echo  %CB%  OPTIMASI%C0%  %CK%1.0.0.0%C0%
echo  %CK%  ------------------------------------------------------------%C0%
echo.
echo  %CP%  Profil CPU%C0%
echo    %CJ%1%C0%  Editing / render          %CK%profil daya khusus render%C0%
echo    %CJ%2%C0%  Batalkan profil editing   %CK%kembali ke Balanced%C0%
echo    %CJ%3%C0%  Boost halus               %CK%harian, EPP 50%C0%
echo    %CJ%4%C0%  Tenang                    %CK%kipas senyap, boost 99%%%C0%
echo    %CJ%5%C0%  Normal                    %CK%setelan bawaan Windows%C0%
echo.
echo  %CP%  Jaringan%C0%
echo    %CJ%6%C0%  Flush jaringan aman       %CK%tanpa reset TCP/IP%C0%
echo    %CJ%7%C0%  Bersihkan hosts + DNS     %CK%cadangan dibuat dulu%C0%
echo    %CJ%8%C0%  NetSpeed di taskbar       %CK%tanpa Administrator%C0%
echo.
echo  %CP%  Uninstall bersih%C0%
echo    %CJ%9%C0%  CCleaner        %CJ%10%C0%  Glary        %CJ%11%C0%  Overwolf
echo.
echo  %CP%  Media%C0%
echo    %CJ%12%C0% Pasang codec              %CK%winget / Microsoft Store%C0%
echo    %CJ%13%C0% Buat proxy Resolve        %CK%tanpa Administrator%C0%
echo    %CJ%14%C0% Stabilkan Resolve         %CK%matikan OC GPU%C0%
echo.
echo  %CP%  Lain-lain%C0%
echo    %CJ%L%C0%  Buka log perubahan        %CJ%F%C0%  Buka folder        %CJ%K%C0%  Keluar
echo.
set "P="
set /p "P=  Pilih: "
if not defined P goto menu

for %%x in (1 2 3 4 5 6 7 9 10 11 12) do if "%P%"=="%%x" set "ADMIN=1"
if "%P%"=="14" set "ADMIN=1"

if "%P%"=="1"  call :jalan "cpu-editing.bat"
if "%P%"=="2"  call :jalan "cpu-editing-batal.bat"
if "%P%"=="3"  call :jalan "cpu-boost-halus.bat"
if "%P%"=="4"  call :jalan "cpu-tenang.bat"
if "%P%"=="5"  call :jalan "cpu-normal.bat"
if "%P%"=="6"  call :jalan "flush-network-aman.bat"
if "%P%"=="7"  call :jalan "internet-bersih.bat"
if "%P%"=="8"  call :jalan "netspeed-jalankan.bat"
if "%P%"=="9"  call :jalan "hapus-ccleaner.bat"
if "%P%"=="10" call :jalan "hapus-glary.bat"
if "%P%"=="11" call :jalan "hapus-overwolf.bat"
if "%P%"=="12" call :jalan "codec-mac.bat"
if "%P%"=="13" call :jalan "proxy-resolve.bat"
if "%P%"=="14" call :ps1  "resolve-stabil.ps1"
if /i "%P%"=="L" call :log
if /i "%P%"=="F" start "" "%DIR%"
if /i "%P%"=="K" exit /b 0
set "ADMIN="
goto menu

:jalan
if not exist "%DIR%\%~1" (
    echo  %CM%  Tidak ditemukan: %~1%C0%
    pause & goto :eof
)
if defined ADMIN (
    echo  %CK%  Meminta hak Administrator...%C0%
    powershell -NoProfile -Command "Start-Process -Verb RunAs -FilePath '%DIR%\%~1' -WorkingDirectory '%DIR%'" 2>nul
    if errorlevel 1 echo  %CM%  Dibatalkan atau ditolak UAC.%C0% & pause
) else (
    pushd "%DIR%" & call "%~1" & popd
)
goto :eof

:ps1
echo  %CK%  Meminta hak Administrator...%C0%
powershell -NoProfile -Command "Start-Process -Verb RunAs -FilePath 'powershell.exe' -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','%DIR%\%~1'" 2>nul
if errorlevel 1 echo  %CM%  Dibatalkan atau ditolak UAC.%C0% & pause
goto :eof

:log
if exist "%DIR%\log-perubahan.txt" (
    start "" notepad "%DIR%\log-perubahan.txt"
) else (
    echo  %CK%  Belum ada log; jalankan satu skrip dulu.%C0%
    timeout /t 2 >nul
)
goto :eof
