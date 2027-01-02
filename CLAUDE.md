# Working on Windows Fix-Up

Windows Fix-Up is a repair tool for people who are not technical: a WPF window in PowerShell. Everything lives in
`src/Windows-Fix-Up.ps1`: the window, the System details collector (`$DiagnosticsScript`) and the repair script. The
build turns it into `Windows-Fix-Up.bat`, a file that is both a batch file and a script, which is what people run.

## Build and check

- `pwsh -NoProfile -File tools\Build-WindowsFixUp.ps1` builds `Windows-Fix-Up.bat` from src. Commit both.
- `pwsh -NoProfile -File tools\Test-WindowsFixUp.ps1` parses every script in PowerShell 7 and Windows PowerShell 5.1,
  checks that src and tools are ASCII only, and checks that the .bat matches src. Run it before every commit.
- The pre-commit hook (`.githooks`) stamps the version (year.month.day.revision) and rebuilds the .bat.
- The code must run in Windows PowerShell 5.1 as well as PowerShell 7.
- src and tools stay ASCII only: write other characters as `[char]0x...`, or as entities in XAML.
- The working copy uses CRLF line endings.
- Watch for PowerShell traps: `@($null).Count` is 1, so test `if ($x)`. Don't name helpers after built-in aliases.

## Seeing changes

- `pwsh -NoProfile -STA -File tools\screenshots\New-Screenshots.ps1 -OutputFolder <folder>` runs a copy of the app
  with the sample data from `tools\screenshots\SampleCollector.ps1` and saves pictures.
- Run GUI tests in the background, so nothing appears in front of the user: add `-Background` to New-Screenshots.ps1.
  It opens every window off-screen (Left -32000), without focus or a taskbar button. The pictures are the same,
  because they are drawn from the window itself. A test of your own does the same. Don't minimize the windows: that
  pauses live updates.
- Sample data and screenshots use generic data only: DESKTOP-7Q2M4KD, CONTOSO, AzureAD\MariaGarcia,
  MariaGarcia@contoso.com, PC-0142, and documentation IP addresses (192.0.2.x, 198.51.100.x, 203.0.113.x).
- A test on real data logs counts only. Take no pictures of real data, and delete its logs once you have read them.
- Never put anyone's computer name, account names, email addresses, serial numbers or other personal details in the
  repo, in commits or in pull requests.

## Safety

- Don't run the real repair script or anything destructive on the development computer. Don't change system settings
  (services, WinRM, Defender exclusions, network resets) without asking first.
- Registry experiments go under `HKCU\Software\FixUpTest` only, and are deleted afterwards.
- Stop only the processes you started. Don't close the user's browsers, and don't overwrite the clipboard.
- Don't run anything that elevates itself.

## Git and pull requests

- Ask before every commit and every push. Never merge a pull request: the owner merges.
- `main` is protected, so work goes on a branch. Before pulling main after a merge, check that the pull request really
  merged: `gh pr view N --json state,mergedAt`.
- Every change adds what users will notice to `CHANGELOG.md` under `## Unreleased`, in **New**, **Improved** or
  **Fixed**. Update README.md when a feature it describes changes.
- Make no git tags: tags are only for releases (see docs/RELEASING.md).
- `.github/rulesets/` is not tracked: never commit it.
