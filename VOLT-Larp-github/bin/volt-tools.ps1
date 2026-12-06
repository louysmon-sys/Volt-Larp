# VOLT-Larp v2 - toolbox: benchmark, saves, cache, installs, verify, mods.
# Standalone (toolbox.cmd) or dot-sourced for its functions. ASCII only.
param(
    [switch]$Benchmark,
    [int]$Seconds = 45,
    [switch]$Saves,
    [switch]$Cache,
    [switch]$Installs,
    [switch]$Verify,
    [switch]$Mods,
    [switch]$Menu
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$script:VoltLog = Join-Path $root 'logs\volt.log'
New-Item -ItemType Directory -Force (Join-Path $root 'logs'), (Join-Path $root 'backup'), (Join-Path $root 'saves') | Out-Null
. (Join-Path $PSScriptRoot 'volt-core.ps1')

function Get-VoltFpsFromTitle {
    $p = Get-Process larp -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | Select-Object -First 1
    if (-not $p) { return $null }
    if ($p.MainWindowTitle -match '(\d+(?:\.\d+)?)\s*fps') { return [double]$matches[1] }
    return $null
}

function Invoke-VoltBenchmark {
    param([int]$Duration = 45)
    $p = Get-Process larp -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle } | Select-Object -First 1
    if (-not $p) { Write-Host 'Start the game first (start.cmd), then run the benchmark.' -ForegroundColor Yellow; return }
    Write-Host ''
    Write-Host "Sampling the title bar FPS for $Duration s. Play normally during the sample." -ForegroundColor Cyan
    Write-Host 'The title shows the RENDERED fps (before frame generation).' -ForegroundColor DarkGray
    $samples = [System.Collections.Generic.List[double]]::new()
    $deadline = (Get-Date).AddSeconds($Duration)
    $last = -1
    while ((Get-Date) -lt $deadline) {
        $fps = Get-VoltFpsFromTitle
        if ($null -ne $fps) {
            $samples.Add($fps)
            $show = [int][math]::Round($fps)
            if ($show -ne $last) { Write-Host ("  {0,3} fps" -f $show) -ForegroundColor DarkGray; $last = $show }
        }
        Start-Sleep -Milliseconds 500
    }
    if ($samples.Count -lt 10) { Write-Host 'Not enough samples (need at least 10).' -ForegroundColor Red; return }
    $sorted = @($samples | Sort-Object)
    $avg = ($samples | Measure-Object -Average).Average
    $min = $sorted[0]
    $max = $sorted[$sorted.Count - 1]
    $take = [math]::Max(1, [int][math]::Floor($sorted.Count * 0.01))
    $low = ($sorted | Select-Object -First $take | Measure-Object -Average).Average
    $over40 = @($samples | Where-Object { $_ -ge 40 }).Count
    $pct = 100.0 * $over40 / $samples.Count
    Write-Host ''
    Write-Host '--- BENCHMARK RESULT ---' -ForegroundColor Green
    Write-Host ("  samples   : {0} over {1} s" -f $samples.Count, $Duration)
    Write-Host ("  average   : {0:N1} fps" -f $avg)
    Write-Host ("  1% low    : {0:N1} fps" -f $low)
    Write-Host ("  min / max : {0:N0} / {1:N0} fps" -f $min, $max)
    Write-Host ("  >= 40 fps : {0:N0}% of the time" -f $pct)
    if ($avg -ge 55 -and $low -ge 35) {
        Write-Host '  VERDICT: plenty of headroom. Try Balanced or Quality.' -ForegroundColor Green
    } elseif ($avg -ge 40 -and $low -ge 22) {
        Write-Host '  VERDICT: correct. Keep this preset, or enable frame gen 2x for safety.' -ForegroundColor Green
    } else {
        Write-Host '  VERDICT: below target. Use Performance + 1920x1080 + Series S.' -ForegroundColor Yellow
    }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $report = Join-Path $root "logs\benchmark-$stamp.txt"
    $lines = @(
        "VOLT-Larp benchmark - $stamp",
        "samples=$($samples.Count) duration=${Duration}s",
        "average=$([math]::Round($avg,2))",
        "1pct_low=$([math]::Round($low,2))",
        "min=$min max=$max",
        "pct_ge_40=$([math]::Round($pct,1))"
    )
    [IO.File]::WriteAllLines($report, $lines, (New-Object Text.UTF8Encoding($false)))
    Write-Host "  report: $report"
    Write-Host '--- END ---' -ForegroundColor Green
}

