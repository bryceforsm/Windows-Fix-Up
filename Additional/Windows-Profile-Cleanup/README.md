# Windows Profile Cleanup

> [!NOTE]
> This is a specialized companion to the main [Windows Fix-Up](../../README.md) script. It does one job: **finding user profiles that nobody uses any more and removing them** to free up disk space. This is common on shared, lab and office PCs where many people have signed in over the years.
>
> Like the other companion scripts, it is not fully fleshed out: it is less polished and less tested than Windows Fix-Up, but useful in the situation it is made for. Start with Windows Fix-Up unless you know you need this one.

It lists every user profile stored on the computer (local, domain and Microsoft Entra accounts), shows when each one was **really** last used and how much space it takes, and removes the ones you pick. It can also select every profile older than a number of days for you (14 by default). It also finds **orphaned folders**: folders in `C:\Users` that no profile points to any more. It has a GUI and a full command line, and it can [work on other computers](#running-on-other-computers) over the network, from the window or the command line.

<p align="center">
  <img src="../../docs/screenshots/profile-cleanup.png" alt="Windows Profile Cleanup connected to another computer: a list of user profiles with when each was last used, how that is known, its size and notes, with the profiles older than 14 days selected for removal" width="860">
</p>

## How to Run It

1.  **Download** both `Run-Windows-Profile-Cleanup.bat` and `Windows-Profile-Cleanup.ps1` into the same folder. (If the `.ps1` is missing, the batch file downloads it from GitHub.)
2.  **Double-click** `Run-Windows-Profile-Cleanup.bat`. The window opens without asking for administrator rights. To remove profiles on this computer, click **Restart as administrator** and then **Yes**. (Without administrator rights it shows this computer read-only, without the sizes of other people's folders. Other computers don't need administrator rights here at all.) Right-click the batch file and choose **Run as administrator** to skip that step.
3.  **Pick the computer:** it starts with this one. To work on another, type its name in **Computer** and click **Connect** (see [Running on Other Computers](#running-on-other-computers)).
4.  **Choose** the profiles to remove: tick them one by one, or set the number of days and click **Select old profiles**. Then click **Remove selected profiles** and confirm.

The window opens in PowerShell 7 if it is installed (also if you open the `.ps1` directly, which starts Windows PowerShell 5.1), otherwise in Windows PowerShell 5.1. Add `-UseWindowsPowerShell` to always use 5.1. The log records which one ran.

## How "Last Used" Is Worked Out

The obvious source, the `LastUseTime` of `Win32_UserProfile`, is **not used**: backups, antivirus scans and Windows updates touch the profile's files and move that date, so old profiles look recently used. Instead the tool uses the newest of these records, which only change when someone really signs in or out:

1.  **Windows' own sign-in and sign-out record** for the profile (`LocalProfileLoadTime` and `LocalProfileUnloadTime` under `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\<SID>`, or `ProfileLoadTime` on older Windows). Only the profile service writes these.
2.  **Windows' sign-in history:** the sign-in and sign-out events in the User Profile Service event log. It is small, so it reaches back weeks to months.
3.  **For local accounts:** the account's own last sign-in from the local account database.

**Only if none of those exist**, an estimate:

4.  **When the user last opened a file** (their *Recent* folder). Windows updates don't write there.
5.  **When their settings files last changed** (`NTUSER.DAT`, `UsrClass.dat`). Windows updates change these in **every** profile at once. So when three or more profiles' settings files changed within minutes of each other, that date is not used: the date shows as unknown, with a note saying so.

The **How it is known** column shows which source each date came from. Profiles with no date are never selected automatically.

## What Is Never Removed

* Profiles that are **in use**: the person is signed in (even if disconnected), or something is running as them.
* **System profiles**, the **account running the tool**, and whoever is **signed in at the screen**.
* Profiles that Windows itself does not list (they cannot be removed safely).
* `Public`, `Default`, the `Default User` and `All Users` links, and any folder that a profile points to (including broken `SID.bak` entries).

Profiles are removed the way Windows does it (**System Properties > User Profiles > Delete**), which removes both the folder and its registry entry. **User accounts are not deleted.** If someone signs in again, they get a fresh profile. For roaming profiles only the copy on this computer is removed.

## Orphaned Folders

Folders directly inside the profiles folder (usually `C:\Users`) that no profile points to. Typical examples are leftovers from failed removals, `user.DOMAIN.000`-style copies and `defaultuser0`. They are always listed, but because their date can only be estimated (when the folder last changed), **Select old profiles** only picks them when **Also select orphaned folders** is ticked (`-IncludeOrphanedFolders` on the command line). You can always tick one yourself.

Before deleting, the tool checks again that the folder is still orphaned. Links inside the folder are removed without following them, so nothing outside the folder is touched.

If some of it can't be deleted (it belonged to an account that no longer exists, or has its own permissions), the tool **takes ownership** and tries again. It goes one folder at a time: the Administrators group becomes the owner and gets full control of that folder, read-only files are made writable, and links are taken over and removed as links. It does **not** use `takeown /r` or `icacls /t`, because both follow links and would change folders outside the profile (even Windows' own). Files that are still in use stay; the tool says so, and they go after a restart.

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
| Date unknown: settings of all profiles changed together | The only date available was when the settings files changed, and that happened in several profiles at the same moment: a Windows update, not the users. Not selected automatically; check it yourself. |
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
| `-ComputerName <names>` | Runs on these computers over PowerShell remoting instead of this one (see below). |
| `-Credential <user>` | The account to connect with: an administrator on those computers. Give a user name to be asked for the password. |
| `-TestConnection` | With `-ComputerName`: only checks whether each computer can be reached and managed, and explains why not. |
| `-UseSSL` | With `-ComputerName`: connects over HTTPS (TCP 5986) instead of HTTP (TCP 5985). |
| `-LogFolder <path>` | Where to write the log. Default: `%ProgramData%\Windows-Fix-Up\Profile-Cleanup`. |
| `-UseWindowsPowerShell` | Opens the window in Windows PowerShell 5.1 even if PowerShell 7 is installed. |

Exit codes: `0` success (or nothing to do), `1` some profiles could not be fully removed, `2` invalid options or confirmation needed, `3` one or more computers could not be reached or used.

### Running on Other Computers

It works on other computers over PowerShell remoting (WinRM). Nothing needs to be installed on them first, but the account you connect with must be an administrator there.

**In the window:** type the computer's name (or IP address) in **Computer** and click **Connect**. To use a different account than your own (for example a domain admin account), click **Use another account...** first. The connection check below runs in the window, with a tick for each step that passes; if one fails, it says why and what to do. When a different account could fix it (the password was not accepted, or the account is not an administrator there), a **Try another account...** button appears right there and connects again with the account you enter. Once connected, everything (the list, sizes, free space, removing) happens on that computer, and the confirmation names it. **This computer** goes back to the computer you are on. One computer at a time; removals are logged on that computer and on this one.

**From the command line:** add `-ComputerName`, and the tool runs on those computers instead, one after another. It sends itself there. This computer doesn't need administrator rights.

```shell
:: Check first: can these computers be managed remotely? (Changes nothing.)
Run-Windows-Profile-Cleanup.bat -ComputerName PC01,PC02,PC03 -TestConnection

:: Preview on all three, confirm once, then remove
Run-Windows-Profile-Cleanup.bat -ComputerName PC01,PC02,PC03 -OlderThanDays 30 -Delete -Credential CONTOSO\admin
```

Before running anything, each computer goes through a quick check, step by step. It stops at the first step that fails and says **why**, and **what to do about it**:

| Step | If it fails, it usually means | What to do |
|---|---|---|
| 1. Find the name | DNS has no record of it: typo, wrong network, or not on the VPN. | Check the spelling, use the full name (`pc01.contoso.com`) or the IP address. |
| 2. Ping | Only informational: many firewalls (on the computer or on the network) block ping. | Nothing, unless step 3 fails too. Then the computer is off, asleep, not on this network, or a firewall drops everything from here. |
| 3. Remoting port (TCP 5985) | **Refused:** the computer answered, but PowerShell remoting isn't turned on.<br>**No reply:** the connection was dropped on the way by a firewall: the one on that computer, or a **network firewall, router access list (ACL), VLAN or VPN rule** between the two computers.<br>**Unreachable:** there is no network route to it from here. | On that computer, as administrator: `Enable-PSRemoting -Force` (or turn it on for all computers with Group Policy). A network set to **Public** blocks it: set it to Private or Domain.<br>Ask the network team to allow TCP 5985 (5986 with `-UseSSL`) from your computer to it, and check its own firewall or security software allows Windows Remote Management.<br>Check you are on the right network or VPN. |
| 4. WinRM answers | Something else is on that port, the WinRM service is broken, or a proxy or inspecting network firewall interferes. | On that computer: `winrm quickconfig`, or restart the Windows Remote Management service. |
| 5. Sign in | **TrustedHosts:** the computer is in a workgroup or was given by IP address, so it can't be verified through a domain.<br>**Access denied:** the account isn't an administrator there.<br>**Kerberos:** the name is an alias, the clocks differ by more than 5 minutes, or its domain account is broken. | Use its domain name, or add it to `TrustedHosts` and use `-Credential`.<br>Use `-Credential` with an admin account. Local accounts other than the built-in Administrator are blocked over the network by default; a domain admin avoids this.<br>Use its real full name, check the clocks, rejoin the domain if needed. |
| 6. Administrator | Signed in, but the account isn't an administrator there. | Use `-Credential` with an admin account for that computer. |

From the command line, computers that pass are cleaned up one after another, and a summary at the end shows the result for each. Removing needs confirmation as usual: with `-Delete` but no `-Force`, it first shows what would be removed on every computer, then asks you once. Each computer keeps its own log in `%ProgramData%\Windows-Fix-Up\Profile-Cleanup`. With `-PassThru`, the objects come back with a `PSComputerName` column.

### Remote / RMM

From the command line, working on this computer needs administrator rights, and the script asks for them itself. Agents that run as `SYSTEM` already have them. Always include `-Force` when nobody is at the screen:

```powershell
$Url  = 'https://raw.githubusercontent.com/bryceforsm/Windows-Fix-Up/refs/heads/main/Additional/Windows-Profile-Cleanup/Windows-Profile-Cleanup.ps1'
$Dest = Join-Path $env:TEMP 'Windows-Profile-Cleanup.ps1'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest -Uri $Url -OutFile $Dest -UseBasicParsing
powershell.exe -ExecutionPolicy Bypass -File $Dest -OlderThanDays 30 -Delete -Force
```
