# VOLT-Larp v2 - optional WinForms dashboard. ASCII only.
param([switch]$SelfTest)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'volt-core.ps1')

$hw = Get-VoltHardware
$engine = Find-VoltEngine -Root $root
$recommended = Get-VoltRecommendedPreset -Hw $hw
$cfg = Read-VoltIni -Path (Join-Path $root 'config\launcher.ini')
$curPreset = Get-VoltValue $cfg 'launch' 'preset' 'auto'
if ($curPreset -eq 'auto') { $curPreset = $recommended }
$curRes = Get-VoltValue $cfg 'launch' 'resolution' 'auto'
if ($curRes -eq 'auto') { $curRes = '1920x1080' }
$curConsole = Get-VoltValue $cfg 'launch' 'console' 'series-x'
$resolutions = @('3840x2160', '2560x1440', '1920x1080', '1664x936', '1280x720')

$form = New-Object System.Windows.Forms.Form
$form.Text = 'VOLT-Larp v2 - Launcher'
$form.Size = New-Object System.Drawing.Size(700, 560)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.BackColor = [System.Drawing.Color]::FromArgb(24, 24, 32)
$form.ForeColor = [System.Drawing.Color]::White
$font = New-Object System.Drawing.Font('Segoe UI', 9)
$form.Font = $font

$title = New-Object System.Windows.Forms.Label
$title.Text = 'V O L T - L a r p   v2'
$title.Location = New-Object System.Drawing.Point(20, 14)
$title.Size = New-Object System.Drawing.Size(640, 32)
$title.Font = New-Object System.Drawing.Font('Segoe UI', 17, [System.Drawing.FontStyle]::Bold)
$title.ForeColor = [System.Drawing.Color]::Cyan
$form.Controls.Add($title)

$hwLabel = New-Object System.Windows.Forms.Label
$hwLabel.Location = New-Object System.Drawing.Point(20, 50)
$hwLabel.Size = New-Object System.Drawing.Size(640, 48)
$hwLabel.Text = ("{0}  |  {1} MiB VRAM  |  {2} threads  |  {3} GB RAM`nRecommended preset: {4}" -f $hw.Gpu, $hw.VramMiB, $hw.Threads, $hw.RamGB, $recommended)
$hwLabel.ForeColor = [System.Drawing.Color]::FromArgb(180, 190, 210)
$form.Controls.Add($hwLabel)

$grpPreset = New-Object System.Windows.Forms.GroupBox
$grpPreset.Text = 'Quality preset'
$grpPreset.Location = New-Object System.Drawing.Point(20, 105)
$grpPreset.Size = New-Object System.Drawing.Size(300, 120)
$form.Controls.Add($grpPreset)

$rbPerf = New-Object System.Windows.Forms.RadioButton
$rbPerf.Text = 'Performance  (max FPS)'
$rbPerf.Location = New-Object System.Drawing.Point(15, 25)
$rbPerf.Size = New-Object System.Drawing.Size(270, 22)
$rbPerf.Checked = ($curPreset -eq 'performance')
$grpPreset.Controls.Add($rbPerf)

$rbBal = New-Object System.Windows.Forms.RadioButton
$rbBal.Text = 'Balanced  (recommended)'
$rbBal.Location = New-Object System.Drawing.Point(15, 52)
$rbBal.Size = New-Object System.Drawing.Size(270, 22)
$rbBal.Checked = ($curPreset -eq 'balanced')
$grpPreset.Controls.Add($rbBal)

$rbQual = New-Object System.Windows.Forms.RadioButton
$rbQual.Text = 'Quality  (max detail)'
$rbQual.Location = New-Object System.Drawing.Point(15, 79)
$rbQual.Size = New-Object System.Drawing.Size(270, 22)
$rbQual.Checked = ($curPreset -eq 'quality')
$grpPreset.Controls.Add($rbQual)

