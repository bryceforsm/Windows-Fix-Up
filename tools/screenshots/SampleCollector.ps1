$Queue = $args[0]
# Part of tools\screenshots\New-Screenshots.ps1. Stands in for the System details collector in the screenshot
# copy: generic sample rows (Contoso, documentation IP addresses), none of them read from this computer.
$script:Section = ''
function Start-Section([string]$Name) { $script:Section = $Name; $Queue.Enqueue(@{ Kind = 'Section'; Section = $Name }) }
function New-Field([string]$Label, [string]$Value, [string]$Tip = '', [double]$Share = -1) { if ("$Value".Trim()) { $F = @{ Label = $Label; Value = "$Value".Trim() }; if ($Tip) { $F.Tip = $Tip }; if ($Share -ge 0) { $F.Share = $Share }; $F } }
function Add-Item([string]$Name, [string]$Value, [string]$Level = 'Info', [string]$Detail = '', $Fields = $null, $Map = $null, $Usage = $null, $Grid = $null) {
    $Queue.Enqueue(@{ Kind = 'Item'; Section = $script:Section; Check = $Name; Name = $Name; Value = $Value; Level = $Level; Detail = $Detail; Fields = @($Fields | Where-Object { $_ }); Map = $Map; Table = ''; Probe = $null; Usage = $Usage; Tip = ''; Action = $null; Grid = $Grid })
}
Start-Section 'Computer and Windows'
Add-Item 'Computer' 'Dell Inc. Latitude 7440' 'Info' '' @((New-Field 'Computer name' 'DESKTOP-7Q2M4KD'), (New-Field 'Workgroup' 'WORKGROUP'), (New-Field 'BIOS' '1.14.1 from 2025-06-10 (1.5 years ago)'))
Add-Item 'Serial number' '5CD1234XYZ' 'Info' 'Also called the service tag. The computer maker asks for it for warranty, repairs and drivers.'
Add-Item 'Windows' 'Microsoft Windows 11 Pro 25H2 (build 26200.7462, 64-bit)' 'OK' '' @((New-Field 'Edition' 'Windows 11 Pro'), (New-Field 'Version' '25H2'), (New-Field 'Installed' '2025-03-14 (21 months ago)'), (New-Field 'Activation' 'Activated'), (New-Field 'Security updates until' '2027-10-12'))
Add-Item 'Management' 'Managed by an organization (Microsoft Intune)' 'Info' 'A work or school organization controls some settings, which is why they cannot be changed here. Resets of policies, network or Windows Update may be undone by it, or may cut off its access: check with its IT first.' @((New-Field 'Microsoft Entra ID' 'Joined (Contoso)'), (New-Field 'Device management' 'Microsoft Intune (MariaGarcia@contoso.com)'))
Add-Item 'Time since restart' '23 days 4 hours (since 12/8/2026 8:12 AM)' 'Warning' 'Windows has not restarted in a long time, and a restart clears many problems. Use Restart, not Shut down: with Fast Startup on, shutting down does not fully restart Windows.'
Add-Item 'Windows 11 requirements' 'All met' 'OK' 'Processor, memory, TPM 2.0, Secure Boot and UEFI all meet Microsoft''s requirements.'
Start-Section 'Processor'
Add-Item 'Processor' '13th Gen Intel(R) Core(TM) i7-1365U' 'Info' '' @((New-Field 'Cores' '10'), (New-Field 'Threads' '12'), (New-Field 'Base speed' '1.80 GHz'), (New-Field 'Virtualization' 'On'))
Add-Item 'Using the processor now' '9% for these 3' 'Info' '' @((New-Field '' 'ms-teams 4% (5 processes)' '' 0.4), (New-Field '' 'OneDrive 3%' '' 0.3), (New-Field '' 'msedge 2% (18 processes)' '' 0.2))
Start-Section 'Memory'
Add-Item 'Memory (RAM)' '16.0 GB' 'OK' '48% in use, 8.3 GB free.' @((New-Field 'Slots used' '2 of 2'), (New-Field 'DIMM A' '8.0 GB, DDR5, 5200 MT/s'), (New-Field 'DIMM B' '8.0 GB, DDR5, 5200 MT/s'))
Add-Item 'Using the most memory' '4.2 GB for these 4' 'Info' '' @((New-Field '' 'msedge 1.6 GB (18 processes)' '' 1.0), (New-Field '' 'ms-teams 1.1 GB (5 processes)' '' 0.7), (New-Field '' 'OUTLOOK 0.9 GB' '' 0.56), (New-Field '' 'explorer 0.6 GB' '' 0.38))
Start-Section 'Graphics and displays'
Add-Item 'Graphics' 'Intel(R) Iris(R) Xe Graphics (built in)' 'Info' '' @((New-Field 'Kind' 'Built into the processor (it uses the computer''s memory)'), (New-Field 'Driver' '31.0.101.5186 from Intel Corporation, dated 2026-10-14'), (New-Field 'Driver installed' "$((Get-Date).Date.AddDays(-1).AddHours(11).AddMinutes(12).ToString('yyyy-MM-dd HH:mm')) (yesterday)"), (New-Field 'DirectX' 'feature level 12_1'), (New-Field 'Displays' 'Built-in screen, Dell P2422H'))
Add-Item 'Using the graphics card now' '14% busy, 1.1 GB video memory in use' 'Info' 'Each program''s share of the graphics card, and its video memory. The desktop''s window manager (dwm) draws every window on the card, so it always uses some.' @((New-Field '' 'ms-teams 9.2%, 310 MB (5 processes)' '' 0.92), (New-Field '' 'msedge 3.1%, 420 MB (18 processes)' '' 0.31), (New-Field '' 'dwm 1.8%, 280 MB' '' 0.18))
Add-Item 'Displays' '2 connected' 'Note' 'Dell P2422H runs at 60 Hz but can do 75 Hz. Choose the higher rate in Settings > System > Display > Advanced display > Choose a refresh rate: motion looks smoother. If it is not offered, the cable or port may be the limit (HDMI 1.4, or an older DisplayPort cable).' @((New-Field 'Built-in screen' '14 inch, built in, 1920 x 1200 at 60 Hz, main display'), (New-Field 'Dell P2422H' '24 inch, HDMI, 1920 x 1080 at 60 Hz (can do 75 Hz)'))
Start-Section 'Power and sleep'
Add-Item 'Battery' '81% of its original capacity' 'OK' '' @((New-Field 'Charged' '64%, plugged in'), (New-Field 'Charge cycles' '212'))
Add-Item 'Screen and sleep' 'Screen off after 10 minutes, sleeps after 30 minutes (plugged in)' 'Info'
Start-Section 'Drives'
Add-Item 'Drive C: (Windows)' '61.2 GB free of 475.8 GB (13%)' 'Warning' 'Getting full. "Clean up junk files" and "Remove old Windows upgrade folders" can free space.' @((New-Field 'File system' 'NTFS')) -Usage @{ Size = 475.8GB; Free = 61.2GB }
Add-Item 'Reading and writing the most' '14.2 MB/s for these 4' 'Info' 'Each program''s reads and writes a second, to files on the drives. Windows counts what it sends and receives over the network here too.' @((New-Field '' 'MsMpEng 9.8 MB/s' '' 1.0), (New-Field '' 'SearchIndexer 2.6 MB/s' '' 0.27), (New-Field '' 'OneDrive 1.3 MB/s' '' 0.13), (New-Field '' 'msedge 0.5 MB/s (18 processes)' '' 0.05))
$Map = @{ Size = 476.9GB; Parts = @(
    @{ Kind = 'System'; Title = 'EFI system'; Size = 260MB }
    @{ Kind = 'System'; Title = 'Reserved'; Size = 16MB }
    @{ Kind = 'Data'; Title = 'C:'; Label = 'Windows'; Size = 475.8GB; Free = 61.2GB; FileSystem = 'NTFS' }
    @{ Kind = 'Recovery'; Title = 'Recovery'; Size = 990MB }) }
Add-Item 'Disk 0 partitions' 'Samsung PM9A1 NVMe 512GB, 476.9 GB, GPT' 'Info' '' @((New-Field 'EFI system' '260 MB'), (New-Field 'C:' 'Windows, NTFS, 475.8 GB, 61.2 GB free'), (New-Field 'Recovery' '990 MB')) -Map $Map
Add-Item 'Disk health' 'Samsung PM9A1 NVMe 512GB: healthy, 4% worn' 'OK'
Add-Item 'BitLocker' 'Drive C: encrypted, protection on' 'OK' 'A copy of the recovery key is saved to the work or school account.'
Start-Section 'Crashes and stability'
$Crash = (Get-Date).Date.AddDays(-9).Add([timespan]'16:03')
Add-Item 'Blue screens (30 days)' "1, last on $($Crash.ToString('g'))" 'Problem' 'Most likely cause: Netwtw14.sys (Intel(R) Wireless WiFi Link Driver, by Intel Corporation, version 23.60.0.7). Update it from the computer maker''s or the device maker''s website, or roll it back in Device Manager if the blue screens started after it was updated. What the stop code usually comes from: DRIVER_IRQL_NOT_LESS_OR_EQUAL, a driver. Crash details: 1 file(s) in C:\Windows\Minidump.' @((New-Field $Crash.ToString('g') 'DRIVER_IRQL_NOT_LESS_OR_EQUAL (0x000000D1), caused by Netwtw14.sys' 'A driver tried to read memory it could not use at that moment. Parameters: 0x10, 0x2, 0x0, 0xFFFFF80642A1C3B0. Also involved: ndis.sys.'))
Add-Item 'Program crashes (7 days)' 'Photos.exe x3, OneDrive.exe x1' 'Warning' 'A program that crashes again and again may need an update or a reinstall.' @((New-Field 'Photos.exe' 'C:\Program Files\WindowsApps\Microsoft.Windows.Photos\Photos.exe'))
Add-Item 'Hardware errors (30 days)' 'None' 'OK'
Start-Section 'Updates and recent changes'
Add-Item 'Last update installed' '2026-12-09 (22 days ago)' 'OK' '' @((New-Field '2026-12-09' '2026-12 Cumulative Update for Windows 11 Version 25H2'))
Add-Item 'Failed updates (30 days)' 'None' 'OK'
Start-Section 'Devices and drivers'
# Devices: a generic sample, with one turned off and some of Windows' internal parts.
$DeviceSample = @(
    @('Intel(R) Iris(R) Xe Graphics', 'Display', 'Intel Corporation', 'Inside'), @('Intel(R) Wi-Fi 6E AX211 160MHz', 'Network', 'Intel Corporation', 'Inside'),
    @('Realtek(R) Audio', 'Sound', 'Realtek', 'Inside'), @('Speakers (Realtek(R) Audio)', 'Sound', 'Microsoft', ''), @('Headset (Jabra Evolve2 65)', 'Sound', 'Microsoft', ''),
    @('Jabra Evolve2 65', 'Bluetooth', 'Microsoft', 'Bluetooth'), @('Logitech USB Receiver', 'Input', 'Logitech', 'USB'), @('HP LaserJet Pro M404', 'Printer', 'HP', 'USB'),
    @('Integrated Webcam', 'Camera', 'Microsoft', 'USB'), @('Goodix fingerprint', 'Sign-in', 'Goodix', 'USB'), @('Dell P2422H', 'Monitor', 'Dell', 'Display cable'),
    @('Samsung SSD 980 PRO 1TB', 'Drive', 'Standard', 'Inside'), @('Standard NVM Express Controller', 'Storage', 'Standard', 'Inside'),
    @('Synaptics HID Touchpad', 'Input', 'Synaptics', 'Built in'), @('Trusted Platform Module 2.0', 'Security', 'Microsoft', 'Built in'), @('DisplayLink USB Device', 'Display', 'DisplayLink', 'USB'),
    @('Intel(R) Wireless Bluetooth(R)', 'Bluetooth', 'Intel Corporation', 'USB'), @('Microsoft Bluetooth LE Enumerator', 'Bluetooth', 'Microsoft', 'Built in', 1), @('Realtek PCIE CardReader', 'Card reader', 'Realtek', 'Inside', 0, 22),
    @('Intel(R) Core(TM) Ultra 7 165U', 'Processor', 'Intel', 'Built in', 1), @('PCI Express Root Port', 'System', 'Standard', 'Inside', 1), @('WAN Miniport (IKEv2)', 'Network', 'Microsoft', 'Software', 1),
    @('Generic volume', 'Volume', 'Microsoft', 'Software', 1), @('HID-compliant mouse', 'Mouse', 'Microsoft', 'USB', 1), @('USB Root Hub (USB 3.0)', 'USB', 'Standard', 'Inside', 1))
