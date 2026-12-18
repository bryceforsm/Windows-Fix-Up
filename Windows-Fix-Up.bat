<# : Windows Fix-Up. This first line lets the file be both a batch file and a PowerShell script.
@echo off
:: ---------------------------------------------------------------------------
:: Windows Fix-Up
:: Double-click this file to open the Windows Fix-Up window.
::
:: This one file is the whole tool: the batch lines here start PowerShell,
:: and everything below them is the PowerShell script (GUI and repairs).
:: It copies itself to %LOCALAPPDATA%\Windows-Fix-Up\Windows-Fix-Up.ps1, runs
:: from there (logs are saved there too) and asks for administrator rights.
::
:: Command line: Windows-Fix-Up.bat -Unattended -RunDiskCleanup ... runs the
:: repairs in this window instead of the GUI. See the README for all switches.
::
:: Project: https://github.com/bryceforsm/Windows-Fix-Up
:: Generated from src\Windows-Fix-Up.ps1 by tools\Build-WindowsFixUp.ps1.
:: Edit that file, not this one.
:: ---------------------------------------------------------------------------
setlocal
set "FIXUP_DIR=%LOCALAPPDATA%\Windows-Fix-Up"
set "FIXUP_PS1=%FIXUP_DIR%\Windows-Fix-Up.ps1"
if not exist "%FIXUP_DIR%" mkdir "%FIXUP_DIR%"
copy /y "%~f0" "%FIXUP_PS1%" >nul
if errorlevel 1 (
    echo Windows Fix-Up could not copy itself to "%FIXUP_DIR%".
    pause
    exit /b 1
)

:: Use PowerShell 7 if it is installed, otherwise Windows PowerShell 5.1 (built into Windows).
set "PS_EXE="
if exist "%ProgramW6432%\PowerShell\7\pwsh.exe" set "PS_EXE=%ProgramW6432%\PowerShell\7\pwsh.exe"
if not defined PS_EXE if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "PS_EXE=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined PS_EXE for /f "delims=" %%P in ('where pwsh.exe 2^>nul') do if not defined PS_EXE set "PS_EXE=%%P"
if not defined PS_EXE set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

:: No arguments: open the GUI without a console window (it asks for admin rights itself).
if "%~1"=="" (
    start "" "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%FIXUP_PS1%"
    exit /b 0
)
:: With arguments: run in this window.
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%FIXUP_PS1%" %*
exit /b %errorlevel%
#>
<#
.SYNOPSIS
    Windows Fix-Up: repairs the most common Windows problems in one go.

.DESCRIPTION
    Runs a sequence of common Windows repair and maintenance tasks (WMI, SFC, DISM, print spooler,
    Microsoft Store, built-in apps, search index, CHKDSK) plus any optional fixes you switch on.

    Double-click Windows-Fix-Up.bat to open the GUI. With any of the switches below it runs in the
    console instead (-Cli shows the text menu). Works in PowerShell 7 if it is installed and falls back
    to Windows PowerShell 5.1. The file is both a batch file and a PowerShell script: rename a copy to
    .ps1 to run it directly from PowerShell.

    The GUI's option list is read from the param() block below, so a new switch with a HelpMessage
    shows up in the GUI automatically. Friendly labels for known switches live in $OptionInfo.
#>param(
    [switch]$Unattended, # Runs the script without any user prompts. It will not ask for confirmation to start
    [Parameter(HelpMessage = 'Automatically restart upon completion')]
    [switch]$AutoReboot,
    [Parameter(HelpMessage = 'Forces a rebuild of the WMI repository')]
    [switch]$ResetWMI,
    [Parameter(HelpMessage = 'Disables hibernation and fast boot')]
    [switch]$DisableHibernation,
    [Parameter(HelpMessage = 'Disables services for Dell, HP, etc.')]
    [switch]$DisableBrandBloat, 
    [Parameter(HelpMessage = 'Trims or defrags C: drive')]
    [switch]$RunDiskOptimization,
    [Parameter(HelpMessage = 'Runs Disk Cleanup, clears temp/log/WER/crash/Delivery Optimization cache (excludes Downloads)')]
    [switch]$RunDiskCleanup,
    [Parameter(HelpMessage = 'Remove leftover Windows upgrade folders (Windows.old, $Windows.~BT, etc.)')]
    [switch]$CleanupUpgradeFolders,
    [Parameter(HelpMessage = 'Reset TCP/IP stack and release/renew IP')]
    [switch]$ResetNetwork,
    [Parameter(HelpMessage = 'Cleanup all networking devices. Will force a reboot after completion')]
    [switch]$CleanupNetworking,
    [Parameter(HelpMessage = 'Reset components of Windows Update')]
    [switch]$ResetWindowsUpdate,
    [Parameter(HelpMessage = 'Installs all Windows Updates')]
    [switch]$InstallWindowsUpdates,
    [Parameter(HelpMessage = 'Uses WinGet to update any apps that are supported')]
    [switch]$UpdateAllWinGet,
    [switch]$All, # CAUTION: Overrides all parameters and enables them
    [switch]$SkipInteractive, # Skips the interactive selection menu
    [switch]$Cli, # Uses the text menu in this window instead of opening the GUI
    [switch]$UseWindowsPowerShell # Always uses Windows PowerShell 5.1, even if PowerShell 7 is installed
)

# Works in Windows PowerShell 5.1 and PowerShell 7. A few steps are only reliable in 5.1 (see Invoke-WindowsPowerShell).
$IsPwsh = $PSVersionTable.PSEdition -eq 'Core'
$WinPowerShellExe = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'

# No switches (other than -UseWindowsPowerShell): open the GUI. Any other switch: run the repairs in the console.
$GuiMode = @($PSBoundParameters.Keys | Where-Object { $_ -ne 'UseWindowsPowerShell' }).Count -eq 0

