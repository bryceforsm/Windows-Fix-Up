# Changelog

What changed in each release of Windows Fix-Up, newest first. The version is the date of the change plus a revision number for that day (**year.month.day.revision**), the same number the app shows in its header. Download the newest release from the [Releases page](https://github.com/bryceforsm/Windows-Fix-Up/releases/latest).

Changes that are merged but not released yet are listed under **Unreleased**. See [docs/RELEASING.md](docs/RELEASING.md) for how a release is made.

## Unreleased

### New

- **Timeline in System details.** A new **Timeline** tab next to **Details** lists everything that happened in the last 14 days, day by day: updates, programs and drivers installed or removed, blue screens, crashes, hangs and hardware errors, unexpected shutdowns, starts, restarts (and what asked for them) and waking from sleep, sign-ins and sign-outs (and whether from this computer or Remote Desktop), when the computer was locked and unlocked, by which account and for how long, failed sign-ins, memory test and disk check results, a drive warning that it will fail, overheating and processor slowdowns, Defender or the firewall turned off, Windows upgrades, new services, USB drives plugged in, network drops (which network and adapter, why, and how long until it came back), running out of network ports, remote access programs installed (flagged, as scammers use them), threats found, restore points and each Windows Fix-Up run. A bar for each day shows how much happened and marks problems in red and warnings in amber. Click a day or a kind of event to show only those, search it with **Find**, and click an event to see its row in Details. The tab shows how many problems and warnings there were, and the saved and copied reports include the timeline. Entries say more where Windows records it: the name of a blue screen's stop code and what usually causes it, why an unexpected shutdown happened, which display driver reset, which part of a program crashed, and what woke the computer and how long it slept. It replaces the **What happened (14 days)** list and the **Updates**, **Programs** and **Drivers installed (14 days)** rows.
- **Find the program that used up the network ports.** When a program opens more connections than Windows allows, new connections fail and it feels like the internet stopped; the timeline shows when. A new **Network ports in use** row in System details shows how many ports are in use and which programs hold the most, and its **Watch for this** button sets up a watch (two scheduled tasks) that records which programs held the most ports the next time Windows runs out, and the address this computer gets each time it connects to a network. The timeline then names the programs on that day's entry, adds the address to **Back after...** when the network comes back, and lists a **New address** when the router hands out a different one. **Stop watching** removes it.
- **More on the timeline.** Each shutdown and restart says how long Windows had been running. Events that happened in the same minute are joined with a bracket and a "3 at once" tag, since one often caused the others. New entries: user accounts created or deleted, and accounts added to Administrators or Remote Desktop Users (flagged); an event log cleared (flagged, as it erases history); the clock changed by hand or corrected a lot by time sync, and time sync failing; BitLocker turned on or off, suspended and resumed, its keys changed, and a start that needed the recovery key; Store apps installed, updated, removed or failing to install; drivers that failed to install; Defender unable to update its definitions; Defender weakened (an exclusion added, a threat allowed, tamper protection or Defender turned off; flagged) and its full and custom scans; new devices set up for the first time; drivers removed and devices removed (uninstalled), with many network adapters removed at once shown as a network reset; services disabled or turned back on (flagged when Windows needs them, such as Windows Update or Defender; disabled for a moment by a repair or installer is a note); slow starts and shutdowns with the programs, drivers and services that slowed them (as administrator); Windows running low on memory, with the programs using the most; Secure Boot certificates updated, waiting or failing to update; any antivirus turned off, paused or expired (not just Defender; one taking over from another is a note); programs allowed to take incoming connections through the firewall; devices that disconnected without being ejected; name lookups (DNS) timing out; the drive almost full; backups failing; signing in with a temporary profile; printer problems; the battery running low and the charger unplugged; and Group Policy failing on work computers. A failed update is now one entry a day with what its error usually means, and updates that only failed because the app was open, or because the update servers could not be reached, are no longer warnings.
- **Click a tile in System details to see more.** Each tile at the top now jumps to the row that explains it and briefly highlights it: **Processor** and **Memory** to the programs using the most, the drive to what fills it, **Since restart** to the restart time, **Security** to whichever of antivirus, firewall and Defender needs attention, and **Updates** to the last update installed.
- **Drive activity and network tiles in System details.** Two new tiles update every 2 seconds with the live updates: **Drive C: activity** shows how many reads and writes the Windows drive does a second (IOPS), how much it moves and how busy it is, and turns amber when the drive is busy nearly all the time. **Network** shows the traffic coming in and going out. Each has a graph of the last two minutes. The tiles now sit in two rows of four, with the live readings on top, or one row when the window is wide.
- **Which programs use the drive and the network.** Two new rows next to the busiest programs, updated with the live updates: **Reading and writing the most** lists the 5 programs reading and writing the most a second, and **Using the network now** lists the 5 with the most traffic, in and out, from Windows' own network events (this needs Windows Fix-Up to run as administrator, as it normally does). A program with several processes, such as a browser, is one line. Clicking the **Drive C: activity** or **Network** tile goes to its row.

### Improved

- **System details opens and fills in more smoothly.** The window used to freeze for up to a second at a time while the details came in, about 4 seconds in all on a typical computer. Now it draws itself before it starts collecting, adds the rows a few at a time so it keeps answering the mouse, and makes each line's copy button only when the mouse first goes over it, so rows take less time to make. The Timeline draws its newest days first, a few at a time. The list of sections on the left could also keep changing width when it was just long enough to need a scroll bar, which froze the window; it no longer does.
- **Worth a look shows every item.** The list at the top of System details no longer stops after a few lines with a **Show all** link: every problem and warning is listed, a line each. Click the heading to fold the list away.
- **System details opens bigger, and fits small and scaled screens.** It now opens at most of the screen, up to 1500 x 1050, and remembers the size or maximized state you leave it at. On a short screen, such as a small laptop or a 1080p screen at 150% scaling, the tiles and **Worth a look** used to leave the details below a line or two, or nothing. Now the tiles drop their graphs there, and a long **Worth a look** list scrolls in its own area, so the details keep most of the room.
- **Busiest programs adds up programs that run as many processes.** A browser such as Chrome or Edge runs one process per tab plus helpers, and each used to take its own line, so one browser could fill the list. Now each program has one line with its total and how many processes it has, for example **chrome 2.0 GB (23 processes)**. Memory is now counted the way Task Manager counts it, so the total is not inflated by files the processes share.

### Fixed

- **Section names in System details no longer jump to a second line.** The section being read is shown in bold in the list on the left, and a name such as **Computer and Windows** used to wrap onto a second line when it turned bold. Names now keep their place, and the list is a little wider, so most fit on one line. It also widens by its scroll bar when it has one, so a short window no longer pushes names onto a second line.

## 2026.12.31.3 (2026-12-31)

System details now looks much more closely at security and accounts: how long Windows keeps getting security updates, failed sign-ins, Remote Desktop, shared folders, passwords and every user profile on the computer. It also explains hardware errors and crashes better, telling apart those that come from a card or from a Windows Fix-Up run. Clearing the browser cache no longer leaves extensions half working or makes the browser say it crashed.

### New

- **More in System details.**
  - **Windows support:** until when this version of Windows gets security updates, with a warning when they have ended (for example Windows 11 24H2 Home and Pro, since October 2026) or end soon.
  - **Failed sign-ins (7 days):** wrong passwords and unknown account names per account, how and from where, with a warning when it looks like password guessing or an account was locked out.
  - **Local account passwords:** when each account's password was last changed and whether it expires, flagging administrator passwords unchanged for over 3 years or not needed at all.
  - **Shared folders and SMBv1:** the folders this computer shares and who may change them, and whether the old, unsafe SMBv1 file sharing is on.
  - **Remote Desktop:** whether others can connect, whether they must sign in first, who may connect and who did in the last 30 days.
  - **SmartScreen:** whether Windows still warns about unknown downloads, plus Smart App Control and blocking of potentially unwanted apps.
  - **Installed programs:** every desktop program with its version, publisher, install date and size, copyable as a table.
  - **Microsoft Defender** now shows its last quick and full scans and tamper protection, and notes when it hasn't scanned for over two weeks.
- **User profiles in System details.** **Accounts and groups** now lists every user profile stored on the computer, also the cached profiles of people who signed in only once, oldest first, with when each was really last used, its account type, and notes such as "in use now", "account not found" or "temporary profile". It also lists orphaned folders in C:\Users that no profile uses. The dates come from Windows' sign-in records, found the way Windows Profile Cleanup finds them, so backups and updates don't make old profiles look recently used. Right-click the row to copy it as a table.

### Improved

- **Hardware errors in System details say where they come from.** **Hardware errors (30 days)** now groups the errors by the part that reported them (memory, processor or a PCI Express connection), names the card or drive on a PCI Express connection (for example a capture card), and gives advice that fits: a memory test only for memory errors. Corrected errors on a PCI Express connection, which the hardware fixed itself, are a note instead of a warning unless there are very many.
- **Crashes during a Windows Fix-Up run are marked.** In System details, program crashes, programs not responding, blue screens, unexpected shutdowns and hardware errors that happened while Windows Fix-Up was running say so, and so do the failures in **What happened (14 days)**. They stay listed, but a program that crashed only during a run no longer turns the item into a warning: the repairs restart services and re-register apps, which can make a program crash once.
- **How long the memory test takes.** **Test the memory at the next restart** now estimates how much longer the restart takes from the computer's memory (for example about 1.5 to 3.5 hours with 64 GB, where it used to say 10 to 30 minutes for every computer), also for another computer being repaired, and says that nobody needs to stay with it.
- **Copy the winget command for program updates.** After **Check for program updates** in System details, the copy icon on a program's line copies the command that updates it (for example `winget upgrade --id Mozilla.Firefox --exact`), and a button under the list copies `winget upgrade --all`, to paste into Terminal or PowerShell. Right-click the row for all the commands at once.

### Fixed

- **"The browser crashed" after clearing the cache or history.** Browsers are now closed the way Windows closes them for a restart, so they save all their windows and tabs and no longer say they crashed or didn't shut down correctly. They used to be closed one window at a time and stopped after a few seconds if they were still busy.
- **Browser extensions after clearing the cache.** **Clear browser cache** no longer deletes the browsers' service worker storage. Chrome's and Edge's newer extensions run from it, and with it gone they half worked until the browser had been restarted. Sites' offline data stays too.

## 2026.12.30.10 (2026-12-30)

### New

- **Repair another computer.** **Other computer...** on the first page, or `-ComputerName PC-0142`, connects to another computer on the network over PowerShell remoting. The window then shows that computer, its warnings and the optional fixes that fit it, and **Start Fix-Up** runs the repairs there, with the same steps, progress and log as a run on this computer. They run there with full rights and keep going if the connection drops or the window closes. **Stop** stops them there, the log is copied back here when they end, and **Restart now** restarts that computer, not this one. From the command line, `-ComputerName PC-0142` with repair switches (or `-All`) runs them there and shows the output in the console.
- **System details for another computer.** **Other computer...** at the bottom of System details, or `-ComputerName PC-0142 -Details` on the command line, reads another computer on the network over PowerShell remoting: the same sections, tiles and reports, with nothing changed on that computer. It signs in with your own account on a domain, or with an account of that computer that you type in. When it can't connect, it says why and how to fix it, for example the command that turns remoting on.
- **Programs, scripts and shortcuts that don't open.** System details now checks how .exe, .com, .bat, .cmd and .lnk files open, and flags settings that malware or a wrong "Open with" choice changed. A new option, **Fix programs, scripts and shortcuts that don't open** (`-RepairFileAssociations`), puts back only the settings that differ from Windows' own. It saves them first to a file that puts them back with a double-click, and changes nothing on a healthy computer.
- **Fixes for work computers.** A new **Organization** group of optional fixes, shown only on a computer that has what they fix:
  - **Repair Software Center** (`-RepairConfigMgrClient`), for the Configuration Manager client. It turns back on and starts the services the client needs, clears failed downloads and content cached more than 30 days ago, restarts the client and asks for new policy, apps and updates. When the client's data is damaged or it won't start, it starts the client's own repair.
  - **Fix Intune check-in** (`-RepairIntuneCheckIn`). It turns back on the services and check-in tasks Intune needs, which "debloat" tools often turn off, sets the clock right and starts a sync. It reports an expired Intune certificate for the IT department. Nothing is enrolled, removed or reset.

### Improved

- **A fresher first page.** The top card shows the computer with an icon, its name, its Windows version and how full the Windows drive is (a bar that turns amber, then red, as it fills). **Other computer...** moved up beside the name, so the buttons are less crowded, and the buttons have icons. In the optional fixes, each group has an icon and says how many of its fixes are on, and a fix that is switched on is highlighted. Cautions have a warning sign.
- **A surer Windows 11 processor check.** System details now decides whether the processor is supported the way Microsoft's own hardware readiness check does: by its family, model and stepping, not its name. It now gets Pentium, Celeron, Xeon, Intel N100, Snapdragon and the oldest Core processors right, where it used to say it could not tell, and it tells 7th from 8th generation Intel and the older Ryzen 2000 G and U models apart. When Windows Update has checked the computer, its verdict wins. It also uses Windows Update's newest check, where it could pick an older one before.
- **The window asking for permission shows sooner.** When you open Windows-Fix-Up.bat without administrator rights, the window asking for permission now shows in about half a second, where it took over a second before and up to 3 seconds the first time after starting the computer.
- **A shorter "Worth a look" list.** At the top of System details it now says how many problems and warnings there are and shows only the first four, problems first, each on one line. **Show all** lists the rest. A click on a line still shows its item. A click on the **Worth a look** heading folds the list away to just its count, and **Hide tiles** beside the search box folds away the tiles. Windows Fix-Up remembers both for next time.

## 2026.12.29.5 (2026-12-29)

This release makes **System details** much faster (about 45 seconds down to under 10 on a test computer) and gives it more ways to find what is wrong: tiles that sum the computer up at a glance, a list of what happened in the last 14 days, a connection test that tells Wi-Fi trouble from internet trouble, browser extensions that did not come from the store, a new **Apps, Office and Search** section, and checks of system files, the user profile and, on work computers, Group Policy and device management. System details can now also be opened straight from the first window.

### New

- **System details at a glance.** Six tiles at the top of System details sum the computer up: how busy the processor is (with a graph of the last two minutes), memory in use and the free space on the Windows drive (each with a bar), time since the last restart, whether it is protected, and when the last update was installed. Processor and memory update every two seconds while **Live updates** is on, and a tile turns amber or red when what it shows needs attention.
- **What happened in the last 14 days.** The first item under **Updates and recent changes** lists updates, programs and drivers installed, blue screens, unexpected shutdowns, crashes and restore points in one place, newest first, so you can see what came just before a problem started.
- **Test the connection.** A button under **Internet** measures for about 15 seconds how fast and how steadily the router and the internet answer, and how fast names are looked up (DNS). It then says whether slowness or drops come from the Wi-Fi (or cable) or from the internet connection itself.
- **Browser extensions.** Under **Security**, System details lists the extensions in each profile of Edge, Chrome, Brave and Firefox: on or off, version, when each was added, and where it came from. It warns about ones that did not come from the browser's store (added by another program, or loaded from a folder), which is how adware and "search helpers" usually arrive.
- **Apps, Office and Search.** A new section in System details:
  - Whether the parts of Windows that make up Start, the taskbar, search and the Store are there for your account.
  - Store and built-in apps that keep failing to install or update.
  - Whether Windows Search is running, with its errors.
  - Your Microsoft Office: version, update channel, whether it updates itself, and a warning when it no longer gets security updates or when more than one Office is installed.
  - A **Check for program updates** button that asks winget which programs have a newer version.
- **System files.** Under **Crashes and stability**: the result of the last system file check (SFC), and whether Windows has marked its store of system files as damaged.
- **Temporary profile.** Under **Accounts and groups**: whether your profile loaded normally, or Windows signed you in with a temporary one, where your files and desktop seem to be gone.
- **Work computers: Group Policy and device management.** On a computer an organization manages: when Group Policy last applied and which parts failed, and when the computer last checked in with Intune or another management service.

### Improved

- **System details fills in much faster.** The checks now run several at a time instead of one after another, the slowest ones ask Windows for less, and the size of the folders on the Windows drive is measured faster. On a test computer System details went from about 45 seconds to under 10. It also no longer slows down when you switch to another window while it collects, and without administrator rights it no longer waits on the TPM, which only an administrator can read. Each section and row still appears in its usual place.
- **Straight to System details.** The first window, which asks for administrator rights, now has an **Open System details instead** link for when you only want to look: after Windows' permission prompt, only System details opens, without the repair screen.
- **Section icons and warning counts.** Each section of System details has an icon, in the list on the left and in its heading, and the list shows how many warnings (amber) or problems (red) each section has, so you can see where to look.
- **Bars for the busiest programs.** In **Using the most memory** and **Using the processor now**, each program has a bar sized by its share, so the heavy ones stand out at a glance. The bars follow the live updates.
- **Back to the menu in the text menu.** When a run started from the text menu (`-Cli`) is done, press **M** to go back to the menu and run something else, with the options you chose still switched on. The window's own **Back to the start** button already did this.

## 2026.12.28.4 (2026-12-28)

This release makes **System details** smooth on slower computers, adds an option to bring back a deleted **recovery partition**, and makes **Disable manufacturer background services** turn off only the extras.

### New

- **Rebuild the recovery partition.** A new option under **Advanced** puts the Windows Recovery Environment back on a recovery partition, so "Reset this PC" and startup repair work again. If the recovery partition is still there, it reuses it and changes no partitions; if it was deleted, it makes a new one. It always goes at the very end of the disk: the space comes from free space there, or from the end of the last partition (about 1 GB). If that is not possible it says why and changes nothing, and if anything fails partway, the disk is put back as it was. When the recovery files are missing too, it looks for a copy on the disk's recovery partitions, then takes them from Windows installation media for the same version (a USB drive, DVD or an ISO file in Downloads). It changes the disk's partitions, so it is not part of **Select all**: back up first.
- **Missing recovery partition in System details.** The Recovery environment row now says when the recovery environment works from the Windows drive because it has no recovery partition, and points to the new option.

### Improved

- **Live updates no longer make System details lag.** Busiest programs and Connections now update only while you can see them: they pause when you scroll away, minimize the window or Find hides them, and catch up as soon as they are back in view. Each update redraws only what changed, so scrolling stays smooth, and a slower computer waits longer between updates. A new **Live updates** switch at the top turns them off. It starts off on computers with 4 or fewer processor threads.
- **Sections listed on the left.** System details now lists its sections in a column on the left instead of a row of links under the title. Click one to go to it; the section you are reading is highlighted as you scroll, and Find hides the sections it leaves empty. The window opens a little wider to make room.
- **Connection names first.** Each connection now reads as the name of the computer at the other end, then its address and port (for example `www.bing.com (203.0.113.71:443)`), with named connections listed first. Names are looked up for incoming connections as well as outgoing ones, and an address that had no name is tried again a few minutes later. Some programs, such as browsers using secure DNS, look up names themselves, so some connections can still show only an address.
- **Program files on hover.** Hold the mouse over a program in **Busiest programs** or on an **Out:** or **In:** connection row to see the program's file. Busiest programs now lists each program on its own line, with the total at the top. Saved and copied reports still include the files.
- **Manufacturer services: only the extras.** **Disable manufacturer background services** used to disable every HP, Dell, ASUS, Lenovo and Acer service, which could break hotkeys, sound, battery settings, docks or printing. It now disables only background extras: telemetry, support and diagnostic agents, update checkers and app-delivery helpers. Services that run hardware, and any it does not recognize, are left on. It also finds services whose name leaves the brand out, by the company that made the program, and the summary lists what it disabled, with each one's earlier startup type.
- **Manufacturer services stay off.** That step now runs after the app re-registration, Windows Updates and Winget upgrades, so services from Dell, HP and other brands that those steps reinstall or switch back on are disabled too.

## 2026.12.27.4 (2026-12-27)

This release is mostly about **System details**, the read-only check-up of the computer: it now finds many more causes of common complaints, keeps the busiest programs and network connections up to date while it is open, and can be saved as a web page.

### New

- **Update notice.** When the window opens, Windows Fix-Up asks GitHub for the newest release. If it is newer than your copy, an **Update available** link appears in the header and opens the release page. Nothing is downloaded or installed by itself, and nothing shows when the computer is offline. (This release is the first with the check, so older copies do not announce it.)
- **Find in details.** A search box at the top of System details shows only the rows that mention what you type: a name, a value or a section. Esc clears it.
- **Live updates.** Once System details has collected everything, the busiest programs and the network connections update every few seconds while the window is open. The view stays put, and updates pause while you select text or open a row's menu.
- **Save as a web page.** **Save report** can also save the report as a web page (choose *Web page* as the file type): the same sections, marks and Worth a look list, easy to read in any browser and to print. Like the text report, it never contains a BitLocker recovery key or the product key.
- **`-Details` switch.** `Windows-Fix-Up.bat -Details` opens only System details, without the repair window, to look a computer over. Closing it ends Windows Fix-Up.
- **New checks in System details:**
  - **Internet, step by step:** the network, the router, DNS (names to addresses), the internet and secure (HTTPS) sites, in order. It says where it stops and what to do, and tells a broken DNS server apart from no internet at all.
  - **Wi-Fi quality:** signal strength, band (2.4, 5 or 6 GHz), Wi-Fi standard, speed, and how often the connection dropped and came back in the last week.
  - **What fills the Windows drive:** the usual big folders and files, biggest first, each with what to do about it: Downloads, Desktop, Documents, Pictures, Videos, the Recycle Bin, temporary files, Windows Update downloads, Windows.old, the hibernation and page files, OneDrive files kept on the computer, other accounts, and app data broken down by program.
  - **USB sticks, memory cards and mapped network drives** now get a free-space bar like the internal drives.
  - **OneDrive:** the accounts signed in, whether it is running, and which of Desktop, Documents and Pictures it holds; a warning when those folders are in OneDrive but OneDrive is not running.
  - **Devices that dropped:** USB and Bluetooth devices that keep disconnecting, or that stopped answering, in the last week.
  - **Display driver resets:** "the screen goes black for a second", when the graphics driver stopped responding and Windows restarted it.
  - **Sound, microphone and camera:** the default speaker and its volume or mute, turned-off sound devices, the Windows Audio service, the microphone's level and mute, which programs are recording from it right now, cameras that are turned off, and privacy settings that keep apps from the camera or microphone.
  - **Processor slowdowns:** times in the last week when the computer held its processor below normal speed, usually from heat (dust, a failing fan) or a weak power adapter.
  - **Clock:** whether the computer's clock is right (compared with time.windows.com) and set automatically. A wrong clock breaks secure websites, Windows Update and signing in.
  - **Recovery environment:** whether the Windows Recovery Environment, which "Reset this PC" needs, is turned on.
  - **Management:** whether a work or school organization manages the computer (domain, Microsoft Entra ID, Intune or another management service, Group Policy), which explains settings that cannot be changed.
  - **Threats found:** what Microsoft Defender found in the last 30 days, and whether each one was dealt with.
  - **Scheduled tasks:** tasks that look like adware or malware coming back (hidden or encoded PowerShell, scripts, unsigned programs in user or temporary folders), and leftovers whose program is gone.
  - **Remote access programs:** TeamViewer, AnyDesk, ScreenConnect and about 30 others, installed, running or starting with Windows. Scammers who call pretending to be support leave these behind.
  - **Browser policies:** extensions, a search engine or a home page forced on Edge, Chrome, Brave or Firefox, the sign of many browser hijackers.

### Improved

- **Program files are shown** for the busiest programs, startup programs (the full command each one runs), program crashes and freezes, and remote access programs, so a program with a vague or look-alike name can be checked.
- **Programs not responding** now explains itself: many different programs freezing points at the computer (a slow drive, too little memory), one program freezing often points at that program.
- **Rows and bars line up.** In System details the drive space bars and the disk partition drawing are the same width, and each section's values start in one column.
- **Full drives other than the Windows drive** get milder notes (a full USB stick is not a problem for Windows), with advice that fits the drive.
- **Proxy settings** are now read for the person who is signed in, not for the administrator account the app runs as.

## 2026.12.26.3 (2026-12-26)

The first version published as a GitHub Release, with a checksum file and a zip for browsers that block `.bat` downloads. It includes everything up to that day: the window with the optional fixes, **Choose steps** to run single steps, **System details**, the restore point option, light and dark themes, and the run history. Earlier changes are in the [commit history](https://github.com/bryceforsm/Windows-Fix-Up/commits/main).