$DeviceGrid = @{ Noun = 'devices'; Filter = $true; Sort = @{ Key = 'Kind' }
    Extra = @{ Text = "Windows' internal parts"; Tip = 'The parts Windows makes for itself and the computer''s own plumbing.' }
    Columns = @(@{ Key = 'Name'; Title = 'Device'; Star = 2.4; Min = 180 }, @{ Key = 'Kind'; Title = 'Kind'; Width = 110 }, @{ Key = 'Maker'; Title = 'Maker'; Star = 1.0; Min = 90 },
        @{ Key = 'Via'; Title = 'Connection'; Hint = 'connection'; Width = 110 }, @{ Key = 'Status'; Title = 'Status'; Star = 1.0; Min = 90 })
    Rows = @(foreach ($D in $DeviceSample) { $R = @{ Name = $D[0]; Kind = $D[1]; Maker = $D[2]; Via = $D[3]; Status = $(if ($D[5] -eq 22) { 'Turned off' } else { 'Working' }); _Extra = [bool]$D[4]; _Tip = $D[0] }
        if ($D[5] -eq 22) { $R._Badge = @{ Text = 'Turned off'; Level = 'Info'; Tip = 'Turned off in Device Manager.' } }
        $R }) }
Add-Item 'Devices' "All $($DeviceSample.Count - 1) working, 1 turned off" 'OK' 'Every device connected now. Click a heading to sort by it.' @((New-Field 'Realtek PCIE CardReader' 'Turned off')) -Grid $DeviceGrid
# Drivers: a generic sample (installed dates relative to today, so some are always new).
$DriverSample = @(
    @('Intel(R) Iris(R) Xe Graphics', 'Display', 'Intel Corporation', '32.0.101.6078', '2024-10-18', 4), @('Intel(R) Wi-Fi 6E AX211 160MHz', 'Network', 'Intel', '23.90.0.9', '2024-09-05', 41),
    @('Realtek(R) Audio', 'Sound', 'Realtek Semiconductor Corp.', '6.0.9655.1', '2024-03-12', 388), @('Intel(R) Smart Sound Technology for Digital Microphones', 'Sound', 'Intel', '20.40.11428.4', '2023-05-22', 388),
    @('Realtek PCIE CardReader', 'Card reader', 'Realtek', '10.0.19041.31230', '2019-06-27', 502), @('Synaptics HID Touchpad', 'Input', 'Synaptics', '19.5.35.108', '2020-11-02', 502),
    @('Intel(R) Serial IO I2C Host Controller - 51E8', 'System', 'Intel', '30.100.2237.28', '2022-09-09', 502), @('Intel(R) Management Engine Interface #1', 'System', 'Intel', '2406.5.5.0', '2024-06-12', 96),
    @('Dell Peripheral Manager', 'Software', 'Dell Inc', '1.7.6.0', '2024-08-20', 41), @('Goodix fingerprint', 'Sign-in', 'Goodix', '3.12.20.720', '2023-11-30', 388),
    @('DisplayLink USB Device', 'Display', 'DisplayLink Corp.', '11.5.6.6', '2024-11-21', 1), @('Intel(R) Wireless Bluetooth(R)', 'Bluetooth', 'Intel Corporation', '23.90.0.5', '2024-09-05', 41))
$WindowsSample = @(@('Standard NVM Express Controller', 'Storage', '10.0.26100.1'), @('HID Keyboard Device', 'Keyboard', '10.0.26100.1'), @('USB Root Hub (USB 3.0)', 'USB', '10.0.26100.2454'),
    @('Generic PnP Monitor', 'Monitor', '10.0.26100.1'), @('Microsoft ACPI-Compliant System', 'System', '10.0.26100.2454'), @('WAN Miniport (IKEv2)', 'Network', '10.0.26100.1'))
$DriverGrid = @{ Noun = 'drivers'; New = 'Installed'; Filter = $true; Sort = @{ Key = 'Installed'; Down = $true }
    Extra = @{ Text = "Windows' own drivers"; Tip = 'The drivers that come with Windows, from Microsoft. Windows Update keeps them up to date.' }
    Columns = @(@{ Key = 'Name'; Title = 'Device'; Star = 2.6; Min = 180 }, @{ Key = 'Kind'; Title = 'Kind'; Width = 86 }, @{ Key = 'Maker'; Title = 'Maker'; Star = 1.0; Min = 90 }, @{ Key = 'Version'; Title = 'Version'; Kind = 'Version'; Width = 116; Down = $true },
        @{ Key = 'Date'; Title = 'Driver date'; Kind = 'Date'; Width = 98 }, @{ Key = 'Installed'; Title = 'Installed'; Kind = 'Date'; Width = 96; Down = $true })
    Rows = @(foreach ($D in $DriverSample) { $R = @{ Name = $D[0]; Kind = $D[1]; Maker = $D[2]; Version = $D[3]; Date = $D[4]; Installed = (Get-Date).Date.AddDays(-$D[5]).ToString('yyyy-MM-dd'); _Tip = "$($D[0])`nDriver by $($D[2]), version $($D[3])" }
            if ([datetime]$D[4] -lt (Get-Date).AddYears(-5)) { $R._Badge = @{ Text = 'Old'; Pill = 'older than 5 years'; Level = 'Info'; Tip = 'Its driver is more than 5 years old.' } }
            if ($D[0] -like 'Goodix*') { $R._Badge = @{ Text = 'Unsigned'; Level = 'Warning'; Tip = 'Its driver is not signed.' } }
            $R }) +
        @(foreach ($D in $WindowsSample) { @{ Name = $D[0]; Kind = $D[1]; Maker = 'Microsoft'; Version = $D[2]; Date = '2006-06-21'; Installed = ''; _Extra = $true } }) }
Add-Item 'Drivers' "$($DriverSample.Count) from other makers, $($WindowsSample.Count) of Windows' own" 'Info' 'The drivers from other makers: the ones that go wrong, and the ones the computer maker''s update tool updates. Click a heading to sort by it.' @($DriverSample | ForEach-Object { New-Field $_[0] "$($_[2]), $($_[3])" }) -Grid $DriverGrid
# Sound devices: a generic sample (name, kind, card, status, volume, default: 1 everything, 2 calls; extra: not connected).
$SoundSample = @(
    @('Speakers', 'Speakers', 'Realtek(R) Audio', 'On', 45, 1), @('Headphones', 'Headphones', 'Realtek(R) Audio', 'Unplugged', $null, 0), @('Headset', 'Headset', 'Jabra Evolve2 65', 'On', 60, 2),
    @('Dell P2422H', 'Display (HDMI)', 'Intel(R) Display Audio', 'On', 100, 0), @('Microphone Array', 'Microphone', 'Intel(R) Smart Sound Technology for Digital Microphones', 'On', 80, 1),
    @('Headset Microphone', 'Headset mic', 'Jabra Evolve2 65', 'On', 72, 2), @('Stereo Mix', 'Input', 'Realtek(R) Audio', 'Turned off', $null, 0),
    @('LG HDR 4K', 'Display (HDMI)', 'Intel(R) Display Audio', 'Not connected', $null, 0), @('Headphones', 'Headphones', 'WH-1000XM4', 'Not connected', $null, 0))
$SoundGrid = @{ Noun = 'sound devices'; Filter = $true; Sort = @{ Key = 'Kind' }
    Extra = @{ Text = 'devices not connected now'; Tip = 'Sound devices Windows remembers that are not connected now.' }
    Columns = @(@{ Key = 'Name'; Title = 'Device'; Star = 1.6; Min = 160 }, @{ Key = 'Kind'; Title = 'Kind'; Width = 112 }, @{ Key = 'Card'; Title = 'On'; Hint = 'sound card'; Star = 1.4; Min = 110 },
        @{ Key = 'State'; Title = 'Status'; Width = 112 }, @{ Key = 'Volume'; Title = 'Volume'; Kind = 'Number'; Width = 84; Down = $true })
    Rows = @(foreach ($S in $SoundSample) { $R = @{ _Key = "$($S[0])|$($S[2])"; Name = $S[0]; Kind = $S[1]; Card = $S[2]; State = $S[3]; _NotNew = $true; _Extra = $S[3] -eq 'Not connected'; _Tip = "$($S[0]) ($($S[2]))" }
        if ($null -ne $S[4]) { $R.Volume = $S[4]; $R._Text = @{ Volume = "$($S[4])%" } }
        $R._Badge = @(if ($S[5] -eq 1) { @{ Text = 'Default'; Pill = 'default'; Level = 'Ok'; Tip = 'The default.' } }; if ($S[5] -eq 2) { @{ Text = 'Calls'; Pill = 'default for calls'; Level = 'Info'; Tip = 'The default for calls.' } }; if ($S[3] -eq 'Turned off') { @{ Text = 'Turned off'; Level = 'Info'; Tip = 'Turned off.' } })
        $R }) }
