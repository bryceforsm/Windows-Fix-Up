# Releasing Windows Fix-Up

Users download the newest **GitHub Release** (the README links to `releases/latest/download/Windows-Fix-Up.bat`), not the copy on `main`. So `main` can hold changes that are not ready yet: they reach users only when you make a release.

## Every day

- Changes reach `main` through pull requests: the `Protect main` ruleset on GitHub blocks direct pushes, force pushes and deleting `main`. Work on a branch, push it, open a pull request, and merge it once the **Checks** pass.
- Enable the hooks once per clone: `git config core.hooksPath .githooks`. The pre-commit hook gives each commit that changes `src\Windows-Fix-Up.ps1` a new version (`year.month.day.revision`) and rebuilds `Windows-Fix-Up.bat`.
- Every pull request, and every change merged into `main`, runs the **Checks** workflow (`tools\Test-WindowsFixUp.ps1`):
  - every script parses in PowerShell 7 and Windows PowerShell 5.1;
  - `src` and `tools` are plain ASCII;
  - `Windows-Fix-Up.bat` matches the source.

  Run it yourself with `.\tools\Test-WindowsFixUp.ps1`.

## Making a release

1. Merge what you want to release into `main` on GitHub, check that the **Checks** workflow passed, then update your copy: `git switch main` and `git pull`.
2. Try it: run the GUI from `Windows-Fix-Up.bat` on a test computer, or at least start it and open **System details** and **Choose steps**.
3. Run `.\tools\New-Release.ps1 -DryRun`. It checks that:
   - you are on `main`;
   - nothing is uncommitted (untracked files are ignored);
   - `main` matches GitHub;
   - the checks pass.

   Then it shows the version and the changes since the last release.
4. Run `.\tools\New-Release.ps1` and type the version to confirm. It tags the commit `v<version>` (for example `v2026.12.26.3`, the same number the app shows) and pushes the tag.
5. GitHub runs the **Release** workflow (about a minute). It:
   - checks that the tag matches `$ScriptVersion` and is on `main`;
   - runs the checks again;
   - publishes the release with `Windows-Fix-Up.bat`, `Windows-Fix-Up.zip` (for browsers that block `.bat` downloads) and `SHA256SUMS.txt`;
   - writes notes listing the commit subjects since the previous release.
6. Open the release on GitHub, read the notes and edit them if you like (for example, to put the most important change first).

A version can only be released once. The version changes only when `src\Windows-Fix-Up.ps1` changes, so a commit that only touches the README or the companion scripts cannot be released on its own; it goes out with the next app change.

## If something goes wrong

- **The Release workflow failed:** the run's log says why. Fix it in a pull request; the fix gets a new version, so release that one once it is merged. Delete the failed tag first:
  - `git push origin :refs/tags/v<version>`
  - `git tag -d v<version>`
- **A release has a serious problem:** in the GitHub release page, either:
  - mark the previous release as **latest**, so the download link serves it again; or
  - delete the bad release and its tag.

  Then fix and release a new version.

## Not covered (yet)

- **Code signing:** a `.bat` file cannot carry an Authenticode signature, so the checksums are how people verify a download.
- **Update notice in the app:** the app does not yet check for a newer release.
- **Companion scripts:** the scripts in `Additional/` are not part of releases; they are downloaded from their folders.
