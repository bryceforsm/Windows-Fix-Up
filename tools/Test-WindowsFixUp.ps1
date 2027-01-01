<#
.SYNOPSIS
    Checks the repository before a commit or a release.

.DESCRIPTION
    1. Every .ps1 file parses without errors in PowerShell 7 (when installed) and in Windows PowerShell 5.1, and so
       does each script kept as text inside one ($Name = @'...'@ where the name ends in Script, Function or Wrapper,
       such as the System details checks): nothing parses those until they run.
    2. The scripts in src and tools are plain ASCII (Windows PowerShell reads a file without a byte order mark
       in the system code page, so any other character could change meaning).
    3. Windows-Fix-Up.bat is the build of src\Windows-Fix-Up.ps1 (tools\Build-WindowsFixUp.ps1 -Check).

    Exits 0 when everything passes, 1 otherwise. The check workflow and tools\New-Release.ps1 run it.

.PARAMETER ParseOnly
    Used internally: parses the files in the PowerShell running this and lists any errors.
#>
param([switch]$ParseOnly)

$Root = Split-Path -Parent $PSScriptRoot
$Scripts = @(Get-ChildItem -LiteralPath $Root -Recurse -Filter '*.ps1' -File | Where-Object { $_.FullName -notmatch '\\\.git\\' })

if ($ParseOnly) {
    foreach ($File in $Scripts) {
        $Errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$Errors)
        foreach ($E in $Errors) { Write-Output "$($File.FullName.Substring($Root.Length + 1)):$($E.Extent.StartLineNumber): $($E.Message)" }
        if ($Errors) { continue }
        # Scripts kept as text: an error is reported at its line in the file.
        $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
        $Kept = $Ast.FindAll({ param($N)
            $N -is [System.Management.Automation.Language.AssignmentStatementAst] -and $N.Left -is [System.Management.Automation.Language.VariableExpressionAst] -and
            $N.Left.VariablePath.UserPath -match '(Script|Function|Wrapper)$' -and $N.Right.Expression -is [System.Management.Automation.Language.StringConstantExpressionAst] -and
            $N.Right.Expression.StringConstantType -eq 'SingleQuotedHereString' }, $true)
        foreach ($A in $Kept) {
            $Inner = $null
            [void][System.Management.Automation.Language.Parser]::ParseInput($A.Right.Expression.Value, [ref]$null, [ref]$Inner)
            foreach ($E in $Inner) { Write-Output "$($File.FullName.Substring($Root.Length + 1)):$($A.Right.Extent.StartLineNumber + $E.Extent.StartLineNumber): in `$$($A.Left.VariablePath.UserPath): $($E.Message)" }
        }
    }
    exit 0
}

$Failed = 0
function Write-Result([string]$Name, [string[]]$Problems) {
    if ($Problems) {
        Write-Host "FAIL  $Name" -ForegroundColor Red
        foreach ($P in $Problems) { Write-Host "      $P" }
        $script:Failed++
    } else {
        Write-Host "ok    $Name" -ForegroundColor Green
    }
}

# 1. Parse in each PowerShell.
$Engines = [ordered]@{}
$Pwsh = Get-Command pwsh -ErrorAction SilentlyContinue
if ($Pwsh) { $Engines['PowerShell 7'] = $Pwsh.Source }
$WinPs = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
if (Test-Path -LiteralPath $WinPs) { $Engines['Windows PowerShell 5.1'] = $WinPs }
if (-not $Engines.Count) { Write-Result 'Parse' @('No PowerShell found to parse with.') }
foreach ($Engine in $Engines.Keys) {
    $Output = @(& $Engines[$Engine] -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -ParseOnly 2>&1 | ForEach-Object { "$_" })
    $Problems = @($Output | Where-Object { $_ })
    if ($LASTEXITCODE -ne 0 -and -not $Problems) { $Problems = @("exit code $LASTEXITCODE") }
    Write-Result "Parse $($Scripts.Count) scripts in $Engine" $Problems
}

# 2. ASCII only in src and tools.
$Problems = @()
foreach ($File in @($Scripts | Where-Object { $_.FullName -match '\\(src|tools)\\' })) {
    $Bytes = [IO.File]::ReadAllBytes($File.FullName)
    $Line = 1
    for ($i = 0; $i -lt $Bytes.Length; $i++) {
        if ($Bytes[$i] -eq 10) { $Line++ }
        elseif ($Bytes[$i] -gt 127) { $Problems += "$($File.FullName.Substring($Root.Length + 1)):$Line has a non-ASCII character"; break }
    }
}
Write-Result 'ASCII only in src and tools' $Problems

# 3. The all-in-one file matches the source.
$Output = @(& (Join-Path $PSScriptRoot 'Build-WindowsFixUp.ps1') -Check *>&1 | ForEach-Object { "$_" })
Write-Result 'Windows-Fix-Up.bat matches src\Windows-Fix-Up.ps1' $(if ($LASTEXITCODE -ne 0) { $Output } else { @() })

if ($Failed) { Write-Host "$Failed check(s) failed." -ForegroundColor Red; exit 1 }
Write-Host 'All checks passed.' -ForegroundColor Green
exit 0