Add-Item 'Sound' 'Speakers (Realtek(R) Audio), 45%; microphone: Microphone Array, level 80%' 'OK' 'Every speaker, headphone and microphone Windows knows (3 outputs and 2 inputs on, 1 turned off) is in the table: click a heading to sort by it.' @($SoundSample | Where-Object { $_[3] -eq 'On' } | ForEach-Object { New-Field $_[0] "$($_[1]), $($_[2])" }) -Grid $SoundGrid
# Cameras: a generic sample, with the infrared camera Windows Hello uses and a webcam on a dock.
$CameraSample = @(@('Integrated Webcam', 'Camera', 'USB', 'Realtek', '10.0.22000.20302', '2024-05-14'), @('Integrated IR Webcam', 'Infrared (Windows Hello)', 'USB', 'Realtek', '10.0.22000.20302', '2024-05-14'),
    @('Logitech BRIO', 'Camera', 'USB', 'Logitech', '10.0.26100.1', '2006-06-21'))
$CameraGrid = @{ Noun = 'cameras'; Sort = @{ Key = 'Name' }
    Columns = @(@{ Key = 'Name'; Title = 'Camera'; Star = 1.8; Min = 160 }, @{ Key = 'Via'; Title = 'Connection'; Hint = 'connection'; Width = 96 }, @{ Key = 'Maker'; Title = 'Maker'; Star = 1.0; Min = 90 },
        @{ Key = 'Version'; Title = 'Driver'; Kind = 'Version'; Width = 124; Down = $true }, @{ Key = 'Date'; Title = 'Driver date'; Kind = 'Date'; Width = 98 }, @{ Key = 'State'; Title = 'Status'; Star = 1.0; Min = 90 })
    Rows = @(foreach ($C in $CameraSample) { $R = @{ _Key = $C[0]; Name = $C[0]; Kind = $C[1]; Via = $C[2]; Maker = $C[3]; Version = $C[4]; Date = $C[5]; State = 'Working'; _NotNew = $true; _Tip = $C[0] }
        if ($C[1] -like 'Infrared*') { $R._Badge = @{ Text = 'Face sign-in'; Level = 'Ok'; Tip = 'Windows Hello uses it to sign in with your face.' } }
        $R }) }
Add-Item 'Camera' 'Integrated Webcam, Integrated IR Webcam, Logitech BRIO' 'OK' 'A black picture with a camera that works: check for a privacy shutter over the lens or a camera key on the keyboard.' @($CameraSample | ForEach-Object { New-Field 'Camera' "$($_[0]): working" }) -Grid $CameraGrid
# Printers: a generic sample, with a print server's printers for one account and one for another.
$PrinterSample = @(
    @('HP LaserJet Pro M404', 'Ready', 2, 'USB', 'Everyone', 'HP Universal Printing PCL 6', 1), @('Microsoft Print to PDF', 'Ready', 0, 'Saves a file', 'Everyone', 'Microsoft Print To PDF'),
    @('\\PRINT01\Floor2-Color', 'Offline', 0, 'Print server', 'MariaGarcia', 'Xerox Global Print Driver PCL6'), @('\\PRINT01\Lobby', 'Ready', 0, 'Print server', 'Everyone', 'Canon Generic Plus PCL6'),
    @('\\PRINT01\HR-Mono', "Another account's", 0, 'Print server', 'it-admin', ''))
$PrinterGrid = @{ Noun = 'printers'; Sort = @{ Key = 'Name' }
    Columns = @(@{ Key = 'Name'; Title = 'Printer'; Star = 1.6; Min = 160 }, @{ Key = 'State'; Title = 'Status'; Width = 116 }, @{ Key = 'Waiting'; Title = 'Waiting'; Kind = 'Number'; Width = 76; Down = $true },
        @{ Key = 'Via'; Title = 'Connection'; Hint = 'connection'; Width = 104 }, @{ Key = 'For'; Title = 'For'; Hint = 'account'; Width = 100 }, @{ Key = 'Driver'; Title = 'Driver'; Star = 1.2; Min = 90 })
    Rows = @(foreach ($P in $PrinterSample) { $R = @{ _Key = $P[0]; Name = $P[0]; State = $P[1]; Waiting = $P[2]; Via = $P[3]; For = $P[4]; Driver = $P[5]; _NotNew = $true; _Tip = $P[0] }
        $R._Badge = @(if ($P[6]) { @{ Text = 'Default'; Pill = 'default'; Level = 'Ok'; Tip = 'The printer apps use unless another is picked.' } }; if ($P[1] -eq 'Offline') { @{ Text = 'Offline'; Level = 'Warning'; Tip = 'Windows cannot reach it.' } })
        $R }) }
Add-Item 'Printers' '4, default: HP LaserJet Pro M404; 1 more for other accounts' 'Note' '2 documents are waiting to print.' @($PrinterSample | ForEach-Object { New-Field $_[0] $_[1] }) -Grid $PrinterGrid
Start-Section 'Security'
Add-Item 'Antivirus' 'Microsoft Defender Antivirus' 'OK' '' @((New-Field 'Definitions' 'Updated today'))
Add-Item 'Firewall' 'On for all networks' 'OK'
Add-Item 'Microsoft Defender' 'Real-time protection on, quick scan today' 'OK' '' @((New-Field 'Last quick scan' 'Today'), (New-Field 'Last full scan' '2026-11-02 (2 months ago)'), (New-Field 'Tamper protection' 'On'))
Add-Item 'Windows Hello' 'Set up by MariaGarcia' 'Info' '' @((New-Field 'Face recognition' 'Available (a Windows Hello camera)'), (New-Field 'Fingerprint' 'Available'))
$FailAgo = { param($Days, $Hours) (Get-Date).Date.AddDays(-$Days).AddHours($Hours).ToString('yyyy-MM-dd HH:mm') }
$FailRows = @(
    @{ Account = 'AzureAD\MariaGarcia'; Attempts = 3; Last = (& $FailAgo 1 8.5); Reason = 'wrong password'; How = 'unlocking, Edge asking for the Windows password'; From = ''; _Tip = "How: unlocking x1, Edge asking for the Windows password x2`n2 by a browser asking for the Windows password, not a sign-in to Windows"
       _Badge = @{ Text = 'Browser'; Pill = 'asked by a browser'; Level = 'Info'; Tip = 'A browser asked for the Windows password before showing or filling a saved password or card. Not someone signing in to Windows.' } }
    @{ Account = 'CONTOSO\it-admin'; Attempts = 24; Last = (& $FailAgo 0 7.2); Reason = 'wrong password'; How = 'over the network'; From = '192.0.2.44'; _Tip = "How: over the network x24`n24 from another computer or Remote Desktop: 192.0.2.44 x24"
       _Badge = @(@{ Text = 'Locked out'; Pill = 'locked out'; Level = 'Warning'; Tip = 'Windows blocked this account for a while after too many wrong passwords in a row.' },
                  @{ Text = 'Many'; Pill = 'with many attempts'; Level = 'Warning'; Tip = '24 times in 7 days.' },
                  @{ Text = 'Remote'; Pill = 'from another computer|from other computers'; Level = 'Info'; Tip = 'Tried over the network, from 192.0.2.44.' }) }
    @{ Account = 'admin'; Attempts = 6; Last = (& $FailAgo 3 3.1); Reason = 'no such account'; How = 'Remote Desktop'; From = '203.0.113.9'
       _Badge = @(@{ Text = 'Unknown name'; Pill = 'name that does not exist|names that do not exist'; Level = 'Warning'; Tip = 'No account has this name here.' },
                  @{ Text = 'Remote'; Pill = 'from another computer|from other computers'; Level = 'Info'; Tip = 'Tried over Remote Desktop, from 203.0.113.9.' }) }
    @{ Account = 'test'; Attempts = 2; Last = (& $FailAgo 3 3.2); Reason = 'no such account'; How = 'Remote Desktop'; From = '203.0.113.9'
       _Badge = @(@{ Text = 'Unknown name'; Pill = 'name that does not exist|names that do not exist'; Level = 'Warning'; Tip = 'No account has this name here.' },
                  @{ Text = 'Remote'; Pill = 'from another computer|from other computers'; Level = 'Info'; Tip = 'Tried over Remote Desktop, from 203.0.113.9.' }) })
Add-Item 'Failed sign-ins (7 days)' '35 failed sign-ins, 1 account(s) locked out' 'Warning' 'Sign-ins were tried with account names that do not exist.' @($FailRows | ForEach-Object { New-Field $_.Account "$($_.Attempts) times" }) -Grid @{ Noun = 'accounts'; Filter = $true; Sort = @{ Key = 'Attempts'; Down = $true }
    Columns = @(@{ Key = 'Account'; Title = 'Account'; Star = 1.5; Min = 110 }, @{ Key = 'Attempts'; Title = 'Attempts'; Kind = 'Number'; Width = 82; Down = $true }, @{ Key = 'Last'; Title = 'Last'; Kind = 'Date'; Width = 128; Down = $true }, @{ Key = 'Reason'; Title = 'Why'; Star = 1.0; Min = 110 }, @{ Key = 'From'; Title = 'From'; Star = 1.0; Min = 96 }); Rows = $FailRows }
