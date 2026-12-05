@echo off
REM Menjalankan monitor kecepatan internet di system tray (tanpa jendela).
start "" powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0netspeed-tray.ps1"
