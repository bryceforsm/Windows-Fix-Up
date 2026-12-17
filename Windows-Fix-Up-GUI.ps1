<#
.SYNOPSIS
    Graphical front end for Windows-Fix-Up.ps1.

.DESCRIPTION
    Shows the optional fixes from Windows-Fix-Up.ps1 as checkboxes, then runs the script
    in the background and streams its output into a live log window.

    The easiest way to start this is to double-click "Windows-Fix-Up-GUI.bat".
    This script elevates itself (UAC prompt) and downloads Windows-Fix-Up.ps1 from GitHub
    if it is not next to this file.

    The option list is read from the param() block of Windows-Fix-Up.ps1, so any new
    switch that has a HelpMessage shows up here automatically. Friendly labels for known
    switches live in $OptionInfo below.
#>
[CmdletBinding()]
param()

$RepoRawBase = 'https://raw.githubusercontent.com/bryceforsm/Windows-Fix-Up/refs/heads/main'
$WinPowerShell = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

function Show-Message {
    param(
        [string]$Text,
        [string]$Buttons = 'OK',
        [string]$Icon = 'Information'
    )
    return [System.Windows.MessageBox]::Show($Text, 'Windows Fix-Up', $Buttons, $Icon)
}

# --- Elevation: relaunch as admin, in Windows PowerShell (STA is required for WPF) ---
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$IsSta = [Threading.Thread]::CurrentThread.ApartmentState -eq 'STA'
if (-not $IsAdmin -or -not $IsSta -or $PSVersionTable.PSEdition -eq 'Core') {
    if (-not $PSCommandPath) {
        Show-Message 'Please save Windows-Fix-Up-GUI.ps1 to a file and run it from there.' -Icon Warning | Out-Null
        exit 1
    }
    $RelaunchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
    try {
        if ($IsAdmin) {
            Start-Process -FilePath $WinPowerShell -ArgumentList $RelaunchArgs -WindowStyle Hidden
        } else {
            Start-Process -FilePath $WinPowerShell -ArgumentList $RelaunchArgs -Verb RunAs -WindowStyle Hidden -ErrorAction Stop
        }
    } catch {
        Show-Message "Windows Fix-Up needs administrator rights to repair Windows.`n`nPlease run it again and click 'Yes' on the permission prompt." -Icon Warning | Out-Null
    }
    exit
}

# --- Native helpers: hide our own console window, keep the PC awake while fixing ---
Add-Type -Namespace FixUpGui -Name Native -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("kernel32.dll")] public static extern uint GetConsoleProcessList(uint[] processList, uint processCount);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);
'@
$ConsoleHandle = [FixUpGui.Native]::GetConsoleWindow()
if ($ConsoleHandle -ne [IntPtr]::Zero) {
    # Only hide the console if we own it; never hide a terminal the user launched us from.
    $ConsoleProcs = New-Object 'uint32[]' 4
    if ([FixUpGui.Native]::GetConsoleProcessList($ConsoleProcs, 4) -le 1) {
        [void][FixUpGui.Native]::ShowWindow($ConsoleHandle, 0)
    }
}
$ES_CONTINUOUS = [uint32]'0x80000000'
$ES_SYSTEM_REQUIRED = [uint32]'0x00000001'

# --- Locate (or download) the main script ---
$ScriptRoot = $PSScriptRoot
$MainScript = Join-Path $ScriptRoot 'Windows-Fix-Up.ps1'
if (-not (Test-Path -LiteralPath $MainScript)) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri "$RepoRawBase/Windows-Fix-Up.ps1" -OutFile $MainScript -ErrorAction Stop
    } catch {
        Show-Message "Windows-Fix-Up.ps1 was not found next to this program and could not be downloaded.`n`n$($_.Exception.Message)`n`nDownload it from github.com/bryceforsm/Windows-Fix-Up and put it in:`n$ScriptRoot" -Icon Error | Out-Null
        exit 1
    }
}

