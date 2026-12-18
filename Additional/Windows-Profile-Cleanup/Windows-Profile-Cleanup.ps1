<#
.SYNOPSIS
    Lists the user profiles stored on this computer, shows when each was last really used, and removes
    the ones you choose (or every one older than a number of days). Has a GUI and a command line.

.DESCRIPTION
    Run with no parameters for the GUI. Any parameter runs it in the console.

    "Last used" does NOT come from Win32_UserProfile.LastUseTime: backups, antivirus scans and Windows
    updates touch the profile's files and move that date. Instead it uses, newest first:
      1. Windows' own record of when the profile was last loaded and unloaded (signed in and out), kept in
         HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\<SID> (LocalProfileLoadTime and
         LocalProfileUnloadTime). Only the profile service writes these.
      2. For local accounts, the account's last sign-in from the local account database.
      3. Only if neither exists: when the user's own settings file (UsrClass.dat) was last saved, marked as
         an estimate. Profiles with no date at all are never selected automatically.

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
.PARAMETER LogFolder
    Where the log is written. Default: %ProgramData%\Windows-Fix-Up\Profile-Cleanup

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
    [string]$LogFolder = (Join-Path $env:ProgramData 'Windows-Fix-Up\Profile-Cleanup')
)

#region ============================ Shared ============================
$IsPwsh = $PSVersionTable.PSEdition -eq 'Core'
$CurrentExe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$ProfileListKey = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList'
$script:LogFile = Join-Path $LogFolder ('Profile-Cleanup_{0:yyyy-MM-dd_HH-mm-ss}.log' -f (Get-Date))