if ($GuiMode) {
#region ================================ GUI ================================
# Shows the optional fixes as switches, then runs this same file with those switches in a
# background process and streams its output into a live log window. Always ends with exit.
$CurrentExe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$IsCore = $IsPwsh

# Returns the PowerShell to run in: PowerShell 7 or newer if installed, otherwise Windows PowerShell 5.1.
function Get-PreferredPowerShell {
    if ($UseWindowsPowerShell) { return $WinPowerShellExe }
    $Candidates = @()
    foreach ($Root in @($env:ProgramFiles, ${env:ProgramW6432})) {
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

function Start-Relaunch {
    param([string]$Exe, [switch]$Elevate, [switch]$ForceWindowsPowerShell)
    $RelaunchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
    if ($UseWindowsPowerShell -or $ForceWindowsPowerShell) { $RelaunchArgs += '-UseWindowsPowerShell' }
    $StartArgs = @{ FilePath = $Exe; ArgumentList = $RelaunchArgs; WindowStyle = 'Hidden'; ErrorAction = 'Stop' }
    if ($Elevate) { $StartArgs.Verb = 'RunAs' }
    Start-Process @StartArgs
}

$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# --- Load WPF. If a PowerShell 7 install cannot, fall back to Windows PowerShell 5.1 ---
try {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase -ErrorAction Stop
} catch {
    if ($IsCore -and $PSCommandPath -and (Test-Path -LiteralPath $WinPowerShellExe)) {
        try { Start-Relaunch -Exe $WinPowerShellExe -Elevate:(-not $IsAdmin) -ForceWindowsPowerShell } catch { }
    }
    exit 1
}

function Show-Message {
    param(
        [string]$Text,
        [string]$Buttons = 'OK',
        [string]$Icon = 'Information'
    )
    return [System.Windows.MessageBox]::Show($Text, 'Windows Fix-Up', $Buttons, $Icon)
}

# --- Elevation: relaunch as admin (STA is required for WPF) ---
$IsSta = [Threading.Thread]::CurrentThread.ApartmentState -eq 'STA'
$IsSupportedEngine = (-not $IsCore -or $PSVersionTable.PSVersion.Major -ge 7) -and (-not $UseWindowsPowerShell -or -not $IsCore)
if (-not $IsAdmin -or -not $IsSta -or -not $IsSupportedEngine) {
    if (-not $PSCommandPath) {
        Show-Message 'Please start Windows Fix-Up by double-clicking Windows-Fix-Up.bat.' -Icon Warning | Out-Null
        exit 1
    }
    # Stay in this PowerShell if it is a supported one; otherwise pick the best one installed.
    $Target = if ($IsSupportedEngine) { $CurrentExe } else { Get-PreferredPowerShell }
    try {
        Start-Relaunch -Exe $Target -Elevate:(-not $IsAdmin)
    } catch {
        Show-Message "Windows Fix-Up needs administrator rights to repair Windows.`n`nPlease run it again and click 'Yes' on the permission prompt." -Icon Warning | Out-Null
    }
    exit
}
$EngineLabel = if ($IsCore) { "PowerShell $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)" } else { 'Windows PowerShell 5.1' }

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

# --- The fix-up part of this same file is what runs when Start is clicked ---
$ScriptRoot = $PSScriptRoot
$MainScript = $PSCommandPath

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
$SwitchNames = @($ScriptAst.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath })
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
    Show-Message "Could not read the options from:`n$MainScript`n`nThe file may be damaged. Please download Windows-Fix-Up.bat again." -Icon Error | Out-Null
    exit 1
}

# --- Window layout ---
[xml]$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up" Width="920" Height="800" MinWidth="760" MinHeight="600"
        WindowStartupLocation="CenterScreen" Background="#F1F4F8"
        FontFamily="Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Display">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="16,8"/>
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
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Background" Value="#0067C0"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="BorderBrush" Value="#005A9E"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Padding" Value="24,9"/>
    </Style>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="White"/>
      <Setter Property="BorderBrush" Value="#E1E5EB"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="10"/>
      <Setter Property="Padding" Value="18,14"/>
    </Style>
    <!-- A checkbox drawn as a row with an on/off switch on the right -->
    <Style x:Key="Toggle" TargetType="CheckBox">
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Border x:Name="Row" Background="Transparent" CornerRadius="8" Padding="10,8">
              <DockPanel>
                <Grid DockPanel.Dock="Right" Width="40" Height="20" Margin="14,1,0,0" VerticalAlignment="Top">
                  <Border x:Name="Track" CornerRadius="10" Background="White" BorderBrush="#8A9099" BorderThickness="1"/>
                  <Ellipse x:Name="Knob" Width="12" Height="12" Fill="#5F6670" HorizontalAlignment="Left" Margin="4,0,0,0"/>
                </Grid>
                <ContentPresenter VerticalAlignment="Center"/>
              </DockPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Row" Property="Background" Value="#F3F6FA"/></Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Track" Property="Background" Value="#0067C0"/>
                <Setter TargetName="Track" Property="BorderBrush" Value="#0067C0"/>
                <Setter TargetName="Knob" Property="Fill" Value="White"/>
                <Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
                <Setter TargetName="Knob" Property="Margin" Value="0,0,4,0"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Row" Property="Background" Value="#E8F1FB"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Row" Property="Opacity" Value="0.6"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <!-- Header -->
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
          <TextBlock Text="&#xE90F;" FontFamily="Segoe MDL2 Assets" FontSize="26" Foreground="White"
                     HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <Border DockPanel.Dock="Right" VerticalAlignment="Top" CornerRadius="10" Background="#26FFFFFF" Padding="10,3">
          <TextBlock x:Name="EngineBadge" Foreground="White" FontSize="11"/>
        </Border>
        <StackPanel VerticalAlignment="Center">
          <TextBlock Text="Windows Fix-Up" FontSize="26" FontWeight="SemiBold" Foreground="White"/>
          <TextBlock Text="Repairs the most common Windows problems in one go." Foreground="#DCEBFA" Margin="0,2,0,0"/>
        </StackPanel>
      </DockPanel>
    </Border>

    <!-- Setup view -->
    <Grid x:Name="SetupView" Grid.Row="1" Margin="18,16,18,0">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>

      <Border Grid.Row="0" Style="{StaticResource Card}">
        <StackPanel>
          <TextBlock x:Name="SystemInfo" TextWrapping="Wrap" FontWeight="SemiBold"/>
          <Border x:Name="WarningsPanel" Background="#FEF3F2" BorderBrush="#FECDCA" BorderThickness="1" CornerRadius="6"
                  Padding="10,6" Margin="0,8,0,0" Visibility="Collapsed">
            <TextBlock x:Name="WarningsText" TextWrapping="Wrap" Foreground="#B42318"/>
          </Border>
          <TextBlock x:Name="AlwaysRunsText" TextWrapping="Wrap" Foreground="#4B5563" Margin="0,8,0,0"/>
        </StackPanel>
      </Border>

      <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0,12,0,0" Padding="10,12,4,10">
        <DockPanel>
          <DockPanel DockPanel.Dock="Top" Margin="8,0,14,0">
            <TextBlock x:Name="SelectedCount" DockPanel.Dock="Right" Foreground="#0067C0" FontWeight="SemiBold" VerticalAlignment="Bottom"/>
            <StackPanel>
              <TextBlock Text="Optional fixes" FontSize="16" FontWeight="SemiBold"/>
              <TextBlock Text="Switch on anything you want to add. Hover over an option to see its command-line switch." Foreground="#6B7280" FontSize="12" TextWrapping="Wrap"/>
            </StackPanel>
          </DockPanel>
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Margin="0,4,0,0">
            <StackPanel x:Name="OptionsPanel" Margin="0,0,10,0"/>
          </ScrollViewer>
        </DockPanel>
      </Border>

      <Border Grid.Row="2" Style="{StaticResource Card}" Margin="0,12,0,0" Padding="8,6">
        <StackPanel>
          <CheckBox x:Name="RestartCheck" Style="{StaticResource Toggle}">
            <StackPanel>
              <TextBlock Text="Restart automatically when finished" FontWeight="SemiBold"/>
              <TextBlock Text="A 60-second countdown that you can cancel." Foreground="#4B5563" TextWrapping="Wrap"/>
              <TextBlock x:Name="RestartNote" TextWrapping="Wrap" Foreground="#B54708" FontSize="12" Visibility="Collapsed"
                         Text="Required because 'Remove and reinstall all network adapters' is switched on."/>
            </StackPanel>
          </CheckBox>
        </StackPanel>
      </Border>
    </Grid>

    <!-- Run view -->
    <Grid x:Name="RunView" Grid.Row="1" Margin="18,16,18,0" Visibility="Collapsed">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
      </Grid.RowDefinitions>
      <Border x:Name="StatusCard" Grid.Row="0" Style="{StaticResource Card}">
        <DockPanel>
          <Border x:Name="StatusIconBg" DockPanel.Dock="Left" Width="44" Height="44" CornerRadius="22" Background="#E8F1FB"
                  Margin="0,0,14,0" VerticalAlignment="Top">
            <TextBlock x:Name="StatusIcon" Text="&#xE895;" FontFamily="Segoe MDL2 Assets" FontSize="20" Foreground="#0067C0"
                       HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <StackPanel>
            <DockPanel>
              <TextBlock x:Name="ElapsedText" DockPanel.Dock="Right" Foreground="#4B5563" Margin="12,0,0,0" FontFamily="Consolas"/>
              <TextBlock x:Name="StatusTitle" FontSize="17" FontWeight="SemiBold" TextWrapping="Wrap" Text="Starting..."/>
            </DockPanel>
            <TextBlock x:Name="StatusDetail" TextWrapping="Wrap" Foreground="#4B5563" Margin="0,4,0,0"/>
            <TextBlock x:Name="StepNote" TextTrimming="CharacterEllipsis" Foreground="#6B7280" FontSize="12" Margin="0,2,0,0"/>
            <ProgressBar x:Name="Progress" Height="8" IsIndeterminate="True" Foreground="#0067C0" Background="#E5E7EB" BorderThickness="0" Margin="0,10,0,0"/>
            <TextBlock x:Name="RunHint" TextWrapping="Wrap" Foreground="#6B7280" FontSize="12" Margin="0,10,0,0"
                       Text="This often takes 1-3 hours. Some steps sit at the same percentage for a long time; that is normal. Keep the computer plugged in. It will not go to sleep while this runs."/>
          </StackPanel>
        </DockPanel>
      </Border>
      <Grid Grid.Row="1" Margin="0,12,0,0">
        <Grid.ColumnDefinitions>
          <ColumnDefinition Width="310"/>
          <ColumnDefinition Width="*"/>
        </Grid.ColumnDefinitions>
        <Border Grid.Column="0" Style="{StaticResource Card}" Padding="14,12,4,12" Margin="0,0,12,0">
          <DockPanel>
            <DockPanel DockPanel.Dock="Top" Margin="0,0,12,8">
              <TextBlock x:Name="StepsCount" DockPanel.Dock="Right" Foreground="#0067C0" FontWeight="SemiBold" FontSize="12" VerticalAlignment="Center"/>
              <TextBlock Text="Steps" FontSize="15" FontWeight="SemiBold"/>
            </DockPanel>
            <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
              <StackPanel x:Name="StepsPanel" Margin="0,0,10,0"/>
            </ScrollViewer>
          </DockPanel>
        </Border>
        <Border Grid.Column="1" Background="#16181D" CornerRadius="10" Padding="6">
          <TextBox x:Name="LogBox" IsReadOnly="True" Background="#16181D" Foreground="#D4D4D4" BorderThickness="0"
                   FontFamily="Consolas" FontSize="12" TextWrapping="NoWrap"
                   VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto"/>
        </Border>
      </Grid>
    </Grid>

    <!-- Footer -->
    <DockPanel Grid.Row="2" Margin="18,14,18,16" LastChildFill="False">
      <StackPanel x:Name="SetupButtons" DockPanel.Dock="Left" Orientation="Horizontal">
        <Button x:Name="RecommendedButton" Content="Recommended" Margin="0" ToolTip="Switch on the commonly useful, low-risk options"/>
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
$Ui.EngineBadge.Text = "Running on $EngineLabel"
$Ui.EngineBadge.ToolTip = $CurrentExe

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
    $Ui.WarningsPanel.Visibility = 'Visible'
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
    $Header.Margin = New-Object System.Windows.Thickness(10, 14, 0, 2)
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
        $CheckBox.Style = $Window.FindResource('Toggle')
        $CheckBox.Content = $Text
        $CheckBox.Tag = $Opt
        $CheckBox.Margin = New-Object System.Windows.Thickness(0, 1, 0, 1)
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
    $Selected = @(Get-SelectedOptions)
    $Ui.SelectedCount.Text = "$($Selected.Count) of $($CheckBoxes.Count) on"
    $ForcesRestart = @($Selected | Where-Object { $_.Name -eq 'CleanupNetworking' }).Count -gt 0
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
Update-RestartState

# --- Running the script ---
$script:Proc = $null
$script:Readers = @()
$script:Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
$script:StartTime = $null
$script:SawCompleted = $false
$script:UserStopped = $false
$script:LastLineBlank = $false
$script:Steps = @()       # The planned steps (see Get-PlannedSteps), in the order the repairs run them
$script:StepIndex = -1    # Index of the step that started most recently
$script:StepPercent = $null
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

# --- The step checklist ---
# The steps are read from the repairs section of this file: every Invoke-Task call is a step. A step inside
# if (...) blocks that only test switches is listed when the chosen switches make the test true. A step that
# depends on something only known while running (for example "is winget installed") is listed, and is shown
# as skipped if the repairs pass it by. So a new Invoke-Task step shows up here without any GUI changes.

# Evaluates an if() condition for the chosen switches: $true, $false, or $null when it depends on more than switches.
function Test-StepCondition($Node, [string[]]$On) {
    if ($Node -is [System.Management.Automation.Language.PipelineAst]) {
        if ($Node.PipelineElements.Count -eq 1 -and $Node.PipelineElements[0] -is [System.Management.Automation.Language.CommandExpressionAst]) {
            return Test-StepCondition $Node.PipelineElements[0].Expression $On
        }
        return $null
    }
    if ($Node -is [System.Management.Automation.Language.ParenExpressionAst]) { return Test-StepCondition $Node.Pipeline $On }
    if ($Node -is [System.Management.Automation.Language.VariableExpressionAst]) {
        $Name = $Node.VariablePath.UserPath
        if ($SwitchNames -contains $Name) { return ($On -contains $Name) }
        return $null
    }
    if ($Node -is [System.Management.Automation.Language.UnaryExpressionAst] -and ('Not', 'Exclaim') -contains "$($Node.TokenKind)") {
        $Inner = Test-StepCondition $Node.Child $On
        if ($null -eq $Inner) { return $null }
        return (-not $Inner)
    }
    if ($Node -is [System.Management.Automation.Language.BinaryExpressionAst] -and ('And', 'Or') -contains "$($Node.Operator)") {
        $Left = Test-StepCondition $Node.Left $On
        $Right = Test-StepCondition $Node.Right $On
        if ("$($Node.Operator)" -eq 'And') {
            if ($Left -eq $false -or $Right -eq $false) { return $false }
            if ($null -eq $Left -or $null -eq $Right) { return $null }
            return $true
        }
        if ($Left -eq $true -or $Right -eq $true) { return $true }
        if ($null -eq $Left -or $null -eq $Right) { return $null }
        return $false
    }
    return $null
}

function Get-PlannedSteps([string[]]$On) {
    $Calls = $ScriptAst.FindAll({
        param($N)
        $N -is [System.Management.Automation.Language.CommandAst] -and $N.GetCommandName() -eq 'Invoke-Task'
    }, $true)
    $Planned = @()
    foreach ($Call in $Calls) {
        $Desc = $null
        for ($i = 0; $i -lt $Call.CommandElements.Count - 1; $i++) {
            $Element = $Call.CommandElements[$i]
            if ($Element -is [System.Management.Automation.Language.CommandParameterAst] -and $Element.ParameterName -eq 'Description') {
                $Desc = $Call.CommandElements[$i + 1]
                break
            }
        }
        if (-not $Desc -or -not ($Desc.PSObject.Properties['Value'])) { continue }

        # Walk up through the enclosing if() blocks.
        $Include = $true
        $Child = $Call
        $Parent = $Call.Parent
        while ($Parent) {
            if ($Parent -is [System.Management.Automation.Language.IfStatementAst]) {
                $Clause = $Parent.Clauses | Where-Object {
                    $_.Item2.Extent.StartOffset -eq $Child.Extent.StartOffset -and $_.Item2.Extent.EndOffset -eq $Child.Extent.EndOffset
                } | Select-Object -First 1
                if ($Clause -and (Test-StepCondition $Clause.Item1 $On) -eq $false) { $Include = $false; break }
            }
            $Child = $Parent
            $Parent = $Parent.Parent
        }
        if (-not $Include) { continue }

        # Descriptions with variables in them (e.g. "Optimizing drive $WindowsDriveLetter...") match any value.
        $Raw = [string]$Desc.Value
        if ($Desc -is [System.Management.Automation.Language.ExpandableStringExpressionAst]) {
            $Pattern = '^' + ([regex]::Escape($Raw) -replace '\\\$\w+', '.+?') + '$'
            $Text = $Raw -replace '\$WindowsDriveLetter', $env:SystemDrive -replace '\$\w+', '...'
        } else {
            $Pattern = '^' + [regex]::Escape($Raw) + '$'
            $Text = $Raw
        }
        $Planned += [PSCustomObject]@{
            Text    = ($Text -replace '\.\.\.$', '')
            Pattern = $Pattern
            State   = 'Pending'
            Icon    = $null
            Label   = $null
        }
    }
    return $Planned
}

$StepLook = @{
    Pending = @{ Glyph = [char]0xEA3A; IconColor = '#B0B6BE'; TextColor = '#6B7280'; Weight = 'Normal' }
    Current = @{ Glyph = [char]0xEA3B; IconColor = '#0067C0'; TextColor = '#0067C0'; Weight = 'SemiBold' }
    Done    = @{ Glyph = [char]0xE73E; IconColor = '#107C10'; TextColor = '#1F2328'; Weight = 'Normal' }
    Skipped = @{ Glyph = [char]0xE738; IconColor = '#B0B6BE'; TextColor = '#9CA3AF'; Weight = 'Normal' }
    Stopped = @{ Glyph = [char]0xE711; IconColor = '#B42318'; TextColor = '#B42318'; Weight = 'SemiBold' }
}

function Set-StepState($Step, [string]$State) {
    $Step.State = $State
    $Look = $StepLook[$State]
    $Step.Icon.Text = $Look.Glyph
    $Step.Icon.Foreground = New-Brush $Look.IconColor
    $Step.Label.Foreground = New-Brush $Look.TextColor
    $Step.Label.FontWeight = [System.Windows.FontWeights]::$($Look.Weight)
    $Step.Label.ToolTip = if ($State -eq 'Skipped') { 'Skipped: not needed on this computer' } else { $null }
}

function Show-StepList {
    $Ui.StepsPanel.Children.Clear()
    foreach ($Step in $script:Steps) {
        $Row = New-Object System.Windows.Controls.DockPanel
        $Row.Margin = New-Object System.Windows.Thickness(0, 3, 0, 3)
        $Icon = New-Object System.Windows.Controls.TextBlock
        $Icon.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
        $Icon.FontSize = 12
        $Icon.Width = 22
        $Icon.Margin = New-Object System.Windows.Thickness(0, 3, 0, 0)
        $Icon.VerticalAlignment = 'Top'
        [System.Windows.Controls.DockPanel]::SetDock($Icon, 'Left')
        $Label = New-Object System.Windows.Controls.TextBlock
        $Label.Text = $Step.Text
        $Label.TextWrapping = 'Wrap'
        [void]$Row.Children.Add($Icon)
        [void]$Row.Children.Add($Label)
        [void]$Ui.StepsPanel.Children.Add($Row)
        $Step.Icon = $Icon
        $Step.Label = $Label
        Set-StepState $Step 'Pending'
    }
}

# Refreshes the step counter, the status lines and the overall progress bar.
function Update-RunStatus {
    $Total = $script:Steps.Count
    if ($Total -eq 0) { return }
    $Finished = @($script:Steps | Where-Object { $_.State -eq 'Done' -or $_.State -eq 'Skipped' }).Count
    $Ui.StepsCount.Text = "$Finished of $Total done"
    $Fraction = $Finished
    $Current = if ($script:StepIndex -ge 0) { $script:Steps[$script:StepIndex] } else { $null }
    if ($Current -and $Current.State -eq 'Current') {
        $Left = $Total - $Finished - 1
        $Dot = " $([char]0x00B7) "
        $Detail = "Step $($script:StepIndex + 1) of $Total$Dot$Left remaining after this"
        if ($null -ne $script:StepPercent) {
            $Detail += "$Dot" + "this step $([Math]::Round($script:StepPercent))%"
            $Fraction += [Math]::Min(100, $script:StepPercent) / 100
        }
        $Ui.StatusDetail.Text = $Detail
    }
    $Ui.Progress.IsIndeterminate = $false
    $Ui.Progress.Value = [Math]::Min(100, 100 * $Fraction / $Total)
}

# A timestamped line from the repairs: if it is the start of a planned step, move the checklist on to it.
function Start-StepFromMessage([string]$Message) {
    for ($j = $script:StepIndex + 1; $j -lt $script:Steps.Count; $j++) {
        if ($Message -match $script:Steps[$j].Pattern) {
            if ($script:StepIndex -ge 0 -and $script:Steps[$script:StepIndex].State -eq 'Current') { Set-StepState $script:Steps[$script:StepIndex] 'Done' }
            for ($k = $script:StepIndex + 1; $k -lt $j; $k++) { Set-StepState $script:Steps[$k] 'Skipped' }
            $script:StepIndex = $j
            $script:StepPercent = $null
            Set-StepState $script:Steps[$j] 'Current'
            $script:Steps[$j].Label.BringIntoView()
            $Ui.StatusTitle.Text = $script:Steps[$j].Text
            $Ui.StepNote.Text = ''
            Update-RunStatus
            return $true
        }
    }
    return $false
}

# The divider line printed after every step: the current step is finished.
function Complete-CurrentStep {
    if ($script:StepIndex -ge 0 -and $script:Steps[$script:StepIndex].State -eq 'Current') {
        Set-StepState $script:Steps[$script:StepIndex] 'Done'
        $script:StepPercent = $null
        Update-RunStatus
    }
}

function Set-StepProgress([double]$Percent) {
    $script:StepPercent = $Percent
    Update-RunStatus
}

# Turns one raw output line into log text (or $null to skip it) and updates the status area.
function Convert-OutputLine([string]$Line) {
    # SFC writes UTF-16 even when redirected, which shows up as NUL characters here.
    # PowerShell 7 can add ANSI color codes (e.g. to error messages); strip them for the plain-text log.
    $Clean = ($Line -replace "`0", '' -replace '\x1B\[[0-9;?]*[A-Za-z]', '').TrimEnd()

    if ($Clean -match $DismProgressPattern -or $Clean -match $SfcProgressPattern) {
        Set-StepProgress ([double]$Matches[1])
        return $null
    }
    if ($Clean -match $StepPattern) {
        $Message = $Matches[1]
        if ($Message -like 'Windows Fix Up completed!*') {
            $script:SawCompleted = $true
        } elseif (-not (Start-StepFromMessage $Message)) {
            # Other timestamped lines are progress notes within the current step.
            $Ui.StepNote.Text = $Message
        }
    }
    if ($Clean -match $DividerPattern) {
        Complete-CurrentStep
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
    $Planned = @(Get-PlannedSteps (@($Selected | ForEach-Object { $_.Name }) + @('Unattended', 'SkipInteractive')))

    $Summary = if ($Selected) { "Optional fixes:`n" + (($Selected | ForEach-Object { "  - $($_.Label)" }) -join "`n") } else { 'No optional fixes selected (standard repairs only).' }
    $Cautions = @($Selected | Where-Object { $_.Caution } | ForEach-Object { "  - $($_.Caution)" })
    $CautionText = if ($Cautions) { "`n`nPlease note:`n" + ($Cautions -join "`n") } else { '' }
    $StepCountText = if ($Planned.Count) { "That is $($Planned.Count) steps, which " } else { 'This ' }
    $Answer = Show-Message "$Summary$CautionText`n`n$($StepCountText)can take several hours. Save your work and close other programs first.`n`nStart now?" -Buttons YesNo -Icon Question
    if ($Answer -ne 'Yes') { return }

    $script:Steps = $Planned
    $script:StepIndex = -1
    Show-StepList
    $Ui.StepsCount.Text = "0 of $($script:Steps.Count) done"
    $Ui.StatusDetail.Text = "$($script:Steps.Count) steps to run"

    $script:WantRestart = [bool]$Ui.RestartCheck.IsChecked
    $script:StartTime = Get-Date

    $ArgList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$MainScript`"", '-Unattended', '-SkipInteractive')
    $ArgList += $Selected | ForEach-Object { "-$($_.Name)" }

    # Run the fix-up script in the same PowerShell as this window (7 if installed, otherwise 5.1).
    $Psi = New-Object System.Diagnostics.ProcessStartInfo
    $Psi.FileName = $CurrentExe
    $Psi.Arguments = $ArgList -join ' '
    $Psi.WorkingDirectory = $ScriptRoot
    $Psi.UseShellExecute = $false
    $Psi.RedirectStandardOutput = $true
    $Psi.RedirectStandardError = $true
    $Psi.CreateNoWindow = $true
    # Console programs (SFC, DISM, CHKDSK) write in the OEM code page. Windows PowerShell read it that way by
    # default; PowerShell 7 defaults to UTF-8, so set it explicitly for both.
    try {
        $OemEncoding = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
        $Psi.StandardOutputEncoding = $OemEncoding
        $Psi.StandardErrorEncoding = $OemEncoding
    } catch { }

    try {
        $script:Proc = [System.Diagnostics.Process]::Start($Psi)
    } catch {
        Show-Message "Could not start the repairs.`n`n$($_.Exception.Message)" -Icon Error | Out-Null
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

function Set-StatusLook {
    param([string]$Glyph, [string]$Color, [string]$Background, [string]$Card)
    $Ui.StatusIcon.Text = $Glyph
    $Ui.StatusIcon.Foreground = New-Brush $Color
    $Ui.StatusIconBg.Background = New-Brush $Background
    $Ui.Progress.Foreground = New-Brush $Color
    if ($Card) { $Ui.StatusCard.Background = New-Brush $Card }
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
    $Ui.StepNote.Text = ''

    # Settle the checklist: on success every step is done (or was skipped); otherwise mark where it stopped.
    $Current = if ($script:StepIndex -ge 0) { $script:Steps[$script:StepIndex] } else { $null }
    if ($script:SawCompleted) {
        if ($Current -and $Current.State -eq 'Current') { Set-StepState $Current 'Done' }
        foreach ($Step in $script:Steps) { if ($Step.State -eq 'Pending') { Set-StepState $Step 'Skipped' } }
    } elseif ($Current -and $Current.State -eq 'Current') {
        Set-StepState $Current 'Stopped'
    }
    if ($script:Steps.Count) {
        $Finished = @($script:Steps | Where-Object { $_.State -eq 'Done' -or $_.State -eq 'Skipped' }).Count
        $Ui.StepsCount.Text = "$Finished of $($script:Steps.Count) done"
    }

    if ($script:SawCompleted) {
        Set-StatusLook -Glyph ([char]0xE73E) -Color '#107C10' -Background '#E7F4E7' -Card '#F3FAF3'
        $Ui.StatusTitle.Text = 'Windows Fix-Up finished.'
        $Ui.StatusDetail.Text = 'Restart the computer to finish the repairs (the disk check runs during the restart).'
        $Ui.RestartNowButton.Visibility = 'Visible'
        $Window.Title = 'Windows Fix-Up - Finished'
        if ($script:WantRestart) { Start-RestartCountdown }
    } elseif ($script:UserStopped) {
        Set-StatusLook -Glyph ([char]0xE71A) -Color '#6B7280' -Background '#F1F2F4'
        $Ui.StatusTitle.Text = 'Stopped.'
        $Ui.StatusDetail.Text = 'Windows Fix-Up was stopped before it finished. You can run it again at any time.'
        $Window.Title = 'Windows Fix-Up - Stopped'
    } else {
        Set-StatusLook -Glyph ([char]0xE783) -Color '#B42318' -Background '#FEE4E2' -Card '#FFF8F7'
        $Ui.StatusTitle.Text = 'Windows Fix-Up ended unexpectedly.'
        $Ui.StatusDetail.Text = "Exit code $($script:Proc.ExitCode). Check the log below or open the log file for details."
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
exit
#endregion =============================== GUI ===============================
}

#region ============================== Repairs ==============================
# Verify this is running on PowerShell 5 or higher
if ($PSVersionTable.PSVersion.Major -lt 5) {
    Write-Host "This script requires PowerShell 5.0 or higher. You are currently running $($PSVersionTable.PSVersion)." -ForegroundColor Red
    Write-Host "Please update your PowerShell version to proceed." -ForegroundColor Red
    Start-Sleep -Seconds 10
    exit 1
}

# -UseWindowsPowerShell: run this whole fix-up in Windows PowerShell 5.1 instead of PowerShell 7.
if ($UseWindowsPowerShell -and $IsPwsh -and (Test-Path -LiteralPath $WinPowerShellExe)) {
    $RelaunchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath) + @($PSBoundParameters.Keys | ForEach-Object { "-$_" })
    & $WinPowerShellExe @RelaunchArgs
    exit $LASTEXITCODE
}
# When the output is redirected (e.g. read by the GUI), keep PowerShell 7 from adding ANSI color codes.
if ($IsPwsh -and $PSStyle -and [Console]::IsOutputRedirected) { $PSStyle.OutputRendering = 'PlainText' }

# Verify you are running on Windows 10 (or Windows Server 2016) or higher
$OsInfo = Get-CimInstance -Class Win32_OperatingSystem
if ([int]($OsInfo).BuildNumber -lt 10240) {
    Write-Host "This script is designed for Windows 10 or higher. You are running $($OsInfo.Caption) (Build $($OsInfo.BuildNumber))." -ForegroundColor Red
    Write-Host "Running on an unsupported OS may have unintended consequences." -ForegroundColor Yellow
    Write-Host "The script will exit in 10 seconds." -ForegroundColor Red
    Start-Sleep -Seconds 10
    exit 1
}

# Self-elevate the script if required
if (-not ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] 'Administrator')) {
    if ([int](Get-CimInstance -Class Win32_OperatingSystem | Select-Object -ExpandProperty BuildNumber) -ge 6000) {
        $ArgumentList = @("-File", "`"$($MyInvocation.MyCommand.Path)`"")
        # Re-add any passed parameters
        foreach ($Parameter in $PSBoundParameters.Keys) {
            $ArgumentList += "-$Parameter"
        }

        # Relaunch in the same PowerShell (7 or 5.1) that is running now
        Start-Process -FilePath ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) -Verb Runas -ArgumentList $ArgumentList
        exit
    }
}