# --- Friendly descriptions for the script's switches ---
$OptionInfo = @{
    RunDiskCleanup        = @{ Group = 'Cleanup and performance'; Label = 'Clean up junk files'
                               Detail = 'Runs Disk Cleanup and clears temp files, logs, error reports, crash dumps and the update cache. Your Downloads folder is never touched.' }
    CleanupUpgradeFolders = @{ Group = 'Cleanup and performance'; Label = 'Remove old Windows upgrade folders'
                               Detail = 'Deletes Windows.old and other leftovers from past Windows upgrades. Often frees 10-30 GB.'
                               Caution = 'You will no longer be able to go back to your previous version of Windows.' }
    RunDiskOptimization   = @{ Group = 'Cleanup and performance'; Label = 'Optimize the system drive'
                               Detail = 'Runs TRIM on an SSD or defragments a hard drive.' }
    DisableBrandBloat     = @{ Group = 'Cleanup and performance'; Label = 'Disable manufacturer background services'
                               Detail = 'Stops and disables background services from HP, Dell, ASUS, Lenovo and Acer.'
                               Caution = 'Manufacturer tools (support assistants, hotkey utilities) may stop working.' }
    InstallWindowsUpdates = @{ Group = 'Updates'; Label = 'Install all Windows Updates'
                               Detail = 'Downloads and installs every available update from Microsoft Update.' }
    ResetWindowsUpdate    = @{ Group = 'Updates'; Label = 'Reset Windows Update'
                               Detail = 'Resets the Windows Update components. Use this when updates fail or get stuck.' }
    UpdateAllWinGet       = @{ Group = 'Updates'; Label = 'Update installed apps'
                               Detail = 'Silently upgrades every app that the Windows Package Manager (winget) can update.' }
    ResetNetwork          = @{ Group = 'Network'; Label = 'Reset network settings'
                               Detail = 'Resets Winsock and TCP/IP, flushes DNS and renews the IP address. Try this for internet problems.'
                               Caution = 'The internet connection drops for a moment.' }
    CleanupNetworking     = @{ Group = 'Network'; Label = 'Remove and reinstall all network adapters'
                               Detail = 'Deep network cleanup (netcfg -d). Windows reinstalls the adapters when it restarts.'
                               Caution = 'Forces a restart. Static IPs, VPN adapters and custom network settings are lost.' }
    DisableHibernation    = @{ Group = 'Power'; Label = 'Turn off hibernation and Fast Startup'
                               Detail = 'Makes shutdowns real shutdowns (fixes many driver glitches) and frees the space used by hiberfil.sys.'
                               Caution = 'Laptops will no longer be able to hibernate.' }
    ResetWMI              = @{ Group = 'Advanced'; Label = 'Force a WMI rebuild'
                               Detail = 'Rebuilds the WMI repository from scratch instead of only repairing it when it is broken.'
                               Caution = 'Only needed for deep WMI corruption.' }
}
$GroupOrder = @('Cleanup and performance', 'Updates', 'Network', 'Power', 'Advanced', 'Other')
$RecommendedOptions = @('RunDiskCleanup', 'RunDiskOptimization', 'InstallWindowsUpdates', 'UpdateAllWinGet')

# Read the switches from the main script's param() block.
$ParseErrors = $null
$ScriptAst = [System.Management.Automation.Language.Parser]::ParseFile($MainScript, [ref]$null, [ref]$ParseErrors)
$Options = @()
foreach ($Param in $ScriptAst.ParamBlock.Parameters) {
    $Name = $Param.Name.VariablePath.UserPath
    if ($Name -eq 'AutoReboot') { continue } # The GUI handles restarting itself
    $Help = $null
    foreach ($Attr in $Param.Attributes) {
        if ($Attr -is [System.Management.Automation.Language.AttributeAst] -and $Attr.TypeName.Name -eq 'Parameter') {
            $HelpArg = $Attr.NamedArguments | Where-Object { $_.ArgumentName -eq 'HelpMessage' } | Select-Object -First 1
            if ($HelpArg) { $Help = $HelpArg.Argument.SafeGetValue() }
        }
    }
    if ([string]::IsNullOrWhiteSpace($Help)) { continue } # Unattended, All, SkipInteractive have no HelpMessage
    $Info = $OptionInfo[$Name]
    if (-not $Info) { $Info = @{ Group = 'Other'; Label = $Name; Detail = $Help } }
    $Options += [PSCustomObject]@{
        Name    = $Name
        Help    = $Help
        Group   = $Info.Group
        Label   = $Info.Label
        Detail  = $Info.Detail
        Caution = $Info.Caution
    }
}
if (-not $Options) {
    Show-Message "Could not read the options from:`n$MainScript`n`nThe file may be damaged. Delete it and run this program again to download a fresh copy." -Icon Error | Out-Null
    exit 1
}