# Lists given as "a,b" (as happens through a .bat file) become separate items.
$User = @($User | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$Exclude = @($Exclude | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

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
        if ($Load) { $Evidence += [PSCustomObject]@{ Time = $Load; Source = 'Windows sign-in record' } }
        if ($Unload) { $Evidence += [PSCustomObject]@{ Time = $Unload; Source = 'Windows sign-out record' } }
        if ($Type -eq 'Local' -and $LocalAccounts.ContainsKey($Sid)) {
            try {
                $Adsi = [ADSI]"WinNT://$env:COMPUTERNAME/$($LocalAccounts[$Sid]),user"
                $LastLogin = $Adsi.Properties['LastLogin'].Value
                if ($LastLogin -is [datetime]) { $Evidence += [PSCustomObject]@{ Time = $LastLogin; Source = 'local account sign-in' } }
            } catch { }
        }
        $Best = $Evidence | Where-Object { $_.Time -le $Now.AddDays(1) } | Sort-Object Time -Descending | Select-Object -First 1
        if (-not $Best -and $FolderExists) {
            $Hive = Join-Path $Folder 'AppData\Local\Microsoft\Windows\UsrClass.dat'
            if (Test-Path -LiteralPath $Hive) {
                $Best = [PSCustomObject]@{ Time = (Get-Item -LiteralPath $Hive -Force).LastWriteTime; Source = 'estimate: user settings last saved' }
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

        [PSCustomObject]@{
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
        }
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
        & icacls.exe $Path /setowner '*S-1-5-32-544' /t /c /q 2>&1 | Out-Null
        & icacls.exe $Path /grant '*S-1-5-32-544:(OI)(CI)F' /t /c /q 2>&1 | Out-Null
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

function Write-ProfileLog($Profiles, [string]$Heading) {
    Write-Log $Heading
    foreach ($P in $Profiles) {
        Write-Log ('  {0} | {1} | last used {2} ({3}) | {4} | {5}{6}{7}' -f $P.UserName, $P.AccountType,
            $(if ($P.LastUsed) { $P.LastUsed.ToString('yyyy-MM-dd HH:mm') } else { 'unknown' }), $P.LastUsedSource, $P.Folder, $P.Sid,
            $(if ($P.Protected) { " | KEPT: $($P.Protected)" }), $(if ($P.Notes) { " | $($P.Notes)" }))
    }
}
#endregion

$GuiMode = -not $Cli -and @($PSBoundParameters.Keys | Where-Object { $_ -ne 'LogFolder' }).Count -eq 0

#region ============================ Console ============================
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

    Write-Log "Windows Profile Cleanup started by $([Security.Principal.WindowsIdentity]::GetCurrent().Name) on $env:COMPUTERNAME. Options: $(($PSBoundParameters.Keys | ForEach-Object { '-' + $_ }) -join ' ')"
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
function Start-Relaunch([string]$Exe, [switch]$Elevate) {
    $StartArgs = @{
        FilePath = $Exe; WindowStyle = 'Hidden'; ErrorAction = 'Stop'
        ArgumentList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
    }
    if ($Elevate) { $StartArgs.Verb = 'RunAs' }
    Start-Process @StartArgs
}

# WPF; if this PowerShell 7 cannot load it, use Windows PowerShell 5.1.
try {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase -ErrorAction Stop
} catch {
    if ($IsPwsh -and $PSCommandPath) { try { Start-Relaunch -Exe $WinPowerShellExe -Elevate:(-not $IsAdmin) } catch { } }
    exit 1
}
function Show-Message([string]$Text, [string]$Buttons = 'OK', [string]$Icon = 'Information') {
    return [System.Windows.MessageBox]::Show($Text, 'Windows Profile Cleanup', $Buttons, $Icon)
}

# Administrator rights (to read and remove other people's profiles) and STA (for WPF).
$IsSta = [Threading.Thread]::CurrentThread.ApartmentState -eq 'STA'
if (-not $IsAdmin -or -not $IsSta) {
    if (-not $PSCommandPath) { Show-Message 'Please start this tool with Run-Windows-Profile-Cleanup.bat.' -Icon Warning | Out-Null; exit 1 }
    try { Start-Relaunch -Exe $CurrentExe -Elevate:(-not $IsAdmin) }
    catch { Show-Message "Windows Profile Cleanup needs administrator rights.`n`nRun it again and click 'Yes' on the permission prompt." -Icon Warning | Out-Null }
    exit
}

# Hide our own console window (never one the user started us from).
Add-Type -Namespace ProfileCleanupGui -Name Native -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("kernel32.dll")] public static extern uint GetConsoleProcessList(uint[] processList, uint processCount);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
'@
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
        Title="Windows Profile Cleanup" Width="1180" Height="760" MinWidth="900" MinHeight="520"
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
          <TextBlock Text="&#xE716;" FontFamily="Segoe MDL2 Assets" FontSize="26" Foreground="White"
                     HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <Border DockPanel.Dock="Right" VerticalAlignment="Top" CornerRadius="10" Background="#26FFFFFF" Padding="10,3">
          <TextBlock x:Name="EngineBadge" Foreground="White" FontSize="11"/>
        </Border>
        <StackPanel VerticalAlignment="Center">
          <TextBlock Text="Windows Profile Cleanup" FontSize="26" FontWeight="SemiBold" Foreground="White"/>
          <TextBlock Text="Finds user profiles that have not been used in a while and removes the ones you choose." Foreground="#DCEBFA" Margin="0,2,0,0"/>
        </StackPanel>
      </DockPanel>
    </Border>

    <Grid Grid.Row="1" Margin="20,16,20,0">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
      </Grid.RowDefinitions>
      <Border Grid.Row="0" Style="{StaticResource Card}" Margin="0,0,0,12">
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
      <Border Grid.Row="1" Style="{StaticResource Card}" Padding="4">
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
$Ui = @{}
$Xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object { $Ui[$_.Name] = $Window.FindName($_.Name) }
$Ui.EngineBadge.Text = if ($IsPwsh) { "PowerShell $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)" } else { 'Windows PowerShell 5.1' }

$Rows = New-Object 'System.Collections.ObjectModel.ObservableCollection[ProfileCleanupGui.ProfileRow]'
$Ui.Grid.ItemsSource = $Rows
$script:Busy = $false
$script:SizeJob = $null
$script:DeleteJob = $null
$script:Work = [hashtable]::Synchronized(@{ Stop = $false; Sizes = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'); Results = (New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]') })

function Update-DiskText {
    $script:ProfileRoot = try { (Get-ProfileFolderRules).Root } catch { Split-Path $env:PUBLIC }
    $Disk = Get-DiskSpace $script:ProfileRoot
    $Ui.DiskText.Text = if ($Disk) { "Disk $($Disk.Text)" } else { '' }
    return $Disk
}

function Update-Summary {
    $Selected = @($Rows | Where-Object Selected)
    $Removable = @($Rows | Where-Object CanDelete).Count
    $Ui.SummaryText.Text = "$($Rows.Count) profiles  |  $Removable can be removed  |  $($Selected.Count) selected"
    $Known = @($Selected | Where-Object { $null -ne $_.SizeBytes })
    $Ui.SizeNote.Text = if ($Selected.Count -eq 0) { '' }
        elseif ($Known.Count -eq $Selected.Count) { "Frees about $(Format-Size (($Known | Measure-Object SizeBytes -Sum).Sum))" }
        else { 'Measuring sizes...' }
    $Ui.DeleteButton.IsEnabled = $Selected.Count -gt 0 -and -not $script:Busy
    $Ui.DeleteButton.Content = if ($Selected.Count) { "Remove $($Selected.Count) selected profile$(if ($Selected.Count -ne 1) { 's' })" } else { 'Remove selected profiles' }
}

# A background PowerShell that runs $Script with the shared functions above, the $Work table and $Items.
# (param() has to come first in a script, so it is added here, before the shared functions.)
function Start-Background([string]$Script, [object[]]$Arguments) {
    $Functions = foreach ($Name in 'Get-FolderSize', 'Remove-UserProfile', 'Get-ProfileFolderRules', 'Test-OrphanedFolder', 'Remove-OrphanedFolder', 'Remove-ProfileItem', 'Write-Log') { "function $Name {$((Get-Command $Name).Definition)}" }
    $Runspace = [runspacefactory]::CreateRunspace()
    $Runspace.Open()
    $Shell = [powershell]::Create()
    $Shell.Runspace = $Runspace
    $Prelude = "`$ProfileListKey = '$ProfileListKey'`n`$script:LogFile = '$($script:LogFile -replace "'", "''")'`n"
    [void]$Shell.AddScript("param(`$Work, `$Items)`n" + $Prelude + ($Functions -join "`n") + "`n" + $Script)
    foreach ($A in $Arguments) { [void]$Shell.AddArgument($A) }
    return @{ Shell = $Shell; Runspace = $Runspace; Handle = $Shell.BeginInvoke() }
}
function Stop-Background($Job) {
    if (-not $Job) { return }
    try { $Job.Shell.Stop() } catch { }
    try { $Job.Shell.Dispose(); $Job.Runspace.Dispose() } catch { }
}

function Update-ProfileList {
    $script:Work.Stop = $true
    Stop-Background $script:SizeJob
    $script:Work.Stop = $false
    $script:Work.Sizes = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $Window.Cursor = [System.Windows.Input.Cursors]::Wait
    $Ui.StatusText.Text = 'Reading the profiles on this computer...'
    [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
    $Rows.Clear()
    try {
        $Profiles = @(Get-ProfileList | Sort-Object @{ Expression = { if ($null -ne $_.DaysUnused) { $_.DaysUnused } else { -1 } }; Descending = $true }, UserName)
    } catch {
        $Profiles = @()
        Show-Message "Could not read the profiles: $($_.Exception.Message)" -Icon Error | Out-Null
    }
    Write-ProfileLog $Profiles "Profiles on this computer ($($Profiles.Count)):"
    foreach ($P in $Profiles) {
        $Row = New-Object ProfileCleanupGui.ProfileRow
        $Row.Sid = $P.Sid; $Row.UserName = $P.UserName; $Row.AccountType = $P.AccountType; $Row.Folder = $P.Folder
        $Row.CanDelete = $P.CanDelete; $Row.Source = $P.LastUsedSource
        if ($P.LastUsed) { $Row.LastUsed = $P.LastUsed; $Row.LastUsedText = $P.LastUsed.ToString('yyyy-MM-dd HH:mm'); $Row.DaysUnused = $P.DaysUnused }
        else { $Row.LastUsedText = 'unknown' }
        $Row.Status = (@($P.Protected, $P.Notes) | Where-Object { $_ }) -join '; '
        $Row.add_PropertyChanged({ param($s, $e) if ($e.PropertyName -in 'Selected', 'SizeBytes') { Update-Summary } })
        $Rows.Add($Row)
    }
    $Window.Cursor = $null
    $Ui.StatusText.Text = "Found $($Profiles.Count) profiles. Log: $script:LogFile"
    Update-DiskText
    Update-Summary

    # Measure sizes in the background; the timer below fills them in as they arrive.
    $Jobs = @($Profiles | ForEach-Object { [PSCustomObject]@{ Sid = $_.Sid; Folder = $_.Folder } })
    $script:SizeJob = Start-Background -Script @'
foreach ($J in $Items) {
    if ($Work.Stop) { break }
    $Work.Sizes.Enqueue([PSCustomObject]@{ Sid = $J.Sid; Size = (Get-FolderSize $J.Folder) })
}
'@ -Arguments @($script:Work, $Jobs)
}

function Select-OldProfiles {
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
    $Names = ($Selected | Select-Object -First 12 | ForEach-Object { "  - $($_.UserName)  ($($_.LastUsedText))" }) -join "`n"
    if ($Selected.Count -gt 12) { $Names += "`n  ...and $($Selected.Count - 12) more" }
    $Known = @($Selected | Where-Object { $null -ne $_.SizeBytes })
    $Frees = if ($Known.Count -eq $Selected.Count) { " This frees about $(Format-Size (($Known | Measure-Object SizeBytes -Sum).Sum))." } else { '' }
    $Answer = Show-Message ("Remove $($Selected.Count) profile(s) from this computer?`n`n$Names`n`n" +
        "Their documents, desktop, downloads, settings and app data on this computer are deleted permanently.$Frees " +
        "The user accounts are not deleted: if they sign in again, they start with a fresh profile.") -Buttons 'YesNo' -Icon Warning
    if ($Answer -ne 'Yes') { return }

    $script:Busy = $true
    foreach ($B in 'SelectOldButton', 'SelectNoneButton', 'RefreshButton', 'DeleteButton') { $Ui[$B].IsEnabled = $false }
    $Ui.Grid.IsReadOnly = $true
    $Ui.Progress.Visibility = 'Visible'; $Ui.Progress.Value = 0; $Ui.Progress.Maximum = $Selected.Count
    foreach ($Row in $Selected) { $Row.Status = 'Waiting to be removed...' }
    Write-Log "Removing $($Selected.Count) profile(s), chosen in the GUI by $([Security.Principal.WindowsIdentity]::GetCurrent().Name)."
    $script:DiskBefore = Update-DiskText
    if ($script:DiskBefore) { Write-Log "Disk before: $($script:DiskBefore.Text)" }
    $script:Work.Results = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $Targets = @($Selected | ForEach-Object { [PSCustomObject]@{ Sid = $_.Sid; UserName = $_.UserName; Folder = $_.Folder } })
    $script:DeleteJob = Start-Background -Script @'
foreach ($T in $Items) {
    $Work.Results.Enqueue([PSCustomObject]@{ Sid = $T.Sid; Result = 'Started'; Message = '' })
    $R = Remove-ProfileItem $T.Sid
    Write-Log "Remove $($T.UserName) [$($T.Sid)] $($T.Folder): $($R.Result).$(if ($R.Message -ne 'Removed.') { ' ' + $R.Message })"
    $Work.Results.Enqueue($R)
}
$Work.Results.Enqueue([PSCustomObject]@{ Sid = ''; Result = 'AllDone'; Message = '' })
'@ -Arguments @($script:Work, $Targets)
}

function Complete-Removal {
    Stop-Background $script:DeleteJob
    $script:DeleteJob = $null
    $script:Busy = $false
    $Ui.Progress.Visibility = 'Collapsed'
    $Ui.Grid.IsReadOnly = $false
    foreach ($B in 'SelectOldButton', 'SelectNoneButton', 'RefreshButton') { $Ui[$B].IsEnabled = $true }
    $Done = @($Rows | Where-Object { $_.Status -eq 'Removed.' })
    $Problems = @($Rows | Where-Object { $_.Status -like 'Could not remove:*' -or $_.Status -like 'Partly removed:*' })
    $Text = "Removed $($Done.Count) profile(s)."
    $DiskAfter = Update-DiskText
    if ($script:DiskBefore -and $DiskAfter) {
        $Freed = [Math]::Max(0, $DiskAfter.Free - $script:DiskBefore.Free)
        $Text += " Freed $(Format-Size $Freed) (drive $($DiskAfter.Drive) had $(Format-Size $script:DiskBefore.Free) free, now $(Format-Size $DiskAfter.Free))."
        Write-Log "Disk after: $($DiskAfter.Text). Freed $(Format-Size $Freed)."
    }
    if ($Problems) { $Text += "`n`n$($Problems.Count) had problems:`n" + (($Problems | ForEach-Object { "  - $($_.UserName): $($_.Status)" }) -join "`n") }
    Show-Message $Text -Icon $(if ($Problems) { 'Warning' } else { 'Information' }) | Out-Null
    # Removed rows disappear; rows with problems keep their message until the next refresh.
    foreach ($Row in $Done) { [void]$Rows.Remove($Row) }
    foreach ($Row in $Rows) { $Row.Selected = $false }
    $Ui.StatusText.Text = "$Text  Log: $script:LogFile" -replace "`n.*", ''
    Update-Summary
}

# Brings in background results (sizes, removal progress) on the window's own thread.
$Timer = New-Object System.Windows.Threading.DispatcherTimer
$Timer.Interval = [TimeSpan]::FromMilliseconds(250)
$Timer.Add_Tick({
    $Item = $null
    $Changed = $false
    while ($script:Work.Sizes.TryDequeue([ref]$Item)) {
        foreach ($Row in $Rows) { if ($Row.Sid -eq $Item.Sid) { $Row.SizeText = if ($null -ne $Item.Size) { Format-Size $Item.Size } else { '' }; $Row.SizeBytes = $Item.Size } }
        $Changed = $true
    }
    while ($script:Work.Results.TryDequeue([ref]$Item)) {
        if ($Item.Result -eq 'AllDone') { Complete-Removal; return }
        $Row = $Rows | Where-Object { $_.Sid -eq $Item.Sid } | Select-Object -First 1
        if (-not $Row) { continue }
        switch ($Item.Result) {
            'Started' { $Row.Status = 'Removing...'; $Ui.StatusText.Text = "Removing $($Row.UserName)..."; $Ui.Grid.ScrollIntoView($Row) }
            'Removed' { $Row.Status = 'Removed.'; $Ui.Progress.Value++ }
            'Failed' { $Row.Status = "Could not remove: $($Item.Message)"; $Ui.Progress.Value++ }
            default { $Row.Status = "Partly removed: $($Item.Message)"; $Ui.Progress.Value++ }
        }
    }
    if ($Changed) { Update-Summary }
})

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
    if ($script:Busy) {
        Show-Message 'Profiles are being removed. Please wait until it finishes.' -Icon Warning | Out-Null
        $e.Cancel = $true
        return
    }
    $Timer.Stop()
    $script:Work.Stop = $true
    Stop-Background $script:SizeJob
})
$Window.Add_ContentRendered({ Update-ProfileList })

Write-Log "Windows Profile Cleanup (GUI) started by $([Security.Principal.WindowsIdentity]::GetCurrent().Name) on $env:COMPUTERNAME."
$Timer.Start()
[void]$Window.ShowDialog()
#endregion
