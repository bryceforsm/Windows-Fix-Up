<#
.SYNOPSIS
    Publishes a release of Windows Fix-Up.

.DESCRIPTION
    Checks that main is clean, pushed and passes tools\Test-WindowsFixUp.ps1, that CHANGELOG.md has a section for
    this version (its release notes), shows them and the commits since the last release, and after you confirm, tags the current commit v<version> (the $ScriptVersion in
    src\Windows-Fix-Up.ps1, for example v2026.12.26.3) and pushes the tag. GitHub then runs the release workflow
    (.github\workflows\release.yml), which checks the tag again and publishes the GitHub Release with
    Windows-Fix-Up.bat, Windows-Fix-Up.zip and their SHA-256 checksums. The README's download link always
    points at the newest release. See docs\RELEASING.md.

.PARAMETER DryRun
    Runs every check and shows the release, but makes no tag.

.EXAMPLE
    .\tools\New-Release.ps1 -DryRun
    .\tools\New-Release.ps1
#>
param([switch]$DryRun)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $Root

function Stop-Release([string]$Message) {
    Write-Host ''
    Write-Host "Not released: $Message" -ForegroundColor Red
    exit 1
}
function Invoke-Git {
    $Output = & git @args 2>&1
    if ($LASTEXITCODE -ne 0) { Stop-Release "git $($args -join ' ') failed:`n$($Output -join "`n")" }
    return $Output
}

Write-Host 'Checking the repository...' -ForegroundColor Cyan
$Branch = "$(Invoke-Git rev-parse --abbrev-ref HEAD)".Trim()
if ($Branch -ne 'main') { Stop-Release "you are on '$Branch'. Releases are made from main." }
# Untracked files are ignored: a release is built from the tagged commit on GitHub, so they never end up in it.
if (@(Invoke-Git status --porcelain --untracked-files=no).Count) { Stop-Release 'there are uncommitted changes to tracked files. Commit or put them aside first.' }
[void](Invoke-Git fetch origin main --tags --quiet)
$Local = "$(Invoke-Git rev-parse HEAD)".Trim()
$Remote = "$(Invoke-Git rev-parse origin/main)".Trim()
if ($Local -ne $Remote) {
    $Ahead = "$(Invoke-Git rev-list --count origin/main..HEAD)".Trim()
    $Behind = "$(Invoke-Git rev-list --count HEAD..origin/main)".Trim()
    Stop-Release "main is $Ahead commit(s) ahead of and $Behind behind GitHub. Push or pull first, so the release is exactly what is on GitHub."
}

& (Join-Path $PSScriptRoot 'Test-WindowsFixUp.ps1')
if ($LASTEXITCODE -ne 0) { Stop-Release 'the checks failed (see above).' }

$VersionLine = Select-String -LiteralPath (Join-Path $Root 'src\Windows-Fix-Up.ps1') -Pattern "^\`$ScriptVersion = '([^']+)'" | Select-Object -First 1
if (-not $VersionLine) { Stop-Release 'no $ScriptVersion line in src\Windows-Fix-Up.ps1.' }
$Version = $VersionLine.Matches[0].Groups[1].Value
$Tag = "v$Version"
if (@(& git tag --list $Tag).Count) {
    Stop-Release "$Tag is already released. The version changes only when src\Windows-Fix-Up.ps1 changes, so there is nothing new to release in the app."
}

# The release notes: this version's section of CHANGELOG.md. Entries still under "## Unreleased" would be left out.
function Get-ChangelogSection([string]$Heading) {
    $Lines = @(); $In = $false
    foreach ($Line in @(Get-Content -LiteralPath (Join-Path $Root 'CHANGELOG.md') -ErrorAction SilentlyContinue)) {
        if ($Line -match '^## ') { if ($In) { break }; $In = $Line -match ('^## ' + [regex]::Escape($Heading) + '(\s|$)'); continue }
        if ($In) { $Lines += $Line }
    }
    return @($Lines | Where-Object { $_ -match '\S' })
}
$Notes = Get-ChangelogSection $Version
$Unreleased = Get-ChangelogSection 'Unreleased'
if (-not $Notes) {
    Stop-Release "CHANGELOG.md has no section for $Version. In a pull request, rename '## Unreleased' to '## $Version ($((Get-Date).ToString('yyyy-MM-dd')))', add a new empty '## Unreleased' above it, and merge it first (it changes no version)."
}
if ($Unreleased) {
    Stop-Release "CHANGELOG.md still has entries under '## Unreleased'. Move them into the '## $Version' section (or remove them) in a pull request first, so the release notes are complete."
}
$Previous = "$(& git describe --tags --abbrev=0 --match 'v*' HEAD 2>$null)".Trim()
$Range = if ($Previous) { "$Previous..HEAD" } else { 'HEAD' }
$Changes = @(Invoke-Git log $Range --no-merges --format='%s' | Where-Object { $_ -ne 'Rebuild Windows-Fix-Up.bat' })

Write-Host ''
Write-Host "Release:  Windows Fix-Up $Version  (tag $Tag)" -ForegroundColor Cyan
Write-Host "Commit:   $($Local.Substring(0, 7))  $(Invoke-Git log -1 --format=%s)"
Write-Host ''
Write-Host 'Release notes (from CHANGELOG.md):'
foreach ($Line in $Notes) { Write-Host "  $Line" }
Write-Host ''
if ($Previous) {
    Write-Host "Changes since $Previous ($($Changes.Count)):"
    foreach ($C in $Changes) { Write-Host "  - $C" }
} else {
    Write-Host "This is the first release ($($Changes.Count) commits so far)."
}
Write-Host ''

if ($DryRun) { Write-Host 'Dry run: everything is ready; no tag was made.' -ForegroundColor Yellow; exit 0 }
$Answer = Read-Host "Type the version ($Version) to publish this release, or press Enter to cancel"
if ($Answer.Trim() -ne $Version) { Stop-Release 'cancelled.' }

[void](Invoke-Git tag -a $Tag -m "Windows Fix-Up $Version")
$Push = & git push origin $Tag 2>&1
if ($LASTEXITCODE -ne 0) {
    [void](& git tag -d $Tag 2>&1)
    Stop-Release "pushing the tag failed (the local tag was removed again):`n$($Push -join "`n")"
}

$Url = "$(& git remote get-url origin)".Trim() -replace '\.git$', '' -replace '^git@github\.com:', 'https://github.com/'
Write-Host ''
Write-Host "Pushed $Tag. GitHub is building the release now (about a minute):" -ForegroundColor Green
Write-Host "  Progress: $Url/actions/workflows/release.yml"
Write-Host "  Release:  $Url/releases/tag/$Tag"