$grpOut = New-Object System.Windows.Forms.GroupBox
$grpOut.Text = 'Output'
$grpOut.Location = New-Object System.Drawing.Point(340, 105)
$grpOut.Size = New-Object System.Drawing.Size(320, 120)
$form.Controls.Add($grpOut)

$lblRes = New-Object System.Windows.Forms.Label
$lblRes.Text = 'Resolution'
$lblRes.Location = New-Object System.Drawing.Point(15, 20)
$lblRes.Size = New-Object System.Drawing.Size(280, 18)
$grpOut.Controls.Add($lblRes)

$cmbRes = New-Object System.Windows.Forms.ComboBox
$cmbRes.Location = New-Object System.Drawing.Point(15, 40)
$cmbRes.Size = New-Object System.Drawing.Size(280, 24)
$cmbRes.DropDownStyle = 'DropDownList'
foreach ($r in $resolutions) { [void]$cmbRes.Items.Add($r) }
$cmbRes.SelectedItem = $curRes
$grpOut.Controls.Add($cmbRes)

$lblCon = New-Object System.Windows.Forms.Label
$lblCon.Text = 'Console profile'
$lblCon.Location = New-Object System.Drawing.Point(15, 72)
$lblCon.Size = New-Object System.Drawing.Size(280, 18)
$grpOut.Controls.Add($lblCon)

$cmbCon = New-Object System.Windows.Forms.ComboBox
$cmbCon.Location = New-Object System.Drawing.Point(15, 90)
$cmbCon.Size = New-Object System.Drawing.Size(280, 24)
$cmbCon.DropDownStyle = 'DropDownList'
[void]$cmbCon.Items.Add('series-x')
[void]$cmbCon.Items.Add('series-s')
$cmbCon.SelectedItem = $curConsole
$grpOut.Controls.Add($cmbCon)

$grpOpt = New-Object System.Windows.Forms.GroupBox
$grpOpt.Text = 'Options'
$grpOpt.Location = New-Object System.Drawing.Point(20, 235)
$grpOpt.Size = New-Object System.Drawing.Size(640, 70)
$form.Controls.Add($grpOpt)

$chkNoMenu = New-Object System.Windows.Forms.CheckBox
$chkNoMenu.Text = 'Start directly with these settings (skip the text menu)'
$chkNoMenu.Location = New-Object System.Drawing.Point(15, 20)
$chkNoMenu.Size = New-Object System.Drawing.Size(600, 20)
$grpOpt.Controls.Add($chkNoMenu)

$chkForce = New-Object System.Windows.Forms.CheckBox
$chkForce.Text = 'Force reapply settings.ini even if the profile is unchanged'
$chkForce.Location = New-Object System.Drawing.Point(15, 45)
$chkForce.Size = New-Object System.Drawing.Size(600, 20)
$grpOpt.Controls.Add($chkForce)

$log = New-Object System.Windows.Forms.RichTextBox
$log.Location = New-Object System.Drawing.Point(20, 385)
$log.Size = New-Object System.Drawing.Size(640, 140)
$log.ReadOnly = $true
$log.BackColor = [System.Drawing.Color]::FromArgb(16, 16, 22)
$log.ForeColor = [System.Drawing.Color]::FromArgb(120, 230, 160)
$log.Font = New-Object System.Drawing.Font('Consolas', 9)
$log.Text = "Ready. GPU: $($hw.Gpu) | VRAM: $($hw.VramMiB) MiB`r`n"
$form.Controls.Add($log)

function Add-GuiLine {
    param([string]$Text)
    $log.AppendText("$Text`r`n")
    $log.ScrollToCaret()
}

function Save-GuiChoices {
    $p = 'performance'
    if ($rbBal.Checked) { $p = 'balanced' }
    if ($rbQual.Checked) { $p = 'quality' }
    Set-VoltIniValue -Path (Join-Path $root 'config\launcher.ini') -Key 'preset' -Value $p
    Set-VoltIniValue -Path (Join-Path $root 'config\launcher.ini') -Key 'resolution' -Value $cmbRes.SelectedItem
    Set-VoltIniValue -Path (Join-Path $root 'config\launcher.ini') -Key 'console' -Value $cmbCon.SelectedItem
    return $p
}