function Get-VoltSavesPath {
    return Join-Path $env:APPDATA 'GimzzyLarp\data\7952987A\saves'
}

function Show-VoltSaves {
    $path = Get-VoltSavesPath
    Write-Host ''
    Write-Host "Saves: $path" -ForegroundColor Cyan
    if (-not (Test-Path -LiteralPath $path)) { Write-Host '  (not created yet)' -ForegroundColor Yellow; return }
    $dirs = @(Get-ChildItem -LiteralPath $path -Directory -Recurse -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8)
    foreach ($d in $dirs) {
        $size = (Get-ChildItem -LiteralPath $d.FullName -File -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
        Write-Host ("  {0:yyyy-MM-dd HH:mm}  {1,8:N0} B  {2}" -f $d.LastWriteTime, $size, $d.FullName.Replace($path, ''))
    }
    $backups = @(Get-ChildItem -LiteralPath (Join-Path $root 'saves') -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
    Write-Host ''
    Write-Host 'Backups made by VOLT-Larp:' -ForegroundColor Cyan
    foreach ($b in $backups) {
        $size = (Get-ChildItem -LiteralPath $b.FullName -File -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
        Write-Host ("  {0}  {1:N0} B" -f $b.Name, $size)
    }
    if ($backups.Count -eq 0) { Write-Host '  (none yet)' -ForegroundColor DarkGray }
}

function Backup-VoltSaves {
    $path = Get-VoltSavesPath
    if (-not (Test-Path -LiteralPath $path)) { Write-Host 'No saves to back up.' -ForegroundColor Yellow; return }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $dest = Join-Path $root "saves\$stamp"
    robocopy $path $dest /E /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
    $size = (Get-ChildItem -LiteralPath $dest -File -Recurse | Measure-Object -Property Length -Sum).Sum
    Write-VoltLog "saves backed up to $dest ($([math]::Round($size / 1MB, 1)) MB)" 'Green'
}

function Restore-VoltSaves {
    param([string]$Name = '')
    $path = Get-VoltSavesPath
    $backups = @(Get-ChildItem -LiteralPath (Join-Path $root 'saves') -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
    if ($backups.Count -eq 0) { Write-Host 'No save backup found.' -ForegroundColor Yellow; return }
    if (-not $Name) { $Name = $backups[0].Name }
    $src = Join-Path $root "saves\$Name"
    if (-not (Test-Path -LiteralPath $src)) { throw "backup not found: $Name" }
    Backup-VoltSaves
    robocopy $src $path /E /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE)" }
    Write-VoltLog "saves restored from $Name (current saves backed up first)" 'Green'
}

function Get-VoltCacheInfo {
    $engine = Find-VoltEngine -Root $root
    $engineHome = if ($engine) { Split-Path -Parent (Split-Path -Parent $engine) } else { $root }
    $default = Join-Path $engineHome 'cache'
    $pick = Join-Path $env:APPDATA 'GimzzyLarp\cache-dir.txt'
    $dir = Resolve-VoltCache -Pick $pick -Default $default
    $files = @(Get-ChildItem -LiteralPath $dir -File -Recurse -ErrorAction SilentlyContinue)
    $size = ($files | Measure-Object -Property Length -Sum).Sum
    return [pscustomobject]@{ Dir = $dir; Files = $files.Count; SizeGB = [math]::Round($size / 1GB, 2); Pick = $pick }
}

function Show-VoltCache {
    $c = Get-VoltCacheInfo
    Write-Host ''
    Write-Host "Shader cache: $($c.Dir)" -ForegroundColor Cyan
    Write-Host ("  {0} files, {1} GB" -f $c.Files, $c.SizeGB)
    $q = Split-Path -Qualifier $c.Dir
    if ($q) {
        $d = Get-PSDrive -Name ($q.TrimEnd(':')) -ErrorAction SilentlyContinue
        if ($d) { Write-Host ("  free on {0}: {1:N0} GB" -f $q, ($d.Free / 1GB)) }
    }
    if ($c.SizeGB -lt 3) { Write-Host '  Still compiling: expect stutter until the cache is complete.' -ForegroundColor Yellow }
}

function Move-VoltCache {
    Write-Host ''
    Write-Host 'Close the game before moving the cache.' -ForegroundColor Red
    $c = Get-VoltCacheInfo
    Write-Host "Current: $($c.Dir) ($($c.SizeGB) GB)"
    $to = "$(Read-Host 'Target folder, e.g. D:\LarpCache (Enter = cancel)')".Trim().Trim('"')
    if (-not $to) { return }
    if (-not ($to -match '^[A-Za-z]:\\')) { throw 'Type a full path like D:\LarpCache' }
    if (-not (Test-Path -LiteralPath (Split-Path -Qualifier $to))) { throw 'That drive does not exist' }
    $target = Join-Path $to 'GimzzyLarpCache'
    if ((Test-Path -LiteralPath $target) -and @(Get-ChildItem -LiteralPath $target -Force).Count -gt 0) { throw "$target is not empty" }
    New-Item -ItemType Directory -Force (Split-Path -Parent $c.Pick), $target | Out-Null
    robocopy $c.Dir $target /E /MOVE /NFL /NDL /NJH /NJS /NP /R:1 /W:1 | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy failed ($LASTEXITCODE): cache is split between both folders" }
    $value = if ($target -eq (Join-Path (Split-Path -Parent (Split-Path -Parent (Find-VoltEngine -Root $root))) 'cache')) { 'default' } else { $target }
    Set-Content -LiteralPath $c.Pick -Encoding UTF8 -Value $value
    Write-VoltLog "cache moved to $target" 'Green'
}

function Get-VoltInstalls {
    $roots = @($root, (Split-Path -Parent $root), (Join-Path $env:USERPROFILE 'Downloads'))
    $found = [System.Collections.Generic.List[object]]::new()
    foreach ($base in $roots) {
        if (-not $base -or -not (Test-Path -LiteralPath $base)) { continue }
        $dirs = @(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'larp|Gimzzy' })
        foreach ($d in $dirs) {
            foreach ($cand in @((Join-Path $d.FullName 'bin\larp.exe'), (Join-Path $d.FullName 'larp.exe'))) {
                if (Test-Path -LiteralPath $cand) {
                    $item = [pscustomobject]@{
                        Name = $d.Name
                        Bin  = Split-Path -Parent $cand
                        Exe  = (Resolve-Path -LiteralPath $cand).Path
                        Size = [math]::Round((Get-Item -LiteralPath $cand).Length / 1MB, 1)
                    }
                    if (-not ($found | Where-Object { $_.Exe -eq $item.Exe })) { $found.Add($item) }
                    break
                }
            }
        }
    }
    return $found
}

function Show-VoltInstalls {
    $list = Get-VoltInstalls
    Write-Host ''
    Write-Host 'Detected larp engines:' -ForegroundColor Cyan
    for ($i = 0; $i -lt $list.Count; $i++) {
        Write-Host ("  {0}. {1}  ({2} MB)" -f ($i + 1), $list[$i].Exe, $list[$i].Size)
    }
    if ($list.Count -eq 0) { Write-Host '  (none)' -ForegroundColor Yellow }
    $file = Join-Path $root 'config\installs.ini'
    if (Test-Path -LiteralPath $file) { Write-Host "  active override: $((Get-Content -LiteralPath $file -Encoding UTF8 | Select-String '^engine =').Line)" -ForegroundColor DarkGray }
}

function Set-VoltInstall {
    $list = Get-VoltInstalls
    if ($list.Count -eq 0) { Write-Host 'No engine found.' -ForegroundColor Yellow; return }
    $a = "$(Read-Host 'Number of the engine to use (Enter = cancel)')".Trim()
    $n = 0
    if (-not $a -or -not [int]::TryParse($a, [ref]$n) -or $n -lt 1 -or $n -gt $list.Count) { return }
    $file = Join-Path $root 'config\installs.ini'
    $text = "[active]`r`nengine = $($list[$n - 1].Exe)`r`n"
    [IO.File]::WriteAllText($file, $text, (New-Object Text.UTF8Encoding($false)))
    Write-VoltLog "engine override: $($list[$n - 1].Exe)" 'Green'
}

function Clear-VoltInstall {
    $file = Join-Path $root 'config\installs.ini'
    if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file -Force; Write-VoltLog 'engine override removed' 'Green' }
}

function Test-VoltIntegrity {
    $engine = Find-VoltEngine -Root $root
    $bin = if ($engine) { Split-Path -Parent $engine } else { '' }
    $gamedir = Find-VoltGame -Root $root -Engine $engine
    $shared = Get-VoltSharedDirs
    $checks = [ordered]@{}
    $checks['launcher scripts'] = (Test-Path (Join-Path $PSScriptRoot 'volt.ps1')) -and (Test-Path (Join-Path $PSScriptRoot 'volt-core.ps1'))
    $checks['config files'] = (Test-Path (Join-Path $root 'config\launcher.ini')) -and (Test-Path (Join-Path $root 'config\presets.ini'))
    $checks['engine larp.exe'] = [bool]$engine
    $checks['game exe'] = [bool]$gamedir
    $checks['settings.ini'] = Test-Path -LiteralPath $shared.Settings
    foreach ($f in @('dxgi.dll', 'SDL3.dll', 'D3D12\D3D12Core.dll')) { $checks["bin\$f"] = [bool]$bin -and (Test-Path (Join-Path $bin $f)) }
    foreach ($d in @('dlss', 'fsr', 'D3D12')) { $checks["folder $d"] = [bool]$bin -and (Test-Path (Join-Path $bin $d)) }
    if (Test-Path -LiteralPath $shared.Settings) {
        $text = [IO.File]::ReadAllText($shared.Settings, [Text.Encoding]::UTF8)
        $keys = @('upscaler', 'upscaler_mode', 'frame_generation', 'reflex', 'texture_detail', 'motion_blur')
        foreach ($k in $keys) { $checks["key $k"] = [regex]::IsMatch($text, '(?m)^(' + [regex]::Escape($k) + '[ \t]*=[ \t]*)') }
    }
    $bad = 0
    foreach ($k in $checks.Keys) {
        $ok = $checks[$k]
        if (-not $ok) { $bad++ }
        Write-Host ("  [{0}] {1}" -f $(if ($ok) { 'OK' } else { 'MISSING' }), $k) -ForegroundColor $(if ($ok) { 'Green' } else { 'Red' })
    }
    Write-Host ''
    if ($bad -eq 0) { Write-Host 'INTEGRITY: OK' -ForegroundColor Green } else { Write-Host "INTEGRITY: $bad problem(s)" -ForegroundColor Red }
}

function Show-VoltMods {
    $engine = Find-VoltEngine -Root $root
    $bin = if ($engine) { Split-Path -Parent $engine } else { '' }
    Write-Host ''
    Write-Host 'Optional mods:' -ForegroundColor Cyan
    $mfg = Join-Path $bin 'mfg\MFGUnlocker.dll'
    Write-Host ("  MFG Unlocker : {0}" -f $(if (Test-Path -LiteralPath $mfg) { 'present (auto enabled)' } else { 'absent - put MFGUnlocker.dll in bin\mfg' }))
    $uwFrom = Join-Path $bin 'ultrawide\dxgi.dll'
    $uwTo = Join-Path $bin 'dxgi.dll'
    Write-Host ("  VI-Ultrawide : source {0}, active {1}" -f `
        $(if (Test-Path -LiteralPath $uwFrom) { 'yes' } else { 'no' }), `
        $(if (Test-Path -LiteralPath $uwTo) { 'YES' } else { 'no' }))
    Write-Host '  Use the "Toggle ultrawide" option in the toolbox menu.' -ForegroundColor DarkGray
}

function Toggle-VoltUltrawide {
    $engine = Find-VoltEngine -Root $root
    $bin = Split-Path -Parent $engine
    $from = Join-Path $bin 'ultrawide\dxgi.dll'
    $to = Join-Path $bin 'dxgi.dll'
    if (-not (Test-Path -LiteralPath $from)) { Write-Host 'No ultrawide dxgi.dll in bin\ultrawide.' -ForegroundColor Yellow; return }
    if (Test-Path -LiteralPath $to) {
        Remove-Item -LiteralPath $to -Force
        Write-VoltLog 'ultrawide disabled' 'Green'
    } else {
        Copy-Item -LiteralPath $from -Destination $to -Force
        Write-VoltLog 'ultrawide enabled (experimental, may crash)' 'Yellow'
    }
}

function Show-VoltToolboxMenu {
    while ($true) {
        Write-Host ''
        Write-Host '===== VOLT-Larp TOOLBOX =====' -ForegroundColor Cyan
        Write-Host '  1. Benchmark (FPS from the running game)'
        Write-Host '  2. Saves: list / backup / restore'
        Write-Host '  3. Shader cache: info / move'
        Write-Host '  4. Engines: detect / choose active build'
        Write-Host '  5. Integrity check'
        Write-Host '  6. Mods: status / toggle ultrawide'
        Write-Host '  0. Back'
        $a = "$(Read-Host 'Number')".Trim()
        switch ($a) {
            '1' { $s = "$(Read-Host 'Seconds (Enter = 45)')".Trim(); $n = 45; if ($s -and [int]::TryParse($s, [ref]$n)) { Invoke-VoltBenchmark -Duration $n } else { Invoke-VoltBenchmark -Duration 45 } }
            '2' {
                Show-VoltSaves
                $b = "$(Read-Host 'B = backup, R = restore latest, Enter = back')".Trim().ToUpperInvariant()
                if ($b -eq 'B') { Backup-VoltSaves }
                elseif ($b -eq 'R') { Restore-VoltSaves }
            }
            '3' {
                Show-VoltCache
                $b = "$(Read-Host 'M = move cache, Enter = back')".Trim().ToUpperInvariant()
                if ($b -eq 'M') { Move-VoltCache }
            }
            '4' {
                Show-VoltInstalls
                $b = "$(Read-Host 'Number = use, C = clear override, Enter = back')".Trim().ToUpperInvariant()
                if ($b -eq 'C') { Clear-VoltInstall } elseif ($b -match '^\d+$') { Set-VoltInstall }
            }
            '5' { Test-VoltIntegrity }
            '6' {
                Show-VoltMods
                $b = "$(Read-Host 'U = toggle ultrawide, Enter = back')".Trim().ToUpperInvariant()
                if ($b -eq 'U') { Toggle-VoltUltrawide }
            }
            '0' { return }
            default { Write-Host 'Try 0 to 6.' -ForegroundColor Yellow }
        }
    }
}

if ($Benchmark) { Invoke-VoltBenchmark -Duration $Seconds; exit 0 }
if ($Saves) { Show-VoltSaves; exit 0 }
if ($Cache) { Show-VoltCache; exit 0 }
if ($Installs) { Show-VoltInstalls; exit 0 }
if ($Verify) { Test-VoltIntegrity; exit 0 }
if ($Mods) { Show-VoltMods; exit 0 }
if ($Menu) { Show-VoltToolboxMenu; exit 0 }