# --- Window layout ---
[xml]$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up" Width="780" Height="760" MinWidth="640" MinHeight="580"
        WindowStartupLocation="CenterScreen" Background="#F3F4F6"
        FontFamily="Segoe UI" FontSize="13">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="16,7"/>
      <Setter Property="Margin" Value="8,0,0,0"/>
      <Setter Property="MinWidth" Value="96"/>
      <Setter Property="Background" Value="White"/>
      <Setter Property="Foreground" Value="#1F2328"/>
      <Setter Property="BorderBrush" Value="#C9CED6"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="4" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsPressed" Value="True"><Setter TargetName="Bd" Property="Opacity" Value="0.7"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Bd" Property="Opacity" Value="0.45"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#0067C0"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="BorderBrush" Value="#005A9E"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
    </Style>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="White"/>
      <Setter Property="BorderBrush" Value="#E1E4E8"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="6"/>
      <Setter Property="Padding" Value="16,12"/>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <Border Grid.Row="0" Background="#0067C0" Padding="22,16">
      <StackPanel>
        <TextBlock Text="Windows Fix-Up" FontSize="24" FontWeight="SemiBold" Foreground="White"/>
        <TextBlock Text="Repairs the most common Windows problems in one go." Foreground="#DCEBFA" Margin="0,2,0,0"/>
      </StackPanel>
    </Border>

    <!-- Setup view -->
    <Grid x:Name="SetupView" Grid.Row="1" Margin="16,14,16,0">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>

      <Border Grid.Row="0" Style="{StaticResource Card}">
        <StackPanel>
          <TextBlock x:Name="SystemInfo" TextWrapping="Wrap" FontWeight="SemiBold"/>
          <TextBlock x:Name="WarningsText" TextWrapping="Wrap" Foreground="#B42318" Margin="0,6,0,0" Visibility="Collapsed"/>
          <TextBlock x:Name="AlwaysRunsText" TextWrapping="Wrap" Foreground="#4B5563" Margin="0,8,0,0"/>
        </StackPanel>
      </Border>

      <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0,10,0,0" Padding="16,10,4,10">
        <DockPanel>
          <TextBlock DockPanel.Dock="Top" Text="Optional fixes" FontSize="15" FontWeight="SemiBold"/>
          <TextBlock DockPanel.Dock="Top" Text="Hover over an option to see its command-line switch." Foreground="#6B7280" FontSize="12" Margin="0,0,0,2"/>
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
            <StackPanel x:Name="OptionsPanel" Margin="0,0,12,0"/>
          </ScrollViewer>
        </DockPanel>
      </Border>

      <Border Grid.Row="2" Style="{StaticResource Card}" Margin="0,10,0,0">
        <StackPanel>
          <CheckBox x:Name="RestartCheck" VerticalContentAlignment="Center">
            <TextBlock Text="Restart automatically when finished (60-second countdown that you can cancel)" TextWrapping="Wrap"/>
          </CheckBox>
          <TextBlock x:Name="RestartNote" TextWrapping="Wrap" Foreground="#B54708" FontSize="12" Margin="22,4,0,0" Visibility="Collapsed"
                     Text="A restart is required because 'Remove and reinstall all network adapters' is selected."/>
        </StackPanel>
      </Border>
    </Grid>

    <!-- Run view -->
    <Grid x:Name="RunView" Grid.Row="1" Margin="16,14,16,0" Visibility="Collapsed">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
      </Grid.RowDefinitions>
      <Border Grid.Row="0" Style="{StaticResource Card}">
        <StackPanel>
          <DockPanel>
            <TextBlock x:Name="ElapsedText" DockPanel.Dock="Right" Foreground="#4B5563" Margin="12,0,0,0"/>
            <TextBlock x:Name="StatusTitle" FontSize="16" FontWeight="SemiBold" TextWrapping="Wrap" Text="Starting..."/>
          </DockPanel>
          <TextBlock x:Name="StatusDetail" TextWrapping="Wrap" Foreground="#4B5563" Margin="0,4,0,10"/>
          <ProgressBar x:Name="Progress" Height="8" IsIndeterminate="True" Foreground="#0067C0" Background="#E5E7EB" BorderThickness="0"/>
          <TextBlock x:Name="RunHint" TextWrapping="Wrap" Foreground="#6B7280" FontSize="12" Margin="0,10,0,0"
                     Text="This often takes 1-3 hours. Some steps sit at the same percentage for a long time; that is normal. Keep the computer plugged in. It will not go to sleep while this runs."/>
        </StackPanel>
      </Border>
      <Border Grid.Row="1" Margin="0,10,0,0" Background="#1E1E1E" CornerRadius="6" Padding="4">
        <TextBox x:Name="LogBox" IsReadOnly="True" Background="#1E1E1E" Foreground="#D4D4D4" BorderThickness="0"
                 FontFamily="Consolas" FontSize="12" TextWrapping="NoWrap"
                 VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto"/>
      </Border>
    </Grid>

    <!-- Footer -->
    <DockPanel Grid.Row="2" Margin="16,12,16,14" LastChildFill="False">
      <StackPanel x:Name="SetupButtons" DockPanel.Dock="Left" Orientation="Horizontal">
        <Button x:Name="RecommendedButton" Content="Recommended" Margin="0" ToolTip="Select the commonly useful, low-risk options"/>
        <Button x:Name="SelectAllButton" Content="Select all"/>
        <Button x:Name="ClearButton" Content="Clear"/>
      </StackPanel>
      <Button x:Name="OpenLogButton" DockPanel.Dock="Left" Content="Open log file" Margin="0" Visibility="Collapsed"/>
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
        <Button x:Name="StopButton" Content="Stop" Visibility="Collapsed"/>
        <Button x:Name="CancelRestartButton" Content="Cancel restart" Visibility="Collapsed"/>
        <Button x:Name="CloseButton" Content="Close" Visibility="Collapsed"/>
        <Button x:Name="RestartNowButton" Content="Restart now" Style="{StaticResource Primary}" Visibility="Collapsed"/>
        <Button x:Name="StartButton" Content="Start Fix-Up" Style="{StaticResource Primary}"/>
      </StackPanel>
    </DockPanel>
  </Grid>
