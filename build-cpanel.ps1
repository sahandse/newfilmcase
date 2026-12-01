$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

Write-Host "Building Filmcase cPanel package..." -ForegroundColor Cyan
php bin/package.php

$zipPath = Join-Path $PSScriptRoot "dist\Filmcase-Release.zip"
if (Test-Path $zipPath) {
    Write-Host "Ready: $zipPath" -ForegroundColor Green
    Start-Process explorer.exe "/select,`"$zipPath`""
} else {
    Write-Error "Package was not created."
}
