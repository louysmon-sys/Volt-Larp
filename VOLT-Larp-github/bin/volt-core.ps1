# VOLT-Larp - core helpers. ASCII only (Windows PowerShell 5.1 compatible).
# Dot-sourced by volt.ps1.

function Read-VoltIni {
    param([Parameter(Mandatory = $true)][string]$Path)
    $sections = [ordered]@{}
    $sections[''] = [ordered]@{}
    $current = ''
    foreach ($raw in [IO.File]::ReadAllLines($Path, [Text.Encoding]::UTF8)) {
        $line = $raw.Trim()
        if (-not $line -or $line.StartsWith(';') -or $line.StartsWith('#') -or $line.StartsWith('//')) { continue }
        if ($line.StartsWith('[') -and $line.EndsWith(']')) {
            $current = $line.Substring(1, $line.Length - 2).Trim()
            if (-not $sections.Contains($current)) { $sections[$current] = [ordered]@{} }
            continue
        }
        $i = $line.IndexOf('=')
        if ($i -lt 1) { continue }
        $k = $line.Substring(0, $i).Trim().ToLowerInvariant()
        $v = $line.Substring($i + 1).Trim()
        foreach ($marker in @(' ;', ' #', ' //')) {
            $j = $v.IndexOf($marker)
            if ($j -ge 0) { $v = $v.Substring(0, $j).Trim() }
        }
        if (-not $sections.Contains($current)) { $sections[$current] = [ordered]@{} }
        $sections[$current][$k] = $v
    }
    return $sections
}

function Get-VoltValue {
    param($Ini, [string]$Section, [string]$Key, [string]$Default)
    $s = $Key.ToLowerInvariant()
    if ($Ini.Contains($Section) -and $Ini[$Section].Contains($s)) { return [string]$Ini[$Section][$s] }
    return $Default
}

function Set-VoltIniValue {
    param([string]$Path, [string]$Key, [string]$Value)
    $text = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
    $pattern = '(?m)^(' + [regex]::Escape($Key) + '[ \t]*=[ \t]*)[^\r\n]*'
    if ([regex]::IsMatch($text, $pattern)) {
        $text = [regex]::Replace($text, $pattern, '${1}' + $Value)
    } else {
        if (-not $text.EndsWith("`n")) { $text += "`r`n" }
        $text += "$Key = $Value`r`n"
    }
    [IO.File]::WriteAllText($Path, $text, (New-Object Text.UTF8Encoding($false)))
}

function Write-VoltLog {
    param([string]$Message, [string]$Color = 'Gray')
    $stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $line = "[$stamp] $Message"
    Write-Host $line -ForegroundColor $Color
    try { Add-Content -LiteralPath $script:VoltLog -Value $line -Encoding UTF8 } catch { }
}

function Assert-VoltValue {
    param([string]$Name, [string]$Value, [string[]]$Allowed = @(), [string]$Pattern = '')
    if ($Pattern) {
        if ($Value -notmatch $Pattern) { throw "$Name = '$Value' is not valid (expected $Pattern)" }
    } elseif ($Allowed.Count -gt 0 -and $Allowed -notcontains $Value) {
        throw "$Name = '$Value' is not valid (expected $($Allowed -join ', '))"
    }
}

function Read-VoltChoice {
    param([string]$Title, [string[]]$Items, [int]$Default)
    Write-Host ''
    Write-Host $Title -ForegroundColor Cyan
    for ($i = 0; $i -lt $Items.Count; $i++) { Write-Host ("  {0}. {1}" -f ($i + 1), $Items[$i]) }
    while ($true) {
        $a = "$(Read-Host ("Number (Enter = {0})" -f $Default))".Trim()
        if (-not $a) { return $Default - 1 }
        $n = 0
        if ([int]::TryParse($a, [ref]$n) -and $n -ge 1 -and $n -le $Items.Count) { return $n - 1 }
        Write-Host "Type a number from 1 to $($Items.Count)."
    }
}

function Get-VoltSharedDirs {
    $homeDir = Join-Path $env:APPDATA 'GimzzyLarp'
    return [pscustomobject]@{
        Home     = $homeDir
        Cache    = Join-Path $homeDir 'cache-dir.txt'
        Data     = Join-Path $homeDir 'data'
        Settings = Join-Path $homeDir 'data\7952987A\settings.ini'
    }
}