Start-Section 'Browsers'
$Reads = @{ Text = 'All sites'; Pill = 'can read every site'; Level = 'Info'; Tip = 'It may read and change every page you open.' }
$ExtRows = @(
    @{ Name = 'Microsoft Editor'; Browser = 'Edge'; For = 'MariaGarcia'; Source = 'Edge Add-ons'; Added = (Get-Date).Date.AddDays(-140).ToString('yyyy-MM-dd'); Version = '1.0.52'; _Tip = 'ID: sample1'; _Badge = $Reads }
    @{ Name = 'Contoso Password Manager'; Browser = 'Edge'; For = 'MariaGarcia'; Source = 'added by an organization policy'; Added = (Get-Date).Date.AddDays(-300).ToString('yyyy-MM-dd'); Version = '4.12.0'; _Tip = 'ID: sample2'; _Badge = @(@{ Text = 'Forced'; Pill = 'forced by policy'; Level = 'Info'; Tip = 'Installed by a policy.' }, $Reads) }
    @{ Name = 'Coupon Helper'; Browser = 'Chrome'; For = 'MariaGarcia'; Source = 'added by another program'; Added = (Get-Date).Date.AddDays(-6).ToString('yyyy-MM-dd'); Version = '2.3.1'; _Tip = 'ID: sample3'; _Badge = @(@{ Text = 'Not from the store'; Pill = 'not from the store'; Level = 'Warning'; Tip = 'Added by another program.' }, $Reads) }
    @{ Name = 'Grammar Check'; Browser = 'Edge'; For = 'MariaGarcia'; Source = 'Edge Add-ons'; Added = (Get-Date).Date.AddDays(-420).ToString('yyyy-MM-dd'); Version = '14.1'; _Dim = $true; _Tip = 'ID: sample4'; _Badge = @{ Text = 'Off'; Pill = 'turned off'; Level = 'Info'; Tip = 'Turned off in the browser.' } }
    @{ Name = 'Google Docs Offline'; Browser = 'Chrome'; For = 'it-admin'; Source = 'added by Chrome itself'; Added = (Get-Date).Date.AddDays(-90).ToString('yyyy-MM-dd'); Version = '1.88.1'; _Tip = 'ID: sample5' }
    @{ Name = 'uBlock Origin'; Browser = 'Firefox'; For = 'it-admin'; Source = 'Firefox Add-ons'; Added = (Get-Date).Date.AddDays(-35).ToString('yyyy-MM-dd'); Version = '1.61.2'; _Tip = 'ID: sample6'; _Badge = $Reads })
Add-Item 'Browser extensions' '5 on, 1 off for 2 accounts; not from the store: Coupon Helper' 'Warning' 'These did not come from the browser''s store.' @($ExtRows | ForEach-Object { New-Field "$($_.Name) ($($_.Browser), $($_.For))" $_.Source }) -Grid @{ Noun = 'extensions'; New = 'Added'; Filter = $true; Sort = @{ Key = 'Name' }
    Columns = @(@{ Key = 'Name'; Title = 'Name'; Star = 2.0; Min = 150 }, @{ Key = 'Browser'; Title = 'Browser'; Width = 74 }, @{ Key = 'For'; Title = 'For'; Hint = 'account'; Width = 96 }, @{ Key = 'Source'; Title = 'Came from'; Star = 1.2; Min = 100 },
        @{ Key = 'Added'; Title = 'Added'; Kind = 'Date'; Width = 96; Down = $true }); Rows = $ExtRows }
Start-Section 'Accounts and groups'
Add-Item 'Signed in' 'AzureAD\MariaGarcia' 'Info'
Add-Item 'Administrators' 'AzureAD\MariaGarcia, CONTOSO\it-admin' 'Info'
# Local groups: a generic sample (group, member, kind, about).
$GroupSample = @(
    @('Administrators', 'Administrator', 'Local account', 'Administrators have complete and unrestricted access to the computer/domain'),
    @('Administrators', 'AzureAD\MariaGarcia', 'Microsoft Entra', 'Administrators have complete and unrestricted access to the computer/domain'),
    @('Administrators', 'CONTOSO\it-admin', 'Domain', 'Administrators have complete and unrestricted access to the computer/domain'),
    @('Administrators', 'Unknown account (S-1-5-21-1004336348-1177238915-682003330-1105), probably deleted', 'Deleted account', 'Administrators have complete and unrestricted access to the computer/domain'),
    @('Remote Desktop Users', 'CONTOSO\Helpdesk', 'Domain', 'Members in this group are granted the right to logon remotely'),
    @('Users', 'Authenticated Users', 'Built-in', 'Users are prevented from making accidental or intentional system-wide changes'),
    @('Users', 'INTERACTIVE', 'Built-in', 'Users are prevented from making accidental or intentional system-wide changes'),
    @('Guests', 'Guest', 'Local account', 'Guests have the same access as members of the Users group by default'),
    @('Backup Operators', '', '', 'Backup Operators can override security restrictions for the sole purpose of backing up or restoring files'),
    @('Hyper-V Administrators', '', '', 'Members of this group have complete and unrestricted access to all features of Hyper-V.'))
$GroupGrid = @{ Noun = 'memberships'; Filter = $true; Sort = @{ Key = 'Group' }
    Extra = @{ Text = 'groups with no members'; Tip = 'The groups Windows makes that nobody is in.' }
    Columns = @(@{ Key = 'Member'; Title = 'Member'; Star = 1.5; Min = 160 }, @{ Key = 'Group'; Title = 'Group'; Star = 1.1; Min = 120 }, @{ Key = 'Kind'; Title = 'Kind'; Width = 124 }, @{ Key = 'About'; Title = 'About the group'; Hint = 'description'; Star = 1.6; Min = 100 })
    Rows = @(foreach ($G in $GroupSample) { $Empty = -not $G[1]
        $R = @{ Group = $G[0]; Member = $(if ($Empty) { '(no members)' } else { $G[1] }); Kind = $G[2]; About = $G[3]; _NotNew = $true; _Extra = $Empty; _Dim = $Empty; _Tip = "$($G[0]): $($G[1])" }
        $R._Badge = @(if ($G[0] -eq 'Administrators') { @{ Text = 'Administrator'; Pill = 'in Administrators'; Level = 'Warning'; Tip = 'It can change anything on this computer.' } }; if ($G[0] -eq 'Remote Desktop Users') { @{ Text = 'Remote Desktop'; Pill = 'in Remote Desktop Users'; Level = 'Info'; Tip = 'It can sign in with Remote Desktop.' } }; if ($G[2] -eq 'Deleted account') { @{ Text = 'Deleted account'; Pill = 'deleted account|deleted accounts'; Level = 'Warning'; Tip = 'An account that no longer exists.' } })
        $R }) }
Add-Item 'Local groups' '4 groups with members, 8 memberships; Administrators: Administrator, AzureAD\MariaGarcia, CONTOSO\it-admin' 'Info' 'Who is in each group on this computer. Click a heading to sort by it, or type a group''s name in the filter to see who is in it.' @($GroupSample | Where-Object { $_[1] } | ForEach-Object { New-Field $_[0] $_[1] }) -Grid $GroupGrid
$ProfRows = @(
    @{ User = 'AzureAD\MariaGarcia'; Type = 'Microsoft Entra'; Email = 'MariaGarcia@contoso.com'; Used = (Get-Date).Date.ToString('yyyy-MM-dd'); Notes = 'in use now'; _Folder = 'C:\Users\MariaGarcia'; _Tip = 'Folder: C:\Users\MariaGarcia'; _Badge = @{ Text = 'In use'; Pill = 'in use now'; Level = 'Ok'; Tip = 'Signed in now.' } }
    @{ User = 'CONTOSO\it-admin'; Type = 'Domain'; Email = ''; Used = (Get-Date).Date.AddDays(-12).ToString('yyyy-MM-dd'); Notes = ''; _Folder = 'C:\Users\it-admin'; _Tip = 'Folder: C:\Users\it-admin' }
    @{ User = 'DESKTOP-7Q2M4KD\Setup'; Type = 'Local'; Email = ''; Used = (Get-Date).Date.AddDays(-410).ToString('yyyy-MM-dd'); Notes = ''; _Folder = 'C:\Users\Setup'; _Tip = 'Folder: C:\Users\Setup'; _Badge = @{ Text = 'Unused'; Pill = 'not used in 90 days'; Level = 'Info'; Tip = 'Not used in 90 days or more' } }
    @{ User = '(unknown) PC-0142-temp'; Type = 'Domain'; Email = ''; Used = (Get-Date).Date.AddDays(-230).ToString('yyyy-MM-dd'); Notes = 'account not found'; _Folder = 'C:\Users\PC-0142-temp'; _Tip = 'Folder: C:\Users\PC-0142-temp'; _Badge = @(@{ Text = 'Account gone'; Pill = 'account gone|accounts gone'; Level = 'Warning'; Tip = 'Its account cannot be found.' }, @{ Text = 'Unused'; Pill = 'not used in 90 days'; Level = 'Info'; Tip = 'Not used in 90 days or more' }) }
    @{ User = '(orphaned folder) jsmith.old'; Type = 'Orphaned folder'; Email = ''; Used = (Get-Date).Date.AddDays(-700).ToString('yyyy-MM-dd'); Notes = 'no profile uses it'; _Folder = 'C:\Users\jsmith.old'; _Tip = 'Folder: C:\Users\jsmith.old'; _Badge = @{ Text = 'Orphaned'; Pill = 'orphaned folder|orphaned folders'; Level = 'Warning'; Tip = 'A folder no profile uses.' } })
Add-Item 'User profiles' '4 profiles, 2 not used in 90 days, 1 orphaned folder' 'Note' 'Every profile stored on this computer; oldest first.' @($ProfRows | ForEach-Object { New-Field $_.User "last used $($_.Used)" }) -Grid @{ Noun = 'profiles'; Filter = $true; Sort = @{ Key = 'Used'; Down = $false }
    Columns = @(@{ Key = 'User'; Title = 'User'; Star = 2.0 }, @{ Key = 'Type'; Title = 'Account type'; Width = 140 }, @{ Key = 'Email'; Title = 'Email'; Star = 1.3 }, @{ Key = 'Used'; Title = 'Last used'; Kind = 'Date'; Width = 110 }); Rows = $ProfRows }
Start-Section 'Network'
Add-Item 'Wi-Fi' 'Intel(R) Wi-Fi 6E AX211 160MHz, 1.2 Gbps, Public network' 'OK' '' @((New-Field 'Wi-Fi network' 'CONTOSO-Guest'), (New-Field 'Network type' 'Public (CONTOSO-Guest): this computer is hidden from other devices on the network, and file and printer sharing are off: right for cafes and hotels, but other devices at home cannot reach it. Change it in Settings > Network and internet > the connection''s Properties.'), (New-Field 'IPv4 address' '198.51.100.42'), (New-Field 'Gateway' '198.51.100.1'), (New-Field 'DNS servers' '198.51.100.1'))
# All network adapters: a generic sample (documentation addresses, made-up MAC addresses).
$AdapterSample = @(
    @('Wi-Fi', 'Intel(R) Wi-Fi 6E AX211 160MHz', 'Wi-Fi', 'Connected', 1.2e9, '1.2 Gbps', '192.0.2.44', '3C-21-9C-4A-7E-10', 1),
    @('Ethernet', 'Intel(R) Ethernet Connection (16) I219-LM', 'Ethernet', 'Not connected', $null, '', '', '3C-21-9C-4A-7E-11', 1),
    @('Ethernet 2', 'Realtek USB GbE Family Controller', 'Ethernet', 'Not connected', $null, '', '', '00-E0-4C-68-12-3A', 1),
    @('Bluetooth Network Connection', 'Bluetooth Device (Personal Area Network)', 'Bluetooth', 'Not connected', $null, '', '', '3C-21-9C-4A-7E-14', 1),
    @('CONTOSO VPN', 'Cisco AnyConnect Secure Mobility Client Virtual Miniport Adapter', 'VPN', 'Connected', 1e9, '1 Gbps', '198.51.100.23', '00-05-9A-3C-7A-00', 0),
    @('vEthernet (Default Switch)', 'Hyper-V Virtual Ethernet Adapter', 'Virtual', 'Not connected', $null, '', '', '00-15-5D-01-23-45', 0))
