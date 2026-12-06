# VOLT-Larp v2 - builds a clean distributable zip (no logs, state or backups).
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$version = '2.0'
$stamp = Get-Date -Format 'yyyyMMdd'
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null
$zip = Join-Path $dist "VOLT-Larp-v${version}-$stamp.zip"
$stage = Join-Path $env:TEMP 'volt-publish-stage'
if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
New-Item -ItemType Directory -Force $stage | Out-Null

$items = @('start.cmd', 'doctor.cmd', 'restore.cmd', 'toolbox.cmd', 'gui.cmd', 'publish.cmd', 'README.md', 'README.txt', 'DISCORD.txt', '.gitignore', 'config', 'bin')
foreach ($i in $items) {
    $src = Join-Path $root $i
    if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination $stage -Recurse -Force }
}
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -Force
Remove-Item -LiteralPath $stage -Recurse -Force

$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
$size = [math]::Round((Get-Item -LiteralPath $zip).Length / 1KB, 1)
Write-Host ''
Write-Host '--- PUBLISH DONE ---' -ForegroundColor Green
Write-Host "ZIP  : $zip"
Write-Host "SIZE : $size KB"
Write-Host "SHA256: $hash"
Write-Host 'Share this zip on Discord. It does NOT contain the game or the engine.'
Write-Host '--- END ---' -ForegroundColor Green
