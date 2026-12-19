<#
.SYNOPSIS
    Lists the user profiles stored on this computer, shows when each was last really used, and removes
    the ones you choose (or every one older than a number of days). Has a GUI and a command line.

.DESCRIPTION
    Run with no parameters for the GUI. Any parameter runs it in the console.

    "Last used" does NOT come from Win32_UserProfile.LastUseTime: backups, antivirus scans and Windows
    updates touch the profile's files and move that date. Instead it uses the newest of these records,
    which only change when someone really signs in or out:
      1. Windows' own record of when the profile was last loaded and unloaded, kept in
         HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\<SID> (LocalProfileLoadTime and
         LocalProfileUnloadTime; ProfileLoadTime on older Windows). Only the profile service writes these.
      2. The User Profile Service event log: its sign-in and sign-out events, per user.
      3. For local accounts, the account's last sign-in from the local account database.
    Only if none of those exist, an estimate (marked as such): when the user last opened a file (their Recent
    folder), or else when their settings files (NTUSER.DAT, UsrClass.dat) last changed. Windows updates
    change the settings files of every profile at once: when several profiles' settings files changed
    within minutes of each other, that date is not used and the date shows as unknown. Profiles with no
    date are never selected automatically.

    Profiles are removed the way Windows does it (System Properties > User Profiles > Delete), which removes
    both the folder and its registry entry. User accounts themselves are not deleted.

    Never removed: system profiles, profiles that are in use (signed in or running something), the account
    running this tool and whoever is signed in at the screen.

    It also lists orphaned folders: folders in the profiles folder (usually C:\Users) that no profile points to,
    such as leftovers of failed removals. Public, Default and the "Default User" and "All Users" links are never
    touched. Their "last used" date is only an estimate (when the folder last changed), so they are only picked
    by age when asked (-IncludeOrphanedFolders, or the checkbox in the GUI).

    Free space on the profiles drive is shown before, and the space actually freed after removing.

.PARAMETER List
    Lists the profiles (the default in the console when nothing else is asked for).
.PARAMETER OlderThanDays
    Selects the profiles that have not been used for at least this many days.
.PARAMETER User
    Selects profiles by user name (DOMAIN\user or user), SID or folder. Wildcards work: -User 'CONTOSO\*'.
    With -OlderThanDays, a profile must match both.
.PARAMETER Exclude
    Never selects these profiles (user name, SID or folder; wildcards work).
.PARAMETER IncludeOrphanedFolders
    Lets -OlderThanDays and -User also pick orphaned folders (folders in the profiles folder that no profile
    points to). Without it they are listed but never selected.
.PARAMETER Delete
    Removes the selected profiles. Without it, the console only shows what would be removed.
.PARAMETER Force
    Removes without asking for confirmation (for scripts and RMM tools).
.PARAMETER IncludeSize
    Measures how much space each profile uses (slower).
.PARAMETER PassThru
    Outputs the profiles as objects (for Export-Csv, Where-Object and so on) instead of a table.
.PARAMETER Cli
    Uses the console even when no other parameter is given.
.PARAMETER ComputerName
    Runs on these computers over PowerShell remoting (WinRM) instead of this one. Each computer is checked
    first (name, ping, remoting port, WinRM, sign-in and administrator rights); when a check fails, it says why
    and how to fix it. Each computer keeps its own log.
.PARAMETER Credential
    The account to connect with (an administrator on those computers). Give a user name to be asked for the
    password: -Credential CONTOSO\admin
.PARAMETER TestConnection
    With -ComputerName: only runs the connection check, changes nothing.
.PARAMETER UseSSL
    With -ComputerName: connects over HTTPS (TCP 5986) instead of HTTP (TCP 5985).
.PARAMETER LogFolder
    Where the log is written. Default: %ProgramData%\Windows-Fix-Up\Profile-Cleanup
.PARAMETER UseWindowsPowerShell
    Opens the GUI in Windows PowerShell 5.1 even if PowerShell 7 is installed. (Without it, the GUI always
    uses PowerShell 7 when it is installed, however the script was started.)

.EXAMPLE
    .\Windows-Profile-Cleanup.ps1
    Opens the GUI.
.EXAMPLE
    .\Windows-Profile-Cleanup.ps1 -OlderThanDays 14 -IncludeSize
    Shows which profiles have not been used for 14 days and how much space they use. Changes nothing.
.EXAMPLE
    .\Windows-Profile-Cleanup.ps1 -OlderThanDays 30 -Exclude 'CONTOSO\svc_*','Administrator' -Delete -Force
    Removes every profile unused for 30 days, except the excluded ones, without asking.
.EXAMPLE
    .\Windows-Profile-Cleanup.ps1 -PassThru | Export-Csv profiles.csv -NoTypeInformation
.EXAMPLE
    .\Windows-Profile-Cleanup.ps1 -ComputerName PC01,PC02 -TestConnection
    Checks whether PC01 and PC02 can be managed remotely, and explains why not if they cannot.
.EXAMPLE
    .\Windows-Profile-Cleanup.ps1 -ComputerName PC01,PC02 -OlderThanDays 30 -Delete -Credential CONTOSO\admin
    Shows what would be removed on both computers, asks once, then removes it.
#>
param(
    [switch]$List,
    [ValidateRange(0, 36500)]
    [int]$OlderThanDays = -1,
    [string[]]$User,
    [string[]]$Exclude,
    [switch]$IncludeOrphanedFolders,
    [switch]$Delete,
    [switch]$Force,
    [switch]$IncludeSize,
    [switch]$PassThru,
    [switch]$Cli,
    [string[]]$ComputerName,
    [System.Management.Automation.PSCredential]
    [System.Management.Automation.Credential()]
    $Credential = [System.Management.Automation.PSCredential]::Empty,
    [switch]$TestConnection,
    [switch]$UseSSL,
    [string]$LogFolder = (Join-Path $env:ProgramData 'Windows-Fix-Up\Profile-Cleanup'),
    [switch]$UseWindowsPowerShell
)

# Version: the release date and that day's revision, year.month.day.revision (see the README's "Versions" section).
# The pre-commit hook in .githooks sets it on every commit that changes this file; there is no need to edit it.
$ScriptVersion = '2026.12.19.2'

#region ============================ Shared ============================
$IsPwsh = $PSVersionTable.PSEdition -eq 'Core'
$CurrentExe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$ProfileListKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList'
$LogFolderGiven = $PSBoundParameters.ContainsKey('LogFolder')
$script:LogFile = Join-Path $LogFolder ('Profile-Cleanup_{0:yyyy-MM-dd_HH-mm-ss}.log' -f (Get-Date))

