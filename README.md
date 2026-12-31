# Windows Fix-Up Script

[![Latest release](https://img.shields.io/github/v/release/bryceforsm/Windows-Fix-Up?label=latest%20release)](https://github.com/bryceforsm/Windows-Fix-Up/releases/latest)

> [!NOTE]
> This script was born out of the necessity for one IT professional to find a lazy-yet-effective way to fix the recurring computer problems of friends and family. Think of this as the 'shotgun' approach to Windows repair. It is not designed to isolate a root cause, it is a blunt instrument intended simply to force Windows back into a working state. While it's generally safe and has saved countless hours of phone support, please exercise caution when running it in a production or enterprise environment.

This PowerShell script automates a sequence of common Windows repair and maintenance tasks. It is designed to be a comprehensive "fix-it" tool for resolving system instability, update failures, application problems, and file system corruption.

## Quick Start (Easiest: the GUI)

No PowerShell knowledge needed.

1.  **Download:** Click [**Windows-Fix-Up.bat**](https://github.com/bryceforsm/Windows-Fix-Up/releases/latest/download/Windows-Fix-Up.bat) to download the latest release. It's one file with everything inside; you don't need anything else from this page. If your browser blocks the download, get [**Windows-Fix-Up.zip**](https://github.com/bryceforsm/Windows-Fix-Up/releases/latest/download/Windows-Fix-Up.zip) instead and extract it. Every release, with what changed and the file checksums, is on the [Releases page](https://github.com/bryceforsm/Windows-Fix-Up/releases).
2.  **Run:** Double-click **`Windows-Fix-Up.bat`** in your Downloads folder. A small window explains why it needs administrator rights: click **Continue**, then **Yes** on the Windows permission prompt. (The prompt names *PowerShell*, the program Windows Fix-Up runs in.)
3.  **Choose and start:** Switch on any optional fixes you want (or click **Recommended**), then click **Start Fix-Up**. Type in **Find an option** to narrow the list (a word from the name or description, or the command-line switch). Fixes for software an organization installs (**Repair Software Center** for the Configuration Manager client, **Fix Intune check-in**) appear under **Organization** only on a computer that has it. The standard repairs always run; **See everything it does by default, and why** lists each one, what it does and why.

<p align="center">
  <img src="docs/screenshots/setup.png" alt="The Windows Fix-Up window: computer details with the Choose steps and System details buttons, a list of optional fixes with a search box and on/off switches, the restore point and automatic restart settings, and the Start Fix-Up button" width="760">
</p>

While it runs, the window shows which step it's on, a checklist of the steps that are done and still to come, overall progress, and the full log. It keeps the computer awake and offers to restart when it's done. You can stop at any time. Log files are saved in `%LOCALAPPDATA%\Windows-Fix-Up`.

Every window can be resized and maximized. The window is light or dark to match Windows' own setting (**Settings > Personalization > Colors > Choose your app mode**), and follows it if you change it. It also fits small screens: on a short laptop screen the header gets slimmer and the setup page scrolls as a whole, with the **Start Fix-Up** button always in view. The round button at the top right switches between **same as Windows**, **light** and **dark**; a light or dark choice is remembered for next time.

<p align="center">
  <img src="docs/screenshots/running.png" alt="Windows Fix-Up during a run: the current step and its progress at the top, a checklist of finished and remaining steps on the left, and the live log on the right" width="760">
</p>

### Running Single Steps

To run one step, or a few, instead of the whole repair, click **Choose steps** (next to **System details**). It lists every step, the standard ones and those of the optional fixes, in the order they run, each with what it does and why. Type in **Find a step** to narrow the list. Click a step's **Run** button to run just that step, or switch on several and click **Run selected**: they run in the listed order, with the same progress, log and summary as a full run. A step that needs another one brings it along (clearing a browser's files first closes the browsers). When it's done, **Back to the start** returns to the first page to run something else.

<p align="center">
  <img src="docs/screenshots/choose-steps.png" alt="The Choose steps window: every step with what it does and why, an on/off switch and a Run button on each, and Run selected at the bottom" width="640">
</p>

### System Details (Finding What's Wrong)

Click **System details** (top right of the window, or at the bottom while it runs) for a read-only look at anything that could be breaking Windows. Nothing is changed. To go straight there, click **Open System details instead** on the first window, the one that asks for permission: Windows still asks for administrator rights, then only System details opens. It takes a few seconds (up to half a minute on a slower computer) and fills in section by section. Type in **Find in details** to show only the rows that mention something (a word from a name, a value or a section). The sections are listed on the left, each with its icon and a count of its warnings and problems: click one to go to it, and the one you are reading is highlighted.

At the top, six tiles sum the computer up at a glance: how busy the processor is (with a graph of the last two minutes), memory in use and the free space on the Windows drive (each with a bar), time since the last restart, whether it is protected (antivirus and firewall) and when the last update was installed. Processor and memory update every two seconds while **Live updates** is on, and a tile turns amber or red when what it shows needs attention.

<p align="center">
  <img src="docs/screenshots/system-details.png" alt="The System details window: six tiles at the top (processor with a small graph, memory, drive C:, time since restart, security and updates), a Worth a look list of warnings, the list of sections on the left with icons and warning counts, and sections with copyable details, including the programs using the most memory and the processor, each with a bar" width="760">
</p>

* **Computer and Windows:** model, serial number (the motherboard's on a computer someone built), BIOS age, Windows version and install date, time since the last real restart (and whether Fast Startup is on), pending restarts, whether it is joined to a work or school (Microsoft Entra ID) or a domain, language, region format and time zone, activation, the Windows product key stored in the firmware (hidden until **Show key**, like the BitLocker keys below), whether a work or school organization manages the computer (domain, Microsoft Entra ID, Intune or another management service, Group Policy) so it is clear why some settings cannot be changed, whether the clock is right (compared with time.windows.com) and set automatically, and whether the Windows Recovery Environment ("Reset this PC") is on. On a computer an organization manages, also when its Group Policy last applied and the parts that failed, and when it last checked in with Intune or another management service. **Windows support** says until when this version of Windows gets security updates (Microsoft's dates for Home and Pro, Enterprise and Education, and LTSC), and warns when they have ended or end within four months.
* **Windows 11 compatibility** (only shown when something is not met, or on Windows 10): which of Microsoft's requirements the computer misses (processor, cores and speed, memory, disk size, UEFI, GPT disk, Secure Boot, TPM 2.0), Windows Update's own verdict if it says no, and one line summing it up. On Windows 10 it also points out that support has ended. On Windows 11 it shows whether the computer was upgraded despite unsupported hardware, which can stop feature updates.
* **Processor and memory:** the processor's cores, threads, speed and socket, and whether virtualization is on; memory in use, slots used and the most the computer supports, each memory module (size, type, speed, maker and part number), the page file, and times the processor was slowed down in the last week (usually heat: dust, a failing fan, or a weak power adapter).
* **Power and sleep:** battery wear, charge and cycles (on a laptop), the power plan and Windows 11's power mode, when the screen turns off and the computer sleeps or hibernates (plugged in and on battery), wake timers, what the power button and closing the lid do, a processor speed cap set in the power plan (99% turns off Turbo Boost), hibernation and Fast Startup, the devices that can wake the computer, and how often it woke up in the last week.
* **Drives:** free space as a bar for every drive with a letter, including USB sticks and memory cards (marked removable) and mapped network drives (blue, amber when getting full, red when almost full; only the Windows drive is judged strictly), disk health, wear and temperature, each disk's partitions drawn to scale (with how full each drive is), the "needs a disk check" flag, disk errors from the last 30 days (with which disk they were on), and OneDrive: the accounts signed in, whether it is running, and which of Desktop, Documents and Pictures it holds (a warning when they are in OneDrive but it is not running). **What fills the Windows drive** lists the usual big items biggest first, each with what to do about it: Downloads, Desktop, Documents, Pictures, Videos, the Recycle Bin, temporary files, Windows Update downloads, Windows.old, the hibernation and page files, OneDrive files kept on the computer, other accounts, and app data broken down by program (for example Local\Google or Roaming\Discord).
* **Crashes and stability:** the Reliability Monitor score, blue screens and their stop codes, unexpected shutdowns, hardware (WHEA) errors, programs and services that keep crashing or freezing ("Not responding") with the program file of each, the last memory test result, the result of the last system file check (SFC) and whether Windows has marked its store of system files as damaged.
* **Updates and recent changes:** first, **What happened (14 days)**: updates, programs and drivers installed, blue screens, unexpected shutdowns, crashes and restore points in one list, newest first, so you can see what came just before a problem. Then the last update installed, failed updates with their error codes, update services and policies that block updates, the restore points (the newest one's age), and the updates, programs and drivers installed in the last 14 days ("did it start after one of these?").
* **Devices and drivers:** devices with a problem and what the code means, USB and Bluetooth devices that keep disconnecting or stopped answering (last 7 days), graphics driver age, graphics driver resets ("the screen goes black for a second", last 30 days), sound (the default speaker, its volume and whether it is muted, turned-off devices, the Windows Audio service), the microphone (its level, mute, privacy settings that block apps from it, and which programs are recording from it right now), the camera (working or turned off, and privacy settings), the screens connected (name, size, connection), and printers (the default one, one set to work offline, documents stuck waiting, a stopped Print Spooler).
* **Security:** more than one antivirus at once, Defender definitions, firewall, User Account Control, core isolation (memory integrity), Secure Boot and TPM, and Windows Hello: whether the computer has a face camera or fingerprint reader, who has set up face or fingerprint sign-in (and when it was last used), what the last sign-in used, and settings such as Windows Hello-only sign-in, Enhanced Sign-in Security, dynamic lock and an organization's Windows Hello for Business policy. It also lists what Microsoft Defender found in the last 30 days and whether each was dealt with, scheduled tasks that look like adware or malware coming back (hidden or encoded PowerShell, scripts, unsigned programs in user or temporary folders) and leftovers whose program is gone, and looks for remote access programs (TeamViewer, AnyDesk, ScreenConnect and about 30 others, installed, running or starting with Windows, with where they are; scammers who call pretending to be support leave these behind) and browser policies that force extensions, a search engine or a home page on Edge, Chrome, Brave or Firefox (the sign of many browser hijackers), and says whether the computer's organization explains them. Also the extensions in each profile of Edge, Chrome, Brave and Firefox: on or off, version, when each was added, and where it came from. Ones that did not come from the browser's store (added by another program, or loaded from a folder) are pointed out, since that is how adware usually arrives. Defender's last quick and full scan, its definitions and tamper protection. **Failed sign-ins (7 days)** per account: how many, why (wrong password, no such account, locked out), how (at the screen, over the network, Remote Desktop) and from where, with a warning for password guessing. **SmartScreen** (apps and files, Store apps, Edge), Smart App Control and blocking of potentially unwanted apps. **Remote Desktop**: whether others can connect, whether they must sign in first (NLA), the port, who may connect and who connected in the last 30 days.
* **Accounts and groups:** who is signed in, the local user accounts (administrator or standard, and built-in accounts that are turned on), and who is in each local group, Administrators first: also domain and Microsoft Entra ID accounts and groups, and accounts that were deleted. Whether the signed-in account's profile loaded normally, or Windows signed it in with a temporary one (files and desktop seem gone). Every user profile stored on the computer, also cached profiles of people who signed in only once, with when each was really last used (from Windows' sign-in records, as [Windows Profile Cleanup](Additional/Windows-Profile-Cleanup/README.md) finds it), and orphaned folders in C:\Users that no profile uses. **Local account passwords**: for each account that is turned on, when its password was last changed, whether it expires or is needed at all (accounts that sign in with a Microsoft account are changed online), flagging administrator passwords older than 3 years.
* **BitLocker drive encryption:** for each drive, whether it is encrypted (also Windows Home's "device encryption"), and whether protection is on, suspended or still waiting to be turned on. For each recovery key it shows the key ID and whether a copy was saved to a work or school account. **Show key** and **Copy key** let you save the key before you need it: after a BIOS update or a repair, Windows can ask for it, and without it the files are gone. A copied key is kept out of clipboard history and cloud clipboard sync, and keys are never included in the copied or saved report.
* **Network:** adapters with their IPv4 and IPv6 addresses, MAC address, gateway, DNS servers, Wi-Fi network name and a VLAN set on the adapter (also the MAC address of adapters that are not connected). On a wired adapter, **Find switch port and VLAN** listens for up to a minute for the network switch to announce itself (LLDP, or CDP on Cisco) and shows the switch, the port the cable is plugged into, its VLAN and voice VLAN. Office switches send this; home routers and unmanaged switches usually do not. It uses Windows' Packet Monitor (pktmon) and leaves it as it was. If another program is already using Packet Monitor, it shows what it can find out about it (its filters, a capture that is running and the file it saves to, and the pktmon command and what started it), and offers to clear them away and search anyway. Its own filters left from a search that was cut off are removed by themselves. The section also shows Wi-Fi quality (signal, band, Wi-Fi standard, speed, and how often it dropped in the last week), an internet test step by step (the network, the router, DNS, the internet, secure sites) that says where it stops and what to do, with a **Test the connection** button: for about 15 seconds it measures how fast and how steadily the router and the internet answer, and how fast names are looked up, then says whether slowness or drops come from the Wi-Fi (or cable) or from the internet connection itself, proxies (the signed-in person's), and hosts-file entries that block Microsoft sites. **Shared folders**: the folders this computer shares and who may open them, warning when anyone on the network can change them, and whether the old, unsafe SMBv1 file sharing is on.
* **Network connections:** the connections in and out, updated every few seconds while the window is open, by program, with the name (from DNS) of the computer at the other end first, then its IP address and port; hold the mouse over a program to see its file; the ports other computers can connect to, and whether Remote Desktop is on.
* **Startup and running programs:** how long Windows took to start the last few times, startup programs and the command each one runs, what is using memory and the processor right now, each with a bar sized by its share (updated every few seconds; hold the mouse over a program to see its file), automatic services that are not running, temporary files.
* **Apps, Office and Search:** whether programs, scripts and shortcuts open the Windows way (file associations for .exe, .com, .bat, .cmd and .lnk, which malware and wrong "Open with" choices change), whether the parts of Windows that make up Start, the taskbar, search and the Store are there for the signed-in account, Store and built-in apps that failed to install or update, Windows Search (running, its index size and errors), Microsoft Office (which one, version, update channel, whether it updates itself, editions that no longer get security updates, more than one installed), and a **Check for program updates** button that asks winget which installed programs have a newer version. **Installed programs**: every desktop program with its version, publisher, install date and size, copyable as a table for Excel.

Each item is marked OK, a note, a **warning** or a **problem** with a plain explanation, and warnings and problems are also listed at the top under **Worth a look**. Everything can be copied: point at a value (the computer name, serial number, Windows build, an IP or MAC address, a group member, a connection) and click the copy icon that appears beside it. Any text can also be selected and copied with Ctrl+C, and right-clicking a line offers each of its values, the whole line, or, for connections, a table to paste into Excel. **Copy report** and **Save report** produce a text version to send to whoever is helping, and **Save report** can also save it as a web page (choose *Web page* as the file type): the same sections, marks and Worth a look list, easy to read in any browser and to print. Both include the computer name, serial number, accounts and network addresses and connections, but never a key. To open only System details, without the repair window, run `Windows-Fix-Up.bat -Details`.

Nothing needs to be installed first. Windows Fix-Up runs in **PowerShell 7** if it's installed and otherwise uses **Windows PowerShell 5.1**, which comes with Windows; the window shows which one it is using. The one step that only works reliably in 5.1 (re-registering built-in apps) always runs in 5.1 behind the scenes. To force 5.1 for everything, run `Windows-Fix-Up.bat -UseWindowsPowerShell`.

> [!TIP]
> Because it came from the internet, your browser or Windows may warn you about the file. In the browser, choose **Keep**. If a blue "Windows protected your PC" box appears, click **More info → Run anyway**. Nothing else is downloaded while it runs.

### Another Computer on the Network

Windows Fix-Up can also repair, or look over, another computer on your network, over PowerShell remoting.

**Repairs.** Click **Other computer...** (at the end of the line with the computer's name, at the top) and type its name or IP address, or run `Windows-Fix-Up.bat -ComputerName PC-0142`. Once it connects, the window is about that computer: the line at the top shows its name, Windows version and free space, the warnings are about it (on battery, waiting to restart, low on space), and the optional fixes are the ones that fit it. **Reset network settings** and **Remove and reinstall all network adapters** are left out, because they would cut the connection, and the fixes for work computers are offered when that computer has Configuration Manager or Intune. **Start Fix-Up on PC-0142** copies Windows Fix-Up to a new folder in `C:\Program Files\Windows-Fix-Up\Remote` there (only administrators can change files there) and runs it as a scheduled task with full rights (as SYSTEM), so the repairs work as they would on that computer itself. The steps, progress and log show in this window as for a run here. The repairs keep going if the connection drops (the window connects again, for up to 30 minutes) or if this window closes. **Stop** stops them there. When they end, the log is copied to `%LOCALAPPDATA%\Windows-Fix-Up\Remote-logs`; the copy of the script and the task remove themselves, and the folder with the output and the log stays there for 30 days. **Restart now**, and **Restart automatically when finished**, restart that computer, not this one. **System details** reads that computer too, and **This computer** in the dialog goes back to the one Windows Fix-Up runs on. Let whoever uses that computer know first: some fixes close browsers or restart Explorer.

**From the command line,** give the repair switches with `-ComputerName`, for example `Windows-Fix-Up.bat -ComputerName PC-0142 -RunDiskCleanup -InstallWindowsUpdates`. They run there the same way, and this console shows what they print. `-All` switches on every optional fix that fits that computer. Before it starts, it asks you to confirm (`-Unattended` skips that, and the restart question at the end). Press **Ctrl+C** to stop the repairs there. It signs in with your account, and asks for another one if that is refused; from PowerShell, running the `.ps1`, `-Credential (Get-Credential)` gives the account up front. It needs no administrator rights on this computer.

**System details.** Click **Other computer...** at the bottom of System details, or run `Windows-Fix-Up.bat -ComputerName PC-0142 -Details`. The same sections, tiles and Worth a look list fill in, and the reports carry that computer's name. Nothing is copied to or changed on that computer. A few things work on this computer only, so they are left out for another one: **Live updates** (the tiles show one reading, taken when the details are collected), **Test the connection**, **Check for program updates** and **Find switch port and VLAN**.

What it needs:

* **An administrator account of that computer.** On a domain, your own sign-in is used. Otherwise, tick **Sign in with another account** and type an account of that computer (just its name, or `PC-0142\name`) and its password. The password is kept only while the window is open.
* **PowerShell remoting turned on there.** It is off on Windows 10 and 11 unless an organization turned it on. To turn it on, on that computer open PowerShell as administrator and run `Enable-PSRemoting -Force` (or `Enable-PSRemoting -SkipNetworkProfileCheck -Force` if its network is set to Public, which allows only computers on the same network).
* **Outside a domain, a trusted name on this computer.** Windows only signs in to a computer outside your domain if it is on this computer's trusted list. In PowerShell as administrator on this computer: `Start-Service WinRM`, then `Set-Item WSMan:\localhost\Client\TrustedHosts -Value 'PC-0142' -Concatenate -Force`.

When it can't connect, the dialog says why (no such name, no answer from remoting, the account was refused, the password is wrong, or the name needs to be trusted) and what to do about it, with the commands above ready to copy.
### How the One File Works

`Windows-Fix-Up.bat` is the whole tool in one file, and it's plain text, so anyone can read exactly what it runs. Its first line (`<# :`) is a label to cmd and the start of a comment to PowerShell, so the file is both a batch file and a PowerShell script. cmd runs the few batch lines at the top, which copy the file to `%LOCALAPPDATA%\Windows-Fix-Up\Windows-Fix-Up.ps1`, pick PowerShell 7 or 5.1, and start it. PowerShell skips those lines as a comment and runs the rest: the GUI section, then the repairs.

**To change it, edit [`src/Windows-Fix-Up.ps1`](src/Windows-Fix-Up.ps1)**, not the `.bat`. [`tools/Build-WindowsFixUp.ps1`](tools/Build-WindowsFixUp.ps1) puts the batch launcher in front of it and writes `Windows-Fix-Up.bat`. It also refuses to build if the script has syntax errors or non-ASCII characters, which Windows PowerShell 5.1 would misread. You rarely need to run it yourself:

- **Locally:** run `git config core.hooksPath .githooks` once per clone. After that, every commit that changes a script sets its version to today's date (see [Versions](#versions)), and every commit that changes the `.ps1` rebuilds the `.bat` and includes it in the same commit.
- **On GitHub:** the **Checks** workflow fails a pull request whose `.bat` does not match the `.ps1`, and checks that every script parses in PowerShell 7 and 5.1.
- **By hand:** `.\tools\Build-WindowsFixUp.ps1` builds it, and `-Check` only reports whether the `.bat` is out of date.

The GUI reads its options from the script's `param()` block and its step checklist from the `Invoke-Task` calls. A new switch with a `HelpMessage`, or a new `Invoke-Task` step, shows up in the GUI without any GUI changes. `.gitattributes` stores the `.bat` byte-for-byte because cmd needs its CRLF line endings. Releases are made with `tools/New-Release.ps1`; see [docs/RELEASING.md](docs/RELEASING.md).

## How to Run This Script (Command Line)

The same file runs without the GUI when you give it any switch. Open Command Prompt or PowerShell in the folder where you saved it (e.g., `cd C:\Users\YourUser\Downloads`) and run, for example:

```shell
.\Windows-Fix-Up.bat -Cli                                         # text menu for choosing options
.\Windows-Fix-Up.bat -Unattended -AutoReboot -DisableBrandBloat   # no prompts
```

It asks for administrator rights (click **Yes**) and runs in a new window. That window shows one line per step with a check mark and how long it took, a progress bar for the long steps (SFC, DISM), the notes and findings under each step, and a summary at the end. The tool output and detail go to the log file only. Logs are saved in `%LOCALAPPDATA%\Windows-Fix-Up`; press **L** at the end to open the log. When the output is redirected (for example `> output.txt` or a remote management tool), the script prints plain lines instead. Because the file is also a PowerShell script, you can save a copy as `Windows-Fix-Up.ps1` and run that from PowerShell with the same switches.

## Command-Line Parameters

Giving any of these switches runs the repairs in the console instead of opening the GUI:

| Parameter | Description |
|---|---|
| `-Unattended` | Runs the script without any user prompts. It will not ask for confirmation to start. |
| `-AutoReboot` | When used with `-Unattended`, this will automatically configure the script to restart the computer upon completion. If used without `-Unattended`, it pre-answers 'Y' to the automatic restart question. |
| `-ResetWMI` | Forces a rebuild of the WMI repository without attempting to salvage it first. This can be useful if you suspect deep-rooted WMI corruption. |
| `-DisableHibernation` | Disables hibernation and fast startup by running `powercfg.exe /hibernate off`. See [Why Disable Hibernation and Fast Startup?](#why-disable-hibernation-and-fast-startup) for more details. |
| `-DisableBrandBloat` | Disables the background extras from HP, Dell, ASUS, Lenovo and Acer (telemetry, support and diagnostic agents, app-delivery helpers). Services that run the keys, sound, battery, fans, docks, printing and other hardware are left on. The maker's support app may stop finding updates. |
| `-ResetNetwork` | Resets the network stack (Winsock, TCP/IP), flushes the DNS cache, and renews the IP address. |
| `-RunDiskCleanup` | Runs the Windows Disk Cleanup utility (all categories except `Downloads`), then additionally clears system and per-user Temp folders, Windows Error Reporting archives, CBS/DISM logs, Panther setup logs, crash dumps, and the Delivery Optimization cache. |
| `-CleanupUpgradeFolders` | Removes leftover Windows upgrade folders (`Windows.old`, `$Windows.~BT`, `$Windows.~WS`, `$WinREAgent`, `$GetCurrent`). These can reclaim 10–30 GB after an in-place upgrade but are not needed once the new OS is confirmed stable. |
| `-ScheduleDiskCheck` | Always schedules a disk check (CHKDSK) of the Windows drive for the next restart: a file system check on an SSD, plus a bad-sector scan on a hard drive. Without it, the check is scheduled only when the drive shows signs of damage (see step 24). **The next restart takes longer** (an hour or more on a large hard drive). |
| `-RunDiskOptimization` | Performs a disk optimization on the C: drive. It will run a re-trim on an SSD or a defragmentation on an HDD. |
| `-ResetWindowsUpdate` | Resets the components of Windows Update by stopping services and renaming the `SoftwareDistribution` and `catroot2` folders. |
| `-InstallWindowsUpdates` | Installs all available updates from Microsoft Update (including other Microsoft products such as Office) using the Windows Update Agent built into Windows. No extra modules are downloaded. |
| `-UpdateAllWinGet` | Uses the Windows Package Manager (`winget`) to upgrade all installed applications that support it. |
| `-ResetIconCache` | Rebuilds the icon and thumbnail cache for every user profile. Fixes blank, wrong or blurry icons and thumbnails. **Explorer closes and restarts** (open File Explorer windows close). |
| `-CleanupNetworking` | Performs a deep cleanup of networking devices (`netcfg -d`). This removes all network adapters and requires a reboot to reinstall them. **Forces a reboot.** |
| `-ResetGroupPolicy` | Resets local Group Policy and the policy cache (the folders are kept as `*.old_<timestamp>` backups), then refreshes policy with `gpupdate /force`. Removes settings made with the Local Group Policy Editor. On a domain-joined computer it only runs when the domain can be reached. |
| `-ResetProxyAndHosts` | Resets the system (WinHTTP) proxy and the signed-in user's proxy settings, and resets the hosts file to the Windows default (a copy is kept as `hosts.bak-<timestamp>`). A proxy that a work or school network needs must be set again. |
| `-RepairConfigMgrClient` | **Offered only when the Configuration Manager client (SCCM/MECM, Software Center) is installed.** Turns back on and starts the services the client needs (WMI, BITS and what it depends on), checks its data in WMI, removes its downloads that BITS gave up on and cached content unused for 30 days, restarts the client and asks it for policy, apps and updates. If its WMI data is damaged or it will not start, it starts the client's own repair (`ccmrepair.exe`), which runs on in the background for 10 to 30 minutes. Nothing is uninstalled or reinstalled. |
| `-RepairIntuneCheckIn` | **Offered only when the computer is enrolled in Microsoft Intune.** Turns back on the services Intune needs (the push-message routing service `dmwappushservice`, the enrollment service, Windows Time and the Intune Management Extension) and the enrollment's check-in tasks, which "debloat" tools often turn off. It then sets the clock right, restarts the Intune Management Extension and starts a sync. An expired Intune certificate or missing check-in tasks are reported for the IT department. Nothing is enrolled, removed or reset. |
| `-RepairFileAssociations` | Puts back how programs (.exe, .com), scripts (.bat, .cmd) and shortcuts (.lnk) open when malware or a wrong "Open with" choice changed it. Only settings that differ from Windows' own are changed: on a healthy computer nothing is. Before changing anything it saves the current settings to `%ProgramData%\Windows-Fix-Up\Backups\file-associations_<timestamp>.reg` (open it to put them back), and if that fails it changes nothing. Other entries for these file types, such as context-menu extensions and "Open with" lists, are left alone. |
| `-RunDefenderScan` | Runs a Microsoft Defender quick scan (5 to 15 minutes) and lists any threats it finds. Skipped when another antivirus is in charge. |
| `-ScheduleMemoryTest` | Schedules Windows Memory Diagnostic for the next restart. The restart takes longer the more memory the computer has, roughly 1.5 to 3.5 minutes per GB: about 10 to 30 minutes with 8 GB, 1.5 to 3.5 hours with 64 GB. Windows Fix-Up shows the estimate for the computer. Nobody needs to be there: it restarts into Windows by itself. Use it for blue screens and random crashes. |
| `-RebuildRecoveryPartition` | If the recovery partition was deleted, creates a new one at the very end of the disk and puts the Windows Recovery Environment on it. The space comes from free space at the end of the disk, or from the end of the last partition there (about 1 GB), never from the middle of the disk. **It changes the disk's partitions, which a restore point cannot undo: back up first.** It is not part of `-All` or **Select all**: it has to be chosen on its own. |
| `-RestorePowerPlans` | Restores Windows' default power plans (`powercfg -restoredefaultschemes`). Custom and manufacturer plans are removed. |
| `-ClearBrowserCache` | Clears the cache of Edge, Chrome, Firefox, Brave, Opera and Vivaldi for every user profile (saved copies of websites, script and graphics caches). Fixes pages that load wrong and frees space. Sign-ins, history, bookmarks and passwords are kept. **Open browsers are closed**, the way Windows closes them for a restart, so they keep your tabs (if they don't come back by themselves, press Ctrl+Shift+T or look in the browser's History). |
| `-ClearBrowserHistory` | Clears browsing and download history, form entries and saved addresses in the same browsers, for every user profile. Bookmarks, passwords, payment cards, sign-ins and search engines are kept. **This cannot be undone**, and open browsers are closed. It is not part of `-All` or **Select all**: it has to be chosen on its own. |
| `-SkipRestorePoint` | Skips the System Restore point made before the repairs (and does not turn System Protection on). It is a setting, not an optional fix: in the GUI it is the **Create a restore point first** toggle at the bottom (on by default), and in the text menu it is **R**. `-All` and "Select all" never change it. |
| `-OnlySteps` | Runs only the steps whose `Invoke-Task` call starts on the given line numbers of the script (for example `-OnlySteps "5530,6273"`), and skips the rest. The GUI's **Choose steps** window uses it; the line numbers change from version to version, so it is meant for the GUI, not for typing by hand. |
| `-SkipInteractive` | Skips the interactive selection menu. Useful if you want to run with specific parameters (or defaults) without navigating the menu, but still want to see the output. |
| `-All` | **CAUTION:** Switches on every optional fix in this table (including `-AutoReboot` and `-CleanupNetworking`). It does not switch on `-SkipRestorePoint`, `-ClearBrowserHistory` or `-RebuildRecoveryPartition`. With `-ComputerName`, only the fixes that fit that computer (never `-ResetNetwork` or `-CleanupNetworking`). |
| `-Cli` | Opens the text menu in the console instead of the GUI (use this when you want the menu but no other switches). When a run is done, press **M** to go back to the menu (the options you chose stay switched on), **L** to open the log file, or **Enter** to close. |
| `-Details` | Opens only the System details window, to look a computer over without the repair screen. Nothing is changed; closing the window ends Windows Fix-Up. |
| `-ComputerName` | Another computer on the network, over PowerShell remoting (for example `-ComputerName PC-0142`). Alone, it opens the window to repair that computer; with `-Details`, System details for it; with repair switches (or `-All`), they run there and this console shows what they print. Not with `-Cli`. See [Another Computer on the Network](#another-computer-on-the-network). |
| `-Credential` | With `-ComputerName`, the administrator account of that computer to sign in with (from PowerShell: `-Credential (Get-Credential)`). Without it, your own sign-in is used, and Windows Fix-Up asks for an account if that is refused. |
| `-UseWindowsPowerShell` | Runs everything in Windows PowerShell 5.1 even if PowerShell 7 is installed. On its own it opens the GUI in 5.1. |

## The Log File

Every run writes a very detailed log to `%LOCALAPPDATA%\Windows-Fix-Up` (the GUI's **Open log file** button opens it). When there are logs from earlier runs, the GUI's **Previous runs** button lists them: when each one ran, how long it took, whether it finished, the version, the optional fixes that were on and what it found, with a button to open its log. Besides everything shown on screen, it contains:

* The system inventory described below (step 3), taken before anything is changed.
* Every change the script makes: each service started or stopped, file or folder removed, and setting changed (PowerShell's `VERBOSE` messages).
* For every step: how long it took, the last exit code, and the full details of every error, including ones the script deliberately ignores (message, error type, target, and the line that raised it).

The GUI and the console window stay readable by hiding the inventory and these detail lines; the log file has all of them.

> **Before sharing a log:** it includes the computer's name and serial number, user names, network (MAC and IP) addresses and the list of installed programs.

## What the Script Does

The script performs the following actions in sequence to repair and optimize your Windows installation. Along the way it notes what it found, and at the end it lists those findings in plain words (most important first), both in the console and on the GUI's finished screen. **Problems** need something the script can't do for you (such as replacing a failing drive), **warnings** are worth a look, **notes** are things it changed, and the rest are checks that passed.

1.   **Pending Restart Check**
    *   Checks whether Windows is already waiting to restart (component servicing, Windows Update, or pending file changes). SFC, DISM and Windows Update often fail or give misleading results until that restart happens. In the console menu you can restart right away; otherwise it carries on and notes it in the summary. The GUI shows the same warning before you start.

2.   **System Restore Point**
    *   Creates a restore point ("Before Windows Fix-Up") before anything is changed, so Windows can be put back if a repair, or an update that was waiting, makes things worse. Windows allows one a day, so a restore point from the last 24 hours is used instead.
    *   If System Protection is off, it is turned on for the Windows drive (using up to 5% of it), but only when at least 20 GB is free. It is left alone when a policy turns System Restore off. The `-SkipRestorePoint` parameter skips this step.

3.   **WMI Repository Verification and Repair**
    *   Checks the health of the Windows Management Instrumentation (WMI) repository. If it is found to be inconsistent, the script first attempts to salvage it. If salvaging is unsuccessful or the `-ResetWMI` parameter is used, it proceeds to rebuild the repository to resolve issues with system management tools and services.

4.   **System Inventory (in the log)**
    *   Before anything is changed, writes a detailed inventory to the log: the computer (make, model, serial number, BIOS, Windows version and build, uptime), hardware (processor, memory, graphics drivers, drives and volumes with BitLocker status, battery health), security (Secure Boot, TPM, antivirus, Microsoft Defender), network adapters and their addresses, the power plan, the most recent updates, every running process (memory, CPU time, user, publisher and the file it runs from), and every installed program.
    *   It also lists **everything that starts automatically**, with where each one is registered and where it runs from: the registry Run and RunOnce keys (for all users and for each signed-in user), the Startup folders of every profile, the sign-in programs (Winlogon), non-Microsoft scheduled tasks (with what triggers them and which account they run as) and non-Microsoft automatic services. For each item it shows whether it is enabled, the command, the file it runs (flagged if missing), its publisher, who signed it, and whether it is running right now.

5.   **Re-enable Core Windows Services**
    *   "Debloat" and "tweak" tools (and some malware) disable services that Windows needs. If any of these is **Disabled**, it is set back to its normal startup type: Windows Update, BITS, Update Orchestrator, Cryptographic Services, Windows Modules Installer, Windows Installer, Microsoft Store Install Service, AppX Deployment, Client License Service, Microsoft Account Sign-in Assistant, Windows Time, WMI, Event Log, DHCP, DNS Client, Workstation, Base Filtering Engine, Windows Defender Firewall, Windows Audio (and its endpoint builder) and Print Spooler. Services that are set to anything else are left alone.

6.   **Clock Sync**
    *   Starts the Windows Time service and syncs the clock (`w32tm /resync /force`). A wrong clock breaks Windows Update, the Microsoft Store and secure websites. The summary says how far off it was.

7.   **DNS Cache**
    *   Clears the DNS cache (`ipconfig /flushdns`), so websites whose address changed, or answers cached while the internet was down, work again.

8.   **Internet Check**
    *   Checks that Microsoft.com can be reached, since DISM, Windows Update and the Store download from it.

9.   **Drive Health Check**
    *   Reads each internal drive's health status, wear level and unrecoverable read errors, plus the drive's own SMART failure prediction. A failing drive is reported as a problem: back up first, because repairs won't hold on a failing drive.

10.  **Free Space Check**
    *   If less than 10 GB is free on the Windows drive, clears temp files older than a day straight away, so DISM and Windows Update have room to work, and warns if space is still low.

11.  **Windows Recovery Environment**
    *   Checks that the recovery environment is turned on (`reagentc /info`) and turns it on if it is not (`reagentc /enable`). "Reset this PC", startup repair and some updates need it.
    *   If the `-RebuildRecoveryPartition` parameter is used and the recovery environment is not on a recovery partition of its own, it puts it back on one. If the disk still has a recovery partition (the recovery environment was only turned off, or its files were lost), it reuses that one and changes no partitions. Otherwise it makes a new one:
        *   **Where:** always at the very end of the Windows disk, never between the Windows partition and a partition after it. It uses free space at the end of the disk if there is enough; otherwise it shrinks the last partition (C:, or a data drive such as D: after it) by about 1 GB, only if that is an NTFS partition with a drive letter, Windows can shrink it, and at least 5 GB stays free. If not, it says why and changes nothing. Dynamic disks, and MBR disks with four partitions already, are left alone.
        *   **Files:** it uses `Winre.wim` from `C:\Windows\System32\Recovery` (where `reagentc /disable` puts it), or a copy left on a recovery partition (`Recovery\WindowsRE`). If both are gone, it looks for Windows installation media of the same version: a USB drive or DVD, or a Windows ISO file in a Downloads or Desktop folder, opened read-only, and copies `Winre.wim` out of `install.wim` or `install.esd`. Media for a build that differs only by an enablement package counts as the same version (for example 26100 media for 25H2 and the 26220 and 26300 Insider builds).
        *   **Then:** it formats the partition (NTFS, "Windows RE tools"), marks it as a recovery partition that Windows protects and gives no drive letter, and runs `reagentc /enable`. If any part fails, the new partition is removed and the shrunk partition gets its space back. An older recovery partition left elsewhere on the disk is reported, not deleted: it may hold the computer maker's own recovery tools.

12.  **Antivirus Check and Definition Update**
    *   Lists the antivirus programs Windows knows about, warns when more than one is switched on, and when Microsoft Defender is the antivirus, turns its real-time protection back on if it was off and updates its definitions (`Update-MpSignature`). No antivirus at all is reported as a problem.

13.  **Page File Check**
    *   If the page file has been turned off (a common "speed-up" tip that makes programs crash when memory runs low), Windows is set to manage it again. A page file limited to less than 2 GB is pointed out.

14.  **Reset Local Group Policy (Optional)**
    *   If the `-ResetGroupPolicy` parameter is used, the local Group Policy folders (`System32\GroupPolicy` and `System32\GroupPolicyUsers`) and the policy history cache are renamed to `*.old_<timestamp>` (removing backups from earlier resets), and policy is refreshed with `gpupdate /force`. This removes settings left by "tweak" tools or a former employer or school that block updates, the Store or settings. On a domain-joined computer it only runs when the domain can be reached, so the organization's policies are downloaded again right away.

15.  **Leftover Windows Update Server Setting**
    *   A Windows Update server (WSUS) setting left behind by a former employer, school or tweak tool makes Windows ask a server it can no longer reach, so updates never arrive. If the computer is not domain-joined and the server does not answer, the setting is removed so Windows Update uses Microsoft again. Computers managed by an organization are never changed.

16.  **Network Stack Reset (Optional)**
    *   If the `-ResetNetwork` parameter is used, this step resets the network configuration to resolve common connectivity issues:
        *   Resets the Winsock Catalog (`netsh winsock reset`).
        *   Resets the TCP/IP stack (`netsh int ip reset`).
        *   Flushes the DNS resolver cache (`ipconfig /flushdns`).
        *   Releases and renews the IP address configuration (`ipconfig /release` & `ipconfig /renew`).

17.  **Proxy and Hosts File Reset (Optional)**
    *   If the `-RepairConfigMgrClient` parameter is used and the Configuration Manager client is installed, starts the services it needs, checks its WMI data, clears failed downloads and old cached content, restarts it and asks for policy, apps and updates; when its data is damaged or it won't start, starts its own repair (`ccmrepair.exe`).
    *   If the `-RepairIntuneCheckIn` parameter is used and the computer is enrolled in Intune, turns back on the services and check-in tasks Intune needs, sets the clock right, checks the Intune certificate, restarts the Intune Management Extension and starts a sync.
    *   If the `-RepairFileAssociations` parameter is used, compares how .exe, .com, .bat, .cmd and .lnk files open with Windows' own settings, in the system and in every signed-in account (the type name, the open and run-as-administrator commands, and any "always open with" choice). Only what differs is put back, after the current settings are saved to a .reg file in `%ProgramData%\Windows-Fix-Up\Backups`; nothing is changed if that backup can't be saved.
    *   If the `-ResetProxyAndHosts` parameter is used, resets the system (WinHTTP) proxy, turns off the signed-in user's proxy and setup script (the old values are written to the log), and resets the hosts file to the Windows default after saving a copy as `hosts.bak-<timestamp>`.

18.  **System File Checker (SFC) - First Pass**
    *   Runs `sfc /scannow` to scan for and repair corrupted or missing Windows system files.

19.  **DISM Component Store Cleanup & Repair**
    *   **Cleanup (`/StartComponentCleanup /ResetBase`):** Cleans up and compresses the component store (WinSxS folder) to save disk space.
    *   **Health Check (`/CheckHealth` & `/ScanHealth`):** Scans the Windows component store for corruption.
    *   **Restore Health (`/RestoreHealth`):** Performs repair operations automatically, using Windows Update if necessary, to fix any detected corruption.

20.  **System File Checker (SFC) - Second Pass**
    *   Runs `sfc /scannow` again to address any issues that may have been uncovered or made fixable by the DISM repairs.
    *   The result of both passes is read from the CBS log. If DISM fails, or SFC finds files it can't repair, the summary points to the [Windows In-Place Upgrade](Additional/Windows-InPlace-Upgrade/README.md) tool, which reinstalls Windows while keeping your files and apps.

21.  **Disk Cleanup (Optional)**
    *   If the `-RunDiskCleanup` parameter is used, this step automates the Windows Disk Cleanup utility (`cleanmgr.exe`) to remove temporary files, system logs, old update files, and other unnecessary data. **The Downloads folder is explicitly excluded.**
    *   The script includes a monitor to prevent the Disk Cleanup process from getting stuck, which can happen. If it detects no activity for 30 seconds, it will forcefully close the process.
    *   After `cleanmgr` finishes, the script performs additional manual cleanup that `cleanmgr` typically misses: system and per-user `Temp` folders, Windows Error Reporting archives (`WER\ReportArchive` / `ReportQueue`) for all user profiles, CBS/DISM log files (`C:\Windows\Logs\CBS`), Windows setup logs (`C:\Windows\Panther`), crash dump files (`Minidump` and `MEMORY.DMP`), and the Delivery Optimization peer cache.

22.  **Upgrade Folder Cleanup (Optional)**
    *   If the `-CleanupUpgradeFolders` parameter is used, the script removes folders left behind by Windows in-place upgrades: `Windows.old`, `$Windows.~BT`, `$Windows.~WS`, `$WinREAgent`, and `$GetCurrent`. Because these folders are often protected, the script first takes ownership (`takeown`) and grants Administrators full control (`icacls`) before deleting them. This step can recover 10–30 GB of disk space but should only be run once you are confident the upgrade was successful and you no longer need to roll back.

23.  **Print Spooler Reset**
    *   Stops the Print Spooler service, clears out any stuck print jobs from the `C:\Windows\System32\spool\PRINTERS` directory, and then restarts the service. This can resolve issues where printers are offline or jobs won't print.

24.  **Microsoft Store Reset & Update**
    *   Clears the Microsoft Store cache non-interactively (`wsreset.exe -i`) to resolve problems with apps not downloading or launching.
    *   Triggers a scan for pending Microsoft Store app updates.

25.  **Re-register Windows Apps**
    *   Attempts to re-register all built-in and installed Microsoft Store (AppX) packages for all users. This can fix issues with modern apps that fail to start or function correctly.

26.  **Install Windows Updates**
    *   **Windows Update Reset (Optional):** If the `-ResetWindowsUpdate` parameter is used, the script stops the Windows Update services, clears the BITS download queue, renames the `SoftwareDistribution` and `catroot2` folders (to `*.old_<timestamp>`, removing backups from earlier resets), re-enables any update service that was disabled, and starts the services again. This resolves many common update failures.
    *   **Update Installation (Optional):** If the `-InstallWindowsUpdates` parameter is used, the script talks to the Windows Update Agent built into Windows (no extra modules). It searches Microsoft Update, including updates for other Microsoft products, then downloads and installs the updates one at a time so a single failure doesn't stop the rest. It searches again (up to three passes) for updates that were waiting on others, and stops early if a restart is needed. Updates that need someone at the screen are skipped.

27.  **Upgrade Applications with Winget (Optional)**
    *   If the `-UpdateAllWinGet` parameter is used, the Windows Package Manager (`winget`) is available, and the script is not running as the SYSTEM account, it will attempt to upgrade all installed applications silently. It runs twice to handle dependencies or failed initial attempts.

28.  **Disable Manufacturer Bloatware (Optional)**
    *   If the `-DisableBrandBloat` parameter is used, the script finds the services of HP, Dell, ASUS, Lenovo and Acer, by their name or by the company that made their program file, and sorts each one by its name:
        *   **Left on:** anything that runs hardware (hotkeys and Fn keys, keyboard and mouse, sound, battery and charging, thermal and fans, touchpad and pen, displays and docks, Thunderbolt and USB, wireless and Bluetooth, camera and fingerprint, printing and scanning, firmware and drivers), and anything it does not recognize.
        *   **Disabled:** background extras only: telemetry and data collectors (such as HP Analytics and Dell Data Vault), support and diagnostic agents (such as SupportAssist, Dell TechHub, and the HP and ASUS diagnostics and system-info services), update checkers and app-delivery helpers.
        *   The log lists every manufacturer service and what was done with it, and the summary lists those it disabled with their earlier startup type, to set back in Services if needed.
    *   It runs after the app re-registration, Windows Updates and Winget, since those can reinstall such services or switch them back on.

29.  **.NET Framework Optimization**
    *   Runs `ngen executeQueuedItems` for each installed .NET Framework, compiling what .NET updates leave queued. Until then, .NET programs start slowly and the "Native Image Generator" keeps the processor busy in the background.

30.  **Disable Hibernation (Optional)**
    *   If the `-DisableHibernation` parameter is used, this step will turn off hibernation, delete the `hiberfil.sys` file, and disable Windows Fast Startup.

31.  **Restore Default Power Plans (Optional)**
    *   If the `-RestorePowerPlans` parameter is used, runs `powercfg -restoredefaultschemes` to bring back Windows' own power plans (custom and manufacturer plans are removed).

32.  **Disk Check (CHKDSK) (When Needed)**
    *   Looks for signs that the file system on the Windows drive is damaged: the drive's "dirty" flag (`fsutil dirty query`), problems found by NTFS self-healing (`fsutil repair state`), and, from the System event log of the last 30 days, NTFS corruption (event 55), NTFS asking for an offline check (event 98) and bad blocks on the Windows disk (disk event 7). Reading these changes nothing.
    *   If it finds any, or if the `-ScheduleDiskCheck` parameter is used, it schedules a disk check for the next restart: a file system check (`chkdsk /f /x`) on an SSD, or a full check including a bad-sector scan (`chkdsk /f /r /x`) on a hard drive or a disk that reported bad blocks. The summary says why it was scheduled. Otherwise nothing is scheduled.

33.  **Memory Test (Optional)**
    *   If the `-ScheduleMemoryTest` parameter is used, Windows Memory Diagnostic runs at the next restart (`bcdedit /bootsequence {memdiag}`, the same as choosing it in `mdsched`). When the crash check finds blue screens, its finding suggests this.

34.  **Disk Optimization (Optional)**
    *   This step only runs if the `-RunDiskOptimization` parameter is used.
    *   Checks the media type of the system drive.
    *   If it's an SSD, it performs a re-trim operation (`Optimize-Volume -ReTrim`).
    *   If it's an HDD, it performs a defragmentation (`Optimize-Volume -Defrag`).

35.  **Windows Search Index Reset**
    *   Stops the Windows Search service, sets `SetupCompletedSuccessfully` to 0 (the way Windows resets search) and starts it again, so it removes its old index and builds a new one in the background. If Windows Search was disabled, it is set back to Automatic (Delayed Start).

36.  **Recent Crashes and Device Problems**
    *   Asks Windows to rescan for devices (`pnputil /scan-devices`), then reports blue screens in the last 30 days (with their stop codes), repeated unexpected shutdowns, and devices with a driver problem. These are things SFC and DISM can't fix, but they tell you where to look next.

37.  **Malware Quick Scan (Optional)**
    *   If the `-RunDefenderScan` parameter is used and Microsoft Defender is the antivirus, runs a quick scan (5 to 15 minutes) and lists any threats it finds.

38.  **Browser Cache, History and Autofill (Optional)**
    *   If the `-ClearBrowserCache` or `-ClearBrowserHistory` parameter is used, browsers open on the desktop are closed the way Windows closes them before an update restart (with Restart Manager), so they save their windows and tabs and do not report a crash next time. Browsers that do not close by themselves, such as Edge's startup boost running in the background, are stopped. Browsers open in another account that is signed in are left alone, and that account's browser is skipped and listed.
    *   `-ClearBrowserCache` deletes the cache folders of every profile of Edge, Chrome, Brave, Vivaldi, Opera and Firefox in every user profile, and says how much space that freed.
    *   `-ClearBrowserHistory` deletes the history databases of Chromium-based browsers, and empties only the autofill and address tables in their "Web Data" database (which also holds payment cards and search engines), using Windows' own SQLite (`winsqlite3.dll`). In Firefox it deletes visits, and pages no bookmark refers to, from `places.sqlite` (which also holds the bookmarks), deletes the form history, and takes the saved addresses out of `autofill-profiles.json` (which also holds payment cards). Passwords, cookies, bookmarks, extensions and settings are not touched.

39.  **Icon and Thumbnail Cache Rebuild (Optional)**
    *   If the `-ResetIconCache` parameter is used, Explorer is closed, the icon and thumbnail cache files are deleted for every user profile, and Explorer is started again. This fixes blank, wrong or blurry icons and thumbnails.

40.  **Cleanup Networking Devices (Optional)**
    *   If the `-CleanupNetworking` parameter is used, this runs `netcfg -d` to perform a hard reset on all networking components. This removes all network adapters (virtual and physical) and their settings. Windows will attempt to reinstall them upon the next reboot. **This forces an automatic reboot.**

41.  **Summary and Final Restart**
    *   Lists what the script found. Then, if you agreed to the automatic restart at the beginning or used the `-AutoReboot` parameter, the script will initiate a 60-second countdown before rebooting. Otherwise, it will remind you to restart manually.

## Companion Scripts

> [!NOTE]
> The companion scripts are not fully fleshed out. They are not as polished or as well tested as Windows Fix-Up, and some still have rough edges, but each can be useful when you run into the one problem it is for. **Start with Windows Fix-Up**, and reach for one of these only when its situation matches yours. Read its README first, and expect to need some PowerShell know-how.

Each lives in its own folder under [`Additional/`](Additional/) with its own batch file and README:

| Script | Useful when... |
|---|---|
| [Windows Clean-Up](Additional/Windows-Clean-Up/README.md) | The system drive is nearly full and Windows Fix-Up's "Clean up junk files" did not free enough. It cleans in escalating levels, up to removing the hibernation file, restore points and event logs, and can pick the level from how little space is left. |
| [Windows Profile Cleanup](Additional/Windows-Profile-Cleanup/README.md) | A shared, lab or office PC has filled up with profiles of people who no longer use it. It shows when each profile was really last used (from Windows' sign-in and sign-out records, not the unreliable "last used" date) and its size, removes the ones you pick or every one older than a number of days, and finds orphaned folders in `C:\Users`. GUI and command line, also for other computers over PowerShell remoting. |
| [Windows Update Fix](Additional/Windows-Update-Fix/README.md) | Windows Update stays broken after Windows Fix-Up, and leftover Local Group Policy (from an old job, school or "tweak" tool) is the likely cause. A blunt tool: it resets policy to "Not Configured". |
| [Windows Update Error Analysis](Additional/Windows-Update-Error-Analysis/README.md) | An update keeps failing and you want to know why before changing anything. It reads the event and CBS logs, decodes the error codes offline, and writes a report plus a repair script you can review before running. |
| [Windows In-Place Upgrade](Additional/Windows-InPlace-Upgrade/README.md) | System file and image repairs fail, or updates refuse to install, and Windows 11's own **Reinstall now** (Settings > System > Recovery) is missing or fails. It downloads the official ISO and reinstalls Windows over itself, keeping apps and files. |
| [Windows ISO Updater](https://github.com/bryceforsm/Windows-ISO-Updater) | You need install media that already has the latest updates. **Now in its own repository.** It downloads the official Windows ISO, adds the latest cumulative update and builds a fresh bootable ISO. |
| [Windows Update Maintenance](Additional/Windows-Update-Maintenance/README.md) | Windows Update itself cannot install the latest cumulative update. It downloads that update straight from the Microsoft Update Catalog, installs it silently, explains failures and cleans up after itself. It bypasses Windows Update and WSUS approval, so test it with `-ReportOnly` first. |

## Versions

Each script carries a version number near its top (`$ScriptVersion`), shown in the window's header, the console header, the log file and the System details report, so it is easy to tell which copy someone ran. The version is the date of the change plus a revision number for that day: **year.month.day.revision**. For example, 2026.12.19.1 is the first version on 19 December 2026, and 2026.12.19.2 is a second one later that day. A newer date always means a newer version. What changed in each release is in [CHANGELOG.md](CHANGELOG.md). When the window opens it asks GitHub for the latest release, and if it is newer than your copy an **Update available** link appears next to the GitHub link in the header and opens the release page (nothing is downloaded or installed by itself; offline, nothing shows).

The download link above always gets the newest **release**. Each release is listed on the [Releases page](https://github.com/bryceforsm/Windows-Fix-Up/releases) with what changed since the one before and the SHA-256 checksum of each file (check a download with `Get-FileHash .\Windows-Fix-Up.bat`). The copy of `Windows-Fix-Up.bat` in the repository itself follows the latest changes, including ones not released yet. How a release is made is in [docs/RELEASING.md](docs/RELEASING.md).
## Additional Information
### Does This Script Work?

Yes...though this won't fix every possible error, it addresses the most common Windows issues to improve overall performance. You may need to run the script twice to ensure all fixes apply correctly. If issues persist, wait 24 hours before running it again. Windows requires time to complete specific background tasks and maintenance cycles before certain repairs take effect.

### Will This Script Break My Computer?

Unlikely. The script is designed to repair Windows components, which involves resetting services and purging cache files. However, the default execution path is safe. Any functions identified as potentially aggressive or risky are strictly opt-in and must be explicitly triggered via command-line arguments.

### This Didn't Fix My Issue

If the script didn't work, try these next steps:

* Read the summary at the end of the run (also in the log file): it points out failing drives, recent blue screens, devices with driver problems and system files that could not be repaired, and what to do about each.
* Research your specific symptoms online, as your issue may be unique to your environment.
* Some manufacturers require manual driver or firmware updates that scripts cannot handle.
* This script addresses software only. If the underlying hardware is failing, troubleshooting will require physical diagnostics.
* As a worst-case scenario, reinstall Windows to see if the issue is strictly software-related.

### Will This Remove Viruses?

This process may repair the built-in Windows Defender service. However, if you suspect an active malware infection, do not rely on this fix alone. Verify that Windows Defender is currently running, then scan your system with a reputable second-opinion scanner such as the [ESET Online Scanner](https://download.eset.com/com/eset/tools/online_scanner/latest/esetonlinescanner.exe) or [Malwarebytes Free Scanner](https://www.malwarebytes.com/solutions/virus-scanner) to ensure nothing was missed.

### Why Disable Hibernation and Fast Startup?

> [!NOTE]
> This action is only performed if you use the `-DisableHibernation` switch. It is not enabled by default because some users, particularly on laptops, rely on hibernation to save their session and conserve battery. Disabling it can also sometimes interfere with power management features on certain hardware.

Windows Fast Startup doesn't fully shut down the system. Instead, it hibernates the core operating system to speed up the next boot. While fast, this can cause issues with drivers, software updates, and dual-booting environments because the system never gets a completely fresh start. Disabling it provides several benefits:

*   **Ensures a True "Fresh Start":** Forces a full shutdown, which can resolve persistent driver and software glitches that survive a normal reboot.
*   **Improves Update Reliability:** A full shutdown allows system files to be properly replaced during updates, preventing common failures.
*   **Fixes Driver State Issues:** Because drivers are fully re-initialized on a cold boot, this can resolve odd hardware behavior. Note that on the first restart after disabling hibernation, display settings (like resolution or multi-monitor arrangement) may temporarily change before correcting themselves.
*   **Frees Up Disk Space:** Deletes the `hiberfil.sys` file, reclaiming several gigabytes of space on your system drive.
*   **Aids Dual-Booting:** Prevents file system corruption issues when accessing the Windows partition from another operating system (like Linux).

## Troubleshooting

### DISM /RestoreHealth Failed
If the standard restore fails due to connectivity or corruption issues with Windows Update, you will need to switch to a local source. By pointing DISM to a clean Windows ISO, you provide a verified set of files to repair the system image manually.

#### Phase 1: Preparation
Before running the command, you must have a valid source file (`install.wim` or `install.esd`) that matches your installed Windows version exactly.

1. Check your Windows Version:
    * Open Command Prompt or PowerShell.
    * Type `winver` and press Enter.
    * Note your Version (e.g., 23H2) and OS Build (e.g., 22631.xxxx). Your local source must be the same version or newer.

2. Get the Source (ISO):
    * If you don't have a Windows ISO, download one using the [Microsoft Media Creation Tool](https://www.microsoft.com/software-download/).
    * Mount the ISO: Right-click the ISO file and select Mount. This will create a virtual DVD drive (e.g., Drive `E:`).
3. Locate the Install File:
    * Open the mounted drive in File Explorer.
    * Go to the `sources` folder.
    * Look for a large file named `install.wim` OR `install.esd`.
    * *Note: `install.esd` is more common in consumer downloads; `install.wim` is common in enterprise/business media.*

4. Find the Correct Index Number:
    * A single ISO often contains multiple editions (Home, Pro, Education). You must tell DISM which one to use.
    * Open Command Prompt as Administrator.
    * Run the following command (replace `E:` with your mounted ISO drive letter):
        ```cmd
        dism /Get-WimInfo /WimFile:E:\sources\install.wim
        ```
        *(If you have an `.esd` file, change `install.wim` to `install.esd` in the command above.)*
    * Look at the output. Find the Index number for the Edition you are running (e.g., if you are running Windows 11 Pro, and "Windows 11 Pro" is Index 6, remember Index 6).

#### Phase 2: The Repair Command
Choose the syntax below that matches the file type you found (`.wim` or `.esd`).

##### Option A: If using `install.wim`

- Run this command in an Admin Command Prompt. Replace `E:` with your ISO drive letter and `1` with the Index number you found in Phase 1.
    ```cmd
    DISM /Online /Cleanup-Image /RestoreHealth /Source:WIM:E:\sources\install.wim:1 /LimitAccess
    ```
##### Option B: If using `install.esd`

- Run this command in an Admin Command Prompt. Replace `E:` with your ISO drive letter and `1` with the Index number you found in Phase 1.
    ```cmd
    DISM /Online /Cleanup-Image /RestoreHealth /Source:ESD:E:\sources\install.esd:1 /LimitAccess
    ```

**Key Parameters Explained:**
* `/Source`: Specifies the location of the known good files.
* `WIM:` / `ESD:`: Tells DISM exactly what file format to read.
* `:1` (The number at the end): The Index number of your Windows Edition.
* `/LimitAccess`: Crucial. It prevents DISM from trying to contact Windows Update, ensuring it only uses the local file you provided.

#### Phase 3: Verification
1. Wait for completion: The process usually pauses at 62.3% or 84.9%. This is normal. Let it finish.
2. Run SFC: Once DISM finishes successfully, run the System File Checker to apply the final repairs:
    ```cmd
    sfc /scannow
    ```
#### Troubleshooting DISM Errors
Error 0x800f081f: "The source files could not be found."
* Cause 1: You pointed to the wrong Index. (e.g., You have Windows Pro installed, but you pointed DISM to the Index for Windows Home).
* Cause 2: The ISO version is too old. If your installed Windows has recent updates (e.g., Build 19045) but your ISO is old (e.g., Build 19041), the repair will fail because the ISO doesn't have the newer files your system expects.
* Fix: Ensure you download the absolute latest ISO using the Media Creation Tool, which will include the latest major updates.

## License

This project is licensed under the [MIT License](LICENSE).