function Get-VoltHardware {
    $gpu = 'unknown'
    $vram = 0
    $driver = ''
    try {
        $smi = & nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader,nounits 2>$null
        if ($LASTEXITCODE -eq 0 -and $smi) {
            $parts = @($smi -split ',') | ForEach-Object { $_.Trim() }
            if ($parts.Count -ge 3) {
                $gpu = [string]$parts[0]
                $vram = [int]$parts[1]
                $driver = [string]$parts[2]
            }
        }
    } catch { }
    if ($gpu -eq 'unknown') {
        try {
            $vc = Get-CimInstance Win32_VideoController | Select-Object -First 1
            if ($vc) {
                $gpu = [string]$vc.Name
                if ($vc.AdapterRAM -gt 0) { $vram = [int][math]::Round($vc.AdapterRAM / 1MB) }
                $driver = [string]$vc.DriverVersion
            }
        } catch { }
    }
    $cpu = 'unknown'
    $threads = 0
    try {
        $p = Get-CimInstance Win32_Processor | Select-Object -First 1
        if ($p) { $cpu = [string]$p.Name; $threads = [int]$p.NumberOfLogicalProcessors }
    } catch { }
    $ram = 0
    try { $ram = [int][math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB) } catch { }
    return [pscustomobject]@{ Gpu = $gpu; VramMiB = $vram; Driver = $driver; Cpu = $cpu; Threads = $threads; RamGB = $ram }
}

function Get-VoltRecommendedPreset {
    param($Hw)
    if ($Hw.VramMiB -ge 12000 -and $Hw.RamGB -ge 16 -and $Hw.Gpu -match 'RTX') {
        if ($Hw.Gpu -match 'RTX (50[7-9]0|40[8-9]0|5080|5090)') { return 'quality' }
        return 'balanced'
    }
    if ($Hw.VramMiB -ge 8000) { return 'balanced' }
    return 'performance'
}

function Find-VoltEngine {
    param([string]$Root)
    $candidates = @(
        (Join-Path $Root 'bin\larp.exe'),
        (Join-Path (Split-Path -Parent $Root) 'Gimzzy-Larp\bin\larp.exe'),
        (Join-Path $Root 'Gimzzy-Larp\bin\larp.exe')
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath $c)) { return (Resolve-Path -LiteralPath $c).Path }
    }
    $dir = $Root
    for ($i = 0; $i -lt 4; $i++) {
        $c = Join-Path $dir 'Gimzzy-Larp\bin\larp.exe'
        if (Test-Path -LiteralPath $c) { return (Resolve-Path -LiteralPath $c).Path }
        $parent = Split-Path -Parent $dir
        if (-not $parent -or $parent -eq $dir) { break }
        $dir = $parent
    }
    return ''
}

function Find-VoltGame {
    param([string]$Root, [string]$Engine)
    if ($Engine) {
        $engineHome = Split-Path -Parent (Split-Path -Parent $Engine)
        $hint = Join-Path $engineHome 'game-dir.txt'
        if (Test-Path -LiteralPath $hint) {
            $p = (Get-Content -LiteralPath $hint -TotalCount 1).Trim().Trim('"')
            if ($p -and (Test-Path -LiteralPath (Join-Path $p 'game_scarlett_master.exe'))) { return $p }
        }
    }
    $dir = $Root
    for ($i = 0; $i -lt 5; $i++) {
        $t = Join-Path $dir 'game_scarlett_master.exe'
        if (Test-Path -LiteralPath $t) { return $dir }
        $parent = Split-Path -Parent $dir
        if (-not $parent -or $parent -eq $dir) { break }
        $dir = $parent
    }
    return ''
}

function Resolve-VoltCache {
    param([string]$Pick, [string]$Default)
    if (Test-Path -LiteralPath $Pick) {
        $v = (Get-Content -LiteralPath $Pick -Encoding UTF8 -TotalCount 1).Trim()
        if ($v -eq 'default') { return $Default }
        if ($v -and (Test-Path -LiteralPath $v)) { return $v }
    }
    return $Default
}
