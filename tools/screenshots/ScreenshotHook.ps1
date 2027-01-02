# Part of tools\screenshots\New-Screenshots.ps1, which explains it. Runs inside the screenshot copy of Windows
# Fix-Up just before its window opens: answers its questions, fills in generic details, and saves pictures of
# the windows at 150% (144 dpi), the scale of the pictures in docs\screenshots.
$ShotWork = $env:FIXUP_SHOT_WORK
$ShotOut = $env:FIXUP_SHOT_OUT
$env:COMPUTERNAME = 'DESKTOP-7Q2M4KD'
function Log($M) { Add-Content (Join-Path $ShotWork 'log.txt') $M }
# Where a window goes across: where it is asked to, or off-screen with -Background (see New-Screenshots.ps1).
function Get-ShotLeft([double]$Left) { if ($env:FIXUP_SHOT_BACKGROUND) { -32000 } else { $Left } }
function Show-Message { param($Text, $Buttons, $Icon, $Title, $YesText, $NoText) Log "MESSAGE [$Title]: $Text"; if ($Buttons -eq 'YesNo') { 'Yes' } else { 'OK' } }
function Wait-Ui([double]$Seconds) {
    $Frame = New-Object System.Windows.Threading.DispatcherFrame
    $Tm = New-Object System.Windows.Threading.DispatcherTimer; $Tm.Interval = [TimeSpan]::FromSeconds($Seconds); $Tm.Tag = $Frame
    $Tm.Add_Tick({ $this.Stop(); $this.Tag.Continue = $false }); $Tm.Start()
    [System.Windows.Threading.Dispatcher]::PushFrame($Frame)
}
function Save-WindowPicture($W, [string]$Name, [double]$Scale = 1.5) {
    $W.UpdateLayout(); $V = [System.Windows.Media.VisualTreeHelper]::GetChild($W, 0) # (the whole window inside its frame, from its corner)
    $Bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap ([int]($V.ActualWidth * $Scale)), ([int]($V.ActualHeight * $Scale)), (96 * $Scale), (96 * $Scale), ([System.Windows.Media.PixelFormats]::Pbgra32)
    $Bmp.Render($V)
    $Enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder; $Enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create($Bmp))
    $Fs = [IO.File]::Create((Join-Path $ShotOut "$Name.png")); $Enc.Save($Fs); $Fs.Close()
    Log "$Name.png: window $([int]$V.ActualWidth) x $([int]$V.ActualHeight)"
}
function Find-Children($Root, [type]$Type) {
    $Out = @(); $Stack = New-Object System.Collections.Stack; $Stack.Push($Root)
    while ($Stack.Count) { $N = $Stack.Pop(); if ($N -is $Type) { $Out += $N }
        if ($N -is [System.Windows.Media.Visual]) { for ($i = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($N) - 1; $i -ge 0; $i--) { $Stack.Push([System.Windows.Media.VisualTreeHelper]::GetChild($N, $i)) } } }
    return $Out
}
# System details: generic sample rows instead of this computer's, no live updates (they read this computer), and
# generic processor, memory and drive tiles.
$script:DiagnosticsScript = [IO.File]::ReadAllText($env:FIXUP_SHOT_SAMPLE)
function Start-DetailLive { }
function Update-GlanceLive {
    $T = $script:Det.Glance.cpu
    if (-not $T) { return }
    if (-not $T.History.Count) { foreach ($V in 8, 12, 9, 15, 22, 18, 11, 9, 14, 30, 26, 12, 10, 8, 9, 13, 11, 17, 12, 9, 8, 10, 12, 14, 11, 9, 12, 15, 10, 12) { $T.History.Add($V) } }
    Set-GlanceTile 'cpu' '12%' '12 threads' 'Info' -Tip 'How busy the processor is.'
    Update-GlanceSpark $T
    $G = $script:Det.Glance.gpu
    if ($G -and -not $G.History.Count) { foreach ($V in 3, 4, 3, 9, 14, 12, 6, 4, 3, 5, 18, 22, 15, 8, 4, 3, 4, 6, 11, 14, 9, 5, 4, 3, 7, 12, 16, 13, 9, 14) { $G.History.Add($V) } }
    if ($G) { Set-GlanceTile 'gpu' '14%' '1.1 GB video memory' 'Info' -Tip 'How busy the graphics card is.'; Update-GlanceSpark $G }
    Set-GlanceTile 'mem' '48%' '7.7 GB of 16.0 GB' 'Info' 0.48 'Memory in use.'
    foreach ($Pair in @(@('disk', @(4, 6, 3, 12, 38, 22, 9, 5, 4, 7, 16, 41, 30, 11, 6, 4, 5, 9, 14, 8, 5, 4, 6, 18, 26, 12, 7, 5, 8, 38)), @('net', @(0.2e6, 0.3e6, 0.2e6, 1.1e6, 2.4e6, 3.2e6, 2.8e6, 0.6e6, 0.3e6, 0.2e6, 0.4e6, 0.3e6, 0.2e6, 0.9e6, 1.6e6, 0.5e6, 0.3e6, 0.2e6, 0.3e6, 0.2e6, 0.4e6, 1.2e6, 2.2e6, 1.4e6, 0.6e6, 0.3e6, 0.2e6, 0.3e6, 0.9e6, 2.7e6)))) {
        $G = $script:Det.Glance[$Pair[0]]
        if ($G -and -not $G.History.Count) { foreach ($V in $Pair[1]) { $G.History.Add($V) } }
        Update-GlanceSpark $G
    }
    Set-GlanceTile 'disk' '38 IOPS' '1.4 MB/s, 3% busy' 'Info' -Tip 'Drive activity.'
    Set-GlanceTile 'net' '2.4 Mbps in' '310 Kbps out' 'Info' -Tip 'Network traffic.'
    $Level = if ($script:Det.DriveLevel) { $script:Det.DriveLevel } else { 'Warning' }
    Set-GlanceTile 'drive' '61.2 GB' 'free of 475.8 GB' $Level (1 - 61.2 / 475.8) 'Free space on the Windows drive.'
}
function Set-Generic {
    $Ui.SystemInfo.Text = 'DESKTOP-7Q2M4KD'; $Ui.SystemInfo.ToolTip = $null
    $Ui.OsText.Text = 'Windows 11 Pro (build 26200)'
    $Ui.DriveText.Text = '212.4 GB free of 476 GB on C:'; $Ui.DriveBar.Value = 100 * (1 - 212.4 / 476); $Ui.DriveBar.Foreground = New-Brush '#0067C0'
    $Ui.WarningsPanel.Visibility = 'Collapsed'
}
$script:ThemeChoice = 'Light'; Set-Theme 'Light'
$Window.WindowStartupLocation = 'Manual'; $Window.Left = Get-ShotLeft 40; $Window.Top = 20; $Window.Width = 920; $Window.Height = 800
$Window.Add_ContentRendered({
    try {
        Wait-Ui 2.5
        Set-Generic
        $Ui.RecommendedButton.RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.Button]::ClickEvent)))
        Wait-Ui 0.6
        Save-WindowPicture $Window 'setup'

        # Choose steps (a dialog): a timer works in it while it is open, then closes it.
        $Tm = New-Object System.Windows.Threading.DispatcherTimer; $Tm.Interval = [TimeSpan]::FromSeconds(1.5)
        $Tm.Add_Tick({
            $this.Stop()
            try {
                $Pw = @($Window.OwnedWindows | Where-Object { $_.Title -like '*Choose steps' })[0]
                $Pw.Left = Get-ShotLeft 60; $Pw.Top = 10; $Pw.Width = 856; $Pw.Height = 1032
                Wait-Ui 0.8
                $Boxes = @(Find-Children $Pw ([System.Windows.Controls.CheckBox]))
                foreach ($B in $Boxes) { if ($B.Tag.Step.Text -match '^(Checking for a pending restart|Clearing browser caches|Running SFC again)') { $B.IsChecked = $true } }
                $Boxes[0].RaiseEvent((New-Object System.Windows.RoutedEventArgs ([System.Windows.Controls.CheckBox]::ClickEvent)))
                Wait-Ui 0.5
                Save-WindowPicture $Pw 'choose-steps'
                $Pw.Close()
            } catch { Log "PICKER ERROR: $_ $($_.ScriptStackTrace)" }
        })
        $Tm.Start()
        Show-StepPicker
        Wait-Ui 0.5

        # System details.
        Show-SystemDetails
        $Dw = $script:Det.Window
        $Dw.Left = Get-ShotLeft 60; $Dw.Top = 10; $Dw.Width = 1096; $Dw.Height = 1032
        $script:Det.AttentionFolded = $false; $script:Det.GlanceFolded = $false; Update-GlanceFold
        $Deadline = (Get-Date).AddSeconds(30)
        while ((Get-Date) -lt $Deadline -and $script:Det.DetailsStatus.Text -notlike 'Collected*') { Wait-Ui 0.5 }
        Update-AttentionList; Update-GlanceLive
        $script:Det.DetailsStatus.Text = $script:Det.DetailsStatus.Text -replace ' on [^.]+\.', ' on DESKTOP-7Q2M4KD.'
        Wait-Ui 1
        Log "details status: $($script:Det.DetailsStatus.Text)"
        Save-WindowPicture $Dw 'system-details'
        Show-DetailView 'Timeline'; Wait-Ui 1
        Save-WindowPicture $Dw 'timeline'
        # Check a connection, filled with sample steps (nothing is checked), the tiles and Worth a look folded away.
        Show-DetailView 'Connection'; Wait-Ui 0.5
        $script:Det.AttentionFolded = $true; $script:Det.GlanceFolded = $true; Update-GlanceFold; Update-AttentionList
        $St = @(Find-Children $Dw ([System.Windows.Controls.Button]) | Where-Object { $_.Tag -is [hashtable] -and $_.Tag.ContainsKey('Pipeline') })[0].Tag
        $St.TargetBox.Text = 'https://intranet.contoso.com/status'; $St.PortBox.Text = '443'
        Clear-EndpointResults $St $St.TargetBox.Text
        $St.Shared.Summary = @{ Name = 'intranet.contoso.com'; Port = 443; Url = 'https://intranet.contoso.com/status' }
        $St.Shared.Verdict = @{ State = 'Ok'; Title = 'Reachable'; Text = 'intranet.contoso.com, port 443 answers: 200 OK in 164 ms.'; Code = '200'; TotalMs = 164 }
        $Sample = @(
            @{ Name = 'Name (DNS)'; State = 'Ok'; Text = 'Found 2 addresses in 14 ms.'; Ms = 14; Lines = @(@{ Label = 'IPv4 addresses'; Value = '203.0.113.24, 203.0.113.25' }, @{ Label = 'Another name for'; Value = 'web01.contoso.com' }, @{ Label = 'Answer from'; Value = 'a DNS server (it was not in the cache)' }, @{ Label = 'Kept for'; Value = '3600 seconds (TTL). A change to this name reaches this computer at most that long after; ipconfig /flushdns forgets it at once.' }, @{ Label = 'DNS server 192.0.2.53 (Wi-Fi)'; Value = '203.0.113.24, 203.0.113.25 (12 ms)' }) }
            @{ Name = 'Way out'; State = 'Info'; Text = 'Leaves by Wi-Fi, through the router 192.0.2.1.' }
            @{ Name = 'Ping'; State = 'Ok'; Text = 'Answers in 18 ms on average (16 to 21 ms), 0 of 4 lost.'; Ms = 18 }
            @{ Name = 'Port 443 (TCP)'; State = 'Ok'; Text = 'Open: connected in 19 ms.'; Ms = 19 }
            @{ Name = 'Windows Firewall'; State = 'Ok'; Text = 'Not in the way: the connection got out.' }
            @{ Name = 'Secure connection (TLS)'; State = 'Ok'; Text = 'TLS 1.3 in 41 ms, with a certificate this computer trusts.'; Ms = 41; Lines = @(@{ Label = 'Certificate for'; Value = 'intranet.contoso.com' }, @{ Label = 'Issued by'; Value = 'Contoso Issuing CA 01' }, @{ Label = 'Valid until'; Value = '9/14/2027 (256 days left)' }, @{ Label = 'Protocol'; Value = 'TLS 1.3, TLS_AES_256_GCM_SHA384' }, @{ Label = 'Key exchange'; Value = 'X25519MLKEM768 (post-quantum hybrid): safe from future quantum computers as well' }, @{ Label = 'Certificate key'; Value = 'RSA 2048-bit, signed with sha256RSA' }) }
            @{ Name = 'Web request (curl)'; State = 'Ok'; Text = '200 OK in 164 ms, after 1 redirect. It works.'; Ms = 164
               Lines = @(@{ Label = 'Answers'; Value = '302 Found -> 200 OK' }, @{ Label = 'Server'; Value = 'Microsoft-IIS/10.0' }, @{ Label = 'Try it yourself'; Value = 'curl.exe -v "https://intranet.contoso.com/status"' })
               Timing = @(@{ Name = 'Redirects'; Ms = 38 }, @{ Name = 'DNS'; Ms = 2 }, @{ Name = 'Connect'; Ms = 19 }, @{ Name = 'TLS'; Ms = 41 }, @{ Name = 'Server'; Ms = 52 }, @{ Name = 'Download'; Ms = 12 }) }
        )
        foreach ($S in $Sample) { Add-EndpointStepRow $St $S }
        Complete-EndpointCheck $St @{ Done = $true }
        Wait-Ui 1.2
        Save-WindowPicture $Dw 'connection-check'
        $Dw.Close(); Wait-Ui 0.5

        # The run: the real step list, "repaired" by the stand-in worker, caught in the DISM repair.
        $Switches = @(Get-SelectedOptions | ForEach-Object { $_.Name })
        @(Get-PlannedSteps ($Switches + @('Unattended', 'SkipInteractive')) | ForEach-Object { "$($_.Text)..." }) | Set-Content (Join-Path $ShotWork 'steps.txt')
        Start-FixUp
        $script:StartTime = (Get-Date).AddMinutes(-24.6)
        $Deadline = (Get-Date).AddSeconds(60)
        while ((Get-Date) -lt $Deadline -and $Ui.StatusTitle.Text -notmatch 'RestoreHealth') { Wait-Ui 0.5 }
        Wait-Ui 3
        Save-WindowPicture $Window 'running'
    } catch { Log "ERROR: $_ $($_.ScriptStackTrace)" }
    $Window.Close()
})