$AdapterGrid = @{ Noun = 'adapters'; Filter = $true; Sort = @{ Key = 'State' }
    Extra = @{ Text = 'virtual adapters not connected'; Tip = 'Adapters made by software that are not connected now.' }
    Columns = @(@{ Key = 'Name'; Title = 'Adapter'; Star = 1.0; Min = 120 }, @{ Key = 'Desc'; Title = 'Hardware'; Star = 1.4; Min = 100 }, @{ Key = 'Kind'; Title = 'Kind'; Width = 76 }, @{ Key = 'State'; Title = 'Status'; Width = 100 },
        @{ Key = 'Speed'; Title = 'Speed'; Kind = 'Number'; Width = 84; Down = $true }, @{ Key = 'Ip'; Title = 'IPv4'; Hint = 'address'; Width = 108 }, @{ Key = 'Mac'; Title = 'MAC address'; Hint = 'MAC'; Width = 132 })
    Rows = @(foreach ($A in $AdapterSample) { $R = @{ _Key = $A[0]; Name = $A[0]; Desc = $A[1]; Kind = $A[2]; State = $A[3]; Ip = $A[6]; Mac = $A[7]; _NotNew = $true; _Extra = -not $A[8] -and $A[3] -ne 'Connected'; _Dim = $A[3] -ne 'Connected'; _Tip = "$($A[0])`n$($A[1])" }
        if ($null -ne $A[4]) { $R.Speed = $A[4]; $R._Text = @{ Speed = $A[5] } }
        $R }) }
Add-Item 'All network adapters' "$($AdapterSample.Count) adapters, 2 connected" 'Info' 'Every network adapter, with its MAC address (IT may ask for it, to let the computer on a network). Click a heading to sort by it.' @($AdapterSample | ForEach-Object { New-Field $_[0] "$($_[1]), $($_[7])" }) -Grid $AdapterGrid
Add-Item 'Internet' 'Working' 'OK'
Start-Section 'Network connections'
Add-Item 'Using the network now' '2.4 Mbps in, 310 Kbps out for these 3' 'Info' '' @((New-Field '' 'msedge 1.9 Mbps in, 180 Kbps out (18 processes)' '' 1.0), (New-Field '' 'ms-teams 420 Kbps in, 110 Kbps out (5 processes)' '' 0.25), (New-Field '' 'OneDrive 80 Kbps in, 20 Kbps out' '' 0.05))
$ConnCols = @(
    @{ Key = 'Program'; Title = 'Program'; Star = 1.0; Min = 110 }
    @{ Key = 'Direction'; Title = 'In/Out'; Width = 78 }
    @{ Key = 'Host'; Title = 'Host name'; Star = 1.9; Min = 120 }
    @{ Key = 'Address'; Title = 'Address'; Star = 1.2; Min = 108 }
    @{ Key = 'Port'; Title = 'Port'; Kind = 'Number'; Plain = $true; Width = 64 }
    @{ Key = 'LocalPort'; Title = 'Local port'; Kind = 'Number'; Plain = $true; Width = 92 })
$ConnRows = @(
    @('msedge', 'Out', 'outlook.office365.com', '203.0.113.24', 443, 52114), @('msedge', 'Out', 'www.bing.com', '203.0.113.61', 443, 52120)
    @('msedge', 'Out', 'login.microsoftonline.com', '203.0.113.88', 443, 52131), @('msedge', 'Out', 'intranet.contoso.com', '192.0.2.40', 443, 52140)
    @('msedge', 'Out', '', '203.0.113.150', 443, 52142), @('ms-teams', 'Out', 'teams.microsoft.com', '203.0.113.12', 443, 52201)
    @('ms-teams', 'Out', 'presence.teams.microsoft.com', '203.0.113.13', 443, 52203), @('ms-teams', 'Out', '', '198.51.100.77', 3478, 50012)
    @('OneDrive', 'Out', 'contoso-my.sharepoint.com', '203.0.113.90', 443, 52301), @('OneDrive', 'Out', 'g.live.com', '203.0.113.91', 443, 52305)
    @('svchost', 'Out', 'settings-win.data.microsoft.com', '203.0.113.33', 443, 52401), @('svchost', 'Out', 'fileserver.contoso.com', '192.0.2.15', 445, 52410)
    @('Outlook', 'Out', 'outlook.office365.com', '203.0.113.24', 443, 52501), @('Outlook', 'Out', 'autodiscover.contoso.com', '192.0.2.21', 443, 52502)
    @('RemoteHelp', 'In', '', '198.51.100.140', 50321, 5938), @('svchost', 'In', 'PC-0142.contoso.com', '192.0.2.55', 50877, 3389)
    @('SearchHost', 'Out', 'www.bing.com', '203.0.113.61', 443, 52601), @('WidgetService', 'Out', 'api.msn.com', '203.0.113.70', 443, 52610))
$ConnGrid = @{ Noun = 'connections'; Filter = $true; Columns = $ConnCols; Rows = @(foreach ($C in $ConnRows) {
    $Row = @{ Program = $C[0]; Direction = $C[1]; Host = $C[2]; Address = $C[3]; Port = $C[4]; LocalPort = $C[5]; _Tip = "C:\Program Files\$($C[0])\$($C[0]).exe`nProcess ID $(4000 + $C[5] % 997)" }
    if ($C[1] -eq 'In' -and $C[3] -notmatch '^192\.0\.2\.') { $Row._Badge = @{ Text = 'From the internet'; Level = 'Warning'; Tip = 'A computer on the internet is connected to this one: make sure you know this program (remote access tools let someone control the computer).' } }
    $Row
}) }
Add-Item 'Connections now' '2 incoming, 16 outgoing, with 17 addresses' 'Note' 'A computer on the internet is connected to this one (RemoteHelp): make sure you know this program (remote access tools let someone control the computer). Updated every few seconds while this window is open. Open programs keep connections to their servers: that is normal. Click a heading to sort by it; right-click to copy them as a table.' @($ConnRows | ForEach-Object { New-Field '' "$(if ($_[2]) { "$($_[2]) ($($_[3]):$($_[4]))" } else { "$($_[3]):$($_[4])" }), $($_[0])" }) -Grid $ConnGrid
Add-Item 'Network ports' '214 of 16,384 TCP ports in use (1%), 38 of 16,384 UDP (0%); 9 open to other computers' 'OK' 'Plenty are free. Programs marked "open to other computers" wait for connections from other computers, as far as Windows Firewall lets them; most belong to Windows itself.' @((New-Field 'msedge' '96 TCP, 12 UDP'), (New-Field 'ms-teams' '41 TCP, 8 UDP'), (New-Field 'Watch' 'On: when Windows runs out of ports, it records who held them, and the timeline shows it'), (New-Field 'svchost (RpcSs, RpcEptMapper)' 'open to other computers on port 135'), (New-Field 'System' 'open to other computers on ports 139, 445, 5357'), (New-Field 'spoolsv' 'open to other computers on port 49668'))
Start-Section 'Startup and running programs'
$Off = @{ Text = 'Off'; Pill = 'turned off'; Level = 'Info'; Tip = 'Turned off in Task Manager > Startup apps.' }
$StartRows = @(
    @{ Name = 'OneDrive'; State = 'On'; Maker = 'Microsoft Corporation'; Command = '"C:\Program Files\Microsoft OneDrive\OneDrive.exe" /background'; Where = 'Registry'; For = 'MariaGarcia' }
    @{ Name = 'Teams'; State = 'On'; Maker = 'Microsoft Corporation'; Command = '"C:\Users\MariaGarcia\AppData\Local\Microsoft\WindowsApps\ms-teams.exe" msteams:system-initiated'; Where = 'Registry'; For = 'MariaGarcia'; _Badge = @{ Text = 'Slow at sign-in'; Pill = 'slow at sign-in'; Level = 'Warning'; Tip = 'Among the slowest at 5 of the last 8 sign-ins (up to 18.3 s).' } }
    @{ Name = 'SecurityHealth'; State = 'On'; Maker = 'Microsoft Corporation'; Command = '%windir%\system32\SecurityHealthSystray.exe'; Where = 'Registry'; For = 'Everyone' }
    @{ Name = 'RtkAudUService'; State = 'On'; Maker = 'Realtek Semiconductor'; Command = '"C:\Windows\System32\DriverStore\FileRepository\realtekservice.inf_amd64\RtkAudUService64.exe" -background'; Where = 'Registry'; For = 'Everyone' }
    @{ Name = 'SupportAssist'; State = 'Off'; Maker = 'Dell Inc.'; Command = '"C:\Program Files\Dell\SupportAssistAgent\bin\SupportAssistAgent.exe"'; Where = 'Registry'; For = 'Everyone'; _Dim = $true; _Badge = $Off }
    @{ Name = 'Zoom'; State = 'Off'; Maker = 'Zoom Video Communications, Inc.'; Command = '"C:\Users\MariaGarcia\AppData\Roaming\Zoom\bin\Zoom.exe" --autostart'; Where = 'Registry'; For = 'MariaGarcia'; _Dim = $true; _Badge = $Off }
    @{ Name = 'Send to OneNote'; State = 'On'; Maker = 'Microsoft Corporation'; Command = 'Send to OneNote.lnk'; Where = 'Startup folder'; For = 'MariaGarcia' }
    @{ Name = 'AdobeGCInvoker'; State = 'On'; Maker = ''; Command = '"C:\Program Files (x86)\Common Files\Adobe\AdobeGCClient\AGCInvokerUtility.exe"'; Where = 'Registry'; For = 'Everyone'; _Badge = @{ Text = 'Missing'; Pill = 'missing'; Level = 'Warning'; Tip = 'The program it runs is not there any more.' } })