# Add a Window Title (there is no window when the GUI runs this script)
try { $Host.UI.RawUI.WindowTitle = "Windows Fix Up - Running as Administrator - $env:COMPUTERNAME" } catch { }

# --- Start Logging ---
# Create a log file in the same directory as the script
$LogFile = Join-Path -Path $PSScriptRoot -ChildPath "Windows-Fix-Up_$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss').log"
Start-Transcript -Path $LogFile | Out-Null
Write-Host "Running on PowerShell $($PSVersionTable.PSVersion) ($($PSVersionTable.PSEdition))"

$ProgressPreference = 'SilentlyContinue'
$LineBreakCharacter = '-'
$LineBreakWidth = try { [int]$Host.UI.RawUI.BufferSize.Width } catch { 0 }
if ($LineBreakWidth -lt 20) { $LineBreakWidth = 100 } # No console (e.g. run from the GUI)
$LineBreak = $LineBreakCharacter * $LineBreakWidth

function Get-TimeStamp {
    return (Get-Date -Format '[MM/dd/yyyy|HH:mm:ss]')
}

function Write-HostTimestamp {
    param (
        [string]$Message,
        [Nullable[ConsoleColor]]$ForegroundColor
    )

    # Get the current timestamp and combine it with the user's message.
    # Without -ForegroundColor the console's own color is used. (Reading that color can return -1 in
    # PowerShell 7 and some terminals, which is not a valid ConsoleColor, so it is never passed explicitly.)
    if ($null -ne $ForegroundColor) {
        Write-Host "$(Get-TimeStamp) $Message" -ForegroundColor $ForegroundColor
    } else {
        Write-Host "$(Get-TimeStamp) $Message"
    }
}