</Window>
'@

$Window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $Xaml))
$Ui = @{}
foreach ($Node in $Xaml.SelectNodes('//*[@*[local-name()="Name"]]')) {
    $ElementName = $Node.Attributes | Where-Object { $_.LocalName -eq 'Name' } | Select-Object -ExpandProperty Value -First 1
    $Ui[$ElementName] = $Window.FindName($ElementName)
}

$BrushConverter = New-Object System.Windows.Media.BrushConverter
function New-Brush([string]$Color) { return $BrushConverter.ConvertFromString($Color) }

# --- System summary and warnings ---
$Os = Get-CimInstance -ClassName Win32_OperatingSystem
$SystemDrive = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'" -ErrorAction SilentlyContinue
$FreeText = if ($SystemDrive) { '{0:N1} GB free on {1}' -f ($SystemDrive.FreeSpace / 1GB), $env:SystemDrive } else { '' }
$Ui.SystemInfo.Text = "$env:COMPUTERNAME  |  $($Os.Caption) (build $($Os.BuildNumber))  |  $FreeText"

$Warnings = @()
if ((Get-CimInstance -ClassName Win32_ComputerSystem).BootupState -like 'Fail*') {
    $Warnings += 'You are in Safe Mode. Some repairs may not work until you restart normally.'
}
if (Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue | Where-Object { $_.BatteryStatus -eq 1 }) {
    $Warnings += 'This computer is running on battery. Plug it in before starting.'
}
if ([int]$Os.BuildNumber -lt 10240) {
    $Warnings += 'Windows Fix-Up is designed for Windows 10 and newer and will refuse to run on this version.'
}
if ($Warnings) {
    $Ui.WarningsText.Text = ($Warnings -join "`n")
    $Ui.WarningsText.Visibility = 'Visible'
}

