@echo off
REM Build installer Optimasi dengan Inno Setup 6. Tidak perlu Administrator.
setlocal
cd /d "%~dp0"
set "ISCC="
for %%p in (
  "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
  "%ProgramFiles%\Inno Setup 6\ISCC.exe"
) do if exist %%p set "ISCC=%%~p"

if not defined ISCC (
    echo [GAGAL] Inno Setup 6 tidak ditemukan.
    echo         Pasang dengan: winget install JRSoftware.InnoSetup
    pause
    exit /b 1
)

echo [1/2] Compiler : %ISCC%
"%ISCC%" /Q "Optimasi.iss"
if errorlevel 1 (
    echo [GAGAL] Build berhenti.
    pause
    exit /b 1
)

echo [2/2] Selesai. Hasil di folder dist:
dir /b "dist\*.exe"
pause