# Runs a script block in Windows PowerShell 5.1. The AppX cmdlets are not reliable in PowerShell 7,
# so on 7 that step runs in a 5.1 child process (its output appears here as usual).
# On 5.1 the block simply runs in place. The block cannot use this script's variables, only its own.
function Invoke-WindowsPowerShell {
    param([scriptblock]$ScriptBlock)
    if (-not $IsPwsh) { & $ScriptBlock; return }
    if (-not (Test-Path -LiteralPath $WinPowerShellExe)) {
        Write-HostTimestamp 'Windows PowerShell 5.1 was not found. Running this step in PowerShell 7 instead.' -ForegroundColor Yellow
        & $ScriptBlock; return
    }
    $StepScript = Join-Path ([IO.Path]::GetTempPath()) "Windows-Fix-Up_step_$([guid]::NewGuid().ToString('N')).ps1"
    $Body = @(
        "`$ProgressPreference = 'SilentlyContinue'"
        "function Get-TimeStamp {$(${function:Get-TimeStamp})}"
        "function Write-HostTimestamp {$(${function:Write-HostTimestamp})}"
        $ScriptBlock.ToString()
    ) -join "`r`n"
    try {
        [IO.File]::WriteAllText($StepScript, $Body, (New-Object Text.UTF8Encoding $true))
        & $WinPowerShellExe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $StepScript 2>&1 | ForEach-Object { "$_" } | Out-Host
    } finally {
        Remove-Item -LiteralPath $StepScript -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-Task {
    param(
        [string]$Description,
        [scriptblock]$ScriptBlock
    )

    Write-HostTimestamp $Description
    & $ScriptBlock
    Write-Host $LineBreak
}

# Start of the Fix Up Script
if (-not $Unattended -and -not $SkipInteractive) {
    $Options = @()
    foreach ($Key in $MyInvocation.MyCommand.Parameters.Keys) {
        $Param = $MyInvocation.MyCommand.Parameters[$Key]
        $HelpMessage = ($Param.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] }).HelpMessage
        if (-not [string]::IsNullOrWhiteSpace($HelpMessage)) {
            $Options += [PSCustomObject]@{ 
                Name = $Key
                Description = $HelpMessage
                Selected = (Get-Variable -Name $Key -ErrorAction SilentlyContinue).Value
            }
        }
    }

    $Done = $false
    $PadWidth = "$($Options.Count)".Length
    while (-not $Done) {
        Clear-Host
        Write-HostTimestamp "Running Windows Fix Up on $($env:ComputerName)..." -Foreground Yellow
        Write-Host "This script automates a sequence of common Windows repair and maintenance tasks."
        Write-Host "It is designed to resolve system instability, update failures, and file system corruption."
        Write-Host "This Can take SEVERAL hours to complete and maybe required to be ran twice to completely fix issues."
        Write-Host "NOTE: This script will reset some Windows components to default settings."
        Write-Host ""
        if ((Get-CimInstance Win32_ComputerSystem).BootupState -like "Fail*") {
            Write-Host "> You are currently in Safe Mode. Some parts of this script may fail to run." -ForegroundColor Red
        }
        Write-Host "Type the number(s) to toggle optional parameters (comma-separated), 'A' to enable all, or press Enter to continue."
        Write-Host ""
        for ($i = 0; $i -lt $Options.Count; $i++) {
            $opt = $Options[$i]
            $mark = if ($opt.Selected) { "[X]" } else { "[ ]" }
            $color = if ($opt.Selected) { "Green" } else { "White" }
            $IndexStr = ($i + 1).ToString().PadLeft($PadWidth)
            Write-Host "$IndexStr. $mark $($opt.Name) - $($opt.Description)" -ForegroundColor $color
        }
        Write-Host ""
        $Selection = Read-Host "Selection"
        if ([string]::IsNullOrWhiteSpace($Selection)) { $Done = $true }
        else {
            $Inputs = $Selection -split ','
            foreach ($InputItem in $Inputs) {
                $CleanInput = $InputItem.Trim()
                if ($CleanInput -eq 'a' -or $CleanInput -eq 'all') {
                    foreach ($opt in $Options) { $opt.Selected = $true }
                }
                elseif ($CleanInput -match '^\d+$') {
                    $Index = [int]$CleanInput - 1
                    if ($Index -ge 0 -and $Index -lt $Options.Count) {
                        $Options[$Index].Selected = -not $Options[$Index].Selected
                    }
                }
            }
        }
    }
    foreach ($opt in $Options) {
        Set-Variable -Name $opt.Name -Value $opt.Selected
        if ($opt.Selected) { $PSBoundParameters[$opt.Name] = $true } elseif ($PSBoundParameters.ContainsKey($opt.Name)) { $PSBoundParameters.Remove($opt.Name) }
    }
}; $LineBreak