$Ui.AlwaysRunsText.Text = 'Every run checks and repairs WMI, scans system files (SFC, twice), repairs the Windows image (DISM), resets the print spooler, clears the Microsoft Store cache, re-registers built-in apps, rebuilds the search index, and schedules a disk check (CHKDSK) for the next restart.'

# --- Option checkboxes ---
$CheckBoxes = @()
foreach ($Group in $GroupOrder) {
    $GroupOptions = @($Options | Where-Object { $_.Group -eq $Group })
    if (-not $GroupOptions) { continue }

    $Header = New-Object System.Windows.Controls.TextBlock
    $Header.Text = $Group.ToUpper()
    $Header.FontSize = 11
    $Header.FontWeight = [System.Windows.FontWeights]::SemiBold
    $Header.Foreground = New-Brush '#0067C0'
    $Header.Margin = New-Object System.Windows.Thickness(0, 12, 0, 2)
    [void]$Ui.OptionsPanel.Children.Add($Header)

    foreach ($Opt in $GroupOptions) {
        $Text = New-Object System.Windows.Controls.StackPanel

        $LabelBlock = New-Object System.Windows.Controls.TextBlock
        $LabelBlock.Text = $Opt.Label
        $LabelBlock.FontWeight = [System.Windows.FontWeights]::SemiBold
        $LabelBlock.TextWrapping = 'Wrap'
        [void]$Text.Children.Add($LabelBlock)

        $DetailBlock = New-Object System.Windows.Controls.TextBlock
        $DetailBlock.Text = $Opt.Detail
        $DetailBlock.Foreground = New-Brush '#4B5563'
        $DetailBlock.TextWrapping = 'Wrap'
        [void]$Text.Children.Add($DetailBlock)

        if ($Opt.Caution) {
            $CautionBlock = New-Object System.Windows.Controls.TextBlock
            $CautionBlock.Text = "Caution: $($Opt.Caution)"
            $CautionBlock.Foreground = New-Brush '#B54708'
            $CautionBlock.FontSize = 12
            $CautionBlock.TextWrapping = 'Wrap'
            [void]$Text.Children.Add($CautionBlock)
        }

        $CheckBox = New-Object System.Windows.Controls.CheckBox
        $CheckBox.Content = $Text
        $CheckBox.Tag = $Opt
        $CheckBox.Margin = New-Object System.Windows.Thickness(0, 5, 0, 5)
        $CheckBox.ToolTip = "-$($Opt.Name)`n$($Opt.Help)"
        $CheckBox.Add_Click({ Update-RestartState })
        [void]$Ui.OptionsPanel.Children.Add($CheckBox)
        $CheckBoxes += $CheckBox
    }
}

function Get-SelectedOptions {
    return @($CheckBoxes | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag })
}

function Update-RestartState {
    $ForcesRestart = @(Get-SelectedOptions | Where-Object { $_.Name -eq 'CleanupNetworking' }).Count -gt 0
    if ($ForcesRestart) {
        $Ui.RestartCheck.IsChecked = $true
        $Ui.RestartCheck.IsEnabled = $false
        $Ui.RestartNote.Visibility = 'Visible'
    } else {
        $Ui.RestartCheck.IsEnabled = $true
        $Ui.RestartNote.Visibility = 'Collapsed'
    }
}

$Ui.RecommendedButton.Add_Click({
    foreach ($Cb in $CheckBoxes) { $Cb.IsChecked = $RecommendedOptions -contains $Cb.Tag.Name }
    Update-RestartState
})
$Ui.SelectAllButton.Add_Click({
    foreach ($Cb in $CheckBoxes) { $Cb.IsChecked = $true }
    Update-RestartState
})
$Ui.ClearButton.Add_Click({
    foreach ($Cb in $CheckBoxes) { $Cb.IsChecked = $false }
    Update-RestartState
})

