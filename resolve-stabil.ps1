# Stabilkan PC untuk DaVinci Resolve: matikan overclock GPU di Afterburner + power plan Balanced.
# Jalankan: powershell -ExecutionPolicy Bypass -File resolve-stabil.ps1
# Batalkan: jalankan dengan -Undo

param([switch]$Undo)

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole('Administrator')) {
    Write-Host 'Jalankan PowerShell sebagai Administrator (klik kanan > Run as administrator), lalu ulangi.'
    exit 1
}

$ab  = 'C:\Program Files (x86)\MSI Afterburner'
$gpu = Join-Path $ab 'Profiles\VEN_10DE&DEV_2805&SUBSYS_51701462&REV_A1&BUS_5&DEV_0&FN_0.cfg'
$bk  = "$env:USERPROFILE\Documents\Afterburner-backup-20261202"

$abProc = Get-Process MSIAfterburner -ErrorAction SilentlyContinue
if ($abProc) { $abProc | Stop-Process -Force; Start-Sleep 2 }

if ($Undo) {
    Copy-Item (Join-Path $bk (Split-Path $gpu -Leaf)) $gpu -Force
    Copy-Item (Join-Path $bk 'MSIAfterburner.cfg') "$ab\MSIAfterburner.cfg" -Force
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
    Write-Host 'Dikembalikan ke pengaturan awal.'
} else {
    New-Item -ItemType Directory -Force $bk | Out-Null
    if (-not (Test-Path (Join-Path $bk (Split-Path $gpu -Leaf)))) { Copy-Item $gpu $bk -Force }

    # 1. Nol-kan overclock core & memory, batasi power limit 100%
    (Get-Content $gpu) `
        -replace '^CoreClkBoost=\d+', 'CoreClkBoost=0' `
        -replace '^MemClkBoost=\d+',  'MemClkBoost=0' `
        -replace '^PowerLimit=(1[0-9]{2})', 'PowerLimit=100' |
        Set-Content $gpu

    # 2. Power plan Balanced
    powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e
    Write-Host 'Selesai: overclock GPU dimatikan, power plan = Balanced.'
}

if (Test-Path "$ab\MSIAfterburner.exe") { Start-Process "$ab\MSIAfterburner.exe" }
