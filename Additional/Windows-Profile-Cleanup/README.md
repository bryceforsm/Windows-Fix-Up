# Windows Profile Cleanup

> [!NOTE]
> This is a specialized companion to the main [Windows Fix-Up](../../README.md) script. It does one job: **finding user profiles that nobody uses any more and removing them** to free up disk space. This is common on shared, lab and office PCs where many people have signed in over the years.

It lists every user profile stored on the computer (local, domain and Microsoft Entra accounts), shows when each one was **really** last used and how much space it takes, and removes the ones you pick. It can also select every profile older than a number of days for you (14 by default). It also finds **orphaned folders**: folders in `C:\Users` that no profile points to any more. It has a GUI and a full command line.

<p align="center">
  <img src="../../docs/screenshots/profile-cleanup.png" alt="Windows Profile Cleanup: a list of user profiles with when each was last used, how that is known, its size and notes, with the profiles older than 14 days selected for removal" width="860">
</p>

## How to Run It

1.  **Download** both `Run-Windows-Profile-Cleanup.bat` and `Windows-Profile-Cleanup.ps1` into the same folder. (If the `.ps1` is missing, the batch file downloads it from GitHub.)
2.  **Double-click** `Run-Windows-Profile-Cleanup.bat` and click **Yes** on the administrator prompt.
3.  **Choose** the profiles to remove: tick them one by one, or set the number of days and click **Select old profiles**. Then click **Remove selected profiles** and confirm.

It runs in PowerShell 7 if it is installed, otherwise in Windows PowerShell 5.1.

## How "Last Used" Is Worked Out

The obvious source, the `LastUseTime` of `Win32_UserProfile`, is **not used**: backups, antivirus scans and Windows updates touch the profile's files and move that date, so old profiles look recently used. Instead the tool uses, newest first:

1.  **Windows' own sign-in and sign-out record** for the profile (`LocalProfileLoadTime` and `LocalProfileUnloadTime` under `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\<SID>`). Only the profile service writes these, when someone signs in or out.
2.  **For local accounts:** also the account's own last sign-in from the local account database.
3.  **Only if neither exists:** when the user's own settings file (`UsrClass.dat`) was last saved. This is shown as an estimate.

The **How it is known** column shows which source each date came from. Profiles with no date at all are never selected automatically.

## What Is Never Removed

* Profiles that are **in use**: the person is signed in (even if disconnected), or something is running as them.
* **System profiles**, the **account running the tool**, and whoever is **signed in at the screen**.
* Profiles that Windows itself does not list (they cannot be removed safely).
* `Public`, `Default`, the `Default User` and `All Users` links, and any folder that a profile points to (including broken `SID.bak` entries).

Profiles are removed the way Windows does it (**System Properties > User Profiles > Delete**), which removes both the folder and its registry entry. **User accounts are not deleted.** If someone signs in again, they get a fresh profile. For roaming profiles only the copy on this computer is removed.

## Orphaned Folders

Folders directly inside the profiles folder (usually `C:\Users`) that no profile points to. Typical examples are leftovers from failed removals, `user.DOMAIN.000`-style copies and `defaultuser0`. They are always listed, but because their date can only be estimated (when the folder last changed), **Select old profiles** only picks them when **Also select orphaned folders** is ticked (`-IncludeOrphanedFolders` on the command line). You can always tick one yourself.

Before deleting, the tool checks again that the folder is still orphaned. Links inside the folder are removed without following them, so nothing outside the folder is touched. If the Administrators group cannot delete some files, the tool takes ownership of them first and tries again.

## Disk Space and the Log

The free space on the profiles drive is shown at the top, and the size of each profile is measured in the background. After removing, the tool reports how much space was **actually freed** (the change in free space on the drive) and how much is free now.

Everything is logged to `%ProgramData%\Windows-Fix-Up\Profile-Cleanup`: the profiles found (with the source of each date and why any were kept), the free space before and after, and the result of each removal. Use **Open log** in the GUI.

## Notes Column

| Note | Meaning |
|---|---|
| In use | Signed in, or something is running as this user. Never removed. |
| You (running this tool) | The account running the tool. Never removed. |
| Signed in at this computer | The person at the screen. Never removed. |
| Not listed by Windows | Has a registry entry, but Windows does not report it as a profile, so it cannot be removed safely. |
| Account not found | The account no longer exists, or its domain cannot be reached right now. |
| Account deleted | A local account that has been deleted. Its profile is usually safe to remove. |
| Folder is missing | The registry entry remains but its folder is gone. Removing it cleans up the entry. |
| Temporary profile / Corrupt | Windows marked the profile this way. |
| Roaming (removes the local copy only) | The server copy is not touched. |
| Not linked to any profile | An orphaned folder (see above). |

## Command Line

Any parameter runs it in the console instead of the GUI. **Nothing is removed without `-Delete`.** Without it, you see what would be removed.

```shell
:: List every profile, with sizes
Run-Windows-Profile-Cleanup.bat -IncludeSize

:: Show what would be removed: profiles unused for 14 days or more
Run-Windows-Profile-Cleanup.bat -OlderThanDays 14 -IncludeSize

:: Remove them (asks you to type DELETE first)
Run-Windows-Profile-Cleanup.bat -OlderThanDays 14 -Delete

:: Unattended: 30 days, orphaned folders too, keep service accounts and Administrator
Run-Windows-Profile-Cleanup.bat -OlderThanDays 30 -IncludeOrphanedFolders -Exclude "CONTOSO\svc_*,Administrator" -Delete -Force
```

From PowerShell you can also run the script directly, and get objects back for reports:

```powershell
.\Windows-Profile-Cleanup.ps1 -IncludeSize -PassThru | Export-Csv profiles.csv -NoTypeInformation
```

| Parameter | Description |
|---|---|
| `-OlderThanDays <n>` | Selects the profiles not used for at least this many days. |
| `-User <names>` | Selects profiles by user name (`DOMAIN\user` or `user`), SID or folder. Wildcards work (`'CONTOSO\*'`). With `-OlderThanDays`, a profile must match both. |
| `-Exclude <names>` | Never selects these (same matching as `-User`). |
| `-IncludeOrphanedFolders` | Lets `-OlderThanDays` and `-User` also pick orphaned folders. |
| `-Delete` | Removes the selected profiles. Without it, only shows what would be removed. |
| `-Force` | Removes without asking (for scripts and RMM tools). Needed when nobody is there to confirm. |
| `-IncludeSize` | Measures each profile's size (slower). |
| `-PassThru` | Outputs the profiles as objects instead of a table. |
| `-List` | Lists the profiles (the default when nothing is selected). |
| `-Cli` | Uses the console even with no other options. |
| `-LogFolder <path>` | Where to write the log. Default: `%ProgramData%\Windows-Fix-Up\Profile-Cleanup`. |

Exit codes: `0` success (or nothing to do), `1` some profiles could not be fully removed, `2` invalid options or confirmation needed.

### Remote / RMM

The script needs administrator rights and asks for them itself. Agents that run as `SYSTEM` already have them. Always include `-Force` when nobody is at the screen:

```powershell
$Url  = 'https://raw.githubusercontent.com/bryceforsm/Windows-Fix-Up/refs/heads/main/Additional/Windows-Profile-Cleanup/Windows-Profile-Cleanup.ps1'
$Dest = Join-Path $env:TEMP 'Windows-Profile-Cleanup.ps1'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest -Uri $Url -OutFile $Dest -UseBasicParsing
powershell.exe -ExecutionPolicy Bypass -File $Dest -OlderThanDays 30 -Delete -Force
```
