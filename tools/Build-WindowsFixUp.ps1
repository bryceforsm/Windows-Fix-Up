<#
.SYNOPSIS
    Builds Windows-Fix-Up.bat: the batch launcher below + src\Windows-Fix-Up.ps1, in one file.

.DESCRIPTION
    Edit src\Windows-Fix-Up.ps1 (the GUI and the repairs), then run this. You rarely need to run it by hand:
    the pre-commit hook in .githooks rebuilds the .bat when a commit changes the .ps1, and the Checks workflow
    on GitHub fails a pull request whose .bat is out of date.

    The output is both a batch file and a PowerShell script. Its first line, "<# :", is a label to cmd
    and the start of a comment to PowerShell. cmd runs the launcher lines (copy the file to
    %LOCALAPPDATA%\Windows-Fix-Up\Windows-Fix-Up.ps1, pick PowerShell 7 or 5.1, start it) and stops at
    "exit /b"; PowerShell skips them as a comment and runs the script that follows the comment's end.
    (So the launcher must not close that comment early: it must not contain the closing marker before its end.)

.PARAMETER Check
    Do not write anything; exit 1 if Windows-Fix-Up.bat is out of date.

.EXAMPLE
    .\tools\Build-WindowsFixUp.ps1
#>
[CmdletBinding()]
param(
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path $PSScriptRoot -Parent
$Source = Join-Path $RepoRoot 'src\Windows-Fix-Up.ps1'
$OutFile = Join-Path $RepoRoot 'Windows-Fix-Up.bat'

# The launcher. It must not contain "#>" before its last line, and cmd must never read past "exit /b".
$Launcher = @'
<# : Windows Fix-Up. This first line lets the file be both a batch file and a PowerShell script.
@echo off
:: ---------------------------------------------------------------------------
:: Windows Fix-Up
:: Double-click this file to open the Windows Fix-Up window.
::
:: This one file is the whole tool: the batch lines here start PowerShell,
:: and everything below them is the PowerShell script (GUI and repairs).
:: It copies itself to %LOCALAPPDATA%\Windows-Fix-Up\Windows-Fix-Up.ps1, runs
:: from there (logs are saved there too) and asks for administrator rights.
::
:: Command line: Windows-Fix-Up.bat -Unattended -RunDiskCleanup ... runs the
:: repairs in this window instead of the GUI. See the README for all switches.
::
:: Project: https://github.com/bryceforsm/Windows-Fix-Up
:: Generated from src\Windows-Fix-Up.ps1 by tools\Build-WindowsFixUp.ps1.
:: Edit that file, not this one.
:: ---------------------------------------------------------------------------
setlocal
set "FIXUP_DIR=%LOCALAPPDATA%\Windows-Fix-Up"
set "FIXUP_PS1=%FIXUP_DIR%\Windows-Fix-Up.ps1"
if not exist "%FIXUP_DIR%" mkdir "%FIXUP_DIR%"
copy /y "%~f0" "%FIXUP_PS1%" >nul
if errorlevel 1 (
    echo Windows Fix-Up could not copy itself to "%FIXUP_DIR%".
    pause
    exit /b 1
)

:: Use PowerShell 7 if it is installed in Program Files, otherwise Windows PowerShell 5.1 (built into Windows).
:: PATH is not searched: this PowerShell gets administrator rights, and PATH can name folders anyone can write to.
set "PS_EXE="
if exist "%ProgramW6432%\PowerShell\7\pwsh.exe" set "PS_EXE=%ProgramW6432%\PowerShell\7\pwsh.exe"
if not defined PS_EXE if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "PS_EXE=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined PS_EXE set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

:: No arguments: open the GUI without a console window (it asks for admin rights itself).
:: "conhost --headless" (Windows 10 1809 and later) starts PowerShell with no window at all. Started directly,
:: its window would flash, and Windows Terminal (the default on Windows 11) ignores -WindowStyle Hidden.
:: Windows PowerShell 5.1 (on every Windows 10 and 11; it shows a window sooner than 7) first runs only the script's
:: "Quick start" region, so the window asking for permission shows before the whole script is read and scanned.
:: That region then starts the whole script in PS_EXE, with administrator rights.
set "FIXUP_WINPS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%FIXUP_WINPS%" set "FIXUP_WINPS=%PS_EXE%"
if not "%~1"=="" goto :console
set "FIXUP_QUICK=$f=$env:FIXUP_PS1; $t=[IO.File]::ReadAllText($f); $n=[string][char]10; $a=$t.IndexOf($n+'#region Quick start'); $b=$t.IndexOf($n+'#endregion Quick start'); if ($a -lt 0 -or $b -lt $a) { & $f } else { . ([scriptblock]::Create($t.Substring($a, $b-$a))); Start-FixUpQuick $f }"
set "FIXUP_BUILD=0"
for /f "tokens=3" %%B in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v CurrentBuildNumber 2^>nul ^| find "CurrentBuildNumber"') do set "FIXUP_BUILD=%%B"
if %FIXUP_BUILD% GEQ 17763 if exist "%SystemRoot%\System32\conhost.exe" (
    start "" "%SystemRoot%\System32\conhost.exe" --headless "%FIXUP_WINPS%" -NoProfile -ExecutionPolicy Bypass -STA -Command "%FIXUP_QUICK%"
    exit /b 0
)
start "" "%FIXUP_WINPS%" -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command "%FIXUP_QUICK%"
exit /b 0

:console
:: With arguments: run in this window.
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%FIXUP_PS1%" %*
exit /b %errorlevel%
#>

'@

$Script = [IO.File]::ReadAllText($Source)
if ($Script.Length -gt 0 -and $Script[0] -eq [char]0xFEFF) { $Script = $Script.Substring(1) }

# Checks that keep the combined file working.
$BeforeEnd = $Launcher.Substring(0, $Launcher.LastIndexOf('#>'))
if ($BeforeEnd.Contains('#>')) { throw 'The launcher contains "#>" before its end; PowerShell would stop skipping it there.' }
if ($Script -match '[^\x00-\x7F]') {
    $Line = ($Script.Substring(0, [regex]::Match($Script, '[^\x00-\x7F]').Index) -split "`n").Count
    throw "src\Windows-Fix-Up.ps1 line ${Line}: non-ASCII character. Windows PowerShell 5.1 would misread it (use [char]0x.... in code)."
}
$Errors = $null
[void][System.Management.Automation.Language.Parser]::ParseInput($Script, [ref]$null, [ref]$Errors)
if ($Errors) { throw "src\Windows-Fix-Up.ps1 has syntax errors:`n" + (($Errors | ForEach-Object { "  line $($_.Extent.StartLineNumber): $($_.Message)" }) -join "`n") }
# The launcher runs the "Quick start" region on its own (FIXUP_QUICK): its markers must each be there once, at the
# start of a line, and the region must parse by itself.
$Begin = [regex]::Matches($Script, '(?m)^#region Quick start'); $End = [regex]::Matches($Script, '(?m)^#endregion Quick start')
if ($Begin.Count -ne 1 -or $End.Count -ne 1 -or $End[0].Index -lt $Begin[0].Index) { throw 'src\Windows-Fix-Up.ps1 needs one "#region Quick start" line and one "#endregion Quick start" line after it (the launcher runs the region between them).' }
[void][System.Management.Automation.Language.Parser]::ParseInput($Script.Substring($Begin[0].Index, $End[0].Index - $Begin[0].Index), [ref]$null, [ref]$Errors)
if ($Errors) { throw 'The "Quick start" region of src\Windows-Fix-Up.ps1 does not parse on its own.' }

# cmd needs CRLF line endings, and a UTF-8 BOM would break the first line, so write ASCII with CRLF.
$Output = (($Launcher + $Script.TrimEnd()) -replace "`r?`n", "`r`n") + "`r`n"

if ($Check) {
    $Current = if (Test-Path -LiteralPath $OutFile) { [IO.File]::ReadAllText($OutFile) } else { '' }
    if ($Current -ne $Output) { Write-Host 'Windows-Fix-Up.bat is out of date. Run .\tools\Build-WindowsFixUp.ps1' -ForegroundColor Red; exit 1 }
    Write-Host 'Windows-Fix-Up.bat is up to date.'
    exit 0
}
[IO.File]::WriteAllText($OutFile, $Output, (New-Object System.Text.UTF8Encoding $false))
Write-Host "Built $OutFile ($([Math]::Round((Get-Item -LiteralPath $OutFile).Length / 1KB)) KB)"