Add-Item 'Startup programs' '8, 6 on' 'Info' 'OneDrive, Teams, SecurityHealth, RtkAudUService, SupportAssist, Zoom, Send to OneNote, AdobeGCInvoker' @($StartRows | ForEach-Object { New-Field $_.Name $_.Command }) -Grid @{ Noun = 'startup programs'; Filter = $true; Sort = @{ Key = 'Name' }
    Columns = @(@{ Key = 'Name'; Title = 'Name'; Star = 1.2; Min = 150 }, @{ Key = 'Maker'; Title = 'Publisher'; Star = 1.0; Min = 90 }, @{ Key = 'Command'; Title = 'Runs'; Star = 1.8; Min = 100 },
        @{ Key = 'Where'; Title = 'Set in'; Width = 100 }, @{ Key = 'For'; Title = 'For'; Hint = 'account'; Width = 96 }); Rows = $StartRows }
Add-Item 'Startup time' 'Starts in 24.6 s, ready 71.4 s after signing in' 'Note' 'ms-teams, SupportAssist are among the slowest startup programs at most sign-ins; turning off the ones you do not need (Task Manager > Startup apps) makes the computer ready sooner.' @((New-Field 'Last start' "$((Get-Date).Date.AddHours(8).AddMinutes(39).ToString('yyyy-MM-dd HH:mm')), a full start"), (New-Field 'Firmware (BIOS/UEFI)' '9.8 s'), (New-Field 'Windows loading' '14.8 s'), (New-Field 'Computer Group Policy' '3 s'), (New-Field 'Last sign-in' "$((Get-Date).Date.AddHours(8).AddMinutes(41).ToString('yyyy-MM-dd HH:mm'))"), (New-Field 'Desktop ready' '4.2 s after signing in'), (New-Field 'Startup programs' '11, all started 71.4 s after signing in'), (New-Field 'Slowest to start' 'ms-teams 18.3 s, SupportAssist 12.6 s, OneDrive 6.1 s, Zoom 4.8 s, msedge 2.2 s'), (New-Field 'Group Policy at sign-in' '6 s'), (New-Field 'Slow again and again' 'ms-teams (9 of 11 sign-ins), SupportAssist (7 of 11 sign-ins)'), (New-Field 'Average start (30 days)' '26.3 s, 12 starts'), (New-Field 'Average ready after signing in' '68.9 s, 11 sign-ins'), (New-Field 'Fast Startup' 'On'))
$ProgList = @(
    @('msedge', 18, 3.1, 1.6GB, 420KB, 2.4, 1.9e6), @('ms-teams', 5, 4.2, 1.1GB, 96KB, 1.2, 420e3), @('OneDrive', 1, 2.8, 160MB, 2.1MB, 0, 80e3)
    @('explorer', 1, 0.6, 210MB, 12KB, 0.4, 0), @('dwm', 1, 1.4, 190MB, 0, 6.5, 0), @('Outlook', 1, 0.9, 480MB, 64KB, 0.2, 35e3)
    @('MsMpEng', 1, 0.3, 260MB, 1.4MB, 0, 0), @('svchost', 74, 0.8, 920MB, 310KB, 0, 12e3), @('SearchHost', 1, 0, 140MB, 0, 0, 0)
    @('WINWORD', 1, 0.2, 310MB, 8KB, 0.1, 0), @('Code', 9, 1.1, 870MB, 45KB, 0.6, 3e3), @('SecurityHealthSystray', 1, 0, 12MB, 0, 0, 0))
$ProgCols = @(
    @{ Key = 'Name'; Title = 'Program'; Star = 1.0; Min = 140 }
    @{ Key = 'Cpu'; Title = 'CPU'; Kind = 'Number'; Width = 74; Down = $true }
    @{ Key = 'Memory'; Title = 'Memory'; Kind = 'Size'; Width = 132; Down = $true }
    @{ Key = 'Disk'; Title = 'Disk'; Kind = 'Number'; Width = 92; Down = $true }
    @{ Key = 'Gpu'; Title = 'GPU'; Kind = 'Number'; Width = 74; Down = $true }
    @{ Key = 'Net'; Title = 'Network'; Kind = 'Number'; Width = 104; Down = $true })
$ProgGrid = @{ Noun = 'programs'; Columns = $ProgCols; Sort = @{ Key = 'Cpu'; Down = $true }; SizeTip = 'The memory they use, as Task Manager counts it.'; Rows = @(foreach ($P in $ProgList) {
    $Row = @{ Name = $P[0]; Cpu = $P[2]; Memory = [double]$P[3]; _Key = $P[0]; _Text = @{ Cpu = "$($P[2])%" }; _Tip = "C:\Program Files\$($P[0])\$($P[0]).exe`n$($P[1]) process$(if ($P[1] -ne 1) { 'es' })" }
    if ($P[4]) { $Row.Disk = [double]$P[4]; $Row._Text.Disk = $(if ($P[4] -ge 1MB) { '{0:N1} MB/s' -f ($P[4] / 1MB) } else { '{0:N0} KB/s' -f ($P[4] / 1KB) }) }
    if ($P[5]) { $Row.Gpu = $P[5]; $Row._Text.Gpu = "$($P[5])%" }
    if ($P[6]) { $Row.Net = [double]$P[6]; $Row._Text.Net = $(if ($P[6] -ge 1e6) { '{0:N1} Mbps' -f ($P[6] / 1e6) } else { '{0:N0} Kbps' -f ($P[6] / 1e3) }) }
    $Row
}) }
Add-Item 'Programs running now' '12 programs, 115 processes' 'Info' 'Updated every few seconds while this window is open. Click a heading to sort by it, as in Task Manager; right-click to copy them as a table.' @($ProgList | ForEach-Object { New-Field '' "$($_[0]): CPU $($_[2])%" }) -Grid $ProgGrid
$SvcRows = @(
    @{ Name = 'Contoso Updater Service'; Maker = 'Contoso Ltd.'; Start = 'Automatic (delayed)'; Status = 'Running'; As = 'System'; _Key = 'ContosoUpdate'; _Tip = "Service name: ContosoUpdate`nRuns: ""C:\Program Files\Contoso\Updater\ContosoUpdateSvc.exe""`nProcess ID: 4120"; _Copy = @{ Label = 'the command'; Value = '"C:\Program Files\Contoso\Updater\ContosoUpdateSvc.exe"' } }
    @{ Name = 'Intel(R) Graphics Command Center Service'; Maker = 'Intel Corporation'; Start = 'Automatic'; Status = 'Running'; As = 'System'; _Key = 'igccservice'; _Tip = 'Service name: igccservice' }
    @{ Name = 'Dell SupportAssist'; Maker = 'Dell Inc.'; Start = 'Automatic'; Status = 'Stopped'; As = 'System'; _Key = 'SupportAssistAgent'; _Tip = 'Service name: SupportAssistAgent'
       _Badge = @(@{ Text = 'Not running'; Pill = 'not running'; Level = 'Info'; Tip = 'Set to start automatically, but not running.' }, @{ Text = 'Crashed'; Pill = 'crashed|crashed'; Level = 'Warning'; Tip = 'Stopped unexpectedly 3 times in the last 7 days.' }) }
    @{ Name = 'Fabrikam Print Helper'; Maker = ''; Start = 'Manual'; Status = 'Stopped'; As = 'System'; _Key = 'FabPrint'; _Tip = "Service name: FabPrint`nRuns: C:\Program Files\Fabrikam\PrintHelper\fphsvc.exe"
       _Badge = @{ Text = 'Program missing'; Pill = 'program missing|programs missing'; Level = 'Info'; Tip = 'Its program is gone: left behind by a program that was removed.' } }
    @{ Name = 'Northwind Sync'; Maker = 'Northwind'; Start = 'Disabled'; Status = 'Stopped'; As = 'Local service'; _Key = 'NwSync'; _Dim = $true; _Tip = 'Service name: NwSync' }
    @{ Name = 'Print Spooler'; Maker = 'Microsoft Corporation'; Start = 'Automatic'; Status = 'Stopped'; As = 'System'; _Key = 'Spooler'; _Tip = 'Service name: Spooler'
       _Badge = @{ Text = 'Not running'; Pill = 'not running'; Level = 'Warning'; Tip = 'Set to start automatically, but not running. Windows needs it.' } }
    @{ Name = 'Windows Audio'; Maker = 'Microsoft Corporation'; Start = 'Automatic'; Status = 'Running'; As = 'Local service'; _Key = 'Audiosrv'; _Extra = $true; _Tip = 'Service name: Audiosrv' }
    @{ Name = 'DHCP Client'; Maker = 'Microsoft Corporation'; Start = 'Automatic'; Status = 'Running'; As = 'Local service'; _Key = 'Dhcp'; _Extra = $true; _Tip = 'Service name: Dhcp' })
Add-Item 'Services' '2 not running: Dell SupportAssist, Print Spooler' 'Warning' 'Set to start automatically but not running. A stopped Windows service (for example Windows Audio, DHCP Client or the Print Spooler) breaks the feature that needs it; the standard repairs restart the core ones. The marked rows say more.' @($SvcRows | Where-Object { -not $_._Extra } | ForEach-Object { New-Field $_.Name "$($_.Start), $($_.Status)" }) -Grid @{ Noun = 'services'; Filter = $true; Sort = @{ Key = 'Name' }
    Extra = @{ Text = "Windows' own services"; Tip = 'The services that come with Windows.' }
    Columns = @(@{ Key = 'Name'; Title = 'Name'; Star = 1.6; Min = 140 }, @{ Key = 'Maker'; Title = 'Maker'; Star = 1.0; Min = 90 }, @{ Key = 'Start'; Title = 'Starts'; Width = 150 }, @{ Key = 'Status'; Title = 'Status'; Width = 76 }, @{ Key = 'As'; Title = 'Runs as'; Hint = 'account'; Width = 108 }); Rows = $SvcRows }