# --- Running the script ---
$script:Proc = $null
$script:Readers = @()
$script:Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
$script:StartTime = $null
$script:SawCompleted = $false
$script:UserStopped = $false
$script:LastLineBlank = $false
$script:StepsDone = 0
$script:WantRestart = $false
$script:LogFile = $null
$script:Finished = $false
$script:RestartSecondsLeft = 0

$StepPattern = '^\[\d{2}/\d{2}/\d{4}\|\d{2}:\d{2}:\d{2}\]\s+(.+)$'
$DismProgressPattern = '^\s*\[[=\s]*(\d{1,3}(?:\.\d+)?)%[=\s]*\]\s*$'
$SfcProgressPattern = 'Verification\s+(\d{1,3})%\s+complete'
$DividerPattern = '^-{20,}$'

$ReaderScript = {
    param($Reader, $Queue)
    try {
        while ($null -ne ($Line = $Reader.ReadLine())) { $Queue.Enqueue($Line) }
    } catch { }
}

function Start-Reader($Stream) {
    $Runspace = [runspacefactory]::CreateRunspace()
    $Runspace.Open()
    $Shell = [powershell]::Create()
    $Shell.Runspace = $Runspace
    [void]$Shell.AddScript($ReaderScript).AddArgument($Stream).AddArgument($script:Queue)
    return [PSCustomObject]@{ Shell = $Shell; Handle = $Shell.BeginInvoke(); Runspace = $Runspace }
}

function Set-StepProgress([double]$Percent) {
    $Ui.Progress.IsIndeterminate = $false
    $Ui.Progress.Value = [Math]::Min(100, $Percent)
    $Ui.StatusDetail.Text = "$Percent% complete"
}

# Turns one raw output line into log text (or $null to skip it) and updates the status area.
function Convert-OutputLine([string]$Line) {
    # SFC writes UTF-16 even when redirected, which shows up as NUL characters here.
    $Clean = ($Line -replace "`0", '').TrimEnd()

    if ($Clean -match $DismProgressPattern -or $Clean -match $SfcProgressPattern) {
        Set-StepProgress ([double]$Matches[1])
        return $null
    }
    if ($Clean -match $StepPattern) {
        $Message = $Matches[1]
        $Ui.StatusTitle.Text = $Message
        $Ui.StatusDetail.Text = "Steps finished: $script:StepsDone"
        $Ui.Progress.IsIndeterminate = $true
        if ($Message -like 'Windows Fix Up completed!*') { $script:SawCompleted = $true }
    }
    if ($Clean -match $DividerPattern) {
        $script:StepsDone++
        $Clean = '-' * 100
    }
    if ($Clean -eq '') {
        if ($script:LastLineBlank) { return $null }
        $script:LastLineBlank = $true
    } else {
        $script:LastLineBlank = $false
    }
    return $Clean
}

function Find-LogFile {
    if ($script:LogFile -and (Test-Path -LiteralPath $script:LogFile)) { return $script:LogFile }
    $Candidate = Get-ChildItem -LiteralPath $ScriptRoot -Filter 'Windows-Fix-Up_*.log' -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -ge $script:StartTime.AddSeconds(-10) } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($Candidate) { $script:LogFile = $Candidate.FullName }
    return $script:LogFile
}

function Stop-FixUpProcess {
    if ($script:Proc -and -not $script:Proc.HasExited) {
        # Kill the whole tree so SFC/DISM/etc. started by the script stop too.
        & taskkill.exe /PID $script:Proc.Id /T /F 2>&1 | Out-Null
    }
}

