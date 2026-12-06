# VOLT-Larp - custom launcher for larp / GTA VI (Xbox Series files).
# Reuses the engine already in the game folder. ASCII only.
param(
    [switch]$Doctor,
    [switch]$Restore,
    [switch]$DryRun,
    [switch]$NoMenu,
    [switch]$ForceApply,
    [switch]$Redetect,
    [switch]$ApplyOnly,
    [switch]$Toolbox,
    [switch]$Version,
    [string]$Preset = '',
    [string]$Resolution = '',
    [switch]$SeriesS,
    [switch]$Intro
)
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $root 'logs'
$stateDir = Join-Path $root 'state'
$backupDir = Join-Path $root 'backup'
New-Item -ItemType Directory -Force $logDir, $stateDir, $backupDir | Out-Null
$script:VoltLog = Join-Path $logDir 'volt.log'
. (Join-Path $PSScriptRoot 'volt-core.ps1')

function Write-Banner {
    Write-Host ''
    Write-Host '  ==================================================' -ForegroundColor Cyan
    Write-Host '     V O L T - L a r p  v2   |   custom launcher suite' -ForegroundColor Cyan
    Write-Host '     tuned for this PC - textures, audio, shaders, tools' -ForegroundColor DarkGray
    Write-Host '  ==================================================' -ForegroundColor Cyan
    Write-Host ''
}

Write-Banner

$launcherIni = Join-Path $root 'config\launcher.ini'
$presetsIni  = Join-Path $root 'config\presets.ini'
$profileIni  = Join-Path $root 'config\pc-profile.ini'

foreach ($f in @($launcherIni, $presetsIni)) {
    if (-not (Test-Path -LiteralPath $f)) { throw "missing config file: $f" }
}

$engine = Find-VoltEngine -Root $root
$installFile = Join-Path $root 'config\installs.ini'
if (Test-Path -LiteralPath $installFile) {
    $over = Read-VoltIni -Path $installFile
    $chosen = Get-VoltValue $over 'active' 'engine' ''
    if ($chosen -and (Test-Path -LiteralPath $chosen)) { $engine = $chosen; Write-VoltLog "engine override: $engine" 'DarkGray' }
}
$gamedir = Find-VoltGame -Root $root -Engine $engine
$shared = Get-VoltSharedDirs
$hw = Get-VoltHardware
$engineHome = if ($engine) { Split-Path -Parent (Split-Path -Parent $engine) } else { '' }
$cacheDefault = if ($engineHome) { Join-Path $engineHome 'cache' } else { Join-Path $root 'cache' }
$cacheDir = Resolve-VoltCache -Pick $shared.Cache -Default $cacheDefault

if ($Version) { Write-Host 'VOLT-Larp 2.0'; exit 0 }
if ($Toolbox) { . (Join-Path $PSScriptRoot 'volt-tools.ps1') -Menu; exit 0 }

# ---------------- Doctor ----------------
if ($Doctor) {
    Write-Host '--- DIAGNOSTIC ---' -ForegroundColor Green
    Write-Host ("  GPU      : {0}" -f $hw.Gpu)
    Write-Host ("  VRAM     : {0} MiB" -f $hw.VramMiB)
    Write-Host ("  Driver   : {0}" -f $hw.Driver)
    Write-Host ("  CPU      : {0}" -f $hw.Cpu)
    Write-Host ("  Threads  : {0}" -f $hw.Threads)
    Write-Host ("  RAM      : {0} GB" -f $hw.RamGB)
    Write-Host ("  Engine   : {0}" -f $(if ($engine) { $engine } else { 'NOT FOUND' }))
    Write-Host ("  Game     : {0}" -f $(if ($gamedir) { $gamedir } else { 'NOT FOUND' }))
    Write-Host ("  Cache    : {0}" -f $cacheDir)
    Write-Host ("  Data     : {0}" -f $shared.Data)
    Write-Host ("  Settings : {0}" -f $(if (Test-Path -LiteralPath $shared.Settings) { $shared.Settings } else { 'NOT FOUND' }))
    Write-Host ("  NVIDIA   : {0}" -f $(if (Test-Path (Join-Path $env:SystemRoot 'System32\nvapi64.dll')) { 'driver present' } else { 'NOT FOUND' }))
    Write-Host ("  Reco     : {0}" -f (Get-VoltRecommendedPreset -Hw $hw))
    if (-not $engine -or -not $gamedir -or -not (Test-Path -LiteralPath $shared.Settings)) {
        Write-Host 'STATUS: INCOMPLETE - see the paths above.' -ForegroundColor Red
    } else {
        Write-Host 'STATUS: OK - ready to launch.' -ForegroundColor Green
    }
    Write-Host '--- END ---' -ForegroundColor Green
    exit 0
}