$TaskAgo = { param($Days, $Hours) (Get-Date).Date.AddDays(-$Days).AddHours($Hours).ToString('yyyy-MM-dd HH:mm') }
$TaskRows = @(
    @{ Name = 'Contoso Updater Task'; Maker = 'Contoso Ltd.'; When = 'at sign-in, daily'; Ran = (& $TaskAgo 0 9.1); Result = 'OK'; _Key = '\Contoso Updater Task'; _Tip = "\Contoso Updater Task`nRuns: C:\Program Files\Contoso\Updater\ContosoUpdate.exe /check`nAs: MariaGarcia" }
    @{ Name = 'OneDrive Reporting Task-S-1-5-21-1000'; Maker = 'Microsoft Corporation'; When = 'daily'; Ran = (& $TaskAgo 1 14.5); Result = 'OK'; _Key = '\OneDrive Reporting'; _Tip = "\OneDrive Reporting Task-S-1-5-21-1000`nAs: MariaGarcia" }
    @{ Name = 'GoogleUpdaterTaskSystem'; Maker = 'Google LLC'; When = 'daily, at startup'; Ran = (& $TaskAgo 0 8.2); Result = 'OK'; _Key = '\GoogleUpdater'; _Tip = "\GoogleUpdaterTaskSystem`nAs: SYSTEM" }
    @{ Name = 'SearchHelperUpdate'; Maker = ''; When = 'every hour'; Ran = (& $TaskAgo 0 10.0); Result = 'OK'; _Key = '\SearchHelperUpdate'; _Copy = @{ Label = 'the command'; Value = 'wscript.exe C:\Users\MariaGarcia\AppData\Roaming\SearchHelper\update.vbs /silent'; Row = 'Runs: wscript.exe C:\Users\MariaGarcia\AppData\Roaming\SearchHelper\update.vbs /silent' }; _Tip = "\SearchHelperUpdate`nRuns: wscript.exe C:\Users\MariaGarcia\AppData\Roaming\SearchHelper\update.vbs`nAs: MariaGarcia"
       _Badge = @(@{ Text = 'Suspicious'; Pill = 'looks suspicious|look suspicious'; Level = 'Warning'; Tip = 'It runs a script with wscript, as adware and malware do to come back after being removed.' },
                  @{ Text = 'Hidden'; Pill = 'hidden'; Level = 'Info'; Tip = 'Set to stay out of Task Scheduler''s list.' }) }
    @{ Name = 'PrinterHelper Daily'; Maker = 'Fabrikam'; When = 'daily'; Ran = (& $TaskAgo 0 3.0); Result = 'File not found'; _Key = '\PrinterHelper'; _Tip = "\PrinterHelper Daily`nRuns: C:\Program Files\Fabrikam\PrinterHelper\phdaily.exe"
       _Badge = @{ Text = 'Program missing'; Pill = 'program missing|programs missing'; Level = 'Info'; Tip = 'Its program is gone: left behind by a program that was removed.' } }
    @{ Name = 'Backup Reminder'; Maker = 'Contoso Ltd.'; When = 'weekly'; Ran = (& $TaskAgo 5 19.0); Result = 'Failed (code 1)'; _Key = '\Backup Reminder'; _Tip = "\Backup Reminder"
       _Badge = @{ Text = 'Failed'; Pill = 'failed last time'; Level = 'Info'; Tip = 'Its last run ended with an error.' } }
    @{ Name = 'Old Toolbar Check'; Maker = 'Northwind'; When = 'at sign-in'; Ran = ''; Result = 'Not run yet'; _Key = '\Old Toolbar'; _Dim = $true; _Tip = "\Old Toolbar Check"
       _Badge = @{ Text = 'Off'; Pill = 'turned off'; Level = 'Info'; Tip = 'Turned off in Task Scheduler: it does not run.' } }
    @{ Name = 'Scheduled Start'; Maker = 'Microsoft Corporation'; When = 'daily'; Ran = (& $TaskAgo 0 1.0); Result = 'OK'; _Key = '\Microsoft\Windows\WindowsUpdate\Scheduled Start'; _Extra = $true; _Tip = '\Microsoft\Windows\WindowsUpdate\Scheduled Start' }
    @{ Name = 'ProactiveScan'; Maker = 'Microsoft Corporation'; When = 'when idle'; Ran = (& $TaskAgo 3 2.0); Result = 'OK'; _Key = '\Microsoft\Windows\Chkdsk\ProactiveScan'; _Extra = $true; _Tip = '\Microsoft\Windows\Chkdsk\ProactiveScan' })
Add-Item 'Scheduled tasks' '1 looks suspicious (of 6 turned on)' 'Note' 'Adware and malware use tasks like the marked ones to come back after being removed. If you do not recognize one, run a full antivirus scan (or Malwarebytes), then delete what is left in Task Scheduler. This computer is managed by an organization, whose IT may use tasks like these.' @($TaskRows | Where-Object { -not $_._Extra } | ForEach-Object { New-Field $_._Key "$($_.Maker), $($_.When)" }) -Grid @{ Noun = 'tasks'; Filter = $true; Sort = @{ Key = 'Name' }
    Extra = @{ Text = "Windows' own tasks"; Tip = 'The tasks Windows keeps for itself.' }
    Columns = @(@{ Key = 'Name'; Title = 'Name'; Star = 1.4; Min = 130 }, @{ Key = 'Maker'; Title = 'Maker'; Star = 1.0; Min = 90 }, @{ Key = 'When'; Title = 'When'; Star = 1.0; Min = 90 }, @{ Key = 'Ran'; Title = 'Last run'; Kind = 'Date'; Width = 130; Down = $true }, @{ Key = 'Result'; Title = 'Result'; Width = 110 }); Rows = $TaskRows }
Start-Section 'Apps, Office and Search'
Add-Item 'Microsoft Office' 'Microsoft 365 Apps for business, Current Channel' 'OK'
Add-Item 'Windows Search' 'Running, index 1.2 GB' 'OK'
# Installed programs: a generic sample (dates relative to today, so some are always new).
$AppSample = @(
    @('7-Zip 24.09 (x64)', '24.09', 'Igor Pavlov', 210, 5.6MB), @('Adobe Acrobat (64-bit)', '25.001.20432', 'Adobe', 8, 1.9GB),
    @('Cisco Secure Client', '5.1.6.103', 'Cisco Systems, Inc.', 96, 188MB), @('Dell Command | Update', '5.4.0', 'Dell Inc.', 41, 112MB),
    @('Git', '2.47.1', 'The Git Development Community', 63, 336MB), @('Google Chrome', '131.0.6778.205', 'Google LLC', 2, 612MB),
    @('Microsoft 365 Apps for business - en-us', '16.0.18227.20162', 'Microsoft Corporation', 5, 3.1GB), @('Microsoft Edge', '131.0.2903.112', 'Microsoft Corporation', 3, 724MB),
    @('Microsoft Teams Meeting Add-in for Microsoft Office', '1.24.33403', 'Microsoft', 19, 41MB), @('Notepad++ (64-bit x64)', '8.7.4', 'Notepad++ Team', 27, 14MB),
    @('Realtek Audio Driver', '6.0.9655.1', 'Realtek Semiconductor Corp.', 388, 0), @('Visual Studio Code', '1.96.2', 'Microsoft Corporation', 12, 398MB),
    @('VLC media player', '3.0.21', 'VideoLAN', 502, 163MB), @('Zoom Workplace', '6.3.0', 'Zoom Video Communications, Inc.', 1, 298MB))
$StoreSample = @(@('PowerShell', '7.5.4.0', 'Microsoft Corporation', 6, 'Microsoft.PowerShell'), @('Windows Terminal', '1.21.3231.0', 'Microsoft Corporation', 9, 'Microsoft.WindowsTerminal'),
    @('Windows Calculator', '11.2411.1.0', 'Microsoft Corporation', 14, 'Microsoft.WindowsCalculator'), @('WhatsApp', '2.2450.6.0', 'WhatsApp Inc.', 3, '5319275A.WhatsAppDesktop'), @('Windows Terminal Preview', '1.22.3232.0', 'Microsoft Corporation', 11, 'Microsoft.WindowsTerminalPreview', 'it-admin'))
$AppGrid = @{ Noun = 'programs'; New = 'Date'
    Columns = @(@{ Key = 'Name'; Title = 'Name'; Star = 2.2 }, @{ Key = 'Publisher'; Title = 'Publisher'; Star = 1.4 }, @{ Key = 'For'; Title = 'For'; Hint = 'account'; Star = 1.0; Min = 90 }, @{ Key = 'Version'; Title = 'Version'; Kind = 'Version'; Width = 124; Down = $true },
        @{ Key = 'Date'; Title = 'Installed'; Kind = 'Date'; Width = 104; Down = $true }, @{ Key = 'Size'; Title = 'Size'; Kind = 'Size'; Width = 132; Down = $true })
    Rows = @(foreach ($A in $AppSample) { @{ Name = $A[0]; Version = $A[1]; Publisher = $A[2]; Date = (Get-Date).Date.AddDays(-$A[3]).ToString('yyyy-MM-dd'); Size = [double]$A[4]; For = $(if ($A[0] -like 'Zoom*') { 'MariaGarcia' } else { 'Everyone' }); _Folder = "C:\Program Files\$($A[0] -replace '[^\w ]', '')"; _Tip = $A[0] } }) +
        @(foreach ($A in $StoreSample) { @{ Name = $A[0]; Version = $A[1]; Publisher = $A[2]; Date = (Get-Date).Date.AddDays(-$A[3]).ToString('yyyy-MM-dd'); Size = 0.0; For = $(if ($A[5]) { $A[5] } else { 'MariaGarcia' }); _NotNew = $true; _Tip = "$($A[0])`nFor: $(if ($A[5]) { "CONTOSO\$($A[5]) (not the signed-in account)" } else { 'AzureAD\MariaGarcia' })`nPackage: $($A[4])"
            _Badge = @{ Text = 'Store'; Pill = 'from the Store'; Level = 'Info'; Tip = 'A Store app: remove it in Settings > Apps. The date is when it last updated.' } } }) }