# Lists given as "a,b" (as happens through a .bat file) become separate items.
$User = @($User | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Exclude = @($Exclude | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$ComputerName = @($ComputerName | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

function Write-Log([string]$Text) {
    try {
        $Folder = Split-Path $script:LogFile
        if (-not (Test-Path -LiteralPath $Folder)) { New-Item -ItemType Directory -Path $Folder -Force | Out-Null }
        [IO.File]::AppendAllText($script:LogFile, ('[{0:yyyy-MM-dd HH:mm:ss}] {1}' -f (Get-Date), $Text) + [Environment]::NewLine)
    } catch { }
}

function Format-Size($Bytes) {
    if ($null -eq $Bytes) { return '' }
    $Bytes = [double]$Bytes
    if ($Bytes -ge 1TB) { return '{0:N1} TB' -f ($Bytes / 1TB) }
    if ($Bytes -ge 1GB) { return '{0:N1} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:N0} MB' -f ($Bytes / 1MB) }
    return '{0:N0} KB' -f ($Bytes / 1KB)
}

# Registry DWORD pairs (High, Low) to a date. DWORDs come back as signed numbers, so reinterpret the bits.
function ConvertFrom-FileTimeParts($High, $Low) {
    if ($null -eq $High -or $null -eq $Low) { return $null }
    $H = [uint64][BitConverter]::ToUInt32([BitConverter]::GetBytes([int32]$High), 0)
    $L = [uint64][BitConverter]::ToUInt32([BitConverter]::GetBytes([int32]$Low), 0)
    $FileTime = [int64](($H -shl 32) -bor $L)
    if ($FileTime -le 0) { return $null }
    try { return [DateTime]::FromFileTime($FileTime) } catch { return $null }
}

# Size of a folder, without following junctions (profiles contain links that point back into themselves).
function Get-FolderSize([string]$Path) {
    if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { return [int64]0 }
    [int64]$Total = 0
    $Stack = New-Object System.Collections.Stack
    $Stack.Push((New-Object IO.DirectoryInfo $Path))
    while ($Stack.Count) {
        $Dir = $Stack.Pop()
        try {
            foreach ($Item in $Dir.EnumerateFileSystemInfos()) {
                if ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($Item -is [IO.DirectoryInfo]) { $Stack.Push($Item) } else { $Total += $Item.Length }
            }
        } catch { }
    }
    return $Total
}

function Test-ProfileMatch($Candidate, [string[]]$Patterns) {
    foreach ($Pattern in $Patterns) {
        $Leaf = if ($Candidate.Folder) { Split-Path $Candidate.Folder -Leaf } else { '' }
        if ($Candidate.UserName -like $Pattern -or ($Candidate.UserName -split '\\')[-1] -like $Pattern -or
            $Candidate.Sid -like $Pattern -or $Leaf -like $Pattern -or $Candidate.Folder -like $Pattern) { return $true }
    }
    return $false
}

# Every user profile Windows has stored on this computer, with when it was really last used.
function Get-ProfileList {
    $Now = Get-Date
    $MySid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $ConsoleSid = $null
    try {
        $ConsoleName = (Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop).UserName
        if ($ConsoleName) { $ConsoleSid = (New-Object Security.Principal.NTAccount $ConsoleName).Translate([Security.Principal.SecurityIdentifier]).Value }
    } catch { }

    # Local accounts, and this computer's own SID (local accounts' SIDs start with it).
    $LocalAccounts = @{}
    Get-CimInstance -ClassName Win32_UserAccount -Filter 'LocalAccount=True' -ErrorAction SilentlyContinue | ForEach-Object { $LocalAccounts[$_.SID] = $_.Name }
    $MachineSid = $LocalAccounts.Keys | Where-Object { $_ -like 'S-1-5-21-*' } | Select-Object -First 1 | ForEach-Object { $_ -replace '-\d+$', '' }

    $Cim = @{}
    Get-CimInstance -ClassName Win32_UserProfile -ErrorAction SilentlyContinue | ForEach-Object { $Cim[$_.SID] = $_ }

    # Sign-ins (1) and sign-outs (3) the User Profile Service logged, newest per user. Windows updates don't
    # write these. The log is small, so it reaches back weeks to months.
    $Logged = @{}
    try {
        Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-User Profile Service/Operational'; Id = 1, 3 } -ErrorAction Stop |
            ForEach-Object { $Who = "$($_.UserId)"; if ($Who -and -not $Logged.ContainsKey($Who)) { $Logged[$Who] = $_.TimeCreated } }
    } catch { }
    $Found = New-Object System.Collections.Generic.List[object]

    foreach ($Key in @(Get-ChildItem -LiteralPath $ProfileListKey -ErrorAction Stop)) {
        $Sid = $Key.PSChildName
        # Real people only: local and domain accounts (S-1-5-21) and Microsoft Entra accounts (S-1-12-1).
        # Leaves out system accounts and the "SID.bak" leftovers of broken profiles.
        if ($Sid -notmatch '^S-1-(5-21|12-1)-[\d-]+$') { continue }
        $Info = $Cim[$Sid]
        $Folder = [Environment]::ExpandEnvironmentVariables("$($Key.GetValue('ProfileImagePath'))")
        $FolderExists = [bool]($Folder -and (Test-Path -LiteralPath $Folder))
        $Leaf = if ($Folder) { Split-Path $Folder -Leaf } else { $Sid }

        $Account = try { (New-Object Security.Principal.SecurityIdentifier $Sid).Translate([Security.Principal.NTAccount]).Value } catch { $null }
        $Type = if ($Sid -like 'S-1-12-1-*') { 'Microsoft Entra' } elseif ($MachineSid -and $Sid -like "$MachineSid-*") { 'Local' } else { 'Domain' }
        $Notes = @()
        if (-not $Account) {
            $Notes += if ($Type -eq 'Local') { 'Account deleted' } else { 'Account not found' }
        }

        # When was it really last used? (See the help at the top for why not LastUseTime.)
        $Evidence = @()
        $Load = ConvertFrom-FileTimeParts $Key.GetValue('LocalProfileLoadTimeHigh') $Key.GetValue('LocalProfileLoadTimeLow')
        $Unload = ConvertFrom-FileTimeParts $Key.GetValue('LocalProfileUnloadTimeHigh') $Key.GetValue('LocalProfileUnloadTimeLow')
        $OldLoad = ConvertFrom-FileTimeParts $Key.GetValue('ProfileLoadTimeHigh') $Key.GetValue('ProfileLoadTimeLow')
        if ($Load) { $Evidence += [PSCustomObject]@{ Time = $Load; Source = 'Windows sign-in record' } }
        if ($Unload) { $Evidence += [PSCustomObject]@{ Time = $Unload; Source = 'Windows sign-out record' } }
        if ($OldLoad) { $Evidence += [PSCustomObject]@{ Time = $OldLoad; Source = 'Windows sign-in record' } }
        if ($Logged.ContainsKey($Sid)) { $Evidence += [PSCustomObject]@{ Time = $Logged[$Sid]; Source = 'Windows sign-in history (event log)' } }
        if ($Type -eq 'Local' -and $LocalAccounts.ContainsKey($Sid)) {
            try {
                $Adsi = [ADSI]"WinNT://$env:COMPUTERNAME/$($LocalAccounts[$Sid]),user"
                $LastLogin = $Adsi.Properties['LastLogin'].Value
                if ($LastLogin -is [datetime]) { $Evidence += [PSCustomObject]@{ Time = $LastLogin; Source = 'local account sign-in' } }
            } catch { }
        }
        $Best = $Evidence | Where-Object { $_.Time -le $Now.AddDays(1) } | Sort-Object Time -Descending | Select-Object -First 1
        $HiveTime = $null
        if (-not $Best -and $FolderExists) {
            # Estimates. First, when the user last opened a file: updates don't write there.
            $Recent = Join-Path $Folder 'AppData\Roaming\Microsoft\Windows\Recent'
            $Opened = @(Get-Item -LiteralPath $Recent -Force -ErrorAction SilentlyContinue) +
                @(Get-ChildItem -LiteralPath $Recent -Force -ErrorAction SilentlyContinue) +
                @(Get-ChildItem -LiteralPath (Join-Path $Recent 'AutomaticDestinations') -Force -ErrorAction SilentlyContinue) |
                Where-Object { $_ -and $_.LastWriteTime -le $Now.AddDays(1) } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($Opened) { $Best = [PSCustomObject]@{ Time = $Opened.LastWriteTime; Source = 'estimate: last file opened' } }
            else {
                # Last resort: the settings files (checked below for "changed in every profile at once").
                $HiveTime = @('NTUSER.DAT', 'AppData\Local\Microsoft\Windows\UsrClass.dat') |
                    ForEach-Object { Get-Item -LiteralPath (Join-Path $Folder $_) -Force -ErrorAction SilentlyContinue } |
                    Where-Object { $_ } | ForEach-Object LastWriteTime | Sort-Object -Descending | Select-Object -First 1
                if ($HiveTime) { $Best = [PSCustomObject]@{ Time = $HiveTime; Source = 'estimate: user settings last saved' } }
            }
        }

        $Loaded = [bool](($Info -and $Info.Loaded) -or (Test-Path -LiteralPath "Registry::HKEY_USERS\$Sid"))
        $Protect = @()
        if ($Info -and $Info.Special) { $Protect += 'System profile' }
        if ($Loaded) { $Protect += 'In use' }
        if ($Sid -eq $MySid) { $Protect += 'You (running this tool)' }
        if ($Sid -eq $ConsoleSid -and -not $Loaded) { $Protect += 'Signed in at this computer' }
        if (-not $Info) { $Protect += 'Not listed by Windows' }
        if ($Info) {
            if ($Info.Status -band 1) { $Notes += 'Temporary profile' }
            if ($Info.Status -band 8) { $Notes += 'Corrupt' }
            if ($Info.RoamingConfigured) { $Notes += 'Roaming (removes the local copy only)' }
        }
        if (-not $FolderExists) { $Notes += 'Folder is missing' }

        $Found.Add([PSCustomObject]@{
            UserName       = if ($Account) { $Account } else { "(unknown) $Leaf" }
            AccountType    = $Type
            LastUsed       = if ($Best) { $Best.Time } else { $null }
            DaysUnused     = if ($Best) { [int][Math]::Floor(($Now - $Best.Time).TotalDays) } else { $null }
            LastUsedSource = if ($Best) { $Best.Source } else { 'unknown' }
            Folder         = $Folder
            SizeBytes      = $null
            CanDelete      = -not $Protect
            Protected      = ($Protect -join '; ')
            Notes          = ($Notes -join '; ')
            Loaded         = $Loaded
            Sid            = $Sid
            Kind           = 'Profile'
            HiveTime       = $HiveTime
        })
    }

    # Settings files that changed within minutes of each other in 3 or more profiles were changed by Windows
    # (usually an update), not by the users: that date says nothing, so it is shown as unknown.
    $Hives = @($Found | Where-Object HiveTime | Sort-Object HiveTime)
    $Bulk = New-Object 'System.Collections.Generic.HashSet[string]'
    for ($i = 0; $i -lt $Hives.Count; $i++) {
        $Near = @($Hives | Where-Object { [Math]::Abs(($_.HiveTime - $Hives[$i].HiveTime).TotalMinutes) -le 30 })
        if ($Near.Count -ge 3) { $Near | ForEach-Object { [void]$Bulk.Add($_.Sid) } }
    }
    foreach ($P in $Found) {
        if ($Bulk.Contains($P.Sid)) {
            $P.Notes = (@("Date unknown: settings of all profiles changed together on $($P.HiveTime.ToString('yyyy-MM-dd HH:mm')) (an update)") + @($P.Notes | Where-Object { $_ })) -join '; '
            $P.LastUsed = $null; $P.DaysUnused = $null; $P.LastUsedSource = 'unknown'
        }
        $P.PSObject.Properties.Remove('HiveTime')
        $P
    }
    Get-OrphanedFolder
}

# Removes one profile the way Windows does (folder and registry entry). Returns what happened.
function Remove-UserProfile([string]$Sid) {
    $Result = { param($Outcome, $Message) [PSCustomObject]@{ Sid = $Sid; Result = $Outcome; Message = $Message } }
    if ($Sid -notmatch '^S-1-(5-21|12-1)-[\d-]+$') { return (& $Result 'Failed' 'Not a user profile.') }
    try {
        $CimProfile = Get-CimInstance -ClassName Win32_UserProfile -Filter "SID='$Sid'" -ErrorAction Stop
    } catch {
        return (& $Result 'Failed' "Could not read the profile: $($_.Exception.Message)")
    }
    if (-not $CimProfile) { return (& $Result 'Failed' 'Windows no longer lists this profile.') }
    if ($CimProfile.Special) { return (& $Result 'Failed' 'This is a system profile.') }
    if ($CimProfile.Loaded) { return (& $Result 'Failed' 'In use: the user is signed in, or something is running as them.') }
    $Folder = $CimProfile.LocalPath
    try {
        Remove-CimInstance -InputObject $CimProfile -ErrorAction Stop
    } catch {
        return (& $Result 'Failed' $_.Exception.Message.Trim())
    }
    $KeyLeft = Test-Path -LiteralPath "$ProfileListKey\$Sid"
    $FolderLeft = [bool]($Folder -and (Test-Path -LiteralPath $Folder))
    if (-not $KeyLeft -and -not $FolderLeft) { return (& $Result 'Removed' 'Removed.') }
    if ($FolderLeft) { return (& $Result 'Partly removed' "Removed, but some files are still in $Folder (probably in use). Restart, then delete that folder.") }
    return (& $Result 'Partly removed' 'The folder was removed, but its registry entry remains.')
}

# What may never be treated as an orphaned folder: the folders Windows itself uses, and every folder a
# profile entry points to (including broken "SID.bak" entries and system accounts).
function Get-ProfileFolderRules {
    $ListKey = Get-Item -LiteralPath $ProfileListKey -ErrorAction Stop
    $Root = [Environment]::ExpandEnvironmentVariables("$($ListKey.GetValue('ProfilesDirectory'))")
    if (-not $Root) { $Root = Split-Path $env:PUBLIC }
    $Root = $Root.TrimEnd('\')
    $Keep = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($Name in 'Default', 'Public', 'ProgramData') {
        $Value = $ListKey.GetValue($Name)
        if ($Value) { [void]$Keep.Add([Environment]::ExpandEnvironmentVariables("$Value").TrimEnd('\')) }
    }
    foreach ($Leaf in 'Public', 'Default', 'Default User', 'All Users') { [void]$Keep.Add("$Root\$Leaf") }
    foreach ($Sub in @(Get-ChildItem -LiteralPath $ProfileListKey -ErrorAction Stop)) {
        $Value = $Sub.GetValue('ProfileImagePath')
        if ($Value) { [void]$Keep.Add([Environment]::ExpandEnvironmentVariables("$Value").TrimEnd('\')) }
    }
    if ($env:USERPROFILE) { [void]$Keep.Add($env:USERPROFILE.TrimEnd('\')) }
    return @{ Root = $Root; Keep = $Keep }
}

# True only for a real folder directly inside the profiles folder that nothing above uses.
function Test-OrphanedFolder([string]$Path, $Rules) {
    if (-not $Rules) { $Rules = Get-ProfileFolderRules }
    $Item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $Item -or -not $Item.PSIsContainer) { return $false }
    if ($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
    if (-not [string]::Equals((Split-Path $Item.FullName).TrimEnd('\'), $Rules.Root, [StringComparison]::OrdinalIgnoreCase)) { return $false }
    return -not $Rules.Keep.Contains($Item.FullName.TrimEnd('\'))
}

function Get-OrphanedFolder {
    $Rules = Get-ProfileFolderRules
    $Now = Get-Date
    foreach ($Dir in @(Get-ChildItem -LiteralPath $Rules.Root -Directory -Force -ErrorAction SilentlyContinue)) {
        if (-not (Test-OrphanedFolder $Dir.FullName $Rules)) { continue }
        # No sign-in record exists for these: use the newest of the folder and its settings files.
        $Times = @($Dir.LastWriteTime) + @(foreach ($File in 'NTUSER.DAT', 'AppData\Local\Microsoft\Windows\UsrClass.dat') {
            $Found = Get-Item -LiteralPath (Join-Path $Dir.FullName $File) -Force -ErrorAction SilentlyContinue
            if ($Found) { $Found.LastWriteTime }
        })
        $Last = $Times | Sort-Object -Descending | Select-Object -First 1
        [PSCustomObject]@{
            UserName       = "(orphaned folder) $($Dir.Name)"
            AccountType    = 'Orphaned folder'
            LastUsed       = $Last
            DaysUnused     = [int][Math]::Floor(($Now - $Last).TotalDays)
            LastUsedSource = 'estimate: folder last changed'
            Folder         = $Dir.FullName
            SizeBytes      = $null
            CanDelete      = $true
            Protected      = ''
            Notes          = 'Not linked to any profile'
            Loaded         = $false
            Sid            = "ORPHAN:$($Dir.FullName)"
            Kind           = 'Orphan'
        }
    }
}

# Deletes an orphaned folder after checking again that it still is one. "rd" removes links inside it without
# following them. Files the Administrators group cannot delete get their ownership taken first.
function Remove-OrphanedFolder([string]$Path) {
    $Id = "ORPHAN:$Path"
    if (-not (Test-OrphanedFolder $Path)) {
        return [PSCustomObject]@{ Sid = $Id; Result = 'Failed'; Message = 'It is no longer an orphaned folder (a profile now uses it, or it moved).' }
    }
    & cmd.exe /d /c "rd /s /q `"$Path`"" 2>&1 | Out-Null
    if (Test-Path -LiteralPath $Path) {
        # Some of it refused: take ownership and try again. Not with "takeown /r" or "icacls /t": both follow
        # links (junctions) and would change folders outside, even Windows' own. So, one folder at a time:
        # make Administrators its owner and give them full control of that folder only (enough to delete the
        # files in it), then:
        #   links: ownership and control of the link itself (icacls /L), then remove the link only;
        #   read-only files: control of the file, then clear read-only (deleting doesn't override it);
        #   folders: the same, one level deeper.
        $Admins = '*S-1-5-32-544'
        $Stack = New-Object System.Collections.Stack
        $Stack.Push($Path)
        while ($Stack.Count) {
            $Dir = $Stack.Pop()
            & takeown.exe /f $Dir /a 2>&1 | Out-Null
            & icacls.exe $Dir /grant "${Admins}:F" /c /q 2>&1 | Out-Null
            try { $Children = @([IO.Directory]::EnumerateFileSystemEntries($Dir)) } catch { continue }
            foreach ($Child in $Children) {
                $Attributes = try { [IO.File]::GetAttributes($Child) } catch { continue }
                if ($Attributes -band [IO.FileAttributes]::ReparsePoint) {
                    & icacls.exe $Child /setowner $Admins /L /c /q 2>&1 | Out-Null
                    & icacls.exe $Child /grant "${Admins}:F" /L /c /q 2>&1 | Out-Null
                    if ($Attributes -band [IO.FileAttributes]::Directory) { & cmd.exe /d /c "rd `"$Child`"" 2>&1 | Out-Null }
                    else { try { [IO.File]::Delete($Child) } catch { } }
                } elseif ($Attributes -band [IO.FileAttributes]::Directory) {
                    $Stack.Push($Child)
                } elseif ($Attributes -band [IO.FileAttributes]::ReadOnly) {
                    try { [IO.File]::SetAttributes($Child, 'Normal') } catch {
                        & takeown.exe /f $Child /a 2>&1 | Out-Null
                        & icacls.exe $Child /grant "${Admins}:F" /c /q 2>&1 | Out-Null
                        try { [IO.File]::SetAttributes($Child, 'Normal') } catch { }
                    }
                }
            }
        }
        & cmd.exe /d /c "rd /s /q `"$Path`"" 2>&1 | Out-Null
    }
    if (Test-Path -LiteralPath $Path) {
        return [PSCustomObject]@{ Sid = $Id; Result = 'Partly removed'; Message = "Some files in $Path could not be removed (probably in use). Restart, then try again." }
    }
    return [PSCustomObject]@{ Sid = $Id; Result = 'Removed'; Message = 'Removed.' }
}

function Remove-ProfileItem([string]$Id) {
    if ($Id -like 'ORPHAN:*') { return (Remove-OrphanedFolder $Id.Substring(7)) }
    return (Remove-UserProfile $Id)
}

function Get-DiskSpace([string]$Path) {
    $Drive = ([IO.Path]::GetPathRoot($Path)).TrimEnd('\')
    $Disk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$Drive'" -ErrorAction SilentlyContinue
    if (-not $Disk) { return $null }
    return [PSCustomObject]@{ Drive = $Drive; Free = [double]$Disk.FreeSpace; Size = [double]$Disk.Size
                              Text = '{0} {1} free of {2}' -f $Drive, (Format-Size $Disk.FreeSpace), (Format-Size $Disk.Size) }
}

# Checks whether a computer can be managed remotely, step by step, and stops at the first step that fails
# with why, and what to do about it. $Remote holds Credential and UseSSL for Invoke-Command. Each step is
# reported to $OnStep (State: ok, info, why, fix), or printed when there is none.
function Test-RemoteComputer([string]$Computer, [hashtable]$Remote = @{}, [scriptblock]$OnStep) {
    $Port = if ($Remote.UseSSL) { 5986 } else { 5985 }
    $Say = {
        param($State, $Text)
        Write-Log "  $Computer [$State] $Text"
        if ($OnStep) { & $OnStep $State $Text; return }
        $Color = @{ 'ok' = 'Green'; 'info' = 'DarkGray' }[$State]
        Write-Host ('  [{0,-4}] {1}' -f $State, $Text) -ForegroundColor $Color
    }
    $Fail = {
        param($Reason, $Fix)
        Write-Log "  $Computer cannot be used. Why: $Reason Fix: $Fix"
        if ($OnStep) { & $OnStep 'why' $Reason; & $OnStep 'fix' $Fix }
        else {
            Write-Host "  Why: $Reason" -ForegroundColor Red
            Write-Host "  Fix: $Fix" -ForegroundColor Yellow
        }
        [PSCustomObject]@{ Computer = $Computer; Ok = $false; Reason = $Reason; Fix = $Fix; AccountProblem = $AccountProblem }
    }
    if (-not $OnStep) { Write-Host ''; Write-Host "Checking $Computer..." -ForegroundColor Cyan }
    $AccountProblem = $false   # true when signing in with another account may fix it
    $UseAdmin = "Use an account that is an administrator on that computer (-Credential, or 'Use another account' in the window)."

    # 1. Can the name be found?
    $Address = $null
    $Parsed = $null
    if ([Net.IPAddress]::TryParse($Computer, [ref]$Parsed)) {
        $Address = $Parsed
        & $Say 'ok' "Using the IP address $Computer"
    } else {
        try {
            $All = @([Net.Dns]::GetHostAddresses($Computer))
            $Address = @($All | Where-Object { $_.AddressFamily -eq 'InterNetwork' }) + $All | Select-Object -First 1
        } catch { }
        if (-not $Address) {
            return (& $Fail "The name '$Computer' could not be found (DNS has no record of it)." 'Check the spelling, try its full name (for example pc01.contoso.com) or its IP address, and make sure you are on the same network or VPN.')
        }
        & $Say 'ok' "Name found: $Computer is $Address"
    }

    # 2. Ping (firewalls, on the computer or on the network in between, often block it, so on its own this
    # proves nothing)
    $Pinged = $false
    try {
        $Reply = (New-Object Net.NetworkInformation.Ping).Send($Address, 1500)
        $Pinged = $Reply.Status -eq 'Success'
    } catch { }
    if ($Pinged) { & $Say 'ok' "Answers ping ($($Reply.RoundtripTime) ms)" }
    else { & $Say 'info' 'Does not answer ping (often blocked by a firewall; only a problem if the next check fails too)' }

    # 3. Is the remote management (WinRM) port open? How it fails tells where the problem is:
    #    refused  = the computer answered "nothing here": it is reachable, but WinRM is not listening.
    #    no reply = something dropped the connection on the way: a firewall on that computer, or a network
    #               firewall, router access list (ACL), VLAN or VPN rule between the two computers.
    $PortState = 'NoReply'
    $Tcp = New-Object Net.Sockets.TcpClient
    try {
        $Attempt = $Tcp.BeginConnect($Address, $Port, $null, $null)
        if ($Attempt.AsyncWaitHandle.WaitOne(3000)) {
            try { $Tcp.EndConnect($Attempt); $PortState = 'Open' }
            catch {
                $Socket = $_.Exception.InnerException -as [Net.Sockets.SocketException]
                if (-not $Socket) { $Socket = $_.Exception -as [Net.Sockets.SocketException] }
                if ($Socket -and $Socket.SocketErrorCode -eq 'ConnectionRefused') { $PortState = 'Refused' }
                elseif ($Socket -and $Socket.SocketErrorCode -in 'NetworkUnreachable', 'HostUnreachable') { $PortState = 'Unreachable' }
            }
        }
    } catch { } finally { $Tcp.Close() }
    $NetworkFix = "If that computer is on another network, site, VLAN or VPN, a network firewall or router access list (ACL) may block it: ask the network team to allow TCP $Port from this computer ($env:COMPUTERNAME) to it. Also check the firewall on that computer allows Windows Remote Management (Group Policy or third-party security software can block it)."
    switch ($PortState) {
        'Refused' {
            return (& $Fail "It is reachable, but refused the connection on the remote management port (WinRM, TCP $Port): PowerShell remoting is not turned on there." "On that computer, in an administrator PowerShell, run: Enable-PSRemoting -Force (in a domain, a Group Policy can turn it on for all computers). If its network is set to Public, change it to Private or Domain first.")
        }
        'Unreachable' {
            return (& $Fail "There is no network route to it from here (the network said it is unreachable)." "Make sure this computer is on the right network or VPN. $NetworkFix")
        }
        'NoReply' {
            if (-not $Pinged) {
                return (& $Fail "Nothing comes back from it at all: not to ping, not on the remote management port (TCP $Port). It is turned off or asleep, not on the network, or a firewall drops everything from here." "Make sure it is on and connected (or on the VPN). $NetworkFix")
            }
            return (& $Fail "It answers ping, but connections to the remote management port (WinRM, TCP $Port) get no reply: they are dropped on the way. That is a firewall: the one on that computer, or a network firewall or access list (ACL) between the two computers." "$NetworkFix If none of that applies, turn on remoting there: Enable-PSRemoting -Force.")
        }
    }
    & $Say 'ok' "Remote management port (TCP $Port) is open"

    # 4. Does WinRM answer? (an anonymous hello, no sign-in yet)
    try {
        if ($Remote.UseSSL) { Test-WSMan -ComputerName $Computer -UseSSL -ErrorAction Stop | Out-Null } else { Test-WSMan -ComputerName $Computer -ErrorAction Stop | Out-Null }
        & $Say 'ok' 'WinRM answers'
    } catch {
        return (& $Fail "Something answers on TCP $Port, but not as WinRM: $(($_.Exception.Message -replace '\s+', ' ').Trim())" 'On that computer, run: winrm quickconfig (or restart the "Windows Remote Management" service). If it does answer locally, a proxy or a network firewall that inspects traffic may be interfering with the connection.')
    }

    # 5. Can we sign in, and as an administrator?
    try {
        $Info = Invoke-Command -ComputerName $Computer @Remote -ErrorAction Stop -ScriptBlock {
            [PSCustomObject]@{
                User      = [Security.Principal.WindowsIdentity]::GetCurrent().Name
                Admin     = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
                PSVersion = $PSVersionTable.PSVersion.Major
            }
        }
    } catch {
        $Message = ($_.Exception.Message -replace '\s+', ' ').Trim()
        $AccountProblem = $Message -notmatch 'Kerberos|0x80090322|0x8009030e|0x80090311|SPN'
        $Why = switch -Regex ($Message) {
            'TrustedHosts' {
                "This computer only signs in to computers it can verify through a domain (Kerberos). '$Computer' is in a workgroup or another domain, or was given as an IP address."
                "Use its full domain name if it has one. Otherwise, in an administrator PowerShell on this computer, run: Set-Item WSMan:\localhost\Client\TrustedHosts -Value '$Computer' -Concatenate -Force, and use an account on that computer (-Credential, or 'Use another account' in the window)."
                break
            }
            'user name or password is incorrect|logon failure|unknown user name' {
                'The user name or password was not accepted.'
                'Check the account and password, or use another account (-Credential, or ''Use another account'' in the window). For a local account on that computer, write it as COMPUTERNAME\user.'
                break
            }
            'Access is denied|AccessDenied' {
                'The account was refused: remote management needs an account that is an administrator on that computer.'
                "$UseAdmin Note: local accounts other than the built-in Administrator are blocked over the network unless that computer allows it (LocalAccountTokenFilterPolicy); a domain admin account avoids this."
                break
            }
            'Kerberos|0x80090322|0x8009030e|0x80090311|SPN' {
                "Kerberos could not verify the computer: $Message"
                "Use its real full name (not an alias), make sure both computers' clocks are within 5 minutes of each other, and that it can reach a domain controller. If it was rebuilt or renamed, it may need to rejoin the domain."
                break
            }
            default {
                "Signing in failed: $Message"
                'See: Get-Help about_Remote_Troubleshooting'
            }
        }
        return (& $Fail $Why[0] $Why[1])
    }
    if (-not $Info.Admin) {
        $AccountProblem = $true
        return (& $Fail "Signed in as $($Info.User), but that account is not an administrator on $Computer, so it cannot read or remove other people's profiles." $UseAdmin)
    }
    if ($Info.PSVersion -lt 5) {
        return (& $Fail "It has PowerShell $($Info.PSVersion), which is too old." 'Install Windows Management Framework 5.1 on that computer.')
    }
    & $Say 'ok' "Signed in as $($Info.User) (administrator), PowerShell $($Info.PSVersion)"
    return [PSCustomObject]@{ Computer = $Computer; Ok = $true; Reason = ''; Fix = ''; User = $Info.User }
}

function Write-ProfileLog($Profiles, [string]$Heading) {
    Write-Log $Heading
    foreach ($P in $Profiles) {
        Write-Log ('  {0} | {1} | last used {2} ({3}) | {4} | {5}{6}{7}' -f $P.UserName, $P.AccountType,
            $(if ($P.LastUsed) { $P.LastUsed.ToString('yyyy-MM-dd HH:mm') } else { 'unknown' }), $P.LastUsedSource, $P.Folder, $P.Sid,
            $(if ($P.Protected) { " | KEPT: $($P.Protected)" }), $(if ($P.Notes) { " | $($P.Notes)" }))
    }
}
#endregion

$GuiMode = -not $Cli -and @($PSBoundParameters.Keys | Where-Object { $_ -notin 'LogFolder', 'UseWindowsPowerShell' }).Count -eq 0

#region ============================ Console ============================
if (-not $GuiMode -and $ComputerName) {
    # Remote computers: check each one, then send this script there over PowerShell remoting and run it.
    # This computer needs no administrator rights for that; the account used must be an admin over there.
    if ($Delete -and $OlderThanDays -lt 0 -and -not $User) {
        Write-Error 'Choose which profiles to remove with -OlderThanDays and/or -User.'
        exit 2
    }
    $Remote = @{}
    if ($Credential -and $Credential -ne [System.Management.Automation.PSCredential]::Empty) { $Remote.Credential = $Credential }
    if ($UseSSL) { $Remote.UseSSL = $true }

    # Writes this script to a temporary file over there and runs it with the same options.
    # (A file, so that "exit" ends only the script and its exit code comes back.)
    $ScriptText = [IO.File]::ReadAllText($PSCommandPath)
    $RemoteBlock = {
        param($Text, $Options)
        $File = Join-Path $env:TEMP ('Windows-Profile-Cleanup-{0}.ps1' -f [guid]::NewGuid().ToString('N'))
        [IO.File]::WriteAllText($File, $Text, (New-Object Text.UTF8Encoding $true))
        try {
            try { Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force -ErrorAction Stop } catch { }
            $global:LASTEXITCODE = 0
            & $File @Options
            [PSCustomObject]@{ RemoteExitCode = $LASTEXITCODE }
        } finally {
            Remove-Item -LiteralPath $File -Force -ErrorAction SilentlyContinue
        }
    }
    function Invoke-RemoteCleanup([string]$Computer, [hashtable]$Options) {
        Write-Host ''
        Write-Host "==================== $Computer ====================" -ForegroundColor Cyan
        try {
            $Output = @(Invoke-Command -ComputerName $Computer @Remote -ScriptBlock $RemoteBlock -ArgumentList $ScriptText, $Options -ErrorAction Stop)
        } catch {
            Write-Host "Could not run on ${Computer}: $(($_.Exception.Message -replace '\s+', ' ').Trim())" -ForegroundColor Red
            Write-Log "$Computer failed to run: $($_.Exception.Message)"
            return 3
        }
        $Code = ($Output | Where-Object { $_.PSObject.Properties['RemoteExitCode'] } | Select-Object -Last 1).RemoteExitCode
        $script:RemoteObjects += @($Output | Where-Object { -not $_.PSObject.Properties['RemoteExitCode'] })
        Write-Log "$Computer finished with exit code $Code."
        return [int]$Code
    }

    Write-Log "Windows Profile Cleanup $ScriptVersion (remote) started by $([Security.Principal.WindowsIdentity]::GetCurrent().Name) on $env:COMPUTERNAME for: $($ComputerName -join ', ')"
    $Checks = @(foreach ($Computer in $ComputerName) { Test-RemoteComputer $Computer $Remote })
    $Ready = @($Checks | Where-Object Ok | ForEach-Object Computer)
    if ($TestConnection -or -not $Ready) {
        Write-Host ''
        Write-Host "$($Ready.Count) of $($ComputerName.Count) computer(s) can be managed remotely." -ForegroundColor $(if ($Ready.Count -eq $ComputerName.Count) { 'Green' } else { 'Yellow' })
        exit $(if ($Ready.Count -eq $ComputerName.Count) { 0 } else { 3 })
    }

    # The same options over there, in the console, minus the ones that only mean something here.
    $Options = @{ Cli = $true }
    foreach ($Name in $PSBoundParameters.Keys) {
        if ($Name -in 'ComputerName', 'Credential', 'TestConnection', 'UseSSL', 'LogFolder', 'Cli', 'UseWindowsPowerShell') { continue }
        $Value = $PSBoundParameters[$Name]
        if ($Value -is [switch]) { $Value = $Value.IsPresent }
        $Options[$Name] = $Value
    }
    if ($User) { $Options.User = $User }
    if ($Exclude) { $Options.Exclude = $Exclude }
    $script:RemoteObjects = @()

    # Nobody can answer a question over there: preview everywhere first, then ask once here.
    if ($Delete -and -not $Force) {
        if (-not [Environment]::UserInteractive -or [Console]::IsInputRedirected) {
            Write-Error 'Add -Force to remove profiles without being asked (nobody is here to confirm).'
            exit 2
        }
        $Preview = $Options.Clone(); $Preview.Remove('Delete'); $Preview.Remove('PassThru')
        foreach ($Computer in $Ready) { [void](Invoke-RemoteCleanup $Computer $Preview) }
        Write-Host ''
        Write-Host "This permanently removes the profiles marked [x] above on $($Ready.Count) computer(s). The user accounts are not deleted." -ForegroundColor Yellow
        if ((Read-Host 'Type DELETE to continue') -cne 'DELETE') { Write-Host 'Cancelled. Nothing was removed.'; Write-Log 'Cancelled at the confirmation.'; exit 0 }
        $Options.Force = $true
    }

    $Results = foreach ($Computer in $Ready) { [PSCustomObject]@{ Computer = $Computer; ExitCode = (Invoke-RemoteCleanup $Computer $Options) } }
    Write-Host ''
    Write-Host 'Summary' -ForegroundColor Cyan
    $Meaning = @{ 0 = 'done'; 1 = 'some profiles could not be fully removed'; 2 = 'invalid options'; 3 = 'could not run there' }
    foreach ($Check in $Checks | Where-Object { -not $_.Ok }) { Write-Host "  $($Check.Computer): not reachable - $($Check.Reason)" -ForegroundColor Red }
    foreach ($R in $Results) {
        Write-Host "  $($R.Computer): $($Meaning[$R.ExitCode])" -ForegroundColor $(if ($R.ExitCode -eq 0) { 'Green' } else { 'Yellow' })
    }
    Write-Host "Each computer keeps its own log in %ProgramData%\Windows-Fix-Up\Profile-Cleanup. This computer's log: $script:LogFile"
    if ($PassThru) { $script:RemoteObjects }
    $Worst = @($Results | ForEach-Object ExitCode) + @(if ($Checks | Where-Object { -not $_.Ok }) { 3 }) | Sort-Object -Descending | Select-Object -First 1
    exit [int]$Worst
}

if (-not $GuiMode) {
    if (-not $IsAdmin) {
        # Reopen as administrator with the same options, in a window that stays open to show the result.
        $Call = "& '$($PSCommandPath -replace "'", "''")'"
        foreach ($Name in $PSBoundParameters.Keys) {
            $Value = $PSBoundParameters[$Name]
            if ($Value -is [switch]) { if ($Value) { $Call += " -$Name" } }
            elseif ($Value -is [array]) { $Call += " -$Name " + (($Value | ForEach-Object { "'$("$_" -replace "'", "''")'" }) -join ',') }
            else { $Call += " -$Name '$("$Value" -replace "'", "''")'" }
        }
        $Encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($Call))
        try {
            Start-Process -FilePath $CurrentExe -Verb RunAs -ArgumentList '-NoProfile', '-NoExit', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $Encoded -ErrorAction Stop
            Write-Host 'Opened an administrator window to continue.'
        } catch {
            Write-Error 'Windows Profile Cleanup needs administrator rights. Run it from an elevated PowerShell.'
            exit 1
        }
        exit
    }
    if ($Delete -and $OlderThanDays -lt 0 -and -not $User) {
        Write-Error 'Choose which profiles to remove with -OlderThanDays and/or -User.'
        exit 2
    }

    Write-Log "Windows Profile Cleanup $ScriptVersion started by $([Security.Principal.WindowsIdentity]::GetCurrent().Name) on $env:COMPUTERNAME. Options: $(($PSBoundParameters.Keys | ForEach-Object { '-' + $_ }) -join ' ')"
    $Profiles = @(Get-ProfileList | Sort-Object @{ Expression = { if ($null -ne $_.DaysUnused) { $_.DaysUnused } else { [int]::MaxValue } }; Descending = $true }, UserName)
    if ($IncludeSize) {
        $i = 0
        foreach ($P in $Profiles) {
            $i++
            Write-Progress -Activity 'Measuring profile sizes' -Status $P.UserName -PercentComplete (100 * $i / $Profiles.Count)
            $P.SizeBytes = Get-FolderSize $P.Folder
        }
        Write-Progress -Activity 'Measuring profile sizes' -Completed
    }
    foreach ($P in $Profiles) {
        if ($Exclude -and (Test-ProfileMatch $P $Exclude)) {
            $P.CanDelete = $false
            $P.Protected = (@($P.Protected, 'Excluded') | Where-Object { $_ }) -join '; '
        }
    }
    Write-ProfileLog $Profiles "Profiles on this computer ($($Profiles.Count)):"
    $ProfileRoot = (Get-ProfileFolderRules).Root
    $DiskBefore = Get-DiskSpace $ProfileRoot
    if ($DiskBefore) { Write-Log "Disk before: $($DiskBefore.Text)" }

    $Selecting = $OlderThanDays -ge 0 -or $User
    $Selected = @(if ($Selecting) {
        $Profiles | Where-Object {
            $_.CanDelete -and ($_.Kind -ne 'Orphan' -or $IncludeOrphanedFolders) -and
            ($OlderThanDays -lt 0 -or ($null -ne $_.DaysUnused -and $_.DaysUnused -ge $OlderThanDays)) -and
            (-not $User -or (Test-ProfileMatch $_ $User))
        }
    })

    if ($PassThru) {
        $Profiles | ForEach-Object { $_ | Add-Member -NotePropertyName Selected -NotePropertyValue ($Selected -contains $_) -PassThru }
    } else {
        Write-Host ''
        Write-Host "User profiles on $env:COMPUTERNAME ($($Profiles.Count))$(if ($DiskBefore) { "   |   Disk $($DiskBefore.Text)" })" -ForegroundColor Cyan
        $Format = '  {0,-3} {1,-34} {2,-16} {3,-17} {4,6}  {5,-34}' + $(if ($IncludeSize) { ' {6,9}' } else { '' }) + '  {7}'
        Write-Host ($Format -f '', 'User', 'Account', 'Last used', 'Days', 'How it is known', 'Size', 'Notes')
        foreach ($P in $Profiles) {
            $Mark = if ($Selected -contains $P) { '[x]' } elseif (-not $P.CanDelete) { ' - ' } else { '[ ]' }
            $Extra = (@($P.Protected, $P.Notes) | Where-Object { $_ }) -join '; '
            $Color = if ($Selected -contains $P) { 'Yellow' } elseif (-not $P.CanDelete) { 'DarkGray' } else { 'Gray' }
            Write-Host ($Format -f $Mark, $P.UserName, $P.AccountType,
                $(if ($P.LastUsed) { $P.LastUsed.ToString('yyyy-MM-dd HH:mm') } else { 'unknown' }),
                $(if ($null -ne $P.DaysUnused) { $P.DaysUnused } else { '' }), $P.LastUsedSource, (Format-Size $P.SizeBytes), $Extra) -ForegroundColor $Color
        }
        Write-Host ''
        Write-Host '  [x] selected   [ ] can be removed   -  kept (in use, system, or excluded)' -ForegroundColor DarkGray
        if (-not $IncludeOrphanedFolders -and ($Profiles | Where-Object Kind -eq 'Orphan')) {
            Write-Host '  Orphaned folders are only selected with -IncludeOrphanedFolders.' -ForegroundColor DarkGray
        }
    }

    if (-not $Selecting) { Write-Log 'Listed only.'; exit 0 }
    $SizeNote = if ($IncludeSize) { " ($(Format-Size (($Selected | Measure-Object SizeBytes -Sum).Sum)))" } else { '' }
    if (-not $Selected) {
        Write-Host 'No profiles match. Nothing to remove.' -ForegroundColor Green
        Write-Log 'No profiles matched.'
        exit 0
    }
    if (-not $Delete) {
        Write-Host "$($Selected.Count) profile(s) would be removed$SizeNote. Add -Delete to remove them." -ForegroundColor Yellow
        Write-ProfileLog $Selected 'Would remove (no -Delete):'
        exit 0
    }
    if (-not $Force) {
        if (-not [Environment]::UserInteractive -or [Console]::IsInputRedirected) {
            Write-Error 'Add -Force to remove profiles without being asked (nobody is here to confirm).'
            exit 2
        }
        Write-Host "This permanently removes $($Selected.Count) profile(s)$SizeNote from this computer: their documents, desktop," -ForegroundColor Yellow
        Write-Host 'downloads, settings and app data. The user accounts are not deleted.' -ForegroundColor Yellow
        if ((Read-Host 'Type DELETE to continue') -cne 'DELETE') { Write-Host 'Cancelled. Nothing was removed.'; Write-Log 'Cancelled at the confirmation.'; exit 0 }
    }

    $Failed = 0
    foreach ($P in $Selected) {
        Write-Host "Removing $($P.UserName) ($($P.Folder))... " -NoNewline
        $R = Remove-ProfileItem $P.Sid
        $Color = switch ($R.Result) { 'Removed' { 'Green' } 'Failed' { 'Red' } default { 'Yellow' } }
        Write-Host $R.Message -ForegroundColor $Color
        Write-Log "Remove $($P.UserName) [$($P.Sid)] $($P.Folder): $($R.Result).$(if ($R.Message -ne 'Removed.') { ' ' + $R.Message })"
        if ($R.Result -ne 'Removed') { $Failed++ }
    }
    Write-Host ''
    Write-Host "Done: $($Selected.Count - $Failed) removed, $Failed with problems." -ForegroundColor Cyan
    $DiskAfter = Get-DiskSpace $ProfileRoot
    if ($DiskBefore -and $DiskAfter) {
        $Freed = [Math]::Max(0, $DiskAfter.Free - $DiskBefore.Free)
        Write-Host "Space freed: $(Format-Size $Freed)   (disk $($DiskBefore.Drive) went from $(Format-Size $DiskBefore.Free) to $(Format-Size $DiskAfter.Free) free)" -ForegroundColor Cyan
        Write-Log "Disk after: $($DiskAfter.Text). Freed $(Format-Size $Freed)."
    }
    Write-Host "Log: $script:LogFile"
    exit $(if ($Failed) { 1 } else { 0 })
}
#endregion

#region ============================ GUI ============================
$WinPowerShellExe = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
# PowerShell 7 or newer if it is installed, otherwise Windows PowerShell 5.1.
function Get-PreferredPowerShell {
    if ($UseWindowsPowerShell) { return $WinPowerShellExe }
    $Candidates = @()
    foreach ($Root in @(${env:ProgramW6432}, $env:ProgramFiles)) {
        if ($Root) { $Candidates += Join-Path $Root 'PowerShell\7\pwsh.exe' }
    }
    $OnPath = Get-Command -Name pwsh.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($OnPath) { $Candidates += $OnPath.Source }
    foreach ($Path in $Candidates) {
        if (-not (Test-Path -LiteralPath $Path)) { continue }
        # Store installs are app-execution aliases with no version info; the Store only ships 7 and newer.
        if ($Path -like '*\WindowsApps\*') { return $Path }
        try { if ((Get-Item -LiteralPath $Path).VersionInfo.FileMajorPart -ge 7) { return $Path } } catch { }
    }
    return $WinPowerShellExe
}
function Start-Relaunch([string]$Exe, [switch]$Elevate, [switch]$ForceWindowsPowerShell) {
    $RelaunchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
    # Passed on, so Windows PowerShell does not hand back to PowerShell 7 (which could loop).
    if ($UseWindowsPowerShell -or $ForceWindowsPowerShell) { $RelaunchArgs += '-UseWindowsPowerShell' }
    if ($LogFolderGiven) { $RelaunchArgs += '-LogFolder', "`"$LogFolder`"" }
    $StartArgs = @{ FilePath = $Exe; ArgumentList = $RelaunchArgs; WindowStyle = 'Hidden'; ErrorAction = 'Stop' }
    if ($Elevate) { $StartArgs.Verb = 'RunAs' }
    Start-Process @StartArgs
}

# WPF; if this PowerShell 7 cannot load it, use Windows PowerShell 5.1.
try {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase -ErrorAction Stop
} catch {
    Write-Log "PowerShell $($PSVersionTable.PSVersion) could not load the window (WPF): $($_.Exception.Message)"
    if ($IsPwsh -and $PSCommandPath) { try { Start-Relaunch -Exe $WinPowerShellExe -ForceWindowsPowerShell } catch { } }
    exit 1
}
function Show-Message([string]$Text, [string]$Buttons = 'OK', [string]$Icon = 'Information') {
    return [System.Windows.MessageBox]::Show($Text, 'Windows Profile Cleanup', $Buttons, $Icon)
}

# The icon for the title bar and taskbar (instead of PowerShell's): a glyph on a rounded gradient square, drawn
# here so no image file is needed. The glyph is centered by its outline, so it sits exactly in the middle.
function New-AppIcon {
    param(
        [string]$Glyph = [string][char]0xE716,
        [string]$FontName = 'Segoe MDL2 Assets',
        [string[]]$Colors = @('#0B3A82', '#0067C0', '#1A9BE8')
    )
    try {
        $Size = 64
        $Background = New-Object System.Windows.Media.LinearGradientBrush
        $Background.StartPoint = New-Object System.Windows.Point 0, 0
        $Background.EndPoint = New-Object System.Windows.Point 1, 1
        for ($i = 0; $i -lt $Colors.Count; $i++) {
            $Background.GradientStops.Add((New-Object System.Windows.Media.GradientStop ([System.Windows.Media.ColorConverter]::ConvertFromString($Colors[$i])), ($i / [Math]::Max(1, $Colors.Count - 1))))
        }
        $Text = New-Object System.Windows.Media.FormattedText ($Glyph, [Globalization.CultureInfo]::InvariantCulture, [System.Windows.FlowDirection]::LeftToRight,
            (New-Object System.Windows.Media.Typeface $FontName), 38, [System.Windows.Media.Brushes]::White, 1.0)
        $Shape = $Text.BuildGeometry((New-Object System.Windows.Point 0, 0))
        $Bounds = $Shape.Bounds
        $Shape.Transform = New-Object System.Windows.Media.TranslateTransform ((($Size - $Bounds.Width) / 2) - $Bounds.X), ((($Size - $Bounds.Height) / 2) - $Bounds.Y)
        $Visual = New-Object System.Windows.Media.DrawingVisual
        $Context = $Visual.RenderOpen()
        $Context.DrawRoundedRectangle($Background, $null, (New-Object System.Windows.Rect 0, 0, $Size, $Size), 14, 14)
        $Context.DrawGeometry([System.Windows.Media.Brushes]::White, $null, $Shape)
        $Context.Close()
        $Bitmap = New-Object System.Windows.Media.Imaging.RenderTargetBitmap $Size, $Size, 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32)
        $Bitmap.Render($Visual)
        $Bitmap.Freeze()
        return $Bitmap
    } catch {
        return $null # Keep the default icon rather than fail
    }
}

# STA (for WPF), and the right PowerShell: 7 when it is installed (also when the .ps1 was opened directly,
# which starts Windows PowerShell 5.1), unless -UseWindowsPowerShell. Administrator rights are NOT asked for
# here: other computers don't need them on this one, and this computer asks only when you choose to
# (Restart as administrator). If it was started as administrator, it stays that way.
$IsSta = [Threading.Thread]::CurrentThread.ApartmentState -eq 'STA'
$Preferred = Get-PreferredPowerShell
$IsRightEngine = [string]::Equals($Preferred, $CurrentExe, [StringComparison]::OrdinalIgnoreCase) -or
    ($IsPwsh -and -not $UseWindowsPowerShell -and $Preferred -ne $WinPowerShellExe)
if (-not $IsSta -or -not $IsRightEngine) {
    if (-not $PSCommandPath) { Show-Message 'Please start this tool with Run-Windows-Profile-Cleanup.bat.' -Icon Warning | Out-Null; exit 1 }
    $Target = if ($IsRightEngine) { $CurrentExe } else { $Preferred }
    try { Start-Relaunch -Exe $Target }
    catch { Show-Message "Windows Profile Cleanup could not start: $($_.Exception.Message)" -Icon Error | Out-Null }
    exit
}

# Hide our own console window (never one the user started us from).
Add-Type -Namespace ProfileCleanupGui -Name Native -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("kernel32.dll")] public static extern uint GetConsoleProcessList(uint[] processList, uint processCount);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);
'@
# Our own app ID, so the taskbar shows this window's icon instead of PowerShell's.
try { [void][ProfileCleanupGui.Native]::SetCurrentProcessExplicitAppUserModelID('WindowsFixUp.ProfileCleanup') } catch { }
$ConsoleHandle = [ProfileCleanupGui.Native]::GetConsoleWindow()
if ($ConsoleHandle -ne [IntPtr]::Zero) {
    $ConsoleProcs = New-Object 'uint32[]' 4
    if ([ProfileCleanupGui.Native]::GetConsoleProcessList($ConsoleProcs, 4) -le 1) { [void][ProfileCleanupGui.Native]::ShowWindow($ConsoleHandle, 0) }
}

# One row of the table. Notifies the table when a value changes (selection, size, status).
if (-not ('ProfileCleanupGui.ProfileRow' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
namespace ProfileCleanupGui {
    public class ProfileRow : INotifyPropertyChanged {
        public event PropertyChangedEventHandler PropertyChanged;
        private void Changed(string name) { PropertyChangedEventHandler h = PropertyChanged; if (h != null) h(this, new PropertyChangedEventArgs(name)); }
        private bool selected; private long? sizeBytes; private string sizeText = "measuring..."; private string status = "";
        public bool Selected { get { return selected; } set { if (selected != value) { selected = value; Changed("Selected"); } } }
        public long? SizeBytes { get { return sizeBytes; } set { sizeBytes = value; Changed("SizeBytes"); } }
        public string SizeText { get { return sizeText; } set { sizeText = value; Changed("SizeText"); } }
        public string Status { get { return status; } set { status = value; Changed("Status"); } }
        public bool CanDelete { get; set; }
        public string Sid { get; set; }
        public string UserName { get; set; }
        public string AccountType { get; set; }
        public DateTime? LastUsed { get; set; }
        public string LastUsedText { get; set; }
        public int? DaysUnused { get; set; }
        public string Source { get; set; }
        public string Folder { get; set; }
    }
}
'@
}

[xml]$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Profile Cleanup" Width="1180" Height="820" MinWidth="900" MinHeight="520"
        WindowStartupLocation="CenterScreen" Background="#F1F4F8"
        FontFamily="Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="14,7"/>
      <Setter Property="Margin" Value="8,0,0,0"/>
      <Setter Property="MinWidth" Value="90"/>
      <Setter Property="Background" Value="White"/>
      <Setter Property="Foreground" Value="#1F2328"/>
      <Setter Property="BorderBrush" Value="#C9CED6"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Opacity" Value="0.88"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="Bd" Property="Opacity" Value="0.72"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Bd" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Danger" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#C42B1C"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="BorderBrush" Value="#A32417"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Padding" Value="22,8"/>
    </Style>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="White"/>
      <Setter Property="BorderBrush" Value="#E1E5EB"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="10"/>
      <Setter Property="Padding" Value="18,14"/>
    </Style>
    <Style TargetType="DataGridColumnHeader">
      <Setter Property="Background" Value="White"/>
      <Setter Property="Foreground" Value="#5F6670"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Padding" Value="8,6"/>
      <Setter Property="BorderBrush" Value="#E1E5EB"/>
      <Setter Property="BorderThickness" Value="0,0,0,1"/>
    </Style>
    <Style TargetType="DataGridCell">
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Padding" Value="8,6"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="DataGridCell">
            <Border Padding="{TemplateBinding Padding}" Background="{TemplateBinding Background}">
              <ContentPresenter VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="IsSelected" Value="True">
          <Setter Property="Background" Value="#E8F1FB"/>
          <Setter Property="Foreground" Value="#1F2328"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <!-- One line per cell; the full text shows when you point at it -->
    <Style x:Key="Cell" TargetType="TextBlock">
      <Setter Property="TextTrimming" Value="CharacterEllipsis"/>
      <Setter Property="ToolTip" Value="{Binding Text, RelativeSource={RelativeSource Self}}"/>
      <Setter Property="ToolTipService.ShowOnDisabled" Value="True"/>
    </Style>
    <Style TargetType="DataGridRow">
      <Style.Triggers>
        <DataTrigger Binding="{Binding CanDelete}" Value="False"><Setter Property="Foreground" Value="#8A9099"/></DataTrigger>
        <DataTrigger Binding="{Binding Selected}" Value="True"><Setter Property="Background" Value="#FFF4E5"/></DataTrigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <Border Grid.Row="0" Padding="24,18">
      <Border.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
          <GradientStop Color="#0B3A82" Offset="0"/>
          <GradientStop Color="#0067C0" Offset="0.55"/>
          <GradientStop Color="#1A9BE8" Offset="1"/>
        </LinearGradientBrush>
      </Border.Background>
      <DockPanel>
        <Border DockPanel.Dock="Left" Width="52" Height="52" CornerRadius="12" Background="#26FFFFFF" Margin="0,0,16,0">
          <TextBlock Text="&#xE716;" FontFamily="Segoe MDL2 Assets" FontSize="26" Foreground="White" Margin="0,2,0,0"
                     HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <!-- The version, GitHub link and engine badge share the title's line, so the subtitle below gets the full width. -->
        <Grid VerticalAlignment="Center">
          <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <TextBlock Grid.Row="0" Grid.Column="0" Text="Windows Profile Cleanup" FontSize="26" FontWeight="SemiBold" Foreground="White"/>
          <StackPanel Grid.Row="0" Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0">
            <TextBlock VerticalAlignment="Center" Margin="0,0,12,0" FontSize="12"><Run x:Name="VersionRun" Foreground="#DCEBFA"/><Hyperlink x:Name="RepoLink" NavigateUri="https://github.com/bryceforsm/Windows-Fix-Up/tree/main/Additional/Windows-Profile-Cleanup" Foreground="#DCEBFA" ToolTip="Open Windows Profile Cleanup on GitHub">GitHub</Hyperlink></TextBlock>
            <Border VerticalAlignment="Center" CornerRadius="10" Background="#26FFFFFF" Padding="10,3">
            <TextBlock x:Name="EngineBadge" Foreground="White" FontSize="11"/>
          </Border>
          </StackPanel>
          <TextBlock Grid.Row="1" Grid.ColumnSpan="2" Text="Finds user profiles that have not been used in a while and removes the ones you choose." Foreground="#DCEBFA" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
        </Grid>
      </DockPanel>
    </Border>

    <Grid Grid.Row="1" Margin="20,16,20,0">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
      </Grid.RowDefinitions>
      <Border Grid.Row="0" Style="{StaticResource Card}" Margin="0,0,0,12" Padding="18,10">
        <DockPanel>
          <StackPanel Orientation="Horizontal" DockPanel.Dock="Left">
            <TextBlock Text="Computer" FontWeight="SemiBold" VerticalAlignment="Center"/>
            <TextBox x:Name="ComputerBox" Width="230" Margin="10,0,0,0" Padding="4,4" VerticalAlignment="Center"
                     ToolTip="Empty for this computer. Otherwise a computer name or IP address, then Connect."/>
            <Button x:Name="ConnectButton" Content="Connect"/>
            <Button x:Name="AccountButton" Content="Use another account..."/>
            <Button x:Name="LocalButton" Content="This computer"/>
            <Button x:Name="AdminButton" Content="Restart as administrator" Visibility="Collapsed"
                    ToolTip="Removing profiles on this computer, and measuring other people's folders, needs administrator rights."/>
          </StackPanel>
          <!-- Last, so it gets the space left over and is shortened first -->
          <TextBlock x:Name="TargetText" VerticalAlignment="Center" HorizontalAlignment="Right" TextAlignment="Right" Foreground="#5F6670" FontSize="12"
                     TextTrimming="CharacterEllipsis" Margin="12,0,0,0" ToolTip="{Binding Text, RelativeSource={RelativeSource Self}}"/>
        </DockPanel>
      </Border>
      <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0,0,0,12">
        <DockPanel>
          <StackPanel DockPanel.Dock="Right" VerticalAlignment="Center">
            <TextBlock x:Name="DiskText" Foreground="#5F6670" FontSize="12" HorizontalAlignment="Right" Margin="0,0,0,4"/>
            <TextBlock x:Name="SummaryText" FontSize="14" FontWeight="SemiBold" HorizontalAlignment="Right"/>
            <TextBlock x:Name="SizeNote" Foreground="#6B7280" FontSize="12" HorizontalAlignment="Right" Margin="0,2,0,0"/>
          </StackPanel>
          <StackPanel>
            <StackPanel Orientation="Horizontal">
              <TextBlock Text="Select profiles not used for" VerticalAlignment="Center"/>
              <TextBox x:Name="DaysBox" Text="14" Width="48" Margin="8,0,6,0" Padding="4,3" VerticalAlignment="Center" HorizontalContentAlignment="Center"/>
              <TextBlock Text="days or more" VerticalAlignment="Center"/>
              <Button x:Name="SelectOldButton" Content="Select old profiles" Margin="14,0,0,0"/>
              <Button x:Name="SelectNoneButton" Content="Select none"/>
              <Button x:Name="RefreshButton" Content="Refresh"/>
            </StackPanel>
            <CheckBox x:Name="IncludeOrphansBox" Margin="0,10,0,0" Cursor="Hand"
                      Content="Also select orphaned folders (folders in the Users folder that no profile points to; their date is only an estimate)"/>
            <TextBlock TextWrapping="Wrap" Foreground="#6B7280" FontSize="12" Margin="0,10,0,0"
                       Text="Last used comes from Windows' own record of when each profile was signed in and out, not the profile's 'last used' date (backups, antivirus scans and updates change that one). Profiles that are in use, system profiles and your own are never removed, nor are Public, Default and the folders Windows links to. User accounts are not deleted."/>
          </StackPanel>
        </DockPanel>
      </Border>
      <Border Grid.Row="2" Style="{StaticResource Card}" Padding="4">
        <Grid>
        <DataGrid x:Name="Grid" AutoGenerateColumns="False" CanUserAddRows="False" CanUserDeleteRows="False"
                  HeadersVisibility="Column" GridLinesVisibility="Horizontal" HorizontalGridLinesBrush="#EEF0F3"
                  BorderThickness="0" Background="White" RowBackground="White" SelectionMode="Single"
                  SelectionUnit="FullRow" RowHeaderWidth="0">
          <DataGrid.Columns>
            <DataGridTemplateColumn Header="" Width="40" SortMemberPath="Selected">
              <DataGridTemplateColumn.CellTemplate>
                <DataTemplate>
                  <CheckBox IsChecked="{Binding Selected, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}"
                            IsEnabled="{Binding CanDelete}" HorizontalAlignment="Center" VerticalAlignment="Center" Cursor="Hand"/>
                </DataTemplate>
              </DataGridTemplateColumn.CellTemplate>
            </DataGridTemplateColumn>
            <DataGridTextColumn Header="User" Binding="{Binding UserName}" IsReadOnly="True" Width="220" ElementStyle="{StaticResource Cell}"/>
            <DataGridTextColumn Header="Account" Binding="{Binding AccountType}" IsReadOnly="True" Width="120" ElementStyle="{StaticResource Cell}"/>
            <DataGridTextColumn Header="Last used" Binding="{Binding LastUsedText}" SortMemberPath="LastUsed" IsReadOnly="True" Width="125"/>
            <DataGridTextColumn Header="Days" Binding="{Binding DaysUnused}" IsReadOnly="True" Width="55"/>
            <DataGridTextColumn Header="Size" Binding="{Binding SizeText}" SortMemberPath="SizeBytes" IsReadOnly="True" Width="85"/>
            <DataGridTextColumn Header="How it is known" Binding="{Binding Source}" IsReadOnly="True" Width="200" ElementStyle="{StaticResource Cell}"/>
            <DataGridTextColumn Header="Folder" Binding="{Binding Folder}" IsReadOnly="True" Width="*" MinWidth="120" ElementStyle="{StaticResource Cell}"/>
            <DataGridTextColumn Header="Notes" Binding="{Binding Status}" IsReadOnly="True" Width="*" MinWidth="150" ElementStyle="{StaticResource Cell}"/>
          </DataGrid.Columns>
        </DataGrid>
        <ScrollViewer x:Name="ConnectPanel" Visibility="Collapsed" Background="White" VerticalScrollBarVisibility="Auto">
          <StackPanel Margin="22,16">
            <TextBlock x:Name="ConnectTitle" FontSize="16" FontWeight="SemiBold" Margin="0,0,0,10"/>
            <StackPanel x:Name="ConnectSteps"/>
            <TextBlock x:Name="ConnectWhy" TextWrapping="Wrap" Foreground="#B42318" FontWeight="SemiBold" Margin="0,14,0,0" Visibility="Collapsed"/>
            <TextBlock x:Name="ConnectFix" TextWrapping="Wrap" Margin="0,8,0,0" Visibility="Collapsed"/>
            <Button x:Name="RetryAccountButton" Content="Try another account..." HorizontalAlignment="Left" Margin="0,14,0,0" Visibility="Collapsed"/>
          </StackPanel>
        </ScrollViewer>
        </Grid>
      </Border>
    </Grid>

    <DockPanel Grid.Row="2" Margin="20,12,20,18" LastChildFill="True">
      <Button x:Name="OpenLogButton" DockPanel.Dock="Left" Content="Open log" Margin="0"/>
      <Button x:Name="DeleteButton" DockPanel.Dock="Right" Style="{StaticResource Danger}" Content="Remove selected profiles" IsEnabled="False"/>
      <StackPanel VerticalAlignment="Center" Margin="16,0,8,0">
        <TextBlock x:Name="StatusText" Foreground="#5F6670" TextTrimming="CharacterEllipsis"/>
        <ProgressBar x:Name="Progress" Height="6" Margin="0,6,0,0" Foreground="#C42B1C" Visibility="Collapsed"/>
      </StackPanel>
    </DockPanel>
  </Grid>
</Window>
'@
$Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $Xaml))
$Window.Icon = New-AppIcon
$Ui = @{}
$Xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object { $Ui[$_.Name] = $Window.FindName($_.Name) }
$Ui.EngineBadge.Text = if ($IsPwsh) { "PowerShell $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)" } else { 'Windows PowerShell 5.1' }
$Ui.VersionRun.Text = "Version $ScriptVersion  $([char]0x2022)  "
# Opened through Explorer so the browser runs as the signed-in user, not as administrator.
$Ui.RepoLink.Add_RequestNavigate({ param($LinkSender, $E) Start-Process -FilePath 'explorer.exe' -ArgumentList $E.Uri.AbsoluteUri; $E.Handled = $true })

$Rows = New-Object 'System.Collections.ObjectModel.ObservableCollection[ProfileCleanupGui.ProfileRow]'
$Ui.Grid.ItemsSource = $Rows
$script:Job = $null
$script:JobKind = ''
$script:Phase = 'Idle'          # Connecting, Loading, Removing or Idle
$script:RemoteCredential = $null      # another account for remote computers, or $null for your own
$script:Listed = @()
$script:JobError = $null
$script:Note = ''
# Shared with the background work: which computer ('' = this one), how to connect, and what comes back.
$script:Work = [hashtable]::Synchronized(@{ Computer = ''; User = $null; Remote = @{}; Code = ''; Events = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]') })

# The functions that do the work, as text, sent to a remote computer with each request. Over there, the
# log goes to that computer's own log folder.
$WorkFunctions = 'Write-Log', 'Format-Size', 'ConvertFrom-FileTimeParts', 'Get-FolderSize', 'Get-ProfileList', 'Remove-UserProfile',
    'Get-ProfileFolderRules', 'Test-OrphanedFolder', 'Get-OrphanedFolder', 'Remove-OrphanedFolder', 'Remove-ProfileItem', 'Get-DiskSpace'
$script:Work.Code = (@(
    "`$ProfileListKey = '$ProfileListKey'"
    "`$script:LogFile = Join-Path `$env:ProgramData ('Windows-Fix-Up\Profile-Cleanup\Profile-Cleanup_{0:yyyy-MM-dd_HH-mm-ss}.log' -f (Get-Date))"
) + @($WorkFunctions | ForEach-Object { "function $_ {$((Get-Command $_).Definition)}" })) -join "`n"

# Runs a piece of work ($Body, with $Arguments) on the chosen computer: here, or over PowerShell remoting.
# Results stream back as they are produced.
$InvokeOnTarget = @'
function Invoke-OnTarget([string]$Body, [object[]]$Arguments = @()) {
    if (-not $Work.Computer) { & ([scriptblock]::Create($Body)) @Arguments; return }
    $Remote = $Work.Remote
    Invoke-Command -ComputerName $Work.Computer @Remote -ErrorAction Stop -ArgumentList $Work.Code, $Body, $Arguments -ScriptBlock {
        param($Code, $Body, $Arguments)
        . ([scriptblock]::Create($Code))
        $Arguments = @($Arguments)
        & ([scriptblock]::Create($Body)) @Arguments
    }
}
'@

# The work itself. Everything comes back as flat objects with a Type (remoting keeps only one level).
$LoadBody = @'
param([bool]$MeasureAll)
$Rules = Get-ProfileFolderRules
$Disk = Get-DiskSpace $Rules.Root
if ($Disk) { [PSCustomObject]@{ Type = 'Disk'; Drive = $Disk.Drive; Free = $Disk.Free; Size = $Disk.Size; Text = $Disk.Text } }
$Profiles = @(Get-ProfileList)
foreach ($P in $Profiles) { $P | Add-Member -NotePropertyName Type -NotePropertyValue 'Profile' -PassThru }
[PSCustomObject]@{ Type = 'Listed'; Count = $Profiles.Count; Computer = $env:COMPUTERNAME }
# Without administrator rights, other people's folders can't be read: no size rather than a wrong one.
$Mine = $env:USERPROFILE
foreach ($P in $Profiles) {
    $Size = if ($MeasureAll -or ($Mine -and $P.Folder -eq $Mine)) { Get-FolderSize $P.Folder } else { $null }
    [PSCustomObject]@{ Type = 'Size'; Sid = $P.Sid; Size = $Size }
}
'@
$RemoveBody = @'
param([string]$List)
if ($PSSenderInfo) { Write-Log "Windows Profile Cleanup: removal requested over remote management by $([Security.Principal.WindowsIdentity]::GetCurrent().Name) (GUI)." }
$Rules = Get-ProfileFolderRules
$Before = Get-DiskSpace $Rules.Root
if ($Before) {
    Write-Log "Disk before: $($Before.Text)"
    [PSCustomObject]@{ Type = 'DiskBefore'; Drive = $Before.Drive; Free = $Before.Free; Size = $Before.Size; Text = $Before.Text }
}
foreach ($Line in @($List -split "`n" | Where-Object { $_ })) {
    $Id, $Name, $Folder = $Line -split "`t"
    [PSCustomObject]@{ Type = 'Started'; Sid = $Id }
    $R = Remove-ProfileItem $Id
    Write-Log "Remove $Name [$Id] ${Folder}: $($R.Result).$(if ($R.Message -ne 'Removed.') { ' ' + $R.Message })"
    [PSCustomObject]@{ Type = 'Result'; Sid = $Id; Name = $Name; Result = $R.Result; Message = $R.Message }
}
$After = Get-DiskSpace $Rules.Root
if ($After) {
    Write-Log "Disk after: $($After.Text)"
    [PSCustomObject]@{ Type = 'DiskAfter'; Drive = $After.Drive; Free = $After.Free; Size = $After.Size; Text = $After.Text }
}
'@
$RunScript = @'
try {
    Invoke-OnTarget $Items[0] $Items[1] | ForEach-Object {
        # Removals on another computer are also written to this computer's log.
        if ($Work.Computer -and $_.Type -eq 'Result') { Write-Log "[$($Work.Computer)] Remove $($_.Name) [$($_.Sid)]: $($_.Result). $($_.Message)" }
        $Work.Events.Enqueue($_)
    }
} catch {
    $Work.Events.Enqueue([PSCustomObject]@{ Type = 'Error'; Message = ($_.Exception.Message -replace '\s+', ' ').Trim() })
}
$Work.Events.Enqueue([PSCustomObject]@{ Type = 'JobDone' })
'@
$ConnectScript = @'
try {
    $Result = Test-RemoteComputer $Items[0] $Work.Remote -OnStep { param($State, $Text) $Work.Events.Enqueue([PSCustomObject]@{ Type = 'Step'; State = $State; Text = $Text }) }
    $Work.Events.Enqueue([PSCustomObject]@{ Type = 'Checked'; Computer = $Items[0]; Ok = $Result.Ok; User = $Result.User; AccountProblem = $Result.AccountProblem })
} catch {
    $Work.Events.Enqueue([PSCustomObject]@{ Type = 'Step'; State = 'why'; Text = "The check itself failed: $($_.Exception.Message)" })
    $Work.Events.Enqueue([PSCustomObject]@{ Type = 'Checked'; Computer = $Items[0]; Ok = $false })
}
$Work.Events.Enqueue([PSCustomObject]@{ Type = 'JobDone' })
'@

# A background PowerShell with the functions above, $Work and $Items, so the window never freezes.
# (param() has to come first in a script, so it is added here, before the functions.)
function Start-Background([string]$Script, [object[]]$Items) {
    $Functions = foreach ($Name in $WorkFunctions + 'Test-RemoteComputer') { "function $Name {$((Get-Command $Name).Definition)}" }
    $Runspace = [runspacefactory]::CreateRunspace()
    $Runspace.Open()
    $Shell = [powershell]::Create()
    $Shell.Runspace = $Runspace
    $Prelude = "`$ProfileListKey = '$ProfileListKey'`n`$script:LogFile = '$($script:LogFile -replace "'", "''")'`n"
    [void]$Shell.AddScript("param(`$Work, `$Items)`n" + $Prelude + ($Functions -join "`n") + "`n" + $InvokeOnTarget + "`n" + $Script)
    [void]$Shell.AddArgument($script:Work)
    [void]$Shell.AddArgument($Items)
    return @{ Shell = $Shell; Runspace = $Runspace; Handle = $Shell.BeginInvoke() }
}
function Stop-Background($Job) {
    if (-not $Job) { return }
    try { $Job.Shell.Stop() } catch { }
    try { $Job.Shell.Dispose(); $Job.Runspace.Dispose() } catch { }
}
# One piece of work at a time: starting one stops the one before (for example sizes still being measured).
function Start-Work([string]$Kind, [string]$Phase, [string]$Script, [object[]]$Items) {
    Stop-Background $script:Job
    $script:Work.Events = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $script:JobKind = $Kind
    $script:JobError = $null
    $script:Phase = $Phase
    $script:Job = Start-Background $Script $Items
    Update-Controls
}

function Get-TargetName { if ($script:Work.Computer) { $script:Work.Computer } else { 'this computer' } }

function Update-Controls {
    $Working = $script:Phase -ne 'Idle'
    $ListShown = $Ui.ConnectPanel.Visibility -ne 'Visible'
    foreach ($Name in 'ConnectButton', 'AccountButton', 'LocalButton', 'ComputerBox') { $Ui[$Name].IsEnabled = -not $Working }
    foreach ($Name in 'SelectOldButton', 'SelectNoneButton', 'RefreshButton', 'DaysBox', 'IncludeOrphansBox') { $Ui[$Name].IsEnabled = -not $Working -and $ListShown }
    $Ui.Grid.IsReadOnly = $script:Phase -eq 'Removing'
    $Window.Cursor = if ($script:Phase -in 'Connecting', 'Loading') { [System.Windows.Input.Cursors]::AppStarting } else { $null }
    Update-Summary
}

# This computer without administrator rights: everything can be seen, nothing removed.
function Test-ReadOnly { -not $script:Work.Computer -and -not $IsAdmin }

function Update-TargetText([string]$Text) {
    if (-not $Text) {
        $Text = if ($script:Work.Computer) { "Showing $($script:Work.Computer)$(if ($script:Work.User) { " (signed in as $($script:Work.User))" })" }
                elseif (Test-ReadOnly) { "$env:COMPUTERNAME, read-only" }
                else { "Showing this computer ($env:COMPUTERNAME)" }
    }
    $Ui.AdminButton.Visibility = if ((Test-ReadOnly) -and $Ui.ConnectPanel.Visibility -ne 'Visible') { 'Visible' } else { 'Collapsed' }
    $Ui.TargetText.Text = $Text
    $Window.Title = "Windows Profile Cleanup - $(if ($script:Work.Computer) { $script:Work.Computer } else { $env:COMPUTERNAME })"
}

function Update-Summary {
    $Selected = @($Rows | Where-Object Selected)
    $Removable = @($Rows | Where-Object CanDelete).Count
    $Ui.SummaryText.Text = "$($Rows.Count) profiles  |  $Removable can be removed  |  $($Selected.Count) selected"
    $Known = @($Selected | Where-Object { $null -ne $_.SizeBytes })
    $Ui.SizeNote.Text = if ($Selected.Count -eq 0) { '' }
        elseif ($Known.Count -eq $Selected.Count) { "Frees about $(Format-Size (($Known | Measure-Object SizeBytes -Sum).Sum))" }
        else { 'Measuring sizes...' }
    $Ui.DeleteButton.IsEnabled = $Selected.Count -gt 0 -and $script:Phase -eq 'Idle' -and $Ui.ConnectPanel.Visibility -ne 'Visible'
    $Ui.DeleteButton.Content = if ($Selected.Count) { "Remove $($Selected.Count) selected profile$(if ($Selected.Count -ne 1) { 's' })" } else { 'Remove selected profiles' }
}

function Show-ConnectPanel([string]$Title) {
    $Ui.ConnectTitle.Text = $Title
    $Ui.ConnectSteps.Children.Clear()
    $Ui.ConnectWhy.Visibility = 'Collapsed'
    $Ui.ConnectFix.Visibility = 'Collapsed'
    $Ui.RetryAccountButton.Visibility = 'Collapsed'
    $Ui.ConnectPanel.Visibility = 'Visible'
}
function Add-ConnectStep([string]$State, [string]$Text) {
    $Look = if ($State -eq 'ok') { @([char]0xE73E, '#107C10') } else { @([char]0xE946, '#6B7280') }
    $Line = New-Object System.Windows.Controls.DockPanel
    $Line.Margin = New-Object System.Windows.Thickness(0, 3, 0, 3)
    $Icon = New-Object System.Windows.Controls.TextBlock
    $Icon.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $Icon.Text = $Look[0]
    $Icon.Foreground = (New-Object System.Windows.Media.BrushConverter).ConvertFromString($Look[1])
    $Icon.Width = 24
    $Icon.Margin = New-Object System.Windows.Thickness(0, 4, 0, 0) # lines up with the middle of the text beside it
    [System.Windows.Controls.DockPanel]::SetDock($Icon, 'Left')
    $Label = New-Object System.Windows.Controls.TextBlock
    $Label.Text = $Text
    $Label.TextWrapping = 'Wrap'
    if ($State -ne 'ok') { $Label.Foreground = $Icon.Foreground }
    [void]$Line.Children.Add($Icon)
    [void]$Line.Children.Add($Label)
    [void]$Ui.ConnectSteps.Children.Add($Line)
}

function Add-ProfileRow($P) {
    $Row = New-Object ProfileCleanupGui.ProfileRow
    $Row.Sid = $P.Sid; $Row.UserName = $P.UserName; $Row.AccountType = $P.AccountType; $Row.Folder = $P.Folder
    $Row.CanDelete = [bool]$P.CanDelete -and -not (Test-ReadOnly); $Row.Source = $P.LastUsedSource
    if ($P.LastUsed) {
        $When = [datetime]$P.LastUsed
        $Row.LastUsed = $When; $Row.LastUsedText = $When.ToString('yyyy-MM-dd HH:mm')
        if ($null -ne $P.DaysUnused) { $Row.DaysUnused = [int]$P.DaysUnused }
    } else { $Row.LastUsedText = 'unknown' }
    $Row.Status = (@($P.Protected, $P.Notes) | Where-Object { $_ }) -join '; '
    $Row.add_PropertyChanged({ param($s, $e) if ($e.PropertyName -in 'Selected', 'SizeBytes') { Update-Summary } })
    # Longest unused first; unknown dates last.
    $Key = if ($null -ne $Row.DaysUnused) { $Row.DaysUnused } else { -1 }
    $Index = 0
    while ($Index -lt $Rows.Count -and $(if ($null -ne $Rows[$Index].DaysUnused) { $Rows[$Index].DaysUnused } else { -1 }) -ge $Key) { $Index++ }
    $Rows.Insert($Index, $Row)
}

function Update-ProfileList {
    $Rows.Clear()
    $script:Listed = @()
    $Ui.ConnectPanel.Visibility = 'Collapsed'
    $Ui.DiskText.Text = ''
    $Ui.StatusText.Text = "Reading the profiles on $(Get-TargetName)..."
    Update-TargetText
    Start-Work 'Load' 'Loading' $RunScript @($LoadBody, @([bool](-not (Test-ReadOnly))))
}

function Set-LocalTarget {
    $script:Work.Computer = ''
    $script:Work.Remote = @{}
    $script:Work.User = $null
    $Ui.ComputerBox.Text = ''
    Update-ProfileList
}

function Start-Connect {
    $Computer = $Ui.ComputerBox.Text.Trim()
    if (-not $Computer -or $Computer -in '.', 'localhost', '127.0.0.1', '::1', $env:COMPUTERNAME) { Set-LocalTarget; return }
    $Remote = @{}
    if ($script:RemoteCredential) { $Remote.Credential = $script:RemoteCredential }
    $script:Work.Remote = $Remote
    $script:Work.Computer = ''      # nothing is shown or removed until the check passes
    $script:Work.User = $null
    $Rows.Clear()
    $Ui.DiskText.Text = ''
    Show-ConnectPanel "Checking $Computer..."
    Update-TargetText "Connecting to $Computer..."
    $Ui.StatusText.Text = "Checking whether $Computer can be managed remotely..."
    Write-Log "Connecting to $Computer$(if ($script:RemoteCredential) { " as $($script:RemoteCredential.UserName)" })..."
    Start-Work 'Connect' 'Connecting' $ConnectScript @($Computer)
}

# A small sign-in window (Get-Credential would ask in the hidden console in PowerShell 7).
function Show-AccountDialog {
    [xml]$DialogXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Account for other computers" Width="440" SizeToContent="Height" ResizeMode="NoResize"
        WindowStartupLocation="CenterOwner" Background="#F1F4F8" FontFamily="Segoe UI" FontSize="13">
  <StackPanel Margin="22,18">
    <TextBlock TextWrapping="Wrap" Foreground="#5F6670"
               Text="The account used to connect to other computers. It must be an administrator on them. For a local account on that computer, type COMPUTERNAME\user."/>
    <TextBlock Text="User name" Margin="0,14,0,4"/>
    <TextBox x:Name="UserBox" Padding="4,4"/>
    <TextBlock Text="Password" Margin="0,10,0,4"/>
    <PasswordBox x:Name="PassBox" Padding="4,4"/>
    <DockPanel Margin="0,20,0,0">
      <Button x:Name="OwnButton" DockPanel.Dock="Left" Content="Use my own account" Padding="12,6"/>
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
        <Button x:Name="OkButton" Content="OK" IsDefault="True" Padding="22,6" Margin="0,0,8,0"/>
        <Button x:Name="CancelButton" Content="Cancel" IsCancel="True" Padding="14,6"/>
      </StackPanel>
    </DockPanel>
  </StackPanel>
</Window>
'@
    $script:Dialog = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $DialogXaml))
    $script:Dialog.Owner = $Window
    $script:Dialog.Icon = $Window.Icon
    $script:UserBox = $script:Dialog.FindName('UserBox')
    $script:PassBox = $script:Dialog.FindName('PassBox')
    if ($script:RemoteCredential) { $script:UserBox.Text = $script:RemoteCredential.UserName }
    $script:DialogChoice = 'Cancel'
    $script:Dialog.FindName('OwnButton').Add_Click({ $script:DialogChoice = 'Own'; $script:Dialog.Close() })
    $script:Dialog.FindName('OkButton').Add_Click({
        if (-not $script:UserBox.Text.Trim()) { Show-Message 'Type a user name, for example CONTOSO\admin.' -Icon Warning | Out-Null; return }
        $script:DialogChoice = 'Ok'
        $script:DialogCredential = New-Object System.Management.Automation.PSCredential ($script:UserBox.Text.Trim(), $script:PassBox.SecurePassword.Copy())
        $script:Dialog.Close()
    })
    $script:Dialog.Add_ContentRendered({ [void]$script:UserBox.Focus() })
    [void]$script:Dialog.ShowDialog()
    $script:PassBox.Clear()
    switch ($script:DialogChoice) {
        'Ok' { $script:RemoteCredential = $script:DialogCredential }
        'Own' { $script:RemoteCredential = $null }
        default { return $false }
    }
    $script:DialogCredential = $null
    $Ui.AccountButton.Content = if ($script:RemoteCredential) { "Account: $($script:RemoteCredential.UserName)" } else { 'Use another account...' }
    return $true
}

function Select-OldProfiles {
    if (Test-ReadOnly) {
        Show-Message "Removing profiles on this computer needs administrator rights.`n`nClick 'Restart as administrator' first." -Icon Information | Out-Null
        return
    }
    $Days = 0
    if (-not [int]::TryParse($Ui.DaysBox.Text.Trim(), [ref]$Days) -or $Days -lt 0) {
        Show-Message 'Type a number of days, for example 14.' -Icon Warning | Out-Null
        return
    }
    $Count = 0
    foreach ($Row in $Rows) {
        $Orphan = $Row.AccountType -eq 'Orphaned folder'
        $Row.Selected = $Row.CanDelete -and $null -ne $Row.DaysUnused -and $Row.DaysUnused -ge $Days -and (-not $Orphan -or $Ui.IncludeOrphansBox.IsChecked)
        if ($Row.Selected) { $Count++ }
    }
    $Ui.StatusText.Text = if ($Count) { "Selected $Count profile(s) not used for $Days days or more." } else { "No profiles that can be removed have gone unused for $Days days." }
}

function Start-Removal {
    $Selected = @($Rows | Where-Object Selected)
    if (-not $Selected) { return }
    $Target = Get-TargetName
    $Names = ($Selected | Select-Object -First 12 | ForEach-Object { "  - $($_.UserName)  ($($_.LastUsedText))" }) -join "`n"
    if ($Selected.Count -gt 12) { $Names += "`n  ...and $($Selected.Count - 12) more" }
    $Known = @($Selected | Where-Object { $null -ne $_.SizeBytes })
    $Frees = if ($Known.Count -eq $Selected.Count) { " This frees about $(Format-Size (($Known | Measure-Object SizeBytes -Sum).Sum))." } else { '' }
    $Answer = Show-Message ("Remove $($Selected.Count) profile(s) from $(if ($script:Work.Computer) { $Target.ToUpper() } else { $Target })?`n`n$Names`n`n" +
        "Their documents, desktop, downloads, settings and app data on that computer are deleted permanently.$Frees " +
        "The user accounts are not deleted: if they sign in again, they start with a fresh profile.") -Buttons 'YesNo' -Icon Warning
    if ($Answer -ne 'Yes') { return }

    $Ui.Progress.Visibility = 'Visible'; $Ui.Progress.Value = 0; $Ui.Progress.Maximum = $Selected.Count
    foreach ($Row in $Selected) { $Row.Status = 'Waiting to be removed...' }
    Write-Log "Removing $($Selected.Count) profile(s) on $Target, chosen in the GUI by $([Security.Principal.WindowsIdentity]::GetCurrent().Name)."
    $script:DiskBefore = $null; $script:DiskAfter = $null
    $List = ($Selected | ForEach-Object { "$($_.Sid)`t$($_.UserName)`t$($_.Folder)" }) -join "`n"
    Start-Work 'Remove' 'Removing' $RunScript @($RemoveBody, @($List))
}

function Complete-Removal {
    $Ui.Progress.Visibility = 'Collapsed'
    $Target = Get-TargetName
    $Done = @($Rows | Where-Object { $_.Status -eq 'Removed.' })
    $Problems = @($Rows | Where-Object { $_.Status -like 'Could not remove:*' -or $_.Status -like 'Partly removed:*' })
    $Text = "Removed $($Done.Count) profile(s) on $Target."
    if ($script:DiskBefore -and $script:DiskAfter) {
        $Freed = [Math]::Max(0.0, [double]$script:DiskAfter.Free - [double]$script:DiskBefore.Free)
        $Text += " Freed $(Format-Size $Freed) (drive $($script:DiskAfter.Drive) had $(Format-Size $script:DiskBefore.Free) free, now $(Format-Size $script:DiskAfter.Free))."
        Write-Log "$Target - disk after: $($script:DiskAfter.Text). Freed $(Format-Size $Freed)."
    }
    if ($script:JobError) { $Text += "`n`nThe connection failed part way: $($script:JobError)" }
    if ($Problems) { $Text += "`n`n$($Problems.Count) had problems:`n" + (($Problems | ForEach-Object { "  - $($_.UserName): $($_.Status)" }) -join "`n") }
    Show-Message $Text -Icon $(if ($Problems -or $script:JobError) { 'Warning' } else { 'Information' }) | Out-Null
    # Read the list again, so it shows what is really there now.
    $script:Note = (($Text -split "`n")[0]) + '  '
    Update-ProfileList
}

# What to do when a piece of background work is finished.
function Complete-Work {
    $Kind = $script:JobKind
    Stop-Background $script:Job
    $script:Job = $null
    $script:JobKind = ''
    switch ($Kind) {
        'Connect' {
            $script:Phase = 'Idle'
            if ($script:Work.Computer) { Update-ProfileList; return }
            Update-TargetText "Could not connect to $($Ui.ComputerBox.Text.Trim())"
            $Ui.StatusText.Text = 'See above for why, and what to do about it. Or click "This computer".'
        }
        'Load' {
            if ($script:Phase -eq 'Loading') {
                # The list never arrived.
                $script:Phase = 'Idle'
                $Rows.Clear()
                Show-ConnectPanel "Could not read the profiles on $(Get-TargetName)"
                $Ui.ConnectWhy.Text = "Why: $(if ($script:JobError) { $script:JobError } else { 'no answer came back.' })"
                $Ui.ConnectWhy.Visibility = 'Visible'
                $Ui.StatusText.Text = 'Try Refresh or Connect again, or click "This computer".'
                $Ui.RefreshButton.IsEnabled = $true
            } elseif ($script:JobError) {
                $Ui.StatusText.Text = "Sizes could not all be measured: $($script:JobError)"
            }
        }
        'Remove' {
            $script:Phase = 'Idle'
            Complete-Removal
            return
        }
    }
    Update-Controls
    if ($Kind -eq 'Load' -and $Ui.ConnectPanel.Visibility -eq 'Visible') { $Ui.RefreshButton.IsEnabled = $true }
}

# Brings in what the background work reports, on the window's own thread.
$Timer = New-Object System.Windows.Threading.DispatcherTimer
$Timer.Interval = [TimeSpan]::FromMilliseconds(200)
$Timer.Add_Tick({
    $E = $null
    $Changed = $false
    while ($script:Work.Events.TryDequeue([ref]$E)) {
        switch ($E.Type) {
            'Step' {
                if ($E.State -eq 'why') { $Ui.ConnectWhy.Text = "Why: $($E.Text)"; $Ui.ConnectWhy.Visibility = 'Visible' }
                elseif ($E.State -eq 'fix') { $Ui.ConnectFix.Text = "What to do: $($E.Text)"; $Ui.ConnectFix.Visibility = 'Visible' }
                else { Add-ConnectStep $E.State $E.Text }
            }
            'Checked' {
                if ($E.Ok) {
                    $script:Work.Computer = $E.Computer
                    $script:Work.User = $E.User
                    Write-Log "Connected to $($E.Computer) as $($E.User)."
                } else {
                    $Ui.ConnectTitle.Text = "Could not connect to $($E.Computer)"
                    if ($E.AccountProblem) {
                        $Ui.RetryAccountButton.Content = if ($script:RemoteCredential) { "Try another account (now $($script:RemoteCredential.UserName))..." } else { 'Try another account...' }
                        $Ui.RetryAccountButton.Visibility = 'Visible'
                    }
                }
            }
            'Disk' { $Ui.DiskText.Text = "Disk $($E.Text)$(if ($script:Work.Computer) { " on $($script:Work.Computer)" })" }
            'Profile' { Add-ProfileRow $E; $script:Listed += $E }
            'Listed' {
                $script:Phase = 'Idle'
                Write-ProfileLog $script:Listed "Profiles on $($E.Computer) ($($E.Count)):"
                $Ui.StatusText.Text = if (Test-ReadOnly) { "$($script:Note)Found $($E.Count) profiles. Read-only: to remove profiles or see their sizes, click 'Restart as administrator'." }
                                      else { "$($script:Note)Found $($E.Count) profiles on $(Get-TargetName). Log: $script:LogFile" }
                $script:Note = ''
                Update-Controls
            }
            'Size' {
                foreach ($Row in $Rows) {
                    if ($Row.Sid -ne $E.Sid) { continue }
                    if ($null -eq $E.Size) { $Row.SizeText = '-'; $Row.SizeBytes = $null } else { $Row.SizeText = Format-Size $E.Size; $Row.SizeBytes = [int64]$E.Size }
                }
                $Changed = $true
            }
            'DiskBefore' { $script:DiskBefore = $E }
            'DiskAfter' { $script:DiskAfter = $E }
            'Started' {
                $Row = $Rows | Where-Object { $_.Sid -eq $E.Sid } | Select-Object -First 1
                if ($Row) { $Row.Status = 'Removing...'; $Ui.StatusText.Text = "Removing $($Row.UserName)..."; $Ui.Grid.ScrollIntoView($Row) }
            }
            'Result' {
                $Row = $Rows | Where-Object { $_.Sid -eq $E.Sid } | Select-Object -First 1
                if ($Row) {
                    $Row.Status = switch ($E.Result) { 'Removed' { 'Removed.' } 'Failed' { "Could not remove: $($E.Message)" } default { "Partly removed: $($E.Message)" } }
                    $Ui.Progress.Value++
                }
            }
            'Error' { $script:JobError = $E.Message; Write-Log "Background work on $(Get-TargetName) failed: $($E.Message)" }
            'JobDone' { Complete-Work; return }
        }
    }
    if ($Changed) { Update-Summary }
})

$Ui.ConnectButton.Add_Click({ Start-Connect })
$Ui.ComputerBox.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Start-Connect } })
$Ui.LocalButton.Add_Click({ Set-LocalTarget })
$Ui.AdminButton.Add_Click({
    try {
        Start-Relaunch -Exe $CurrentExe -Elevate
    } catch {
        Show-Message 'Not restarted: administrator rights were not given. You can keep looking, or work on other computers.' -Icon Information | Out-Null
        return
    }
    Write-Log 'Restarting as administrator.'
    $Window.Close()
})
$Ui.AccountButton.Add_Click({ if ((Show-AccountDialog) -and $Ui.ComputerBox.Text.Trim()) { Start-Connect } })
$Ui.RetryAccountButton.Add_Click({ if (Show-AccountDialog) { Start-Connect } })
$Ui.SelectOldButton.Add_Click({ Select-OldProfiles })
$Ui.SelectNoneButton.Add_Click({ foreach ($Row in $Rows) { $Row.Selected = $false } })
$Ui.RefreshButton.Add_Click({ Update-ProfileList })
$Ui.DeleteButton.Add_Click({ Start-Removal })
$Ui.DaysBox.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Select-OldProfiles } })
$Ui.OpenLogButton.Add_Click({
    if (Test-Path -LiteralPath $script:LogFile) { Start-Process notepad.exe -ArgumentList "`"$script:LogFile`"" }
    else { Show-Message 'Nothing has been logged yet.' | Out-Null }
})
$Window.Add_Closing({
    param($s, $e)
    if ($script:Phase -eq 'Removing') {
        Show-Message 'Profiles are being removed. Please wait until it finishes.' -Icon Warning | Out-Null
        $e.Cancel = $true
        return
    }
    $Timer.Stop()
    Stop-Background $script:Job
})
$Window.Add_ContentRendered({ Set-LocalTarget })

Write-Log "Windows Profile Cleanup (GUI) started by $([Security.Principal.WindowsIdentity]::GetCurrent().Name) on $env:COMPUTERNAME, in PowerShell $($PSVersionTable.PSVersion) ($CurrentExe)."
$Timer.Start()
[void]$Window.ShowDialog()
#endregion