# ---------------- Restore ----------------
if ($Restore) {
    $backups = @(Get-ChildItem -LiteralPath $backupDir -Filter 'settings.ini.*' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
    if ($backups.Count -eq 0) { Write-Host 'No backup found in VOLT-Larp\backup.' -ForegroundColor Yellow; exit 1 }
    $last = $backups[0]
    Copy-Item -LiteralPath $last.FullName -Destination $shared.Settings -Force
    Remove-Item -LiteralPath (Join-Path $stateDir 'applied.hash') -Force -ErrorAction SilentlyContinue
    Write-VoltLog "restored settings.ini from $($last.Name)" 'Green'
    exit 0
}

# ---------------- Preflight ----------------
if (-not $engine) { throw 'larp.exe not found. Put VOLT-Larp next to Gimzzy-Larp, or run doctor.cmd.' }
if (-not $gamedir) { throw 'game_scarlett_master.exe not found. Run doctor.cmd and fix game-dir.txt.' }
if (-not (Test-Path -LiteralPath $shared.Settings)) { throw "settings.ini not found: $($shared.Settings)" }
New-Item -ItemType Directory -Force $cacheDir, $shared.Data | Out-Null
try {
    $q = Split-Path -Qualifier $cacheDir
    if ($q) {
        $drive = Get-PSDrive -Name ($q.TrimEnd(':')) -ErrorAction SilentlyContinue
        if ($drive -and $drive.Free -lt 10GB) {
            Write-VoltLog ("Low free space on {0}: {1:N0} GB" -f $q, ($drive.Free / 1GB)) 'Yellow'
        }
    }
} catch { }
if (-not (Test-Path (Join-Path $env:SystemRoot 'System32\nvapi64.dll'))) {
    Write-VoltLog 'No NVIDIA driver detected: DLSS and Reflex may not work.' 'Yellow'
}

# ---------------- Config ----------------
$cfg = Read-VoltIni -Path $launcherIni
$presets = Read-VoltIni -Path $presetsIni

if (-not (Test-Path -LiteralPath $profileIni) -or $Redetect) {
    $rec = Get-VoltRecommendedPreset -Hw $hw
    $lines = @(
        '# Generated by VOLT-Larp. Delete this file or use -Redetect to regenerate.',
        '',
        '[detected]',
        "gpu = $($hw.Gpu)",
        "vram_mib = $($hw.VramMiB)",
        "driver = $($hw.Driver)",
        "cpu = $($hw.Cpu)",
        "threads = $($hw.Threads)",
        "ram_gb = $($hw.RamGB)",
        '',
        '[choice]',
        "recommended_preset = $rec"
    )
    [IO.File]::WriteAllLines($profileIni, $lines, (New-Object Text.UTF8Encoding($false)))
    Write-VoltLog "pc-profile.ini written, recommended preset: $rec" 'Cyan'
}
$prof = Read-VoltIni -Path $profileIni
$recommended = Get-VoltValue $prof 'choice' 'recommended_preset' 'performance'

$presetCfg = Get-VoltValue $cfg 'launch' 'preset' 'auto'
if ($Preset) { $presetCfg = $Preset }
if ($presetCfg -eq 'auto') { $presetCfg = $recommended }
Assert-VoltValue 'preset' $presetCfg @('performance', 'balanced', 'quality')

$resCfg = Get-VoltValue $cfg 'launch' 'resolution' 'auto'
if ($Resolution) { $resCfg = $Resolution }
if ($resCfg -eq 'auto') { if ($hw.VramMiB -ge 12000) { $resCfg = '2560x1440' } else { $resCfg = '1920x1080' } }
$resolutions = @('3840x2160', '2560x1440', '1920x1080', '1664x936', '1280x720')
Assert-VoltValue 'resolution' $resCfg $resolutions

$console = Get-VoltValue $cfg 'launch' 'console' 'series-x'
if ($SeriesS) { $console = 'series-s' }
Assert-VoltValue 'console' $console @('series-x', 'series-s')

$fps = Get-VoltValue $cfg 'launch' 'fps_cap' '60'
Assert-VoltValue 'fps_cap' $fps @('30', '40', '60')
$introCfg = $Intro -or ((Get-VoltValue $cfg 'launch' 'intro' 'off') -eq 'on')
$shaderWait = Get-VoltValue $cfg 'launch' 'shader_wait' 'full'
Assert-VoltValue 'shader_wait' $shaderWait @('full', 'skip')
$recThreads = Get-VoltValue $cfg 'launch' 'recording_threads' 'default'
Assert-VoltValue 'recording_threads' $recThreads @() '^(default|[5-8])$'

$gain = Get-VoltValue $cfg 'audio' 'gain' '1'
Assert-VoltValue 'audio gain' $gain @() '^(default|[0-4](\.[0-9]+)?)$'
$reverb = Get-VoltValue $cfg 'audio' 'reverb' 'on'
Assert-VoltValue 'audio reverb' $reverb @('on', 'off')

$keyboard = Get-VoltValue $cfg 'input' 'keyboard' 'on'
Assert-VoltValue 'keyboard' $keyboard @('on', 'off')
$sens = Get-VoltValue $cfg 'input' 'mouse_sensitivity' 'default'
Assert-VoltValue 'mouse_sensitivity' $sens @() '^(default|0\.[0-9]{1,6})$'

$texDetail = Get-VoltValue $cfg 'textures' 'detail' 'full'
Assert-VoltValue 'texture detail' $texDetail @('full', '1 level down', '2 levels down')
$budget = Get-VoltValue $cfg 'textures' 'budget' 'default'
Assert-VoltValue 'stream budget' $budget @() '^(default|[1-9][0-9]{0,6})$'
$upg = Get-VoltValue $cfg 'textures' 'upgrades_per_frame' '10'
Assert-VoltValue 'upgrades_per_frame' $upg @('1', '2', '5', '10', '20', '40')

# ---------------- Menu ----------------
if (-not $NoMenu -and -not $Preset -and -not $Resolution -and -not $SeriesS) {
    $presetNames = @('performance', 'balanced', 'quality')
    $defPreset = $presetNames.IndexOf($presetCfg) + 1
    $idx = Read-VoltChoice 'Quality preset' @('Performance (max FPS)', 'Balanced (recommended)', 'Quality (may drop below 40)') $defPreset
    $presetCfg = $presetNames[$idx]
    $defRes = $resolutions.IndexOf($resCfg) + 1
    $ridx = Read-VoltChoice 'Resolution' $resolutions $defRes
    $resCfg = $resolutions[$ridx]
    $defConsole = 1
    if ($console -eq 'series-s') { $defConsole = 2 }
    $cidx = Read-VoltChoice 'Console profile' @('Series X', 'Series S') $defConsole
    $console = @('series-x', 'series-s')[$cidx]
    Set-VoltIniValue $launcherIni 'preset' $presetCfg
    Set-VoltIniValue $launcherIni 'resolution' $resCfg
    Set-VoltIniValue $launcherIni 'console' $console
    Write-VoltLog "choices saved to launcher.ini" 'DarkGray'
}

# ---------------- Effective settings ----------------
if (-not $presets.Contains($presetCfg)) { throw "preset '$presetCfg' not found in presets.ini" }
$settings = [ordered]@{}
foreach ($k in $presets[$presetCfg].Keys) { $settings[$k] = $presets[$presetCfg][$k] }
$settings['texture_detail'] = $texDetail
$settings['max_tex_upgrades_per_frame'] = $upg

$hashInput = ($settings.GetEnumerator() | Sort-Object Key | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join "`n"
$sha = [Security.Cryptography.SHA256]::Create()
$hash = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($hashInput))).Replace('-', '')