$btnPlay = New-Object System.Windows.Forms.Button
$btnPlay.Text = 'PLAY'
$btnPlay.Location = New-Object System.Drawing.Point(20, 320)
$btnPlay.Size = New-Object System.Drawing.Size(110, 38)
$btnPlay.BackColor = [System.Drawing.Color]::FromArgb(40, 130, 90)
$btnPlay.ForeColor = [System.Drawing.Color]::White
$btnPlay.Add_Click({
        $p = Save-GuiChoices
        Add-GuiLine "Launching: $p / $($cmbRes.SelectedItem) / $($cmbCon.SelectedItem)"
        $form.Close()
        $argsList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'volt.ps1'), '-NoMenu')
        if ($chkForce.Checked) { $argsList += '-ForceApply' }
        Start-Process -FilePath 'powershell' -ArgumentList $argsList -Wait -NoNewWindow
    })
$form.Controls.Add($btnPlay)

$btnTools = New-Object System.Windows.Forms.Button
$btnTools.Text = 'TOOLBOX'
$btnTools.Location = New-Object System.Drawing.Point(140, 320)
$btnTools.Size = New-Object System.Drawing.Size(110, 38)
$btnTools.Add_Click({
        Start-Process -FilePath 'powershell' -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'volt-tools.ps1'), '-Menu') -Wait
    })
$form.Controls.Add($btnTools)

$btnDoc = New-Object System.Windows.Forms.Button
$btnDoc.Text = 'DIAGNOSE'
$btnDoc.Location = New-Object System.Drawing.Point(260, 320)
$btnDoc.Size = New-Object System.Drawing.Size(110, 38)
$btnDoc.Add_Click({
        $h = Get-VoltHardware
        Add-GuiLine ("GPU: {0} | VRAM: {1} MiB | Driver: {2}" -f $h.Gpu, $h.VramMiB, $h.Driver)
        Add-GuiLine ("CPU: {0} | Threads: {1} | RAM: {2} GB" -f $h.Cpu, $h.Threads, $h.RamGB)
        Add-GuiLine ("Engine: {0}" -f $(if ($engine) { $engine } else { 'NOT FOUND' }))
        Add-GuiLine ("Game: {0}" -f $(if (Find-VoltGame -Root $root -Engine $engine) { 'found' } else { 'NOT FOUND' }))
        Add-GuiLine ("Recommended: {0}" -f (Get-VoltRecommendedPreset -Hw $h))
    })
$form.Controls.Add($btnDoc)

$btnPub = New-Object System.Windows.Forms.Button
$btnPub.Text = 'PUBLISH'
$btnPub.Location = New-Object System.Drawing.Point(380, 320)
$btnPub.Size = New-Object System.Drawing.Size(110, 38)
$btnPub.Add_Click({
        Start-Process -FilePath 'powershell' -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'publish.ps1')) -Wait
        Add-GuiLine 'Publish finished: see the dist folder.'
    })
$form.Controls.Add($btnPub)

$btnClose = New-Object System.Windows.Forms.Button
$btnClose.Text = 'CLOSE'
$btnClose.Location = New-Object System.Drawing.Point(500, 320)
$btnClose.Size = New-Object System.Drawing.Size(110, 38)
$btnClose.Add_Click({ $form.Close() })
$form.Controls.Add($btnClose)

if ($SelfTest) {
    $form.CreateControl()
    Write-Host "GUI SELFTEST OK: $($form.Controls.Count) controls, engine=$(if ($engine) { 'found' } else { 'missing' })"
    $form.Dispose()
    exit 0
}

[void]$form.ShowDialog()