Add-Item 'Installed programs' "$($AppSample.Count + $StoreSample.Count) programs, $($StoreSample.Count) of them Store apps, 1 only for other accounts" 'Info' 'The desktop programs installed for everyone and for the signed-in account, and the Store apps of every account (each account installs its own: For says whose), as Settings > Apps lists them. Click a heading to sort by it; right-click to copy them as a table for Excel.' @($AppSample | ForEach-Object { New-Field $_[0] "$($_[1]), $($_[2])" }) -Grid $AppGrid
# The timeline: the last 14 days, newest first (times relative to now, so it always looks current).
$Day = (Get-Date).Date
function New-Event([int]$Ago, [string]$Time, [string]$Kind, [string]$What, [string]$Level = 'Info', [string]$Row = '', [string]$Detail = '', [switch]$DayOnly, [string[]]$At = @(), [string[]]$Items = @(), [string]$ItemsName = 'items', [string]$ItemsLabel = '') {
    @{ When = $Day.AddDays(-$Ago).Add([timespan]$Time); Kind = $Kind; What = $What; Level = $Level; Row = $Row; Detail = $Detail; DayOnly = [bool]$DayOnly; At = [datetime[]]@($At | ForEach-Object { $Day.AddDays(-$Ago).Add([timespan]$_) }); Items = $Items; ItemsName = $ItemsName; ItemsLabel = $ItemsLabel }
}
$Events = @(
    New-Event 0 '09:12' 'Power' 'Woke from sleep (3 times that day)' 'Info' 'Waking up' 'The last time: asleep 7 h 20 min, woken by HID Keyboard Device.' -At '01:47', '05:31', '09:12'
    New-Event 0 '12:53' 'Session' 'Unlocked after 48 min: AzureAD\MariaGarcia' 'Info' '' 'Locked since 12:05 PM.'
    New-Event 0 '12:05' 'Session' 'Locked: AzureAD\MariaGarcia' 'Info' '' 'Unlocked 48 min later, at 12:53 PM.'
    New-Event 0 '08:41' 'Session' 'Signed in: AzureAD\MariaGarcia (ready after 71 s)' 'Info' 'Signed in' 'At this computer. The desktop was ready after 4.2 s, and its 11 startup programs had all started after 71.4 s (the slowest: ms-teams 18.3 s, SupportAssist 12.6 s, OneDrive 6.1 s).'
    New-Event 1 '18:02' 'Session' 'Locked: AzureAD\MariaGarcia' 'Info' '' 'Then signed out at 6:30 PM.'
    New-Event 3 '21:15' 'Session' 'Signed in: CONTOSO\it-admin' 'Info' 'Signed in' 'Remotely, from 203.0.113.25 (Remote Desktop).'
    New-Event 2 '16:18' 'Setting' 'Set to start by itself: Contoso Updater Task' 'Info' 'Scheduled tasks' 'A scheduled task: "C:\Program Files\Contoso\Updater\ContosoUpdate.exe" /check. Usually added by a program when it was installed.' -ItemsLabel 'task details' -Items 'In Task Scheduler: Task Scheduler Library > Contoso > Contoso Updater Task', 'Runs: "C:\Program Files\Contoso\Updater\ContosoUpdate.exe" /check', 'When: when anyone signs in; every day at 3:00 AM, repeating every 4 hours', 'Runs as: SYSTEM (full control of the computer), with administrator rights', 'Added by: Contoso Ltd.', 'Description: Keeps Contoso apps up to date.', 'Last ran: 12/31/2026 9:00 AM, it worked; next: 12/31/2026 1:00 PM'
    New-Event 2 '16:20' 'Setting' 'Service disabled: Contoso Updater' 'Info' 'Services' 'A program''s service, such as its updater: it will not start any more. Usually turned off on purpose, by the program or by hand.'
    New-Event 6 '19:42' 'Network' '6 network adapters removed at once' 'Info' 'Network adapters' 'Intel(R) Wi-Fi 6E AX211 160MHz, Bluetooth Device (Personal Area Network), 4 WAN Miniports (built into Windows, for VPNs). Usually a network reset (in Settings or a repair) or a VPN being uninstalled. Windows sets the adapters up again, after a restart if needed; Wi-Fi passwords have to be entered again.' -ItemsName 'adapters' -Items '7:42 PM: Intel(R) Wi-Fi 6E AX211 160MHz; PCI\VEN_8086&DEV_51F1', '7:42 PM: Bluetooth Device (Personal Area Network); BTH\MS_BTHPAN', '7:42 PM: WAN Miniport (IKEv2); SWD\MSRRAS', '7:42 PM: WAN Miniport (SSTP); SWD\MSRRAS', '7:42 PM: WAN Miniport (L2TP); SWD\MSRRAS', '7:42 PM: WAN Miniport (IP); SWD\MSRRAS'
    New-Event 0 '08:47' 'Change' 'Windows Fix-Up: checked for problems' 'Info' '' 'Nothing was changed'
    New-Event 1 '17:32' 'Problem' 'Display driver reset: Intel' 'Warning' 'Display driver resets (30 days)' 'The graphics driver (igfx) stopped responding and Windows restarted it. ms-teams crashed or froze at the same time. It happened 6 hours after a graphics driver was installed. An updated driver from the computer or graphics card maker usually helps.'
New-Event 1 '11:12' 'Driver' 'Graphics driver updated: Intel(R) Iris(R) Xe Graphics (31.0.101.5186)' 'Info' 'Graphics' 'The driver is from Intel Corporation, dated 2026-10-14.'
    New-Event 1 '17:32' 'Problem' 'OUTLOOK stopped responding (2 times that day)' 'Warning' 'Program crashes (7 days)' 'OUTLOOK.EXE 16.0.18129'
    New-Event 1 '11:05' 'Program' 'Installed Zoom Workplace 6.3.0' 'Info' 'Installed programs' 'Zoom Video Communications, Inc.'
    New-Event 2 '03:14' 'Update' 'Installed 2026-12 Cumulative Update for Windows 11 Version 24H2 (KB5061203)' 'Info' 'Last update installed'
    New-Event 2 '03:10' 'Update' 'Installed Security Intelligence Update for Microsoft Defender Antivirus (KB2267602)' 'Info' 'Last update installed'
    New-Event 2 '03:22' 'Power' 'Restart requested by Windows Update' 'Info' 'Startup time' 'To finish installing updates. Windows had been running 6 day(s) 4 h, since 11:02 PM on Thu 24 Dec.'
    New-Event 3 '18:20' 'Program' 'Store app installed or updated: WhatsApp Desktop' 'Info' 'Installed programs'
    New-Event 4 '14:38' 'Security' 'BitLocker suspended on C:' 'Info' 'BitLocker' 'Windows does this for one restart when it updates the firmware or the BIOS, and it resumes by itself.'
    New-Event 4 '14:41' 'Problem' 'Display driver stopped responding and recovered' 'Warning' 'Display driver resets (30 days)' 'Intel(R) Iris(R) Xe Graphics'
    New-Event 4 '14:40' 'Driver' 'Installed driver: Intel(R) Iris(R) Xe Graphics 32.0.101.6078' 'Info' 'Devices' 'Intel Corporation'
    New-Event 3 '10:15' 'Driver' 'USB drive plugged in: SanDisk Ultra (64 GB)'
    New-Event 5 '09:41' 'Driver' 'New device: Logitech USB Receiver' 'Info' 'Devices' 'Driver from Microsoft.'
    New-Event 6 '12:30' 'Security' 'Defender full scan finished' 'Info' 'Microsoft Defender' 'It took 1 h 12 min.'
    New-Event 5 '19:40' 'Network' 'Network disconnected: CONTOSO-Guest' 'Info' 'Internet' 'Wi-Fi "CONTOSO-Guest" on Intel(R) Wi-Fi 6E AX211 160MHz. Why: the network is disconnected by the driver. Back after 14 s. Got address 198.51.100.42 (from the router by DHCP), router 198.51.100.1, DNS 198.51.100.1.'
    New-Event 7 '21:12' 'Network' 'Ran out of network ports (TCP)' 'Warning' 'Network ports in use' 'Held the most ports at 9:12 PM: VPNClient (15,870 TCP, 4 UDP); msedge (96 TCP, 12 UDP); ms-teams (41 TCP, 8 UDP). A program opened more connections than Windows allows at once, so new connections (web pages, apps) failed for a while: it feels like the internet stopped. Restarting the computer clears it. If the same program shows up each time, it is leaking connections: update it, or ask its maker.'
    New-Event 4 '15:02' 'Problem' 'Processor slowed down for about 12 min' 'Info' 'Processor slowdowns (7 days)' 'The firmware held the processor below its normal speed, nearly always because of heat or a weak power adapter.'
    New-Event 8 '09:30' 'Change' 'Memory test: no errors' 'Info' 'Memory test' 'Windows Memory Diagnostic tested the memory and found nothing wrong.'
    New-Event 6 '22:58' 'Problem' 'Windows shut down unexpectedly' 'Warning' 'Unexpected shutdowns (30 days)' 'The power was lost or the computer stopped responding'
    New-Event 6 '10:20' 'Change' 'Restore point created: Installed Microsoft Teams' 'Info' 'Restore points'
    New-Event 8 '00:00' 'Program' 'Installed Adobe Acrobat (64-bit) 25.001.20432' 'Info' 'Installed programs' 'Adobe' -DayOnly
    New-Event 9 '16:03' 'Problem' 'Blue screen: DRIVER_IRQL_NOT_LESS_OR_EQUAL' 'Problem' 'Blue screens (30 days)' 'Stop code 0x000000D1 (a driver). A driver tried to read memory it could not use at that moment. Caused by: Netwtw14.sys (Intel(R) Wireless WiFi Link Driver, by Intel Corporation, version 23.60.0.7).' -Items 'Parameters: 0x10, 0x2, 0x0, 0xFFFFF80642A1C3B0', 'Also involved: ndis.sys', 'Windows started again at 4:04 PM' -ItemsLabel 'details'
    New-Event 9 '16:04' 'Power' 'Windows started in 31 s' 'Info' 'Startup time' 'A full start. The firmware (BIOS/UEFI) took 10.2 s before Windows, then Windows took 20.6 s to load.'
    New-Event 11 '03:08' 'Update' 'Installed Intel Corporation - Net - 23.110.0.5' 'Info' 'Last update installed'
    New-Event 12 '13:30' 'Change' 'Windows Fix-Up: repaired Windows files and the Microsoft Store' 'Info' '' 'Run by CONTOSO\it-admin'
    New-Event 13 '09:00' 'Power' 'Windows started in 18 s (Fast Startup)' 'Info' 'Startup time' 'A Fast Startup start (from a copy of Windows saved at shutdown, so not a full restart). The firmware (BIOS/UEFI) took 9.6 s before Windows, then Windows took 8.4 s to load.'
) | Sort-Object { $_.When } -Descending
# Who was using it: Maria on weekdays from 8 AM to 6 PM (locked from 12:05 to 12:53 today), the IT admin over Remote
# Desktop one evening, and nobody otherwise.
foreach ($E in $Events) {
    if ($E.DayOnly) { continue }
    $E.Known = $true; $E.Using = @(); $E.Away = @()
    $Ago = ($Day - $E.When.Date).Days; $Hour = $E.When.TimeOfDay.TotalHours
    if ($Ago -eq 0 -and $Hour -gt 12.09 -and $Hour -lt 12.88) { $E.Away = @('AzureAD\MariaGarcia') }
    elseif ($Ago -eq 3 -and $Hour -ge 21.25 -and $Hour -lt 22.5) { $E.Using = @('CONTOSO\it-admin') }
    elseif ($Hour -ge 8 -and $Hour -lt 18.5 -and $E.When.DayOfWeek -notin 'Saturday', 'Sunday') { $E.Using = @('AzureAD\MariaGarcia') }
}
$Queue.Enqueue(@{ Kind = 'Timeline'; Events = $Events; Total = $Events.Count; Since = $Day.AddDays(-13); Users = @('AzureAD\MariaGarcia', 'CONTOSO\it-admin') })
$Queue.Enqueue(@{ Kind = 'Done' })