if ($All){
    Write-HostTimestamp 'ALL parameters are enabled...' -ForegroundColor Cyan
    forEach ($Parameter in ($MyInvocation.MyCommand.Parameters.Keys)) {
        if ($Parameter -ne "All") {
            Write-Host "- $Parameter"
            Set-Variable -Name $Parameter -Value $true
        }
    }
} else {
    if ($PSBoundParameters.Count -gt 0){
        Write-HostTimestamp 'The following parameters are enabled...' -ForegroundColor Cyan
        ForEach ($Parameter in $PSBoundParameters.Keys) {
            Write-Host "- $Parameter"
        }
    }
}

Write-Host $LineBreak

if ($Unattended) {
    Write-HostTimestamp 'Running in Unattended mode. User prompts will be skipped.' -ForegroundColor Cyan
}

# Change directory to System32 in case path is not set correctly
try {
    $System32Path = "$env:windir\System32"
    Set-Location -Path $System32Path -ErrorAction Stop -ErrorVariable NoSystem32
}
catch {
    $System32Path = 'C:\Windows\System32'
    Set-Location -Path $System32Path -ErrorAction SilentlyContinue -ErrorVariable NoSystem32
}

# If we can't set location to System32, we have some huge problems
if ($NoSystem32) {
    Write-HostTimestamp 'STOPPING SCRIPT: Unable to change directory to System32. This maybe an issue with the script or a major issue with Windows system that this script cannot fix.' -ForegroundColor Red
    Start-Sleep -Seconds 10; exit 1
}

# Find drive letter of Windows
$WindowsDriveLetter = $System32Path.Substring(0, 2)
if (-not (Test-Path $WindowsDriveLetter)) {
    Write-HostTimestamp "STOPPING SCRIPT: Unable to find $WindowsDriveLetter" -ForegroundColor Red
    Start-Sleep -Seconds 10; exit 1
}

# Verify and Salvage WMI Repository
Invoke-Task -Description 'Checking and repairing the WMI repository...' -ScriptBlock {
    try {
        $wmiService = Get-Service -Name winmgmt -ErrorAction Stop
        if ($wmiService.StartType -ne 'Automatic') {
            Write-HostTimestamp "Setting WMI service (winmgmt) to Automatic startup."
            Set-Service -Name winmgmt -StartupType Automatic
        }
        if ($wmiService.Status -ne 'Running') {
            Write-HostTimestamp "Starting WMI service (winmgmt)."
            Start-Service -Name winmgmt
            Start-Sleep -Seconds 5 # Give it a moment to start up
        }
    }
    catch {
        Write-HostTimestamp "Could not find or manage the WMI service (winmgmt). WMI checks might fail." -ForegroundColor Red
    }

    function Start-BuildWMI {
        Write-Host "Rebuilding WMI repository."
        $mofcompPath = "$System32Path\wbem\mofcomp.exe"
        if (Test-Path $mofcompPath) {
            winmgmt.exe /resetrepository
            Write-HostTimestamp "WMI repository is rebuilding. This can take some time."
            Get-ChildItem "$System32Path\wbem\*.mof" -File | Where-Object { $_.Name -notmatch 'uninstall|remove' } | ForEach-Object {
                Write-Host "Processing $($_.FullName)"
                Start-Process -FilePath $mofcompPath -ArgumentList $_.FullName -Wait -WindowStyle Hidden
            }
            Get-ChildItem -Path "$System32Path\wbem\en-us\*.mfl" -File | Where-Object { $_.Name -notmatch 'uninstall|remove' } | ForEach-Object {
                Write-Host "Processing $($_.FullName)"
                Start-Process -FilePath $mofcompPath -ArgumentList $_.FullName -Wait -WindowStyle Hidden
            }
            Write-HostTimestamp "WMI repository has been rebuilt."
        }
        else {
            Write-Host "Unable to start WMI repository reset. Missing mofcomp.exe." -ForegroundColor Red
        }
    }
    
    if ($ResetWMI) {
        Write-HostTimestamp "-ResetWMI switch detected. Forcing WMI repository rebuild." -ForegroundColor Cyan
        Start-BuildWMI
    }
    else {
        $WinMgmtOutput = winmgmt.exe /verifyrepository
        if ($WinMgmtOutput -eq 'WMI repository is consistent') {
            Write-Host 'WMI repository appears to be healthy.'
        }
        else {
            Write-Host 'WMI repository may have issues. Trying to salvage it.'
            $null = winmgmt.exe /salvagerepository # Run salvage twice for good measure
            $WinMgmtOutput = winmgmt.exe /salvagerepository
            if ($WinMgmtOutput -eq 'WMI repository is consistent') {
                Write-Host 'WMI repository has been salvaged.'
            }
            else {
                Write-Host 'WMI repository salvage was unsuccessful.'
                Start-BuildWMI
            }
        }
    }
}