if ($DryRun) {
    Write-Host '--- DRY RUN (nothing written, game not started) ---' -ForegroundColor Green
    Write-Host ("  engine   : {0}" -f $engine)
    Write-Host ("  game     : {0}" -f $gamedir)
    Write-Host ("  preset   : {0} ({1} keys)" -f $presetCfg, $settings.Count)
    Write-Host ("  console  : {0} | resolution: {1} | fps cap: {2}" -f $console, $resCfg, $fps)
    Write-Host ("  cache    : {0}" -f $cacheDir)
    Write-Host ("  audio    : gain={0}, reverb={1}" -f $gain, $reverb)
    Write-Host ("  textures : detail={0}, budget={1}, upgrades/frame={2}" -f $texDetail, $budget, $upg)
    Write-Host '  settings :'
    foreach ($k in $settings.Keys) { Write-Host ("    {0} = {1}" -f $k, $settings[$k]) }
    Write-Host '--- END DRY RUN ---' -ForegroundColor Green
    exit 0
}

# ---------------- Apply settings (once per profile change) ----------------
$hashFile = Join-Path $stateDir 'applied.hash'
$old = ''
if (Test-Path -LiteralPath $hashFile) { $old = (Get-Content -LiteralPath $hashFile -TotalCount 1).Trim() }
if ($old -ne $hash -or $ForceApply) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $bak = Join-Path $backupDir "settings.ini.$stamp"
    Copy-Item -LiteralPath $shared.Settings -Destination $bak -Force
    $text = [IO.File]::ReadAllText($shared.Settings, [Text.Encoding]::UTF8)
    foreach ($k in $settings.Keys) {
        $pattern = '(?m)^(' + [regex]::Escape($k) + '[ \t]*=[ \t]*)[^\r\n]*'
        if (-not [regex]::IsMatch($text, $pattern)) { throw "unknown settings key: $k" }
        $text = [regex]::Replace($text, $pattern, '${1}' + $settings[$k])
    }
    [IO.File]::WriteAllText($shared.Settings, $text, (New-Object Text.UTF8Encoding($false)))
    $hash | Set-Content -LiteralPath $hashFile -Encoding ASCII
    $olds = @(Get-ChildItem -LiteralPath $backupDir -Filter 'settings.ini.*' -File | Sort-Object LastWriteTime -Descending | Select-Object -Skip 10)
    foreach ($o in $olds) { Remove-Item -LiteralPath $o.FullName -Force -ErrorAction SilentlyContinue }
    Write-VoltLog "applied '$presetCfg' to settings.ini ($($settings.Count) keys), backup: $(Split-Path -Leaf $bak)" 'Green'
} else {
    Write-VoltLog "settings.ini already matches '$presetCfg': keeping your in-game F10 changes" 'DarkGray'
}

