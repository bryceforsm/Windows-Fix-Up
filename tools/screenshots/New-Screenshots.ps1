<#
.SYNOPSIS
    Makes the pictures in docs\screenshots: the main window, Choose steps, System details, its Timeline, Check a connection and a run in progress.

.DESCRIPTION
    Makes a copy of src\Windows-Fix-Up.ps1 in a temporary folder, with four changes, and opens it:

    - It acts as if it already runs as administrator, so it never asks for elevation (no UAC prompt).
    - The December holiday touch is off.
    - Start Fix-Up runs MockWorker.ps1 instead of the repairs: it prints the real step names and changes nothing.
    - ScreenshotHook.ps1 runs just before the window opens. It clicks through the screens, fills them
      with generic sample details (SampleCollector.ps1) and saves a picture of each at 150%.

    Nothing on this computer changes, and none of its details appear in the pictures: the computer name, the
    System details rows and the tiles are all sample data. The settings files the window saves go to the
    temporary folder, not your profile. The window opens for about a minute; leave it alone until it closes.

    If a change to src\Windows-Fix-Up.ps1 moves one of the lines this copy changes, it stops with an error
    instead of making wrong pictures: update the matching Swap line below.

    With -Background, every window opens off-screen, without taking focus or a taskbar button, so you can keep
    working while it runs. The pictures are the same: they are drawn from the windows themselves, not taken from
    the screen.

.PARAMETER OutputFolder
    Where to save the pictures. Default: docs\screenshots.

.PARAMETER TimeoutSeconds
    How long to wait for the window to finish before closing it. Default: 240.

.PARAMETER Background
    Open the windows off-screen, without taking focus or a taskbar button, instead of in front of you.

.EXAMPLE
    pwsh -File tools\screenshots\New-Screenshots.ps1

.EXAMPLE
    pwsh -File tools\screenshots\New-Screenshots.ps1 -Background -OutputFolder $env:TEMP\shots
#>
[CmdletBinding()]
param(
    [string]$OutputFolder,
    [int]$TimeoutSeconds = 240,
    [switch]$Background
)
$ErrorActionPreference = 'Stop'
$Root = Split-Path (Split-Path $PSScriptRoot)
if (-not $OutputFolder) { $OutputFolder = Join-Path $Root 'docs\screenshots' }
$OutputFolder = (New-Item -ItemType Directory $OutputFolder -Force).FullName
$Names = 'setup', 'choose-steps', 'system-details', 'timeline', 'connection-check', 'running'

$Text = [IO.File]::ReadAllText((Join-Path $Root 'src\Windows-Fix-Up.ps1'))
function Swap([string]$Old, [string]$New) {
    $i = $script:Text.IndexOf($Old)
    if ($i -lt 0) { throw "src\Windows-Fix-Up.ps1 no longer contains this line, so the copy cannot be made: $Old" }
    $script:Text = $script:Text.Substring(0, $i) + $New + $script:Text.Substring($i + $Old.Length)
}
Swap '$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)' '$IsAdmin = $true # (screenshot copy)'
Swap 'if ((Get-Date).Month -eq 12) {' 'if ($false) { # (screenshot copy: no holiday touch)'
Swap '''-File'', "`"$MainScript`"", ''-Unattended'', ''-SkipInteractive'')' '''-File'', "`"$env:FIXUP_SHOT_WORKER`"", ''-Unattended'', ''-SkipInteractive'')'
Swap '[void]$Window.ShowDialog()' ". `$env:FIXUP_SHOT_HOOK`n[void]`$Window.ShowDialog()"

if ($Background) {
    # Every window the copy opens goes through this on its way to Show or ShowDialog: off-screen and not maximized (not
    # minimized either, which would pause System details' live updates), without taking focus or a taskbar button. (A
    # maximized window can't open without taking focus.)
    $Hide = '(& { param($W) $W.WindowStartupLocation = ''Manual''; $W.WindowState = ''Normal''; $W.Left = -32000; $W.Top = 0; $W.ShowActivated = $false; $W.ShowInTaskbar = $false; $W } $1).$2()'
    $Text = [regex]::Replace($Text, '(\$(?:script:)?\w+)\.(Show|ShowDialog)\(\)', $Hide)
}
$Work = (New-Item -ItemType Directory (Join-Path ([IO.Path]::GetTempPath()) "Windows-Fix-Up-screenshots-$([guid]::NewGuid().ToString('N').Substring(0, 8))")).FullName
try {
    $Copy = Join-Path $Work 'Windows-Fix-Up-screenshot-copy.ps1'
    [IO.File]::WriteAllText($Copy, $Text)
    foreach ($N in $Names) { Remove-Item (Join-Path $OutputFolder "$N.png") -ErrorAction SilentlyContinue }

    $env:FIXUP_SHOT_WORK = $Work
    $env:FIXUP_SHOT_OUT = $OutputFolder
    $env:FIXUP_SHOT_HOOK = Join-Path $PSScriptRoot 'ScreenshotHook.ps1'
    $env:FIXUP_SHOT_SAMPLE = Join-Path $PSScriptRoot 'SampleCollector.ps1'
    $env:FIXUP_SHOT_WORKER = Join-Path $Work 'MockWorker.ps1' # (a copy, so its command line names this run's folder)
    Copy-Item (Join-Path $PSScriptRoot 'MockWorker.ps1') $env:FIXUP_SHOT_WORKER
    $env:FIXUP_SHOT_BACKGROUND = if ($Background) { '1' } else { '' }
    $env:LOCALAPPDATA = (New-Item -ItemType Directory (Join-Path $Work 'LocalAppData')).FullName

    Write-Host $(if ($Background) { 'Running the screenshot copy of Windows Fix-Up off-screen (about a minute).' } else { 'Opening the screenshot copy of Windows Fix-Up. Leave it alone until it closes (about a minute).' })
    $P = Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList '-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$Copy`"" -PassThru
    if (-not $P.WaitForExit($TimeoutSeconds * 1000)) { Stop-Process -Id $P.Id -Force; Write-Warning "The window did not finish in $TimeoutSeconds seconds, so it was closed." }

    # The stand-in worker this run started, if it is still pretending to repair the Windows image. Only a
    # process whose command line names this run's temporary folder is stopped.
    Get-CimInstance Win32_Process -Filter "Name='pwsh.exe' OR Name='powershell.exe'" |
        Where-Object { $_.CommandLine -and $_.CommandLine.Contains($Work) } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

    $Log = @(Get-Content (Join-Path $Work 'log.txt') -ErrorAction SilentlyContinue)
    $Log | ForEach-Object { Write-Host "  $_" }
    $Missing = @($Names | Where-Object { -not (Test-Path (Join-Path $OutputFolder "$_.png")) })
    $Errors = @($Log | Where-Object { $_ -match 'ERROR' })
    if ($Missing.Count -or $Errors.Count) {
        if ($Missing.Count) { Write-Warning "Not made: $($Missing -join ', ')" }
        exit 1
    }
    Write-Host "Saved $($Names.Count) pictures to $OutputFolder. Look at each before committing them."
}
finally {
    Start-Sleep -Milliseconds 500
    Remove-Item $Work -Recurse -Force -ErrorAction SilentlyContinue
}