# Check if we can connect to Microsoft.com
Invoke-Task -Description 'Checking if we can connect to Microsoft.com...' -ScriptBlock {
    try {
        $MicrosoftRequest = Invoke-WebRequest "https://www.microsoft.com/" -UseBasicParsing -ErrorAction Stop
    }
    catch {
        Write-HostTimestamp "Error occurred when connecting to Microsoft.com." -ForegroundColor Red
    }
    if ($MicrosoftRequest.StatusCode -eq 200) {
        Write-HostTimestamp "Successfully connected to Microsoft.com."
    } else {
        Write-HostTimestamp "Unable to successfully to connect to Microsoft.com. Some parts of this script may fail to run." -ForegroundColor Red
        Write-Host "If you believe this is an error with the network, re-run with `"-ResetNetwork`" flag enabled."
    }
}

if ($DisableBrandBloat) {
    $Brands = (
        "HP",
        "Dell",
        "ASUS",
        "Lenovo",
        "Acer"
    )
    Invoke-Task -Description "Disabling startup services by common computer brands..." -ScriptBlock {
        $ServiceBrands = @()
        forEach ($Brand in $Brands) {
            $ServiceBrands += Get-Service | Where-Object { $_.StartType -ne 'Disabled' -and $_.DisplayName -match "\b$Brand\b"}
        }
        if ($ServiceBrands) {
            ForEach ($ServiceBrand in $ServiceBrands) {
                Write-Host "- $($ServiceBrand.DisplayName) - $($ServiceBrand.Name)"
                $ServiceBrand | Stop-Service -ErrorAction SilentlyContinue
                $ServiceBrand | Set-Service -StartupType Disabled -ErrorAction SilentlyContinue
            }
        } else {
            Write-HostTimestamp "No computer brand services to disable." -ForegroundColor Yellow
        }
    }
}

# Resetting network stack
if ($ResetNetwork) {
    Invoke-Task -Description 'Resetting network adapters (Winsock, TCP/IP, DNS cache, IP release/renew)...' -ScriptBlock {
        ipconfig.exe /flushdns
        netsh.exe winsock reset
        netsh.exe int ip reset
        ipconfig.exe /release; ipconfig.exe /renew
    }
}

# Windows to run the System File Checker utility - Part 1
Invoke-Task -Description 'Scanning and repairing system files with SFC...' -ScriptBlock {
    sfc.exe /scannow
}

# Clean up WinSxS
Invoke-Task -Description 'Cleaning up the component store (WinSxS) with DISM...' -ScriptBlock {
    try {
        DISM.exe /Online /Cleanup-Image /StartComponentCleanup /ResetBase
        if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne 3010) {
            throw "DISM operation failed with exit code $LASTEXITCODE"
        }
    }
    catch {
        Write-HostTimestamp "DISM error: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Ignore this error..." -ForegroundColor Yellow
    }
}

Invoke-Task -Description 'Checking system image health with DISM (/CheckHealth)...' -ScriptBlock {
    try {
        DISM.exe /Online /Cleanup-Image /CheckHealth
        if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne 3010) {
            throw "DISM operation failed with exit code $LASTEXITCODE"
        }
    }
    catch {
        Write-HostTimestamp "DISM error: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Ignore this error..." -ForegroundColor Yellow
    }
}

Invoke-Task -Description 'Scanning for component store corruption with DISM (/ScanHealth)...' -ScriptBlock {
    try {
        DISM.exe /Online /Cleanup-Image /ScanHealth
        if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne 3010) {
            throw "DISM operation failed with exit code $LASTEXITCODE"
        }
    }
    catch {
        Write-HostTimestamp "DISM error: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Ignore this error..." -ForegroundColor Yellow
    }
}

Invoke-Task -Description 'Repairing the system image with DISM (/RestoreHealth)...' -ScriptBlock {
    # NOTE: While the previous steps seem redundant, there have been certain fixes deployed by Microsoft that require /ScanHealth and /ScanHealth to run first before fixes are applied by /RestoreHealth
    try {
        DISM.exe /Online /Cleanup-Image /RestoreHealth
        if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne 3010) {
            throw "DISM operation failed with exit code $LASTEXITCODE"
        }
    }
    catch {
        Write-HostTimestamp "DISM error: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Consider downloading an ISO for $((Get-CimInstance Win32_OperatingSystem).Caption) and following the README.md for steps to fix this issue." -ForegroundColor Yellow
    }
}

# Windows to run the System File Checker utility - Part 2
Invoke-Task -Description 'Running SFC again to fix any remaining issues...' -ScriptBlock {
    sfc.exe /scannow
}

# Run Disk Cleanup
if ($RunDiskCleanup) {
    Invoke-Task -Description 'Configuring and running Disk Cleanup for all categories...' -ScriptBlock {
        # Set registry keys to select all items for Disk Cleanup
        $RegPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches'
        Get-ChildItem -Path $RegPath | ForEach-Object {
            if ($_.PSChildName -ne 'DownloadsFolder') {
                Set-ItemProperty -Path $_.PSPath -Name 'StateFlags0333' -Value 2 -ErrorAction SilentlyContinue
            }
        }
        # Run Disk Cleanup with the configured settings
        Start-Process -FilePath 'cleanmgr.exe' -ArgumentList '/sagerun:333' -WindowStyle Hidden
        # Due to cleanmgr commonly getting stuck, the following has been added as a workaround
        # Check to see if cleanmgr is doing anything
        do {
            $CleanmgrTime = (Get-Process -Name cleanmgr -ErrorAction SilentlyContinue).TotalProcessorTime
            $DismHostTime = (Get-Process -Name dismhost -ErrorAction SilentlyContinue).TotalProcessorTime
            if ($CleanmgrTime -or $DismHostTime) {
                Start-Sleep -Seconds 30
            }
        } until (($CleanmgrTime -eq (Get-Process -Name cleanmgr -ErrorAction SilentlyContinue).TotalProcessorTime) -and ($DismHostTime -eq (Get-Process -Name dismhost -ErrorAction SilentlyContinue).TotalProcessorTime))
        # Stopping this will stop dismhost as well
        Stop-Process -Name cleanmgr -Force -ErrorAction SilentlyContinue
    }

    # Clear system and per-user Temp folders (catches what cleanmgr misses)
    Invoke-Task -Description 'Clearing system and per-user Temp folders...' -ScriptBlock {
        Remove-Item -Path "$env:windir\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
        Get-ChildItem 'C:\Users' -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            $UserTemp = Join-Path $_.FullName 'AppData\Local\Temp'
            if (Test-Path $UserTemp) {
                Remove-Item -Path "$UserTemp\*" -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    # Clear Windows Error Reporting archives (system-wide and per-user)
    Invoke-Task -Description 'Clearing Windows Error Reporting archives...' -ScriptBlock {
        $WerPaths = @(
            "$env:ProgramData\Microsoft\Windows\WER\ReportArchive",
            "$env:ProgramData\Microsoft\Windows\WER\ReportQueue"
        )
        Get-ChildItem 'C:\Users' -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            $WerPaths += Join-Path $_.FullName 'AppData\Local\Microsoft\Windows\WER\ReportArchive'
            $WerPaths += Join-Path $_.FullName 'AppData\Local\Microsoft\Windows\WER\ReportQueue'
        }
        foreach ($WerPath in $WerPaths) {
            if (Test-Path $WerPath) {
                Remove-Item -Path "$WerPath\*" -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    # Clear CBS/DISM log files (can grow large after SFC/DISM runs)
    Invoke-Task -Description 'Clearing CBS and DISM log files...' -ScriptBlock {
        Remove-Item -Path "$env:windir\Logs\CBS\*" -Recurse -Force -ErrorAction SilentlyContinue
    }

    # Clear Windows setup (Panther) logs left by in-place upgrades
    Invoke-Task -Description 'Clearing Windows setup (Panther) logs...' -ScriptBlock {
        Remove-Item -Path "$env:windir\Panther\*" -Recurse -Force -ErrorAction SilentlyContinue
    }

    # Clear crash dump files
    Invoke-Task -Description 'Clearing crash dump files...' -ScriptBlock {
        Remove-Item -Path "$env:windir\Minidump\*" -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item -Path "$env:windir\MEMORY.DMP" -Force -ErrorAction SilentlyContinue
    }

    # Clear Delivery Optimization cache (can be several GB on managed machines)
    Invoke-Task -Description 'Clearing Delivery Optimization cache...' -ScriptBlock {
        if (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue) {
            Delete-DeliveryOptimizationCache -Force -ErrorAction SilentlyContinue
        } else {
            Write-HostTimestamp 'Delete-DeliveryOptimizationCache not available. Skipping.' -ForegroundColor Yellow
        }
    }
}

# Remove leftover Windows upgrade folders
if ($CleanupUpgradeFolders) {
    Invoke-Task -Description 'Removing leftover Windows upgrade folders...' -ScriptBlock {
        $UpgradePaths = @(
            "$WindowsDriveLetter\Windows.old",
            "$WindowsDriveLetter\`$Windows.~BT",
            "$WindowsDriveLetter\`$Windows.~WS",
            "$WindowsDriveLetter\`$WinREAgent",
            "$WindowsDriveLetter\`$GetCurrent"
        )
        foreach ($UpgradePath in $UpgradePaths) {
            if (Test-Path $UpgradePath) {
                Write-HostTimestamp "Removing $UpgradePath..."
                takeown.exe /F $UpgradePath /R /A /D Y 2>&1 | Out-Null
                icacls.exe $UpgradePath /grant Administrators:F /T /C /Q 2>&1 | Out-Null
                Remove-Item -Path $UpgradePath -Recurse -Force -ErrorAction SilentlyContinue
            } else {
                Write-HostTimestamp "$UpgradePath not found. Skipping."
            }
        }
    }
}

# Clearing print jobs and restarting print spooler
Invoke-Task -Description 'Running fixes on the Print Spooler...' -ScriptBlock {
    if (Get-Service "spooler" -ErrorAction SilentlyContinue) { 
        Stop-Service "spooler" -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 5
        if (Test-Path "$System32Path\spool\PRINTERS\*") {
            Write-HostTimestamp "Found left over print jobs. Removing them..."
            Remove-Item -Path "$System32Path\spool\PRINTERS\*" -Force -ErrorAction SilentlyContinue
        }
        Set-Service -Name "spooler" -StartupType Automatic -ErrorAction SilentlyContinue
        Start-Service "spooler" -ErrorAction SilentlyContinue
    } else {
        Write-HostTimestamp "Unable to find Print Spooler service. Skipping Print Spooler fixes." -ForegroundColor Yellow
    }
}

# Reset Windows Update components (built into Windows; no extra modules needed)
if ($ResetWindowsUpdate) {
    Invoke-Task -Description 'Resetting Windows Update components...' -ScriptBlock {
        # Service name = the startup type Windows normally uses (only applied if the service was disabled)
        $WuServices = [ordered]@{ wuauserv = 'Manual'; bits = 'Manual'; cryptsvc = 'Automatic'; msiserver = 'Manual'; usosvc = 'Manual'; appidsvc = 'Manual' }

        Write-HostTimestamp 'Stopping the Windows Update services...'
        foreach ($Name in $WuServices.Keys) {
            $Service = Get-Service -Name $Name -ErrorAction SilentlyContinue
            if (-not $Service -or $Service.Status -eq 'Stopped') { continue }
            # sc.exe returns at once; Stop-Service can wait forever on a stuck service.
            & sc.exe stop $Name 2>&1 | Out-Null
            try {
                $Service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(60))
                Write-Host "- Stopped $($Service.DisplayName)"
            } catch {
                Write-Host "- $($Service.DisplayName) did not stop within 60 seconds; continuing." -ForegroundColor Yellow
            }
        }

        # Remove backups left by earlier resets so they do not pile up.
        Get-Item -Path "$env:windir\SoftwareDistribution.old_*", "$System32Path\catroot2.old_*" -Force -ErrorAction SilentlyContinue |
            ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }

        # Clear the BITS download queue.
        $BitsQueue = Join-Path -Path $env:ALLUSERSPROFILE -ChildPath 'Microsoft\Network\Downloader'
        Get-ChildItem -Path $BitsQueue -Filter 'qmgr*.dat' -Force -ErrorAction SilentlyContinue |
            ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }

        # Rename the update cache folders so Windows rebuilds them from scratch.
        $Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
        foreach ($Folder in @("$env:windir\SoftwareDistribution", "$System32Path\catroot2")) {
            if (-not (Test-Path -LiteralPath $Folder)) { continue }
            $BackupName = "$(Split-Path -Leaf $Folder).old_$Stamp"
            try {
                Rename-Item -LiteralPath $Folder -NewName $BackupName -ErrorAction Stop
                Write-Host "- Renamed $Folder to $BackupName"
            } catch {
                Write-Host "- $Folder is in use; clearing its contents instead." -ForegroundColor Yellow
                Get-ChildItem -LiteralPath $Folder -Force -ErrorAction SilentlyContinue |
                    ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
            }
        }

        Write-HostTimestamp 'Starting the Windows Update services again...'
        foreach ($Name in $WuServices.Keys) {
            $Service = Get-Service -Name $Name -ErrorAction SilentlyContinue
            if (-not $Service) { continue }
            if ($Service.StartType -eq 'Disabled') {
                Write-Host "- $($Service.DisplayName) was disabled; setting it to $($WuServices[$Name])." -ForegroundColor Yellow
                Set-Service -Name $Name -StartupType $WuServices[$Name] -ErrorAction SilentlyContinue
            }
        }
        foreach ($Name in @('cryptsvc', 'bits', 'wuauserv')) {
            Start-Service -Name $Name -ErrorAction SilentlyContinue
        }
    }
}

# Reset Windows/Microsoft Store
if (Get-Command wsreset.exe -ErrorAction SilentlyContinue) {
    Invoke-Task -Description 'Clearing the Microsoft Store cache (fixes app download and launch problems)...' -ScriptBlock {
        Start-Process -FilePath 'wsreset.exe' -ArgumentList '-i' -Wait -WindowStyle Hidden
    }

    # Invoke Windows Store Updates
    Invoke-Task -Description 'Invoking Windows Store app updates...' -ScriptBlock {
        Get-CimInstance -Namespace 'Root\cimv2\mdm\dmmap' -ClassName 'MDM_EnterpriseModernAppManagement_AppManagement01' | Invoke-CimMethod -MethodName UpdateScanMethod | Out-Null
    }
}
else {
    Write-HostTimestamp 'wsreset.exe not found. Skipping Microsoft Store cache reset.' -ForegroundColor Yellow
}

# Reinstall AppX packages
Invoke-Task -Description 'Re-registering all Windows AppX packages for all users...' -ScriptBlock { Invoke-WindowsPowerShell {
    if (Get-Command Get-AppxPackage -ErrorAction SilentlyContinue) {
        Write-HostTimestamp 'This may take some time...' -ForegroundColor Yellow
        Get-AppxPackage -AllUsers | ForEach-Object {
            try {
                Add-AppxPackage -DisableDevelopmentMode -Register "$($_.InstallLocation)\AppxManifest.xml" -ErrorAction Stop
            }
            catch {
                # Keep the red text down
            }
        }
    }
    else {
        Write-HostTimestamp 'Get-AppxPackage not found. Skipping AppX package re-registration.' -ForegroundColor Yellow
    }
} }

# Install Windows Updates, using the Windows Update Agent built into Windows (no extra modules needed)
if ($InstallWindowsUpdates) {
    Invoke-Task -Description 'Checking for and installing Windows Updates...' -ScriptBlock {
        $ResultNames = @{ 0 = 'Not started'; 1 = 'In progress'; 2 = 'Installed'; 3 = 'Installed with errors'; 4 = 'Failed'; 5 = 'Aborted' }
        function Format-HResult($Value) { return ('0x{0:X8}' -f ([int64]$Value -band 4294967295)) } # (0xFFFFFFFF would mean -1 here)
        # Errors that usually clear up by trying again: server busy or unavailable, timeouts, dropped
        # connections, name lookup or proxy hiccups, the update service restarting.
        $TemporaryErrors = @('0x80244022', '0x80244017', '0x8024401C', '0x80072EE2', '0x80072EFD', '0x80072EFE', '0x80072F76', '0x8024402C', '0x80244010', '0x8024001E')
        # The server's limit on round trips per search: searching again simply continues, so no need to wait.
        $SearchRoundTripLimit = '0x80244010'

        $WuService = Get-Service -Name wuauserv -ErrorAction SilentlyContinue
        if ($WuService -and $WuService.StartType -eq 'Disabled') {
            Write-HostTimestamp 'The Windows Update service is disabled. Setting it to Manual so updates can install.' -ForegroundColor Yellow
            Set-Service -Name wuauserv -StartupType Manual -ErrorAction SilentlyContinue
        }

        try {
            $Session = New-Object -ComObject Microsoft.Update.Session -ErrorAction Stop
            try { $Session.ClientApplicationID = 'Windows-Fix-Up' } catch { }
        } catch {
            Write-HostTimestamp "The Windows Update Agent is not available: $($_.Exception.Message)" -ForegroundColor Red
            return
        }

        # Also get updates for other Microsoft products (Office and so on), like the "Receive updates for other
        # Microsoft products" setting. If that cannot be turned on (e.g. blocked by policy), use the default source.
        $MicrosoftUpdateId = '7971f918-a847-4430-9279-4a52d1efe18d'
        $UseMicrosoftUpdate = $false
        try {
            $ServiceManager = New-Object -ComObject Microsoft.Update.ServiceManager -ErrorAction Stop
            [void]$ServiceManager.AddService2($MicrosoftUpdateId, 7, '')
            $UseMicrosoftUpdate = $true
        } catch {
            Write-HostTimestamp 'Could not turn on Microsoft Update; checking the default update source only.' -ForegroundColor Yellow
        }

        $InstalledCount = 0
        $FailedCount = 0
        $RebootNeeded = $false
        $Failed = @{} # Update IDs that failed: not retried in later passes
        # Some updates are only offered once others are installed, so search again (up to 3 passes in total).
        for ($Pass = 1; $Pass -le 3; $Pass++) {
            if ($Pass -eq 1) {
                Write-HostTimestamp 'Searching for updates (this can take several minutes)...'
            } else {
                Write-HostTimestamp "Searching again for updates that were waiting on the ones just installed (pass $Pass of 3)..."
            }
            $Searcher = $Session.CreateUpdateSearcher()
            if ($UseMicrosoftUpdate) {
                $Searcher.ServerSelection = 3 # ssOthers: search the service below
                $Searcher.ServiceID = $MicrosoftUpdateId
            }
            $SearchResult = $null
            for ($Attempt = 1; $Attempt -le 3; $Attempt++) {
                try {
                    $SearchResult = $Searcher.Search('IsInstalled=0 and IsHidden=0')
                    break
                } catch {
                    $Code = Format-HResult $_.Exception.HResult
                    if ($Attempt -lt 3) {
                        if ($Code -eq $SearchRoundTripLimit) {
                            Write-HostTimestamp "The search hit the server's round-trip limit ($Code). Continuing the search..." -ForegroundColor Yellow
                        } else {
                            Write-HostTimestamp "The search failed ($Code). Trying again in 15 seconds..." -ForegroundColor Yellow
                            Start-Sleep -Seconds 15
                        }
                    } else {
                        Write-HostTimestamp "The search failed ($Code). Try 'Reset Windows Update', or Settings > Windows Update." -ForegroundColor Red
                    }
                }
            }
            if (-not $SearchResult) { break }

            $ToInstall = @()
            for ($i = 0; $i -lt $SearchResult.Updates.Count; $i++) {
                $Update = $SearchResult.Updates.Item($i)
                if ($Failed.ContainsKey($Update.Identity.UpdateID)) { continue }
                if ($Update.InstallationBehavior.CanRequestUserInput) {
                    Write-Host "- Skipping (needs someone at the screen): $($Update.Title)" -ForegroundColor Yellow
                    continue
                }
                $ToInstall += $Update
            }
            if ($ToInstall.Count -eq 0) {
                if ($Pass -eq 1) { Write-HostTimestamp 'No updates available. Windows is up to date.' -ForegroundColor Green }
                break
            }

            Write-HostTimestamp "Found $($ToInstall.Count) update(s):"
            foreach ($Update in $ToInstall) { Write-Host "- $($Update.Title)" }

            # One at a time, so a failed update never stops the rest and each gets its own result.
            $Number = 0
            foreach ($Update in $ToInstall) {
                $Number++
                $Title = $Update.Title
                $Progress = "$Number of $($ToInstall.Count)"
                $Single = New-Object -ComObject Microsoft.Update.UpdateColl
                [void]$Single.Add($Update)
                if (-not $Update.EulaAccepted) { try { $Update.AcceptEula() } catch { } }
                try {
                    if (-not $Update.IsDownloaded) {
                        Write-HostTimestamp "Downloading update ${Progress}: $Title"
                        # Up to 3 tries. Only temporary errors are retried (after 30, then 60 seconds);
                        # any other error fails at once so a broken update does not waste time.
                        for ($Try = 1; $true; $Try++) {
                            $Code = $null
                            try {
                                $Downloader = $Session.CreateUpdateDownloader()
                                $Downloader.Updates = $Single
                                $Download = $Downloader.Download()
                                if (@(2, 3) -contains [int]$Download.ResultCode) { break }
                                $HResult = $Download.HResult
                                if (-not $HResult) { try { $HResult = $Download.GetUpdateResult(0).HResult } catch { } }
                                $Code = Format-HResult $HResult
                                $Reason = "Download $($ResultNames[[int]$Download.ResultCode]) ($Code)"
                            } catch [System.Runtime.InteropServices.COMException] {
                                $Code = Format-HResult $_.Exception.HResult
                                $Reason = "Download failed ($Code)"
                            }
                            if ($Try -ge 3 -or $TemporaryErrors -notcontains $Code) { throw $Reason }
                            $Wait = 30 * $Try
                            Write-HostTimestamp "Download hit a temporary error ($Code). Trying again in $Wait seconds..." -ForegroundColor Yellow
                            Start-Sleep -Seconds $Wait
                        }
                    }
                    Write-HostTimestamp "Installing update ${Progress}: $Title"
                    $Installer = $Session.CreateUpdateInstaller()
                    $Installer.Updates = $Single
                    try { $Installer.ForceQuiet = $true } catch { }
                    $Install = $Installer.Install()
                    $Outcome = $Install.GetUpdateResult(0)
                    if (@(2, 3) -notcontains [int]$Outcome.ResultCode) {
                        throw "Install $($ResultNames[[int]$Outcome.ResultCode]) ($(Format-HResult $Outcome.HResult))"
                    }
                    $InstalledCount++
                    if ($Install.RebootRequired -or $Outcome.RebootRequired) { $RebootNeeded = $true }
                    Write-Host "  $($ResultNames[[int]$Outcome.ResultCode]): $Title" -ForegroundColor Green
                } catch {
                    $FailedCount++
                    $Failed[$Update.Identity.UpdateID] = $true
                    $Why = if ($_.Exception -is [System.Runtime.InteropServices.COMException]) { Format-HResult $_.Exception.HResult } else { $_.Exception.Message }
                    Write-Host "  Failed: $Title - $Why" -ForegroundColor Red
                }
            }
            # After a restart Windows may offer more; searching again now would only find the same pending ones.
            if ($RebootNeeded) { break }
        }

        if ($InstalledCount -or $FailedCount) {
            $Color = if ($FailedCount) { 'Yellow' } else { 'Green' }
            Write-HostTimestamp "Windows Update: $InstalledCount installed, $FailedCount failed." -ForegroundColor $Color
        }
        if ($RebootNeeded) {
            Write-HostTimestamp 'Some updates need a restart to finish. Windows may offer more updates after the restart.' -ForegroundColor Yellow
        }
    }
}

# Install latest version of apps
if ($UpdateAllWinGet) {
    if ((Get-Command winget.exe -ErrorAction SilentlyContinue) -and (-not ([Security.Principal.WindowsIdentity]::GetCurrent().IsSystem))) {
        Invoke-Task -Description 'Upgrading all applications with Winget...' -ScriptBlock {
            winget.exe upgrade --silent --all --accept-package-agreements --accept-source-agreements --force
            Write-HostTimestamp 'Re-running again in case we ran into problems in the last go around.'
            winget.exe upgrade --silent --all --accept-package-agreements --accept-source-agreements --force
        }
    }
    elseif ([Security.Principal.WindowsIdentity]::GetCurrent().IsSystem) {
        Write-HostTimestamp 'Script is running as SYSTEM. Skipping Winget upgrades as it requires a user context.' -ForegroundColor Yellow
    }
    else {
        Write-HostTimestamp 'Winget is not installed or not in PATH. Skipping Winget upgrades.' -ForegroundColor Yellow
    }
}

# Disable Hibernation and Fast Boot
if ($DisableHibernation) {
    Invoke-Task -Description 'Disabling hibernation and fast boot...' -ScriptBlock {
        powercfg.exe /hibernate off
    }
}

# Run check disk on need startup
Invoke-Task -Description 'Scheduling a disk check (CHKDSK) for the next restart...' -ScriptBlock {
    $DriveLetterNoColon = $WindowsDriveLetter.Trim(':')
    try {
        $PhysicalDisk = Get-Partition -DriveLetter $DriveLetterNoColon -ErrorAction Stop | Get-Disk -ErrorAction Stop | Get-PhysicalDisk -ErrorAction Stop
        if ('SSD' -in $PhysicalDisk.MediaType) {
            Write-HostTimestamp "SSD detected. Scheduling file system check only (/F)..."
            'y' | CHKDSK.exe $WindowsDriveLetter /F /X
        } else {
            Write-HostTimestamp "HDD detected. Scheduling full surface scan (/R)..."
            'y' | CHKDSK.exe $WindowsDriveLetter /F /R /X
        }
    } catch {
        Write-HostTimestamp "Could not determine media type. Defaulting to full scan." -ForegroundColor Yellow
        'y' | CHKDSK.exe $WindowsDriveLetter /F /R /X
    }
}

# Optimize Windows disk
if ($RunDiskOptimization) {
    Invoke-Task -Description "Optimizing drive $WindowsDriveLetter..." -ScriptBlock {
        $DriveLetterNoColon = $WindowsDriveLetter.Trim(':')
        $Disk = $null
        $retries = 5
        while ($retries -gt 0 -and -not $Disk) {
            try {
                $Disk = Get-Partition -DriveLetter $DriveLetterNoColon -ErrorAction Stop | Get-Disk -ErrorAction Stop | Get-PhysicalDisk -ErrorAction Stop
            }
            catch {
                # With the rebuild of the WMI, this may require some waiting
                $null = 'rescan' | diskpart.exe
                Write-HostTimestamp "Could not get physical disk information. Retrying in 15 seconds... ($retries retries remaining)" -ForegroundColor Yellow
                Start-Sleep -Seconds 15
                $retries--
            }
        }

        if ($Disk) {
            if ($Disk.MediaType -eq 'SSD') {
                Write-HostTimestamp 'Drive is an SSD. Performing trim...'
                Optimize-Volume -DriveLetter $DriveLetterNoColon -ReTrim -Verbose -ErrorAction Stop
            }
            elseif ($Disk.MediaType -eq 'HDD') {
                Write-HostTimestamp 'Drive is an HDD. Performing defragmentation...'
                Optimize-Volume -DriveLetter $DriveLetterNoColon -Defrag -Verbose -ErrorAction Stop
            }
            else {
                Write-HostTimestamp 'Drive is unspecified. Skipping disk optimization.' -ForegroundColor Yellow
            }
        } else {
            Write-HostTimestamp "Could not get physical disk information. Skipping disk optimization." -ForegroundColor Yellow
            Write-HostTimestamp 'Please consider re-running script with "$ResetWMI" flag enabled to correct this issue.' -ForegroundColor Cyan
        }
    }
}

# Clear Windows Search Index
Invoke-Task -Description 'Clearing Windows Search Index...' -ScriptBlock {
    try {
        Write-HostTimestamp 'Stopping and disabling the Windows Search service to rebuild the index...'
        Set-Service -Name WSearch -StartupType Disabled -ErrorAction Stop
        Stop-Service -Name WSearch -Force -ErrorAction Stop

        $SearchDbPath = "$env:ProgramData\Microsoft\Search\Data\Applications\Windows"
        $DbFile = Join-Path -Path $SearchDbPath -ChildPath 'Windows.db'
        $GatherDbFile = Join-Path -Path $SearchDbPath -ChildPath 'Windows-gather.db'

        Write-HostTimestamp 'Deleting Windows Search database files...'
        Remove-Item -Path $DbFile -Force -ErrorAction SilentlyContinue
        Remove-Item -Path $GatherDbFile -Force -ErrorAction SilentlyContinue

        Write-HostTimestamp 'Setting Windows Search service to Automatic and starting it...'
        Set-Service -Name WSearch -StartupType Automatic -ErrorAction Stop
        # Attempt to start the service multiple times if it fails initially
        $maxRetries = 5
        $retryCount = 0
        while ((Get-Service -Name WSearch).Status -ne 'Running' -and $retryCount -lt $maxRetries) {
            $retryCount++
            Write-HostTimestamp "Attempting to start Windows Search service (Attempt $retryCount/$maxRetries)..."
            Start-Service -Name WSearch -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
            Start-Sleep -Seconds 10
        }
        if ((Get-Service -Name WSearch).Status -ne 'Running') {
            throw "Failed to start Windows Search service after $maxRetries attempts."
        }
        Write-HostTimestamp 'Windows Search index will be rebuilt in the background.'
    }
    catch {
        Write-HostTimestamp "Could not reset the Windows Search Index. The service may not be installed or is in a bad state. Error: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# Cleanup networking devices
if ($CleanupNetworking) {
    Invoke-Task -Description 'Cleaning up networking devices...' -ScriptBlock {
        netcfg.exe /d
        # Script scope: this block runs in a child scope via Invoke-Task
        $script:AutoReboot = $true
    }
}

# Done, restart when necessary
Write-HostTimestamp 'Windows Fix Up completed!' -Foreground Green
Write-Host 'A restart is required to complete the disk check (CHKDSK).'
if ($AutoReboot) {
    (60..1) | ForEach-Object {
        if ($_ -lt 10) {
            Write-HostTimestamp "Restart in $_ $(if ($_ -eq 1){'second'}else{'seconds'})" -ForegroundColor Yellow
        }
        else {
            if ($_ % 10 -eq 0) {
                Write-HostTimestamp "Restart in $_ seconds"
            }
        }
        Start-Sleep 1
    }
    shutdown.exe -r -t 5 -c 'Restarting to finish fix up...'
}
else {
    Write-HostTimestamp 'Restart not initiated. Please remember to restart your computer manually to complete the repairs.' -ForegroundColor Yellow
    if (-not $Unattended) {
        Read-Host -Prompt 'Close window or press enter to exit.'
    }
}

# Stop logging
Stop-Transcript
# --- End Logging ---
#endregion ============================ Repairs ============================