if ($ApplyOnly) {
    Write-VoltLog "settings prepared ('$presetCfg'), game not started" 'Green'
    exit 0
}

# ---------------- Environment ----------------
Get-ChildItem env:LARP_* | ForEach-Object { Remove-Item "env:$($_.Name)" }
$env:LARP_CACHE_DIR = $cacheDir
$env:LARP_DATA_DIR = $shared.Data
$env:LARP_FRAME_RATE = $fps
if ($reverb -eq 'off') { $env:LARP_DSP_CONVOLVE = '0' }
if ($gain -ne 'default') { $env:LARP_DSP_GAIN = $gain }
if ($recThreads -ne 'default') { $env:LARP_SUBRENDER_WORKERS = $recThreads }
if ($keyboard -eq 'on') { $env:LARP_KEYBOARD = '1' }
if ($sens -ne 'default') { $env:LARP_MOUSE_SENS = $sens }
if ($shaderWait -eq 'skip') { $env:LARP_PIPELINE_WAIT = '0' }
$env:LARP_RESOLUTION = $resCfg
$env:LARP_TEXTURE_DETAIL = $texDetail
$binDir = Split-Path -Parent $engine
$env:LARP_DLSS_PATH = Join-Path $binDir 'dlss'
$env:LARP_FSR_PATH = Join-Path $binDir 'fsr'
$mfg = Join-Path $binDir 'mfg\MFGUnlocker.dll'
if (Test-Path -LiteralPath $mfg) { $env:LARP_MFG_UNLOCKER = $mfg; Write-VoltLog 'MFG Unlocker detected and enabled' 'DarkGray' }

# ---------------- Start ----------------
$title = Join-Path $gamedir 'game_scarlett_master.exe'
$args_ = @('run', "`"$title`"", '--execute')
if ($console -eq 'series-s') { $args_ += @('--console', 'series-s') }
if ($budget -ne 'default') { $args_ += @('--stream-budget', $budget) }
$args_ += '--'
if (-not $introCfg) { $args_ += '-skipToIIS' }

Write-VoltLog ("starting {0} as {1}, {2}, preset {3}, cap {4} fps" -f $title, $console, $resCfg, $presetCfg, $fps) 'Cyan'
Set-Location $engineHome
$gameLog = Join-Path $logDir 'game.log'
$p = Start-Process -FilePath $engine -ArgumentList $args_ -NoNewWindow -PassThru `
    -RedirectStandardOutput $gameLog -RedirectStandardError "$gameLog.err"
$null = $p.Handle
$p.WaitForExit()
if (Test-Path "$gameLog.err") {
    Get-Content "$gameLog.err" | Add-Content $gameLog
    Remove-Item "$gameLog.err" -Force
}
Write-VoltLog "game exited with code $($p.ExitCode)"
exit $p.ExitCode
