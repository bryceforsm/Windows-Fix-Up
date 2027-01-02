# Windows Fix-Up

[![Latest release](https://img.shields.io/github/v/release/bryceforsm/Windows-Fix-Up?label=latest%20release)](https://github.com/bryceforsm/Windows-Fix-Up/releases/latest)

Windows Fix-Up repairs the problems that make Windows slow, unstable or stuck: updates that won't install, damaged system files, apps that won't open, a Store that won't download, printers that won't print, a network that won't connect. Download one file, double-click it, and click **Start Fix-Up**. It also has **System details**, a read-only look at everything that could be wrong with the computer, explained in plain words.

<p align="center">
  <img src="docs/screenshots/setup.png" alt="The Windows Fix-Up window: computer details with the Choose steps, System details and Check a connection buttons, a list of optional fixes with a search box and on/off switches, the restore point and automatic restart settings, and the Start Fix-Up button" width="760">
</p>

## How it started

Windows Fix-Up started as a script of about ten lines, written to fix the computers of friends and family without hours on the phone: run SFC, run DISM, clear a few caches, restart. Every time someone called with a new problem, the fix became another step. Those ten lines grew into what is here now: about forty repair steps, a window anyone can use, a System details view that finds what is wrong, and a way to repair other computers on the network.

It is still a "shotgun" approach to Windows repair. It does not hunt for the one root cause; it runs the repairs that fix the most common problems and forces Windows back into a working state. The standard repairs are safe for any computer, and anything that could surprise you is an optional fix you have to switch on. Still, take care on computers that belong to a business or school, where an IT department may manage some of these settings.

## Get started

No PowerShell knowledge needed, and nothing to install first.

1. **Download** [**Windows-Fix-Up.bat**](https://github.com/bryceforsm/Windows-Fix-Up/releases/latest/download/Windows-Fix-Up.bat). It is one file with everything inside. If your browser blocks it, download [**Windows-Fix-Up.zip**](https://github.com/bryceforsm/Windows-Fix-Up/releases/latest/download/Windows-Fix-Up.zip) and extract it.
2. **Double-click** `Windows-Fix-Up.bat` in your Downloads folder. A small window explains why it needs administrator rights: click **Continue**, then **Yes** on the Windows prompt (it names *PowerShell*, the program Windows Fix-Up runs in).
3. **Click Start Fix-Up.** Switch on any optional fixes you want first, or click **Recommended**. **See everything it does by default, and why** lists every standard repair.

> [!TIP]
> Because the file came from the internet, your browser or Windows may warn you about it. In the browser, choose **Keep**. If a blue "Windows protected your PC" box appears, click **More info**, then **Run anyway**.

While it runs, the window shows the current step, a checklist of the steps done and still to come, the overall progress and the full log. It keeps the computer awake, and you can stop at any time. When it is done it lists what it found, most important first, and offers to restart.

<p align="center">
  <img src="docs/screenshots/running.png" alt="Windows Fix-Up during a run: the current step and its progress at the top, a checklist of finished and remaining steps on the left, and the live log on the right" width="760">
</p>

### What it needs

Nothing to install: everything it uses comes with Windows.

- **Windows 10 or Windows 11.**
- **Windows PowerShell 5.1**, which is part of Windows. If **PowerShell 7** is installed, Windows Fix-Up runs in it instead (`-UseWindowsPowerShell` keeps it in 5.1).
- **.NET Framework 4**, also part of Windows: the window is drawn with its WPF.
- **Administrator rights.** It asks for them when it starts.

Only for some parts:

- **An internet connection** for Windows updates, for repairing the system image from Windows Update, for the internet tests in System details, and for the update notice, which asks GitHub for the latest release (nothing is downloaded).
- **winget** (App Installer, from the Microsoft Store) for **App updates with winget** and **Check for program updates**. Without it, both say so and the rest works.
- **PowerShell remoting** on the other computer, to repair or look over another computer (see [Another computer on the network](#another-computer-on-the-network)).

Windows Fix-Up runs in **PowerShell 7** if it is installed and otherwise in **Windows PowerShell 5.1**, which comes with Windows. The window follows Windows' light or dark mode (the round button at the top right changes it), can be resized, and fits small laptop screens.

## What it fixes

**Every run** makes a restore point first, then:

- repairs Windows' own files and its store of system files (SFC, then DISM, then SFC again), and the WMI repository that many tools rely on;
- turns back on Windows services that "debloat" tools or malware switched off, and sets the page file back to automatic if it was turned off;
- syncs the clock, clears the DNS cache, clears stuck print jobs, resets the Microsoft Store cache and re-registers the built-in apps;
- turns Microsoft Defender's real-time protection back on and updates it, and turns the recovery environment ("Reset this PC") back on;
- removes a leftover Windows Update server setting from a former employer or school, when that server no longer answers;
- checks drive health, free space, recent blue screens and devices with driver problems, and schedules a disk check only when the drive shows signs of damage;
- rebuilds the Windows Search index and finishes .NET's queued work.

**Optional fixes** that you switch on yourself include: install Windows updates, update apps with winget, clean up junk files and old Windows upgrade folders, reset Windows Update, reset the network, clear browser caches, rebuild the icon cache, reset local Group Policy, reset the proxy and hosts file, repair file associations, run a Defender scan, test the memory, turn off manufacturer bloat services, and repair Software Center or Intune check-in on computers an organization manages. The full list is under [Command line](#command-line), and every step is described under [Every step, in order](#every-step-in-order).

### Running single steps

To run one step, or a few, click **Choose steps**. It lists every step in the order it runs, each with what it does and why. Click a step's **Run** button, or switch on several and click **Run selected**. A step that needs another one brings it along (clearing a browser's files closes the browsers first). **Suggest steps** checks the computer for a few seconds and switches on the steps it seems to need, each with what it found; fixes with a caution are named but left off. It can miss problems that Windows' own checks miss, so use **Start Fix-Up** to repair everything.

<p align="center">
  <img src="docs/screenshots/choose-steps.png" alt="The Choose steps window: every step with what it does and why, an on/off switch and a Run button on each, and Run selected at the bottom" width="640">
</p>

## System details: finding what's wrong

Click **System details** for a read-only look at anything that could be breaking Windows. Nothing is changed. To open only System details, click **System details** under "Only want to look?" on the first window, or run `Windows-Fix-Up.bat -Details`. **Check a connection** beside it (or `-Connection`) opens only its Check a connection tab.

Nine tiles at the top sum the computer up: processor, graphics card (how busy it is, its video memory in use and its temperature), memory, the Windows drive's activity (reads and writes a second, or IOPS), network traffic in and out, free space, time since the last restart, protection and the last update. Processor, graphics card, memory, drive activity and network update live, each with a graph of the last two minutes. Click a tile to see what explains it: the processor, graphics card, memory, drive activity and network tiles open their section, with what is using it right now, and the others open the row behind them. Below them, **Worth a look** lists every warning and problem, and the sections on the left show how many each has. Every item is marked OK, a note, a **warning** or a **problem**, with a plain explanation of what it means and what to do.

<p align="center">
  <img src="docs/screenshots/system-details.png" alt="The System details window: nine tiles in two rows at the top (processor, graphics card, memory, drive C: activity in IOPS and network traffic in and out, the live ones with small graphs; then free space on drive C:, time since restart, security and updates), a Worth a look list of warnings, the list of sections on the left with icons and warning counts, the Computer and Windows section with its count of warnings beside its name and copyable details such as the computer name, serial number and Windows version, and the buttons at the bottom, starting with Windows Fix-Up" width="760">
</p>

Long lists are tables: installed programs, startup programs, browser extensions, scheduled tasks, services, failed sign-ins, user profiles, local groups, the devices, the drivers, the printers, the sound devices, the cameras, the network adapters, the programs running now with what each uses, and the connections open now (these two update live and keep their sort and filter). Click a column's heading to sort by it (again for the other way), type in the box above a longer one to filter it, and click a count in its summary, such as **3 new in the last 30 days** or **1 not from the store**, to show only those. Click a row to select it, Ctrl+click to add another and Shift+click to select a range; right-click to copy the value under the pointer, the row, the selected rows or one column (of the selected rows, or of the rows shown), a scheduled task's or startup program's whole command, or the whole table. Click the middle mouse button and move the mouse to scroll quickly, as in a browser. Double-click an installed program or a profile to open its folder.

What it looks at:

- **Computer and Windows:** model and serial number, BIOS age, Windows version, activation and the firmware product key, how long Windows keeps getting security updates, whether a work or school organization manages it, the clock, the recovery environment, and which Windows 11 requirements the computer misses (processor, TPM, Secure Boot and the rest), and whether it was upgraded on unsupported hardware.
- **Processor:** cores, speed and virtualization, what is using it right now, slowdowns from heat, and a power plan that holds it back.
- **Memory:** each memory module, what is using the most memory right now, the page file, and the last memory test.
- **Graphics and displays:** each graphics card (built in or a card of its own, its real video memory, its driver and when it was installed, its DirectX level, its temperature and fans, and the monitors plugged into it), what is using it right now, a monitor plugged into the motherboard instead of the graphics card, graphics driver resets with the programs that crashed at the same time, and each screen (resolution, refresh rate against the highest it can do, HDR).
- **Power and sleep:** battery wear, the power plan, sleep and lid settings, Fast Startup, and what wakes the computer.
- **Drives:** free space on every drive, what is reading and writing the most right now, disk health, wear and temperature, partitions drawn to scale, disk errors, OneDrive, **what fills the Windows drive**, biggest first, with what to do about each, temporary files, and BitLocker: which drives are encrypted, and **Show key** and **Copy key** to save a recovery key before Windows asks for it.
- **Crashes and stability:** the reliability score, blue screens (each one's stop code and what it means, and the driver that most likely caused it, read from the crash dump Windows saved), unexpected shutdowns, hardware errors, programs that keep crashing or freezing, and the last system file check.
- **Updates and recent changes:** failed updates with their error codes, and policies that block updates.
- **Devices and drivers:** printers as a table (status, documents waiting, connection, driver and who each is for), a table of the devices connected now (kind, maker, connection and whether each works; Windows' internal parts on request), a table of the drivers from other makers (kind, maker, version, driver date, when it was installed, and marks for drivers that don't work, aren't signed or are more than 5 years old; Windows' own drivers on request), USB and Bluetooth devices that keep dropping, sound (the default speaker and microphone, with every sound device as a table) and camera.
- **Security:** antivirus and Defender scans, firewall, Secure Boot and TPM, Windows Hello, SmartScreen, Remote Desktop, failed sign-ins (marking accounts locked out, names that do not exist and tries from other computers), and remote access programs that scammers leave behind.
- **Browsers:** every browser extension (of every signed-in account) with marks for ones that did not come from the browser's store, were forced by a policy or can read every site, and browser policies.
- **Accounts and groups:** local accounts and who is an administrator, every user profile stored on the computer with when it was really last used, a temporary profile (files seem gone), and old administrator passwords.
- **Network:** adapters and addresses (virtual ones, such as Hyper-V's, only in the table of every adapter), Wi-Fi signal and drops, an internet test that says where the connection stops, **Test the connection** to tell slow Wi-Fi from a slow internet connection (also on work networks that block outside DNS servers and pings), **Find switch port and VLAN** on office networks, proxies and who set them (a policy, a program on the computer, or a web security service such as Zscaler, Netskope or Cisco Umbrella, even when it carries the traffic without a proxy setting), the hosts file, and shared folders.
- **Network connections, startup and running programs:** what is connected where and which programs use the network most right now, the network ports in use and the ones open to other computers, how long Windows takes to start (the firmware, loading Windows, Fast Startup or a full start) and to be ready after signing in (the desktop, then the startup programs, with the slowest ones and those that are slow again and again), startup programs (with their publisher, who each starts for, and marks for ones that are off, slow at sign-in or missing), every service a program added (with marks for ones not running, that crashed or could not start, or whose program is gone or in an odd place), and every scheduled task a program added, with marks for ones that look like adware coming back or whose program is gone.
- **Apps, Office and Search:** file associations, the Start menu and Store apps, Windows Search, Microsoft Office, every installed program and Store app (marked **Store**, with a count that shows only them, and **For**: everyone, or the accounts that have it), and **Check for program updates**, with the winget command to update each one.

**Timeline** (the tab next to **Details**) shows everything that happened in the last 14 days, day by day, newest first: updates, programs and drivers installed or removed, blue screens, crashes and other problems, unexpected shutdowns, starts, restarts and sleep, when someone signed in or out and when the computer was locked and unlocked, by which account and for how long, failed sign-ins, memory test and disk check results, overheating, Defender or the firewall turned off, Windows upgrades, new services, USB drives, network drops (which network and adapter, why, and how long until it came back), running out of network ports, accounts created or made administrators, event logs cleared, clock changes, BitLocker changes, Defender exclusions and scans, Store apps, new devices, drivers and devices removed, services disabled, slow starts and shutdowns, low memory, Secure Boot certificate updates, antivirus turned off or expired, firewall rules added by programs, services that could not start, the camera failing, by name (or not ready for Windows Hello after waking), drive resets, address conflicts, Defender blocks, hosts file changes, new scheduled tasks and startup items, power plan changes, browser extensions added, updates paused, password and account changes, failed installs, open Wi-Fi, blocked drivers, devices that disconnected, drivers that failed to install, name lookups timing out, backups failing, a temporary profile, printer problems, the battery, restore points and each Windows Fix-Up run. Each shutdown and restart says how long Windows had been running, and a failed update says what its error usually means. With the watch on (**Watch for this** under **Network ports in use**), it also names the programs that held the most ports when they ran out, and the address the computer got each time it connected to a network. A remote access program being installed is flagged, since scammers who call pretending to be support install one. A bar for each day shows how much happened and where the problems were, so you can see what came just before a problem. Each event also says who was using the computer at the time (who was signed in and not locked), and **Who was using it** shows only what happened while one account was using it, or while nobody was. Click a day or a kind of event to show only those, and click an event to see its row in Details. It is also in the saved report.

<p align="center">
  <img src="docs/screenshots/timeline.png" alt="The Timeline tab in System details: a summary of the last 14 days, a bar for each day with problems in red and warnings in amber, buttons to show only problems, updates, programs, devices and drivers, the network, starts and sleep, sign-ins and locks, security, settings, or checks and repairs, a row to show only what happened while one account, or nobody, was using the computer, and the events by day on a line, each with its time, an icon and what happened" width="760">
</p>

**Check a connection** (the third tab, next to **Timeline**) is ready as soon as System details opens, while the details are still being read. To go straight to it, click **Check a connection** on the main window or on the first window (the one that asks for permission), or run `Windows-Fix-Up.bat -Connection`: System details opens on that tab and reads nothing until you pick **Details** or **Timeline**. From the first window and with `-Connection` it needs no administrator rights, so Windows doesn't ask for permission; picking **Details** or **Timeline** there asks for them, and opens System details with them. Type a server, an address or a web address and pick a port (443 unless you choose another, from a list of common ones such as Remote Desktop, file sharing, SQL Server or LDAP, or any port you type). It checks it step by step and shows each step as it finishes: the name (DNS): its IPv4 and IPv6 addresses, other names on the way, where the answer came from (the hosts file, this computer's cache or a DNS server), how long it is kept (TTL), the server's own name, what each DNS server (and its adapter) answers, and any rule from a VPN or a policy that sends the name to particular DNS servers; which adapter, router or VPN the traffic leaves by; ping; whether the port takes connections, on every address; the secure connection (TLS) with its protocol, its key exchange (such as X25519, P-256 or a post-quantum hybrid), its certificate and that certificate's key, who issued it and when it runs out, and whether a security service inspects it; and a web request with curl, with the HTTP status code and version, redirects and where the time goes. When the port is blocked, it says whether the Windows Firewall is what blocks it: a block on this computer fails at once, so it reads the firewall's rules (this computer's, a policy's and Intune's), the network's profile and its records of blocked connections, and otherwise says the block is on the network or at the server. It also checks through the proxy when web pages go through one. When System details reads another computer, the check runs there, over the same PowerShell remoting connection: a **From** badge beside its heading names that computer, and the name lookup, network, Windows Firewall, proxy and curl are its own.

<p align="center">
  <img src="docs/screenshots/connection-check.png" alt="The Check a connection tab in System details, next to Details and Timeline, with only the heading above it: a box for the server or web address, a port box showing 443 HTTPS with a list of ports behind an arrow, a Check button and a few to try such as Microsoft 365 sign-in, Outlook and Windows Update; then a green Reachable banner with HTTP 200 and the time, and the steps on a line, each with a round mark and its time: the name (DNS) with its addresses, another name, where the answer came from and how long it is kept, the way out, ping, the port, the Windows Firewall, the secure connection with its certificate, protocol and post-quantum key exchange, and the web request with curl" width="760">
</p>

**Windows Fix-Up** at the bottom goes back to the main window, to repair; System details keeps what it read, and **System details** there brings it back. Each section's name is followed by how many problems, warnings and notes it has, and **F8** goes to the next problem or warning (**Shift+F8** to the one before).

Anything can be copied: point at a value and click the copy icon, or right-click a line. To look closer, point at a line and click the open icon beside its name: it opens the Windows tool or settings page for it, such as Task Scheduler for scheduled tasks or Resource Monitor for network connections. **Copy report** and **Save report** make a text or web-page version to send to whoever is helping. Reports include the computer's name, serial number, accounts and network addresses, but never a BitLocker or product key.

**Copy** copies the report, to paste into an email or a message, or for an AI chat. **Ask an AI what's wrong:** **Copy > Copy for AI...** copies the details with a request to find what is wrong, to paste into Claude, Copilot, ChatGPT or another AI chat. Type what is going wrong first ("the Wi-Fi drops after sleep", "slow since last week"): it helps the most. The request asks for the likely causes with the lines that point to them, steps in a safe order, and no checks the details already show as fine. Personal details are hidden by default: the computer's name, accounts, email and public IP addresses, Wi-Fi names and serial numbers become placeholders such as PC-1 and User-1. Long tables go in short: a line a row, only the rows with a mark or new in the last 30 days, and how many more there are. **Shorter** fits chats that take less at once, such as Copilot. You see exactly what will be copied before you copy it. Treat the answer as a good place to start, not a sure diagnosis.

## Another computer on the network

Windows Fix-Up can repair, or look over, another computer on your network over PowerShell remoting. Let whoever uses that computer know first: some fixes close browsers or restart Explorer.

- **Repairs:** click **Other computer...** at the top and type its name or IP address, or run `Windows-Fix-Up.bat -ComputerName PC-0142`. The window then shows that computer, and offers the fixes that fit it. **Reset network settings** and **Remove and reinstall all network adapters** are left out, because they would cut the connection. **Start Fix-Up on PC-0142** runs the repairs there with full rights, as a scheduled task, and shows the progress here. They keep going if the connection drops or this window closes, and the log is copied back to `%LOCALAPPDATA%\Windows-Fix-Up\Remote-logs` when they end.
- **System details:** click **Other computer...** at the bottom of System details, or run `Windows-Fix-Up.bat -ComputerName PC-0142 -Details`. Nothing is copied to or changed on that computer. Live updates, **Test the connection**, **Check for program updates** and **Find switch port and VLAN** work on this computer only. **Check a connection** runs on that computer (the **Check a connection** button on the main window and `-Connection` with `-ComputerName` open it there too).
- **From the command line:** add repair switches, for example `Windows-Fix-Up.bat -ComputerName PC-0142 -RunDiskCleanup -InstallWindowsUpdates`. It asks you to confirm first (`-Unattended` skips that), and **Ctrl+C** stops the repairs there.

What it needs:

- **An administrator account of that computer.** On a domain, your own sign-in is used. Otherwise tick **Sign in with another account** and type an account of that computer and its password; the password is kept only while the window is open.
- **PowerShell remoting turned on there.** It is off on Windows 10 and 11 unless an organization turned it on. On that computer, in PowerShell as administrator: `Enable-PSRemoting -Force` (add `-SkipNetworkProfileCheck` if its network is set to Public).
- **Outside a domain, the computer on this one's trusted list.** In PowerShell as administrator on this computer: `Start-Service WinRM`, then `Set-Item WSMan:\localhost\Client\TrustedHosts -Value 'PC-0142' -Concatenate -Force`.

When it can't connect, it says why and what to do, with these commands ready to copy.

## Command line

The same file runs in the console when you give it any switch. Open Command Prompt or PowerShell in the folder where you saved it and run, for example:

```shell
.\Windows-Fix-Up.bat -Cli                                         # text menu for choosing options
.\Windows-Fix-Up.bat -Unattended -AutoReboot -DisableBrandBloat   # no questions asked
```

It asks for administrator rights and runs in a new window, with one line per step, progress bars for the long steps, the findings under each step and a summary at the end. When the output is redirected (for example to a file or a remote management tool), it prints plain lines instead.

**How it runs**

| Switch | What it does |
|---|---|
| `-Cli` | Opens the text menu in the console instead of the window. When a run is done, **M** goes back to the menu, **L** opens the log and **Enter** closes. |
| `-Details` | Opens only System details. Nothing is changed. |
| `-Unattended` | Asks no questions: no confirmation to start, and no restart question at the end. |
| `-AutoReboot` | Restarts the computer when the repairs are done (after a 60-second countdown). |
| `-SkipInteractive` | Skips the menu but still shows the output. |
| `-SkipRestorePoint` | Makes no restore point first (and doesn't turn System Protection on). In the window it is the **Create a restore point first** switch; in the text menu, **R**. |
| `-All` | **Caution:** switches on every optional fix below, including `-AutoReboot` and `-CleanupNetworking`, but not `-ClearBrowserHistory`, `-RebuildRecoveryPartition` or `-SkipRestorePoint`. |
| `-ComputerName` | Another computer on the network (see [above](#another-computer-on-the-network)). Not with `-Cli`. |
| `-Credential` | With `-ComputerName`, the administrator account of that computer, from PowerShell: `-Credential (Get-Credential)`. |
| `-UseWindowsPowerShell` | Runs everything in Windows PowerShell 5.1 even when PowerShell 7 is installed. |
| `-OnlySteps` | Runs only the steps at the given line numbers of the script. **Choose steps** uses it; the numbers change with every version, so it isn't meant for typing by hand. |

**Optional fixes**

| Switch | What it does |
|---|---|
| `-InstallWindowsUpdates` | Installs all available updates from Microsoft Update, including Office, one at a time so one failure doesn't stop the rest. Up to three passes for updates that wait on others. |
| `-ResetWindowsUpdate` | Stops the update services, clears the download queue and renames the `SoftwareDistribution` and `catroot2` folders, so Windows Update starts fresh. |
| `-UpdateAllWinGet` | Updates every installed app that winget can update. |
| `-RepairUpdateRestarts` | For Windows saying it will restart at a set time (often 3 AM) to finish updates and never doing it. Lets a plugged-in computer wake for that restart ("Important wake timers only"), says when Windows plans it, and reports nights it woke and did not restart and Windows Update policies that hold it back. Windows' own update tasks are left alone. |
| `-RunDiskCleanup` | Runs Disk Cleanup (everything except Downloads), then clears temp folders, error reports, update and setup logs, crash dumps older than 30 days and the Delivery Optimization cache. Newer crash dumps are kept: they show which driver caused a blue screen. |
| `-CleanupUpgradeFolders` | Removes `Windows.old` and the other leftovers of a Windows upgrade (often 10 to 30 GB). You can't go back to the earlier version afterwards. |
| `-ResetNetwork` | Resets Winsock and TCP/IP, clears the DNS cache and renews the IP address. |
| `-CleanupNetworking` | Removes every network adapter (`netcfg -d`) so Windows reinstalls them. **Forces a restart.** |
| `-ResetProxyAndHosts` | Resets the system and the signed-in user's proxy settings and the hosts file (a copy is kept). A proxy that an organization's policy or web security service (such as Zscaler) set is left alone; any other proxy a work or school network needs must be set again. |
| `-ResetGroupPolicy` | Resets local Group Policy (backups are kept) and refreshes policy. Removes settings left by tweak tools or a former employer. On a domain, it runs only when the domain can be reached. |
| `-RepairFileAssociations` | Puts back how programs, scripts and shortcuts (.exe, .com, .bat, .cmd, .lnk) open, when malware or a wrong "Open with" choice changed it. The old settings are saved to a .reg file first. |
| `-ClearBrowserCache` | Clears the cache of Edge, Chrome, Firefox, Brave, Opera and Vivaldi for every account. Sign-ins, history, bookmarks, passwords and extensions stay. **Open browsers are closed first**, the way Windows closes them for a restart, so they keep their tabs (if they don't come back, press Ctrl+Shift+T or look in History). |
| `-ClearBrowserHistory` | Clears history, form entries and saved addresses in the same browsers. Bookmarks, passwords, cards and sign-ins stay. **This can't be undone.** Not part of `-All`. |
| `-ResetIconCache` | Rebuilds the icon and thumbnail cache, for blank, wrong or blurry icons. **Explorer restarts.** |
| `-RunDefenderScan` | Runs a Microsoft Defender quick scan (5 to 15 minutes). |
| `-ScheduleMemoryTest` | Tests the memory at the next restart. The restart takes longer the more memory there is (about 10 to 30 minutes with 8 GB, 1.5 to 3.5 hours with 64 GB), and nobody needs to be there. For blue screens and random crashes. |
| `-ScheduleDiskCheck` | Always schedules a disk check for the next restart, not only when the drive shows damage. **The restart takes longer.** |
| `-RunDiskOptimization` | Re-trims an SSD or defragments a hard drive. |
| `-ResetWMI` | Rebuilds the WMI repository without trying to salvage it first. |
| `-DisableBrandBloat` | Turns off the background extras of HP, Dell, ASUS, Lenovo and Acer (telemetry, support agents, app delivery). Services that run the hardware stay on. |
| `-DisableHibernation` | Turns off hibernation and Fast Startup (see [why](#why-turn-off-hibernation-and-fast-startup)). |
| `-RestorePowerPlans` | Puts back Windows' own power plans. Custom and manufacturer plans are removed. |
| `-RebuildRecoveryPartition` | If the recovery partition was deleted, makes a new one at the end of the disk. **It changes the disk's partitions, which a restore point can't undo: back up first.** Not part of `-All`. |
| `-RepairConfigMgrClient` | Only on computers with the Configuration Manager client (Software Center): starts what it needs, clears failed downloads, and starts its own repair if it is damaged. |
| `-RepairIntuneCheckIn` | Only on computers enrolled in Intune: turns back on the services and tasks Intune needs to check in, and starts a sync. |

## Every step, in order

What a full run does, in order. Steps marked *optional* run only when their fix is switched on.

1. **Pending restart.** Checks whether Windows is already waiting to restart, which makes SFC, DISM and updates fail.
2. **Restore point.** Makes one ("Before Windows Fix-Up"), or uses one from the last 24 hours. Turns System Protection on if it is off and at least 20 GB is free, unless a policy turns it off.
3. **WMI repository.** Checks it, salvages it if it is inconsistent, and rebuilds it if that fails (or with `-ResetWMI`).
4. **Inventory for the log.** The computer, hardware, security, network, running processes, installed programs, and everything that starts automatically with where it runs from and who signed it.
5. **Core services.** Sets disabled services back to normal: Windows Update, BITS, Cryptographic Services, Windows Installer, the Store services, Windows Time, WMI, Event Log, DHCP, DNS Client, the firewall, Windows Audio, Print Spooler and others. Services set to anything but Disabled are left alone.
6. **Clock.** Syncs it. A wrong clock breaks Windows Update, the Store and secure websites.
7. **DNS cache.** Clears it.
8. **Internet.** Checks that Microsoft can be reached, since the repairs download from it.
9. **Drive health and free space.** Reads each drive's health, wear and errors; a failing drive is reported as a problem. Under 10 GB free, it clears old temp files so the repairs have room.
10. **Recovery environment.** Turns it back on if it is off. With `-RebuildRecoveryPartition` (*optional*), puts it back on a partition of its own: reusing an existing recovery partition if there is one, otherwise taking about 1 GB from the end of the disk, and finding `Winre.wim` on Windows installation media if needed. Any failure is rolled back.
11. **Microsoft Defender.** Warns about more than one antivirus, turns real-time protection back on and updates definitions.
12. **Page file.** Sets it back to automatic if it was turned off.
13. **Local Group Policy** (*optional*, `-ResetGroupPolicy`).
14. **Leftover update server.** Removes a WSUS setting whose server no longer answers, on computers no organization manages.
15. **Network reset** (*optional*, `-ResetNetwork`).
16. **Organization clients, file associations, proxy and hosts** (*optional*: `-RepairConfigMgrClient`, `-RepairIntuneCheckIn`, `-RepairFileAssociations`, `-ResetProxyAndHosts`).
17. **System files, first pass.** `sfc /scannow`.
18. **System image.** DISM cleans up the component store, checks it, and repairs it with `/RestoreHealth`.
19. **System files, second pass.** SFC again, for what the DISM repair made fixable. If files still can't be repaired, the summary points to [Windows In-Place Upgrade](Additional/Windows-InPlace-Upgrade/README.md).
20. **Junk files and upgrade folders** (*optional*, `-RunDiskCleanup`, `-CleanupUpgradeFolders`). Disk Cleanup is stopped if it hangs.
21. **Print Spooler.** Clears stuck print jobs and restarts it.
22. **Windows Update reset** (*optional*, `-ResetWindowsUpdate`).
23. **Microsoft Store.** Clears its cache and asks for app updates.
24. **Built-in apps.** Re-registers them for every account.
25. **Windows updates, and their restart** (*optional*, `-InstallWindowsUpdates`, `-RepairUpdateRestarts`).
26. **App updates with winget** (*optional*, `-UpdateAllWinGet`).
27. **Manufacturer services** (*optional*, `-DisableBrandBloat`). After the updates, which could turn them back on. The summary lists what was turned off and how it was set before.
28. **.NET.** Finishes the work .NET updates leave queued, which otherwise keeps the processor busy.
29. **Hibernation and power plans** (*optional*, `-DisableHibernation`, `-RestorePowerPlans`).
30. **Disk check.** Schedules one for the next restart only when the Windows drive shows signs of damage (or with `-ScheduleDiskCheck`): a file system check on an SSD, plus a bad-sector scan on a hard drive.
31. **Memory test and disk optimization** (*optional*, `-ScheduleMemoryTest`, `-RunDiskOptimization`).
32. **Windows Search.** Rebuilds the index in the background.
33. **Crashes and devices.** Rescans for devices and reports blue screens (with the driver that most likely caused them), unexpected shutdowns and driver problems from the last 30 days.
34. **Defender scan** (*optional*, `-RunDefenderScan`).
35. **Browsers** (*optional*, `-ClearBrowserCache`, `-ClearBrowserHistory`). Closes the browsers open on this desktop the way Windows does before an update restart (with Restart Manager), so they save their windows and tabs and don't report a crash next time; one running in the background, such as Edge's startup boost, is stopped. Then it clears every profile of every account. Browsers open in another signed-in account are left alone.
36. **Icon cache** (*optional*, `-ResetIconCache`).
37. **Network adapters** (*optional*, `-CleanupNetworking`).
38. **Summary and restart.** Lists what it found, most important first: **problems** need something it can't do for you (such as replacing a failing drive), **warnings** are worth a look, and **notes** are what it changed.

## Logs

Every run writes a detailed log to `%LOCALAPPDATA%\Windows-Fix-Up` (**Open log file** opens it, and **Previous runs** lists earlier runs with what each found). Besides what is shown on screen, it has the inventory from step 4, every change made, and the full details of every error.

> [!IMPORTANT]
> Before sharing a log, know that it includes the computer's name and serial number, user names, network addresses and the installed programs.

## Questions

### Does it work?

It fixes the most common Windows problems, though not every possible one. Sometimes a second run fixes what the first could not, and some repairs only take effect after Windows has done its own background maintenance, so if a problem stays, try again a day later.

### Can it break my computer?

Unlikely. The standard repairs reset services and clear caches that Windows rebuilds by itself, and a restore point is made first. Anything that could surprise you, such as closing browsers, removing upgrade folders or changing partitions, is an optional fix you have to switch on, with a caution that says what it does.

### It didn't fix my problem

- Read the summary at the end (also in the log): it points out failing drives, blue screens, driver problems and system files that couldn't be repaired, and what to do about each.
- Open **System details** and read **Worth a look**.
- Some computers need driver or firmware updates from their maker's website.
- Windows Fix-Up repairs software. Failing hardware needs a repair shop or a replacement.
- If nothing else works, [Windows In-Place Upgrade](Additional/Windows-InPlace-Upgrade/README.md) reinstalls Windows while keeping your files and apps.

### Will it remove viruses?

It turns Microsoft Defender back on, updates it, and can run a quick scan, and System details flags signs of adware and remote access scams. If you think the computer is infected, also scan it with a second-opinion scanner such as the [ESET Online Scanner](https://download.eset.com/com/eset/tools/online_scanner/latest/esetonlinescanner.exe) or [Malwarebytes](https://www.malwarebytes.com/solutions/virus-scanner).

### Why turn off hibernation and Fast Startup?

Only with `-DisableHibernation`: it is off by default because many laptops rely on hibernation to save their work and battery. Fast Startup doesn't fully shut Windows down, it hibernates it, so drivers and updates never get a fresh start. Turning it off:

- gives a true fresh start at every shutdown, which clears driver and software glitches that survive a restart;
- lets updates replace system files properly;
- frees several gigabytes by deleting `hiberfil.sys`;
- prevents file system damage when another operating system, such as Linux, opens the Windows drive.

The first restart afterwards may briefly change the screen resolution or monitor layout.

## When DISM can't repair the system image

If DISM's repair fails because it can't download what it needs from Windows Update, give it a Windows ISO of the same version as a source.

1. **Check your version:** run `winver` and note the version (for example 24H2) and build. The ISO must be the same version or newer.
2. **Get an ISO:** download one from [Microsoft](https://www.microsoft.com/software-download/), right-click it and choose **Mount**. It opens as a drive, for example `E:`.
3. **Find the install file:** in the drive's `sources` folder there is `install.wim` or `install.esd`.
4. **Find your edition's index:** in Command Prompt as administrator, run `dism /Get-WimInfo /WimFile:E:\sources\install.wim` (or `install.esd`) and note the index of the edition you run, for example 6 for Windows 11 Pro.
5. **Repair from it** (replace `E:` and the `6`):
   ```cmd
   DISM /Online /Cleanup-Image /RestoreHealth /Source:WIM:E:\sources\install.wim:6 /LimitAccess
   DISM /Online /Cleanup-Image /RestoreHealth /Source:ESD:E:\sources\install.esd:6 /LimitAccess
   ```
   Use the line that matches your file. `/LimitAccess` keeps DISM from trying Windows Update again. It often pauses at 62.3% or 84.9%; let it finish.
6. **Run `sfc /scannow`** afterwards to finish the repair.

Error **0x800f081f** ("the source files could not be found") means the index is for a different edition, or the ISO is older than the installed Windows. Download the newest ISO and check the index again.

## Companion scripts

> [!NOTE]
> These are less polished and less tested than Windows Fix-Up. **Start with Windows Fix-Up**, and reach for one of these only when its situation matches yours. Read its README first, and expect to need some PowerShell know-how.

Each is in its own folder under [`Additional/`](Additional/), with its own batch file and README.

| Script | Useful when... |
|---|---|
| [Windows Clean-Up](Additional/Windows-Clean-Up/README.md) | The Windows drive is nearly full and "Clean up junk files" didn't free enough. It cleans in escalating levels, up to the hibernation file, restore points and event logs. |
| [Windows Profile Cleanup](Additional/Windows-Profile-Cleanup/README.md) | A shared, lab or office computer is full of profiles of people who no longer use it. It shows when each was really last used and removes the ones you pick, also on other computers. |
| [Windows Update Fix](Additional/Windows-Update-Fix/README.md) | Windows Update stays broken and leftover local Group Policy is the likely cause. A blunt tool: it resets policy to "Not Configured". |
| [Windows Update Error Analysis](Additional/Windows-Update-Error-Analysis/README.md) | An update keeps failing and you want to know why before changing anything. It reads the logs, decodes the error codes offline and writes a report. |
| [Windows In-Place Upgrade](Additional/Windows-InPlace-Upgrade/README.md) | System file repairs fail or updates won't install, and Windows' own **Reinstall now** is missing or fails. It reinstalls Windows over itself, keeping apps and files. |
| [Windows Update Maintenance](Additional/Windows-Update-Maintenance/README.md) | Windows Update can't install the latest cumulative update. It installs it straight from the Microsoft Update Catalog. Try `-ReportOnly` first. |
| [Windows ISO Updater](https://github.com/bryceforsm/Windows-ISO-Updater) | You need install media with the latest updates already in it. **In its own repository.** |

## Versions and releases

The version is the date of the change plus a revision number for that day (**year.month.day.revision**, for example 2026.12.19.2 for the second change on 19 December 2026). It is shown in the window's header, the log and the System details report, so it's easy to tell which copy someone ran. When a newer release is out, an **Update available** link appears in the header; nothing is downloaded by itself.

The download link above always gets the newest release. The [Releases page](https://github.com/bryceforsm/Windows-Fix-Up/releases) lists every release with what changed and the SHA-256 checksum of each file (check a download with `Get-FileHash .\Windows-Fix-Up.bat`), and [CHANGELOG.md](CHANGELOG.md) has the full history. The `Windows-Fix-Up.bat` in the repository follows the latest changes, including unreleased ones.

## How it's built

`Windows-Fix-Up.bat` is the whole tool in one plain-text file, so anyone can read exactly what it runs. Its first line is both a batch label and the start of a PowerShell comment, so the file is a batch file and a PowerShell script at once. The batch lines copy it to `%LOCALAPPDATA%\Windows-Fix-Up\Windows-Fix-Up.ps1` and start it in PowerShell, which skips them as a comment. You can also save it as a `.ps1` and run that with the same switches.

**To change it, edit [`src/Windows-Fix-Up.ps1`](src/Windows-Fix-Up.ps1)**, not the `.bat`. You need git, **PowerShell 7** to run the tools, and **Windows PowerShell 5.1** (part of Windows), because the checks parse every script in both:

- Run `git config core.hooksPath .githooks` once per clone. Each commit then stamps the version and rebuilds the `.bat` from the `.ps1`.
- [`tools/Build-WindowsFixUp.ps1`](tools/Build-WindowsFixUp.ps1) builds it by hand (`-Check` only says whether it is out of date). It refuses to build a script with syntax errors or non-ASCII characters, which Windows PowerShell 5.1 would misread.
- [`tools/Test-WindowsFixUp.ps1`](tools/Test-WindowsFixUp.ps1) runs the same checks as GitHub: every script parses in PowerShell 7 and 5.1, and the `.bat` matches the `.ps1`.
- The window reads its options from the script's `param()` block and its steps from the `Invoke-Task` calls, so a new switch with a `HelpMessage`, or a new step, appears without changes to the window.
- Releases are made with `tools/New-Release.ps1`; see [docs/RELEASING.md](docs/RELEASING.md).
- [`tools/screenshots/New-Screenshots.ps1`](tools/screenshots/New-Screenshots.ps1) remakes the pictures in `docs/screenshots`. It opens a copy of the window that uses made-up sample details and a pretend repair, so it changes nothing and shows nothing about your computer.

## License

[MIT License](LICENSE).
