
# ALGOPLAY AUTO SYNC LAUNCHER

$ErrorActionPreference = "Stop"

Set-Location $PSScriptRoot

$agent = Join-Path $PSScriptRoot "auto-sync.ps1"

if (!(Test-Path $agent)) {
    Write-Host "auto-sync.ps1 tidak ditemukan!" -ForegroundColor Red
    exit 1
}

Write-Host "Menjalankan AlgoPlay Auto Commit Agent..." -ForegroundColor Cyan

& $agent