function Start-FixUp {
    $Selected = Get-SelectedOptions

    $Summary = if ($Selected) { "Optional fixes:`n" + (($Selected | ForEach-Object { "  - $($_.Label)" }) -join "`n") } else { 'No optional fixes selected (standard repairs only).' }
    $Cautions = @($Selected | Where-Object { $_.Caution } | ForEach-Object { "  - $($_.Caution)" })
    $CautionText = if ($Cautions) { "`n`nPlease note:`n" + ($Cautions -join "`n") } else { '' }
    $Answer = Show-Message "$Summary$CautionText`n`nThis can take several hours. Save your work and close other programs first.`n`nStart now?" -Buttons YesNo -Icon Question
    if ($Answer -ne 'Yes') { return }

    $script:WantRestart = [bool]$Ui.RestartCheck.IsChecked
    $script:StartTime = Get-Date

    $ArgList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$MainScript`"", '-Unattended', '-SkipInteractive')
    $ArgList += $Selected | ForEach-Object { "-$($_.Name)" }

    $Psi = New-Object System.Diagnostics.ProcessStartInfo
    $Psi.FileName = $WinPowerShell
    $Psi.Arguments = $ArgList -join ' '
    $Psi.WorkingDirectory = $ScriptRoot
    $Psi.UseShellExecute = $false
    $Psi.RedirectStandardOutput = $true
    $Psi.RedirectStandardError = $true
    $Psi.CreateNoWindow = $true

    try {
        $script:Proc = [System.Diagnostics.Process]::Start($Psi)
    } catch {
        Show-Message "Could not start Windows-Fix-Up.ps1.`n`n$($_.Exception.Message)" -Icon Error | Out-Null
        return
    }
    $script:Readers = @((Start-Reader $script:Proc.StandardOutput), (Start-Reader $script:Proc.StandardError))

    [void][FixUpGui.Native]::SetThreadExecutionState($ES_CONTINUOUS -bor $ES_SYSTEM_REQUIRED)

    $Ui.SetupView.Visibility = 'Collapsed'
    $Ui.SetupButtons.Visibility = 'Collapsed'
    $Ui.StartButton.Visibility = 'Collapsed'
    $Ui.RunView.Visibility = 'Visible'
    $Ui.StopButton.Visibility = 'Visible'
    $Ui.OpenLogButton.Visibility = 'Visible'
    $Ui.LogBox.AppendText("Started $($script:StartTime.ToString('g')) with: $($ArgList[5..($ArgList.Count - 1)] -join ' ')`r`n`r`n")
    $Window.Title = 'Windows Fix-Up - Running'
    $PollTimer.Start()
}

function Complete-FixUp {
    $PollTimer.Stop()
    $script:Finished = $true
    foreach ($R in $script:Readers) {
        try { $R.Shell.Dispose(); $R.Runspace.Dispose() } catch { }
    }
    [void][FixUpGui.Native]::SetThreadExecutionState($ES_CONTINUOUS)

    $Ui.StopButton.Visibility = 'Collapsed'
    $Ui.CloseButton.Visibility = 'Visible'
    $Ui.Progress.IsIndeterminate = $false
    $Ui.Progress.Value = 100
    $Ui.RunHint.Visibility = 'Collapsed'

    if ($script:SawCompleted) {
        $Ui.StatusTitle.Text = 'Windows Fix-Up finished.'
        $Ui.StatusDetail.Text = 'Restart the computer to finish the repairs (the disk check runs during the restart).'
        $Ui.RestartNowButton.Visibility = 'Visible'
        $Window.Title = 'Windows Fix-Up - Finished'
        if ($script:WantRestart) { Start-RestartCountdown }
    } elseif ($script:UserStopped) {
        $Ui.StatusTitle.Text = 'Stopped.'
        $Ui.StatusDetail.Text = 'Windows Fix-Up was stopped before it finished. You can run it again at any time.'
        $Ui.Progress.Foreground = New-Brush '#9CA3AF'
        $Window.Title = 'Windows Fix-Up - Stopped'
    } else {
        $Ui.StatusTitle.Text = 'Windows Fix-Up ended unexpectedly.'
        $Ui.StatusDetail.Text = "Exit code $($script:Proc.ExitCode). Check the log below or open the log file for details."
        $Ui.Progress.Foreground = New-Brush '#B42318'
        $Window.Title = 'Windows Fix-Up - Ended'
    }
}

function Start-RestartCountdown {
    $script:RestartSecondsLeft = 60
    $Ui.CancelRestartButton.Visibility = 'Visible'
    $Ui.StatusTitle.Text = "Restarting in $script:RestartSecondsLeft seconds..."
    $RestartTimer.Start()
}

function Stop-RestartCountdown {
    $RestartTimer.Stop()
    $Ui.CancelRestartButton.Visibility = 'Collapsed'
    $Ui.StatusTitle.Text = 'Windows Fix-Up finished.'
}

function Invoke-Restart {
    $RestartTimer.Stop()
    & shutdown.exe /r /t 5 /c 'Restarting to finish Windows Fix-Up...'
    $Window.Close()
}

$PollTimer = New-Object System.Windows.Threading.DispatcherTimer
$PollTimer.Interval = [TimeSpan]::FromMilliseconds(250)
$PollTimer.Add_Tick({
    $Builder = New-Object System.Text.StringBuilder
    $Line = $null
    $Count = 0
    while ($Count -lt 2000 -and $script:Queue.TryDequeue([ref]$Line)) {
        $Count++
        $Out = Convert-OutputLine $Line
        if ($null -ne $Out) { [void]$Builder.Append($Out).Append("`r`n") }
    }
    if ($Builder.Length -gt 0) {
        $Box = $Ui.LogBox
        $AtBottom = ($Box.VerticalOffset + $Box.ViewportHeight) -ge ($Box.ExtentHeight - 30)
        $Box.AppendText($Builder.ToString())
        if ($AtBottom) { $Box.ScrollToEnd() }
    }

    $Ui.ElapsedText.Text = 'Elapsed {0:hh\:mm\:ss}' -f ((Get-Date) - $script:StartTime)

    $ReadersDone = @($script:Readers | Where-Object { -not $_.Handle.IsCompleted }).Count -eq 0
    if ($script:Proc.HasExited -and $ReadersDone -and $script:Queue.IsEmpty) {
        Complete-FixUp
    }
})

$RestartTimer = New-Object System.Windows.Threading.DispatcherTimer
$RestartTimer.Interval = [TimeSpan]::FromSeconds(1)
$RestartTimer.Add_Tick({
    $script:RestartSecondsLeft--
    if ($script:RestartSecondsLeft -le 0) {
        Invoke-Restart
    } else {
        $Ui.StatusTitle.Text = "Restarting in $script:RestartSecondsLeft seconds..."
    }
})

$Ui.StartButton.Add_Click({ Start-FixUp })
$Ui.StopButton.Add_Click({
    $Answer = Show-Message "Stop Windows Fix-Up now?`n`nThe current step will be interrupted. It is safe to run Windows Fix-Up again later." -Buttons YesNo -Icon Warning
    if ($Answer -eq 'Yes') {
        $script:UserStopped = $true
        $Ui.StatusTitle.Text = 'Stopping...'
        Stop-FixUpProcess
    }
})
$Ui.OpenLogButton.Add_Click({
    $Path = Find-LogFile
    if ($Path) {
        Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$Path`""
    } else {
        Show-Message "The log file has not been created yet. Logs are saved in:`n$ScriptRoot" | Out-Null
    }
})
$Ui.RestartNowButton.Add_Click({ Invoke-Restart })
$Ui.CancelRestartButton.Add_Click({ Stop-RestartCountdown })
$Ui.CloseButton.Add_Click({ $Window.Close() })

$Window.Add_Closing({
    param($Sender, $E)
    if ($script:Proc -and -not $script:Finished -and -not $script:Proc.HasExited) {
        $Answer = Show-Message "Windows Fix-Up is still running.`n`nStop it and close?" -Buttons YesNo -Icon Warning
        if ($Answer -ne 'Yes') { $E.Cancel = $true; return }
        $script:UserStopped = $true
        Stop-FixUpProcess
    }
    $RestartTimer.Stop()
    $PollTimer.Stop()
})

[void]$Window.ShowDialog()
[void][FixUpGui.Native]::SetThreadExecutionState($ES_CONTINUOUS)
