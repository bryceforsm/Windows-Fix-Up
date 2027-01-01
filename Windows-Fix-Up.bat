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

:: Use PowerShell 7 if it is installed in Program Files, otherwise Windows PowerShell 5.1 (built into Windows).
:: PATH is not searched: this PowerShell gets administrator rights, and PATH can name folders anyone can write to.
set "PS_EXE="
if exist "%ProgramW6432%\PowerShell\7\pwsh.exe" set "PS_EXE=%ProgramW6432%\PowerShell\7\pwsh.exe"
if not defined PS_EXE if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "PS_EXE=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined PS_EXE set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

:: No arguments: open the GUI without a console window (it asks for admin rights itself).
:: "conhost --headless" (Windows 10 1809 and later) starts PowerShell with no window at all. Started directly,
:: its window would flash, and Windows Terminal (the default on Windows 11) ignores -WindowStyle Hidden.
:: Windows PowerShell 5.1 (on every Windows 10 and 11; it shows a window sooner than 7) first runs only the script's
:: "Quick start" region, so the window asking for permission shows before the whole script is read and scanned.
:: That region then starts the whole script in PS_EXE, with administrator rights.
set "FIXUP_WINPS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%FIXUP_WINPS%" set "FIXUP_WINPS=%PS_EXE%"
if not "%~1"=="" goto :console
set "FIXUP_QUICK=$f=$env:FIXUP_PS1; $t=[IO.File]::ReadAllText($f); $n=[string][char]10; $a=$t.IndexOf($n+'#region Quick start'); $b=$t.IndexOf($n+'#endregion Quick start'); if ($a -lt 0 -or $b -lt $a) { & $f } else { . ([scriptblock]::Create($t.Substring($a, $b-$a))); Start-FixUpQuick $f }"
set "FIXUP_BUILD=0"
for /f "tokens=3" %%B in ('reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion" /v CurrentBuildNumber 2^>nul ^| find "CurrentBuildNumber"') do set "FIXUP_BUILD=%%B"
if %FIXUP_BUILD% GEQ 17763 if exist "%SystemRoot%\System32\conhost.exe" (
    start "" "%SystemRoot%\System32\conhost.exe" --headless "%FIXUP_WINPS%" -NoProfile -ExecutionPolicy Bypass -STA -Command "%FIXUP_QUICK%"
    exit /b 0
)
start "" "%FIXUP_WINPS%" -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -Command "%FIXUP_QUICK%"
exit /b 0

:console
:: With arguments: run in this window.
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%FIXUP_PS1%" %*
exit /b %errorlevel%
#>
<#
.SYNOPSIS
    Windows Fix-Up: repairs the most common Windows problems in one go.

.DESCRIPTION
    Runs a sequence of common Windows repair and maintenance tasks (WMI, SFC, DISM, print spooler,
    Microsoft Store, built-in apps, search index) plus any optional fixes you switch on, such as a disk check.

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
    [Parameter(HelpMessage = 'Disables background extras (telemetry, support and diagnostic agents) from HP, Dell, ASUS, Lenovo and Acer, and leaves their hardware services on')]
    [switch]$DisableBrandBloat,
    [Parameter(HelpMessage = 'Always schedules a disk check (CHKDSK) of the Windows drive for the next restart (it is also scheduled when the drive shows signs of damage)')]
    [switch]$ScheduleDiskCheck,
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
    [Parameter(HelpMessage = 'Rebuilds the icon and thumbnail cache (fixes blank or wrong icons). Restarts Explorer')]
    [switch]$ResetIconCache,
    [Parameter(HelpMessage = 'Resets local Group Policy and its cache, then refreshes policy (a backup is kept)')]
    [switch]$ResetGroupPolicy,
    [Parameter(HelpMessage = 'Resets proxy settings and the hosts file (a backup of the hosts file is kept)')]
    [switch]$ResetProxyAndHosts,
    [Parameter(HelpMessage = 'Runs a Microsoft Defender quick scan (5 to 15 minutes)')]
    [switch]$RunDefenderScan,
    [Parameter(HelpMessage = 'Schedules Windows Memory Diagnostic for the next restart')]
    [switch]$ScheduleMemoryTest,
    [Parameter(HelpMessage = 'Recreates the recovery partition at the end of the disk when it is missing, so the recovery environment has a place of its own. Not part of -All')]
    [switch]$RebuildRecoveryPartition,
    [Parameter(HelpMessage = 'Repairs the Configuration Manager client (Software Center): the services it needs, stuck downloads and old cached content, then asks for new policy. Offered only when the client is installed')]
    [switch]$RepairConfigMgrClient,
    [Parameter(HelpMessage = 'Fixes what stops Intune from checking in (services, clock, check-in tasks), then starts a sync. Offered only when the computer is enrolled in Intune')]
    [switch]$RepairIntuneCheckIn,
    [Parameter(HelpMessage = 'Puts back how programs (.exe, .com), scripts (.bat, .cmd) and shortcuts (.lnk) open, where it differs from Windows (a backup is kept)')]
    [switch]$RepairFileAssociations,
    [Parameter(HelpMessage = 'Restores the default Windows power plans')]
    [switch]$RestorePowerPlans,
    [Parameter(HelpMessage = 'Clears the cache of Edge, Chrome, Firefox and other browsers, for every account. Closes open browsers')]
    [switch]$ClearBrowserCache,
    [Parameter(HelpMessage = 'Clears browsing history, form entries and saved addresses in Edge, Chrome, Firefox and other browsers, for every account. Not part of -All')]
    [switch]$ClearBrowserHistory,
    # Skips the System Restore point made before the repairs. A setting of its own, not an optional fix (no
    # HelpMessage), so it is never in the options list, "Select all" or -All.
    [switch]$SkipRestorePoint,
    # Runs only the steps whose Invoke-Task call starts on one of these lines ("5329,6012"): the GUI's "Choose
    # steps" window passes it. One string, because powershell.exe -File cannot pass an array. Not an optional fix.
    [string]$OnlySteps,
    [switch]$All, # CAUTION: Overrides all parameters and enables them (except -ClearBrowserHistory and -RebuildRecoveryPartition, which must be chosen on their own)
    [switch]$SkipInteractive, # Skips the interactive selection menu
    [switch]$Cli, # Uses the text menu in this window instead of opening the GUI
    # Opens only the System details window (no repairs), to look a computer over. Not an optional fix.
    [Alias('Details')]
    [switch]$DetailsOnly,
    # Another computer on the network, over PowerShell remoting: alone, the window repairs that computer; with -Details,
    # System details reads it; with repair switches (or -All), they run there from this console (see Invoke-RemoteFixUp).
    # Not an optional fix.
    [string]$ComputerName,
    # The account that signs in to -ComputerName (an administrator there). Without it: the signed-in account, then asks.
    [pscredential]$Credential,
    [switch]$UseWindowsPowerShell # Always uses Windows PowerShell 5.1, even if PowerShell 7 is installed
)

# Version: the release date and that day's revision, year.month.day.revision (see the README's "Versions" section).
# The pre-commit hook in .githooks sets it on every commit that changes this file; there is no need to edit it.
$ScriptVersion = '2026.12.31.15'

#region Quick start
# Windows-Fix-Up.bat (no switches) runs only this region, from the marker above to the one at its end (see
# tools\Build-WindowsFixUp.ps1), so that the window asking for permission shows before PowerShell reads, checks and
# Windows Defender scans the rest of this file: about a second sooner, several on a cold start. The code here may use
# only what is defined in this region. The rest of the file uses it too, when it has to ask for permission itself.

# The .bat's start, in Windows PowerShell 5.1 (it shows a window sooner than PowerShell 7). Without administrator
# rights: the permission window, then this file again with them, in the PowerShell the .bat chose ($env:PS_EXE: 7 if
# it is installed). With them: this file right away, in that PowerShell. $Script: this file.
function Start-FixUpQuick([string]$Script) {
    $Current = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
    $Exe = if ($env:PS_EXE -and (Test-Path -LiteralPath $env:PS_EXE)) { $env:PS_EXE } else { $Current }
    $Admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $Admin) {
        try { Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase -ErrorAction Stop } catch { $Admin = $true } # (the full file handles that)
    }
    if ($Admin) {
        if ($Exe -eq $Current) { & $Script; return }
        Start-Process -FilePath $Exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$Script`"" -WindowStyle Hidden
        return
    }
    Request-Elevation {
        $Arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$Script`"")
        if ($script:DetailsOnly) { $Arguments += '-Details' }
        Start-Process -FilePath $Exe -ArgumentList $Arguments -Verb RunAs -WindowStyle Hidden -PassThru -ErrorAction Stop
    }
}

# The icon for the title bar and taskbar (instead of PowerShell's): a glyph on a rounded gradient square, drawn
# here so no image file is needed. The glyph is centered by its outline, so it sits exactly in the middle.
function New-AppIcon {
    param(
        [string]$Glyph = [string][char]0xE90F,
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

# --- Asking for administrator rights, explained ---
# A small window says why Windows Fix-Up needs administrator rights and what Windows will ask, and waits for
# Continue before Windows shows its permission prompt. The prompt names PowerShell, not Windows Fix-Up, so the
# window says that too. If the prompt is declined it offers to ask again instead of quietly closing.
# $Relaunch starts the elevated copy (throws if the prompt is declined).
function Request-Elevation([scriptblock]$Relaunch) {
    $PermissionXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up" Width="500" SizeToContent="Height" WindowStartupLocation="CenterScreen"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ResizeMode="NoResize" Topmost="True"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13">
  <Window.Resources>
    <Style TargetType="Button">
      <Setter Property="Background" Value="#FFFFFF"/>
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
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Border Margin="18" CornerRadius="10" Background="#FFFFFF" BorderBrush="#D0D7DE" BorderThickness="1" Padding="22,20">
    <Border.Effect>
      <DropShadowEffect BlurRadius="18" ShadowDepth="2" Opacity="0.28"/>
    </Border.Effect>
    <DockPanel>
      <Border DockPanel.Dock="Left" Width="46" Height="46" CornerRadius="10" Background="#ACCENT" VerticalAlignment="Top" Margin="0,2,16,0">
        <!-- The font draws the shield 0.75 px left of the middle of its box; the margin centers it. -->
        <TextBlock x:Name="PermIcon" Text="&#xEA18;" FontFamily="Segoe MDL2 Assets" FontSize="24" Foreground="White"
                   HorizontalAlignment="Center" VerticalAlignment="Center" Margin="1.5,0,0,0"/>
      </Border>
      <StackPanel>
        <TextBlock x:Name="PermTitle" FontFamily="Bahnschrift, Segoe UI" Text="Windows Fix-Up needs your permission" FontSize="17" FontWeight="SemiBold" Foreground="#1F2328" TextWrapping="Wrap"/>
        <TextBlock x:Name="PermBody" Margin="0,8,0,0" Foreground="#3D444D" TextWrapping="Wrap"
                   Text="To repair Windows it fixes system files, services and settings, which only an administrator can change."/>
        <TextBlock x:Name="PermHint" Margin="0,8,0,0" Foreground="#3D444D" TextWrapping="Wrap"
                   Text="When you click Continue, Windows asks &#x201C;Do you want to allow this app to make changes to your device?&#x201D; It names PowerShell: that is the program Windows Fix-Up runs in. Click Yes there. If it asks for a password, an administrator of this computer needs to type it."/>
        <!-- Only System details: the same permission prompt, then the details window instead of the repairs. -->
        <TextBlock x:Name="PermDetailsLine" Margin="0,10,0,0" Foreground="#3D444D" TextWrapping="Wrap">
          <Run Text="Only want to look? "/><Hyperlink x:Name="PermDetails" Foreground="#0067C0">Open System details instead</Hyperlink><Run Text=". It only reads, and changes nothing."/>
        </TextBlock>
        <ProgressBar x:Name="PermProgress" Height="4" IsIndeterminate="True" Foreground="#0067C0" Background="#E5E7EB" BorderThickness="0" Margin="0,16,0,4" Visibility="Collapsed"/>
        <StackPanel x:Name="PermButtons" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
          <Button x:Name="PermClose" Content="Cancel" Padding="16,6" Margin="0,0,8,0" MinWidth="80" IsCancel="True"/>
          <Button x:Name="PermRetry" Content="Continue" Padding="16,6" MinWidth="96" IsDefault="True"
                  Background="#ACCENT" Foreground="White" BorderBrush="#ACCENT"/>
        </StackPanel>
      </StackPanel>
    </DockPanel>
  </Border>
</Window>
'@
    # Light or dark like the other windows: the choice in theme.txt (the header's theme button), else Windows' app mode.
    $Dark = $false
    try {
        $Saved = "$(Get-Content -LiteralPath (Join-Path $env:LOCALAPPDATA 'Windows-Fix-Up\theme.txt') -TotalCount 1 -ErrorAction Stop)".Trim()
        $Dark = $Saved -eq 'Dark'
        if ($Saved -notin 'Light', 'Dark') { throw 'System' }
    } catch { $Dark = (Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction SilentlyContinue).AppsUseLightTheme -eq 0 }
    # The light colors written above, and their dark ones (the same as the rest of Windows Fix-Up's dark theme).
    # (The accent last: its light value is also a color of its own, which would change it again.)
    $Colors = [ordered]@{ FFFFFF = @('FFFFFF', '26292E'); D0D7DE = @('D0D7DE', '42474E'); C9CED6 = @('C9CED6', '4A4F57'); '1F2328' = @('1F2328', 'E6E8EB')
        '3D444D' = @('3D444D', 'C5CAD1'); '0067C0' = @('0067C0', '5AAEF0'); E5E7EB = @('E5E7EB', '3A3E45'); ACCENT = @('0067C0', '2A7BC6') }
    foreach ($Key in $Colors.Keys) { $PermissionXaml = $PermissionXaml.Replace("`"#$Key`"", "`"#$($Colors[$Key][[int]$Dark])`"") }
    $Perm = [Windows.Markup.XamlReader]::Parse($PermissionXaml)
    $Perm.Icon = New-AppIcon
    $El = @{}
    foreach ($Name in 'PermIcon', 'PermTitle', 'PermBody', 'PermHint', 'PermDetailsLine', 'PermDetails', 'PermProgress', 'PermButtons', 'PermClose', 'PermRetry') { $El[$Name] = $Perm.FindName($Name) }
    if ($DetailsOnly) { $El.PermDetailsLine.Visibility = 'Collapsed' } # Already on the way to System details
    $State = @{ Choice = $null; Frame = $null }
    $Perm.Add_MouseLeftButtonDown({ try { $Perm.DragMove() } catch { } }.GetNewClosure())
    $El.PermRetry.Add_Click({ $State.Choice = 'Go'; if ($State.Frame) { $State.Frame.Continue = $false } }.GetNewClosure())
    $El.PermClose.Add_Click({ $State.Choice = 'Close'; if ($State.Frame) { $State.Frame.Continue = $false } }.GetNewClosure())
    $El.PermDetails.Add_Click({ $State.Choice = 'Details'; if ($State.Frame) { $State.Frame.Continue = $false } }.GetNewClosure())
    $Perm.Add_Closed({ if ($State.Frame) { $State.Frame.Continue = $false } }.GetNewClosure())
    $Perm.Show()
    [void]$Perm.Activate()
    [void]$El.PermRetry.Focus()

    while ($true) {
        # Wait for Continue / Ask again (Escape, Cancel or closing the window ends here).
        $State.Choice = $null
        $State.Frame = New-Object System.Windows.Threading.DispatcherFrame
        [System.Windows.Threading.Dispatcher]::PushFrame($State.Frame)
        $State.Frame = $null
        if ($State.Choice -notin 'Go', 'Details') { break }
        # Start-Relaunch passes -Details on when this is set; from then on, Ask again asks for System details too.
        if ($State.Choice -eq 'Details') {
            $script:DetailsOnly = $true
            $El.PermTitle.Text = 'Open System details'
            $El.PermBody.Text = 'System details reads how this computer is set up and what may be wrong. Some of it, such as BitLocker and restore points, only an administrator can read.'
        }

        $El.PermButtons.Visibility = 'Collapsed'
        $El.PermDetailsLine.Visibility = 'Collapsed'
        $El.PermHint.Text = 'Click Yes on the Windows prompt to continue.'
        $Perm.Dispatcher.Invoke([action] { }, [System.Windows.Threading.DispatcherPriority]::ContextIdle)
        try {
            $Started = & $Relaunch
            Wait-ForMainWindow $Started $Perm $El
            break
        } catch {
            $Inner = $_.Exception
            while ($Inner.InnerException) { $Inner = $Inner.InnerException }
            $Declined = $Inner -is [System.ComponentModel.Win32Exception] -and $Inner.NativeErrorCode -eq 1223
            $El.PermIcon.Text = [string][char]0xE7BA # Warning
            $El.PermIcon.Margin = New-Object System.Windows.Thickness 1.5, 1, 0, 0 # drawn 0.75 px left and 0.5 px high
            $El.PermIcon.Parent.Background = New-Object System.Windows.Media.SolidColorBrush ([System.Windows.Media.ColorConverter]::ConvertFromString($(if ($Dark) { '#C27803' } else { '#B54708' })))
            if ($Declined) {
                $El.PermTitle.Text = 'Windows Fix-Up can''t start without permission'
                $El.PermBody.Text = if ($DetailsOnly) { 'Without administrator rights it can''t open System details.' } else { 'Without administrator rights it can''t repair anything, and nothing has been changed.' }
                $El.PermHint.Text = 'Click Ask again and choose Yes on the Windows prompt. If you don''t know the administrator password, ask the person who set up this computer.'
            } else {
                $El.PermTitle.Text = 'Windows Fix-Up could not ask for permission'
                $El.PermBody.Text = $Inner.Message
                $El.PermHint.Text = 'Click Ask again to try once more.'
            }
            $El.PermRetry.Content = 'Ask again'
            $El.PermClose.Content = 'Close'
            $El.PermButtons.Visibility = 'Visible'
            if (-not $DetailsOnly) { $El.PermDetailsLine.Visibility = 'Visible' }
            [void]$Perm.Activate()
            [void]$El.PermRetry.Focus()
        }
    }
    try { $Perm.Close() } catch { }
}

# After Yes on the permission prompt the elevated copy takes a few seconds to load, with nothing on screen. The small
# window says so until the main window shows (a window titled "Windows Fix-Up" from that process), the process ends,
# or a minute has passed.
function Wait-ForMainWindow($Process, $Perm, $El) {
    $El.PermTitle.Text = 'Starting Windows Fix-Up...'
    $El.PermBody.Text = 'This takes a few seconds.'
    $El.PermHint.Visibility = 'Collapsed'
    $El.PermProgress.Visibility = 'Visible'
    if (-not $Process) { return }
    $Wait = @{ Frame = New-Object System.Windows.Threading.DispatcherFrame; Process = $Process; Until = (Get-Date).AddSeconds(60) }
    $Timer = New-Object System.Windows.Threading.DispatcherTimer
    $Timer.Interval = [TimeSpan]::FromMilliseconds(150)
    $Timer.Add_Tick({
        $Done = (Get-Date) -gt $Wait.Until
        try {
            $Wait.Process.Refresh()
            if ($Wait.Process.HasExited -or "$($Wait.Process.MainWindowTitle)" -like 'Windows Fix-Up*') { $Done = $true }
        } catch { $Done = $true }
        if ($Done) { $Wait.Frame.Continue = $false }
    }.GetNewClosure())
    $Timer.Start()
    [System.Windows.Threading.Dispatcher]::PushFrame($Wait.Frame)
    $Timer.Stop()
}
#endregion Quick start

# Works in Windows PowerShell 5.1 and PowerShell 7. A few steps are only reliable in 5.1 (see Invoke-WindowsPowerShell).
$IsPwsh = $PSVersionTable.PSEdition -eq 'Core'
$WinPowerShellExe = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'

# Why Windows is waiting to restart, if it is. SFC, DISM and Windows Update often fail or mislead until it does.
# (Used by both the GUI's start screen and the repairs.)
function Get-PendingRestartReason {
    $Reasons = @()
    if (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $Reasons += 'Windows component servicing' }
    if (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $Reasons += 'Windows Update' }
    if (Test-Path -LiteralPath "$env:windir\WinSxS\pending.xml") { $Reasons += 'pending system file changes' }
    return $Reasons
}

# The same, in detail: for each reason, what it is for (update or package names), since when, and whether it was
# already there before the last restart. Then restarting again will not clear it ("Stuck"). Each result has a
# one-line Summary and Advice. (Used by the GUI's start screen, System details, the console and the repairs.)
function Get-PendingRestartInfo {
    function Get-KeyTime([string]$SubKey) {
        # The registry only keeps a key's last change time; .NET has no way to read it, so ask Windows directly.
        try {
            if (-not ('FixUpRegistryTime' -as [type])) {
                Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public static class FixUpRegistryTime {
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)]
    static extern int RegOpenKeyEx(IntPtr hKey, string subKey, int options, int samDesired, out IntPtr result);
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)]
    static extern int RegQueryInfoKey(IntPtr hKey, IntPtr cls, IntPtr clsLen, IntPtr reserved, IntPtr subKeys, IntPtr maxSubKeyLen,
        IntPtr maxClassLen, IntPtr values, IntPtr maxValueNameLen, IntPtr maxValueLen, IntPtr securityDescriptor, out long lastWriteTime);
    [DllImport("advapi32.dll")]
    static extern int RegCloseKey(IntPtr hKey);
    public static DateTime? Get(string subKey) {
        IntPtr key;
        if (RegOpenKeyEx(new IntPtr(unchecked((int)0x80000002)), subKey, 0, 0x20019, out key) != 0) return null;
        try {
            long time;
            if (RegQueryInfoKey(key, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, out time) != 0) return null;
            return DateTime.FromFileTime(time);
        } finally { RegCloseKey(key); }
    }
}
"@
            }
            return [FixUpRegistryTime]::Get($SubKey)
        } catch { return $null }
    }
    function Get-Names([string]$Path) {
        # Value and subkey names (package names or update IDs).
        $Item = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
        if (-not $Item) { return @() }
        return @(@($Item.Property) + @(Get-ChildItem -LiteralPath $Path -ErrorAction SilentlyContinue | ForEach-Object { $_.PSChildName }) | Where-Object { $_ -and $_ -ne '(default)' })
    }
    function Format-Package([string]$Name) {
        # "Package_for_RollupFix~31bf3856ad364e35~amd64~~26100.2605.1.11" -> "cumulative update 26100.2605"
        $Parts = $Name -split '~'
        $Base = $Parts[0]; $Version = if ($Parts.Count -ge 5) { $Parts[4] } else { '' }
        if ($Base -match 'RollupFix') { return "cumulative update $(($Version -split '\.')[0..1] -join '.')".Trim() }
        if ($Base -match '(KB\d{6,7})') { return $Matches[1] }
        if ($Base -match 'Package_for_ServicingStack') { return 'servicing stack update' }
        if ($Base -match '^\{?[0-9A-Fa-f-]{36}\}?$') { return $null }
        return ($Base -replace '^Package_for_', '' -replace '-Package$', '')
    }

    $Results = @()
    $LastBoot = $null
    try { $LastBoot = (Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime } catch { }
    # Fast Startup works only with hibernation on; with hibernation off its switch stays on but does nothing.
    $FastStartup = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction SilentlyContinue).HiberbootEnabled -eq 1 -and (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction SilentlyContinue).HibernateEnabled -ne 0
    $RestartHow = if ($FastStartup) { 'Use Start > Power > Restart: with Fast Startup on, Shut down does not finish updates.' } else { 'Restart the computer (Start > Power > Restart).' }
    $RollbackAdvice = 'An update is probably failing while the computer restarts and being undone each time (look for "Undoing changes" during the restart, and for failed updates in Settings > Windows Update > Update history). Run Windows Fix-Up anyway: its system file and DISM repairs often fix what stops the update from finishing.'
    $Cbs = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing'

    $Found = @()
    if (Test-Path -LiteralPath "$Cbs\RebootPending") {
        $Names = @(Get-Names "$Cbs\RebootPending") + @(Get-Names "$Cbs\PackagesPending")
        $Found += @{ Reason = 'Windows component servicing'; Items = @($Names | ForEach-Object { Format-Package $_ } | Where-Object { $_ } | Select-Object -Unique)
                     Since = Get-KeyTime 'SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'; StuckAdvice = $RollbackAdvice }
    }
    $WuKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
    if (Test-Path -LiteralPath $WuKey) {
        # Its values are the IDs of the updates waiting for the restart: look their names up in the update history.
        $Ids = @(Get-Names $WuKey | ForEach-Object { $_.Trim('{}').ToLower() })
        $Titles = @()
        if ($Ids) {
            try {
                $Searcher = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
                $Count = [Math]::Min($Searcher.GetTotalHistoryCount(), 200)
                if ($Count -gt 0) {
                    $Titles = @($Searcher.QueryHistory(0, $Count) | Where-Object { $Ids -contains "$($_.UpdateIdentity.UpdateID)".ToLower() } |
                        ForEach-Object { ($_.Title -replace '\s+for x64-based Systems', '').Trim() } | Select-Object -Unique)
                }
            } catch { }
        }
        if (-not $Titles -and $Ids.Count) { $Titles = @("$($Ids.Count) update$(if ($Ids.Count -ne 1) { 's' })") }
        $Found += @{ Reason = 'Windows Update'; Items = $Titles; Since = Get-KeyTime 'SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
                     StuckAdvice = 'Open Settings > Windows Update: if it offers "Restart now", use that button. If the message keeps coming back, switch on "Reset Windows Update components" and run Windows Fix-Up.' }
    }
    $PendingXml = Get-Item -LiteralPath "$env:windir\WinSxS\pending.xml" -ErrorAction SilentlyContinue
    if ($PendingXml) {
        $Found += @{ Reason = 'pending system file changes'; Items = @(); Since = $PendingXml.LastWriteTime; StuckAdvice = $RollbackAdvice }
    }

    foreach ($F in $Found) {
        $Stuck = [bool]($F.Since -and $LastBoot -and $F.Since -lt $LastBoot.AddMinutes(-1))
        $Text = $F.Reason
        if ($F.Items.Count) { $Text += ': ' + (@($F.Items | Select-Object -First 3) -join ', ') + $(if ($F.Items.Count -gt 3) { " and $($F.Items.Count - 3) more" }) }
        if ($F.Since) { $Text += " (since $($F.Since.ToString('g'))$(if ($Stuck) { ', before the last restart' }))" }
        $Results += [PSCustomObject]@{
            Reason  = $F.Reason
            Items   = $F.Items
            Since   = $F.Since
            Stuck   = $Stuck
            Summary = $Text
            Advice  = if ($Stuck) { $F.StuckAdvice } else { $RestartHow }
        }
    }
    return $Results
}

# File associations that, when broken, stop programs (.exe, .com), scripts (.bat, .cmd) or shortcuts (.lnk) from
# opening: malware and bad "Open with" choices leave them pointing somewhere else. Returns what differs from Windows'
# own settings, one entry per value or key, each with what fixes it (used by System details and -RepairFileAssociations).
# Only these exact places are looked at, and a fix touches only them:
# - The system's values (HKLM\SOFTWARE\Classes) below, as Windows 10 and 11 ship them. IfThere: checked only when the
#   value exists (Windows has it, but it works without). AnyValue: the value only has to exist.
# - In each account given ($UserSids), overrides of how these files open: the type name of the extension, the open
#   and runas commands and the default verb (other entries there, such as shell extensions or "Open with" lists, are
#   left alone), and an "always open with" choice (UserChoice) for the extension.
# Fix: Set (Value, Kind), DeleteValue or DeleteKey; Path is the full registry path, as reg.exe writes it.
# $Classes and $Users: where to look instead of HKLM\SOFTWARE\Classes and HKEY_USERS (for tests).
function Get-FileAssociationProblem([string[]]$UserSids = @(), $Classes = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Classes'), $Users = [Microsoft.Win32.Registry]::Users) {
    $Types = [ordered]@{ '.exe' = 'exefile'; '.com' = 'comfile'; '.bat' = 'batfile'; '.cmd' = 'cmdfile'; '.lnk' = 'lnkfile' }
    $Names = @{ '.exe' = 'Programs (.exe)'; '.com' = 'Old programs (.com)'; '.bat' = 'Batch files (.bat)'; '.cmd' = 'Command scripts (.cmd)'; '.lnk' = 'Shortcuts (.lnk)' }
    $Run = '"%1" %*'
    $Cmd = '%SystemRoot%\System32\cmd.exe /C "%1" %*'
    $Want = @(
        foreach ($Ext in $Types.Keys) { @{ Ext = $Ext; Key = $Ext; Name = ''; Value = $Types[$Ext]; Kind = 'String' } }
        @{ Ext = '.exe'; Key = 'exefile\shell\open\command'; Name = ''; Value = $Run; Kind = 'String' }
        @{ Ext = '.exe'; Key = 'exefile\shell\open\command'; Name = 'IsolatedCommand'; Value = $Run; Kind = 'String'; IfThere = $true }
        @{ Ext = '.exe'; Key = 'exefile\shell\runas\command'; Name = ''; Value = $Run; Kind = 'String' }
        @{ Ext = '.exe'; Key = 'exefile\shell\runas\command'; Name = 'IsolatedCommand'; Value = $Run; Kind = 'String'; IfThere = $true }
        @{ Ext = '.com'; Key = 'comfile\shell\open\command'; Name = ''; Value = $Run; Kind = 'String' }
        @{ Ext = '.bat'; Key = 'batfile\shell\open\command'; Name = ''; Value = $Run; Kind = 'String' }
        @{ Ext = '.bat'; Key = 'batfile\shell\runas\command'; Name = ''; Value = $Cmd; Kind = 'ExpandString' }
        @{ Ext = '.cmd'; Key = 'cmdfile\shell\open\command'; Name = ''; Value = $Run; Kind = 'String' }
        @{ Ext = '.cmd'; Key = 'cmdfile\shell\runas\command'; Name = ''; Value = $Cmd; Kind = 'ExpandString' }
        @{ Ext = '.lnk'; Key = 'lnkfile'; Name = 'IsShortcut'; Value = ''; Kind = 'String'; AnyValue = $true }
    )
    foreach ($W in $Want) {
        $Key = $Classes.OpenSubKey($W.Key)
        $Now = if ($Key) { $Key.GetValue($W.Name, $null, 'DoNotExpandEnvironmentNames') } else { $null }
        if ($Key) { $Key.Close() }
        if ($null -eq $Now -and $W.IfThere) { continue }
        if ($null -ne $Now -and ($W.AnyValue -or "$Now".Trim() -eq $W.Value)) { continue }
        $Label = if ($W.Name) { $W.Name } else { '(Default)' }
        [PSCustomObject]@{
            Type = $Names[$W.Ext]; Where = 'system'; Fix = 'Set'; Path = "$($Classes.Name)\$($W.Key)"; Name = $W.Name; Value = $W.Value; Kind = $W.Kind
            Text = if ($null -eq $Now -and $W.AnyValue) { "$($W.Key) [$Label] is missing (Windows has it)" } elseif ($null -eq $Now) { "$($W.Key) [$Label] is missing (Windows: $($W.Value))" } else { "$($W.Key) [$Label] is $Now (Windows: $($W.Value))" }
        }
    }
    foreach ($Sid in @($UserSids | Where-Object { $_ })) {
        # The account's own file types (HKCU\Software\Classes), loaded while it is signed in.
        $UserClasses = $Users.OpenSubKey("${Sid}_Classes")
        if ($UserClasses) {
            foreach ($Ext in $Types.Keys) {
                foreach ($Name in @($Ext, $Types[$Ext])) {
                    $Base = "$($Users.Name)\${Sid}_Classes\$Name"
                    $Key = $UserClasses.OpenSubKey($Name)
                    if (-not $Key) { continue }
                    $Type = if ($Name -eq $Ext) { $Key.GetValue('') } else { $null }
                    if ($Type -and "$Type" -ne $Types[$Ext]) {
                        [PSCustomObject]@{ Type = $Names[$Ext]; Where = $Sid; Fix = 'DeleteValue'; Path = $Base; Name = ''; Value = $null; Kind = $null
                            Text = "the account's own setting makes $Ext a $Type file" }
                    }
                    $Shell = $Key.OpenSubKey('shell')
                    if ($Shell) {
                        if ("$($Shell.GetValue(''))") {
                            [PSCustomObject]@{ Type = $Names[$Ext]; Where = $Sid; Fix = 'DeleteValue'; Path = "$Base\shell"; Name = ''; Value = $null; Kind = $null
                                Text = "the account's own setting changes what opening $Name does first ($($Shell.GetValue('')))" }
                        }
                        foreach ($Verb in 'open', 'runas') {
                            $Sub = $Shell.OpenSubKey($Verb)
                            if (-not $Sub) { continue }
                            $Command = $Sub.OpenSubKey('command')
                            $Says = if ($Command) { "$($Command.GetValue('', '', 'DoNotExpandEnvironmentNames'))" } else { '' }
                            if ($Command) { $Command.Close() }
                            $Sub.Close()
                            [PSCustomObject]@{ Type = $Names[$Ext]; Where = $Sid; Fix = 'DeleteKey'; Path = "$Base\shell\$Verb"; Name = $null; Value = $null; Kind = $null
                                Text = "the account's own setting replaces '$Verb' for $Name$(if ($Says) { " with $Says" })" }
                        }
                        $Shell.Close()
                    }
                    $Key.Close()
                }
            }
            $UserClasses.Close()
        }
        # "Always open with" for the extension: Windows never sets one for these.
        $Exts = $Users.OpenSubKey("$Sid\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts")
        if ($Exts) {
            foreach ($Ext in $Types.Keys) {
                $Key = $Exts.OpenSubKey($Ext)
                if (-not $Key) { continue }
                foreach ($Choice in @($Key.GetSubKeyNames() | Where-Object { $_ -in 'UserChoice', 'UserChoiceLatest' })) {
                    $Sub = $Key.OpenSubKey($Choice)
                    $App = if ($Sub) { "$($Sub.GetValue('ProgId'))" } else { '' }
                    if (-not $App -and $Sub -and $Sub.OpenSubKey('ProgId')) { $App = "$($Sub.OpenSubKey('ProgId').GetValue('ProgId'))" }
                    if ($Sub) { $Sub.Close() }
                    [PSCustomObject]@{ Type = $Names[$Ext]; Where = $Sid; Fix = 'DeleteKey'; Path = "$($Users.Name)\$Sid\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$Ext\$Choice"; Name = $null; Value = $null; Kind = $null
                        Text = "the account always opens $Ext files with $(if ($App) { $App } else { 'a chosen app' })" }
                }
                $Key.Close()
            }
            $Exts.Close()
        }
    }
}

# Puts back what Get-FileAssociationProblem found. First every key a fix touches is saved, by reg.exe, into one .reg
# file ($Backup): opening it puts the old settings back. If that can't be done, it throws and nothing is changed.
# Returns Fixed (how many) and Failed (what could not be fixed, and why).
function Repair-FileAssociation($Problems, [string]$Backup) {
    $Roots = @{ HKEY_LOCAL_MACHINE = [Microsoft.Win32.Registry]::LocalMachine; HKEY_USERS = [Microsoft.Win32.Registry]::Users; HKEY_CURRENT_USER = [Microsoft.Win32.Registry]::CurrentUser }
    $Reg = Join-Path $env:windir 'System32\reg.exe'
    $Saved = New-Object System.Collections.Generic.List[string]
    $Temp = [IO.Path]::GetTempFileName()
    try {
        foreach ($Path in @($Problems | ForEach-Object { $_.Path } | Select-Object -Unique)) {
            $Root, $Sub = $Path -split '\\', 2
            $Key = $Roots[$Root].OpenSubKey($Sub)
            if (-not $Key) { continue } # not there yet: nothing to keep (the fix creates it with Windows' value)
            $Key.Close()
            & $Reg export $Path $Temp /y 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) { throw "reg.exe could not save $Path (exit code $LASTEXITCODE)" }
            # (UTF-16, starting with the header line, which the file gets once)
            $Saved.Add(([IO.File]::ReadAllText($Temp) -replace '^\uFEFF?Windows Registry Editor Version 5\.00\s*', '').Trim())
        }
    } finally { Remove-Item -LiteralPath $Temp -Force -ErrorAction SilentlyContinue }
    if ($Saved.Count) {
        [void](New-Item -ItemType Directory -Path (Split-Path $Backup) -Force -ErrorAction Stop)
        [IO.File]::WriteAllText($Backup, "Windows Registry Editor Version 5.00`r`n`r`n$($Saved -join "`r`n`r`n")`r`n", [Text.Encoding]::Unicode)
    }
    $Fixed = 0
    $Failed = New-Object System.Collections.Generic.List[string]
    foreach ($P in $Problems) {
        $Root, $Sub = $P.Path -split '\\', 2
        try {
            switch ($P.Fix) {
                'Set' {
                    $Key = $Roots[$Root].CreateSubKey($Sub)
                    $Key.SetValue($P.Name, $P.Value, [Microsoft.Win32.RegistryValueKind]$P.Kind)
                    $Key.Close()
                }
                'DeleteValue' {
                    $Key = $Roots[$Root].OpenSubKey($Sub, $true)
                    if ($Key) { $Key.DeleteValue($P.Name, $false); $Key.Close() }
                }
                'DeleteKey' {
                    $Parent, $Leaf = $Sub -split '\\(?=[^\\]+$)'
                    $Key = $Roots[$Root].OpenSubKey($Parent, $true)
                    if ($Key) {
                        # An "always open with" choice is protected against changes; reg.exe can usually still remove it.
                        try { $Key.DeleteSubKeyTree($Leaf, $false) } catch { & $Reg delete $P.Path /f 2>&1 | Out-Null; if ($LASTEXITCODE -ne 0) { throw } }
                        $Key.Close()
                    }
                }
            }
            $Fixed++
        } catch { $Failed.Add("$($P.Type): $($P.Text) ($($_.Exception.Message))") }
    }
    # Tells File Explorer and the desktop that file associations changed, so they don't keep the old ones.
    try {
        if (-not ('FixUp.ShellNotify' -as [type])) { Add-Type -Namespace FixUp -Name ShellNotify -MemberDefinition '[DllImport("shell32.dll")] public static extern void SHChangeNotify(int eventId, int flags, IntPtr item1, IntPtr item2);' }
        [FixUp.ShellNotify]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)
    } catch { }
    return @{ Fixed = $Fixed; Failed = $Failed.ToArray() }
}

# --- Software an organization installs: its fixes are offered only on a computer that has it ---
# The computer's Intune enrollments (Windows' own built-in ones are not counted): each one's ID, which names the folder
# of its check-in tasks (\Microsoft\Windows\EnterpriseMgmt\<ID>\), and the account it was enrolled with.
function Get-IntuneEnrollment {
    @(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Enrollments' -ErrorAction SilentlyContinue | ForEach-Object {
        $E = Get-ItemProperty -LiteralPath $_.PSPath -ErrorAction SilentlyContinue
        if ($E.ProviderID -eq 'MS DM Server' -and [int]$E.EnrollmentState -eq 1) { [PSCustomObject]@{ Id = $_.PSChildName; Account = "$($E.UPN)" } }
    })
}
# Whether this computer has what an optional fix is for ($OptionInfo's OnlyIf). The window, the text menu and -All leave
# the fix out when it hasn't; the fix itself also checks, and does nothing, when run with its switch anyway.
function Test-OrgComponent([string]$Name) {
    switch ($Name) {
        'ConfigMgr' { return [bool](Get-Service -Name CcmExec -ErrorAction SilentlyContinue) }
        'Intune' { return [bool](Get-IntuneEnrollment) }
    }
    return $true
}

# --- Another computer, over PowerShell remoting (WinRM): shared by System details, the window and the command line ---
# Open-FixUpSession opens a session to another computer ($Open: New-PSSession's parameters, see Get-RemoteConnection).
# It first looks up the name and knocks on the remoting port, to tell "no such computer" from "remoting is off".
# Returns Session, or Reason (Name, Port, Trust, Access, Password or Other; see Get-RemoteFailureText) and Message.
# Kept as text, so that the runspaces that connect can define it too.
$RemoteOpenFunction = @'
function Open-FixUpSession($Open) {
    $Name = $Open.ComputerName
    if ($Name) {
        try { [void][System.Net.Dns]::GetHostAddresses($Name) } catch { return @{ Reason = 'Name'; Message = "$($_.Exception.InnerException.Message)" } }
        $Port = if ($Open.UseSSL) { 5986 } else { 5985 }
        $Tcp = New-Object System.Net.Sockets.TcpClient
        try {
            $Knock = $Tcp.BeginConnect($Name, $Port, $null, $null)
            if (-not $Knock.AsyncWaitHandle.WaitOne(5000) -or -not $Tcp.Connected) { return @{ Reason = 'Port'; Message = "No answer on port $Port." } }
        } catch { return @{ Reason = 'Port'; Message = "$($_.Exception.Message)" } } finally { $Tcp.Close() }
    }
    try { return @{ Session = (New-PSSession @Open -ErrorAction Stop) } }
    catch {
        $E = $_.Exception
        $Code = 0
        if ($E.PSObject.Properties['ErrorCode']) { $Code = [long]$E.ErrorCode }
        $Text = "$($E.Message)".Trim()
        # By code where it says enough (the messages are in the language of Windows), by the message where not.
        $Reason = if ($Text -match 'TrustedHosts') { 'Trust' } elseif ($Code -in 1326, 1327, 1330, 1331, 1909) { 'Password' } elseif ($Code -eq 5) { 'Access' } elseif ($Code -eq 53) { 'Port' } else { 'Other' }
        return @{ Reason = $Reason; Message = $Text }
    }
}
'@
. ([scriptblock]::Create($RemoteOpenFunction))

# New-PSSession's parameters for a computer (Name, and Credential when another account signs in).
function Get-RemoteConnection($Target) {
    $Open = @{ ComputerName = $Target.Name; SessionOption = (New-PSSessionOption -OpenTimeout 20000 -NoMachineProfile) }
    if ($Target.Credential) { $Open.Credential = $Target.Credential }
    return $Open
}

# What went wrong connecting to $Name, and what to do about it (Msg: Reason, Message and, for Lost, Got: how many
# details came first). Account: whether signing in with another account is the way forward.
function Get-RemoteFailureText($Msg, [string]$Name) {
    $Said = if ($Msg.Message) { "`r`n`r`nWindows said: $($Msg.Message)" } else { '' }
    switch ($Msg.Reason) {
        'Name' { @{ Title = "Can't find $Name"; Account = $false
            Text = "No computer called $Name answers on this network. Check the spelling, or use its IP address (on that computer: Settings > Network & internet > Properties)." } }
        'Port' { @{ Title = "$Name doesn't answer remote requests"; Account = $false
            Text = "It may be off, asleep or on another network. Or PowerShell remoting is turned off there: it is off on Windows 10 and 11 unless an organization turned it on.`r`n`r`nTo turn it on, on $Name open PowerShell as administrator and run:`r`nEnable-PSRemoting -Force`r`n`r`nIf its network is set to Public (common at home), run this instead. It allows only computers on the same network:`r`nEnable-PSRemoting -SkipNetworkProfileCheck -Force" } }
        'Trust' { @{ Title = "Windows won't sign in to $Name with your account"; Account = $true
            Text = "$Name is not in the same domain as this computer, so Windows can't check that it is really $Name.`r`n`r`nSign in with an administrator account of $Name (below), and add $Name to the computers this one trusts: on this computer, open PowerShell as administrator and run:`r`nStart-Service WinRM`r`nSet-Item WSMan:\localhost\Client\TrustedHosts -Value '$Name' -Concatenate -Force" } }
        'Access' { @{ Title = "$Name refused the account"; Account = $true
            Text = "Windows Fix-Up needs an administrator of $Name there. Sign in with an administrator account of $Name below." } }
        'Password' { @{ Title = 'The user name or password is wrong'; Account = $true
            Text = "For an account of $Name itself (not of a domain), write $Name\name as the user name." } }
        'Lost' {
            $After = if ($Msg.Got) { "after $($Msg.Got) details" } else { 'before any details came' }
            @{ Title = "Lost the connection to $Name"; Account = $false
                Text = "The connection ended $After. $Name may have restarted, gone to sleep or left the network.$Said" } }
        default { @{ Title = "Could not connect to $Name"; Account = $false; Text = "$($Msg.Message)" } }
    }
}

# The functions the other computer needs to describe itself (see $RemoteProbeScript).
function Get-RemoteHelperText {
    (@('Get-PendingRestartReason', 'Get-IntuneEnrollment', 'Test-OrgComponent') | ForEach-Object { "function $_ {$((Get-Item "function:$_").ScriptBlock)}" }) -join "`n"
}

# Before repairing another computer: connects and reads what the window shows about it and which optional fixes fit
# it (the organization software it has). Returns Info, or Failed with Reason and Message. Runs in a runspace in the
# window, in place on the command line.
$RemoteProbeScript = @'
param($Open, $OpenFunction, $Helpers)
. ([scriptblock]::Create($OpenFunction))
$Try = Open-FixUpSession $Open
if (-not $Try.Session) { return @{ Failed = $true; Reason = $Try.Reason; Message = $Try.Message } }
try {
    $Info = Invoke-Command -Session $Try.Session -ArgumentList $Helpers -ErrorAction Stop -ScriptBlock {
        param($Helpers)
        . ([scriptblock]::Create($Helpers))
        $Os = Get-CimInstance -ClassName Win32_OperatingSystem
        $Disk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'" -ErrorAction SilentlyContinue
        $Cs = Get-CimInstance -ClassName Win32_ComputerSystem
        @{
            Computer  = $env:COMPUTERNAME
            Caption   = "$($Os.Caption)"
            Build     = "$($Os.BuildNumber)"
            Drive     = $env:SystemDrive
            Free      = [double]$Disk.FreeSpace
            Size      = [double]$Disk.Size
            SafeMode  = "$($Cs.BootupState)" -like 'Fail*'
            Memory    = [double]$Cs.TotalPhysicalMemory
            Battery   = [bool](Get-CimInstance -ClassName Win32_Battery -ErrorAction SilentlyContinue | Where-Object { $_.BatteryStatus -eq 1 })
            Pending   = @(Get-PendingRestartReason)
            ConfigMgr = Test-OrgComponent 'ConfigMgr'
            Intune    = Test-OrgComponent 'Intune'
        }
    }
    return @{ Info = $Info }
} catch { return @{ Failed = $true; Reason = 'Other'; Message = "$($_.Exception.Message)" } }
finally { try { $Try.Session.Runspace.Dispose() } catch { } }
'@

# Whether an optional fix is offered for the computer being repaired: not one that would cut off the connection to
# another computer (NotRemote), and not one for software that computer lacks (OnlyIf). $Remote: the other computer's
# Info from $RemoteProbeScript, or $null for this one.
function Test-OptionFits([string]$Name, $Remote = $null) {
    $Info = $OptionInfo[$Name]
    if (-not $Info) { return $true }
    if ($Remote -and $Info.NotRemote) { return $false }
    if ($Info.OnlyIf) { if ($Remote) { return [bool]$Remote[$Info.OnlyIf] } else { return (Test-OrgComponent $Info.OnlyIf) } }
    return $true
}

# Repairs another computer. The script is copied into a new folder of its own in Program Files there (only
# administrators can write there, so nobody else on that computer can change it before it runs) and started as a
# scheduled task that runs as SYSTEM: it keeps running if the connection drops or this window closes, and the parts of
# Windows that refuse remote callers (Windows Update, for one) treat it as local. The task writes everything the
# script prints to output.txt, which is read here every second and goes into $Queue line by line, as a local run's
# output would; at the end it writes exit.txt (the exit code) and removes the script copy and itself. The log file is
# then copied back into $LogDir. Lost connections are opened again for up to 30 minutes.
# $State (synchronized): Stop (set to stop the run there), and what this sets: Dir (the folder there), Exited, ExitCode,
# Reason and Message (when it could not connect or the connection stayed lost), LogCopy (the log file here).
$RemoteFixUpScript = @'
param($Queue, $State, $Open, $OpenFunction, [string]$ScriptPath, [string]$Arguments, [string]$LogDir)
. ([scriptblock]::Create($OpenFunction))
$Name = $Open.ComputerName
$Say = { param([string]$Text) $Queue.Enqueue("[$(Get-Date -Format 'MM/dd/yyyy|HH:mm:ss')]  $Text") }
$End = { param([int]$Code) $State.ExitCode = $Code; $State.Exited = $true }
$Try = Open-FixUpSession $Open
if (-not $Try.Session) { $State.Reason = $Try.Reason; $State.Message = $Try.Message; & $Say "Could not connect to ${Name}: $($Try.Message)"; & $End -1; return }
$Session = $Try.Session
$Id = "$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')_$([guid]::NewGuid().ToString('N').Substring(0, 6))"
$Task = "Windows Fix-Up remote run $Id"
try {
    $Dir = Invoke-Command -Session $Session -ArgumentList $Id -ErrorAction Stop -ScriptBlock {
        param($Id)
        # The folders of earlier runs (their output and log) are kept for 30 days.
        Get-ChildItem -LiteralPath (Join-Path $env:ProgramFiles 'Windows-Fix-Up\Remote') -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-30) } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        $Dir = Join-Path $env:ProgramFiles "Windows-Fix-Up\Remote\$Id"
        [void](New-Item -ItemType Directory -Path $Dir -Force -ErrorAction Stop)
        $Dir
    }
    $State.Dir = $Dir
    Copy-Item -LiteralPath $ScriptPath -Destination "$Dir\Windows-Fix-Up.ps1" -ToSession $Session -ErrorAction Stop
    Invoke-Command -Session $Session -ArgumentList $Dir, $Task, $Arguments -ErrorAction Stop -ScriptBlock {
        param($Dir, $Task, $Arguments)
        $Ps = Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $Script = Join-Path $Dir 'Windows-Fix-Up.ps1'
        # cmd.exe: /v:on reads !ERRORLEVEL! when it gets there; /s /c runs what is between the outer quotes as it is.
        $Line = "/v:on /s /c `"`"$Ps`" -NoProfile -ExecutionPolicy Bypass -File `"$Script`" -Unattended -SkipInteractive $Arguments > `"$Dir\output.txt`" 2>&1 & > `"$Dir\exit.txt`" echo !ERRORLEVEL! & del /q `"$Script`" & schtasks.exe /delete /tn `"$Task`" /f`""
        $Action = New-ScheduledTaskAction -Execute (Join-Path $env:windir 'System32\cmd.exe') -Argument $Line -WorkingDirectory $Dir
        $Principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
        $Settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 12) -MultipleInstances IgnoreNew
        [void](Register-ScheduledTask -TaskName $Task -Action $Action -Principal $Principal -Settings $Settings -Force -ErrorAction Stop)
        Start-ScheduledTask -TaskName $Task -ErrorAction Stop
    }
} catch {
    $State.Reason = 'Other'; $State.Message = "$($_.Exception.Message)"
    & $Say "Could not start Windows Fix-Up on ${Name}: $($_.Exception.Message)"
    try { $Session.Runspace.Dispose() } catch { }
    & $End -1
    return
}
& $Say "Started on $Name as SYSTEM, in $Dir. It keeps running there if this window closes."

# What the task printed since $Offset (whole lines; all of it once it has ended), whether it has ended, and how.
$Read = {
    param($Dir, $Task, [long]$Offset)
    $Out = Join-Path $Dir 'output.txt'
    $ExitFile = Join-Path $Dir 'exit.txt'
    $Done = Test-Path -LiteralPath $ExitFile
    $Text = ''; $Next = $Offset
    if (Test-Path -LiteralPath $Out) {
        $Stream = New-Object System.IO.FileStream($Out, 'Open', 'Read', 'ReadWrite, Delete')
        try {
            if ($Stream.Length -gt $Offset) {
                [void]$Stream.Seek($Offset, 'Begin')
                $Bytes = New-Object byte[] ([Math]::Min(1MB, $Stream.Length - $Offset))
                $Count = $Stream.Read($Bytes, 0, $Bytes.Length)
                $Upto = if ($Done -and $Offset + $Count -ge $Stream.Length) { $Count } else { [Array]::LastIndexOf($Bytes, [byte]10, $Count - 1) + 1 }
                if ($Upto -gt 0) {
                    # Console programs and Windows PowerShell write in the OEM code page.
                    $Text = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage).GetString($Bytes, 0, $Upto)
                    $Next = $Offset + $Upto
                }
            }
            $More = $Stream.Length -gt $Next
        } finally { $Stream.Close() }
    } else { $More = $false }
    $Running = "$((Get-ScheduledTask -TaskName $Task -ErrorAction SilentlyContinue).State)" -in 'Running', 'Queued'
    @{ Text = $Text; Offset = $Next; More = $More; Done = $Done; Code = $(if ($Done) { "$(Get-Content -LiteralPath $ExitFile -TotalCount 1)".Trim() } else { '' }); Running = $Running }
}
# Stops the run there: the script and what it started (SFC, DISM...), then the task and the script copy.
$StopThere = {
    param($Dir, $Task)
    foreach ($P in @(Get-CimInstance -ClassName Win32_Process -Filter "Name='cmd.exe' OR Name='powershell.exe'" | Where-Object { "$($_.CommandLine)" -like "*$Dir*" })) {
        & taskkill.exe /PID $P.ProcessId /T /F 2>&1 | Out-Null
    }
    Stop-ScheduledTask -TaskName $Task -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $Task -Confirm:$false -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $Dir 'Windows-Fix-Up.ps1') -Force -ErrorAction SilentlyContinue
}

$Offset = [long]0
$Lost = $null
$Stopped = $false
$Idle = 0
$Code = $null
while ($true) {
    try {
        if ($State.Stop -and -not $Stopped) {
            & $Say "Stopping Windows Fix-Up on $Name..."
            Invoke-Command -Session $Session -ScriptBlock $StopThere -ArgumentList $Dir, $Task -ErrorAction Stop
            $Stopped = $true
        }
        $Now = Invoke-Command -Session $Session -ScriptBlock $Read -ArgumentList $Dir, $Task, $Offset -ErrorAction Stop
        if ($Lost) { & $Say "Connected to $Name again."; $Lost = $null }
        if ($Now.Text) { foreach ($Line in ($Now.Text -replace "`r", '' -replace "`n$", '' -split "`n")) { $Queue.Enqueue($Line) } }
        $Offset = [long]$Now.Offset
        if ($Now.More) { continue }
        if ($Now.Done) { $Code = 0; [void][int]::TryParse("$($Now.Code)", [ref]$Code); break }
        if ($Stopped) { $Code = -1; break }
        # Not running and no exit code: it was ended there (a restart, or someone stopped it). Twice, to be sure.
        if (-not $Now.Running) { if (++$Idle -ge 3) { & $Say "Windows Fix-Up stopped running on $Name before it finished."; $Code = -1; break } } else { $Idle = 0 }
    } catch {
        if (-not $Lost) { $Lost = [Diagnostics.Stopwatch]::StartNew(); & $Say "Lost the connection to $Name. The repairs keep running there; connecting again..." }
        if ($Lost.Elapsed.TotalMinutes -ge 30) {
            $State.Reason = 'Lost'; $State.Message = "$($_.Exception.Message)"
            & $Say "Could not connect to $Name again for 30 minutes. The repairs may still be running there; the log is in $Dir."
            $Code = -1
            break
        }
        Start-Sleep -Seconds 10
        $Again = Open-FixUpSession $Open
        if ($Again.Session) { try { $Session.Runspace.Dispose() } catch { }; $Session = $Again.Session }
        continue
    }
    Start-Sleep -Milliseconds 1000
}
# The log file, copied here: the repairs' own log (the transcript), named after the computer.
if (-not $Lost) {
    try {
        $Log = Invoke-Command -Session $Session -ArgumentList $Dir -ErrorAction Stop -ScriptBlock { param($Dir) @(Get-ChildItem -LiteralPath $Dir -Filter 'Windows-Fix-Up_*.log' -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.FullName })[-1] }
        if ($Log) {
            [void](New-Item -ItemType Directory -Path $LogDir -Force -ErrorAction Stop)
            $Here = Join-Path $LogDir "$($Name -replace '[^\w.-]', '_')_$(Split-Path $Log -Leaf)"
            Copy-Item -FromSession $Session -LiteralPath $Log -Destination $Here -ErrorAction Stop
            $State.LogCopy = $Here
        }
    } catch { & $Say "The log could not be copied here: $($_.Exception.Message). It is on $Name in $Dir." }
}
try { $Session.Runspace.Dispose() } catch { }
& $End $Code
'@

#region ======================= Shared by the GUI and the console view =======================
# --- How long the memory test takes ---
# Windows Memory Diagnostic's standard test (two passes) takes roughly 1.5 to 3.5 minutes per GB of memory: about 10 to
# 30 minutes with 8 GB, 1.5 to 3.5 hours with 64 GB. Get-InstalledMemory: this computer's memory in bytes (free to ask
# in PowerShell 7; Windows PowerShell asks WMI), 0 when unknown.
function Get-InstalledMemory {
    try { $Bytes = [double][GC]::GetGCMemoryInfo().TotalAvailableMemoryBytes; if ($Bytes -gt 0) { return $Bytes } } catch { }
    try { return [double](Get-CimInstance -ClassName Win32_ComputerSystem -Property TotalPhysicalMemory -ErrorAction Stop).TotalPhysicalMemory } catch { return [double]0 }
}
function Get-MemoryTestTime([double]$Bytes) {
    if ($Bytes -le 0) { return '' }
    $Gb = [Math]::Max(1, [Math]::Round($Bytes / 1GB))
    $Low = $Gb * 1.5; $High = $Gb * 3.5
    if ($High -lt 90) { return 'about {0} to {1} minutes' -f [Math]::Max(5, [Math]::Round($Low / 5) * 5), [Math]::Max(10, [Math]::Round($High / 5) * 5) }
    $Hours = { param($Minutes) $H = [Math]::Max(0.5, [Math]::Round($Minutes / 30) / 2); if ($H -eq [Math]::Floor($H)) { '{0:0}' -f $H } else { '{0:0.0}' -f $H } }
    return "about $(& $Hours $Low) to $(& $Hours $High) hours"
}
# The option's caution: for this computer, or for another one ($Bytes from its probe).
function Get-MemoryTestCaution([double]$Bytes) {
    $Time = Get-MemoryTestTime $Bytes
    if (-not $Time) { return 'The next restart takes longer while the memory is tested (the more memory, the longer). Let it finish.' }
    return "The next restart takes $Time longer: the computer has $([Math]::Round($Bytes / 1GB)) GB of memory to test. Let it finish; nobody needs to be there."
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
                               Detail = 'Stops and disables the background extras from HP, Dell, ASUS, Lenovo and Acer: telemetry, support and diagnostic agents, and app-delivery helpers. Services that run the keys, sound, battery, fans, docks, printing and other hardware are left on.'
                               Caution = 'The maker''s support app (such as SupportAssist or the HP Support Assistant) may stop working or stop finding updates. The summary lists what was disabled, to turn back on in Services.' }
    ResetIconCache        = @{ Group = 'Cleanup and performance'; Label = 'Rebuild the icon and thumbnail cache'
                               Detail = 'Fixes blank, wrong or blurry icons and thumbnails in File Explorer, the desktop and the Start menu.'
                               Caution = 'Open File Explorer windows close and the taskbar disappears for a few seconds.' }
    InstallWindowsUpdates = @{ Group = 'Updates'; Label = 'Install all Windows Updates'
                               Detail = 'Downloads and installs every available update from Microsoft Update.' }
    ResetWindowsUpdate    = @{ Group = 'Updates'; Label = 'Reset Windows Update'
                               Detail = 'Resets the Windows Update components. Use this when updates fail or get stuck.' }
    UpdateAllWinGet       = @{ Group = 'Updates'; Label = 'Update installed apps'
                               Detail = 'Silently upgrades every app that the Windows Package Manager (winget) can update.' }
    # NotRemote: not offered for another computer (it would cut off the connection to it).
    ResetNetwork          = @{ Group = 'Network'; Label = 'Reset network settings'; NotRemote = $true
                               Detail = 'Resets Winsock and TCP/IP, flushes DNS and renews the IP address. Try this for internet problems.'
                               Caution = 'The internet connection drops for a moment.' }
    CleanupNetworking     = @{ Group = 'Network'; Label = 'Remove and reinstall all network adapters'; NotRemote = $true
                               Detail = 'Deep network cleanup (netcfg -d). Windows reinstalls the adapters when it restarts.'
                               Caution = 'Forces a restart. Static IPs, VPN adapters and custom network settings are lost.' }
    DisableHibernation    = @{ Group = 'Power'; Label = 'Turn off hibernation and Fast Startup'
                               Detail = 'Makes shutdowns real shutdowns (fixes many driver glitches) and frees the space used by hiberfil.sys.'
                               Caution = 'Laptops will no longer be able to hibernate.' }
    ScheduleDiskCheck     = @{ Group = 'Cleanup and performance'; Label = 'Always check the disk for errors at the next restart'
                               Detail = 'Schedules CHKDSK for the Windows drive: a file system check on an SSD, plus a scan for bad sectors on a hard drive. It runs while Windows starts. Without this, it is scheduled only when Windows has recorded signs of damage.'
                               Caution = 'The next restart takes longer: minutes on an SSD, an hour or more on a large hard drive. Let it finish.' }
    ResetWMI              = @{ Group = 'Advanced'; Label = 'Force a WMI rebuild'
                               Detail = 'Rebuilds the WMI repository from scratch instead of only repairing it when it is broken.'
                               Caution = 'Only needed for deep WMI corruption.' }
    ResetGroupPolicy      = @{ Group = 'Advanced'; Label = 'Reset local Group Policy'
                               Detail = 'Clears policies set on this computer (often left by "tweak" tools or old jobs and schools) that block updates, the Store or settings, clears the policy cache and refreshes policy. A backup copy is kept.'
                               Caution = 'Settings made with the Local Group Policy Editor are removed. Work or school computers download their organization''s policies again.' }
    ResetProxyAndHosts    = @{ Group = 'Network'; Label = 'Reset proxy settings and the hosts file'
                               Detail = 'Removes proxy settings and hosts-file entries left by adware, "privacy" tweaks or an old job, which block websites, Windows Update or the Store. A backup of the hosts file is kept.'
                               Caution = 'A proxy that a work or school network needs must be set again, and custom hosts entries are removed.' }
    # Offered only on a computer that has what they fix (OnlyIf, see Test-OrgComponent).
    RepairConfigMgrClient = @{ Group = 'Organization'; Label = 'Repair Software Center (Configuration Manager client)'; OnlyIf = 'ConfigMgr'
                               Detail = 'For computers managed with Configuration Manager (SCCM or MECM). Turns back on and starts the services the client needs, clears downloads that are stuck and content cached more than 30 days ago, restarts the client and asks for new policy, apps and updates. If its data is damaged or it will not start, starts the client''s own repair.'
                               Caution = 'Software Center closes while the client restarts. The client''s own repair, when needed, runs on in the background for 10 to 30 minutes.' }
    RepairIntuneCheckIn   = @{ Group = 'Organization'; Label = 'Fix Intune check-in'; OnlyIf = 'Intune'
                               Detail = 'For computers enrolled in Microsoft Intune. Turns back on the services and check-in tasks Intune needs (often turned off by "debloat" tools), sets the clock right, restarts the Intune Management Extension and starts a sync. Nothing is enrolled, removed or reset.'
                               Caution = 'Apps and settings assigned to this computer may install or change right after the sync.' }
    RepairFileAssociations = @{ Group = 'Security'; Label = 'Fix programs, scripts and shortcuts that don''t open'
                               Detail = 'Puts back how Windows opens programs (.exe), scripts (.bat, .cmd) and shortcuts (.lnk) when malware or a wrong "Open with" choice changed it. Only settings that differ from Windows'' own are changed, and they are saved first: the backup puts them back with a double-click. When nothing is wrong, nothing is changed.'
                               Caution = 'A program that changed these on purpose (rare) stops doing so until it is set up again.' }
    RunDefenderScan       = @{ Group = 'Security'; Label = 'Scan for malware (quick scan)'
                               Detail = 'Runs a Microsoft Defender quick scan of the places malware usually hides, and lists anything it finds.'
                               Caution = 'Adds 5 to 15 minutes.' }
    ScheduleMemoryTest    = @{ Group = 'Advanced'; Label = 'Test the memory at the next restart'
                               Detail = 'Schedules Windows Memory Diagnostic. Use this when the computer has blue screens or random crashes: faulty memory causes both.'
                               Caution = (Get-MemoryTestCaution (Get-InstalledMemory)) }
    # Not part of "Select all" or -All (NotInAll): it changes the disk's partitions.
    RebuildRecoveryPartition = @{ Group = 'Advanced'; Label = 'Rebuild the recovery partition'; NotInAll = $true
                               Detail = 'If the recovery partition was deleted, creates a new one at the very end of the disk and puts the Windows Recovery Environment on it ("Reset this PC" and startup repair need it). The space comes from free space at the end of the disk, or from the end of the last partition there; never from the middle of the disk. If its files are gone too, they are taken from Windows installation media for this version (a USB drive, DVD, or an ISO file in Downloads).'
                               Caution = 'Changes the disk''s partitions, which a restore point cannot undo: back up first. The last partition on the disk gets about 1 GB smaller.' }
    ClearBrowserCache     = @{ Group = 'Browsers'; Label = 'Clear browser cache'
                               Detail = 'Clears the saved copies of websites in Edge, Chrome, Firefox, Brave, Opera and Vivaldi, for every account on this computer. Fixes pages that load wrong or look broken, and frees space. Sign-ins, history, bookmarks and passwords stay.'
                               Caution = 'Open browsers are closed, the way Windows closes them for a restart. Your tabs are kept: if they don''t come back when you reopen the browser, press Ctrl+Shift+T or find them in its History. Websites load a little slower the first time.' }
    # Not part of "Select all" or -All (NotInAll): it erases things people may want to keep.
    ClearBrowserHistory   = @{ Group = 'Browsers'; Label = 'Clear browser history and autofill'; NotInAll = $true
                               Detail = 'Deletes browsing and download history, form entries and saved addresses in the same browsers, for every account on this computer. Bookmarks, passwords, payment cards and sign-ins stay.'
                               Caution = 'History and autofill cannot be brought back. Open browsers are closed, and a browser that syncs may bring history back from the cloud.' }
    RestorePowerPlans     = @{ Group = 'Power'; Label = 'Restore the default power plans'
                               Detail = 'Brings back Windows'' own power plans. Fixes missing plans and broken sleep, screen-off or battery settings.'
                               Caution = 'Custom power plans, and plans added by the computer maker, are removed.' }
}
$GroupOrder = @('Cleanup and performance', 'Updates', 'Network', 'Browsers', 'Security', 'Power', 'Organization', 'Advanced', 'Other')
$RecommendedOptions = @('RunDiskCleanup', 'RunDiskOptimization', 'InstallWindowsUpdates', 'UpdateAllWinGet')
# The restore point setting (-SkipRestorePoint) has its own toggle in the GUI and the console menu.
$RestorePointLabel = 'Create a restore point first'
$RestorePointDetail = 'So System Restore can undo the repairs if something goes wrong. Turns System Protection on if it is off and there is room.'
$RestorePointCaution = 'Without one, System Restore cannot undo a repair that causes a problem.'

# Patterns for the lines the repairs print.
$SummaryPattern = '^\[Summary\] (OK|Note|Warning|Problem): (.+)$'
$StepPattern ='^\[\d{2}/\d{2}/\d{4}\|\d{2}:\d{2}:\d{2}\]\s+(.+)$'
$DismProgressPattern = '^\s*\[[=\s]*(\d{1,3}(?:\.\d+)?)%[=\s]*\]\s*$'
$SfcProgressPattern = 'Verification\s+(\d{1,3})%\s+complete'
# The line the repairs print when a step ends (see Invoke-Task).
$StepEndPattern = '^\s*\[detail\] Step ".*" took '

# Reads a process's output on a background thread into a queue, line by line (for the GUI and the console view).
$ReaderScript = {
    param($Reader, $Queue)
    try {
        while ($null -ne ($Line = $Reader.ReadLine())) { $Queue.Enqueue($Line) }
    } catch { }
}

function Start-Reader($Stream, $Queue) {
    $Runspace = [runspacefactory]::CreateRunspace()
    $Runspace.Open()
    $Shell = [powershell]::Create()
    $Shell.Runspace = $Runspace
    [void]$Shell.AddScript($ReaderScript).AddArgument($Stream).AddArgument($Queue)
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
            Line    = $Call.Extent.StartLineNumber # What -OnlySteps knows the step by
        }
    }
    return $Planned
}
#endregion
# -ComputerName: another computer. This computer's own name (or localhost) means this one.
if ($ComputerName -and $ComputerName.Trim() -notin '.', 'localhost', '127.0.0.1', '::1', $env:COMPUTERNAME) {
    $ComputerName = $ComputerName.Trim()
    # A computer name, a full DNS name or an IP address: it goes on the command line of the copy with administrator rights.
    if ($ComputerName -notmatch '^[A-Za-z0-9][A-Za-z0-9._:-]{0,252}$') {
        Write-Host "Not a computer name: $ComputerName" -ForegroundColor Red
        exit 1
    }
} else { $ComputerName = '' }
# No switches (other than -UseWindowsPowerShell, -Details, -ComputerName and -Credential): open the GUI. Any other switch: run the repairs in the console.
$GuiMode = @($PSBoundParameters.Keys | Where-Object { $_ -notin 'UseWindowsPowerShell', 'DetailsOnly', 'ComputerName', 'Credential' }).Count -eq 0
if ($ComputerName -and $Cli) {
    Write-Host '-ComputerName does not work with -Cli: give the repair switches (or -All) on the command line instead, or leave both out to choose in the window.' -ForegroundColor Red
    exit 1
}

if ($GuiMode) {
#region ================================ GUI ================================
# Shows the optional fixes as switches, then runs this same file with those switches in a
# background process and streams its output into a live log window. Always ends with exit.
$CurrentExe = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$IsCore = $IsPwsh

# Returns the PowerShell to run in: PowerShell 7 or newer if installed in Program Files, otherwise Windows
# PowerShell 5.1. PATH is not searched: the chosen PowerShell gets administrator rights, and PATH can name folders
# the user can write to (the Store's pwsh.exe alias, for one, is in %LOCALAPPDATA%).
function Get-PreferredPowerShell {
    if ($UseWindowsPowerShell) { return $WinPowerShellExe }
    $Candidates = @()
    foreach ($Root in @($env:ProgramFiles, ${env:ProgramW6432})) {
        if ($Root) { $Candidates += Join-Path $Root 'PowerShell\7\pwsh.exe' }
    }
    foreach ($Path in $Candidates) {
        if (-not (Test-Path -LiteralPath $Path)) { continue }
        try { if ((Get-Item -LiteralPath $Path).VersionInfo.FileMajorPart -ge 7) { return $Path } } catch { }
    }
    return $WinPowerShellExe
}

# "conhost --headless" (Windows 10 1809 and later) runs a console program with no window at all. Started directly,
# PowerShell's window flashes before -WindowStyle Hidden takes effect, and Windows Terminal (the default terminal on
# Windows 11) ignores it, leaving a window open. Returns conhost's path, or $null.
# Used only for starts that need no permission prompt: malware uses "conhost --headless" to hide PowerShell, so
# security software may watch for it, and the prompt should name PowerShell, the program that really gets the rights.
# The elevated copy starts with -WindowStyle Hidden; its console window may flash briefly.
function Get-HeadlessHost {
    $Conhost = Join-Path $env:windir 'System32\conhost.exe'
    $Build = 0
    [void][int]::TryParse("$((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue).CurrentBuildNumber)", [ref]$Build)
    if ($Build -ge 17763 -and (Test-Path -LiteralPath $Conhost)) { return $Conhost }
    return $null
}

function Start-Relaunch {
    param([string]$Exe, [switch]$Elevate, [switch]$ForceWindowsPowerShell)
    $RelaunchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$PSCommandPath`"")
    if ($UseWindowsPowerShell -or $ForceWindowsPowerShell) { $RelaunchArgs += '-UseWindowsPowerShell' }
    if ($DetailsOnly) { $RelaunchArgs += '-Details' }
    if ($ComputerName) { $RelaunchArgs += '-ComputerName', $ComputerName } # (checked to be a plain name above)
    $StartArgs = @{ FilePath = $Exe; ArgumentList = $RelaunchArgs; WindowStyle = 'Hidden'; ErrorAction = 'Stop' }
    $Headless = if (-not $Elevate) { Get-HeadlessHost }
    if ($Headless) { $StartArgs.FilePath = $Headless; $StartArgs.ArgumentList = @('--headless', "`"$Exe`"") + $RelaunchArgs }
    if ($Elevate) { $StartArgs.Verb = 'RunAs' }
    return (Start-Process @StartArgs -PassThru)
}

$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# --- Load WPF. If a PowerShell 7 install cannot, fall back to Windows PowerShell 5.1 ---
try {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase -ErrorAction Stop
} catch {
    if ($IsCore -and $PSCommandPath -and (Test-Path -LiteralPath $WinPowerShellExe)) {
        try { [void](Start-Relaunch -Exe $WinPowerShellExe -Elevate:(-not $IsAdmin) -ForceWindowsPowerShell) } catch { }
    }
    exit 1
}

# --- Light and dark theme ---
# The windows follow Windows' own app color setting (Settings > Personalization > Colors > "Choose your app mode")
# unless the theme button in the header says otherwise; that choice is kept in %LOCALAPPDATA%\Windows-Fix-Up\theme.txt.
# Colors are written as their light values, in the XAML and in New-Brush, and $ThemePalette gives each one a dark value.
# Convert-ThemeXaml points the XAML at a resource ("Theme<light value>") that Set-Theme replaces, and WPF redraws
# whatever uses it. Colors set in code come from New-Brush, which hands out one shared brush per color that Set-Theme
# recolors in place. (Two sets, because WPF freezes a brush that a style uses, and a frozen brush cannot change.)
# The header, the log box and the holiday colors look the same in both themes, so they are not in the table.
$ThemePalette = [ordered]@{
    # Key (the light color) = light, dark
    'F1F4F8' = 'F1F4F8', '1B1D21'   # window background
    'FFFFFF' = 'FFFFFF', '26292E'   # cards, buttons, switch track
    'E1E5EB' = 'E1E5EB', '383C43'   # card borders
    'C9CED6' = 'C9CED6', '4A4F57'   # button borders, scroll bars
    'D0D7DE' = 'D0D7DE', '42474E'   # permission window border
    'F3F6FA' = 'F3F6FA', '30343A'   # row under the mouse
    'E8F1FB' = 'E8F1FB', '1E3550'   # blue tint: focused or selected row, status icon
    'F2F7FD' = 'F2F7FD', '1F2836'   # lighter blue tint: an optional fix that is switched on
    'E5E7EB' = 'E5E7EB', '3A3E45'   # progress bar track
    'EEF0F3' = 'EEF0F3', '30333A'
    'F1F2F4' = 'F1F2F4', '2C2F34'
    'F3FAF3' = 'F3FAF3', '1E2A21'   # green tint (finished)
    'E7F4E7' = 'E7F4E7', '1F3A24'
    'FFFCF5' = 'FFFCF5', '2C2820'   # amber tint
    'FEF0C7' = 'FEF0C7', '4A3A14'
    'FFF8F7' = 'FFF8F7', '2E2122'   # red tint
    'FEF3F2' = 'FEF3F2', '3A2121'
    'FEE4E2' = 'FEE4E2', '4A2626'
    'FECDCA' = 'FECDCA', '6B2F2F'
    '111827' = '111827', 'F2F3F5'   # text, darkest first
    '1F2328' = '1F2328', 'E6E8EB'
    '374151' = '374151', 'D0D4DA'
    '3D444D' = '3D444D', 'C5CAD1'
    '4B5563' = '4B5563', 'B3B9C2'
    '5F6670' = '5F6670', 'A3A9B2'
    '6B7280' = '6B7280', '9CA3AD'
    '8A9099' = '8A9099', '858B94'
    '9CA3AF' = '9CA3AF', '7E858F'
    'B0B6BE' = 'B0B6BE', '6A7079'
    '0067C0' = '0067C0', '5AAEF0'   # blue text, links and icons
    'AccentFill' = '0067C0', '2A7BC6'   # blue behind white text: the Start button, a switch that is on
    '005A9E' = '005A9E', '2A7BC6'
    '107C10' = '107C10', '6CCB5F'   # green
    'B54708' = 'B54708', 'F2B25C'   # amber
    'B42318' = 'B42318', 'FF8B80'   # red
    '6E3FC4' = '6E3FC4', 'B69CF2'   # purple (the timeline's programs)
    'F1EBFB' = 'F1EBFB', '2B2338'
    'B4236C' = 'B4236C', 'F28DB8'   # magenta (the timeline's sign-ins and locks)
    'FCE7F3' = 'FCE7F3', '3A2230'
    '4F46E5' = '4F46E5', 'A5B4FC'   # indigo (the timeline's network)
    'EEF2FF' = 'EEF2FF', '262A40'
    '0E7490' = '0E7490', '5FC9DE'   # teal (the timeline's drivers)
    'E6F4F7' = 'E6F4F7', '1B2E33'
}
$BrushConverter = New-Object System.Windows.Media.BrushConverter
$script:ThemeBrushes = @{}   # for code (New-Brush)
$ThemeResources = New-Object System.Windows.ResourceDictionary   # for the XAML; each window gets it (New-ThemedWindow)
foreach ($Key in $ThemePalette.Keys) { $script:ThemeBrushes[$Key] = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Colors]::Black) }

# A color written in the XAML or in code: the shared theme brush for it, if it has one.
function New-Brush([string]$Color) {
    $Key = $Color.TrimStart('#').ToUpperInvariant()
    if ($script:ThemeBrushes.ContainsKey($Key)) { return $script:ThemeBrushes[$Key] }
    return $BrushConverter.ConvertFromString($Color)
}

# Points every themed color in a XAML document at its shared brush (in place).
function Convert-ThemeXaml([xml]$Doc) {
    foreach ($Attr in @($Doc.SelectNodes('//@*'))) {
        if (@('Background', 'Foreground', 'BorderBrush', 'Fill', 'Stroke', 'Value') -notcontains $Attr.LocalName) { continue }
        if ($Attr.Value -match '^#([0-9A-Fa-f]{6})$' -and $script:ThemeBrushes.ContainsKey($Matches[1].ToUpperInvariant())) {
            $Attr.Value = "{DynamicResource Theme$($Matches[1].ToUpperInvariant())}"
        }
    }
}

# The styles every window shares (buttons, cards, switches, scroll bars, list rows), as application resources.
[xml]$SharedStylesXaml = @'
<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
                    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">
  <!-- Headings: Bahnschrift (Windows 10 1709 and later), else Segoe UI. Body text is Segoe UI Variable, else Segoe UI. -->
  <FontFamily x:Key="HeadingFont">Bahnschrift, Segoe UI</FontFamily>
  <Style TargetType="Button">
    <Setter Property="Padding" Value="16,8"/>
    <Setter Property="Margin" Value="8,0,0,0"/>
    <Setter Property="MinWidth" Value="96"/>
    <Setter Property="Background" Value="#FFFFFF"/>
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
  <!-- A search box: a magnifier, a grey hint (its Tag) while it is empty, a blue border while typing in it. -->
  <Style x:Key="SearchBox" TargetType="TextBox">
    <Setter Property="Background" Value="#FFFFFF"/>
    <Setter Property="Foreground" Value="#1F2328"/>
    <Setter Property="BorderBrush" Value="#C9CED6"/>
    <Setter Property="CaretBrush" Value="#1F2328"/>
    <Setter Property="VerticalContentAlignment" Value="Center"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="TextBox">
          <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                  BorderThickness="1" CornerRadius="6" Padding="8,5">
            <DockPanel>
              <TextBlock DockPanel.Dock="Left" Text="&#xE721;" FontFamily="Segoe MDL2 Assets" FontSize="12" Foreground="#6B7280"
                         VerticalAlignment="Center" Margin="0,0,7,0"/>
              <Grid>
                <TextBlock x:Name="Hint" Text="{TemplateBinding Tag}" Foreground="#8A9099" VerticalAlignment="Center"
                           IsHitTestVisible="False" Visibility="Collapsed" TextTrimming="CharacterEllipsis"/>
                <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center"/>
              </Grid>
            </DockPanel>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="Text" Value=""><Setter TargetName="Hint" Property="Visibility" Value="Visible"/></Trigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="{DynamicResource ThemeAccentFill}"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
    <Setter Property="Background" Value="{DynamicResource ThemeAccentFill}"/>
    <Setter Property="Foreground" Value="White"/>
    <Setter Property="BorderBrush" Value="#005A9E"/>
    <Setter Property="FontWeight" Value="SemiBold"/>
    <Setter Property="FontSize" Value="14"/>
    <Setter Property="Padding" Value="24,9"/>
  </Style>
  <!-- A round see-through button on the blue header (the theme button) -->
  <Style x:Key="HeaderButton" TargetType="Button">
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Width" Value="28"/>
    <Setter Property="Height" Value="28"/>
    <Setter Property="Foreground" Value="White"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="Bd" CornerRadius="14" Background="#26FFFFFF">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#4DFFFFFF"/></Trigger>
            <Trigger Property="IsPressed" Value="True"><Setter TargetName="Bd" Property="Background" Value="#66FFFFFF"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <!-- Right-click menus: Windows' own menu draws a light icon column down the left, which shows as a white box in
       dark mode. This one is a plain rounded box. A menu lives in its own window, so the code that makes one gives it
       the theme brushes (see Add-DetailRow). -->
  <Style TargetType="ContextMenu">
    <Setter Property="Background" Value="#FFFFFF"/>
    <Setter Property="BorderBrush" Value="#C9CED6"/>
    <Setter Property="Foreground" Value="#1F2328"/>
    <Setter Property="HasDropShadow" Value="True"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="ContextMenu">
          <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="6" Padding="4">
            <StackPanel IsItemsHost="True" KeyboardNavigation.DirectionalNavigation="Cycle"/>
          </Border>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <Style TargetType="MenuItem">
    <Setter Property="Foreground" Value="#1F2328"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="MenuItem">
          <Border x:Name="Bd" Background="Transparent" CornerRadius="4" Padding="10,5,18,5">
            <ContentPresenter ContentSource="Header" RecognizesAccessKey="False"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Bd" Property="Background" Value="#E8F1FB"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <Style x:Key="MenuLine" TargetType="Separator">
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Separator">
          <Border Height="1" Margin="6,4,6,4" Background="#E1E5EB"/>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <Style x:Key="CopyIcon" TargetType="Button">
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Width" Value="24"/>
    <Setter Property="Height" Value="20"/>
    <Setter Property="Foreground" Value="#5F6670"/>
    <Setter Property="Focusable" Value="False"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="Button">
          <Border x:Name="Bd" CornerRadius="4" Background="Transparent">
            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#E1E5EB"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <Style x:Key="Card" TargetType="Border">
    <Setter Property="Background" Value="#FFFFFF"/>
    <Setter Property="BorderBrush" Value="#E1E5EB"/>
    <Setter Property="BorderThickness" Value="1"/>
    <Setter Property="CornerRadius" Value="10"/>
    <Setter Property="Padding" Value="18,14"/>
  </Style>
  <!-- A checkbox drawn as a row with an on/off switch on the right -->
  <Style x:Key="Toggle" TargetType="CheckBox">
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Foreground" Value="#1F2328"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Border x:Name="Row" Background="Transparent" CornerRadius="8" Padding="10,8">
            <DockPanel>
              <Grid DockPanel.Dock="Right" Width="40" Height="20" Margin="14,1,0,0" VerticalAlignment="Top">
                <Border x:Name="Track" CornerRadius="10" Background="#FFFFFF" BorderBrush="#8A9099" BorderThickness="1"/>
                <Ellipse x:Name="Knob" Width="12" Height="12" Fill="#5F6670" HorizontalAlignment="Left" Margin="4,0,0,0"/>
              </Grid>
              <ContentPresenter VerticalAlignment="Center"/>
            </DockPanel>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Row" Property="Background" Value="#F3F6FA"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="Track" Property="Background" Value="{DynamicResource ThemeAccentFill}"/>
              <Setter TargetName="Track" Property="BorderBrush" Value="{DynamicResource ThemeAccentFill}"/>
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
  <!-- An optional fix on the first page: a Toggle that is tinted, with a blue bar at its left, while switched on. -->
  <Style x:Key="OptionToggle" TargetType="CheckBox">
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Foreground" Value="#1F2328"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="CheckBox">
          <Border x:Name="Row" Background="Transparent" CornerRadius="8">
            <Grid>
              <Rectangle x:Name="Bar" Width="3" RadiusX="1.5" RadiusY="1.5" Fill="{DynamicResource ThemeAccentFill}" HorizontalAlignment="Left" Margin="0,10" Visibility="Collapsed"/>
              <DockPanel Margin="12,9,10,9">
                <Grid DockPanel.Dock="Right" Width="40" Height="20" Margin="14,1,0,0" VerticalAlignment="Top">
                  <Border x:Name="Track" CornerRadius="10" Background="#FFFFFF" BorderBrush="#8A9099" BorderThickness="1"/>
                  <Ellipse x:Name="Knob" Width="12" Height="12" Fill="#5F6670" HorizontalAlignment="Left" Margin="4,0,0,0"/>
                </Grid>
                <ContentPresenter VerticalAlignment="Center"/>
              </DockPanel>
            </Grid>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Row" Property="Background" Value="#F3F6FA"/></Trigger>
            <Trigger Property="IsChecked" Value="True">
              <Setter TargetName="Row" Property="Background" Value="#F2F7FD"/>
              <Setter TargetName="Bar" Property="Visibility" Value="Visible"/>
              <Setter TargetName="Track" Property="Background" Value="{DynamicResource ThemeAccentFill}"/>
              <Setter TargetName="Track" Property="BorderBrush" Value="{DynamicResource ThemeAccentFill}"/>
              <Setter TargetName="Knob" Property="Fill" Value="White"/>
              <Setter TargetName="Knob" Property="HorizontalAlignment" Value="Right"/>
              <Setter TargetName="Knob" Property="Margin" Value="0,0,4,0"/>
            </Trigger>
            <MultiTrigger>
              <MultiTrigger.Conditions><Condition Property="IsChecked" Value="True"/><Condition Property="IsMouseOver" Value="True"/></MultiTrigger.Conditions>
              <Setter TargetName="Row" Property="Background" Value="#E8F1FB"/>
            </MultiTrigger>
            <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Row" Property="Background" Value="#E8F1FB"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Row" Property="Opacity" Value="0.6"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <!-- Rows in a list (Previous runs): a tint under the mouse and when selected, readable in both themes -->
  <Style TargetType="ListBoxItem">
    <Setter Property="Foreground" Value="#1F2328"/>
    <Setter Property="Cursor" Value="Hand"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="ListBoxItem">
          <Border x:Name="Bd" Background="Transparent" CornerRadius="6" Margin="0,1" Padding="{TemplateBinding Padding}">
            <ContentPresenter/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#F3F6FA"/></Trigger>
            <Trigger Property="IsSelected" Value="True"><Setter TargetName="Bd" Property="Background" Value="#E8F1FB"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
  </Style>
  <!-- Slim scroll bars: Windows' own are light gray even in a dark window -->
  <ControlTemplate x:Key="ScrollThumb" TargetType="Thumb">
    <Border x:Name="ThumbBd" CornerRadius="3" Background="#C9CED6" Margin="2"/>
    <ControlTemplate.Triggers>
      <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="ThumbBd" Property="Background" Value="#8A9099"/></Trigger>
      <Trigger Property="IsDragging" Value="True"><Setter TargetName="ThumbBd" Property="Background" Value="#8A9099"/></Trigger>
    </ControlTemplate.Triggers>
  </ControlTemplate>
  <Style TargetType="ScrollBar">
    <Setter Property="Width" Value="10"/>
    <Setter Property="MinWidth" Value="10"/>
    <Setter Property="Template">
      <Setter.Value>
        <ControlTemplate TargetType="ScrollBar">
          <Track x:Name="PART_Track" IsDirectionReversed="True">
            <Track.Thumb><Thumb Template="{StaticResource ScrollThumb}"/></Track.Thumb>
          </Track>
        </ControlTemplate>
      </Setter.Value>
    </Setter>
    <Style.Triggers>
      <Trigger Property="Orientation" Value="Horizontal">
        <Setter Property="Width" Value="Auto"/>
        <Setter Property="MinWidth" Value="0"/>
        <Setter Property="Height" Value="10"/>
        <Setter Property="MinHeight" Value="10"/>
        <Setter Property="Template">
          <Setter.Value>
            <ControlTemplate TargetType="ScrollBar">
              <Track x:Name="PART_Track">
                <Track.Thumb><Thumb Template="{StaticResource ScrollThumb}"/></Track.Thumb>
              </Track>
            </ControlTemplate>
          </Setter.Value>
        </Setter>
      </Trigger>
    </Style.Triggers>
  </Style>
</ResourceDictionary>
'@
Convert-ThemeXaml $SharedStylesXaml
# The shared styles are application resources, which reach every window. The theme brushes are not: Windows freezes
# brushes kept there, so they could not change color. New-ThemedWindow gives each window the theme brushes instead.
if (-not [System.Windows.Application]::Current) { [void](New-Object System.Windows.Application) }
[System.Windows.Application]::Current.ShutdownMode = 'OnExplicitShutdown'
[System.Windows.Application]::Current.Resources.MergedDictionaries.Add([Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $SharedStylesXaml)))

# Dark title bars (Windows 10 1809 and later; ignored before). The type is compiled only when first needed.
function Set-TitleBarTheme($Win) {
    $Dark = $script:Theme -eq 'Dark'
    if (-not $Dark -and -not ('FixUp.TitleBar' -as [type])) { return }
    try {
        if (-not ('FixUp.TitleBar' -as [type])) {
            Add-Type -Namespace FixUp -Name TitleBar -MemberDefinition '[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);'
        }
        $Handle = (New-Object System.Windows.Interop.WindowInteropHelper $Win).Handle
        if ($Handle -eq [IntPtr]::Zero) { return }
        $Value = [int]$Dark
        # 20 = DWMWA_USE_IMMERSIVE_DARK_MODE; Windows 10 before 20H1 used 19.
        if ([FixUp.TitleBar]::DwmSetWindowAttribute($Handle, 20, [ref]$Value, 4) -ne 0) { [void][FixUp.TitleBar]::DwmSetWindowAttribute($Handle, 19, [ref]$Value, 4) }
    } catch { }
}

function Get-SystemTheme {
    $AppsLight = (Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction SilentlyContinue).AppsUseLightTheme
    if ($AppsLight -eq 0) { return 'Dark' }
    return 'Light'
}

function Set-Theme([string]$Name) {
    $script:Theme = $Name
    $Column = if ($Name -eq 'Dark') { 1 } else { 0 }
    foreach ($Key in $ThemePalette.Keys) {
        $Color = [System.Windows.Media.ColorConverter]::ConvertFromString("#$($ThemePalette[$Key][$Column])")
        # ::new, not New-Object: a ResourceDictionary would keep New-Object's PowerShell wrapper, which WPF rejects.
        $ThemeResources["Theme$Key"] = [System.Windows.Media.SolidColorBrush]::new($Color)
        if (-not $script:ThemeBrushes[$Key].IsFrozen) { $script:ThemeBrushes[$Key].Color = $Color }
    }
    foreach ($Win in [System.Windows.Application]::Current.Windows) { Set-TitleBarTheme $Win }
}

# 'System' (follow Windows), 'Light' or 'Dark'.
$ThemeFile = Join-Path $env:LOCALAPPDATA 'Windows-Fix-Up\theme.txt'
$script:ThemeChoice = 'System'
try {
    $Saved = "$(Get-Content -LiteralPath $ThemeFile -TotalCount 1 -ErrorAction Stop)".Trim()
    if (@('Light', 'Dark') -contains $Saved) { $script:ThemeChoice = $Saved }
} catch { }
function Get-ChosenTheme { if ($script:ThemeChoice -eq 'System') { return Get-SystemTheme } else { return $script:ThemeChoice } }
Set-Theme (Get-ChosenTheme)

# Keeps a window on the screen. On a small screen (a 1366 x 768 laptop at 125% scaling leaves about 1090 x 570 for
# windows) the window, and the smallest size it can be dragged to, are made to fit the work area: the screen without
# the taskbar. A window that sizes itself to its content gets a cap instead.
function Set-WindowFit($Win) {
    $Area = [System.Windows.SystemParameters]::WorkArea
    $MaxWidth = [Math]::Max([double]320, $Area.Width - 16)
    $MaxHeight = [Math]::Max([double]240, $Area.Height - 16)
    if ($Win.MinWidth -gt $MaxWidth) { $Win.MinWidth = $MaxWidth }
    if ($Win.MinHeight -gt $MaxHeight) { $Win.MinHeight = $MaxHeight }
    if (-not [double]::IsNaN($Win.Width) -and $Win.Width -gt $MaxWidth) { $Win.Width = $MaxWidth }
    if (-not [double]::IsNaN($Win.Height) -and $Win.Height -gt $MaxHeight) { $Win.Height = $MaxHeight }
    # Only a window that sizes itself to its content gets a cap: a cap on any other window keeps it from maximizing.
    if ($Win.SizeToContent -ne 'Manual') {
        if ($Win.MaxWidth -gt $MaxWidth) { $Win.MaxWidth = $MaxWidth }
        if ($Win.MaxHeight -gt $MaxHeight) { $Win.MaxHeight = $MaxHeight }
    }
}

# Loads a window from XAML with the theme applied: themed colors, text color and title bar. It fits the screen.
function New-ThemedWindow([xml]$Doc) {
    Convert-ThemeXaml $Doc
    $Win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $Doc))
    $Win.Resources.MergedDictionaries.Add($ThemeResources)
    $Win.SetResourceReference([System.Windows.Controls.Control]::ForegroundProperty, 'Theme1F2328')
    $Win.Add_SourceInitialized({ Set-TitleBarTheme $this })
    Set-WindowFit $Win
    return $Win
}

# A message or question in a small window in the app's own look (card, colors, buttons, dark mode), instead of
# the plain Windows message box. Returns 'Yes' or 'No' for YesNo, 'OK' otherwise. In the text, a blank line starts a
# paragraph, a line starting with "- " is a list item, and a line ending in ":" just above a list is its heading.
function Show-Message {
    param(
        [string]$Text,
        [string]$Buttons = 'OK',
        [string]$Icon = 'Information',
        [string]$Title = '',
        [string]$YesText = 'Yes',
        [string]$NoText = 'No'
    )
    $Kinds = @{
        Information = @{ Glyph = '&#xE946;'; Fill = '{DynamicResource ThemeAccentFill}'; Heading = 'Windows Fix-Up' }
        Question    = @{ Glyph = '&#xE9CE;'; Fill = '{DynamicResource ThemeAccentFill}'; Heading = 'Windows Fix-Up' }
        Warning     = @{ Glyph = '&#xE7BA;'; Fill = '#C27803'; Heading = 'Windows Fix-Up' }
        Error       = @{ Glyph = '&#xE783;'; Fill = '#C42B1C'; Heading = 'Something went wrong' }
    }
    $Kind = if ($Kinds.ContainsKey($Icon)) { $Kinds[$Icon] } else { $Kinds.Information }
    if (-not $Title) { $Title = $Kind.Heading }
    try {
        [xml]$MessageXaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up" Width="520" SizeToContent="Height" WindowStartupLocation="CenterScreen" ShowInTaskbar="False"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" ResizeMode="NoResize"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">
  <Border Margin="18" CornerRadius="10" Background="#FFFFFF" BorderBrush="#D0D7DE" BorderThickness="1" Padding="22,20,22,18">
    <Border.Effect>
      <DropShadowEffect BlurRadius="18" ShadowDepth="2" Opacity="0.28"/>
    </Border.Effect>
    <DockPanel>
      <Border DockPanel.Dock="Left" Width="46" Height="46" CornerRadius="10" Background="$($Kind.Fill)" VerticalAlignment="Top" Margin="0,2,16,0">
        <TextBlock Text="$($Kind.Glyph)" FontFamily="Segoe MDL2 Assets" FontSize="22" Foreground="White" HorizontalAlignment="Center" VerticalAlignment="Center"/>
      </Border>
      <DockPanel>
        <TextBlock x:Name="MsgTitle" DockPanel.Dock="Top" FontFamily="{StaticResource HeadingFont}" FontSize="17" FontWeight="SemiBold" Foreground="#1F2328" TextWrapping="Wrap"/>
        <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0">
          <Button x:Name="MsgNo" Padding="16,6" MinWidth="88" Margin="0,0,8,0" IsCancel="True"/>
          <Button x:Name="MsgYes" Style="{StaticResource Primary}" FontSize="13" Padding="18,6" MinWidth="96" Margin="0" IsDefault="True"/>
        </StackPanel>
        <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
          <StackPanel x:Name="MsgBody" Margin="0,2,0,0"/>
        </ScrollViewer>
      </DockPanel>
    </DockPanel>
  </Border>
</Window>
"@
        $Msg = New-ThemedWindow $MessageXaml
        $Msg.Icon = New-AppIcon
        # Over the window it belongs to, when one is open.
        $Owner = @([System.Windows.Application]::Current.Windows | Where-Object { $_ -ne $Msg -and $_.IsVisible -and $_.IsActive }) | Select-Object -First 1
        if ($Owner) { $Msg.Owner = $Owner; $Msg.WindowStartupLocation = 'CenterOwner' } else { $Msg.Topmost = $true }
        $Msg.FindName('MsgTitle').Text = $Title

        $Body = $Msg.FindName('MsgBody')
        foreach ($Paragraph in ($Text.Trim() -replace "`r", '' -split "`n\s*`n")) {
            $Lines = @($Paragraph -split "`n")
            for ($I = 0; $I -lt $Lines.Count; $I++) {
                $Line = $Lines[$I].Trim()
                $Top = if ($I -eq 0) { 10 } else { 2 }
                if ($Line -match '^-\s+(.+)$') {
                    $Row = New-Object System.Windows.Controls.DockPanel
                    $Row.Margin = New-Object System.Windows.Thickness(4, $(if ($I -eq 0) { 8 } else { 3 }), 0, 0)
                    $Dot = New-Object System.Windows.Controls.TextBlock
                    $Dot.Text = [string][char]0x2022
                    $Dot.Width = 14
                    $Dot.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'ThemeAccentFill')
                    [System.Windows.Controls.DockPanel]::SetDock($Dot, 'Left')
                    $Item = New-Object System.Windows.Controls.TextBlock
                    $Item.Text = $Matches[1]
                    $Item.TextWrapping = 'Wrap'
                    [void]$Row.Children.Add($Dot)
                    [void]$Row.Children.Add($Item)
                    [void]$Body.Children.Add($Row)
                    continue
                }
                $Block = New-Object System.Windows.Controls.TextBlock
                $Block.Text = $Line
                $Block.TextWrapping = 'Wrap'
                $Block.Margin = New-Object System.Windows.Thickness(0, $Top, 0, 0)
                if ($Line.EndsWith(':') -and $I + 1 -lt $Lines.Count -and $Lines[$I + 1].Trim() -match '^-\s') { $Block.FontWeight = 'SemiBold' }
                else { $Block.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'Theme3D444D') }
                [void]$Body.Children.Add($Block)
            }
        }

        $Result = @{ Value = $(if ($Buttons -eq 'YesNo') { 'No' } else { 'OK' }) }
        $Yes = $Msg.FindName('MsgYes'); $No = $Msg.FindName('MsgNo')
        if ($Buttons -eq 'YesNo') {
            $Yes.Content = $YesText; $No.Content = $NoText
            $Yes.Add_Click({ $Result.Value = 'Yes'; $Msg.Close() }.GetNewClosure())
            $No.Add_Click({ $Msg.Close() }.GetNewClosure())
        } else {
            $No.Visibility = 'Collapsed'
            $Yes.Content = 'OK'; $Yes.IsCancel = $true
            $Yes.Add_Click({ $Msg.Close() }.GetNewClosure())
        }
        $Msg.Add_MouseLeftButtonDown({ try { $Msg.DragMove() } catch { } }.GetNewClosure())
        $Msg.Add_ContentRendered({ [void]$Yes.Focus() }.GetNewClosure())
        [void]$Msg.ShowDialog()
        return $Result.Value
    } catch {
        # The plain Windows message box if the window cannot be shown.
        return [string][System.Windows.MessageBox]::Show("$(if ($Title -ne 'Windows Fix-Up') { "$Title`n`n" })$Text", 'Windows Fix-Up', $Buttons, $Icon)
    }
}


# --- Elevation: relaunch as admin (STA is required for WPF) ---
$IsSta = [Threading.Thread]::CurrentThread.ApartmentState -eq 'STA'
$IsSupportedEngine = (-not $IsCore -or $PSVersionTable.PSVersion.Major -ge 7) -and (-not $UseWindowsPowerShell -or -not $IsCore)
if (-not $IsAdmin -or -not $IsSta -or -not $IsSupportedEngine) {
    if (-not $PSCommandPath) {
        Show-Message 'Please start it by double-clicking Windows-Fix-Up.bat.' -Icon Warning | Out-Null
        exit 1
    }
    # Stay in this PowerShell if it is a supported one; otherwise pick the best one installed.
    $Target = if ($IsSupportedEngine) { $CurrentExe } else { Get-PreferredPowerShell }
    if ($IsAdmin) {
        try { [void](Start-Relaunch -Exe $Target) } catch { Show-Message $_.Exception.Message -Icon Error -Title 'Windows Fix-Up could not start' | Out-Null }
        exit
    }
    Request-Elevation { Start-Relaunch -Exe $Target -Elevate }
    exit
}
$EngineLabel = if ($IsCore) { "PowerShell $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)" } else { 'Windows PowerShell 5.1' }

# --- Native helpers: hide our own console window, keep the PC awake while fixing ---
Add-Type -Namespace FixUpGui -Name Native -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("kernel32.dll")] public static extern uint GetConsoleProcessList(uint[] processList, uint processCount);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);
[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string appId);
'@
# Our own app ID, so the taskbar shows this window's icon instead of PowerShell's.
try { [void][FixUpGui.Native]::SetCurrentProcessExplicitAppUserModelID('WindowsFixUp.Gui') } catch { }
$ConsoleHandle = [FixUpGui.Native]::GetConsoleWindow()
if ($ConsoleHandle -ne [IntPtr]::Zero) {
    # Only hide the console if we own it; never hide a terminal the user launched us from.
    $ConsoleProcs = New-Object 'uint32[]' 4
    if ([FixUpGui.Native]::GetConsoleProcessList($ConsoleProcs, 4) -le 1) {
        [void][FixUpGui.Native]::ShowWindow($ConsoleHandle, 0)
    }
}
# For the tiles at the top of System details: the processor's busy and idle time, and the memory in use. Two cheap
# calls, the same in every Windows language (performance counter names are translated). And for "What fills the Windows
# drive", a folder's size: the same walk as its Measure-Folder, many times faster than PowerShell going file by file
# (the collector's runspaces are in this process, so they find this type; elsewhere they walk in PowerShell). And
# KeepFullSpeed: Windows slows a program whose window is not in front (on some processors it moves it to the slower
# cores), which made System details take twice as long when its window was behind another one while it collected.
Add-Type -Namespace FixUpGui -Name Meter -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)] public struct MemoryStatus { public uint Length; public uint Load; public ulong TotalPhys; public ulong AvailPhys; public ulong TotalPageFile; public ulong AvailPageFile; public ulong TotalVirtual; public ulong AvailVirtual; public ulong AvailExtendedVirtual; }
[DllImport("kernel32.dll")] static extern bool GlobalMemoryStatusEx(ref MemoryStatus status);
[DllImport("kernel32.dll")] public static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
public static MemoryStatus Memory() { MemoryStatus s = new MemoryStatus(); s.Length = (uint)Marshal.SizeOf(typeof(MemoryStatus)); GlobalMemoryStatusEx(ref s); return s; }
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr security, uint disposition, uint flags, IntPtr template);
[DllImport("kernel32.dll", SetLastError = true)] static extern bool DeviceIoControl(IntPtr handle, uint code, IntPtr inBuffer, uint inSize, byte[] outBuffer, uint outSize, out uint returned, IntPtr overlapped);
[DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
// A drive's running totals since Windows started (IOCTL_DISK_PERFORMANCE on the volume, which needs no administrator):
// bytes read, bytes written, idle time, reads, writes, and the time of the reading (both times in 100 ns). Null if unreadable.
public static long[] DiskTotals(string drive) {
    IntPtr h = CreateFileW(@"\\.\" + drive.TrimEnd('\\'), 0, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
    if (h == new IntPtr(-1)) return null;
    try {
        byte[] b = new byte[88]; uint n;
        if (!DeviceIoControl(h, 0x70020, IntPtr.Zero, 0, b, 88, out n, IntPtr.Zero) || n < 64) return null;
        return new long[] { BitConverter.ToInt64(b, 0), BitConverter.ToInt64(b, 8), BitConverter.ToInt64(b, 32), BitConverter.ToUInt32(b, 40), BitConverter.ToUInt32(b, 44), BitConverter.ToInt64(b, 56) };
    } finally { CloseHandle(h); }
}
public static double[] FolderSize(string path, string skip, double seconds) {
    System.Diagnostics.Stopwatch clock = System.Diagnostics.Stopwatch.StartNew();
    double total = 0; bool done = true;
    System.Collections.Generic.Stack<System.IO.DirectoryInfo> stack = new System.Collections.Generic.Stack<System.IO.DirectoryInfo>();
    stack.Push(new System.IO.DirectoryInfo(path));
    while (stack.Count > 0) {
        if (clock.Elapsed.TotalSeconds > seconds) { done = false; break; }
        System.IO.DirectoryInfo dir = stack.Pop();
        try {
            foreach (System.IO.FileSystemInfo e in dir.EnumerateFileSystemInfos()) { // the folder read once, files and folders together
                System.IO.DirectoryInfo d = e as System.IO.DirectoryInfo;
                if (d == null) { if (((int)e.Attributes & 0x441000) == 0) { total += ((System.IO.FileInfo)e).Length; } }
                else if (((int)d.Attributes & 0x400) == 0 && d.FullName != skip) { stack.Push(d); }
            }
        } catch { }
    }
    return new double[] { total, done ? 1 : 0 };
}
[StructLayout(LayoutKind.Sequential)] struct PowerThrottling { public uint Version; public uint ControlMask; public uint StateMask; }
[DllImport("kernel32.dll")] static extern bool SetProcessInformation(IntPtr process, int infoClass, ref PowerThrottling info, uint size);
public static bool KeepFullSpeed() { // ProcessPowerThrottling, execution speed: not throttled (Windows 10 1709 and later)
    PowerThrottling p = new PowerThrottling(); p.Version = 1; p.ControlMask = 1; p.StateMask = 0;
    try { return SetProcessInformation(System.Diagnostics.Process.GetCurrentProcess().Handle, 4, ref p, (uint)Marshal.SizeOf(typeof(PowerThrottling))); } catch { return false; }
}
'@
# For "Using the network now" in System details: each program's network traffic, from Windows' own network events
# (see the class). Without it (it did not compile), that row is left out.
try {
    Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;
namespace FixUpGui {
// Network traffic per process, from Windows' own network events (the Microsoft-Windows-Kernel-Network provider,
// the feed Resource Monitor uses), in a private real-time trace session while System details is open. TCP and UDP,
// IPv4 and IPv6. Needs administrator rights (or the Performance Log Users group).
public static class NetTrace {
    public const string SessionName = "Windows-Fix-Up-Network";
    static Guid Provider = new Guid("7dd42a49-5329-4832-8dfd-43d979153a88");

    [StructLayout(LayoutKind.Sequential)] struct WnodeHeader { public uint BufferSize; public uint ProviderId; public ulong HistoricalContext; public long TimeStamp; public Guid Guid; public uint ClientContext; public uint Flags; }
    [StructLayout(LayoutKind.Sequential)] struct Properties {
        public WnodeHeader Wnode; public uint BufferSize; public uint MinimumBuffers; public uint MaximumBuffers; public uint MaximumFileSize;
        public uint LogFileMode; public uint FlushTimer; public uint EnableFlags; public int AgeLimit; public uint NumberOfBuffers; public uint FreeBuffers;
        public uint EventsLost; public uint BuffersWritten; public uint LogBuffersLost; public uint RealTimeBuffersLost; public IntPtr LoggerThreadId;
        public uint LogFileNameOffset; public uint LoggerNameOffset;
    }
    [StructLayout(LayoutKind.Sequential)] struct TraceHeader { public ushort Size; public byte HeaderType; public byte MarkerFlags; public uint Version; public uint ThreadId; public uint ProcessId; public long TimeStamp; public Guid Guid; public ulong ProcessorTime; }
    [StructLayout(LayoutKind.Sequential)] struct EventTrace { public TraceHeader Header; public uint InstanceId; public uint ParentInstanceId; public Guid ParentGuid; public IntPtr MofData; public uint MofLength; public uint ClientContext; }
    [StructLayout(LayoutKind.Sequential)] struct SystemTime { public ushort Year, Month, DayOfWeek, Day, Hour, Minute, Second, Milliseconds; }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct TimeZone { public int Bias; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string StandardName; public SystemTime StandardDate; public int StandardBias; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string DaylightName; public SystemTime DaylightDate; public int DaylightBias; }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct LogfileHeader {
        public uint BufferSize; public uint Version; public uint ProviderVersion; public uint NumberOfProcessors; public long EndTime; public uint TimerResolution;
        public uint MaximumFileSize; public uint LogFileMode; public uint BuffersWritten; public Guid LogInstanceGuid; public IntPtr LoggerName; public IntPtr LogFileName;
        public TimeZone TimeZone; public long BootTime; public long PerfFreq; public long StartTime; public uint ReservedFlags; public uint BuffersLost;
    }
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Logfile {
        [MarshalAs(UnmanagedType.LPWStr)] public string LogFileName; [MarshalAs(UnmanagedType.LPWStr)] public string LoggerName;
        public long CurrentTime; public uint BuffersRead; public uint ProcessTraceMode; public EventTrace CurrentEvent; public LogfileHeader LogfileHeader;
        public IntPtr BufferCallback; public uint BufferSize; public uint Filled; public uint EventsLost; public IntPtr EventRecordCallback; public uint IsKernelTrace; public IntPtr Context;
    }
    delegate void RecordCallback(IntPtr record);

    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)] static extern int StartTraceW(out ulong handle, string name, IntPtr properties);
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode)] static extern int ControlTraceW(ulong handle, string name, IntPtr properties, uint code);
    [DllImport("advapi32.dll")] static extern int EnableTraceEx2(ulong handle, ref Guid provider, uint code, byte level, ulong matchAny, ulong matchAll, uint timeout, IntPtr parameters);
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern ulong OpenTraceW(ref Logfile logfile);
    [DllImport("advapi32.dll")] static extern int ProcessTrace(ulong[] handles, uint count, IntPtr start, IntPtr end);
    [DllImport("advapi32.dll")] static extern int CloseTrace(ulong handle);

    static readonly object Gate = new object();
    static ulong Session;
    static ulong Consumer;
    static Thread Reader;
    static RecordCallback Callback; // (kept here, so it is not collected while Windows calls it)
    static Dictionary<int, long[]> Totals = new Dictionary<int, long[]>();
    static long LastTake;
    public static string LastError = "";

    static IntPtr NewProperties() {
        int size = Marshal.SizeOf(typeof(Properties));
        int total = size + 2048; // (room after it for the session name, which Windows writes there)
        IntPtr buffer = Marshal.AllocHGlobal(total);
        for (int i = 0; i < total; i++) Marshal.WriteByte(buffer, i, 0);
        Properties p = new Properties();
        p.Wnode.BufferSize = (uint)total;
        p.Wnode.Flags = 0x20000; // WNODE_FLAG_TRACED_GUID
        p.Wnode.ClientContext = 1; // timestamps from the performance counter
        p.LogFileMode = 0x100; // EVENT_TRACE_REAL_TIME_MODE
        p.BufferSize = 64; p.MinimumBuffers = 4; p.MaximumBuffers = 32; p.FlushTimer = 1;
        p.LoggerNameOffset = (uint)size;
        Marshal.StructureToPtr(p, buffer, false);
        return buffer;
    }
    // Stops the session by its name: this window's, or one left behind by a window that did not close normally.
    static void StopByName() {
        IntPtr p = NewProperties();
        try { ControlTraceW(0, SessionName, p, 1); } finally { Marshal.FreeHGlobal(p); }
    }
    static bool IsInvalid(ulong handle) { return handle == ulong.MaxValue || handle == 0xFFFFFFFFUL || handle == 0; }

    public static bool Running { get { return Reader != null; } }
    public static double SecondsSinceTake { get { return (double)(Stopwatch.GetTimestamp() - LastTake) / Stopwatch.Frequency; } }

    // Starts the session if it is not running. Returns true when it runs; LastError says why not.
    public static bool Start() {
        lock (Gate) {
            if (Reader != null) return true;
            IntPtr p = NewProperties();
            int rc;
            try {
                rc = StartTraceW(out Session, SessionName, p);
                if (rc == 183) { // ERROR_ALREADY_EXISTS: left behind; stop it and start again.
                    StopByName();
                    Marshal.FreeHGlobal(p); p = NewProperties();
                    rc = StartTraceW(out Session, SessionName, p);
                }
            } finally { Marshal.FreeHGlobal(p); }
            if (rc != 0) { Session = 0; LastError = rc == 5 ? "Needs administrator rights" : "Windows did not start the network trace (error " + rc + ")"; return false; }
            rc = EnableTraceEx2(Session, ref Provider, 1, 4, 0x30, 0, 0, IntPtr.Zero); // IPv4 and IPv6 keywords, informational level
            if (rc != 0) { StopByName(); Session = 0; LastError = "Windows did not start the network trace (error " + rc + ")"; return false; }
            Logfile log = new Logfile();
            log.LoggerName = SessionName;
            log.ProcessTraceMode = 0x100 | 0x10000000; // PROCESS_TRACE_MODE_REAL_TIME, PROCESS_TRACE_MODE_EVENT_RECORD
            Callback = new RecordCallback(OnEvent);
            log.EventRecordCallback = Marshal.GetFunctionPointerForDelegate(Callback);
            Consumer = OpenTraceW(ref log);
            if (IsInvalid(Consumer)) { StopByName(); Session = 0; LastError = "Windows did not open the network trace (error " + Marshal.GetLastWin32Error() + ")"; return false; }
            lock (Totals) { Totals.Clear(); }
            LastTake = Stopwatch.GetTimestamp();
            Reader = new Thread(Read);
            Reader.IsBackground = true;
            Reader.Name = "Windows Fix-Up network trace";
            Reader.Start();
            LastError = "";
            return true;
        }
    }
    static void Read() { try { ProcessTrace(new ulong[] { Consumer }, 1, IntPtr.Zero, IntPtr.Zero); } catch { } }

    public static void Stop() {
        lock (Gate) {
            if (Reader == null) return;
            StopByName();
            CloseTrace(Consumer);
            Reader.Join(3000);
            Reader = null; Session = 0; Consumer = 0;
            lock (Totals) { Totals.Clear(); }
        }
    }

    // Each event: the process (the first field) and the bytes (the second), added to its total in or out.
    // Event IDs: 10, 26, 42, 58 sent and 11, 27, 43, 59 received (TCP IPv4, TCP IPv6, UDP IPv4, UDP IPv6).
    static void OnEvent(IntPtr record) {
        try {
            int id = (ushort)Marshal.ReadInt16(record, 40);
            int way;
            switch (id) { case 10: case 26: case 42: case 58: way = 1; break; case 11: case 27: case 43: case 59: way = 0; break; default: return; }
            int length = (ushort)Marshal.ReadInt16(record, 86);
            if (length < 8) return;
            IntPtr data = Marshal.ReadIntPtr(record, 88 + IntPtr.Size);
            if (data == IntPtr.Zero) return;
            int pid = Marshal.ReadInt32(data, 0);
            long bytes = (uint)Marshal.ReadInt32(data, 4);
            lock (Totals) {
                long[] t;
                if (!Totals.TryGetValue(pid, out t)) { t = new long[2]; Totals[pid] = t; }
                t[way] += bytes;
            }
        } catch { }
    }

    public class Sample { public double Seconds; public int[] Ids; public long[] In; public long[] Out; }
    // The bytes each process received and sent since the last call, and how long that was.
    public static Sample Take() {
        Sample s = new Sample();
        long now = Stopwatch.GetTimestamp();
        lock (Totals) {
            s.Ids = new int[Totals.Count]; s.In = new long[Totals.Count]; s.Out = new long[Totals.Count];
            int i = 0;
            foreach (KeyValuePair<int, long[]> e in Totals) { s.Ids[i] = e.Key; s.In[i] = e.Value[0]; s.Out[i] = e.Value[1]; i++; }
            Totals.Clear();
            s.Seconds = (double)(now - LastTake) / Stopwatch.Frequency;
            LastTake = now;
        }
        return s;
    }
}
}
'@
} catch { }
[void][FixUpGui.Meter]::KeepFullSpeed()
$ES_CONTINUOUS = [uint32]'0x80000000'
$ES_SYSTEM_REQUIRED = [uint32]'0x00000001'

# --- The fix-up part of this same file is what runs when Start is clicked ---
$ScriptRoot = $PSScriptRoot
$MainScript = $PSCommandPath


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
    # Available: offered for the computer being repaired (see Update-OptionAvailability); the others are hidden.
    $Options += [PSCustomObject]@{
        Name      = $Name
        Help      = $Help
        Group     = $Info.Group
        Label     = $Info.Label
        Detail    = $Info.Detail
        Caution   = $Info.Caution
        Available = (Test-OptionFits $Name)
    }
}
if (-not $Options) {
    Show-Message "Could not read the options from:`n$MainScript`n`nThe file may be damaged. Please download Windows-Fix-Up.bat again." -Icon Error -Title 'The options could not be read' | Out-Null
    exit 1
}

# --- Window layout ---
[xml]$Xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up" Width="920" Height="800" MinWidth="640" MinHeight="480"
        WindowStartupLocation="CenterScreen" Background="#F1F4F8"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">

  <Grid>
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <!-- Header -->
    <Border x:Name="HeaderBorder" Grid.Row="0" Padding="24,18">
      <Border.Background>
        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
          <GradientStop Color="#0B3A82" Offset="0"/>
          <GradientStop Color="#0067C0" Offset="0.55"/>
          <GradientStop Color="#1A9BE8" Offset="1"/>
        </LinearGradientBrush>
      </Border.Background>
      <Grid>
        <!-- Falling snow in December (see the holiday touch below); behind the text, never in the way of clicks -->
        <Canvas x:Name="HeaderSnow" Margin="-24,-18" ClipToBounds="True" IsHitTestVisible="False" Visibility="Collapsed"/>
        <DockPanel>
          <Border x:Name="HeaderIconBox" DockPanel.Dock="Left" Width="52" Height="52" CornerRadius="12" Background="#26FFFFFF" Margin="0,0,16,0">
            <TextBlock x:Name="HeaderIcon" Text="&#xE90F;" FontFamily="Segoe MDL2 Assets" FontSize="26" Foreground="White"
                       HorizontalAlignment="Center" VerticalAlignment="Center"/>
          </Border>
          <!-- The version, GitHub link and engine badge share the title's line, so the subtitle below gets the full width. -->
          <Grid VerticalAlignment="Center">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
            <TextBlock x:Name="HeaderTitle" Grid.Row="0" Grid.Column="0" Text="Windows Fix-Up" FontFamily="{StaticResource HeadingFont}" FontSize="26" FontWeight="SemiBold" Foreground="White" TextTrimming="CharacterEllipsis"/>
            <StackPanel Grid.Row="0" Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center" Margin="16,0,0,0">
              <TextBlock VerticalAlignment="Center" Margin="0,0,12,0" FontSize="12"><Run x:Name="VersionRun" Foreground="#DCEBFA"/><Hyperlink x:Name="RepoLink" NavigateUri="https://github.com/bryceforsm/Windows-Fix-Up" Foreground="#DCEBFA" ToolTip="Open the Windows Fix-Up page on GitHub">GitHub</Hyperlink></TextBlock>
              <!-- Shown when GitHub has a newer release (see "Update notice") -->
              <TextBlock x:Name="UpdateNotice" VerticalAlignment="Center" Margin="0,0,12,0" FontSize="12" Visibility="Collapsed"><Hyperlink x:Name="UpdateLink" Foreground="#FFE08A" FontWeight="SemiBold"><Run x:Name="UpdateRun"/></Hyperlink></TextBlock>
              <Border x:Name="EngineBadgeBox" VerticalAlignment="Center" CornerRadius="10" Background="#26FFFFFF" Padding="10,3">
                <TextBlock x:Name="EngineBadge" Foreground="White" FontSize="11"/>
              </Border>
              <!-- Light, dark or the same as Windows (see "Light and dark theme") -->
              <Button x:Name="ThemeButton" Style="{StaticResource HeaderButton}" Margin="10,0,0,0" VerticalAlignment="Center">
                <TextBlock x:Name="ThemeGlyph" FontFamily="Segoe MDL2 Assets" FontSize="13"/>
              </Button>
            </StackPanel>
            <TextBlock Grid.Row="1" Grid.ColumnSpan="2" x:Name="HeaderSubtitle" Text="Repairs the most common Windows problems in one go." Foreground="#DCEBFA" Margin="0,2,0,0" TextTrimming="CharacterEllipsis"/>
          </Grid>
        </DockPanel>
      </Grid>
    </Border>

    <!-- Setup view. On a short window it scrolls as one page (see "Small screens"); otherwise only the list of optional fixes scrolls. -->
    <ScrollViewer x:Name="SetupView" Grid.Row="1" VerticalScrollBarVisibility="Disabled" HorizontalScrollBarVisibility="Disabled" Focusable="False">
    <Grid x:Name="SetupGrid" Margin="18,16,18,0">
      <Grid.RowDefinitions>
        <RowDefinition Height="Auto"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="Auto"/>
      </Grid.RowDefinitions>

      <Border Grid.Row="0" Style="{StaticResource Card}">
        <StackPanel>
          <!-- The computer being repaired: an icon, its name, Windows and the Windows drive (see Set-ComputerLine), and the
               link to choose another computer. Below: the warnings, a rule, then the description and the buttons. -->
          <DockPanel>
            <Border DockPanel.Dock="Left" Width="44" Height="44" CornerRadius="11" Background="#E8F1FB" Margin="0,0,14,0" VerticalAlignment="Center">
              <TextBlock x:Name="ComputerIcon" Text="&#xE7F4;" FontFamily="Segoe MDL2 Assets" FontSize="22" Foreground="#0067C0" HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <TextBlock DockPanel.Dock="Right" Margin="16,3,0,0" VerticalAlignment="Top"><Run FontFamily="Segoe MDL2 Assets" Text="&#xE8AB;" Foreground="#0067C0" BaselineAlignment="Center"/><Run Text=" "/><Hyperlink x:Name="TargetButton" Foreground="#0067C0"
                       ToolTip="Repair another computer on your network, over PowerShell remoting">Other computer...</Hyperlink></TextBlock>
            <StackPanel VerticalAlignment="Center">
              <StackPanel Orientation="Horizontal">
                <TextBlock x:Name="SystemInfo" FontFamily="{StaticResource HeadingFont}" FontSize="18" FontWeight="SemiBold" VerticalAlignment="Center"/>
                <Border x:Name="RemoteBadge" Visibility="Collapsed" Background="#E8F1FB" CornerRadius="10" Padding="9,2" Margin="10,1,0,0" VerticalAlignment="Center">
                  <TextBlock Foreground="#0067C0" FontSize="12" FontWeight="SemiBold"><Run FontFamily="Segoe MDL2 Assets" Text="&#xE968;" BaselineAlignment="Center"/><Run Text="  Over the network"/></TextBlock>
                </Border>
              </StackPanel>
              <WrapPanel Margin="0,3,0,0">
                <TextBlock Foreground="#4B5563" Margin="0,0,20,0" VerticalAlignment="Center"><Run FontFamily="Segoe MDL2 Assets" Text="&#xE770;" BaselineAlignment="Center"/><Run Text="  "/><Run x:Name="OsText"/></TextBlock>
                <StackPanel x:Name="DrivePanel" Orientation="Horizontal" Visibility="Collapsed" VerticalAlignment="Center">
                  <TextBlock Foreground="#4B5563" VerticalAlignment="Center"><Run FontFamily="Segoe MDL2 Assets" Text="&#xEDA2;" BaselineAlignment="Center"/><Run Text="  "/><Run x:Name="DriveText"/></TextBlock>
                  <ProgressBar x:Name="DriveBar" Width="96" Height="6" Margin="10,1,0,0" Foreground="#0067C0" Background="#E5E7EB" BorderThickness="0" VerticalAlignment="Center"/>
                </StackPanel>
              </WrapPanel>
            </StackPanel>
          </DockPanel>
          <Border x:Name="WarningsPanel" Background="#FEF3F2" BorderBrush="#FECDCA" BorderThickness="1" CornerRadius="6"
                  Padding="10,6" Margin="0,8,0,0" Visibility="Collapsed">
            <TextBlock x:Name="WarningsText" TextWrapping="Wrap" Foreground="#B42318"/>
          </Border>
          <Border Height="1" Background="#E1E5EB" Margin="0,12,0,10"/>
          <DockPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center" Margin="8,0,0,0">
              <Button x:Name="HistoryButton" Padding="12,5" MinWidth="0" Visibility="Collapsed"
                      ToolTip="When Windows Fix-Up ran before on this computer, what it did and what it found"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE81C;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Previous runs" VerticalAlignment="Center"/></StackPanel></Button>
              <Button x:Name="PickStepsButton" Padding="12,5" MinWidth="0"
                      ToolTip="Run one step, or a few, instead of the whole repair"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE762;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Choose steps" VerticalAlignment="Center"/></StackPanel></Button>
              <Button x:Name="DetailsButton" Padding="12,5" MinWidth="0"
                      ToolTip="A read-only look at crashes, disk health, failed updates, drivers and more: anything that could be breaking Windows"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE9D9;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="System details" VerticalAlignment="Center"/></StackPanel></Button>
            </StackPanel>
            <TextBlock TextWrapping="Wrap" Foreground="#4B5563" VerticalAlignment="Center"><Run x:Name="AlwaysRunsText"/><LineBreak/><Hyperlink x:Name="DefaultStepsLink" Foreground="#0067C0">See everything it does by default, and why</Hyperlink></TextBlock>
          </DockPanel>
        </StackPanel>
      </Border>

      <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0,12,0,0" Padding="10,12,4,10">
        <DockPanel>
          <DockPanel DockPanel.Dock="Top" Margin="8,0,14,0">
            <TextBlock x:Name="SelectedCount" DockPanel.Dock="Right" Foreground="#0067C0" FontWeight="SemiBold" VerticalAlignment="Bottom"/>
            <TextBox x:Name="OptionSearch" DockPanel.Dock="Right" Style="{StaticResource SearchBox}" Tag="Find an option" Width="210"
                     Margin="12,0,14,0" VerticalAlignment="Bottom" ToolTip="Type part of a name, what it does, or its switch (Esc clears)"/>
            <StackPanel>
              <TextBlock Text="Optional fixes" FontFamily="{StaticResource HeadingFont}" FontSize="16" FontWeight="SemiBold"/>
              <TextBlock Text="Switch on anything you want to add. Hover over an option to see its command-line switch." Foreground="#6B7280" FontSize="12" TextWrapping="Wrap"/>
            </StackPanel>
          </DockPanel>
          <ScrollViewer x:Name="OptionsScroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Margin="0,4,0,0">
            <StackPanel x:Name="OptionsPanel" Margin="0,0,10,0"/>
          </ScrollViewer>
        </DockPanel>
      </Border>

      <Border Grid.Row="2" Style="{StaticResource Card}" Margin="0,12,0,0" Padding="8,6">
        <StackPanel>
          <!-- A setting of the run, not an optional fix: on by default, and switching it off passes -SkipRestorePoint. -->
          <CheckBox x:Name="RestorePointCheck" Style="{StaticResource Toggle}" IsChecked="True" Margin="0,0,0,2" ToolTip="Switched off: -SkipRestorePoint">
            <DockPanel>
              <Border DockPanel.Dock="Left" Width="34" Height="34" CornerRadius="9" Background="#E8F1FB" Margin="0,0,12,0" VerticalAlignment="Top"><TextBlock Text="&#xE777;" FontFamily="Segoe MDL2 Assets" FontSize="16" Foreground="#0067C0" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
              <StackPanel>
                <TextBlock x:Name="RestorePointLabel" FontWeight="SemiBold"/>
                <TextBlock x:Name="RestorePointDetail" Foreground="#4B5563" TextWrapping="Wrap"/>
                <TextBlock x:Name="RestorePointNote" TextWrapping="Wrap" Foreground="#B54708" FontSize="12" Visibility="Collapsed"/>
              </StackPanel>
            </DockPanel>
          </CheckBox>
          <CheckBox x:Name="RestartCheck" Style="{StaticResource Toggle}">
            <DockPanel>
              <Border DockPanel.Dock="Left" Width="34" Height="34" CornerRadius="9" Background="#E8F1FB" Margin="0,0,12,0" VerticalAlignment="Top"><TextBlock Text="&#xE7E8;" FontFamily="Segoe MDL2 Assets" FontSize="16" Foreground="#0067C0" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
              <StackPanel>
                <TextBlock Text="Restart automatically when finished" FontWeight="SemiBold"/>
                <TextBlock x:Name="RestartDetail" Text="A 60-second countdown that you can cancel." Foreground="#4B5563" TextWrapping="Wrap"/>
                <TextBlock x:Name="RestartNote" TextWrapping="Wrap" Foreground="#B54708" FontSize="12" Visibility="Collapsed"
                           Text="Required because 'Remove and reinstall all network adapters' is switched on."/>
              </StackPanel>
            </DockPanel>
          </CheckBox>
        </StackPanel>
      </Border>
    </Grid>
    </ScrollViewer>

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
              <TextBlock x:Name="StatusTitle" FontFamily="{StaticResource HeadingFont}" FontSize="17" FontWeight="SemiBold" TextWrapping="Wrap" Text="Starting..."/>
            </DockPanel>
            <TextBlock x:Name="StatusDetail" TextWrapping="Wrap" Foreground="#4B5563" Margin="0,4,0,0"/>
            <TextBlock x:Name="StepNote" TextTrimming="CharacterEllipsis" Foreground="#6B7280" FontSize="12" Margin="0,2,0,0"/>
            <ProgressBar x:Name="Progress" Height="8" IsIndeterminate="True" Foreground="#0067C0" Background="#E5E7EB" BorderThickness="0" Margin="0,10,0,0"/>
            <StackPanel x:Name="SummaryPanel" Margin="0,14,0,0" Visibility="Collapsed">
              <TextBlock Text="What Windows Fix-Up found" FontFamily="{StaticResource HeadingFont}" FontWeight="SemiBold" FontSize="14" Margin="0,0,0,4"/>
              <ScrollViewer x:Name="SummaryScroll" MaxHeight="200" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel x:Name="SummaryList" Margin="0,0,8,0"/>
              </ScrollViewer>
            </StackPanel>
            <TextBlock x:Name="RunHint" TextWrapping="Wrap" Foreground="#6B7280" FontSize="12" Margin="0,10,0,0"
                       Text="This often takes 1-3 hours. Some steps sit at the same percentage for a long time; that is normal. Keep the computer plugged in. It will not go to sleep while this runs."/>
          </StackPanel>
        </DockPanel>
      </Border>
      <Grid Grid.Row="1" Margin="0,12,0,0">
        <Grid.ColumnDefinitions>
          <ColumnDefinition x:Name="StepsColumn" Width="310"/>
          <ColumnDefinition Width="*"/>
        </Grid.ColumnDefinitions>
        <Border Grid.Column="0" Style="{StaticResource Card}" Padding="14,12,4,12" Margin="0,0,12,0">
          <DockPanel>
            <DockPanel DockPanel.Dock="Top" Margin="0,0,12,8">
              <TextBlock x:Name="StepsCount" DockPanel.Dock="Right" Foreground="#0067C0" FontWeight="SemiBold" FontSize="12" VerticalAlignment="Center"/>
              <TextBlock Text="Steps" FontFamily="{StaticResource HeadingFont}" FontSize="15" FontWeight="SemiBold"/>
            </DockPanel>
            <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
              <StackPanel x:Name="StepsPanel" Margin="0,0,10,0"/>
            </ScrollViewer>
          </DockPanel>
        </Border>
        <Border Grid.Column="1" Background="#16181D" CornerRadius="10" Padding="6">
          <TextBox x:Name="LogBox" TextOptions.TextFormattingMode="Display" IsReadOnly="True" Background="#16181D" Foreground="#D4D4D4" BorderThickness="0"
                   FontFamily="Consolas" FontSize="12" TextWrapping="NoWrap"
                   VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto">
            <!-- The square where the two scroll bars meet takes this system color: dark like the log, not white. -->
            <TextBox.Resources><SolidColorBrush x:Key="{x:Static SystemColors.ControlBrushKey}" Color="#16181D"/></TextBox.Resources>
          </TextBox>
        </Border>
      </Grid>
    </Grid>

    <!-- Footer -->
    <DockPanel Grid.Row="2" Margin="18,14,18,16" LastChildFill="False">
      <StackPanel x:Name="SetupButtons" DockPanel.Dock="Left" Orientation="Horizontal">
        <Button x:Name="RecommendedButton" Margin="0" ToolTip="Switch on the commonly useful, low-risk options"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE734;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Recommended" VerticalAlignment="Center"/></StackPanel></Button>
        <Button x:Name="SelectAllButton"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE8B3;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Select all" VerticalAlignment="Center"/></StackPanel></Button>
        <Button x:Name="ClearButton"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE894;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Clear" VerticalAlignment="Center"/></StackPanel></Button>
      </StackPanel>
      <Button x:Name="OpenLogButton" DockPanel.Dock="Left" Content="Open log file" Margin="0" Visibility="Collapsed"/>
      <Button x:Name="RunDetailsButton" DockPanel.Dock="Left" Content="System details" Visibility="Collapsed"/>
      <Button x:Name="BackButton" DockPanel.Dock="Left" Content="Back to the start" Visibility="Collapsed" ToolTip="Choose more steps or other fixes and run again"/>
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
        <Button x:Name="StopButton" Content="Stop" Visibility="Collapsed"/>
        <Button x:Name="CancelRestartButton" Content="Cancel restart" Visibility="Collapsed"/>
        <Button x:Name="CloseButton" Content="Close" Visibility="Collapsed"/>
        <Button x:Name="RestartNowButton" Content="Restart now" Style="{StaticResource Primary}" Visibility="Collapsed"/>
        <Button x:Name="StartButton" Style="{StaticResource Primary}"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE768;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,10,0" VerticalAlignment="Center"/><TextBlock x:Name="StartText" Text="Start Fix-Up" VerticalAlignment="Center"/></StackPanel></Button>
      </StackPanel>
    </DockPanel>
  </Grid>
</Window>
'@

$Window = New-ThemedWindow $Xaml
$Window.Icon = New-AppIcon
$Ui = @{}
foreach ($Node in $Xaml.SelectNodes('//*[@*[local-name()="Name"]]')) {
    $ElementName = $Node.Attributes | Where-Object { $_.LocalName -eq 'Name' } | Select-Object -ExpandProperty Value -First 1
    $Ui[$ElementName] = $Window.FindName($ElementName)
}

# --- Small screens ---
# When the window is short, the header gets slimmer. Shorter still, the setup page scrolls as a whole, with the list of
# optional fixes at full length, instead of squeezing that list to a sliver; the buttons at the bottom stay in view.
# When it is narrow, the engine badge goes and the step list gets narrower. The summary of findings gets a share of
# the height rather than a fixed size.
$script:SetupPaged = $false
function Update-WindowDensity {
    $Short = $Window.ActualHeight -lt 700
    $VeryShort = $Window.ActualHeight -lt 600
    $Paged = $Window.ActualHeight -lt 660
    if ($Paged -ne $script:SetupPaged) {
        $script:SetupPaged = $Paged
        $Ui.SetupView.VerticalScrollBarVisibility = if ($Paged) { 'Auto' } else { 'Disabled' }
        $Ui.OptionsScroll.VerticalScrollBarVisibility = if ($Paged) { 'Disabled' } else { 'Auto' }
        if (-not $Paged) { $Ui.SetupView.ScrollToTop() }
    }
    $Narrow = $Window.ActualWidth -lt 800
    $Ui.HeaderBorder.Padding = if ($Short) { New-Object System.Windows.Thickness 20, 10, 20, 10 } else { New-Object System.Windows.Thickness 24, 18, 24, 18 }
    $Ui.HeaderSnow.Margin = if ($Short) { New-Object System.Windows.Thickness -20, -10, -20, -10 } else { New-Object System.Windows.Thickness -24, -18, -24, -18 }
    $Ui.HeaderIconBox.Width = $(if ($Short) { 40 } else { 52 }); $Ui.HeaderIconBox.Height = $Ui.HeaderIconBox.Width
    $Ui.HeaderIconBox.Margin = New-Object System.Windows.Thickness 0, 0, $(if ($Short) { 12 } else { 16 }), 0
    $Ui.HeaderIcon.FontSize = if ($Short) { 20 } else { 26 }
    $Ui.HeaderTitle.FontSize = if ($Short) { 21 } else { 26 }
    $Ui.HeaderSubtitle.Visibility = if ($Short) { 'Collapsed' } else { 'Visible' }
    $Ui.EngineBadgeBox.Visibility = if ($Narrow) { 'Collapsed' } else { 'Visible' }
    $Ui.OptionSearch.Width = if ($Narrow) { 150 } else { 210 }
    foreach ($View in $Ui.SetupGrid, $Ui.RunView) { $View.Margin = New-Object System.Windows.Thickness 18, $(if ($Short) { 10 } else { 16 }), 18, $(if ($View -eq $Ui.SetupGrid -and $script:SetupPaged) { 4 } else { 0 }) }
    $Ui.RunHint.Visibility = if ($VeryShort) { 'Collapsed' } else { 'Visible' }
    $Ui.StepsColumn.Width = New-Object System.Windows.GridLength $(if ($Narrow) { 240 } else { 310 })
    $Ui.SummaryScroll.MaxHeight = [Math]::Max([double]90, [Math]::Min([double]260, $Window.ActualHeight * 0.25))
}
$Window.Add_SizeChanged({ Update-WindowDensity })
# As one page, the wheel scrolls the page wherever the pointer is (the list inside would otherwise take the wheel).
$Ui.SetupView.Add_PreviewMouseWheel({
    param($Source, $E)
    if (-not $script:SetupPaged) { return }
    $Source.ScrollToVerticalOffset($Source.VerticalOffset - $E.Delta / 2)
    $E.Handled = $true
})

# --- The theme button: same as Windows, light or dark, in turn ---
function Update-ThemeButton {
    $Now = if ($script:Theme -eq 'Dark') { 'dark' } else { 'light' }
    switch ($script:ThemeChoice) {
        'System' { $Glyph = 0xE7F4; $Tip = "Colors: the same as Windows (now $Now).`nClick for light." }
        'Light'  { $Glyph = 0xE706; $Tip = "Colors: light.`nClick for dark." }
        default  { $Glyph = 0xE708; $Tip = "Colors: dark.`nClick to follow Windows' setting again." }
    }
    $Ui.ThemeGlyph.Text = [string][char]$Glyph
    $Ui.ThemeButton.ToolTip = $Tip
}
$Ui.ThemeButton.Add_Click({
    $script:ThemeChoice = switch ($script:ThemeChoice) { 'System' { 'Light' } 'Light' { 'Dark' } default { 'System' } }
    try {
        if ($script:ThemeChoice -eq 'System') { Remove-Item -LiteralPath $ThemeFile -Force -ErrorAction SilentlyContinue }
        else {
            New-Item -ItemType Directory -Path (Split-Path $ThemeFile) -Force -ErrorAction Stop | Out-Null
            Set-Content -LiteralPath $ThemeFile -Value $script:ThemeChoice -Encoding Ascii -ErrorAction Stop
        }
    } catch { }
    Set-Theme (Get-ChosenTheme)
    Update-ThemeButton
})
# Following Windows: pick up a change of Windows' setting whenever the window comes back to the front.
$Window.Add_Activated({
    if ($script:ThemeChoice -eq 'System' -and (Get-SystemTheme) -ne $script:Theme) {
        Set-Theme (Get-SystemTheme)
        Update-ThemeButton
    }
})
Update-ThemeButton

# --- Holiday touch, all of December ---
# December is the official date of me helping my family fix their Windows, so the window dresses up a little: snow
# falling behind the title and a greeting. The colors and icons stay the usual ones.
if ((Get-Date).Month -eq 12) {
    $Ui.HeaderSubtitle.Text = 'Repairs the most common Windows problems in one go. Happy Holidays!'

    # Snow: small flakes falling at their own speed and drifting a little, forever. Spread over the whole
    # screen width, so a wider window still has snow. Low frame rate: it is decoration, not worth CPU.
    $Ui.HeaderSnow.Visibility = 'Visible'
    $Ui.HeaderSnow.Add_Loaded({
        $Canvas = $Ui.HeaderSnow
        $Random = New-Object System.Random
        $Width = [Math]::Max([System.Windows.SystemParameters]::PrimaryScreenWidth, $Canvas.ActualWidth)
        $Height = [Math]::Max($Canvas.ActualHeight, 90)
        for ($i = 0; $i -lt 45; $i++) {
            $Flake = New-Object System.Windows.Shapes.Ellipse
            $Flake.Width = $Flake.Height = 2 + $Random.NextDouble() * 3.5
            $Flake.Fill = [System.Windows.Media.Brushes]::White
            $Flake.Opacity = 0.35 + $Random.NextDouble() * 0.5
            $Left = $Random.NextDouble() * $Width
            [System.Windows.Controls.Canvas]::SetLeft($Flake, $Left)
            [System.Windows.Controls.Canvas]::SetTop($Flake, -10)
            [void]$Canvas.Children.Add($Flake)

            $Fall = New-Object System.Windows.Media.Animation.DoubleAnimation -10, ($Height + 10), ([TimeSpan]::FromSeconds(4 + $Random.NextDouble() * 6))
            $Fall.BeginTime = [TimeSpan]::FromSeconds($Random.NextDouble() * 8)
            $Fall.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
            $Drift = New-Object System.Windows.Media.Animation.DoubleAnimation $Left, ($Left + 8 + $Random.NextDouble() * 14), ([TimeSpan]::FromSeconds(2 + $Random.NextDouble() * 3))
            $Drift.AutoReverse = $true
            $Drift.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
            foreach ($Animation in $Fall, $Drift) { [System.Windows.Media.Animation.Timeline]::SetDesiredFrameRate($Animation, 30) }
            $Flake.BeginAnimation([System.Windows.Controls.Canvas]::TopProperty, $Fall)
            $Flake.BeginAnimation([System.Windows.Controls.Canvas]::LeftProperty, $Drift)
        }
    })
}

# --- System summary and warnings ---
$Ui.EngineBadge.Text = "Running on $EngineLabel"
$Ui.EngineBadge.ToolTip = $CurrentExe
$Ui.VersionRun.Text = "Version $ScriptVersion  $([char]0x2022)  "
# Opened through Explorer so the browser runs as the signed-in user, not as administrator like this window.
$Ui.RepoLink.Add_RequestNavigate({ param($LinkSender, $E) Start-Process -FilePath 'explorer.exe' -ArgumentList $E.Uri.AbsoluteUri; $E.Handled = $true })

# The Windows version, free space and warnings take about half a second to read, so they are filled in just after the
# window first appears (see ContentRendered below) instead of keeping it from showing.
# The computer card's top: the name, an "Over the network" badge for another computer, Windows ($Os: its name, or what
# is going on, such as "Connecting..."), and the Windows drive with a bar of how full it is (when $Free is given).
function Set-ComputerLine([string]$Name, [string]$Os, $Free = $null, $Size = $null, [string]$Drive = '', [switch]$Remote) {
    $Ui.SystemInfo.Text = $Name
    $Ui.RemoteBadge.Visibility = if ($Remote) { 'Visible' } else { 'Collapsed' }
    $Ui.OsText.Text = $Os
    if ($null -eq $Free) { $Ui.DrivePanel.Visibility = 'Collapsed'; return }
    $Ui.DrivePanel.Visibility = 'Visible'
    if ($Size) {
        $Ui.DriveText.Text = '{0:N1} GB free of {1:N0} GB on {2}' -f ($Free / 1GB), ($Size / 1GB), $Drive
        $Ui.DriveBar.Value = 100 * (1 - $Free / $Size)
        $Ui.DriveBar.Visibility = 'Visible'
    } else {
        $Ui.DriveText.Text = '{0:N1} GB free on {1}' -f ($Free / 1GB), $Drive
        $Ui.DriveBar.Visibility = 'Collapsed'
    }
    # Blue, amber when getting full, red when there is no longer room for the repairs (about 10 GB).
    $Ui.DriveBar.Foreground = New-Brush $(if ($Free -lt 10GB) { '#B42318' } elseif ($Size -and $Free / $Size -lt 0.15) { '#B54708' } else { '#0067C0' })
}
Set-ComputerLine $env:COMPUTERNAME 'Checking this computer...'
function Update-SystemSummary {
    $Os = Get-CimInstance -ClassName Win32_OperatingSystem
    $SystemDrive = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'" -ErrorAction SilentlyContinue
    $FreeText = if ($SystemDrive) { '{0:N1} GB free on {1}' -f ($SystemDrive.FreeSpace / 1GB), $env:SystemDrive } else { '' }
    # "Microsoft" is left out; the full name is in the tooltip.
    Set-ComputerLine $env:COMPUTERNAME "$("$($Os.Caption)" -replace '^Microsoft\s+', '') (build $($Os.BuildNumber))" $(if ($SystemDrive) { [double]$SystemDrive.FreeSpace }) $(if ($SystemDrive) { [double]$SystemDrive.Size }) $env:SystemDrive
    $Ui.SystemInfo.ToolTip = "$env:COMPUTERNAME  |  $($Os.Caption) (build $($Os.BuildNumber))  |  $FreeText"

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
    if (@(Get-PendingRestartReason).Count) {
        $Pending = @(Get-PendingRestartInfo)
        $Waiting = ($Pending | ForEach-Object { "  - $($_.Summary)" }) -join "`n"
        $Fresh = @($Pending | Where-Object { -not $_.Stuck })
        if ($Fresh.Count) {
            $Warnings += "Windows is waiting to restart to finish installing something. Restart the computer first, then run Windows Fix-Up, or some repairs may fail. $($Fresh[0].Advice)`nWaiting for:`n$Waiting"
        } else {
            # Every marker was already there before the last restart: restarting again will not clear it.
            $Warnings += "Windows still says it is waiting to restart, even though the computer has restarted since, so restarting again probably will not help. $($Pending[0].Advice)`nWaiting for:`n$Waiting"
        }
    }
    if ($SystemDrive -and $SystemDrive.FreeSpace -lt 10GB) {
        $Warnings += "Only $FreeText. Repairs and updates need about 10 GB: switch on 'Clean up junk files' (and 'Remove old Windows upgrade folders' if you can)."
    }
    if ($Warnings) {
        $Ui.WarningsText.Text = ($Warnings -join "`n")
        $Ui.WarningsPanel.Visibility = 'Visible'
    }
}
$Window.Add_ContentRendered({
    # Background priority: after the first frame is on screen. -ComputerName: then that computer is connected to.
    [void]$Window.Dispatcher.BeginInvoke([System.Windows.Threading.DispatcherPriority]::Background, [Action]{
        try { Update-SystemSummary } catch { }
        if ($ComputerName) {
            $First = @{ Name = $ComputerName; Credential = $Credential }
            $script:ComputerName = '' # (from here on, the computer chosen in the window counts)
            Start-RemoteProbe $First
        }
    })
    Start-UpdateCheck
})

# --- Another computer: repairs over PowerShell remoting ---
# "Other computer..." (or -ComputerName) connects to it and reads what the window shows about it ($RemoteProbeScript),
# in the background. Then the window repairs that computer: the line at the top and its warnings are about it, the
# optional fixes are those that fit it, and Start runs the repairs there ($RemoteFixUpScript). $script:Remote: Name,
# Credential and Info (what the probe read), or $null for this computer.
$script:Remote = $null
$script:RemoteRun = $null
function Set-FixUpTarget($Remote) {
    $script:Remote = $Remote
    $Ui.WarningsPanel.Visibility = 'Collapsed'
    $Ui.WarningsText.Text = ''
    if (-not $Remote) {
        $Ui.StartText.Text = 'Start Fix-Up'
        $Ui.RestartDetail.Text = 'A 60-second countdown that you can cancel.'
        $Ui.TargetButton.ToolTip = 'Repair another computer on your network, over PowerShell remoting'
        if ((Get-RunLogs).Count) { $Ui.HistoryButton.Visibility = 'Visible' }
        try { Update-SystemSummary } catch { }
    } else {
        $Info = $Remote.Info
        $Name = $Info.Computer
        $FreeText = if ($Info.Free) { '{0:N1} GB free on {1}' -f ($Info.Free / 1GB), $Info.Drive } else { '' }
        Set-ComputerLine $Name "$("$($Info.Caption)" -replace '^Microsoft\s+', '') (build $($Info.Build))" $(if ($Info.Free) { [double]$Info.Free }) $(if ($Info.Size) { [double]$Info.Size }) $Info.Drive -Remote
        $Ui.SystemInfo.ToolTip = "Repairs run on $Name, which Windows Fix-Up reaches over PowerShell remoting as $(if ($Remote.Credential) { $Remote.Credential.UserName } else { 'you' })."
        $Ui.StartText.Text = "Start Fix-Up on $Name"
        $Ui.RestartDetail.Text = "Restarts $Name after a 60-second countdown that you can cancel here."
        $Ui.TargetButton.ToolTip = "Repair this computer again, or another one"
        # Previous runs are this computer's; the logs of the other one's runs are copied to the Remote-logs folder.
        $Ui.HistoryButton.Visibility = 'Collapsed'
        $Warnings = @()
        if ($Info.SafeMode) { $Warnings += "$Name is in Safe Mode. Some repairs may not work until it restarts normally." }
        if ($Info.Battery) { $Warnings += "$Name is running on battery. Plug it in before starting." }
        if ([int]$Info.Build -lt 10240) { $Warnings += 'Windows Fix-Up is designed for Windows 10 and newer and will refuse to run on that computer.' }
        if (@($Info.Pending).Count) { $Warnings += "Windows is waiting to restart $Name to finish installing something ($(@($Info.Pending) -join ', ')). Restart it first, or some repairs may fail." }
        if ($Info.Free -and $Info.Free -lt 10GB) { $Warnings += "Only $FreeText. Repairs and updates need about 10 GB: switch on 'Clean up junk files'." }
        if ($Warnings) { $Ui.WarningsText.Text = ($Warnings -join "`n"); $Ui.WarningsPanel.Visibility = 'Visible' }
    }
    Update-OptionAvailability
}

# Connects to $Target (Name, Credential) in the background; the buttons wait meanwhile. Connected: the window repairs it.
# Not: what went wrong is shown, with the chance to change the name or the account.
function Start-RemoteProbe($Target) {
    $Before = @{ Os = $Ui.OsText.Text; Drive = $Ui.DrivePanel.Visibility }
    foreach ($Name in 'StartButton', 'TargetButton', 'PickStepsButton', 'DetailsButton') { $Ui[$Name].IsEnabled = $false }
    $Ui.OsText.Text = "Connecting to $($Target.Name)..."
    $Ui.DrivePanel.Visibility = 'Collapsed'
    $Runspace = [runspacefactory]::CreateRunspace()
    $Runspace.Open()
    $Shell = [PowerShell]::Create()
    $Shell.Runspace = $Runspace
    [void]$Shell.AddScript($RemoteProbeScript).AddArgument((Get-RemoteConnection $Target)).AddArgument($RemoteOpenFunction).AddArgument((Get-RemoteHelperText))
    $script:Probe = @{ Shell = $Shell; Runspace = $Runspace; Handle = $Shell.BeginInvoke(); Target = $Target; Before = $Before }
    $script:ProbeTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:ProbeTimer.Interval = [TimeSpan]::FromMilliseconds(200)
    $script:ProbeTimer.Add_Tick({
        $P = $script:Probe
        if (-not $P.Handle.IsCompleted) { return }
        $script:ProbeTimer.Stop()
        $Result = $null
        try { $Result = @($P.Shell.EndInvoke($P.Handle))[0] } catch { $Result = @{ Failed = $true; Reason = 'Other'; Message = "$($_.Exception.Message)" } }
        try { $P.Shell.Dispose(); $P.Runspace.Dispose() } catch { }
        foreach ($Name in 'StartButton', 'TargetButton', 'PickStepsButton', 'DetailsButton') { $Ui[$Name].IsEnabled = $true }
        if ($Result -and $Result.Info) {
            Set-FixUpTarget @{ Name = $P.Target.Name; Credential = $P.Target.Credential; Info = $Result.Info }
            return
        }
        $Ui.OsText.Text = $P.Before.Os
        $Ui.DrivePanel.Visibility = $P.Before.Drive
        if (-not $Result) { $Result = @{ Reason = 'Other'; Message = 'No answer.' } }
        $script:ProbeFailure = @{ Why = (Get-RemoteFailureText $Result $P.Target.Name); Target = $P.Target }
        # Asked again with what went wrong, once this tick is over (the dialog waits for an answer).
        [void]$Window.Dispatcher.BeginInvoke([action] { Select-FixUpTarget $script:ProbeFailure.Why $script:ProbeFailure.Target })
    })
    $script:ProbeTimer.Start()
}

# "Other computer...": which computer to repair. $Failure and $Tried: why connecting to $Tried failed.
function Select-FixUpTarget($Failure = $null, $Tried = $null) {
    $Shown = if ($Tried) { $Tried } else { $script:Remote }
    $Choice = Read-RemoteTarget -Owner $Window -Target $Shown -Failure $Failure -Local:([bool]$script:Remote) -Heading 'Repair another computer' `
        -Intro 'Windows Fix-Up can repair another computer on your network, over PowerShell remoting. It runs there as a scheduled task with full rights, so it keeps going if the connection drops, and copies its log back here when it ends. It takes an administrator account of that computer: your own works if both are in the same domain.'
    if (-not $Choice) { return }
    if ($Choice.Choice -eq 'Local') { Set-FixUpTarget $null; return }
    Start-RemoteProbe $Choice.Target
}
$Ui.TargetButton.Add_Click({ Select-FixUpTarget })

# Restarts the other computer (in 5 seconds there, with a message to whoever is signed in). Returns whether it worked.
function Invoke-RemoteRestart {
    $Name = $script:Remote.Name
    $Window.Cursor = [System.Windows.Input.Cursors]::Wait
    try {
        $Try = Open-FixUpSession (Get-RemoteConnection $script:Remote)
        if (-not $Try.Session) { throw (Get-RemoteFailureText $Try $Name).Title }
        try { Invoke-Command -Session $Try.Session -ErrorAction Stop -ScriptBlock { & shutdown.exe /r /t 5 /c 'Restarting to finish Windows Fix-Up...' 2>&1 } | Out-Null }
        finally { try { $Try.Session.Runspace.Dispose() } catch { } }
        return $true
    } catch {
        Show-Message "Could not restart ${Name}: $($_.Exception.Message)" -Icon Error -Title "Could not restart $Name" | Out-Null
        return $false
    } finally { $Window.ClearValue([System.Windows.FrameworkElement]::CursorProperty) }
}

# --- Update notice ---
# Once the window is up, GitHub is asked for the latest release (in the background, 15 seconds at most). If it is newer
# than this copy, "Update available" appears next to the GitHub link and opens the release page. Nothing is
# downloaded or installed, and when the computer is offline nothing shows.
$Ui.UpdateLink.Add_RequestNavigate({ param($LinkSender, $E) Start-Process -FilePath 'explorer.exe' -ArgumentList $E.Uri.AbsoluteUri; $E.Handled = $true })
function Start-UpdateCheck {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $Client = New-Object System.Net.WebClient
        $Client.Headers['User-Agent'] = 'Windows-Fix-Up' # GitHub's API refuses requests without one
        $Client.Headers['Accept'] = 'application/vnd.github+json'
        $script:UpdateCheck = @{ Task = $Client.DownloadStringTaskAsync('https://api.github.com/repos/bryceforsm/Windows-Fix-Up/releases/latest'); Client = $Client; Until = (Get-Date).AddSeconds(15) }
    } catch { return }
    $Timer = New-Object System.Windows.Threading.DispatcherTimer
    $Timer.Interval = [TimeSpan]::FromMilliseconds(500)
    $script:UpdateCheck.Timer = $Timer
    $Timer.Add_Tick({ Receive-UpdateCheck })
    $Timer.Start()
}
function Receive-UpdateCheck {
    $Check = $script:UpdateCheck
    if (-not $Check.Task.IsCompleted) {
        if ((Get-Date) -gt $Check.Until) { $Check.Timer.Stop(); try { $Check.Client.CancelAsync() } catch { } }
        return
    }
    $Check.Timer.Stop()
    if ($Check.Task.Status -ne 'RanToCompletion') { return }
    try {
        $Release = $Check.Task.Result | ConvertFrom-Json
        $Latest = [version]("$($Release.tag_name)" -replace '^v', '')
        if ($Latest -le [version]$ScriptVersion) { return }
        $Ui.UpdateRun.Text = 'Update available' # short: the title shares the line
        $Page = if ("$($Release.html_url)" -like 'https://github.com/bryceforsm/Windows-Fix-Up/*') { "$($Release.html_url)" } else { 'https://github.com/bryceforsm/Windows-Fix-Up/releases/latest' }
        $Ui.UpdateLink.NavigateUri = [uri]$Page
        $Ui.UpdateLink.ToolTip = "Open the release page on GitHub to download Windows Fix-Up $Latest (this copy is $ScriptVersion)"
        $Ui.UpdateNotice.Visibility = 'Visible'
    } catch { }
}

$Ui.AlwaysRunsText.Text = 'Every run does standard checks and repairs, such as repairing system files and the Windows image, and lists what it found at the end.'
$Ui.DefaultStepsLink.Add_Click({ Show-DefaultSteps })

# --- The restore point toggle (on unless -SkipRestorePoint was given) ---
$Ui.RestorePointLabel.Text = $RestorePointLabel
$Ui.RestorePointDetail.Text = $RestorePointDetail
$Ui.RestorePointNote.Text = "Caution: $RestorePointCaution"
$Ui.RestorePointCheck.IsChecked = -not $SkipRestorePoint
function Update-RestorePointState {
    $Ui.RestorePointNote.Visibility = if ($Ui.RestorePointCheck.IsChecked) { 'Collapsed' } else { 'Visible' }
}
$Ui.RestorePointCheck.Add_Click({ Update-RestorePointState })
Update-RestorePointState

# --- Option checkboxes ---
$CheckBoxes = @()
# Each group's heading: its icon, its name, and how many of its fixes are on (see Update-RestartState).
$GroupIcons = @{ 'Cleanup and performance' = 0xEC4A; 'Updates' = 0xE895; 'Network' = 0xE968; 'Browsers' = 0xE774; 'Security' = 0xEA18
    'Power' = 0xE945; 'Organization' = 0xE821; 'Advanced' = 0xE713; 'Other' = 0xE712 }
$GroupCounts = @{}
foreach ($Group in $GroupOrder) {
    $GroupOptions = @($Options | Where-Object { $_.Group -eq $Group })
    if (-not $GroupOptions) { continue }

    $Header = New-Object System.Windows.Controls.DockPanel
    $Header.Margin = New-Object System.Windows.Thickness(10, 16, 12, 4)
    $Count = New-Object System.Windows.Controls.TextBlock
    $Count.FontSize = 12
    $Count.FontWeight = [System.Windows.FontWeights]::SemiBold
    $Count.Foreground = New-Brush '#0067C0'
    $Count.VerticalAlignment = 'Center'
    [System.Windows.Controls.DockPanel]::SetDock($Count, 'Right')
    [void]$Header.Children.Add($Count)
    $GroupCounts[$Group] = $Count
    $Glyph = New-Object System.Windows.Controls.TextBlock
    $Glyph.Text = [string][char]$(if ($GroupIcons[$Group]) { $GroupIcons[$Group] } else { 0xE712 })
    $Glyph.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
    $Glyph.FontSize = 14
    $Glyph.Foreground = New-Brush '#0067C0'
    $Glyph.VerticalAlignment = 'Center'
    $Glyph.Margin = New-Object System.Windows.Thickness(0, 0, 10, 0)
    [System.Windows.Controls.DockPanel]::SetDock($Glyph, 'Left')
    [void]$Header.Children.Add($Glyph)
    $Name = New-Object System.Windows.Controls.TextBlock
    $Name.Text = $Group.ToUpper()
    $Name.FontFamily = $Window.FindResource('HeadingFont')
    $Name.FontSize = 12
    $Name.FontWeight = [System.Windows.FontWeights]::SemiBold
    $Name.Foreground = New-Brush '#0067C0'
    $Name.VerticalAlignment = 'Center'
    [void]$Header.Children.Add($Name)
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
            $CautionBlock.Foreground = New-Brush '#B54708'
            $CautionBlock.FontSize = 12
            $CautionBlock.TextWrapping = 'Wrap'
            $CautionBlock.Margin = New-Object System.Windows.Thickness(0, 3, 0, 0)
            $CautionGlyph = New-Object System.Windows.Documents.Run ([string][char]0xE7BA)
            $CautionGlyph.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
            $CautionGlyph.BaselineAlignment = 'Center'
            [void]$CautionBlock.Inlines.Add($CautionGlyph)
            $CautionRun = New-Object System.Windows.Documents.Run "  $($Opt.Caution)"
            [void]$CautionBlock.Inlines.Add($CautionRun)
            if ($Opt.Name -eq 'ScheduleMemoryTest') { $script:MemoryCautionRun = $CautionRun } # (see Update-OptionAvailability)
            [void]$Text.Children.Add($CautionBlock)
        }

        $CheckBox = New-Object System.Windows.Controls.CheckBox
        $CheckBox.Style = $Window.FindResource('OptionToggle')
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
    return @($CheckBoxes | Where-Object { $_.IsChecked -and $_.Tag.Available } | ForEach-Object { $_.Tag })
}

# Which optional fixes fit the computer being repaired (this one, or $script:Remote): the others are switched off and
# hidden, with their group headings when none of a group's fixes is left.
function Update-OptionAvailability {
    $Info = if ($script:Remote) { $script:Remote.Info } else { $null }
    # The memory test's length depends on the memory of the computer being repaired: in the option and in the summary
    # shown before starting.
    $MemoryCaution = Get-MemoryTestCaution $(if ($Info) { [double]$Info.Memory } else { Get-InstalledMemory })
    foreach ($Cb in @($CheckBoxes | Where-Object { $_.Tag.Name -eq 'ScheduleMemoryTest' })) { $Cb.Tag.Caution = $MemoryCaution }
    if ($script:MemoryCautionRun) { $script:MemoryCautionRun.Text = "  $MemoryCaution" }
    foreach ($Cb in $CheckBoxes) {
        $Cb.Tag.Available = Test-OptionFits $Cb.Tag.Name $Info
        if (-not $Cb.Tag.Available) { $Cb.IsChecked = $false }
    }
    Update-OptionFilter
    Update-RestartState
}

# Search: true when every word typed is somewhere in the text (any order, any case). "-ResetNetwork" finds the switch.
function Test-SearchMatch([string]$Text, [string]$Query) {
    foreach ($Word in @($Query.Trim() -split '\s+' | Where-Object { $_ })) {
        if ($Text.IndexOf($Word.TrimStart('-'), [StringComparison]::OrdinalIgnoreCase) -lt 0) { return $false }
    }
    return $true
}

# "Find an option": shows the optional fixes that match and the group headings above them. Switches stay as they are.
$OptionNoMatch = New-Object System.Windows.Controls.TextBlock
$OptionNoMatch.TextWrapping = 'Wrap'; $OptionNoMatch.Foreground = New-Brush '#6B7280'
$OptionNoMatch.Margin = New-Object System.Windows.Thickness(10, 14, 0, 0)
$OptionNoMatch.Visibility = 'Collapsed'
[void]$Ui.OptionsPanel.Children.Add($OptionNoMatch)
function Update-OptionFilter {
    $Query = $Ui.OptionSearch.Text
    $Header = $null; $HeaderUsed = $false; $Shown = 0
    foreach ($Child in @($Ui.OptionsPanel.Children)) {
        if ($Child -is [System.Windows.Controls.CheckBox]) {
            $Opt = $Child.Tag
            $Match = $Opt.Available -and (Test-SearchMatch "$($Opt.Label) $($Opt.Detail) $($Opt.Caution) $($Opt.Name) $($Opt.Group)" $Query)
            $Child.Visibility = if ($Match) { 'Visible' } else { 'Collapsed' }
            if ($Match) { $Shown++; $HeaderUsed = $true }
        } elseif ($Child -ne $OptionNoMatch) {
            if ($Header) { $Header.Visibility = if ($HeaderUsed) { 'Visible' } else { 'Collapsed' } }
            $Header = $Child; $HeaderUsed = $false
        }
    }
    if ($Header) { $Header.Visibility = if ($HeaderUsed) { 'Visible' } else { 'Collapsed' } }
    $OptionNoMatch.Text = "No optional fix matches `"$($Query.Trim())`". Standard steps always run: Choose steps lists them all."
    $OptionNoMatch.Visibility = if ($Shown) { 'Collapsed' } else { 'Visible' }
    $Ui.OptionsScroll.ScrollToTop()
}
$Ui.OptionSearch.Add_TextChanged({ Update-OptionFilter })
$Ui.OptionSearch.Add_PreviewKeyDown({ param($S, $E) if ($E.Key -eq 'Escape' -and $S.Text) { $S.Text = ''; $E.Handled = $true } })

function Update-RestartState {
    $Selected = @(Get-SelectedOptions)
    $Ui.SelectedCount.Text = "$($Selected.Count) of $(@($CheckBoxes | Where-Object { $_.Tag.Available }).Count) on"
    foreach ($Group in @($GroupCounts.Keys)) {
        $On = @($Selected | Where-Object { $_.Group -eq $Group }).Count
        $GroupCounts[$Group].Text = if ($On) { "$On on" } else { '' }
    }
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
    foreach ($Cb in $CheckBoxes) { $Cb.IsChecked = $Cb.Tag.Available -and $RecommendedOptions -contains $Cb.Tag.Name }
    Update-RestartState
})
$Ui.SelectAllButton.Add_Click({
    foreach ($Cb in $CheckBoxes) { if ($Cb.Tag.Available -and -not $OptionInfo[$Cb.Tag.Name].NotInAll) { $Cb.IsChecked = $true } }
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
$script:SummaryItems = New-Object System.Collections.ArrayList
$script:FinishedTitle = 'Windows Fix-Up finished.'
$script:InInventory = $false
$script:PickedRun = $false  # Only steps from the "Choose steps" window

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
        # 4 px down lines the icon up with the middle of the 13 px text beside it (measured).
        $Icon.Margin = New-Object System.Windows.Thickness(0, 4, 0, 0)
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

# The line printed at the end of every step: the current step is finished.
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

    # The verbose detail and the system inventory go to the log file only ("Open log file" shows them).
    if ($script:InInventory) {
        if ($Clean -like '*END OF SYSTEM INVENTORY*') { $script:InInventory = $false }
        return $null
    }
    if ($Clean -like '*SYSTEM INVENTORY (before any changes)*') {
        $script:InInventory = $true
        return '(System inventory saved to the log file. Use "Open log file" to see it.)'
    }
    if ($Clean -match $StepEndPattern) { Complete-CurrentStep }
    if ($Clean -match '^(VERBOSE|DEBUG): |^\s*\[detail\]') { return $null }

    if ($Clean -match $DismProgressPattern -or $Clean -match $SfcProgressPattern) {
        Set-StepProgress ([double]$Matches[1])
        return $null
    }
    if ($Clean -match $SummaryPattern) {
        [void]$script:SummaryItems.Add([PSCustomObject]@{ Level = $Matches[1]; Text = $Matches[2] })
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
    if ($Clean -eq '') {
        if ($script:LastLineBlank) { return $null }
        $script:LastLineBlank = $true
    } else {
        $script:LastLineBlank = $false
    }
    return $Clean
}

function Find-LogFile {
    if ($script:RemoteRun) { return $script:RemoteRun.State.LogCopy } # (copied here when the run there ends)
    if ($script:LogFile -and (Test-Path -LiteralPath $script:LogFile)) { return $script:LogFile }
    $Candidate = Get-ChildItem -LiteralPath $ScriptRoot -Filter 'Windows-Fix-Up_*.log' -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -ge $script:StartTime.AddSeconds(-10) } |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($Candidate) { $script:LogFile = $Candidate.FullName }
    return $script:LogFile
}

function Stop-FixUpProcess {
    if ($script:RemoteRun) { $script:RemoteRun.State.Stop = $true; return } # (stopped there by $RemoteFixUpScript)
    if ($script:Proc -and -not $script:Proc.HasExited) {
        # Kill the whole tree so SFC/DISM/etc. started by the script stop too.
        & taskkill.exe /PID $script:Proc.Id /T /F 2>&1 | Out-Null
    }
}

# -Picked: only these steps (from the "Choose steps" window), with the optional fixes they belong to switched on.
function Start-FixUp([object[]]$Picked) {
    if ($Picked) {
        $Selected = @($Picked | Where-Object { $_.Option } | ForEach-Object { $_.Option } | Sort-Object Name -Unique)
        $Switches = @($Selected | ForEach-Object { $_.Name })
        $Planned = @($Picked | ForEach-Object {
            [PSCustomObject]@{ Text = $_.Step.Text; Pattern = $_.Step.Pattern; State = 'Pending'; Icon = $null; Label = $null; Line = $_.Step.Line }
        })
        $Summary = if ($Planned.Count -eq 1) { "Run this step:`n" } else { "Run these $($Planned.Count) steps, in this order:`n" }
        $Summary += ($Planned | ForEach-Object { "  - $($_.Text)" }) -join "`n"
        $Cautions = @($Selected | Where-Object { $_.Caution } | ForEach-Object { "  - $($_.Caution)" })
        if ($Cautions) { $Summary += "`n`nPlease note:`n" + ($Cautions -join "`n") }
        $Where = if ($script:Remote) { " on $($script:Remote.Name)" } else { '' }
        $Answer = Show-Message "$Summary`n`nSome steps take a long time (SFC and DISM can take an hour). Save your work first." -Buttons YesNo -Icon Question -Title "Run the chosen steps$($Where)?" -YesText 'Run' -NoText 'Not now'
        if ($Answer -ne 'Yes') { return }
        $Switches += 'OnlySteps'
        $OnlyValue = ($Planned | ForEach-Object { $_.Line }) -join ','
        $WantRestart = $false # A restart after a step or two is the user's call: the Restart now button is there
        $script:PickedRun = $true
    } else {
        $Selected = Get-SelectedOptions
        $NoRestorePoint = -not $Ui.RestorePointCheck.IsChecked
        $Switches = @($Selected | ForEach-Object { $_.Name })
        if ($NoRestorePoint) { $Switches += 'SkipRestorePoint' }
        $Planned = @(Get-PlannedSteps ($Switches + @('Unattended', 'SkipInteractive')))

        $Summary = if ($Selected) { "Optional fixes:`n" + (($Selected | ForEach-Object { "  - $($_.Label)" }) -join "`n") } else { 'No optional fixes selected (standard repairs only).' }
        if ($NoRestorePoint) { $Summary += "`n`nNo restore point will be made." }
        $Cautions = @($Selected | Where-Object { $_.Caution } | ForEach-Object { "  - $($_.Caution)" })
        if ($NoRestorePoint) { $Cautions += "  - $RestorePointCaution" }
        $CautionText = if ($Cautions) { "`n`nPlease note:`n" + ($Cautions -join "`n") } else { '' }
        $StepCountText = if ($Planned.Count) { "That is $($Planned.Count) steps, which " } else { 'This ' }
        $Where = if ($script:Remote) { " on $($script:Remote.Name)" } else { '' }
        $Save = if ($script:Remote) { "Whoever uses $($script:Remote.Name) should save their work and close other programs first." } else { 'Save your work and close other programs first.' }
        $Answer = Show-Message "$Summary$CautionText`n`n$($StepCountText)can take several hours. $Save" -Buttons YesNo -Icon Question -Title "Start the repairs$($Where)?" -YesText 'Start' -NoText 'Not now'
        if ($Answer -ne 'Yes') { return }
        $WantRestart = [bool]$Ui.RestartCheck.IsChecked
        $script:PickedRun = $false
    }

    $script:Steps = $Planned
    $script:StepIndex = -1
    Show-StepList
    $Ui.StepsCount.Text = "0 of $($script:Steps.Count) done"
    $Ui.StatusDetail.Text = "$($script:Steps.Count) steps to run"

    $script:WantRestart = $WantRestart
    $script:StartTime = Get-Date

    $ArgList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$MainScript`"", '-Unattended', '-SkipInteractive')
    $ArgList += $Switches | ForEach-Object { if ($_ -eq 'OnlySteps') { "-OnlySteps $OnlyValue" } else { "-$_" } }

    if ($script:Remote) {
        # On the other computer: $RemoteFixUpScript copies this file there and runs it, and its output comes into the
        # queue as a local run's would. Its runspace is the reader that the poll waits for.
        $State = [hashtable]::Synchronized(@{ Stop = $false; Exited = $false; ExitCode = $null })
        $Runspace = [runspacefactory]::CreateRunspace()
        $Runspace.Open()
        $Shell = [PowerShell]::Create()
        $Shell.Runspace = $Runspace
        [void]$Shell.AddScript($RemoteFixUpScript).AddArgument($script:Queue).AddArgument($State).AddArgument((Get-RemoteConnection $script:Remote)).AddArgument($RemoteOpenFunction).AddArgument($MainScript).AddArgument((@($ArgList | Select-Object -Skip 7) -join ' ')).AddArgument((Join-Path $ScriptRoot 'Remote-logs'))
        $script:RemoteRun = @{ State = $State; Name = $script:Remote.Name }
        $script:Proc = $null
        $script:Readers = @([PSCustomObject]@{ Shell = $Shell; Runspace = $Runspace; Handle = $Shell.BeginInvoke() })
        $Started = "Started $($script:StartTime.ToString('g')) on $($script:Remote.Name)"
    } else {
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
        Show-Message $_.Exception.Message -Icon Error -Title 'Could not start the repairs' | Out-Null
        return
    }
    $script:Readers = @((Start-Reader $script:Proc.StandardOutput $script:Queue), (Start-Reader $script:Proc.StandardError $script:Queue))
    $Started = "Started $($script:StartTime.ToString('g'))"
    }

    [void][FixUpGui.Native]::SetThreadExecutionState($ES_CONTINUOUS -bor $ES_SYSTEM_REQUIRED)

    $Ui.SetupView.Visibility = 'Collapsed'
    $Ui.SetupButtons.Visibility = 'Collapsed'
    $Ui.StartButton.Visibility = 'Collapsed'
    $Ui.RunView.Visibility = 'Visible'
    $Ui.StopButton.Visibility = 'Visible'
    $Ui.OpenLogButton.Visibility = 'Visible'
    $Ui.RunDetailsButton.Visibility = 'Visible'
    $Ui.LogBox.AppendText("$Started with: $($ArgList[5..($ArgList.Count - 1)] -join ' ')`r`n`r`n")
    $Window.Title = if ($script:Remote) { "Windows Fix-Up - Running on $($script:Remote.Name)" } else { 'Windows Fix-Up - Running' }
    $PollTimer.Start()
}

# The findings the repairs print at the end ("[Summary] Warning: ..."), most important first.
$SummaryLook = [ordered]@{
    Problem = @{ Glyph = [char]0xE783; Color = '#B42318' }
    Warning = @{ Glyph = [char]0xE7BA; Color = '#B54708' }
    Note    = @{ Glyph = [char]0xE946; Color = '#0067C0' }
    OK      = @{ Glyph = [char]0xE73E; Color = '#107C10' }
}
function Show-Summary {
    if ($script:SummaryItems.Count -eq 0) { return }
    $Ui.SummaryList.Children.Clear()
    foreach ($Level in $SummaryLook.Keys) {
        foreach ($Item in @($script:SummaryItems | Where-Object { $_.Level -eq $Level })) {
            [void]$Ui.SummaryList.Children.Add((New-FindingRow $Level $Item.Text))
        }
    }
    $Ui.SummaryPanel.Visibility = 'Visible'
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
    $Ui.BackButton.Visibility = 'Visible'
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

    Show-Summary
    $Run = $script:RemoteRun
    $ExitCode = if ($Run) { $Run.State.ExitCode } else { $script:Proc.ExitCode }
    $On = if ($Run) { " on $($Run.Name)" } else { '' }
    $Machine = if ($Run) { $Run.Name } else { 'the computer' }
    if ($Run -and $Run.State.LogCopy) { $script:LogFile = $Run.State.LogCopy }
    if ($script:SawCompleted) {
        $NeedsAttention = @($script:SummaryItems | Where-Object { $_.Level -eq 'Problem' -or $_.Level -eq 'Warning' }).Count
        if ($NeedsAttention) {
            Set-StatusLook -Glyph ([char]0xE7BA) -Color '#B54708' -Background '#FEF0C7' -Card '#FFFCF5'
            $script:FinishedTitle = 'Windows Fix-Up finished. Some things need your attention.'
        } else {
            Set-StatusLook -Glyph ([char]0xE73E) -Color '#107C10' -Background '#E7F4E7' -Card '#F3FAF3'
            $script:FinishedTitle = 'Windows Fix-Up finished.'
        }
        $Ui.StatusTitle.Text = $script:FinishedTitle
        $Ui.StatusDetail.Text = if (@($script:SummaryItems | Where-Object { $_.Text -match 'CHKDSK' }).Count) { "Restart $Machine to finish the repairs (the disk check runs during the restart)." } elseif ($script:PickedRun) { "The chosen steps are done$On." } else { "Restart $Machine to finish the repairs." }
        if ($Run) { $Ui.StatusDetail.Text += $(if ($Run.State.LogCopy) { " Its log is copied here: $($Run.State.LogCopy)" } else { " Its log is on $($Run.Name), in $($Run.State.Dir)." }) }
        $Ui.RestartNowButton.Visibility = 'Visible'
        $Window.Title = "Windows Fix-Up - Finished$On"
        if ($script:WantRestart) { Start-RestartCountdown }
    } elseif ($script:UserStopped) {
        Set-StatusLook -Glyph ([char]0xE71A) -Color '#6B7280' -Background '#F1F2F4'
        $Ui.StatusTitle.Text = 'Stopped.'
        $Ui.StatusDetail.Text = "Windows Fix-Up was stopped$On before it finished. You can run it again at any time."
        $Window.Title = 'Windows Fix-Up - Stopped'
    } elseif ($Run -and $Run.State.Reason) {
        # Could not start there, or the connection stayed lost.
        Set-StatusLook -Glyph ([char]0xE783) -Color '#B42318' -Background '#FEE4E2' -Card '#FFF8F7'
        $Why = Get-RemoteFailureText @{ Reason = $Run.State.Reason; Message = $Run.State.Message } $Run.Name
        if ($Run.State.Reason -eq 'Lost') {
            $Ui.StatusTitle.Text = "Lost the connection to $($Run.Name)."
            $Ui.StatusDetail.Text = "The repairs may still be running there. When they end, their log is on $($Run.Name), in $($Run.State.Dir)."
        } else {
            $Ui.StatusTitle.Text = "Could not start Windows Fix-Up on $($Run.Name)."
            $Ui.StatusDetail.Text = "$($Why.Title). $($Run.State.Message)"
        }
        $Window.Title = 'Windows Fix-Up - Ended'
    } else {
        Set-StatusLook -Glyph ([char]0xE783) -Color '#B42318' -Background '#FEE4E2' -Card '#FFF8F7'
        $Ui.StatusTitle.Text = "Windows Fix-Up ended unexpectedly$On."
        $Ui.StatusDetail.Text = "Exit code $ExitCode. Check the log below or open the log file for details."
        $Window.Title = 'Windows Fix-Up - Ended'
    }
}

# Back to the setup page after a run, to choose more steps or other fixes. Clears what the last run showed.
function Reset-RunView {
    Stop-RestartCountdown
    $script:Proc = $null
    $script:RemoteRun = $null
    $script:Readers = @()
    $Line = $null; while ($script:Queue.TryDequeue([ref]$Line)) { }
    foreach ($Name in 'SawCompleted', 'UserStopped', 'LastLineBlank', 'Finished', 'InInventory', 'PickedRun') { Set-Variable -Scope Script -Name $Name -Value $false }
    $script:Steps = @(); $script:StepIndex = -1; $script:StepPercent = $null; $script:LogFile = $null
    $script:SummaryItems.Clear(); $Ui.SummaryList.Children.Clear(); $Ui.SummaryPanel.Visibility = 'Collapsed'
    $Ui.LogBox.Clear()
    Set-StatusLook -Glyph ([char]0xE895) -Color '#0067C0' -Background '#E8F1FB'
    $Ui.StatusCard.ClearValue([System.Windows.Controls.Border]::BackgroundProperty)
    $Ui.StatusTitle.Text = 'Starting...'; $Ui.StatusDetail.Text = ''; $Ui.StepNote.Text = ''; $Ui.ElapsedText.Text = ''
    $Ui.Progress.IsIndeterminate = $true; $Ui.Progress.Value = 0
    $Ui.RunHint.Visibility = 'Visible'
    foreach ($Name in 'RunView', 'StopButton', 'OpenLogButton', 'RunDetailsButton', 'BackButton', 'CloseButton', 'RestartNowButton') { $Ui[$Name].Visibility = 'Collapsed' }
    foreach ($Name in 'SetupView', 'SetupButtons', 'StartButton') { $Ui[$Name].Visibility = 'Visible' }
    if (-not $script:Remote -and (Get-RunLogs).Count) { $Ui.HistoryButton.Visibility = 'Visible' }
    $Window.Title = 'Windows Fix-Up'
    Update-WindowDensity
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
    $Ui.StatusTitle.Text = $script:FinishedTitle
}

function Invoke-Restart {
    $RestartTimer.Stop()
    if ($script:RemoteRun) {
        # The other computer restarts; this window stays.
        $Ui.CancelRestartButton.Visibility = 'Collapsed'
        if (Invoke-RemoteRestart) {
            $Ui.StatusTitle.Text = "$($script:RemoteRun.Name) is restarting."
            $Ui.RestartNowButton.Visibility = 'Collapsed'
        } else { $Ui.StatusTitle.Text = $script:FinishedTitle }
        return
    }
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
    $Exited = if ($script:RemoteRun) { $script:RemoteRun.State.Exited } else { $script:Proc.HasExited }
    if ($Exited -and $ReadersDone -and $script:Queue.IsEmpty) {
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
    $On = if ($script:RemoteRun) { " on $($script:RemoteRun.Name)" } else { '' }
    $Answer = Show-Message "The current step$On will be interrupted. It is safe to run Windows Fix-Up again later." -Buttons YesNo -Icon Warning -Title "Stop Windows Fix-Up$On now?" -YesText 'Stop' -NoText 'Keep running'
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
    } elseif ($script:RemoteRun) {
        Show-Message "The log is on $($script:RemoteRun.Name), in $(if ($script:RemoteRun.State.Dir) { $script:RemoteRun.State.Dir } else { 'a folder of Program Files\Windows-Fix-Up\Remote' }). It is copied here, to $(Join-Path $ScriptRoot 'Remote-logs'), when the repairs end." -Title 'The log is on the other computer' | Out-Null
    } else {
        Show-Message "Logs are saved in:`n$ScriptRoot" -Title 'No log file yet' | Out-Null
    }
})
$Ui.RestartNowButton.Add_Click({ Invoke-Restart })
$Ui.CancelRestartButton.Add_Click({ Stop-RestartCountdown })
$Ui.CloseButton.Add_Click({ $Window.Close() })
$Ui.BackButton.Add_Click({ Reset-RunView })

# --- System details: a read-only look at what could be breaking Windows ---
# Collected in the background (nothing is changed) and shown section by section in its own window. Each item is
# OK, Info, Note, Warning or Problem with a plain explanation; warnings and problems are also listed at the top.
$DiagnosticsScript = @'
$Queue = $args[0] # (not param(): a function is put in front of this script)
# The checks to run, by name: all when empty. The window's live updates run a few of them again and again.
$OnlyChecks = @($args[1] | Where-Object { $_ })
# When a few copies of this script run side by side, they share this list: each check is run by the first copy to
# reach it, and the others skip it.
$Claims = $args[2]
$script:Check = ''
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$script:Section = ''
function Start-Section([string]$Name) { $script:Section = $Name; $Queue.Enqueue(@{ Kind = 'Section'; Section = $Name }) }
# -Fields: labeled values shown under the row, each one copyable on its own (New-Field 'IPv4' '192.168.1.42'). A field
# without a label is one line of a list (group members, connections). -Map: a disk's partitions, drawn as a bar (see
# Invoke-Check 'Partitions'). -Table: tab-separated text for "Copy as a table" (it pastes into Excel). -Probe: the row
# gets a "Find switch port and VLAN" button (wired adapters). -Usage: a drive's size and free space, drawn as a bar. -Tip: shown when the
# mouse is over the row's name (a program's file); a field can have one too (New-Field -Tip). -Action: the row gets a button
# that finds out more when clicked (Kind: see $DetailActions in the window's code).
function Add-Item([string]$Name, [string]$Value, [string]$Level = 'Info', [string]$Detail = '', $Fields = $null, $Map = $null, [string]$Table = '', $Probe = $null, $Usage = $null, [string]$Tip = '', $Action = $null) {
    $Queue.Enqueue(@{ Kind = 'Item'; Section = $script:Section; Check = $script:Check; Name = $Name; Value = $Value; Level = $Level; Detail = $Detail.Trim(); Fields = @($Fields | Where-Object { $_ }); Map = $Map; Table = $Table; Probe = $Probe; Usage = $Usage; Tip = $Tip.Trim(); Action = $Action })
}
# A field: a label and a value, and maybe a tip (shown on hover) and a share (0-1, drawn as a bar after the value).
function New-Field([string]$Label, [string]$Value, [string]$Tip = '', [double]$Share = -1) { if ("$Value".Trim()) { $F = @{ Label = $Label; Value = "$Value".Trim() }; if ($Tip.Trim()) { $F.Tip = $Tip.Trim() }; if ($Share -ge 0) { $F.Share = [Math]::Round([Math]::Min(1.0, $Share), 2) }; $F } }
# A key (BitLocker recovery key, Windows product key): the window shows it only on request, and the text report never
# contains it.
function Add-KeyItem([string]$Name, [string]$Value, [string]$Level, [string]$Detail, [string]$Key) {
    $Queue.Enqueue(@{ Kind = 'Item'; Section = $script:Section; Check = $script:Check; Name = $Name; Value = $Value; Level = $Level; Detail = $Detail.Trim(); RecoveryKey = $Key })
}
function Invoke-Check([string]$Name, [scriptblock]$Block) {
    if ($OnlyChecks.Count -and $OnlyChecks -notcontains $Name) { return }
    if ($Claims -and -not $Claims.TryAdd($Name, $true)) { return }
    $script:Check = $Name # each item names the check that made it, so the window can replace a check's rows
    try { & $Block } catch { Add-Item $Name "Could not be read ($($_.Exception.Message))" 'Info' }
}
function Format-Size([double]$Bytes) {
    if ($Bytes -ge 1TB) { return '{0:N1} TB' -f ($Bytes / 1TB) }
    if ($Bytes -ge 1GB) { return '{0:N1} GB' -f ($Bytes / 1GB) }
    return '{0:N0} MB' -f ($Bytes / 1MB)
}
function Format-Age([datetime]$When) {
    $Days = ((Get-Date) - $When).TotalDays
    if ($Days -lt 1) { return 'today' }
    if ($Days -lt 2) { return 'yesterday' }
    if ($Days -lt 60) { return "$([int][Math]::Floor($Days)) days ago" }
    if ($Days -lt 730) { return "$([int]($Days / 30.4)) months ago" }
    return "$([Math]::Round($Days / 365.25, 1)) years ago"
}
function Get-Events([hashtable]$Filter, [int]$Max = 500) { return @(Get-WinEvent -FilterHashtable $Filter -MaxEvents $Max -ErrorAction SilentlyContinue) }
function Get-TopList($Groups, [int]$First = 6) { return (($Groups | Sort-Object Count -Descending | Select-Object -First $First | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ', ') }
# The program file named in an event (Application Error, Application Hang): its first value that is a full .exe path.
function Get-EventExePath($Event) { "$(@($Event.Properties | ForEach-Object { "$($_.Value)" } | Where-Object { $_ -match '^[A-Za-z]:\\.+\.exe$' })[0])" }
# A field per group, in Get-TopList's order, with the program's file: programs with the same or a vague name can be told apart.
function Get-PathFields($Groups, [int]$First = 6) {
    @(foreach ($G in @($Groups | Sort-Object Count -Descending | Select-Object -First $First)) {
        $Paths = @($G.Group | ForEach-Object { Get-EventExePath $_ } | Where-Object { $_ } | Select-Object -Unique)
        if ($Paths) { New-Field $G.Name ($Paths -join '; ') }
    })
}
# The file of a running process, or '' where Windows does not tell (protected and system processes).
function Get-ProcessPath($Process) { try { "$($Process.Path)" } catch { '' } }
# The members of a local group, found by its SID (its name depends on the language): Name (the account, or the SID when
# the account no longer exists) and Sid.
function Get-GroupMembers([string]$GroupSid) {
    $G = Get-CimInstance Win32_Group -Filter "LocalAccount=True AND SID='$GroupSid'" -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $G) { return @() }
    @(@(([ADSI]"WinNT://$env:COMPUTERNAME/$($G.Name),group").psbase.Invoke('Members')) | ForEach-Object {
        try { $Sid = New-Object Security.Principal.SecurityIdentifier ([byte[]]$_.GetType().InvokeMember('objectSid', 'GetProperty', $null, $_, $null), 0) } catch { return }
        $Name = try { $Sid.Translate([Security.Principal.NTAccount]).Value } catch { $Sid.Value }
        [PSCustomObject]@{ Name = $Name; Sid = $Sid.Value }
    })
}
$Since30 = (Get-Date).AddDays(-30); $Since14 = (Get-Date).AddDays(-14); $Since7 = (Get-Date).AddDays(-7)
# Windows Fix-Up's own runs (written by Save-RunTime). A run without an end (stopped, or still running) counts for 4 hours.
$FixUpRuns = @(Get-Content -LiteralPath (Join-Path $env:ProgramData 'Windows-Fix-Up\Fix-Up-runs.txt') -ErrorAction SilentlyContinue | ForEach-Object {
    $Parts = "$_" -split "`t"
    try {
        $Start = [datetime]::ParseExact($Parts[0], 's', [Globalization.CultureInfo]::InvariantCulture)
        $End = if ($Parts.Count -gt 1 -and $Parts[1]) { [datetime]::ParseExact($Parts[1], 's', [Globalization.CultureInfo]::InvariantCulture) } else { $Start.AddHours(4) }
        [PSCustomObject]@{ Start = $Start; End = $End.AddMinutes(2) }
    } catch { }
})
function Test-DuringFixUp([datetime]$When) {
    foreach ($Run in $FixUpRuns) { if ($When -ge $Run.Start -and $When -le $Run.End) { return $true } }
    return $false
}
# Of the events a check lists, those from while Windows Fix-Up was running: they stay listed, and this sentence says
# how many and why (its repairs restart services, re-register apps and work the drive hard). '' when there are none.
function Get-DuringFixUpText($Events, [string]$Why) {
    $Own = @($Events | Where-Object { Test-DuringFixUp $_.TimeCreated } | Sort-Object TimeCreated -Descending)
    if (-not $Own) { return '' }
    $Count = if ($Own.Count -eq @($Events).Count) { $(if ($Own.Count -eq 1) { 'It' } else { "All $($Own.Count)" }) } else { "$($Own.Count) of them" }
    " $Count happened while Windows Fix-Up was running ($(if ($Own.Count -gt 1) { 'last ' })on $($Own[0].TimeCreated.ToString('g'))): $Why"
}
# The signed-in user. Windows Fix-Up runs as administrator, perhaps as another account, so HKCU, the drive mappings and
# the profile folder of this process may not be theirs: their SID, their registry hive (loaded while they are signed in)
# and their profile folder.
$UserSid = try { (New-Object System.Security.Principal.NTAccount (Get-CimInstance Win32_ComputerSystem).UserName).Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $null }
$UserHive = if ($UserSid -and (Test-Path -LiteralPath "Registry::HKEY_USERS\$UserSid")) { "Registry::HKEY_USERS\$UserSid" } else { $null }
$UserProfile = if ($UserSid) { (Get-ItemProperty -LiteralPath "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList\$UserSid" -ErrorAction SilentlyContinue).ProfileImagePath } else { $null }
# Whether an organization manages the computer: joined to a domain or to Microsoft Entra ID, or enrolled in device
# management (Intune or another MDM). Checks that would call organization settings suspicious ask this first.
function Get-Management {
    if ($script:Management) { return $script:Management }
    $Cs = Get-CimInstance Win32_ComputerSystem
    $Dsreg = (& dsregcmd.exe /status 2>$null | Out-String)
    # Windows has built-in enrollments of its own (Local Authority, Cloud Authority, ...) on every computer: a real one
    # (Intune or another management service) names the account and the server it enrolled with.
    $Mdm = @(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Enrollments' -ErrorAction SilentlyContinue | ForEach-Object { Get-ItemProperty -LiteralPath $_.PSPath } |
        Where-Object { $_.ProviderID -and [int]$_.EnrollmentState -eq 1 -and ($_.UPN -or $_.DiscoveryServiceFullURL) } | ForEach-Object {
            [PSCustomObject]@{ Provider = $(if ($_.ProviderID -eq 'MS DM Server') { 'Microsoft Intune' } else { "$($_.ProviderID)" }); Account = "$($_.UPN)" }
        } | Sort-Object Provider -Unique)
    $script:Management = [PSCustomObject]@{
        Domain  = $(if ($Cs.PartOfDomain) { "$($Cs.Domain)" } else { '' })
        Entra   = $Dsreg -match 'AzureAdJoined\s*:\s*YES'
        Mdm     = $Mdm
        Managed = [bool]($Cs.PartOfDomain -or ($Dsreg -match 'AzureAdJoined\s*:\s*YES') -or $Mdm)
    }
    return $script:Management
}

# ---------------------------------------------------------------------------
Start-Section 'Computer and Windows'
Invoke-Check 'Computer' {
    $Cs = Get-CimInstance Win32_ComputerSystem
    $Member = if ($Cs.PartOfDomain) { New-Field 'Domain' $Cs.Domain } else { New-Field 'Workgroup' $Cs.Workgroup }
    # Makers that leave a field empty fill it with a placeholder; a computer someone built has them all over.
    $Placeholder = '^(0+|To be filled by O\.?E\.?M\.?|Default string|System (Product Name|Serial Number|Version)|Chassis Serial Number|Base Board Serial Number|None|N/A|Not Specified|Not Applicable|Invalid|\.+|\s*)$'
    $Board = Get-CimInstance Win32_BaseBoard | Select-Object -First 1
    $BoardName = "$($Board.Manufacturer) $($Board.Product)".Trim()
    $Model = if ("$($Cs.Model)".Trim() -notmatch $Placeholder) { "$($Cs.Manufacturer) $($Cs.Model)".Trim() } elseif ($BoardName) { "Custom-built, motherboard $BoardName" } else { "$($Cs.Manufacturer)".Trim() }
    # Joined to an organization's Microsoft Entra ID (work or school), from dsregcmd (its labels are not translated).
    $Join = @{}
    foreach ($Line in @(& dsregcmd.exe /status 2>$null)) { if ($Line -match '^\s*(AzureAdJoined|WorkplaceJoined|TenantName)\s*:\s*(.+?)\s*$') { $Join[$Matches[1]] = $Matches[2] } }
    $Entra = if ($Join.AzureAdJoined -eq 'YES') { "Joined$(if ($Join.TenantName) { " ($($Join.TenantName))" })" } else { '' }
    $Workplace = if ($Join.WorkplaceJoined -eq 'YES') { 'Added (a work or school account is signed in)' } else { '' }
    Add-Item 'Computer' $Model 'Info' '' -Fields @((New-Field 'Computer name' $env:COMPUTERNAME), $Member, (New-Field 'Microsoft Entra ID' $Entra), (New-Field 'Work or school account' $Workplace))
    $Bios = Get-CimInstance Win32_BIOS
    $Serial = "$($Bios.SerialNumber)".Trim()
    if ($Serial -match $Placeholder) { $Serial = "$((Get-CimInstance Win32_SystemEnclosure).SerialNumber)".Trim() }
    if ($Serial -notmatch $Placeholder) {
        Add-Item 'Serial number' $Serial 'Info' 'Also called the service tag. The computer maker asks for it for warranty, repairs and drivers.'
    } elseif ("$($Board.SerialNumber)".Trim() -notmatch $Placeholder) {
        $BoardSerial = "$($Board.SerialNumber)".Trim()
        Add-Item 'Serial number' $BoardSerial 'Info' "The motherboard's serial number$(if ($BoardName) { " ($BoardName)" }): the computer has none of its own, and this is the one the motherboard's maker asks for."
    } else {
        Add-Item 'Serial number' 'Not set by the maker' 'Info' 'Look for a sticker on the bottom or the back of the computer, or on the box.'
    }
    $Date = $Bios.ReleaseDate
    $Version = "$($Bios.SMBIOSBIOSVersion)".Trim()
    $Facts = @((New-Field 'Released' $(if ($Date) { "$($Date.ToString('yyyy-MM-dd')) ($(Format-Age $Date))" })), (New-Field 'Maker' $Bios.Manufacturer))
    if ($Date -and $Date -lt (Get-Date).AddYears(-4)) {
        Add-Item 'BIOS / firmware' $Version 'Note' 'Firmware this old can lack fixes for sleep, battery and stability problems. The computer maker''s website or support app has updates.' -Fields $Facts
    } else {
        Add-Item 'BIOS / firmware' $Version 'Info' '' -Fields $Facts
    }
}
Invoke-Check 'Windows' {
    $Os = Get-CimInstance Win32_OperatingSystem -Property Caption, InstallDate, LastBootUpTime, OSArchitecture
    $Cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $Version = if ($Cv.DisplayVersion) { $Cv.DisplayVersion } else { $Cv.ReleaseId }
    $WindowsText = "$($Os.Caption) $Version (build $($Cv.CurrentBuild).$($Cv.UBR), $($Os.OSArchitecture))"
    Add-Item 'Windows' $WindowsText 'Info' '' -Fields @(
        (New-Field 'Edition' ($Os.Caption -replace '^Microsoft\s+', ''))
        (New-Field 'Version' $Version)
        (New-Field 'Build' "$($Cv.CurrentBuild).$($Cv.UBR)")
        (New-Field 'Installed' "$($Os.InstallDate.ToString('yyyy-MM-dd')) ($(Format-Age $Os.InstallDate))")
        (New-Field 'Product ID' $Cv.ProductId)
    )
    $Up = (Get-Date) - $Os.LastBootUpTime
    # Fast Startup works only with hibernation on; with hibernation off its switch stays on but does nothing.
    $FastStartup = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction SilentlyContinue).HiberbootEnabled -eq 1 -and (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction SilentlyContinue).HibernateEnabled -ne 0
    $UpText = '{0} days {1} hours (since {2})' -f [int][Math]::Floor($Up.TotalDays), $Up.Hours, $Os.LastBootUpTime.ToString('g')
    if ($Up.TotalDays -ge 14) {
        Add-Item 'Time since restart' $UpText 'Warning' ('Windows has not restarted in a long time, and a restart clears many problems. Use Restart, not Shut down' + $(if ($FastStartup) { ': with Fast Startup on, shutting down does not fully restart Windows.' } else { '.' }))
    } else {
        Add-Item 'Time since restart' $UpText 'Info' $(if ($FastStartup) { 'Fast Startup is on: only Restart fully restarts Windows; Shut down does not.' } else { '' })
    }
    $Pending = @(Get-PendingRestartInfo)
    foreach ($P in $Pending) {
        $Value = if ($P.Stuck) { "Still waiting after a restart: $($P.Summary)" } else { "Waiting to restart: $($P.Summary)" }
        Add-Item 'Pending restart' $Value $(if ($P.Stuck) { 'Problem' } else { 'Warning' }) $P.Advice
    }
    if (-not $Pending) { Add-Item 'Pending restart' 'None' 'OK' }
}
# How long this version of Windows gets security updates, from Microsoft's release information: each version of Home
# and Pro (also Pro Education and Pro for Workstations) gets 24 months, of Enterprise and Education 36, and the LTSC
# editions have their own dates. Add each new version here when Microsoft publishes it.
Invoke-Check 'Windows support' {
    $Os = Get-CimInstance Win32_OperatingSystem -Property Caption, ProductType
    if ($Os.ProductType -ne 1) { return } # Windows Server has a lifecycle of its own
    $Cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $Build = [int]$Cv.CurrentBuild
    $Edition = "$($Cv.EditionID)"
    $Version = if ($Cv.DisplayVersion) { "$($Cv.DisplayVersion)" } else { "$($Cv.ReleaseId)" }
    $Iot = $Edition -like 'IoT*'
    $Long = $Edition -match '^(Enterprise|Education|IoTEnterprise|ServerRdsh)' # 36 months (ServerRdsh: Enterprise multi-session)
    $Name = ''; $End = $null
    if ($Edition -match '^(IoT)?EnterpriseSN?$') {
        # Long-Term Servicing Channel: by build. Dates: Enterprise, IoT Enterprise.
        $Ltsc = @{
            14393 = @('Windows 10 Enterprise LTSB 2016', '2026-10-13', '2026-10-13')
            17763 = @('Windows 10 Enterprise LTSC 2019', '2029-01-09', '2029-01-09')
            19044 = @('Windows 10 Enterprise LTSC 2021', '2027-01-12', '2032-01-13')
            26100 = @('Windows 11 Enterprise LTSC 2024', '2029-10-09', '2034-10-10')
        }
        $D = $Ltsc[$Build]
        if ($D) { $Name = if ($Iot) { $D[0] -replace 'Enterprise', 'IoT Enterprise' } else { $D[0] }; $End = [datetime]$D[$(if ($Iot) { 2 } else { 1 })] }
    } elseif ($Build -ge 22000) {
        # Windows 11. Dates: Home and Pro, Enterprise and Education.
        $Win11 = @{
            '21H2' = @('2023-10-10', '2024-10-08'); '22H2' = @('2024-10-08', '2025-10-14'); '23H2' = @('2025-11-11', '2026-11-10')
            '24H2' = @('2026-10-13', '2027-10-12'); '25H2' = @('2027-10-12', '2028-10-10'); '26H2' = @('2028-10-10', '2029-10-09')
        }
        $D = $Win11[$Version]
        $Name = "Windows 11 $Version"
        if ($D) { $End = [datetime]$D[$(if ($Long) { 1 } else { 0 })] }
    } else {
        # Windows 10: version 22H2 was the last; every version ended by 2025-10-14.
        $Win10 = @{ '21H2' = @('2023-06-13', '2024-06-11'); '22H2' = @('2025-10-14', '2025-10-14') }
        $D = $Win10[$Version]
        $Name = "Windows 10 $Version"
        $End = if ($D) { [datetime]$D[$(if ($Long) { 1 } else { 0 })] } else { [datetime]'2023-05-09' } # (older versions: ended by then)
    }
    $Edition = $Os.Caption -replace '^Microsoft\s+Windows\s+\d+\s*', ''
    if (-not $End) {
        Add-Item 'Windows support' "Not known for $Name" 'Info' 'This version of Windows is newer than this version of Windows Fix-Up knows. Settings > Windows Update shows whether updates arrive.'
        return
    }
    $Fields = @((New-Field 'Version' $(if ($Name -match 'LTS[BC]') { $Name } else { "$Name $Edition".Trim() })), (New-Field 'Security updates until' $End.ToString('yyyy-MM-dd')))
    $Left = ($End - (Get-Date)).TotalDays
    if ($Left -lt 0) {
        # Windows 10 22H2 can still get updates through Extended Security Updates (ESU): an ESU license is then active.
        $Esu = $null
        if ($Build -lt 22000) { $Esu = Get-CimInstance -ClassName SoftwareLicensingProduct -Filter "Name LIKE '%ESU%' AND LicenseStatus=1" -ErrorAction SilentlyContinue | Select-Object -First 1 }
        if ($Esu) {
            Add-Item 'Windows support' "Extended Security Updates ($Name)" 'Note' "Windows 10 itself stopped getting security updates on $($End.ToString('yyyy-MM-dd')); this computer gets them through Extended Security Updates (ESU) for a while longer. Plan the move to Windows 11 or a new computer." ($Fields + @(New-Field 'ESU license' "$($Esu.Name)"))
        } elseif ($Build -ge 22000) {
            Add-Item 'Windows support' "Ended $($End.ToString('yyyy-MM-dd')) ($Name)" 'Warning' "This version of Windows no longer gets security updates. Install the newer version: Settings > Windows Update offers it (Check for updates, then Download and install). If it does not, Microsoft's Windows 11 Installation Assistant installs it, keeping files and programs." $Fields
        } else {
            Add-Item 'Windows support' "Ended $($End.ToString('yyyy-MM-dd')) ($Name)" 'Warning' 'Windows 10 no longer gets security updates, so new security holes stay open. Upgrade to Windows 11 if the computer can (see Windows 11 compatibility), or enroll in Extended Security Updates (Settings > Windows Update) for a while longer.' $Fields
        }
    } elseif ($Left -le 120) {
        Add-Item 'Windows support' "Ends $($End.ToString('yyyy-MM-dd')) ($Name)" 'Note' "Security updates for this version end in $([int][Math]::Ceiling($Left)) days. Before then, install the newer version from Settings > Windows Update." $Fields
    } else {
        Add-Item 'Windows support' "Until $($End.ToString('yyyy-MM-dd')) ($Name)" 'OK' '' $Fields
    }
}
Invoke-Check 'Activation' {
    $Lic = Get-CimInstance -ClassName SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL AND ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f'" | Select-Object -First 1
    if ($Lic) {
        if ($Lic.LicenseStatus -eq 1) { Add-Item 'Activation' 'Activated' 'OK' }
        else { Add-Item 'Activation' "Not activated (status $($Lic.LicenseStatus))" 'Warning' 'Some settings are locked and Windows shows reminders until it is activated.' }
    }
}
Invoke-Check 'Language and region' {
    $Ui = (Get-UICulture).DisplayName
    $Languages = try { @(Get-WinUserLanguageList -ErrorAction Stop | ForEach-Object { $_.Autonym }) } catch { @() }
    $Zone = Get-TimeZone
    $Offset = $Zone.GetUtcOffset((Get-Date))
    $OffsetText = 'UTC{0}{1:hh\:mm}' -f $(if ($Offset -lt [TimeSpan]::Zero) { '-' } else { '+' }), $Offset
    $ZoneName = $Zone.DisplayName -replace '^\(UTC[^)]*\)\s*', ''
    Add-Item 'Language and region' "$Ui, $($Zone.Id)" 'Info' '' -Fields @(
        (New-Field 'Display language' $Ui)
        (New-Field 'Languages and keyboards' ($Languages -join ', '))
        (New-Field 'Region format' (Get-Culture).DisplayName)
        (New-Field 'Time zone' "$ZoneName ($OffsetText)")
    )
}
Invoke-Check 'Product key' {
    # Computers sold with Windows have its key stored in the firmware; it is needed only if a reinstall does not activate by itself.
    $Sls = Get-CimInstance SoftwareLicensingService
    $Key = "$($Sls.OA3xOriginalProductKey)".Trim()
    if ($Key) {
        $Edition = "$($Sls.OA3xOriginalProductKeyDescription)" -replace '^\[\d+\]\s*', '' -replace '\s+OEM.*$', ''
        Add-KeyItem 'Product key' "Stored in this computer by its maker$(if ($Edition) { " ($Edition)" })" 'Info' 'After a reinstall Windows activates by itself, so this key is rarely needed. Keep a copy in case it does not.' $Key
    }
}
# Managed by work or school: which organization controls settings, so it is clear why some cannot be changed, and that
# resetting them may be undone or may break the organization's access.
Invoke-Check 'Management' {
    $M = Get-Management
    $Gpos = @(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Group Policy\State\Machine\GPO-List' -ErrorAction SilentlyContinue |
        ForEach-Object { (Get-ItemProperty -LiteralPath $_.PSPath).DisplayName } | Where-Object { $_ -and $_ -ne 'Local Group Policy' } | Select-Object -Unique)
    $Fields = @(
        if ($M.Domain) { New-Field 'Domain' $M.Domain }
        if ($M.Entra) { New-Field 'Microsoft Entra ID' 'Joined (work or school)' }
        foreach ($E in $M.Mdm) { New-Field 'Device management' "$($E.Provider)$(if ($E.Account) { " ($($E.Account))" })" }
        if ($Gpos) { New-Field 'Group Policy' "$($Gpos.Count) from the domain: $(($Gpos | Select-Object -First 8) -join ', ')$(if ($Gpos.Count -gt 8) { ', ...' })" }
    )
    if ($M.Managed) {
        $By = @(if ($M.Mdm) { ($M.Mdm | ForEach-Object Provider) -join ', ' }; if ($M.Domain) { "domain $($M.Domain)" }; if ($M.Entra -and -not $M.Mdm) { 'Microsoft Entra ID' }) -join ', '
        Add-Item 'Management' "Managed by an organization ($By)" 'Info' 'A work or school organization controls some settings, which is why they cannot be changed here. Resets of policies, network or Windows Update may be undone by it, or may cut off its access: check with its IT first.' $Fields
    } else {
        Add-Item 'Management' 'Not managed by an organization' 'OK' '' $Fields
    }
}
# Group Policy and device management, on computers an organization manages: when its settings last arrived, the parts
# that failed and recent errors. Group Policy needs the domain's servers (the office network, or VPN). A home computer
# has only local policy, which Update policies and Browser policies cover: no rows.
Invoke-Check 'Group Policy' {
    $M = Get-Management
    if ($M.Domain) {
        $State = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Group Policy\State\Machine\Extension-List'
        $Core = Get-ItemProperty -LiteralPath "$State\{00000000-0000-0000-0000-000000000000}" -ErrorAction SilentlyContinue
        $Last = if ($Core.EndTimeHi) { try { [datetime]::FromFileTime(([int64]$Core.EndTimeHi -shl 32) -bor ([int64]$Core.EndTimeLo -band 4294967295)) } catch { $null } } else { $null }
        # Each part (security settings, scripts, drive mappings, ...) keeps the result of its last run.
        $Failed = @(Get-ChildItem -LiteralPath $State -ErrorAction SilentlyContinue | ForEach-Object {
            $Code = [int64](Get-ItemProperty -LiteralPath $_.PSPath).Status
            if ($Code) {
                $Part = try { "$((Get-Item -LiteralPath "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\GPExtensions\$($_.PSChildName)").GetValue(''))" } catch { '' }
                '{0} (error 0x{1:X8})' -f $(if ($Part) { $Part } else { $_.PSChildName }), ($Code -band 4294967295)
            }
        })
        $Ev = Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-GroupPolicy'; Level = 1, 2; StartTime = $Since7 } 300
        $Fields = @(
            New-Field 'Last applied' $(if ($Last) { "$($Last.ToString('g')) ($(Format-Age $Last))" })
            foreach ($F in $Failed) { New-Field 'Failed part' $F }
            foreach ($G in @($Ev | Group-Object Id | Sort-Object Count -Descending | Select-Object -First 4)) { New-Field "Error $($G.Name) x$($G.Count)" (("$($G.Group[0].Message)" -split '(?<=\.)\s+')[0]) }
        )
        if ($Failed -or $Ev) {
            $Value = @(if ($Ev) { "$($Ev.Count) error(s) in 7 days" }; if ($Failed) { "$($Failed.Count) part(s) failed" }) -join ', '
            Add-Item 'Group Policy' $Value 'Warning' 'Some of the organization''s settings did not apply. Errors 1129, 1053 and 1055 mean the domain could not be reached (the office network or VPN); the others are for its IT. "gpupdate /force" in a command prompt tries again.' $Fields
        } elseif ($Last -and $Last -lt (Get-Date).AddDays(-14)) {
            Add-Item 'Group Policy' "Applied $(Format-Age $Last)" 'Note' 'The computer has not reached the domain for a while (it needs the office network or VPN), so the organization''s newest settings may not have arrived. Connect to it, then run "gpupdate /force" in a command prompt.' $Fields
        } else {
            Add-Item 'Group Policy' $(if ($Last) { "Applied $(Format-Age $Last)" } else { 'Applied' }) 'OK' '' $Fields
        }
    }
    if ($M.Mdm) {
        # Intune and other management services: the last time the computer checked in, and errors in the log of that.
        $Sync = @(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Provisioning\OMADM\Accounts' -ErrorAction SilentlyContinue | ForEach-Object {
            "$((Get-ItemProperty -LiteralPath "$($_.PSPath)\Protected\ConnInfo" -ErrorAction SilentlyContinue).ServerLastSuccessTime)"
        } | Where-Object { $_ -match '^\d{8}T\d{6}Z$' } | ForEach-Object { [datetime]::ParseExact($_, "yyyyMMdd'T'HHmmss'Z'", [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AssumeUniversal) } | Sort-Object -Descending)
        $Ev = Get-Events @{ LogName = 'Microsoft-Windows-DeviceManagement-Enterprise-Diagnostics-Provider/Admin'; Level = 1, 2; StartTime = $Since7 } 500
        $Fields = @(
            New-Field 'Last check-in' $(if ($Sync) { "$($Sync[0].ToString('g')) ($(Format-Age $Sync[0]))" })
            if ($Ev) { New-Field 'Errors (7 days)' "$($Ev.Count), the most: $(Get-TopList ($Ev | Group-Object Id) 4)" }
        )
        $Name = 'Device management check-in'
        if ($Sync -and $Sync[0] -lt (Get-Date).AddDays(-7)) {
            Add-Item $Name "Checked in $(Format-Age $Sync[0])" 'Warning' 'The computer has not checked in with the organization for over a week, so its settings, apps and security rules may be out of date. In Settings > Accounts > Access work or school, click the account > Info > Sync.' $Fields
        } elseif ($Ev) {
            Add-Item $Name "$(if ($Sync) { "Checked in $(Format-Age $Sync[0]), " })$($Ev.Count) error(s) in 7 days" 'Note' 'Some errors are normal (a setting this Windows edition does not have); many of the same are for the organization''s IT.' $Fields
        } else {
            Add-Item $Name $(if ($Sync) { "Checked in $(Format-Age $Sync[0])" } else { 'No errors' }) 'OK' '' $Fields
        }
    }
}
# Clock: a clock that is minutes off breaks secure websites, Windows Update, the Store and signing in. The offset is
# measured against time.windows.com (NTP), or the Date of a plain web page when NTP is blocked.
Invoke-Check 'Clock' {
    $Params = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\W32Time\Parameters' -ErrorAction SilentlyContinue
    $Svc = Get-CimInstance Win32_Service -Filter "Name='W32Time'"
    $AutoZone = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\tzautoupdate' -ErrorAction SilentlyContinue).Start
    $Offset = $null; $Against = ''
    try {
        $Udp = New-Object System.Net.Sockets.UdpClient
        $Udp.Client.ReceiveTimeout = 2000
        $Udp.Connect('time.windows.com', 123)
        $Packet = New-Object byte[] 48; $Packet[0] = 0x1B # SNTP request (version 3, client)
        $Sent = [DateTime]::UtcNow
        [void]$Udp.Send($Packet, 48)
        $Remote = New-Object System.Net.IPEndPoint ([System.Net.IPAddress]::Any), 0
        $Reply = $Udp.Receive([ref]$Remote)
        $Back = [DateTime]::UtcNow
        $Udp.Close()
        # Transmit timestamp: seconds and fraction since 1900, big-endian, at bytes 40-47.
        $Secs = [uint64]0; for ($i = 40; $i -le 43; $i++) { $Secs = ($Secs -shl 8) -bor $Reply[$i] }
        $Frac = [uint64]0; for ($i = 44; $i -le 47; $i++) { $Frac = ($Frac -shl 8) -bor $Reply[$i] }
        $Server = (New-Object DateTime 1900, 1, 1, 0, 0, 0, ([DateTimeKind]::Utc)).AddSeconds($Secs + $Frac / 4294967296.0)
        $Offset = ($Server - $Sent.AddTicks([long](($Back - $Sent).Ticks / 2))).TotalSeconds # against the middle of the round trip
        $Against = 'time.windows.com'
    } catch {
        try {
            $Web = [System.Net.WebRequest]::Create('http://www.msftconnecttest.com/connecttest.txt')
            $Web.Method = 'HEAD'; $Web.Timeout = 4000
            $Response = $Web.GetResponse()
            $Date = [DateTime]::ParseExact($Response.Headers['Date'], 'r', [Globalization.CultureInfo]::InvariantCulture, ([Globalization.DateTimeStyles]::AssumeUniversal -bor [Globalization.DateTimeStyles]::AdjustToUniversal))
            $Response.Close()
            $Offset = ($Date - [DateTime]::UtcNow).TotalSeconds
            $Against = 'a Microsoft web server (to the second)'
        } catch { }
    }
    $Type = "$($Params.Type)"
    $SyncText = switch ($Type) {
        'NoSync' { 'Off ("Set time automatically" is off)' }
        'NT5DS' { 'From the domain' }
        'AllSync' { 'From the domain or a time server' }
        default { "From $(("$($Params.NtpServer)" -split '[ ,]')[0])" }
    }
    $Fields = @(
        New-Field 'Time sync' $SyncText
        New-Field 'Time service' "$($Svc.State), starts $("$($Svc.StartMode)".ToLowerInvariant())"
        New-Field 'Time zone' "$([TimeZoneInfo]::Local.DisplayName)$(if ($AutoZone -eq 3) { ', set automatically' })"
        if ($null -ne $Offset) { New-Field 'Compared with' $Against }
    )
    $Ahead = if ($Offset -lt 0) { 'ahead' } else { 'behind' }
    $Off = [Math]::Abs([double]$Offset)
    $OffText = if ($Off -ge 3600) { '{0:N1} hours' -f ($Off / 3600) } elseif ($Off -ge 90) { '{0:N0} minutes' -f ($Off / 60) } else { '{0:N1} seconds' -f $Off }
    if ($null -eq $Offset) {
        $Level = if ($Type -eq 'NoSync' -or $Svc.StartMode -eq 'Disabled') { 'Warning' } else { 'Info' }
        Add-Item 'Clock' 'Could not be compared (no internet, or time servers are blocked)' $Level $(if ($Level -eq 'Warning') { 'Windows does not set the clock automatically. Turn on Settings > Time & language > Date & time > Set time automatically.' }) $Fields
    } elseif ($Off -ge 300) {
        Add-Item 'Clock' "$OffText $Ahead" 'Problem' 'The clock is wrong by minutes or more: secure websites, Windows Update, the Store and signing in fail with certificate or time errors. The standard repairs set it from the internet; check "Set time automatically" and the time zone too.' $Fields
    } elseif ($Off -ge 60 -or $Type -eq 'NoSync' -or $Svc.StartMode -eq 'Disabled') {
        Add-Item 'Clock' "$OffText $Ahead" 'Warning' $(if ($Off -ge 60) { 'The clock is more than a minute off. Turn on "Set time automatically" (Settings > Time & language > Date & time) and click Sync now.' } else { 'Right now, but Windows does not keep it right by itself: turn on Settings > Time & language > Date & time > Set time automatically.' }) $Fields
    } else {
        Add-Item 'Clock' "Correct ($OffText $Ahead)" 'OK' '' $Fields
    }
}
# The Windows Recovery Environment: "Reset this PC", startup repair and some updates need it. When it is on, reagentc
# lists its location (\\?\GLOBALROOT\device\harddiskN\partitionM), in every language.
Invoke-Check 'Recovery environment' {
    $Info = (& reagentc.exe /info 2>&1 | Out-String)
    if ($LASTEXITCODE -ne 0) { Add-Item 'Recovery environment' 'Could not be read' 'Info'; return }
    if ($Info -match 'GLOBALROOT\\device\\harddisk(\d+)\\partition(\d+)') {
        $DiskNo = [int]$Matches[1]; $PartNo = [int]$Matches[2]
        $Where = Get-Partition -DiskNumber $DiskNo -PartitionNumber $PartNo -ErrorAction SilentlyContinue
        $Location = New-Field 'Location' "Disk $DiskNo, partition $PartNo"
        # On a partition of its own (the recovery type), or on the Windows drive when the recovery partition is gone.
        if ($Where -and "$($Where.GptType)" -ne '{de94bba4-06d1-4d40-a16a-bfd50179d6ac}' -and [int]$Where.MbrType -ne 0x27) {
            Add-Item 'Recovery environment' 'On, without a recovery partition' 'Info' 'It works from the Windows drive, but a recovery update may fail. The option "Rebuild the recovery partition" gives it a partition of its own at the end of the disk.' @($Location)
        } else {
            Add-Item 'Recovery environment' 'On' 'OK' '' @($Location)
        }
    } else {
        Add-Item 'Recovery environment' 'Off' 'Warning' '"Reset this PC", startup repair and some updates need it, and fail with unclear errors while it is off. The standard repairs turn it back on (step "Checking the Windows Recovery Environment"); if its recovery partition was deleted, the option "Rebuild the recovery partition" makes a new one.'
    }
}

# ---------------------------------------------------------------------------
# Microsoft's Windows 11 requirements, one by one. On Windows 10 a failed one blocks the upgrade; on Windows 11
# (installed with a workaround) it can mean feature updates are not offered. The section only appears when something
# is not met (or the computer is still on Windows 10), and then lists only the requirements that need attention.
Invoke-Check 'Windows 11 compatibility' {
    $Rows = New-Object System.Collections.Generic.List[object]
    $EmitItem = ${function:Add-Item}
    function Add-Item([string]$Name, [string]$Value, [string]$Level = 'Info', [string]$Detail = '') { $Rows.Add(@($Name, $Value, $Level, $Detail)) }
    $Build = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild
    $IsWin11 = $Build -ge 22000
    $FailLevel = if ($IsWin11) { 'Note' } else { 'Warning' }
    $Failed = New-Object System.Collections.Generic.List[string]
    $Unsure = New-Object System.Collections.Generic.List[string]
    function Add-Requirement([string]$Name, [string]$Value, [string]$Result, [string]$Detail = '') {
        # $Result: Pass, Fail or Unsure
        if ($Result -eq 'Fail') { $Failed.Add($Name); Add-Item $Name $Value $FailLevel $Detail }
        elseif ($Result -eq 'Unsure') { $Unsure.Add($Name); Add-Item $Name $Value 'Note' $Detail }
        else { Add-Item $Name $Value 'OK' $Detail }
    }

    if (-not $IsWin11) {
        Add-Item 'Windows 10 support' 'Ended' 'Warning' 'Windows 10 stopped getting free security updates on 14 October 2025, and the paid one-year extension ended on 13 October 2026. Upgrade to Windows 11 if the "Windows 11 requirements" line below says it is ready; otherwise this computer keeps working but is no longer protected by updates.'
    }

    # Windows Update's own verdict, if it has checked: under TargetVersionUpgradeExperienceIndicators, one key per
    # Windows version it checked for (NI22H2, GE24H2, GE26H2...), the newest by its year and half (22H2 < 26H2).
    $Indicators = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\TargetVersionUpgradeExperienceIndicators'
    $Latest = Get-ChildItem $Indicators -ErrorAction SilentlyContinue | ForEach-Object {
        $UpgEx = "$($_.GetValue('UpgEx'))"
        if ($UpgEx) {
            [PSCustomObject]@{ Name = $_.PSChildName; UpgEx = $UpgEx; Reason = "$($_.GetValue('RedReason'))".Trim()
                Order = $(if ($_.PSChildName -match '(\d{2})H(\d)') { [int]$Matches[1] * 10 + [int]$Matches[2] } else { 0 }) }
        }
    } | Sort-Object Order, Name | Select-Object -Last 1

    # Processor: decided the way Microsoft's hardware readiness script does (aka.ms/HWReadinessScript), by the
    # processor's family, model and stepping rather than its name. Microsoft's list of supported models is what
    # Windows Update goes by: when it has checked, its verdict on the processor wins (below).
    $Cpu = @(Get-CimInstance Win32_Processor -Property Name, Manufacturer, Architecture, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed) # (all properties take a second: LoadPercentage is sampled)
    $Name = "$($Cpu[0].Name)".Trim()
    $Maker = "$($Cpu[0].Manufacturer)".Trim()
    $CpuKey = 'HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\CentralProcessor\0'
    $Identifier = "$([Microsoft.Win32.Registry]::GetValue($CpuKey, 'Identifier', ''))"
    $Verdict = 'Unsure'
    $CpuDetail = ''
    $Supported = 'A processor generation Microsoft supports for Windows 11.'
    if ([int]$Cpu[0].Architecture -eq 12) {
        # Arm: Qualcomm's processors with the ARM v8.1 atomic instructions (the atomic field of the ID register "CP 4030").
        $Isar = [Microsoft.Win32.Registry]::GetValue($CpuKey, 'CP 4030', $null)
        if ($Maker -notlike 'Qualcomm*') { $Verdict = 'Fail'; $CpuDetail = 'Microsoft supports only Qualcomm processors among Arm processors for Windows 11.' }
        elseif ($null -eq $Isar) { $CpuDetail = 'Could not read whether the processor has the instructions Windows 11 needs (ARM v8.1). Look it up on Microsoft''s "Windows 11 supported processors" list.' }
        elseif ((([long]$Isar) -shr 20 -band 0xF) -ge 2) { $Verdict = 'Pass'; $CpuDetail = $Supported }
        else { $Verdict = 'Fail'; $CpuDetail = 'An older Snapdragon without the instructions Windows 11 needs (ARM v8.1).' }
    } elseif ($Identifier -match 'Family (\d+) Model (\d+) Stepping (\d+)') {
        $Family = [int]$Matches[1]; $Model = [int]$Matches[2]; $Stepping = [int]$Matches[3]
        if ($Maker -eq 'GenuineIntel') {
            $Verdict = 'Pass'; $CpuDetail = $Supported
            if ($Family -ge 6 -and $Model -le 95 -and -not ($Family -eq 6 -and $Model -eq 85)) {
                $Verdict = 'Fail'
                $CpuDetail = 'An Intel processor from before the 8th generation (2017 and earlier), or an older Atom, Celeron or Pentium.'
            } elseif ($Family -eq 6 -and ($Model -eq 142 -or $Model -eq 158) -and $Stepping -eq 9) {
                # 7th and 8th generation share these: the platform ID tells them apart.
                $Platform = [Microsoft.Win32.Registry]::GetValue($CpuKey, 'Platform Specific Field 1', -1)
                if (($Model -eq 142 -and $Platform -ne 16) -or ($Model -eq 158 -and $Platform -ne 8)) {
                    $Verdict = 'Fail'
                    $CpuDetail = 'A 7th generation Intel processor (Kaby Lake), one generation older than Microsoft supports.'
                }
            }
            # The one 7th generation processor Microsoft supports, in these two computers.
            if ($Name -match 'i7-7820HQ CPU @ 2\.90GHz' -and "$((Get-CimInstance Win32_ComputerSystem -Property Model).Model)".Trim() -in 'Surface Studio 2', 'Precision 5520') {
                $Verdict = 'Pass'; $CpuDetail = 'Supported in this computer (Surface Studio 2 or Precision 5520), as an exception.'
            }
        } elseif ($Maker -eq 'AuthenticAMD') {
            $Verdict = 'Pass'; $CpuDetail = $Supported
            if ($Family -lt 23) { $Verdict = 'Fail'; $CpuDetail = 'An AMD processor older than Ryzen (before 2017).' }
            elseif ($Family -eq 23 -and ($Model -eq 1 -or $Model -eq 17)) { $Verdict = 'Fail'; $CpuDetail = 'A first-generation Ryzen (Zen): Ryzen 1000, and the Ryzen 2000 G and U models built on it.' }
        } else {
            $CpuDetail = "Microsoft supports Intel, AMD and Qualcomm processors for Windows 11; this one is made by $Maker."
        }
        $CpuDetail += " ($Identifier)"
    }
    if (-not $CpuDetail) { $CpuDetail = 'Could not tell. Look it up on Microsoft''s "Windows 11 supported processors" list.' }
    if ($Verdict -eq 'Fail') { $CpuDetail += ' Windows 11 can be installed anyway, but Microsoft does not support it and may not offer it updates.' }
    # Windows Update has the full list of supported models: what it says about the processor wins.
    if ($Latest -and $Latest.UpgEx -eq 'Red' -and $Latest.Reason -match 'Cpu' -and $Verdict -ne 'Fail') {
        $Verdict = 'Fail'; $CpuDetail = "Windows Update's own check says the processor is not supported ($($Latest.Reason))."
    } elseif ($Latest -and $Latest.UpgEx -eq 'Green' -and $Verdict -ne 'Pass') {
        $Verdict = 'Pass'; $CpuDetail = "Windows Update's own check says this computer can run Windows 11 ($($Latest.Name))."
    }
    Add-Requirement 'Processor' $Name $Verdict $CpuDetail
    $Cores = ($Cpu | Measure-Object NumberOfCores -Sum).Sum
    $Threads = ($Cpu | Measure-Object NumberOfLogicalProcessors -Sum).Sum
    $Mhz = ($Cpu | Measure-Object MaxClockSpeed -Maximum).Maximum
    $Ghz = [Math]::Round($Mhz / 1000, 1)
    $Is64 = (Get-CimInstance Win32_OperatingSystem -Property OSArchitecture).OSArchitecture -match '64'
    Add-Requirement 'Cores, speed, 64-bit' "$Cores cores ($Threads threads), $Ghz GHz, $(if ($Is64) { '64-bit' } else { '32-bit Windows' })" $(if ($Threads -ge 2 -and $Mhz -gt 1000 -and $Is64) { 'Pass' } else { 'Fail' }) 'Needs 2 or more threads, faster than 1 GHz, and 64-bit.'
    $Memory = [double](Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory
    Add-Requirement 'Memory' (Format-Size $Memory) $(if ($Memory -ge 3.8GB) { 'Pass' } else { 'Fail' }) 'Needs 4 GB or more.'

    $Partition = Get-Partition -DriveLetter $env:SystemDrive.TrimEnd(':') -ErrorAction SilentlyContinue
    $Disk = if ($Partition) { Get-Disk -Number $Partition.DiskNumber -ErrorAction SilentlyContinue } else { $null }
    if ($Disk) { Add-Requirement 'Windows disk size' (Format-Size $Disk.Size) $(if ($Disk.Size -ge 60GB) { 'Pass' } else { 'Fail' }) 'Needs 64 GB or more.' }

    $Firmware = "$(& cmd.exe /d /c 'echo %firmware_type%')".Trim()
    if ($Firmware -eq 'UEFI') { Add-Requirement 'Firmware' 'UEFI' 'Pass' }
    elseif ($Firmware -eq 'Legacy') { Add-Requirement 'Firmware' 'Legacy BIOS' 'Fail' 'Windows 11 needs UEFI. Most computers from 2012 on can switch: convert the disk first (see the next item), then choose UEFI in the firmware settings.' }
    if ($Disk) {
        $Style = "$($Disk.PartitionStyle)"
        Add-Requirement 'Disk layout' $Style $(if ($Style -eq 'GPT') { 'Pass' } else { 'Fail' }) $(if ($Style -ne 'GPT') { 'UEFI needs a GPT disk. Windows'' MBR2GPT tool converts it without erasing anything (back up first).' } else { '' })
    }

    $SecureBoot = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -ErrorAction SilentlyContinue).UEFISecureBootEnabled
    if ($SecureBoot -eq 1) { Add-Requirement 'Secure Boot' 'On' 'Pass' }
    elseif ($Firmware -eq 'UEFI') { Add-Requirement 'Secure Boot' 'Off (supported)' 'Pass' 'The computer supports it, which is what Windows 11 requires. Turning it on in the firmware settings is recommended.' }
    else { Add-Requirement 'Secure Boot' 'Not available' 'Fail' 'Needs UEFI firmware.' }

    $IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    # (Only an administrator can read the TPM; anyone else waits 5 seconds to be told no.)
    $Tpm = if ($IsAdmin) { Get-CimInstance -Namespace root\cimv2\Security\MicrosoftTpm -ClassName Win32_Tpm -ErrorAction SilentlyContinue }
    if (-not $Tpm -and -not $IsAdmin) {
        Add-Requirement 'TPM' 'Could not be read' 'Unsure' 'Reading the TPM needs administrator rights.'
    } elseif (-not $Tpm) {
        Add-Requirement 'TPM' 'Not found' 'Fail' 'Windows 11 needs TPM 2.0. Many computers have one that is switched off: look for TPM, PTT (Intel) or fTPM (AMD) in the firmware settings.'
    } else {
        $Version = ("$($Tpm.SpecVersion)" -split ',')[0].Trim()
        $Enabled = $Tpm.IsEnabled_InitialValue -ne $false
        if ($Version -like '2*' -and $Enabled) { Add-Requirement 'TPM' "Version $Version" 'Pass' }
        elseif ($Version -like '2*') { Add-Requirement 'TPM' "Version $Version, turned off" 'Fail' 'Turn the TPM on in the firmware settings.' }
        else { Add-Requirement 'TPM' "Version $Version" 'Fail' 'Windows 11 needs TPM 2.0. Some computers can be updated from 1.2 to 2.0 with a firmware update from the maker.' }
    }

    # Windows Update's own verdict (read above).
    if ($Latest) {
        $Level = switch ($Latest.UpgEx) { 'Green' { 'OK' } 'Red' { $FailLevel } default { 'Note' } }
        $Reason = if ($Latest.Reason -and $Latest.Reason -ne 'None') { "Reasons it gives: $($Latest.Reason)." } else { '' }
        Add-Item "Windows Update's check ($($Latest.Name))" $(switch ($Latest.UpgEx) { 'Green' { 'Can upgrade' } 'Red' { 'Cannot upgrade' } default { $Latest.UpgEx } }) $Level $Reason
    }

    if ($Failed.Count) {
        $Summary = if ($IsWin11) { "Windows 11 is installed, but this computer does not meet: $($Failed -join ', ')" } else { "Not ready: $($Failed -join ', ')" }
        Add-Item 'Windows 11 requirements' $Summary $FailLevel $(if ($IsWin11) { 'Microsoft may not offer it feature updates. The Windows In-Place Upgrade tool (Additional folder on GitHub) can still update it.' } else { 'Some of these can be fixed in the firmware settings (TPM, Secure Boot, UEFI); an old processor cannot.' })
    } elseif ($Unsure.Count) {
        Add-Item 'Windows 11 requirements' "Probably ready (check: $($Unsure -join ', '))" 'Note'
    } else {
        Add-Item 'Windows 11 requirements' $(if ($IsWin11) { 'All met' } else { 'Ready to upgrade' }) 'OK' $(if (-not $IsWin11) { 'Settings > Windows Update offers the upgrade, or use Microsoft''s Windows 11 Installation Assistant.' } else { '' })
    }

    $NeedsAttention = @($Rows | Where-Object { $_[2] -ne 'OK' })
    if ($NeedsAttention.Count) {
        Start-Section 'Windows 11 compatibility'
        foreach ($Row in $Rows) {
            # Passing requirements are left out, except the summary line (always last).
            if ($Row[2] -ne 'OK' -or $Row[0] -eq 'Windows 11 requirements') { & $EmitItem $Row[0] $Row[1] $Row[2] $Row[3] }
        }
    }
}

# ---------------------------------------------------------------------------
Start-Section 'Crashes and stability'
Invoke-Check 'Reliability index' {
    $M = Get-CimInstance -ClassName Win32_ReliabilityStabilityMetrics -Property SystemStabilityIndex, TimeGenerated | Sort-Object TimeGenerated -Descending | Select-Object -First 1
    if ($M) {
        $I = [Math]::Round($M.SystemStabilityIndex, 1)
        Add-Item 'Reliability index' "$I out of 10" $(if ($I -lt 3) { 'Warning' } elseif ($I -lt 6) { 'Note' } else { 'OK' }) 'From Reliability Monitor: search for "reliability history" in Start to see what failed on which day.'
    }
}
Invoke-Check 'Blue screens (30 days)' {
    $Ev = Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WER-SystemErrorReporting'; Id = 1001; StartTime = $Since30 }
    $Dumps = @(Get-ChildItem "$env:windir\Minidump" -Filter *.dmp -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
    if ($Ev) {
        $Codes = Get-TopList ($Ev | ForEach-Object { if ($_.Message -match '(0x[0-9a-fA-F]{8})') { $Matches[1] } else { 'unknown' } } | Group-Object)
        $DumpText = if ($Dumps) { " Crash details: $($Dumps.Count) file(s) in $env:windir\Minidump." } else { '' }
        # (Windows logs a blue screen when it starts again, so one during a run that it cut short counts as during it.)
        $Own = Get-DuringFixUpText $Ev 'its repairs work the drive, memory and processor hard, which can bring out a hardware or driver fault that is there anyway.'
        Add-Item 'Blue screens (30 days)' "$($Ev.Count), last on $($Ev[0].TimeCreated.ToString('g'))" 'Problem' "Stop codes: $Codes. Search a stop code to see what usually causes it; drivers (graphics, network, storage) and failing memory are the most common.$DumpText$Own"
    } else {
        Add-Item 'Blue screens (30 days)' 'None' 'OK' $(if ($Dumps) { "Older crash details: $($Dumps.Count) file(s) in $env:windir\Minidump, newest from $($Dumps[0].LastWriteTime.ToString('d'))." } else { '' })
    }
}
Invoke-Check 'Unexpected shutdowns (30 days)' {
    $Ev = Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $Since30 }
    if ($Ev) { Add-Item 'Unexpected shutdowns (30 days)' "$($Ev.Count), last on $($Ev[0].TimeCreated.ToString('g'))" $(if ($Ev.Count -ge 3) { 'Warning' } else { 'Note' }) ('Windows restarted without shutting down cleanly: a power cut, a freeze, holding the power button, overheating, or a failing power supply or battery.' + (Get-DuringFixUpText $Ev 'Windows Fix-Up restarts the computer only the normal way, so this was a freeze, a power cut or the power button, perhaps because a repair seemed stuck.')) }
    else { Add-Item 'Unexpected shutdowns (30 days)' 'None' 'OK' }
}
# The device on the PCI Express connection a WHEA event names. The event names the port (often the slot's root port,
# by its hardware ID and bus, device and function): the device is the one plugged into it, or the port itself when
# nothing is. Returns @{ Device; Port }, or $null when Windows does not list it.
function Get-PciErrorDevice([hashtable]$Data) {
    try {
        $Where = 'PCI bus {0}, device {1}, function {2}' -f [Convert]::ToInt32($Data.Bus, 16), [Convert]::ToInt32($Data.Device, 16), [Convert]::ToInt32($Data.Function, 16)
        $Port = @(Get-PnpDevice -PresentOnly -ErrorAction Stop | Where-Object { $_.InstanceId -like "$($Data.PrimaryDeviceName)*" } |
            Where-Object { "$((Get-PnpDeviceProperty -InstanceId $_.InstanceId -KeyName DEVPKEY_Device_LocationInfo -ErrorAction SilentlyContinue).Data)" -eq $Where })[0]
        if (-not $Port) { return $null }
        $Below = @(foreach ($Id in @((Get-PnpDeviceProperty -InstanceId $Port.InstanceId -KeyName DEVPKEY_Device_Children -ErrorAction SilentlyContinue).Data)) {
            if ($Id) { "$((Get-PnpDevice -InstanceId $Id -ErrorAction SilentlyContinue).FriendlyName)" } }) | Where-Object { $_ }
        return @{ Device = $(if ($Below) { $Below -join ', ' } else { "$($Port.FriendlyName)" }); Port = "$($Port.FriendlyName)" }
    } catch { return $null }
}
Invoke-Check 'Hardware errors (30 days)' {
    # Reported by the processor, the memory or a PCI Express connection (an expansion card, an NVMe drive, the chipset).
    # Most are corrected: the hardware caught and fixed the error, and nothing was lost. What to do depends on which
    # part reported it, so they are grouped by it; a memory test only helps with the memory's.
    $Ev = Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; StartTime = $Since30 }
    if (-not $Ev) { Add-Item 'Hardware errors (30 days)' 'None' 'OK'; return }
    $Devices = @{}; $Groups = [ordered]@{}
    foreach ($E in $Ev) {
        $Data = @{}
        try { foreach ($D in @(([xml]$E.ToXml()).Event.EventData.Data)) { $Data["$($D.Name)"] = "$($D.'#text')" } } catch { }
        $Kind = if ($E.Id -in 16, 17) { 'PCI Express' } elseif ($E.Id -in 18, 19, 20) { 'Processor' } elseif ($E.Id -in 46, 47, 48) { 'Memory' } else { 'Other' }
        $Dev = $null
        if ($Kind -eq 'PCI Express' -and $Data.PrimaryDeviceName) {
            $Key = "$($Data.PrimaryDeviceName)|$($Data.Bus)|$($Data.Device)|$($Data.Function)"
            if (-not $Devices.ContainsKey($Key)) { $Devices[$Key] = Get-PciErrorDevice $Data }
            $Dev = $Devices[$Key]
        }
        $Label = switch ($Kind) { 'PCI Express' { "PCI Express: $(if ($Dev) { $Dev.Device } else { 'a card or drive' })" } 'Other' { 'Other hardware' } default { $Kind } }
        if (-not $Groups.Contains($Label)) { $Groups[$Label] = @{ Kind = $Kind; Dev = $Dev; Corrected = 0; Serious = 0; Last = $E.TimeCreated } }
        if ($E.Level -in 1, 2) { $Groups[$Label].Serious++ } else { $Groups[$Label].Corrected++ }
    }
    $All = @($Groups.Values)
    $Serious = ($All | Measure-Object Serious -Sum).Sum
    $Fields = @(foreach ($L in $Groups.Keys) {
        $G = $Groups[$L]
        $Count = @(if ($G.Serious) { "$($G.Serious) serious" }; if ($G.Corrected) { "$($G.Corrected) corrected" }) -join ', '
        New-Field $L "$Count, last $($G.Last.ToString('g'))" $(if ($G.Dev) { "Reported by $($G.Dev.Port), the connection it is on." })
    })
    $Has = { param($K) @($All | Where-Object { $_.Kind -eq $K }) }
    $Text = @()
    if ($Serious) { $Text += 'Serious errors could not be corrected: Windows stops with a blue screen (WHEA_UNCORRECTABLE_ERROR) when they happen.' }
    if (& $Has 'Memory') { $Text += 'Memory errors: switch on "Test the memory at the next restart"; a memory module that keeps reporting errors needs replacing.' }
    if (& $Has 'Processor') { $Text += 'Processor errors: usually heat or overclocking. Make sure the fans and vents are clean, undo any overclocking, and update the BIOS.' }
    $Pci = @(& $Has 'PCI Express')
    if ($Pci) {
        $Names = @($Pci | Where-Object { $_.Dev } | ForEach-Object { $_.Dev.Device } | Select-Object -Unique)
        $Text += "PCI Express errors come from the connection to $(if ($Names) { $Names -join ' and ' } else { 'an expansion card or drive' }), usually its power saving or how it sits in its slot. Turn off PCI Express power saving (Control Panel > Power Options > Change plan settings > Change advanced power settings > PCI Express > Link State Power Management: Off), reseat it or try another slot, and update its driver and firmware. A memory test does not help with these."
    }
    if (& $Has 'Other') { $Text += 'Other errors: overheating, overclocking or a faulty device are common causes; update the BIOS and drivers.' }
    $Corrected = $Ev.Count - $Serious
    if (-not $Serious) { $Text = @('The hardware caught and fixed these errors itself, so nothing was lost.') + $Text }
    $Own = Get-DuringFixUpText $Ev 'its repairs work the drive, memory and processor hard, which can bring out errors that are there anyway.'
    if ($Own) { $Text += $Own.Trim() }
    # Corrected errors on a PCI Express connection are a note: they are common and harmless now and then. Corrected
    # memory or processor errors, and very many corrected ones, are a warning: something is wearing out or running hot.
    $Level = if ($Serious) { 'Problem' } elseif ((& $Has 'Memory') -or (& $Has 'Processor') -or $Corrected -ge 100) { 'Warning' } else { 'Note' }
    Add-Item 'Hardware errors (30 days)' "$(if ($Serious) { "$($Ev.Count), $Serious serious" } else { "$($Ev.Count) corrected" })" $Level ($Text -join ' ') -Fields $Fields
}
Invoke-Check 'Program crashes (7 days)' {
    $Ev = Get-Events @{ LogName = 'Application'; ProviderName = 'Application Error'; Id = 1000; StartTime = $Since7 } 1000
    if ($Ev) {
        $Groups = @($Ev | Group-Object { "$($_.Properties[0].Value)" } | Sort-Object Count -Descending)
        $Detail = if ($Groups.Name -contains 'explorer.exe') { 'File Explorer keeps crashing: often caused by an add-on from another program (right-click menu or preview extensions) or by damaged system files.' } else { 'A program that crashes again and again may need an update or a reinstall.' }
        # Crashes while Windows Fix-Up ran are marked and do not count towards a warning: its repairs restart services
        # and re-register apps, which can make a program crash once without anything else being wrong.
        $Detail += Get-DuringFixUpText $Ev 'its repairs restart services and re-register apps, which can make a program crash once without anything else being wrong.'
        $Others = @($Ev | Where-Object { -not (Test-DuringFixUp $_.TimeCreated) } | Group-Object { "$($_.Properties[0].Value)" } | Sort-Object Count -Descending)
        $Own = @($Ev | Where-Object { Test-DuringFixUp $_.TimeCreated })
        $Fields = @(Get-PathFields $Groups) + @(if ($Own) { New-Field 'While Windows Fix-Up ran' (Get-TopList ($Own | Group-Object { "$($_.Properties[0].Value)" })) })
        Add-Item 'Program crashes (7 days)' (Get-TopList $Groups) $(if ($Others -and $Others[0].Count -ge 3) { 'Warning' } else { 'Note' }) $Detail $Fields
    } else { Add-Item 'Program crashes (7 days)' 'None' 'OK' }
    $Hangs = Get-Events @{ LogName = 'Application'; ProviderName = 'Application Hang'; Id = 1002; StartTime = $Since7 } 1000
    if ($Hangs) {
        $HangGroups = @($Hangs | Group-Object { "$($_.Properties[0].Value)" } | Sort-Object Count -Descending)
        $HangDetail = "Programs that froze ('Not responding') and were closed, last on $($Hangs[0].TimeCreated.ToString('g')). " +
            $(if ($HangGroups.Count -ge 4) { 'Many different programs freezing points at the computer rather than the programs: a slow or failing drive (see Drives), too little memory, or an overloaded processor (see Busiest programs).' }
              else { 'One program freezing often: update or reinstall it.' }) +
            (Get-DuringFixUpText $Hangs 'its repairs keep the drive and processor busy, so programs can be slow to answer while it runs.')
        $HangOthers = @($Hangs | Where-Object { -not (Test-DuringFixUp $_.TimeCreated) } | Group-Object { "$($_.Properties[0].Value)" } | Sort-Object Count -Descending)
        Add-Item 'Programs not responding (7 days)' (Get-TopList $HangGroups) $(if ($HangOthers -and $HangOthers[0].Count -ge 3) { 'Warning' } else { 'Note' }) $HangDetail (Get-PathFields $HangGroups)
    } else { Add-Item 'Programs not responding (7 days)' 'None' 'OK' }
}
Invoke-Check 'Services that crashed (7 days)' {
    $All = Get-Events @{ LogName = 'System'; ProviderName = 'Service Control Manager'; Id = 7031, 7034; StartTime = $Since7 }
    # Windows Fix-Up stops services such as Windows Search and the print spooler, and Windows records that as a crash.
    $Ev = @($All | Where-Object { -not (Test-DuringFixUp $_.TimeCreated) })
    $Skipped = $All.Count - $Ev.Count
    $Note = if ($Skipped) { "$Skipped more while Windows Fix-Up was running are not counted: it stops services such as Windows Search on purpose." } else { '' }
    if ($Ev) { Add-Item 'Services that crashed (7 days)' (Get-TopList ($Ev | Group-Object { "$($_.Properties[0].Value)" })) 'Warning' ("Background services that stopped unexpectedly. When Windows' own services crash, damaged system files are a common cause (the standard repairs fix those). $Note") }
    else { Add-Item 'Services that crashed (7 days)' 'None' 'OK' $Note }
}
Invoke-Check 'Memory test' {
    $Ev = Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-MemoryDiagnostics-Results'; Id = 1201, 1202 } 1
    if (-not $Ev) { Add-Item 'Memory test' 'Never run' 'Info' 'If the computer crashes or freezes, run Windows Memory Diagnostic (search for it in Start; it restarts the computer to test).' }
    elseif ($Ev[0].Id -eq 1202) { Add-Item 'Memory test' "Errors found on $($Ev[0].TimeCreated.ToString('d'))" 'Problem' 'Windows Memory Diagnostic found errors: a memory module is failing and needs replacing.' }
    else { Add-Item 'Memory test' "No errors ($($Ev[0].TimeCreated.ToString('d')))" 'OK' }
}
# System files: the last system file check (sfc /scannow, which the standard repairs run) as Windows logged it in
# CBS.log, and whether Windows has marked its component store, where good copies of system files come from, as
# damaged. DISM /CheckHealth only reads that mark: it is quick and changes nothing.
Invoke-Check 'System files' {
    $Text = try { $Stream = [IO.File]::Open("$env:windir\Logs\CBS\CBS.log", 'Open', 'Read', 'ReadWrite'); try { (New-Object IO.StreamReader $Stream).ReadToEnd() } finally { $Stream.Close() } } catch { $null }
    $Culture = [Globalization.CultureInfo]::InvariantCulture
    if ($null -eq $Text) {
        Add-Item 'System file check' 'Could not be read' 'Info' 'Windows keeps its record in C:\Windows\Logs\CBS\CBS.log; reading it needs administrator rights.'
    } else {
        $Begun = if ($Text -match '^(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d)') { [datetime]::ParseExact($Matches[1], 'yyyy-MM-dd HH:mm:ss', $Culture) } else { $null }
        $Lines = @(foreach ($Hit in [regex]::Matches($Text, '(?m)^(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d),[^\r\n]*?\[SR\] ([^\r\n]*)')) {
            [PSCustomObject]@{ When = [datetime]::ParseExact($Hit.Groups[1].Value, 'yyyy-MM-dd HH:mm:ss', $Culture); What = $Hit.Groups[2].Value }
        })
        if (-not $Lines) {
            Add-Item 'System file check' "None logged$(if ($Begun) { " since $($Begun.ToString('d'))" })" 'Info' 'Windows packs older records away, so an earlier check may not show. The standard repairs run one (SFC).'
        } else {
            # The last check: its lines are minutes apart at most, so a gap of half an hour or more starts another one.
            $First = $Lines.Count - 1
            while ($First -gt 0 -and ($Lines[$First].When - $Lines[$First - 1].When).TotalMinutes -lt 30) { $First-- }
            $Run = @($Lines[$First..($Lines.Count - 1)])
            $Day = "$($Run[-1].When.ToString('d')) ($(Format-Age $Run[-1].When))"
            $Repaired = @($Run | Where-Object { $_.What -like 'Repairing corrupted file*' } | ForEach-Object What | Select-Object -Unique).Count
            $Broken = @($Run | Where-Object { $_.What -like 'Cannot repair member file*' -or $_.What -like 'Could not reproject corrupted file*' } | ForEach-Object What | Select-Object -Unique).Count
            if ($Broken) {
                Add-Item 'System file check' "Last run ${Day}: $Broken damaged file(s) it could not repair" 'Problem' 'The standard repairs run DISM first, which repairs the store that SFC takes good copies from, and then SFC again. If files stay damaged after that, installing Windows over itself fixes them: run Setup from the Windows download page and keep files and apps.'
            } elseif ($Repaired) {
                Add-Item 'System file check' "Last run ${Day}: repaired $Repaired file(s)" 'Note' 'Damaged system files were found and replaced. If it happens again, a failing drive or memory can be the cause: see Drives and Memory test.'
            } else {
                Add-Item 'System file check' "Last run ${Day}: no damaged files" 'OK'
            }
        }
    }
    $IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $IsAdmin) { Add-Item 'Component store' 'Not readable without administrator rights' 'Info'; return }
    if (Test-DuringFixUp (Get-Date)) { Add-Item 'Component store' 'Not checked while Windows Fix-Up is running' 'Info' 'Its repairs work on the component store. Click Refresh once they are done.'; return }
    # In a PowerShell of its own, so a DISM that waits on Windows Update's servicing does not hold up the details.
    $Probe = [PowerShell]::Create().AddScript({ "$((Repair-WindowsImage -Online -CheckHealth -ErrorAction Stop).ImageHealthState)" })
    $Async = $Probe.BeginInvoke()
    $Health = ''; $Why = ''
    if ($Async.AsyncWaitHandle.WaitOne(30000)) { try { $Health = "$(@($Probe.EndInvoke($Async))[0])" } catch { $Why = $_.Exception.Message } }
    else { [void]$Probe.BeginStop($null, $null); $Why = 'DISM did not answer in 30 seconds; Windows Update may be installing something' }
    switch ($Health) {
        'Healthy' { Add-Item 'Component store' 'Not marked as damaged' 'OK' }
        'Repairable' { Add-Item 'Component store' 'Marked as damaged' 'Problem' 'Windows found damage in its store of system files, which SFC and Windows Update take good copies from: updates fail and SFC cannot repair. The standard repairs fix it (DISM /RestoreHealth, which downloads good copies from Windows Update).' }
        'NonRepairable' { Add-Item 'Component store' 'Damaged beyond repair' 'Problem' 'DISM cannot repair it. Installing Windows over itself fixes it: run Setup from the Windows download page and keep files and apps.' }
        default { Add-Item 'Component store' 'Could not be checked' 'Info' $Why }
    }
}
Invoke-Check 'System errors (7 days)' {
    $Ev = Get-Events @{ LogName = 'System'; Level = 1, 2; StartTime = $Since7 } 3000
    if ($Ev) { Add-Item 'System errors (7 days)' "$($Ev.Count)" 'Info' ('Most from: ' + (Get-TopList ($Ev | Group-Object ProviderName) 5) + '. Some errors are normal; repeats from the same source are worth searching for.') }
    else { Add-Item 'System errors (7 days)' 'None' 'OK' }
}

# ---------------------------------------------------------------------------
# Remote access programs by name (a pattern for each), for the Remote access programs check and the timeline.
$RemoteTools = [ordered]@{
    'TeamViewer' = 'TeamViewer'; 'AnyDesk' = 'AnyDesk'; 'ScreenConnect' = 'ScreenConnect|ConnectWise Control'
    'UltraViewer' = 'UltraViewer'; 'RustDesk' = 'RustDesk'; 'Splashtop' = 'Splashtop'; 'LogMeIn' = 'LogMeIn'
    'GoTo' = '\bGoTo (Resolve|Assist|Opener)|GoToAssist'; 'RemotePC' = 'RemotePC'; 'Supremo' = 'Supremo'
    'Zoho Assist' = 'Zoho Assist|ZohoMeeting|Zoho\.?Assist'; 'Chrome Remote Desktop' = 'Chrome Remote Desktop|remoting_host|chromoting'
    'AeroAdmin' = 'AeroAdmin'; 'Ammyy Admin' = 'Ammyy'; 'Remote Utilities' = 'Remote Utilities|rutserv|rfusclient'
    'VNC' = 'RealVNC|TightVNC|UltraVNC|TigerVNC|winvnc|vncserver'; 'Radmin' = '\bRadmin'; 'NoMachine' = 'NoMachine|nxservice'
    'ISL Online' = 'ISL Light|ISL AlwaysOn'; 'BeyondTrust' = 'BeyondTrust|Bomgar'; 'SimpleHelp' = 'SimpleHelp'
    'NetSupport' = 'NetSupport|\\client32\.exe'; 'MeshCentral' = 'MeshCentral|Mesh Agent|MeshAgent'; 'DWService' = 'DWService|DWAgent'
    'Atera' = '\bAtera'; 'NinjaOne' = 'NinjaOne|NinjaRMM'; 'Action1' = '\bAction1\b'; 'Tactical RMM' = 'Tactical RMM|tacticalrmm'
    'Kaseya' = 'Kaseya'; 'N-able' = '\bN-able|N-central|Take Control Agent|BASupSrvc'
}
# Browsers that ask for the Windows password before showing or filling a saved password, which Windows logs as a failed
# sign-in when it is wrong (the failed sign-ins check and the timeline).
$Browsers = @{ 'chrome.exe' = 'Chrome'; 'msedge.exe' = 'Edge'; 'firefox.exe' = 'Firefox'; 'brave.exe' = 'Brave'; 'opera.exe' = 'Opera'; 'vivaldi.exe' = 'Vivaldi' }
Start-Section 'Updates and recent changes'
# The timeline: what happened in the last 14 days, for System details' Timeline view (its own message, not a row), so
# what came just before a problem is easy to spot ("it started on Tuesday"). Updates, programs and drivers; problems
# (blue screens, unexpected shutdowns, hardware and disk errors, program crashes and freezes, services that stopped,
# display driver resets, threats, overheating, the memory test and disk checks, security turned off); starts, restarts,
# shutdowns and sleep; signing in and out, locking and failed sign-ins; Windows upgrades, new services, USB drives and
# network drops; restore points and Windows Fix-Up's runs.
# Crashes of one program on one day, and the times it slept on one day, are one entry each. Each entry names the row
# with its details (Row), where a click on it goes. Newest first, at most 400 (each one costs the window time to draw).
Invoke-Check 'Timeline' {
    $Events = New-Object System.Collections.Generic.List[object]
    # A problem while Windows Fix-Up was running says so: it may have come from the repairs.
    function Add-Event([datetime]$When, [string]$Kind, [string]$What, [string]$Level = 'Info', [string]$Row = '', [string]$Detail = '', [switch]$DayOnly) {
        if ($Level -in 'Problem', 'Warning' -and (Test-DuringFixUp $When)) { $Detail = (@($Detail, 'While Windows Fix-Up was running.') | Where-Object { $_ }) -join ' ' }
        $Events.Add(@{ When = $When; Kind = $Kind; What = $What; Level = $Level; Row = $Row; Detail = $Detail; DayOnly = [bool]$DayOnly })
    }
    # Each log read once, for all its kinds of events (opening a log is what takes the time).
    $System = @(Get-WinEvent -MaxEvents 8000 -ErrorAction SilentlyContinue -FilterHashtable @(
        @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WindowsUpdateClient'; Id = 19, 20; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-UserPnp'; Id = 20001; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WER-SystemErrorReporting'; Id = 1001; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41, 42, 86, 88, 107, 109; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Power-Troubleshooter'; Id = 1; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-General'; Id = 12, 13; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'User32'; Id = 1074; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; Level = 1, 2; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Service Control Manager'; Id = 7031, 7034, 7045; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-MemoryDiagnostics-Results'; Id = 1201, 1202; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'disk', 'Ntfs', 'Microsoft-Windows-Ntfs'; Level = 1, 2, 3; StartTime = $Since14 }
        @{ LogName = 'System'; ProviderName = 'Display'; Id = 4101; StartTime = $Since14 }
    ))
    $Application = @(Get-WinEvent -MaxEvents 5000 -ErrorAction SilentlyContinue -FilterHashtable @(
        @{ LogName = 'Application'; ProviderName = 'MsiInstaller'; Id = 1033, 1034; StartTime = $Since14 }
        @{ LogName = 'Application'; ProviderName = 'Application Error'; Id = 1000; StartTime = $Since14 }
        @{ LogName = 'Application'; ProviderName = 'Application Hang'; Id = 1002; StartTime = $Since14 }
    ))
    $From = { param([string]$Provider) @($System | Where-Object { $_.ProviderName -eq $Provider }) }

    # Updates. Defender's daily definition updates and Store app updates are left out.
    $Routine = 'Security Intelligence Update|Definition Update|KB2267602'
    foreach ($E in (& $From 'Microsoft-Windows-WindowsUpdateClient')) {
        $Title = if ($E.Id -eq 19) { "$($E.Properties[0].Value)" } else { "$($E.Properties[1].Value)" }
        if (-not $Title -or $Title -match $Routine -or $Title -match '^[0-9A-Z]{12}-') { continue }
        if ($E.Id -eq 19) { Add-Event $E.TimeCreated 'Update' "Update installed: $Title" -Row 'Last update installed' }
        else { Add-Event $E.TimeCreated 'Update' "Update failed: $Title" 'Warning' 'Failed updates (30 days)' ('Error 0x{0:X8}' -f ([int64]$E.Properties[0].Value -band 4294967295)) }
    }
    # Programs: Windows Installer logs each install and removal; other installers leave only the day, in the list of
    # installed programs (the signed-in person's too).
    $Logged = @{}
    foreach ($E in @($Application | Where-Object { $_.ProviderName -eq 'MsiInstaller' })) {
        $Name = "$($E.Properties[0].Value) $($E.Properties[1].Value)".Trim()
        $Logged["$($E.Properties[0].Value)"] = $true
        Add-Event $E.TimeCreated 'Program' "$(if ($E.Id -eq 1033) { 'Installed' } else { 'Removed' }): $Name" -Row 'Installed programs'
    }
    $Keys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    if ($UserHive) { $Keys += "$UserHive\Software\Microsoft\Windows\CurrentVersion\Uninstall\*" }
    $Cutoff = $Since14.ToString('yyyyMMdd')
    # (A program Windows Installer logged is left out; its entry may be named a little differently, "... x64".)
    $IsLogged = { param($Name) foreach ($L in $Logged.Keys) { if ($Name -like "$L*" -or $L -like "$Name*") { return $true } }; $false }
    foreach ($A in @(Get-ItemProperty $Keys -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -and "$($_.InstallDate)" -match '^\d{8}$' -and "$($_.InstallDate)" -ge $Cutoff -and -not $_.SystemComponent -and -not (& $IsLogged "$($_.DisplayName)") } | Sort-Object DisplayName -Unique)) {
        try { Add-Event ([datetime]::ParseExact("$($A.InstallDate)", 'yyyyMMdd', $null)) 'Program' "Installed or updated: $("$($A.DisplayName) $($A.DisplayVersion)".Trim())" -Row 'Installed programs' -Detail 'This installer records only the day.' -DayOnly } catch { }
    }
    # Drivers, by device name where Windows still has it.
    $Drivers = @((& $From 'Microsoft-Windows-UserPnp') | ForEach-Object { if ($_.Message -match '(\S+\.inf)') { [PSCustomObject]@{ When = $_.TimeCreated; Inf = $Matches[1] } } })
    if ($Drivers) {
        $Infs = @($Drivers | ForEach-Object Inf | Select-Object -Unique)
        $Named = @{}
        Get-CimInstance Win32_PnPSignedDriver -Filter (($Infs | ForEach-Object { "InfName='$($_ -replace "'", '')'" }) -join ' OR ') -Property InfName, DeviceName, DriverVersion | Where-Object { $_.DeviceName } | ForEach-Object { $Named[$_.InfName] = "$($_.DeviceName) ($($_.DriverVersion))" }
        foreach ($G in @($Drivers | Group-Object { "$($_.Inf) $($_.When.ToString('yyyyMMddHHmm'))" })) {
            $Inf = $G.Group[0].Inf
            Add-Event $G.Group[0].When 'Driver' "Driver installed: $(if ($Named[$Inf]) { $Named[$Inf] } else { $Inf })" -Row 'Devices'
        }
    }

    # Problems.
    foreach ($E in (& $From 'Microsoft-Windows-WER-SystemErrorReporting')) {
        Add-Event $E.TimeCreated 'Problem' 'Blue screen' 'Problem' 'Blue screens (30 days)' $(if ($E.Message -match '(0x[0-9a-fA-F]{8})') { "Stop code $($Matches[1])" })
    }
    foreach ($E in @((& $From 'Microsoft-Windows-Kernel-Power') | Where-Object { $_.Id -eq 41 })) { Add-Event $E.TimeCreated 'Problem' 'Unexpected shutdown' 'Warning' 'Unexpected shutdowns (30 days)' 'Windows did not shut down cleanly: a freeze, a power cut or the power button.' }
    foreach ($E in (& $From 'Microsoft-Windows-WHEA-Logger')) { Add-Event $E.TimeCreated 'Problem' 'Serious hardware error' 'Problem' 'Hardware errors (30 days)' 'The processor, memory or an expansion card reported an error it could not correct.' }
    foreach ($E in @($System | Where-Object { ($_.ProviderName -eq 'disk' -and $_.Id -in 7, 51, 153) -or ($_.ProviderName -like '*Ntfs' -and $_.Id -in 55, 98, 137, 140) })) {
        $What = switch ($E.Id) { 7 { 'bad block' } 51 { 'paging error' } 153 { 'retried read or write' } 55 { 'file system damage' } 98 { 'volume needs repair' } default { "event $($E.Id)" } }
        Add-Event $E.TimeCreated 'Problem' "Disk error: $What" $(if ($E.Id -in 7, 51, 55) { 'Problem' } else { 'Warning' }) 'Disk errors (30 days)' $(if ($E.Message -match '\\Harddisk(\d+)\\') { "On disk $($Matches[1])." })
    }
    foreach ($E in (& $From 'Display')) { Add-Event $E.TimeCreated 'Problem' 'Display driver reset' 'Warning' 'Display driver resets (30 days)' 'The graphics driver stopped responding and Windows restarted it.' }
    foreach ($Kind in @(@{ Provider = 'Application Error'; Text = 'Crashed' }, @{ Provider = 'Application Hang'; Text = 'Stopped responding' })) {
        $Ev = @($Application | Where-Object { $_.ProviderName -eq $Kind.Provider })
        foreach ($G in @($Ev | Group-Object { "$($_.Properties[0].Value)|$($_.TimeCreated.ToString('yyyyMMdd'))" })) {
            Add-Event $G.Group[0].TimeCreated 'Problem' "$($Kind.Text): $($G.Group[0].Properties[0].Value)" 'Warning' 'Program crashes (7 days)' $(if ($G.Count -gt 1) { "$($G.Count) times that day." })
        }
    }
    foreach ($E in @((& $From 'Service Control Manager') | Where-Object { $_.Id -ne 7045 })) {
        if (-not (Test-DuringFixUp $E.TimeCreated)) { Add-Event $E.TimeCreated 'Problem' "Service stopped unexpectedly: $($E.Properties[0].Value)" 'Warning' 'Services that crashed (7 days)' }
    }
    if (Get-Command Get-MpThreatDetection -ErrorAction SilentlyContinue) {
        $Names = @{}; foreach ($Th in @(Get-MpThreat -ErrorAction SilentlyContinue)) { $Names["$($Th.ThreatID)"] = $Th }
        foreach ($D in @(Get-MpThreatDetection -ErrorAction SilentlyContinue | Where-Object { $_.InitialDetectionTime -ge $Since14 })) {
            $Th = $Names["$($D.ThreatID)"]
            $Open = if ($Th) { [bool]$Th.IsActive } else { [int]$D.ThreatStatusID -in 0, 1, 105 -or [int]$D.ThreatStatusID -ge 102 }
            Add-Event $D.InitialDetectionTime 'Problem' "Threat found: $(if ($Th.ThreatName) { $Th.ThreatName } else { "threat $($D.ThreatID)" })" $(if ($Open) { 'Problem' } else { 'Warning' }) 'Threats found (30 days)' $(if ($Open) { 'Not dealt with yet.' } else { 'Microsoft Defender dealt with it.' })
        }
    }

    # Starts, restarts, shutdowns and sleep. A restart or shutdown a program asked for (event 1074: who, and why) stands
    # for the shutdown that follows it.
    $Asked = @((& $From 'User32') | ForEach-Object {
        $Who = ("$($_.Properties[0].Value)" -replace '\s*\(.*$', '' | Split-Path -Leaf)
        $Type = "$($_.Properties[4].Value)"
        $Why = "$($_.Properties[2].Value)"
        Add-Event $_.TimeCreated 'Power' "$(if ($Type -match 'restart|neu') { 'Restart' } else { 'Shutdown' }) requested by $Who" -Detail $Why
        $_.TimeCreated
    })
    foreach ($E in (& $From 'Microsoft-Windows-Kernel-General')) {
        if ($E.Id -eq 12) { Add-Event $E.TimeCreated 'Power' 'Windows started' -Row 'Startup time' }
        elseif (-not @($Asked | Where-Object { $E.TimeCreated -ge $_ -and ($E.TimeCreated - $_).TotalMinutes -lt 10 }).Count) { Add-Event $E.TimeCreated 'Power' 'Windows shut down' }
    }
    $Sleeps = @(@((& $From 'Microsoft-Windows-Kernel-Power') | Where-Object { $_.Id -eq 42 }) + @(& $From 'Microsoft-Windows-Power-Troubleshooter'))
    foreach ($G in @($Sleeps | Where-Object { $_.Id -eq 1 } | Group-Object { $_.TimeCreated.ToString('yyyyMMdd') })) {
        $Last = @($G.Group | Sort-Object TimeCreated -Descending)[0]
        Add-Event $Last.TimeCreated 'Power' "Woke from sleep$(if ($G.Count -gt 1) { " ($($G.Count) times that day)" })" -Row 'Waking up'
    }

    # Signing in and out (the session manager's log: who, and from where) and locking (Winlogon's log: notifications 4,
    # lock, and 5, unlock, which each of its subscribers logs; one is used). A lock and its unlock each say how long the
    # computer stayed locked; the lock Windows makes for a moment while signing in is left out. A day with many locks is
    # one entry. Both logs are readable without administrator rights.
    $Sessions = @(Get-WinEvent -MaxEvents 2000 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'Microsoft-Windows-TerminalServices-LocalSessionManager/Operational'; Id = 21, 23, 25; StartTime = $Since14 })
    foreach ($E in $Sessions) {
        $Who = "$($E.Properties[0].Value)"
        if ($Who -notmatch '\\') { continue } # (the system's own sessions)
        $Source = if ($E.Properties.Count -gt 2) { "$($E.Properties[2].Value)" } else { '' }
        $Where = if ($Source -and $Source -ne 'LOCAL') { "Remotely, from $Source (Remote Desktop)." } elseif ($Source) { 'At this computer.' } else { '' }
        switch ($E.Id) {
            21 { Add-Event $E.TimeCreated 'Session' "Signed in: $Who" -Row 'Signed in' -Detail $Where }
            23 { Add-Event $E.TimeCreated 'Session' "Signed out: $Who" -Row 'Signed in' }
            25 { Add-Event $E.TimeCreated 'Session' "Reconnected: $Who" -Row 'Signed in' -Detail $Where }
        }
    }
    $Notes = @(Get-WinEvent -MaxEvents 6000 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'Microsoft-Windows-Winlogon/Operational'; Id = 811; StartTime = $Since14 } |
        Where-Object { "$($_.Properties[0].Value)" -in '4', '5' })
    $By = @($Notes | Group-Object { "$($_.Properties[1].Value)" } | Sort-Object { $_.Name -ne 'Sens' }, { - $_.Count })
    $Locks = New-Object System.Collections.Generic.List[object]
    if ($By) {
        # A lock ends with its unlock, or without one at a sign-out, a start of Windows or the next lock.
        $Ends = @(@($Sessions | Where-Object { $_.Id -eq 23 } | ForEach-Object { @{ When = $_.TimeCreated; Why = 'signed out' } }) + @((& $From 'Microsoft-Windows-Kernel-General') | Where-Object { $_.Id -eq 12 } | ForEach-Object { @{ When = $_.TimeCreated; Why = 'Windows restarted' } }))
        $Unended = { param($At, $Until)
            $End = @($Ends | Where-Object { $_.When -gt $At -and (-not $Until -or $_.When -lt $Until) } | Sort-Object { $_.When })[0]
            $Locks.Add(@{ When = $At; What = 'Locked'; Detail = $(if ($End) { "Then $($End.Why) at $($End.When.ToString('t'))$(if ($End.When.Date -ne $At.Date) { ", $($End.When.ToString('ddd d MMM'))" })." } else { 'Not unlocked since: still locked, or it was signed out or shut down.' }) })
        }
        $Locked = $null
        foreach ($E in @($By[0].Group | Sort-Object TimeCreated)) {
            if ($Locked -and @($Ends | Where-Object { $_.When -gt $Locked -and $_.When -lt $E.TimeCreated }).Count) { & $Unended $Locked $E.TimeCreated; $Locked = $null }
            if ("$($E.Properties[0].Value)" -eq '4') { if ($Locked) { & $Unended $Locked $E.TimeCreated }; $Locked = $E.TimeCreated; continue }
            if ($Locked) {
                $Span = $E.TimeCreated - $Locked
                $Long = if ($Span.TotalDays -ge 1) { '{0} day(s) {1} h' -f [int][Math]::Floor($Span.TotalDays), $Span.Hours } elseif ($Span.TotalHours -ge 1) { '{0} h {1} min' -f [int][Math]::Floor($Span.TotalHours), $Span.Minutes } else { '{0} min' -f [Math]::Max(1, [int][Math]::Floor($Span.TotalMinutes)) }
                if ($Span.TotalSeconds -ge 15) {
                    $Slept = if (@($Sleeps | Where-Object { $_.Id -eq 42 -and $_.TimeCreated -gt $Locked -and $_.TimeCreated -lt $E.TimeCreated }).Count) { ' It slept part of that time.' } else { '' }
                    $Locks.Add(@{ When = $Locked; What = 'Locked'; Detail = "Unlocked $Long later, at $($E.TimeCreated.ToString('t'))$(if ($E.TimeCreated.Date -ne $Locked.Date) { ", $($E.TimeCreated.ToString('ddd d MMM'))" }).$Slept" })
                    $Locks.Add(@{ When = $E.TimeCreated; What = "Unlocked after $Long"; Detail = "Locked since $($Locked.ToString('t'))$(if ($E.TimeCreated.Date -ne $Locked.Date) { ", $($Locked.ToString('ddd d MMM'))" }).$Slept" })
                }
            } else { $Locks.Add(@{ When = $E.TimeCreated; What = 'Unlocked'; Detail = '' }) }
            $Locked = $null
        }
        if ($Locked) { & $Unended $Locked $null }
    }
    foreach ($G in @($Locks | Group-Object { $_.When.ToString('yyyyMMdd') })) {
        if ($G.Count -le 12) { foreach ($L in $G.Group) { Add-Event $L.When 'Session' $L.What -Detail $L.Detail }; continue }
        $Last = @($G.Group | Sort-Object { $_.When } -Descending)[0]
        $Count = @($G.Group | Where-Object { $_.What -eq 'Locked' }).Count
        Add-Event $Last.When 'Session' "Locked and unlocked $Count times that day" -Detail "The last: $($Last.What.ToLower()) at $($Last.When.ToString('t'))."
    }
    # Failed sign-ins (the security log: administrators only), by day: a few are typos, many mean guessing or an old
    # saved password. A browser asking for the Windows password before it shows or fills a saved password (when Windows
    # Hello is not set up or not working) is logged as a failed sign-in too: those are their own entry, a browser a day,
    # and never a warning. An account locked out after too many is its own entry.
    $Denied = @(Get-WinEvent -MaxEvents 3000 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'Security'; Id = 4625, 4740; StartTime = $Since14 })
    $Reasons = @{ 'C000006A' = 'wrong password'; 'C0000064' = 'no such account'; 'C0000234' = 'account locked'; 'C0000072' = 'account turned off'; 'C0000071' = 'password expired'; 'C000006D' = 'wrong user name or password' }
    $Ways = @{ 2 = 'at the screen'; 3 = 'over the network'; 7 = 'unlocking'; 8 = 'over the network'; 10 = 'Remote Desktop'; 11 = 'at the screen' }
    $Fails = @(foreach ($E in @($Denied | Where-Object Id -eq 4625)) {
        $P = $E.Properties
        $Raw = try { [int64]$P[9].Value } catch { [int64]0 }; if (-not $Raw) { $Raw = try { [int64]$P[7].Value } catch { [int64]0 } }
        $Code = '{0:X8}' -f ($Raw -band 0xFFFFFFFFL)
        $Ip = "$($P[19].Value)"
        $User = "$($P[5].Value)" -replace '^-$', ''; $Domain = "$($P[6].Value)" -replace '^-$', ''
        $Program = "$($P[18].Value)"; $Program = if ($Program -and $Program -ne '-') { Split-Path $Program -Leaf } else { '' }
        @{ When = $E.TimeCreated; Account = $(if (-not $User) { 'no account name' } elseif ($Domain) { "$Domain\$User" } else { $User }); Program = $Program
           Why = $(if ($Reasons.ContainsKey($Code)) { $Reasons[$Code] } else { "error 0x$Code" }); How = $Ways[[int]$P[10].Value]
           From = $(if ($Ip -and $Ip -notin '-', '127.0.0.1', '::1') { $Ip } else { '' }) }
    })
    foreach ($G in @($Fails | Where-Object { $Browsers.ContainsKey("$($_.Program)".ToLower()) } | Group-Object { "$($_.When.ToString('yyyyMMdd'))|$("$($_.Program)".ToLower())" })) {
        $Last = @($G.Group | Sort-Object { $_.When } -Descending)[0]
        $Browser = $Browsers["$($Last.Program)".ToLower()]
        Add-Event $Last.When 'Session' "Wrong Windows password typed in $Browser$(if ($G.Count -gt 1) { " ($($G.Count) times that day)" })" -Row 'Failed sign-ins (7 days)' -Detail "$Browser asks for the Windows password before it shows or fills a saved password or card. Not someone signing in to Windows. If Windows Hello (face, fingerprint or PIN) usually does this, it may not have been working."
    }
    foreach ($G in @($Fails | Where-Object { -not $Browsers.ContainsKey("$($_.Program)".ToLower()) } | Group-Object { $_.When.ToString('yyyyMMdd') })) {
        $Last = @($G.Group | Sort-Object { $_.When } -Descending)[0]
        $Who = @($G.Group | Group-Object { $_.Account } | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Name)$(if ($_.Count -gt 1) { " x$($_.Count)" })" }) -join ', '
        $How = @($G.Group | Where-Object { $_.How } | ForEach-Object { $_.How } | Select-Object -Unique) -join ', '
        $Addresses = @($G.Group | Where-Object { $_.From } | ForEach-Object { $_.From } | Select-Object -Unique | Select-Object -First 3) -join ', '
        $What = if ($G.Count -eq 1) { "Failed sign-in: $($Last.Account) ($($Last.Why))" } else { "$($G.Count) failed sign-ins that day" }
        $Programs = @($G.Group | Where-Object { $_.Program } | ForEach-Object { $_.Program } | Select-Object -Unique | Select-Object -First 3) -join ', '
        $Detail = @($(if ($G.Count -gt 1) { "$Who." }), $(if ($How) { "$(([string]$How).Substring(0, 1).ToUpper())$(([string]$How).Substring(1))." }), $(if ($Addresses) { "From $Addresses." }), $(if ($Programs) { "By $Programs." }) | Where-Object { $_ }) -join ' '
        Add-Event $Last.When 'Session' $What $(if ($G.Count -ge 5) { 'Warning' } else { 'Info' }) 'Failed sign-ins (7 days)' $Detail.Trim()
    }
    foreach ($E in @($Denied | Where-Object Id -eq 4740)) { Add-Event $E.TimeCreated 'Session' "Account locked out: $($E.Properties[0].Value)" 'Warning' 'Failed sign-ins (7 days)' 'Too many wrong passwords in a row, so Windows blocked the account for a while.' }

    # More problems: the memory test, a drive warning that it will fail, overheating, the processor held back (nearly
    # always heat), and the disk check.
    foreach ($E in (& $From 'Microsoft-Windows-MemoryDiagnostics-Results')) {
        if ($E.Id -eq 1202) { Add-Event $E.TimeCreated 'Problem' 'Memory test found errors' 'Problem' 'Memory test' 'Windows Memory Diagnostic found errors: a memory module is failing and needs replacing.' }
        else { Add-Event $E.TimeCreated 'Change' 'Memory test: no errors' -Row 'Memory test' -Detail 'Windows Memory Diagnostic tested the memory and found nothing wrong.' }
    }
    foreach ($E in @((& $From 'disk') | Where-Object { $_.Id -eq 52 })) {
        Add-Event $E.TimeCreated 'Problem' 'A drive warned that it is about to fail' 'Problem' 'Disk errors (30 days)' "$(if ($E.Message -match '\\Harddisk(\d+)\\') { "Disk $($Matches[1]). " })Back up your files now and replace the drive."
    }
    foreach ($E in @((& $From 'Microsoft-Windows-Kernel-Power') | Where-Object { $_.Id -in 86, 88 })) {
        Add-Event $E.TimeCreated 'Problem' "$(if ($E.Id -eq 86) { 'Shut down' } else { 'Hibernated' }) because it overheated" 'Problem' 'Processor slowdowns (7 days)' 'It got too hot to keep running: dust in the vents, a failing fan, or a laptop on a bed or a lap.'
    }
    $Slow = @(Get-WinEvent -MaxEvents 5000 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Processor-Power'; Id = 37; StartTime = $Since14 })
    foreach ($G in @($Slow | Group-Object { $_.TimeCreated.ToString('yyyyMMdd') })) {
        # Each processor reports its own seconds: the sum divided by the processors seen is the time for each.
        $Cpus = [Math]::Max(1, @($G.Group | ForEach-Object { "$($_.Properties[0].Value)/$($_.Properties[1].Value)" } | Select-Object -Unique).Count)
        $Minutes = [Math]::Max(1, [Math]::Round(($G.Group | ForEach-Object { [double]$_.Properties[2].Value } | Measure-Object -Sum).Sum / $Cpus / 60))
        $Last = @($G.Group | Sort-Object TimeCreated -Descending)[0]
        Add-Event $Last.TimeCreated 'Problem' "Processor slowed down for about $Minutes min" $(if ($Minutes -ge 30) { 'Warning' } else { 'Info' }) 'Processor slowdowns (7 days)' 'The firmware held the processor below its normal speed, nearly always because of heat or a weak power adapter.'
    }
    $Checks = @(Get-WinEvent -MaxEvents 200 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Chkdsk'; StartTime = $Since14 }) +
        @(try { Get-WinEvent -MaxEvents 50 -ErrorAction Stop -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Wininit'; Id = 1001; StartTime = $Since14 } } catch { })
    foreach ($E in @($Checks | Where-Object { $_ })) {
        $Text = "$($E.Message)"
        $Drive = if ($Text -match '\bon ([A-Z]:)') { " on $($Matches[1])" } else { '' }
        if ($Text -match 'made corrections|has made|fixed|repaired|corrected') { Add-Event $E.TimeCreated 'Problem' "Disk check fixed problems$Drive" 'Warning' 'Disk errors (30 days)' 'Check disk found and fixed damage to the file system. If it happens again, the drive may be failing.' }
        elseif ($Text -match 'found problems|found errors|corruption|further action is required') { Add-Event $E.TimeCreated 'Problem' "Disk check found problems$Drive" 'Problem' 'Disk errors (30 days)' 'Check disk found damage it did not fix: back up your files, then run "Check and repair disks".' }
        elseif ($Text -match 'no problems|found no|no further action') { Add-Event $E.TimeCreated 'Change' "Disk check: no problems$Drive" -Row 'Disk errors (30 days)' }
    }

    # Security turned off: Defender's real-time protection or scanning, and the firewall (each network type).
    $Defender = @(Get-WinEvent -MaxEvents 200 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'Microsoft-Windows-Windows Defender/Operational'; Id = 5000, 5001, 5010, 5012; StartTime = $Since14 })
    $AnyOff = @($Defender | Where-Object { $_.Id -ne 5000 }).Count
    foreach ($E in $Defender) {
        switch ($E.Id) {
            5001 { Add-Event $E.TimeCreated 'Problem' 'Defender real-time protection turned off' 'Warning' 'Microsoft Defender' 'Another antivirus may have taken over, or it was turned off by hand or by a program.' }
            { $_ -in 5010, 5012 } { Add-Event $E.TimeCreated 'Problem' 'Defender scanning turned off' 'Warning' 'Microsoft Defender' 'Defender stopped checking files for viruses.' }
            5000 { if ($AnyOff) { Add-Event $E.TimeCreated 'Problem' 'Defender real-time protection turned back on' -Row 'Microsoft Defender' } }
        }
    }
    $Walls = @(Get-WinEvent -MaxEvents 500 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'Microsoft-Windows-Windows Firewall With Advanced Security/Firewall'; Id = 2003; StartTime = $Since14 })
    foreach ($E in @($Walls | Where-Object { [int]$_.Properties[1].Value -eq 1 })) { # (setting 1: the firewall on or off)
        $Bytes = $E.Properties[3].Value
        $On = if ($Bytes -is [byte[]] -and $Bytes.Length) { $Bytes[0] -ne 0 } else { "$($E.Properties[4].Value)" -notmatch '^(No|0|False)$' }
        $Mask = [int]$E.Properties[0].Value
        $Nets = @($(if ($Mask -band 1) { 'work (domain)' }), $(if ($Mask -band 2) { 'private' }), $(if ($Mask -band 4) { 'public' }) | Where-Object { $_ }) -join ', '
        if ($On) { Add-Event $E.TimeCreated 'Problem' "Firewall turned back on$(if ($Nets) { " ($Nets networks)" })" -Row 'Firewall' }
        else { Add-Event $E.TimeCreated 'Problem' "Firewall turned off$(if ($Nets) { " ($Nets networks)" })" 'Warning' 'Firewall' 'Other computers on the network can reach this one more easily. Turn it back on in Windows Security unless another security program handles it.' }
    }

    # Windows upgraded to a new version (or reinstalled in place): Windows keeps the old version's details under
    # HKLM\SYSTEM\Setup\Source OS, and its install date becomes the upgrade's.
    $Now = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue
    if ($Now.InstallDate) {
        $Upgraded = [DateTimeOffset]::FromUnixTimeSeconds([int64]$Now.InstallDate).LocalDateTime
        $Old = @(Get-ChildItem 'HKLM:\SYSTEM\Setup' -ErrorAction SilentlyContinue | Where-Object { $_.PSChildName -like 'Source OS*' } | ForEach-Object { Get-ItemProperty $_.PSPath } | Sort-Object { [int64]$_.InstallDate } -Descending)[0]
        if ($Old -and $Upgraded -gt $Since14) {
            $Version = "$(if ($Now.DisplayVersion) { $Now.DisplayVersion } else { $Now.ReleaseId }) (build $($Now.CurrentBuild))"
            if ("$($Old.CurrentBuild)" -eq "$($Now.CurrentBuild)") { Add-Event $Upgraded 'Update' "Windows reinstalled in place: $Version" -Row 'Windows' -Detail 'The same version again, as a repair install does.' }
            else { Add-Event $Upgraded 'Update' "Windows upgraded to $Version" -Row 'Windows' -Detail "From $(if ($Old.DisplayVersion) { $Old.DisplayVersion } else { $Old.ReleaseId }) (build $($Old.CurrentBuild))." }
        }
    }

    # New services (a program that runs in the background, or a driver). Malware often adds one; so do many ordinary
    # programs. One whose file is in a user's or a temporary folder is a warning.
    foreach ($E in @((& $From 'Service Control Manager') | Where-Object { $_.Id -eq 7045 })) {
        $Name = "$($E.Properties[0].Value)"; $File = "$($E.Properties[1].Value)".Trim()
        $Odd = $File -match '\\(Users|Temp|AppData|ProgramData)\\|\\Windows\\Temp\\'
        $Driver = $File -match '\.sys"?\s*$'
        Add-Event $E.TimeCreated $(if ($Driver) { 'Driver' } else { 'Program' }) "$(if ($Driver) { 'Driver service' } else { 'Service' }) installed: $Name" $(if ($Odd) { 'Warning' } else { 'Info' }) -Detail "$File$(if ($Odd) { ' It runs from a user or temporary folder, which ordinary programs rarely do: check that you know what it is.' })"
    }

    # USB drives plugged in (each disk Windows sees is logged; bus type 7 is USB), one entry a drive a day.
    $Disks = @(Get-WinEvent -MaxEvents 500 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'Microsoft-Windows-Partition/Diagnostic'; Id = 1006; StartTime = $Since14 } |
        Where-Object { $_.Properties.Count -gt 15 -and "$($_.Properties[13].Value)" -eq '7' -and [uint64]$_.Properties[12].Value -gt 0 })
    foreach ($G in @($Disks | Group-Object { "$($_.TimeCreated.ToString('yyyyMMdd'))|$($_.Properties[14].Value)|$($_.Properties[15].Value)" })) {
        $E = @($G.Group | Sort-Object TimeCreated)[0]
        $Model = ("$($E.Properties[14].Value) $($E.Properties[15].Value)" -replace '\s+', ' ').Trim()
        $Size = [uint64]$E.Properties[12].Value
        $Gb = if ($Size -ge 1TB) { '{0:0.#} TB' -f ($Size / 1TB) } else { '{0:0} GB' -f ($Size / 1GB) }
        Add-Event $E.TimeCreated 'Driver' "USB drive plugged in: $(if ($Model) { $Model } else { 'unnamed' }) ($Gb)" -Detail $(if ($G.Count -gt 1) { "$($G.Count) times that day." })
    }

    # The network dropping: a disconnect not within 3 minutes of sleep, waking, a shutdown or a start (those are
    # expected), by day.
    $Quiet = @($System | Where-Object { ($_.ProviderName -eq 'Microsoft-Windows-Kernel-Power' -and $_.Id -in 42, 107, 109) -or ($_.ProviderName -eq 'Microsoft-Windows-Kernel-General') -or $_.ProviderName -eq 'Microsoft-Windows-Power-Troubleshooter' } | ForEach-Object TimeCreated)
    $Drops = @(Get-WinEvent -MaxEvents 2000 -ErrorAction SilentlyContinue -FilterHashtable @{ LogName = 'Microsoft-Windows-NetworkProfile/Operational'; Id = 10001; StartTime = $Since14 } |
        Where-Object { $At = $_.TimeCreated; -not @($Quiet | Where-Object { [Math]::Abs(($_ - $At).TotalMinutes) -le 3 }).Count })
    foreach ($G in @($Drops | Group-Object { $_.TimeCreated.ToString('yyyyMMdd') })) {
        $Last = @($G.Group | Sort-Object TimeCreated -Descending)[0]
        $Names = @($G.Group | ForEach-Object { "$($_.Properties[0].Value)" } | Where-Object { $_ } | Select-Object -Unique)
        $What = if ($G.Count -eq 1) { "Network disconnected$(if ($Names) { ": $($Names[0])" })" } else { "Network disconnected $($G.Count) times that day" }
        Add-Event $Last.TimeCreated 'Network' $What $(if ($G.Count -ge 5) { 'Warning' } else { 'Info' }) 'Internet' $(if ($G.Count -gt 1 -and $Names) { "From $($Names -join ', ')." } elseif ($G.Count -ge 5) { 'It keeps dropping: restart the router, and update the network driver.' })
    }

    # Restore points and Windows Fix-Up's runs.
    try {
        foreach ($R in @(Get-CimInstance -Namespace root\default -ClassName SystemRestore -ErrorAction Stop)) {
            $When = try { [datetime]::ParseExact("$($R.CreationTime)".Substring(0, 14), 'yyyyMMddHHmmss', $null).ToLocalTime() } catch { $null }
            if ($When -and $When -gt $Since14) { Add-Event $When 'Change' "Restore point: $($R.Description)" -Row 'Restore points' }
        }
    } catch { } # (administrators only)
    foreach ($Run in @($FixUpRuns | Where-Object { $_.Start -gt $Since14 })) { Add-Event $Run.Start 'Change' 'Windows Fix-Up ran' }

    # A remote access program installed (as a program or a service) is a warning: scammers who call pretending to be
    # support install one.
    foreach ($Ev in $Events) {
        if (-not ($Ev.Kind -eq 'Program' -and $Ev.What -match '^(Installed|Service installed)')) { continue }
        foreach ($Tool in $RemoteTools.Keys) {
            if ($Ev.What -notmatch $RemoteTools[$Tool]) { continue }
            $Ev.Level = 'Warning'; $Ev.Row = 'Remote access programs'
            $Ev.Detail = "A remote access program ($Tool): it lets someone else control this computer. If you do not know why it is here, or someone called or messaged offering help, see Remote access programs."
            break
        }
    }
    $Sorted = @($Events | Sort-Object { $_.When } -Descending | Select-Object -First 400)
    $Queue.Enqueue(@{ Kind = 'Timeline'; Events = $Sorted; Total = $Events.Count; Since = $Since14 })
}
Invoke-Check 'Windows Update' {
    $Searcher = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
    $Count = $Searcher.GetTotalHistoryCount()
    $History = @()
    if ($Count) {
        $History = @($Searcher.QueryHistory(0, [Math]::Min($Count, 200)) | Where-Object { $_.Operation -eq 1 -and $_.Title } | ForEach-Object {
            [PSCustomObject]@{ Title = $_.Title; Result = [int]$_.ResultCode; HResult = [int64]$_.HResult -band 4294967295; Date = [datetime]::SpecifyKind($_.Date, 'Utc').ToLocalTime() }
        })
    }
    # Defender's daily definition updates arrive even when the rest of Windows Update is broken, so they are left out.
    # Microsoft Store app updates (titles like "9NRZT3Q9R3DL-Microsoft...") are left out too.
    $History = @($History | Where-Object { $_.Title -notmatch 'Security Intelligence Update|Definition Update|KB2267602' -and $_.Title -notmatch '^[0-9A-Z]{12}-' })
    $Ok = @($History | Where-Object { $_.Result -in 2, 3 } | Sort-Object Date -Descending)
    if ($Ok) {
        $Age = ((Get-Date) - $Ok[0].Date).TotalDays
        if ($Age -gt 60) { Add-Item 'Last update installed' "$($Ok[0].Date.ToString('d')) ($(Format-Age $Ok[0].Date))" 'Warning' 'Windows has not installed updates for a long time. "Reset Windows Update" and "Install all Windows Updates" can help.' }
        else { Add-Item 'Last update installed' "$($Ok[0].Date.ToString('d')) ($(Format-Age $Ok[0].Date))" 'OK' $Ok[0].Title }
    } else {
        # Resetting Windows Update (Windows Fix-Up's "Reset Windows Update" too) clears its history, so look at
        # Windows' list of installed updates and at the update log instead.
        $Found = @()
        $Hotfix = Get-HotFix -ErrorAction SilentlyContinue | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 1
        if ($Hotfix) { $Found += [PSCustomObject]@{ Date = [datetime]$Hotfix.InstalledOn; Title = "$($Hotfix.HotFixID) ($($Hotfix.Description))" } }
        $Installed = Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WindowsUpdateClient'; Id = 19 } 300 |
            Where-Object { "$($_.Properties[0].Value)" -notmatch 'Security Intelligence Update|Definition Update|KB2267602' -and "$($_.Properties[0].Value)" -notmatch '^[0-9A-Z]{12}-' } | Select-Object -First 1
        if ($Installed) { $Found += [PSCustomObject]@{ Date = $Installed.TimeCreated; Title = "$($Installed.Properties[0].Value)" } }
        $Newest = $Found | Sort-Object Date -Descending | Select-Object -First 1
        if ($Newest) {
            $Cleared = "Windows Update's own history is empty, which is normal after Windows Update has been reset; this comes from the list of installed updates. $($Newest.Title)"
            if (((Get-Date) - $Newest.Date).TotalDays -gt 60) { Add-Item 'Last update installed' "$($Newest.Date.ToString('d')) ($(Format-Age $Newest.Date))" 'Warning' "Windows has not installed updates for a long time. $Cleared" }
            else { Add-Item 'Last update installed' "$($Newest.Date.ToString('d')) ($(Format-Age $Newest.Date))" 'OK' $Cleared }
        } else {
            Add-Item 'Last update installed' 'None found' 'Warning' 'Windows Update may not be working. "Reset Windows Update" and "Install all Windows Updates" can help.'
        }
    }
    $Failed = @($History | Where-Object { $_.Result -in 4, 5 -and $_.Date -gt $Since30 } | Sort-Object Date -Descending)
    if ($Failed) {
        $List = ($Failed | Group-Object Title | Select-Object -First 5 | ForEach-Object { '{0} (error 0x{1:X8}{2})' -f $_.Name, $_.Group[0].HResult, $(if ($_.Count -gt 1) { ", $($_.Count) tries" }) }) -join '; '
        Add-Item 'Failed updates (30 days)' "$($Failed.Count)" 'Warning' "$List. Search the error code for its usual cause; ""Reset Windows Update"" fixes many of them."
    } else { Add-Item 'Failed updates (30 days)' 'None' 'OK' }
}
Invoke-Check 'Update services' {
    $Off = @(foreach ($N in 'wuauserv', 'BITS', 'CryptSvc', 'TrustedInstaller', 'UsoSvc') { $S = Get-Service -Name $N -ErrorAction SilentlyContinue; if ($S -and "$($S.StartType)" -eq 'Disabled') { $S.DisplayName } })
    if ($Off) { Add-Item 'Update services' "Disabled: $($Off -join ', ')" 'Problem' 'Windows Update cannot work while these are disabled (often done by "tweak" tools). The standard repairs turn them back on.' }
    else { Add-Item 'Update services' 'Normal' 'OK' }
}
Invoke-Check 'Update policies' {
    $P = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -ErrorAction SilentlyContinue
    $Au = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -ErrorAction SilentlyContinue
    $Set = @()
    if ($P.WUServer -or $Au.UseWUServer -eq 1) { $Set += "update server $(if ($P.WUServer) { $P.WUServer } else { '(set)' })" }
    if ($Au.NoAutoUpdate -eq 1) { $Set += 'automatic updates turned off' }
    if ($P.DisableWindowsUpdateAccess -eq 1) { $Set += 'access to Windows Update blocked' }
    if ($P.TargetReleaseVersion -eq 1) { $Set += "held at version $($P.TargetReleaseVersionInfo)" }
    if ($P.DeferFeatureUpdatesPeriodInDays) { $Set += "feature updates deferred $($P.DeferFeatureUpdatesPeriodInDays) days" }
    if ($P.DoNotConnectToWindowsUpdateInternetLocations -eq 1) { $Set += 'online update locations blocked' }
    if (-not $Set) { Add-Item 'Update policies' 'None' 'OK'; return }
    if ((Get-CimInstance Win32_ComputerSystem).PartOfDomain) { Add-Item 'Update policies' ($Set -join '; ') 'Note' 'Set by policy, probably by your organization.' }
    else { Add-Item 'Update policies' ($Set -join '; ') 'Warning' 'On a home computer these are usually left behind by "tweak" tools or a former job or school. "Reset local Group Policy" removes them.' }
}
Invoke-Check 'Restore points' {
    # Through WMI: Get-ComputerRestorePoint is not in PowerShell 7. Needs administrator rights.
    try { $Points = @(Get-CimInstance -Namespace root\default -ClassName SystemRestore -ErrorAction Stop) } catch { Add-Item 'Restore points' 'Not readable without administrator rights' 'Info'; return }
    if (-not $Points) {
        Add-Item 'Restore points' 'None' 'Note' 'Without a restore point there is no quick way back after a bad update or driver. Turn on System Protection for the Windows drive (Create a restore point in the Start menu), or let Windows Fix-Up make one when it runs.'
        return
    }
    $Dated = @($Points | ForEach-Object {
        $When = try { [datetime]::ParseExact("$($_.CreationTime)".Substring(0, 14), 'yyyyMMddHHmmss', $null).ToLocalTime() } catch { $null }
        [PSCustomObject]@{ When = $When; What = "$($_.Description)" }
    } | Sort-Object When -Descending)
    $Last = $Dated[0]
    $Level = if ($Last.When -and $Last.When -lt (Get-Date).AddDays(-30)) { 'Note' } else { 'OK' }
    $Detail = if ($Level -eq 'Note') { 'The newest restore point is over a month old, so going back would undo a lot. Windows Fix-Up makes one when it runs.' } else { '' }
    Add-Item 'Restore points' "$($Dated.Count), the newest $(if ($Last.When) { "$($Last.When.ToString('yyyy-MM-dd')) ($(Format-Age $Last.When))" })" $Level $Detail -Fields @($Dated | Select-Object -First 5 | ForEach-Object { New-Field $(if ($_.When) { $_.When.ToString('yyyy-MM-dd HH:mm') } else { '' }) $_.What })
}

# ---------------------------------------------------------------------------
Start-Section 'Startup and running programs'
Invoke-Check 'Startup programs' {
    $Commands = @(Get-CimInstance Win32_StartupCommand)
    $Names = @($Commands | ForEach-Object Name | Select-Object -Unique)
    # What each one runs, so an entry with a vague name (or a look-alike of a real program) can be checked.
    $Fields = @($Commands | Group-Object Name | Select-Object -First 25 | ForEach-Object { New-Field $_.Name ((@($_.Group | ForEach-Object { "$($_.Command)" } | Select-Object -Unique)) -join '; ') })
    if ($Names.Count -gt 15) { Add-Item 'Startup programs' "$($Names.Count)" 'Note' ('Many programs start with Windows, which slows down signing in. Turn off the ones you do not need in Task Manager > Startup apps. ' + (($Names | Select-Object -First 25) -join ', ')) $Fields }
    else { Add-Item 'Startup programs' "$($Names.Count)" 'Info' (($Names) -join ', ') $Fields }
}
Invoke-Check 'Startup time' {
    # Windows' own measurement of each start (event 100), from power on to a usable desktop. Needs administrator rights.
    $Starts = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Diagnostics-Performance/Operational'; Id = 100 } -MaxEvents 5 -ErrorAction SilentlyContinue | ForEach-Object {
        $Data = ([xml]$_.ToXml()).Event.EventData.Data
        $Ms = ($Data | Where-Object { $_.Name -eq 'BootTime' } | Select-Object -First 1).'#text'
        if ($Ms) { [PSCustomObject]@{ When = $_.TimeCreated; Seconds = [double]$Ms / 1000 } }
    })
    if (-not $Starts) { return }
    $Last = $Starts[0]
    $Average = ($Starts | Measure-Object Seconds -Average).Average
    $Level = if ($Last.Seconds -ge 120) { 'Note' } else { 'Info' }
    $Detail = if ($Level -eq 'Note') { 'Windows takes a long time to start. Fewer startup programs, a solid-state drive instead of a hard drive, and up-to-date drivers help.' } else { '' }
    Add-Item 'Startup time' "$([int]$Last.Seconds) seconds (on $($Last.When.ToString('yyyy-MM-dd')))" $Level $Detail -Fields @((New-Field "Average of the last $($Starts.Count)" "$([int]$Average) seconds"))
}
Invoke-Check 'Busiest programs' {
    # One line per program, with the processes of a program that runs as many (a browser: one per tab, and helpers)
    # added together and counted; its file shows when the mouse is over it.
    # Each has a bar: its share of the biggest (at least 1 GB, or 10% of the processor, so small numbers stay small).
    # Memory is each process's private working set, as Task Manager shows it: a process's full working set also counts
    # the program files it shares with the program's other processes, so adding those up would count them many times.
    # Reading and writing: each process's reads and writes a second, in bytes. Windows counts them to files, devices and
    # the network together, so a program that downloads a lot shows here too. Bytes, not operations: the count of
    # operations is mostly small calls to drivers (the window manager makes hundreds a second to the graphics driver).
    # The network: each process's traffic from Windows' own network events (FixUpGui.NetTrace, this computer only).
    $Running = @{}
    foreach ($P in @(Get-Process -ErrorAction SilentlyContinue)) { $Running[[int]$P.Id] = $P }
    # Not Windows Fix-Up itself ($PID is the window's process): collecting these details, and updating them live, is what it is busy with.
    $Procs = @(Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Property Name, IDProcess, PercentProcessorTime, WorkingSetPrivate, IODataBytesPersec -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notin '_Total', 'Idle' -and $_.IDProcess -ne $PID } | ForEach-Object {
            $P = $Running[[int]$_.IDProcess]
            [pscustomobject]@{ Name = $(if ($P) { $P.ProcessName } else { $_.Name -replace '#\d+$', '' }); Process = $P; Cpu = [double]$_.PercentProcessorTime; Memory = [double]$_.WorkingSetPrivate; IoBytes = [double]$_.IODataBytesPersec }
        })
    if (-not $Procs) {
        # Without the performance counters (they can be damaged), the full working set, which Get-Process has.
        $Procs = @($Running.Values | Where-Object { $_.Id -ne $PID -and $_.Id -ne 0 } | ForEach-Object { [pscustomobject]@{ Name = $_.ProcessName; Process = $_; Cpu = 0.0; Memory = [double]$_.WorkingSet64; IoBytes = 0.0 } })
    }
    $Programs = @($Procs | Group-Object Name | ForEach-Object {
        $Biggest = $_.Group | Sort-Object Memory -Descending | Select-Object -First 1
        $Path = $_.Group | ForEach-Object { if ($_.Process) { Get-ProcessPath $_.Process } } | Where-Object { $_ } | Select-Object -First 1
        [pscustomobject]@{
            Name = $Biggest.Name; Count = $_.Count; Path = "$Path"
            Cpu = [double]($_.Group | Measure-Object Cpu -Sum).Sum; Memory = [double]($_.Group | Measure-Object Memory -Sum).Sum
            IoBytes = [double]($_.Group | Measure-Object IoBytes -Sum).Sum
        }
    })
    function Format-Program($Program, [string]$Amount) { "$($Program.Name) $Amount$(if ($Program.Count -gt 1) { " ($($Program.Count) processes)" })" }
    $Memory = @($Programs | Sort-Object Memory -Descending | Select-Object -First 6)
    if ($Memory) {
        $MemScale = [Math]::Max([double]1GB, $Memory[0].Memory)
        $MemFields = @($Memory | ForEach-Object { New-Field '' (Format-Program $_ (Format-Size $_.Memory)) $_.Path ($_.Memory / $MemScale) })
        Add-Item 'Using the most memory' "$(Format-Size ([double]($Memory | Measure-Object Memory -Sum).Sum)) for these $($Memory.Count)" 'Info' '' $MemFields
    }
    $Cores = [Environment]::ProcessorCount
    $Cpu = @($Programs | Where-Object { $_.Cpu -gt 0 } | Sort-Object Cpu -Descending | Select-Object -First 5)
    if ($Cpu) {
        $CpuScale = [Math]::Max(10.0, $Cpu[0].Cpu / $Cores)
        $CpuFields = @($Cpu | ForEach-Object { New-Field '' (Format-Program $_ "$([Math]::Round($_.Cpu / $Cores))%") $_.Path (($_.Cpu / $Cores) / $CpuScale) })
        Add-Item 'Using the processor now' "$([Math]::Round(($Cpu | Measure-Object Cpu -Sum).Sum / $Cores))% for these $($Cpu.Count)" 'Info' '' $CpuFields
    }
    function Format-ByteRate([double]$Bytes) { if ($Bytes -ge 1GB) { '{0:N1} GB/s' -f ($Bytes / 1GB) } elseif ($Bytes -ge 1MB) { '{0:N1} MB/s' -f ($Bytes / 1MB) } else { '{0:N0} KB/s' -f ($Bytes / 1KB) } }
    $Drive = @($Programs | Where-Object { $_.IoBytes -ge 1KB } | Sort-Object IoBytes -Descending | Select-Object -First 5)
    if ($Drive) {
        $DriveScale = [Math]::Max([double]1MB, $Drive[0].IoBytes)
        $DriveFields = @($Drive | ForEach-Object { New-Field '' (Format-Program $_ (Format-ByteRate $_.IoBytes)) $_.Path ($_.IoBytes / $DriveScale) })
        Add-Item 'Reading and writing the most' "$(Format-ByteRate ([double]($Drive | Measure-Object IoBytes -Sum).Sum)) for these $($Drive.Count)" 'Info' 'Each program''s reads and writes a second, to files on the drives. Windows counts what it sends and receives over the network here too.' $DriveFields
    }
    $Trace = 'FixUpGui.NetTrace' -as [type]
    if ($Trace) {
        function Format-BitRate([double]$Bits) { if ($Bits -ge 1e9) { '{0:N2} Gbps' -f ($Bits / 1e9) } elseif ($Bits -ge 1e6) { '{0:N1} Mbps' -f ($Bits / 1e6) } else { '{0:N0} Kbps' -f ($Bits / 1e3) } }
        if (-not $Trace::Running) {
            Add-Item 'Using the network now' "$(if ($Trace::LastError) { $Trace::LastError } else { 'Not measured' })" 'Info' 'Windows shows each program''s network traffic only to programs that run as administrator.'
        } else {
            # At least 2 seconds of traffic, right after the window opened.
            $Wait = 2 - $Trace::SecondsSinceTake
            if ($Wait -gt 0) { Start-Sleep -Milliseconds ([int]($Wait * 1000)) }
            $Sample = $Trace::Take()
            $ByName = @{}
            for ($i = 0; $i -lt $Sample.Ids.Count; $i++) {
                $P = $Running[[int]$Sample.Ids[$i]]
                $Name = if ($P) { $P.ProcessName } elseif ($Sample.Ids[$i] -eq 4) { 'System' } else { continue } # (a program that has closed since)
                if (-not $ByName[$Name]) { $ByName[$Name] = [pscustomobject]@{ Name = $Name; Count = 0; Path = "$(if ($P) { Get-ProcessPath $P })"; In = 0.0; Out = 0.0 } }
                $G = $ByName[$Name]
                $G.Count++; $G.In += 8 * $Sample.In[$i] / $Sample.Seconds; $G.Out += 8 * $Sample.Out[$i] / $Sample.Seconds
                if (-not $G.Path -and $P) { $G.Path = "$(Get-ProcessPath $P)" }
            }
            $Net = @($ByName.Values | Where-Object { $_.In + $_.Out -ge 1000 } | Sort-Object { $_.In + $_.Out } -Descending | Select-Object -First 5)
            if ($Net) {
                $NetScale = [Math]::Max(100e3, $Net[0].In + $Net[0].Out)
                $NetFields = @($Net | ForEach-Object { New-Field '' (Format-Program $_ "$(Format-BitRate $_.In) in, $(Format-BitRate $_.Out) out") $_.Path (($_.In + $_.Out) / $NetScale) })
                Add-Item 'Using the network now' "$(Format-BitRate ([double]($Net | Measure-Object In -Sum).Sum)) in, $(Format-BitRate ([double]($Net | Measure-Object Out -Sum).Sum)) out for these $($Net.Count)" 'Info' '' $NetFields
            } else { Add-Item 'Using the network now' 'No traffic right now' 'Info' }
        }
    }
}
Invoke-Check 'Services not running' {
    $Skip = 'sppsvc', 'RemoteRegistry', 'MapsBroker', 'gupdate', 'gupdatem', 'edgeupdate', 'edgeupdatem', 'MicrosoftEdgeElevationService', 'BITS', 'wuauserv', 'UsoSvc', 'WbioSrvc', 'DoSvc', 'TrustedInstaller', 'CDPSvc', 'tiledatamodelsvc', 'ShellHWDetection', 'sedsvc', 'WaaSMedicSvc', 'TabletInputService', 'IntelAudioService'
    $Uptime = (Get-Date) - (Get-CimInstance Win32_OperatingSystem -Property LastBootUpTime).LastBootUpTime
    $Stopped = @(Get-CimInstance Win32_Service -Filter "StartMode='Auto' AND State<>'Running'" | Where-Object {
        $Name = $_.Name
        $Name -notin $Skip -and $Name -notlike 'GoogleUpdater*' -and $Name -notlike 'clr_optimization*' -and
            -not (Test-Path "HKLM:\SYSTEM\CurrentControlSet\Services\$Name\TriggerInfo") -and
            -not ($Uptime.TotalMinutes -lt 10 -and (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$Name").DelayedAutostart -eq 1)
    })
    if (-not $Stopped) { Add-Item 'Services not running' 'None' 'OK'; return }
    $Core = 'Winmgmt', 'EventLog', 'Dhcp', 'Dnscache', 'LanmanWorkstation', 'AudioSrv', 'Audiosrv', 'Spooler', 'Schedule', 'CryptSvc', 'BFE', 'mpssvc', 'WSearch', 'ProfSvc', 'Themes', 'nsi', 'Power', 'PlugPlay', 'RpcSs', 'Wcmsvc', 'WlanSvc', 'netprofm', 'NlaSvc', 'SENS', 'UserManager', 'StateRepository'
    $IsCore = @($Stopped | Where-Object { $Core -contains $_.Name }).Count -gt 0
    Add-Item 'Services not running' (($Stopped | Select-Object -First 10 | ForEach-Object { $_.DisplayName }) -join ', ') $(if ($IsCore) { 'Warning' } else { 'Note' }) 'Set to start automatically but not running. A stopped Windows service (for example Windows Audio, DHCP Client or the Print Spooler) breaks the feature that needs it; the standard repairs restart the core ones.'
}
Invoke-Check 'Temporary files' {
    $Total = 0
    foreach ($Folder in @($env:TEMP, "$env:windir\Temp") | Select-Object -Unique) { $Total += [double](Get-ChildItem -LiteralPath $Folder -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum }
    if ($Total -ge 5GB) { Add-Item 'Temporary files' (Format-Size $Total) 'Note' '"Clean up junk files" removes them.' }
    else { Add-Item 'Temporary files' (Format-Size $Total) 'Info' }
}

# ---------------------------------------------------------------------------
Start-Section 'Apps, Office and Search'
# How programs, scripts and shortcuts open (Get-FileAssociationProblem, the same check the repair makes).
Invoke-Check 'File associations' {
    $Found = @(Get-FileAssociationProblem -UserSids @($UserSid | Where-Object { $_ }))
    if (-not $Found) {
        Add-Item 'File associations' 'Programs, scripts and shortcuts open normally' 'OK' 'How Windows opens programs (.exe, .com), scripts (.bat, .cmd) and shortcuts (.lnk) is set the Windows way.'
        return
    }
    $Types = @($Found | ForEach-Object { $_.Type } | Select-Object -Unique)
    Add-Item 'File associations' "Changed for $($Types -join ', ')" 'Problem' "These files may not open, or may open with the wrong program. Malware does this, and so does a wrong ""Open with"" choice. The repair option ""Fix programs, scripts and shortcuts that don't open"" puts back only these settings, after saving them." -Fields @($Found | ForEach-Object { New-Field $_.Type $_.Text })
}
# The built-in apps that the Start menu, the taskbar, search and the Store are made of: registered for the signed-in
# user (Windows' list of each account's apps), and their files there. When one is missing, Start or search does not
# open. (Read from the registry: the AppX commands are not reliable in PowerShell 7.)
Invoke-Check 'Start menu and built-in apps' {
    $Sid = if ($UserSid) { $UserSid } else { [Security.Principal.WindowsIdentity]::GetCurrent().User.Value }
    $Mine = @(Get-ChildItem -LiteralPath "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\$Sid" -ErrorAction SilentlyContinue | ForEach-Object PSChildName)
    if (-not $Mine) { Add-Item 'Built-in apps' 'Could not be read' 'Info'; return }
    $Build = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild
    $Needed = [ordered]@{ 'Microsoft.Windows.StartMenuExperienceHost' = 'Start menu'; 'Microsoft.Windows.ShellExperienceHost' = 'Taskbar, notifications and quick settings' }
    if ($Build -ge 22000) { $Needed['MicrosoftWindows.Client.CBS'] = 'Search and parts of Start and the taskbar' } else { $Needed['Microsoft.Windows.Search'] = 'Search' }
    $Useful = [ordered]@{ 'Microsoft.WindowsStore' = 'Microsoft Store'; 'Microsoft.DesktopAppInstaller' = 'App Installer (winget)' }
    $Repo = 'Registry::HKEY_CLASSES_ROOT\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages'
    $Missing = @(); $NoFiles = @(); $Removed = @()
    $Fields = @(foreach ($List in $Needed, $Useful) {
        foreach ($Name in $List.Keys) {
            $Full = @($Mine | Where-Object { $_ -like "${Name}_*" } | Sort-Object)[-1]
            if (-not $Full) { if ([object]::ReferenceEquals($List, $Needed)) { $Missing += $List[$Name] } else { $Removed += $List[$Name] }; continue }
            $Root = (Get-ItemProperty -LiteralPath "$Repo\$Full" -ErrorAction SilentlyContinue).PackageRootFolder
            if ($Root -and -not (Test-Path -LiteralPath $Root)) { $NoFiles += $List[$Name] }
            New-Field $List[$Name] "Version $(($Full -split '_')[1])" $Full
        }
    })
    if ($Missing -or $NoFiles) {
        $Value = @(if ($Missing) { "Not registered: $($Missing -join ', ')" }; if ($NoFiles) { "Files missing: $($NoFiles -join ', ')" }) -join '; '
        Add-Item 'Start menu and built-in apps' $Value 'Problem' 'These parts of Windows are missing for this account, so Start, search or the taskbar may not open or respond. The standard repairs register the built-in apps again for every account (step "Re-registering all Windows AppX packages").' $Fields
    } elseif ($Removed) {
        Add-Item 'Start menu and built-in apps' "Not installed: $($Removed -join ', ')" 'Note' 'Probably removed by a clean-up tool. The Microsoft Store comes back with the command "wsreset -i"; App Installer (which provides winget) from the Store or aka.ms/getwinget.' $Fields
    } else {
        Add-Item 'Start menu and built-in apps' 'All there' 'OK' '' $Fields
    }
}
# Store and built-in apps that failed to install or update, from the app installer's log. Error 0x80073D02 only means
# the app was open, and it is tried again later, so it is left out.
Invoke-Check 'App installs (7 days)' {
    $Ev = @(Get-Events @{ LogName = 'Microsoft-Windows-AppXDeploymentServer/Operational'; Level = 1, 2; StartTime = $Since7 } 2000 | Where-Object { "$($_.Message)" -notmatch '0x80073D02' })
    $Failures = @($Ev | ForEach-Object {
        if ("$($_.Message)" -match '([A-Za-z][A-Za-z0-9.\-]+)_\d+\.\d+[\d.]*_') { [PSCustomObject]@{ App = $Matches[1]; When = $_.TimeCreated; Code = $(if ("$($_.Message)" -match '(0x[0-9A-Fa-f]{8})') { $Matches[1].ToUpper() -replace '^0X', '0x' } else { '' }) } }
    })
    if (-not $Failures) { Add-Item 'App installs (7 days)' 'No failures' 'OK'; return }
    # One failure leaves a few lines in the log: count the minutes an app failed in.
    $Groups = @($Failures | Group-Object App | ForEach-Object {
        $Tries = @($_.Group | ForEach-Object { $_.When.ToString('yyyyMMddHHmm') } | Select-Object -Unique).Count
        [PSCustomObject]@{ App = $_.Name; Tries = $Tries; Last = ($_.Group | Sort-Object When -Descending)[0].When; Codes = @($_.Group | ForEach-Object Code | Where-Object { $_ } | Select-Object -Unique) }
    } | Sort-Object Tries -Descending)
    $Fields = @(foreach ($G in ($Groups | Select-Object -First 6)) { New-Field $G.App "$($G.Tries) time(s), last $($G.Last.ToString('g'))$(if ($G.Codes) { ", error $($G.Codes -join ', ')" })" })
    $Core = @($Groups | Where-Object { $_.App -match '^(Microsoft\.Windows\.(StartMenuExperienceHost|ShellExperienceHost|Search)|MicrosoftWindows\.Client\.(CBS|Core)|Microsoft\.WindowsStore|Microsoft\.DesktopAppInstaller|Microsoft\.UI\.Xaml|Microsoft\.VCLibs|Microsoft\.NET\.Native)' })
    $Value = "$(@($Groups | Measure-Object Tries -Sum).Sum) failure(s): $(($Groups | Select-Object -First 4 | ForEach-Object { "$($_.App) x$($_.Tries)" }) -join ', ')"
    if ($Core) {
        Add-Item 'App installs (7 days)' $Value 'Warning' 'Parts of Windows that Start, search or the Store need failed to install or update. The standard repairs register the built-in apps again; "wsreset" (in Start) clears the Store''s cache.' $Fields
    } else {
        Add-Item 'App installs (7 days)' $Value $(if ($Groups[0].Tries -ge 5) { 'Note' } else { 'Info' }) 'Apps that failed to install or update. If one keeps failing: Microsoft Store > Library > Get updates, or uninstall and install it again. Search the error code for its usual cause.' $Fields
    }
}
# Windows Search: the service that finds files from Start and File Explorer, its index (what it has found, kept in the
# search data folder) and its errors.
Invoke-Check 'Search' {
    $S = Get-Service -Name WSearch -ErrorAction SilentlyContinue
    if (-not $S) { Add-Item 'Search' 'Windows Search is not installed' 'Note' 'Start still finds apps and settings, but searching for files is slow and File Explorer cannot search their contents.'; return }
    $Dir = "$((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows Search' -ErrorAction SilentlyContinue).DataDirectory)"
    $Files = if ($Dir) { @(Get-ChildItem -LiteralPath (Join-Path $Dir 'Applications\Windows') -File -Force -ErrorAction SilentlyContinue) } else { @() } # (administrators only)
    $Size = [double]($Files | Measure-Object Length -Sum).Sum
    $Ev = Get-Events @{ LogName = 'Application'; ProviderName = 'Microsoft-Windows-Search'; Level = 1, 2; StartTime = $Since7 } 300
    $Fields = @(
        New-Field 'Service' "$($S.Status), starts $("$($S.StartType)".ToLower())"
        if ($Size) { New-Field 'Index size' (Format-Size $Size) }
        if ($Ev) { New-Field 'Errors (7 days)' "$($Ev.Count), last $($Ev[0].TimeCreated.ToString('g')): $((("$($Ev[0].Message)" -split '(?<=\.)\s+')[0]))" }
    )
    $Rebuild = 'Rebuilding the index usually fixes it: Settings > Privacy & security > Searching Windows > Advanced indexing options > Advanced > Rebuild. It takes a few hours to fill again.'
    if ("$($S.StartType)" -eq 'Disabled') { Add-Item 'Search' 'Turned off' 'Warning' 'Start and File Explorer search for files slowly or not at all. Often done by "tweak" tools: set the Windows Search service back to Automatic (Delayed Start) in Services.' $Fields }
    elseif ($S.Status -ne 'Running') { Add-Item 'Search' 'Not running' 'Warning' 'Searching for files from Start and File Explorer does not work while it is stopped. Restart the computer; if it stays stopped, its index may be damaged.' $Fields }
    elseif ($Ev.Count -ge 3) { Add-Item 'Search' "$($Ev.Count) errors in 7 days" 'Warning' "Windows Search keeps failing, so search results are missing or slow. $Rebuild" $Fields }
    elseif ($Size -ge 20GB) { Add-Item 'Search' "Index is $(Format-Size $Size)" 'Note' "Unusually big: often from folders with millions of files in the index, or an index gone wrong. $Rebuild" $Fields }
    else { Add-Item 'Search' 'Running' 'OK' $(if ($Ev) { "Search results missing or wrong? $Rebuild" } else { '' }) $Fields }
}
# Microsoft Office: which one, its version and update channel, whether it updates itself, and editions that no longer
# get security updates. The list of installed programs names each Office; Click-to-Run Office (Microsoft 365, and 2016
# and later from the internet) keeps its version and channel in its own key.
Invoke-Check 'Microsoft Office' {
    $Keys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    $Products = @(Get-ItemProperty $Keys -ErrorAction SilentlyContinue | Where-Object {
        "$($_.DisplayName)" -match '^Microsoft (Office|365|Visio|Project)\b' -and "$($_.DisplayName)" -notmatch 'Language|Proofing|MUI|Click-to-Run|Shared|Web Components|Viewer|Runtime|Interop|Compatibility|Add-in|Tools|Validation' -and -not $_.SystemComponent -and -not $_.ParentKeyName
    } | Sort-Object DisplayName -Unique)
    if (-not $Products) { Add-Item 'Microsoft Office' 'Not installed' 'Info'; return }
    # When each perpetual Office stopped (or stops) getting security updates. Microsoft 365 is kept up to date.
    $Ends = @{ '2007' = '2017-10-10'; '2010' = '2020-10-13'; '2013' = '2023-04-11'; '2016' = '2025-10-14'; '2019' = '2025-10-14'; '2021' = '2026-10-13'; '2024' = '2029-10-09' }
    $Old = @(foreach ($P in $Products) {
        if ("$($P.DisplayName)" -match '\b(2007|2010|2013|2016|2019|2021|2024)\b') {
            $End = [datetime]::ParseExact($Ends[$Matches[1]], 'yyyy-MM-dd', $null)
            if ($End -lt (Get-Date)) { "$($P.DisplayName) (since $($End.ToString('d')))" }
        }
    })
    $C = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration' -ErrorAction SilentlyContinue
    $Channels = @{
        '492350f6-3a01-4f97-b9c0-c7c6ddf67d60' = 'Current Channel'; '64256afe-f5d9-4f86-8936-8840a6a4f5be' = 'Current Channel (Preview)'; '5440fd1f-7ecb-4221-8110-145efaa6372f' = 'Beta Channel'
        '55336b82-a18d-4dd6-b5f6-9e5095c314a6' = 'Monthly Enterprise Channel'; '7ffbc6bf-bc32-4f92-8982-f9dd17fd3114' = 'Semi-Annual Enterprise Channel'; 'b8f9b850-328d-4355-9145-c59439a0c4cf' = 'Semi-Annual Enterprise Channel (Preview)'
        'f2e724c1-748f-4b47-8fb8-8e0d210e9208' = 'Office 2019'; '5030841d-c919-4594-8d2d-84ae4f96e58e' = 'Office LTSC 2021'; '7983bac0-e531-40cf-be00-fd24fe66619c' = 'Office LTSC 2024'
    }
    $Channel = ''
    foreach ($Url in "$($C.UpdateChannel)", "$($C.CDNBaseUrl)") { if ($Url -match '([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})' -and $Channels[$Matches[1]]) { $Channel = $Channels[$Matches[1]]; break } }
    $Policy = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\office\16.0\common\officeupdate' -ErrorAction SilentlyContinue
    $NoUpdates = $C -and ("$($C.UpdatesEnabled)" -eq 'False' -or $Policy.EnableAutomaticUpdates -eq 0)
    $Task = Get-ScheduledTask -TaskPath '\Microsoft\Office\' -TaskName 'Office Automatic Updates 2.0' -ErrorAction SilentlyContinue
    $Ran = if ($Task) { $Task | Get-ScheduledTaskInfo -ErrorAction SilentlyContinue } else { $null }
    $Fields = @(
        foreach ($P in $Products) { New-Field 'Installed' "$($P.DisplayName) $($P.DisplayVersion)".Trim() }
        if ($C.VersionToReport) { New-Field 'Version' "$($C.VersionToReport)$(if ($C.Platform) { " ($($C.Platform))" })" }
        if ($Channel) { New-Field 'Update channel' $Channel }
        if ($C) { New-Field 'Updates itself' $(if ($NoUpdates) { 'No (turned off)' } else { 'Yes' }) }
        if ($Ran -and $Ran.LastRunTime -and $Ran.LastRunTime.Year -gt 2000) { New-Field 'Last update check' ('{0} ({1}), result 0x{2:X}' -f $Ran.LastRunTime.ToString('g'), (Format-Age $Ran.LastRunTime), $Ran.LastTaskResult) }
    )
    $Repair = 'If Office misbehaves: Settings > Apps > Installed apps > the Office entry > Modify > Quick Repair (Online Repair if that is not enough).'
    $Suites = @($Products | Where-Object { "$($_.DisplayName)" -match '^Microsoft (Office|365)\b' })
    if ($Old) {
        Add-Item 'Microsoft Office' "No longer gets security updates: $($Old -join '; ')" 'Warning' "Opening a harmful document is riskier with it, and newer files may not open properly. Move to Microsoft 365 or a newer Office.$(if ($Suites.Count -gt 1) { ' More than one Office is installed too, which often causes trouble (files open in the wrong one, license errors): keep only one.' }) $Repair" $Fields
    } elseif ($Suites.Count -gt 1) {
        Add-Item 'Microsoft Office' "$($Suites.Count) versions installed" 'Warning' "More than one Office on the same computer often causes trouble: files open in the wrong one, repair prompts, or license errors. Uninstall the one you do not use. $Repair" $Fields
    } elseif ($NoUpdates) {
        Add-Item 'Microsoft Office' "$($Products[0].DisplayName): updates turned off" $(if ((Get-Management).Managed) { 'Note' } else { 'Warning' }) "Office does not install its fixes and security updates. In an Office app: File > Account > Update Options > Enable Updates (an organization may manage this). $Repair" $Fields
    } else {
        Add-Item 'Microsoft Office' "$($Products[0].DisplayName)$(if ($Products.Count -gt 1) { " and $($Products.Count - 1) more" })" 'OK' $Repair $Fields
    }
}
# Programs with newer versions: winget (App Installer) knows, but asking takes a few seconds to a minute online, so
# the window asks only when its button is clicked (-Action). The option "Update installed apps" installs them all.
Invoke-Check 'Program updates' {
    $Winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $Winget) { Add-Item 'Program updates' 'winget is not available' 'Info' 'winget comes with App Installer from the Microsoft Store. Without it, update programs from their own menus (Help > Check for updates).'; return }
    Add-Item 'Program updates' 'Not checked yet' 'Info' 'Asks winget which installed programs have a newer version (it looks online).' -Action @{ Kind = 'Winget'; Path = "$($Winget.Source)" }
}
# ---------------------------------------------------------------------------
# Every installed program (for all users and the signed-in user), as Settings > Apps lists the desktop programs: not
# Windows' own components and updates. Store apps are not included.
Invoke-Check 'Installed programs' {
    $Keys = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') +
        @(if ($UserHive) { "$UserHive\Software\Microsoft\Windows\CurrentVersion\Uninstall" } else { 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall' })
    $Seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $Apps = @(foreach ($K in $Keys) {
        foreach ($Sub in @(Get-ChildItem -LiteralPath $K -ErrorAction SilentlyContinue)) {
            $I = Get-ItemProperty -LiteralPath $Sub.PSPath -ErrorAction SilentlyContinue
            if (-not $I -or -not "$($I.DisplayName)".Trim() -or $I.SystemComponent -eq 1 -or $I.ParentKeyName -or "$($I.ReleaseType)" -match 'Update|Hotfix') { continue }
            $Name = "$($I.DisplayName)".Trim()
            if (-not $Seen.Add("$Name|$($I.DisplayVersion)")) { continue }
            $Date = if ("$($I.InstallDate)" -match '^(\d{4})(\d{2})(\d{2})$') { try { Get-Date -Year $Matches[1] -Month $Matches[2] -Day $Matches[3] } catch { $null } } else { $null }
            [PSCustomObject]@{ Name = $Name; Version = "$($I.DisplayVersion)".Trim(); Publisher = "$($I.Publisher)".Trim(); Date = $Date
                               Size = $(if ($I.EstimatedSize -gt 0) { [double]$I.EstimatedSize * 1KB } else { 0 }); Folder = "$($I.InstallLocation)".Trim('"', ' ') }
        }
    })
    if (-not $Apps) { return }
    $Apps = @($Apps | Sort-Object Name)
    $Fields = @(foreach ($A in $Apps) {
        $Parts = @($A.Version, $A.Publisher, $(if ($A.Date) { "installed $($A.Date.ToString('yyyy-MM-dd'))" }), $(if ($A.Size -ge 1MB) { Format-Size $A.Size })) | Where-Object { $_ }
        New-Field $A.Name ($Parts -join ', ') $(if ($A.Folder) { "Folder: $($A.Folder)" } else { '' })
    })
    $Table = (@("Name`tVersion`tPublisher`tInstalled`tSize (MB)`tFolder") + @($Apps | ForEach-Object { "$($_.Name)`t$($_.Version)`t$($_.Publisher)`t$(if ($_.Date) { $_.Date.ToString('yyyy-MM-dd') })`t$(if ($_.Size) { [Math]::Round($_.Size / 1MB) })`t$($_.Folder)" })) -join "`n"
    Add-Item 'Installed programs' "$($Apps.Count) programs" 'Info' 'The desktop programs installed for everyone and for the signed-in account, as Settings > Apps lists them; Store apps are not included. Right-click to copy them as a table for Excel.' $Fields -Table $Table
}
Start-Section 'Processor and memory'
Invoke-Check 'Processor' {
    $Cpu = @(Get-CimInstance Win32_Processor -Property Name, LoadPercentage, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed, SocketDesignation, VirtualizationFirmwareEnabled)
    $Load = [int](($Cpu | Measure-Object LoadPercentage -Average).Average)
    # With Windows' hypervisor running (Hyper-V, WSL, memory integrity), the processor reports virtualization as off.
    $Virtualization = if ((Get-CimInstance Win32_ComputerSystem).HypervisorPresent) { 'On (in use by Windows)' } elseif ($Cpu[0].VirtualizationFirmwareEnabled) { 'On' } else { 'Off in the BIOS/UEFI settings (needed for virtual machines and WSL)' }
    Add-Item 'Processor' "$($Cpu[0].Name)".Trim() 'Info' "$Load% busy right now." -Fields @(
        (New-Field 'Cores' "$(($Cpu | Measure-Object NumberOfCores -Sum).Sum)")
        (New-Field 'Threads' "$(($Cpu | Measure-Object NumberOfLogicalProcessors -Sum).Sum)")
        (New-Field 'Base speed' $(if ($Cpu[0].MaxClockSpeed) { '{0:N2} GHz' -f ($Cpu[0].MaxClockSpeed / 1000) }))
        (New-Field 'Socket' $Cpu[0].SocketDesignation)
        (New-Field 'Virtualization' $Virtualization)
    )
}
Invoke-Check 'Memory (RAM)' {
    $Os = Get-CimInstance Win32_OperatingSystem -Property TotalVisibleMemorySize, FreePhysicalMemory
    $Total = [double]$Os.TotalVisibleMemorySize * 1KB
    $Free = [double]$Os.FreePhysicalMemory * 1KB
    $UsedPct = [int](100 * ($Total - $Free) / $Total)
    $Level = 'Info'; $Detail = "$UsedPct% in use, $(Format-Size $Free) free."
    if ($Total -lt 3.5GB) { $Level = 'Warning'; $Detail += ' Under 4 GB is too little for Windows 10 and 11 and makes everything slow.' }
    elseif ($UsedPct -ge 90) { $Level = 'Warning'; $Detail += ' Memory is nearly full: see the programs using the most memory below.' }
    # Slots and modules, for anyone thinking of adding memory.
    $Modules = @(Get-CimInstance Win32_PhysicalMemory)
    $Array = Get-CimInstance Win32_PhysicalMemoryArray | Where-Object { $_.Use -eq 3 } | Select-Object -First 1
    $Types = @{ 20 = 'DDR'; 21 = 'DDR2'; 24 = 'DDR3'; 26 = 'DDR4'; 29 = 'LPDDR3'; 30 = 'LPDDR4'; 34 = 'DDR5'; 35 = 'LPDDR5' }
    $Fields = @(
        (New-Field 'Slots used' $(if ($Array.MemoryDevices) { "$($Modules.Count) of $($Array.MemoryDevices)" }))
        (New-Field 'Supports up to' $(if ($Array.MaxCapacityEx) { Format-Size ([double]$Array.MaxCapacityEx * 1KB) }))
    )
    $Fields += @($Modules | ForEach-Object {
        $Bits = @((Format-Size $_.Capacity), $Types[[int]$_.SMBIOSMemoryType], $(if ($_.ConfiguredClockSpeed) { "$($_.ConfiguredClockSpeed) MT/s" }), "$($_.Manufacturer)".Trim(), "$($_.PartNumber)".Trim()) | Where-Object { $_ }
        New-Field "$($_.DeviceLocator)".Trim() ($Bits -join ', ')
    })
    Add-Item 'Memory (RAM)' (Format-Size $Total) $Level $Detail -Fields $Fields
}
Invoke-Check 'Page file' {
    $Cs = Get-CimInstance Win32_ComputerSystem
    $Pf = @(Get-CimInstance Win32_PageFileUsage)
    if (-not $Pf -and -not $Cs.AutomaticManagedPagefile) {
        Add-Item 'Page file' 'None' 'Warning' 'Without a page file, programs can crash when memory runs low and Windows cannot save crash details. Let Windows manage it: Settings > System > About > Advanced system settings > Performance > Advanced.'
    } else {
        $Text = if ($Pf) { ($Pf | ForEach-Object { "$($_.Name), $($_.AllocatedBaseSize) MB (peak use $($_.PeakUsage) MB)" }) -join '; ' } else { 'Managed by Windows' }
        Add-Item 'Page file' $Text 'Info'
    }
}
# Slow from heat: Windows records when the firmware holds the processor below its normal speed (event 37: "limited by
# system firmware", with how many seconds). That is nearly always heat (dust, a failing fan, a laptop on a soft surface)
# or a weak power adapter. The ACPI temperature sensor is shown when the computer has a readable one.
Invoke-Check 'Processor slowdowns (7 days)' {
    $Ev = Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Processor-Power'; Id = 37; StartTime = $Since7 } 5000
    $Temps = @(Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction SilentlyContinue |
        ForEach-Object { [Math]::Round($_.CurrentTemperature / 10 - 273.15) } | Where-Object { $_ -ge 15 -and $_ -le 120 })
    $Fields = @(if ($Temps) { New-Field 'Temperature sensor' "$(($Temps | Sort-Object -Descending | Select-Object -First 1)) C now (the firmware's own sensor; not every computer reports it accurately)" })
    if (-not $Ev) { Add-Item 'Processor slowdowns (7 days)' 'None recorded' 'OK' '' $Fields; return }
    $Seconds = ($Ev | ForEach-Object { [double]$_.Properties[2].Value } | Measure-Object -Sum).Sum
    $Days = @($Ev | ForEach-Object { $_.TimeCreated.Date } | Select-Object -Unique).Count
    # Each processor reports its own seconds, so the sum divided by the processors seen is the time per processor.
    $Cpus = [Math]::Max(1, @($Ev | ForEach-Object { "$($_.Properties[0].Value)/$($_.Properties[1].Value)" } | Select-Object -Unique).Count)
    $Minutes = [Math]::Round($Seconds / $Cpus / 60)
    $Fields = @(New-Field 'Last' $Ev[0].TimeCreated.ToString('g')) + $Fields
    $Level = if ($Days -ge 3 -or $Minutes -ge 60) { 'Warning' } else { 'Note' }
    Add-Item 'Processor slowdowns (7 days)' "Slowed down by the firmware on $Days day(s), about $Minutes minute(s) in all" $Level 'The computer held its processor below normal speed, which makes everything slow. That is nearly always heat: dust in the vents, a failing fan, or a laptop on a bed or a lap. It can also be a weak or wrong power adapter, and some laptops do it on battery to save power.' $Fields
}
# ---------------------------------------------------------------------------
# Power and sleep: the battery, the power plan and its settings, and what can wake the computer. Settings are read with
# powercfg /qh (which includes settings the plan hides, such as the power button) by their fixed names; its last two numbers are the current values plugged in and on battery.
Start-Section 'Power and sleep'
$HasBattery = [bool](Get-CimInstance Win32_Battery | Select-Object -First 1)
function Get-PowerSetting([string]$Group, [string]$Setting) {
    $Values = @(& powercfg.exe /qh SCHEME_CURRENT $Group $Setting 2>$null | ForEach-Object { if ($_ -match ':\s*0x([0-9a-fA-F]+)\s*$') { [Convert]::ToInt64($Matches[1], 16) } })
    if ($Values.Count -ge 2) { return @{ AC = $Values[-2]; DC = $Values[-1] } }
}
function Format-Timeout($Seconds) {
    if ($null -eq $Seconds) { return '' }
    if ($Seconds -eq 0) { return 'Never' }
    if ($Seconds -lt 3600) { $M = [int][Math]::Round($Seconds / 60); return "$M minute$(if ($M -ne 1) { 's' })" }
    $H = [Math]::Round($Seconds / 3600, 1); return "$H hour$(if ($H -ne 1) { 's' })"
}
# A setting's value plugged in, and on a laptop also on battery: "10 minutes plugged in, 5 minutes on battery".
function Format-PowerPair($Pair, [scriptblock]$Format) {
    if (-not $Pair) { return '' }
    $Ac = & $Format $Pair.AC
    if (-not $HasBattery) { return $Ac }
    return "$Ac plugged in, $(& $Format $Pair.DC) on battery"
}

Invoke-Check 'Battery' {
    $Bat = Get-CimInstance Win32_Battery | Select-Object -First 1
    if (-not $Bat) { return }
    $Design = (Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData | Select-Object -First 1).DesignedCapacity
    $Full = (Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity | Select-Object -First 1).FullChargedCapacity
    $Cycles = (Get-CimInstance -Namespace root\wmi -ClassName BatteryCycleCount | Select-Object -First 1).CycleCount
    $Plugged = (Get-CimInstance -Namespace root\wmi -ClassName BatteryStatus | Select-Object -First 1).PowerOnline
    $Fields = @(
        (New-Field 'Charged' "$($Bat.EstimatedChargeRemaining)%$(if ($null -ne $Plugged) { if ($Plugged) { ', plugged in' } else { ', on battery' } })")
        (New-Field 'Holds now' $(if ($Full) { "$([Math]::Round($Full / 1000, 1)) Wh" }))
        (New-Field 'Held when new' $(if ($Design) { "$([Math]::Round($Design / 1000, 1)) Wh" }))
        (New-Field 'Charge cycles' $(if ($Cycles) { "$Cycles" }))
    )
    if ($Design -and $Full) {
        $Health = [int](100 * $Full / $Design)
        $Level = if ($Health -lt 50) { 'Warning' } elseif ($Health -lt 70) { 'Note' } else { 'OK' }
        $Detail = if ($Health -lt 70) { 'A worn battery runs out quickly and can make a laptop switch off suddenly. It can be replaced.' } else { '' }
        Add-Item 'Battery' "$([Math]::Min(100, $Health))% of its original capacity" $Level $Detail -Fields $Fields
    } else {
        Add-Item 'Battery' "Charged $($Bat.EstimatedChargeRemaining)%" 'Info' '' -Fields $Fields
    }
}
Invoke-Check 'Power plan' {
    $Scheme = (& powercfg.exe /getactivescheme) -join ' '
    $Guid = if ($Scheme -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { $Matches[1].ToLowerInvariant() } else { '' }
    $Name = if ($Scheme -match '\s\((.+)\)\s*\*?\s*$') { $Matches[1] } else { 'Unknown' }
    $Plans = @(& powercfg.exe /list | ForEach-Object { if ($_ -match '[0-9a-fA-F-]{36}\s+\((.+)\)\s*\*?\s*$') { $Matches[1] } })
    # Windows 11's power mode (Settings > System > Power) adjusts the Balanced plan.
    $Mode = ''
    if ($Guid -eq '381b4222-f694-41f0-9685-ff5bb260df2e') {
        $Modes = @{ '' = 'Balanced'; '00000000-0000-0000-0000-000000000000' = 'Balanced'; '961cc777-2547-4f9d-8174-7d86181b8a7a' = 'Best power efficiency'; '3af9b8d9-7c97-431d-ad78-34a8bfea439f' = 'Better performance'; 'ded574b5-45a0-4f42-8737-46345c09c238' = 'Best performance' }
        $Overlay = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\User\PowerSchemes' -ErrorAction SilentlyContinue
        if ($Overlay) {
            $Ac = $Modes["$($Overlay.ActiveOverlayAcPowerScheme)".ToLowerInvariant()]
            $Dc = $Modes["$($Overlay.ActiveOverlayDcPowerScheme)".ToLowerInvariant()]
            $Mode = if ($HasBattery) { "$Ac plugged in, $Dc on battery" } else { $Ac }
        }
    }
    $Level = 'Info'; $Detail = ''
    if ($Guid -eq 'a1841308-3541-4fab-bc81-f71556f20b4a') { $Level = 'Note'; $Detail = 'Power saver slows the computer down to save energy. For everyday use choose Balanced in Control Panel > Power Options.' }
    Add-Item 'Power plan' $Name $Level $Detail -Fields @((New-Field 'Power mode' $Mode), (New-Field 'Plans on this computer' ($Plans -join ', ')))
}
Invoke-Check 'Screen and sleep' {
    $Screen = Get-PowerSetting 'SUB_VIDEO' 'VIDEOIDLE'
    $Sleep = Get-PowerSetting 'SUB_SLEEP' 'STANDBYIDLE'
    $Hibernate = Get-PowerSetting 'SUB_SLEEP' 'HIBERNATEIDLE'
    $Timers = Get-PowerSetting 'SUB_SLEEP' 'RTCWAKE'
    $TimerNames = @{ 0 = 'Off'; 1 = 'On'; 2 = 'Important ones only' }
    if (-not $Screen -and -not $Sleep) { return }
    $HibernationOn = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction SilentlyContinue).HibernateEnabled -ne 0
    $Level = 'Info'; $Detail = ''
    if ($HasBattery -and $Sleep -and $Sleep.DC -eq 0) { $Level = 'Note'; $Detail = 'On battery the computer never goes to sleep, so the battery runs flat if it is left on, for example in a bag. Settings > System > Power & battery.' }
    $SleepText = if ($Sleep.AC -eq 0) { 'never sleeps' } else { "sleeps after $((Format-Timeout $Sleep.AC).ToLowerInvariant())" }
    $ScreenText = if ($Screen.AC -eq 0) { 'Screen stays on' } else { "Screen off after $((Format-Timeout $Screen.AC).ToLowerInvariant())" }
    Add-Item 'Screen and sleep' "$ScreenText, $SleepText$(if ($HasBattery) { ' (plugged in)' })" $Level $Detail -Fields @(
        (New-Field 'Turn off the screen' (Format-PowerPair $Screen { Format-Timeout $args[0] }))
        (New-Field 'Sleep' (Format-PowerPair $Sleep { Format-Timeout $args[0] }))
        (New-Field 'Hibernate' $(if ($HibernationOn) { Format-PowerPair $Hibernate { Format-Timeout $args[0] } }))
        (New-Field 'Wake timers' (Format-PowerPair $Timers { $TimerNames[[int]$args[0]] }))
    )
}
Invoke-Check 'Buttons and lid' {
    $Actions = @{ 0 = 'Do nothing'; 1 = 'Sleep'; 2 = 'Hibernate'; 3 = 'Shut down'; 4 = 'Turn off the screen' }
    $Power = Get-PowerSetting 'SUB_BUTTONS' 'PBUTTONACTION'
    $Lid = Get-PowerSetting 'SUB_BUTTONS' 'LIDACTION'
    if (-not $Power) { return }
    Add-Item 'Power button' $Actions[[int]$Power.AC] 'Info' '' -Fields @(
        (New-Field 'Power button' $(if ($HasBattery) { Format-PowerPair $Power { $Actions[[int]$args[0]] } }))
        (New-Field 'Closing the lid' $(if ($HasBattery -and $Lid) { Format-PowerPair $Lid { $Actions[[int]$args[0]] } }))
    )
}
Invoke-Check 'Processor power' {
    $Max = Get-PowerSetting 'SUB_PROCESSOR' 'PROCTHROTTLEMAX'
    $Min = Get-PowerSetting 'SUB_PROCESSOR' 'PROCTHROTTLEMIN'
    if (-not $Max) { return }
    $Level = 'Info'; $Detail = ''
    $Where = 'Control Panel > Power Options > Change plan settings > Change advanced power settings > Processor power management.'
    if ($Max.AC -eq 99) { $Level = 'Note'; $Detail = "The power plan caps the processor at 99% when plugged in, which turns off its boost speed (Turbo Boost or Precision Boost). That runs cooler and quieter but slower; set it to 100% for full speed. $Where" }
    elseif ($Max.AC -lt 99) { $Level = 'Warning'; $Detail = "The power plan holds the processor to $($Max.AC)% when plugged in, so the computer is much slower than it can be. $Where" }
    Add-Item 'Processor power' "Up to $($Max.AC)%$(if ($HasBattery) { ' plugged in' })" $Level $Detail -Fields @(
        (New-Field 'Maximum' (Format-PowerPair $Max { "$($args[0])%" }))
        (New-Field 'Minimum' (Format-PowerPair $Min { "$($args[0])%" }))
    )
}
Invoke-Check 'Hibernation' {
    $Power = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction SilentlyContinue
    $On = $Power.HibernateEnabled -ne 0
    $Fast = $On -and (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction SilentlyContinue).HiberbootEnabled -eq 1
    $File = Get-Item -LiteralPath "$env:SystemDrive\hiberfil.sys" -Force -ErrorAction SilentlyContinue
    $Detail = if ($Fast) { 'With Fast Startup on, Shut down saves Windows to disk instead of closing it, so only Restart starts it fresh.' } else { '' }
    Add-Item 'Hibernation' $(if ($On) { 'On' } else { 'Off' }) 'Info' $Detail -Fields @(
        (New-Field 'Fast Startup' $(if ($Fast) { 'On' } else { 'Off' }))
        (New-Field 'Hibernation file' $(if ($File) { "$(Format-Size $File.Length) ($env:SystemDrive\hiberfil.sys)" }))
    )
}
Invoke-Check 'Waking up' {
    $Devices = @(& powercfg.exe /devicequery wake_armed 2>$null | ForEach-Object { "$_".Trim() } | Where-Object { $_ -and $_ -ne 'NONE' } | Sort-Object -Unique)
    $Wakes = @(Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Power-Troubleshooter'; Id = 1; StartTime = $Since7 } 200)
    $Source = if ($Wakes -and "$($Wakes[0].Message)" -match 'Wake Source:\s*(.+)') { $Matches[1].Trim() } else { '' }
    $Fields = @(
        (New-Field 'Woke from sleep (7 days)' "$($Wakes.Count) time$(if ($Wakes.Count -ne 1) { 's' })")
        (New-Field 'Last woken by' $Source)
    )
    $Fields += @($Devices | ForEach-Object { New-Field 'Can wake it' $_ })
    Add-Item 'Waking up' $(if ($Devices) { "$($Devices.Count) device$(if ($Devices.Count -ne 1) { 's' }) can wake the computer" } else { 'No device can wake the computer' }) 'Info' $(if ($Devices) { 'If the computer wakes up by itself, turn off "Allow this device to wake the computer" for the device in Device Manager (its Power Management tab).' } else { '' }) -Fields $Fields
}
# ---------------------------------------------------------------------------
Start-Section 'Drives'
# Every drive with a letter: internal ones and removable ones (USB sticks, memory cards). Only the Windows drive is
# judged strictly: a full Windows drive breaks updates and programs; a full data drive or USB stick is just full.
Invoke-Check 'Drives' {
    foreach ($V in @(Get-Volume | Where-Object { "$($_.DriveType)" -in 'Fixed', 'Removable' -and $_.DriveLetter -and $_.Size } | Sort-Object DriveLetter)) {
        $Free = [double]$V.SizeRemaining; $Size = [double]$V.Size
        $Pct = [int](100 * $Free / $Size)
        $Letter = "$($V.DriveLetter):"
        $IsSystem = $Letter -eq $env:SystemDrive
        $IsRemovable = "$($V.DriveType)" -eq 'Removable'
        $Level = 'OK'; $Detail = ''
        if ($IsSystem) {
            if ($Free -lt 5GB -or $Pct -lt 5) {
                $Level = 'Problem'
                $Detail = 'Almost full. Windows Update, the Store and many programs fail when the Windows drive is this full. "Clean up junk files" and "Remove old Windows upgrade folders" can free space.'
            } elseif ($Free -lt 20GB -or $Pct -lt 15) {
                $Level = 'Warning'
                $Detail = 'Getting full. "Clean up junk files" and "Remove old Windows upgrade folders" can free space.'
            }
        } elseif ($Pct -lt 5 -or $Free -lt 1GB) {
            $Level = if ($IsRemovable) { 'Note' } else { 'Warning' }
            $Detail = if ($IsRemovable) { 'Almost full. Free space by moving or deleting files on it.' }
                      else { 'Almost full. Programs that save to this drive can fail. Free space by moving or deleting files on it, or by uninstalling programs installed on it.' }
        } elseif ($Pct -lt 10) {
            $Level = 'Note'
            $Detail = 'Getting full. Free space by moving or deleting files on it.'
        }
        if ($V.HealthStatus -and "$($V.HealthStatus)" -ne 'Healthy') {
            $Level = 'Problem'
            $Detail = if ($IsSystem) { "File system status: $($V.HealthStatus). ""Always check the disk for errors"" schedules a repair." }
                      else { "File system status: $($V.HealthStatus). To repair it: in File Explorer, right-click the drive > Properties > Tools > Check." }
        }
        $Name = "Drive $($V.DriveLetter)" + $(if ($V.FileSystemLabel) { " ($($V.FileSystemLabel))" })
        $Fields = @(
            if ($IsRemovable) { New-Field 'Kind' 'Removable (a USB stick or memory card)' }
            New-Field 'File system' "$($V.FileSystem)"
        )
        Add-Item $Name "$(Format-Size $Free) free of $(Format-Size $Size) ($Pct%)" $Level $Detail $Fields -Usage @{ Size = $Size; Free = $Free }
    }
}
# What fills the Windows drive: the usual big items, biggest first, with what to do about each. Folders are counted
# within 15 seconds in all; one still being counted when time runs out shows "at least". Files OneDrive keeps online
# only take no space here and are not counted, and links into other folders are not followed.
Invoke-Check 'What fills the Windows drive' {
    $Clock = [Diagnostics.Stopwatch]::StartNew()
    $Native = 'FixUpGui.Meter' -as [type] # (in the window's process: see its Add-Type)
    function Measure-Folder([string]$Path, [string]$Skip = '') {
        if ($Native) {
            $Size = $Native::FolderSize($Path, $Skip, [Math]::Max(0.0, 15 - $Clock.Elapsed.TotalSeconds))
            return @{ Bytes = $Size[0]; Done = $Size[1] -eq 1 }
        }
        $Total = [double]0; $Done = $true
        $Stack = New-Object System.Collections.Stack
        $Stack.Push((New-Object System.IO.DirectoryInfo $Path))
        while ($Stack.Count) {
            if ($Clock.Elapsed.TotalSeconds -gt 15) { $Done = $false; break }
            $Dir = $Stack.Pop()
            # Offline, RecallOnOpen, RecallOnDataAccess: kept online only.
            try { foreach ($F in $Dir.GetFiles()) { if (-not ([int]$F.Attributes -band 0x441000)) { $Total += $F.Length } } } catch { }
            try { foreach ($D in $Dir.GetDirectories()) { if (-not ([int]$D.Attributes -band 0x400) -and $D.FullName -ne $Skip) { $Stack.Push($D) } } } catch { }
        }
        @{ Bytes = $Total; Done = $Done }
    }
    $Found = New-Object System.Collections.Generic.List[object]
    function Add-Size([string]$Name, [double]$Bytes, [bool]$Done, [string]$Hint) { if ($Bytes -ge 500MB) { $Found.Add(@{ Name = $Name; Bytes = $Bytes; Done = $Done; Hint = $Hint }) } }
    $Root = "$env:SystemDrive\"
    foreach ($F in @(@('hiberfil.sys', 'Hibernation file', 'Needed for hibernation and Fast Startup. "powercfg /h off" removes it, and turns both off.'),
                     @('pagefile.sys', 'Page file', 'Windows manages its size: leave it.'))) {
        $Item = New-Object System.IO.FileInfo (Join-Path $Root $F[0]) # (Get-Item cannot open a file Windows keeps in use)
        if ($Item.Exists) { Add-Size $F[1] $Item.Length $true $F[2] }
    }
    $Temp = if ($UserProfile) { Join-Path $UserProfile 'AppData\Local\Temp' } else { '' }
    $Folders = @(
        , @("$env:windir\SoftwareDistribution\Download", 'Windows Update downloads', '"Clean up junk files" removes them.', '')
        , @("$($env:SystemDrive)\Windows.old", 'Windows.old (the previous Windows)', 'Lets you go back to the previous Windows for 10 days after an upgrade. Disk Cleanup > Clean up system files > Previous Windows installation(s) removes it.', '')
        , @("$($env:SystemDrive)\`$Recycle.Bin", 'Recycle Bin (all accounts)', 'Empty the Recycle Bin.', '')
        , @("$env:windir\Temp", 'Windows temporary files', '"Clean up junk files" removes them.', '')
    )
    if ($UserProfile) {
        $Folders += @(
            , @($Temp, 'Your temporary files', '"Clean up junk files" removes them.', '')
            , @((Join-Path $UserProfile 'Downloads'), 'Downloads', 'Files you downloaded: installers and old downloads can usually go.', '')
            , @((Join-Path $UserProfile 'Desktop'), 'Desktop', 'Your files.', '')
            , @((Join-Path $UserProfile 'Documents'), 'Documents', 'Your files.', '')
            , @((Join-Path $UserProfile 'Pictures'), 'Pictures', 'Your files: move them to an external drive or cloud storage to free space.', '')
            , @((Join-Path $UserProfile 'Videos'), 'Videos', 'Your files: videos are often the biggest; move them to an external drive.', '')
            , @((Join-Path $UserProfile 'Music'), 'Music', 'Your files.', '')
        )
        foreach ($A in @(Get-ChildItem -LiteralPath "$UserHive\Software\Microsoft\OneDrive\Accounts" -ErrorAction SilentlyContinue | ForEach-Object { (Get-ItemProperty -LiteralPath $_.PSPath).UserFolder } | Where-Object { $_ })) {
            $Folders += , @($A, "OneDrive ($([IO.Path]::GetFileName($A)))", 'Files kept on this computer. In OneDrive, right-click a folder > Free up space to keep it online only.', '')
        }
        $Folders += , @((Join-Path $UserProfile 'AppData'), 'App data (programs'' settings and caches)', 'Browsers, games, Teams, Outlook and others keep caches here. Uninstall programs you no longer use; "Clean up junk files" clears browser caches.', $Temp)
    }
    foreach ($F in $Folders) {
        if (-not $F[0] -or -not (Test-Path -LiteralPath $F[0])) { continue }
        if ($F[3]) {
            # App data: each program's folder on its own (Local\Google, Roaming\Discord, ...), so the total says which ones.
            $Parts = @(foreach ($Sub in @(Get-ChildItem -LiteralPath $F[0] -Directory -Force -ErrorAction SilentlyContinue)) {
                foreach ($D in @(Get-ChildItem -LiteralPath $Sub.FullName -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.FullName -ne $F[3] -and -not ([int]$_.Attributes -band 0x400) })) {
                    $Size = Measure-Folder $D.FullName
                    @{ Name = "$($Sub.Name)\$($D.Name)"; Bytes = $Size.Bytes; Done = $Size.Done }
                }
            })
            $Total = [double](($Parts | ForEach-Object { $_.Bytes } | Measure-Object -Sum).Sum)
            $Biggest = @($Parts | Where-Object { $_.Bytes -ge 500MB } | Sort-Object { $_.Bytes } -Descending | Select-Object -First 4 | ForEach-Object { "$($_.Name) $(Format-Size $_.Bytes)" })
            Add-Size $F[1] $Total (-not @($Parts | Where-Object { -not $_.Done }).Count) "$(if ($Biggest) { "Biggest: $($Biggest -join ', '). " })$($F[2])"
            continue
        }
        $Size = Measure-Folder $F[0]
        Add-Size $F[1] $Size.Bytes $Size.Done $F[2]
    }
    # Other accounts' folders, as one total, while time remains.
    $Others = @(Get-ChildItem -LiteralPath "$($env:SystemDrive)\Users" -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.FullName -ne $UserProfile -and $_.Name -notin 'Public', 'Default', 'Default User', 'All Users' -and -not ([int]$_.Attributes -band 0x400) })
    $OtherBytes = 0.0; $OtherDone = $true
    foreach ($O in $Others) { $Size = Measure-Folder $O.FullName; $OtherBytes += $Size.Bytes; if (-not $Size.Done) { $OtherDone = $false } }
    Add-Size "Other accounts ($($Others.Count))" $OtherBytes $OtherDone 'Files of the other people who use this computer: delete accounts that are no longer used in Settings > Accounts > Other users.'
    $Sorted = @($Found | Sort-Object { $_.Bytes } -Descending)
    $Fields = @(foreach ($S in $Sorted) { New-Field $S.Name "$(if (-not $S.Done) { 'at least ' })$(Format-Size $S.Bytes): $($S.Hint)" })
    $Volume = Get-Volume -DriveLetter $env:SystemDrive.TrimEnd(':') -ErrorAction SilentlyContinue
    $Low = $Volume -and $Volume.Size -and ($Volume.SizeRemaining -lt 20GB -or $Volume.SizeRemaining / $Volume.Size -lt 0.15)
    $Detail = 'Programs and Windows itself are not counted: Settings > System > Storage shows them, and Installed apps can be sorted by size.'
    if (-not $Sorted) { Add-Item 'What fills the Windows drive' 'Nothing big among the usual places' 'Info' $Detail; return }
    Add-Item 'What fills the Windows drive' (($Sorted | Select-Object -First 3 | ForEach-Object { "$($_.Name) $(Format-Size $_.Bytes)" }) -join ', ') $(if ($Low) { 'Note' } else { 'Info' }) $Detail $Fields
}
# Mapped network drives. Windows Fix-Up runs as administrator, and Windows keeps an administrator's drive mappings apart
# from the signed-in user's, so the user's saved mappings (HKEY_USERS\<user>\Network) are read as well. Each share's
# space is asked for with a time limit: an offline server would otherwise hold everything up.
Invoke-Check 'Network drives' {
    $Mapped = [ordered]@{}
    foreach ($D in @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=4' -ErrorAction SilentlyContinue)) {
        if ($D.ProviderName) { $Mapped[$D.DeviceID.ToUpperInvariant()] = "$($D.ProviderName)" }
    }
    if ($UserHive) {
        foreach ($Key in @(Get-ChildItem -LiteralPath "$UserHive\Network" -ErrorAction SilentlyContinue)) {
            $Letter = "$($Key.PSChildName.ToUpperInvariant()):"
            $Remote = (Get-ItemProperty -LiteralPath $Key.PSPath -ErrorAction SilentlyContinue).RemotePath
            if ($Remote -and -not $Mapped.Contains($Letter)) { $Mapped[$Letter] = "$Remote" }
        }
    }
    foreach ($Letter in @($Mapped.Keys | Sort-Object)) {
        $Path = $Mapped[$Letter]
        $Probe = [PowerShell]::Create().AddScript({
            param($P)
            $Drive = (New-Object -ComObject Scripting.FileSystemObject).GetDrive($P)
            @{ Size = [double]$Drive.TotalSize; Free = [double]$Drive.AvailableSpace }
        }).AddArgument($Path)
        $Async = $Probe.BeginInvoke()
        $Space = $null
        if ($Async.AsyncWaitHandle.WaitOne(3000)) { $Space = try { @($Probe.EndInvoke($Async))[0] } catch { $null } }
        else { [void]$Probe.BeginStop($null, $null) } # gave up waiting; let it finish on its own
        $Name = "Network drive $($Letter.TrimEnd(':'))"
        $Fields = @(New-Field 'Shared folder' $Path)
        if ($Space -and $Space.Size -gt 0) {
            $Pct = [int](100 * $Space.Free / $Space.Size)
            Add-Item $Name "$(Format-Size $Space.Free) free of $(Format-Size $Space.Size) ($Pct%)" 'Info' '' $Fields -Usage @{ Size = $Space.Size; Free = $Space.Free }
        } else {
            Add-Item $Name 'Space not available' 'Info' 'The shared folder did not answer in time, or it needs a sign-in. Open the drive in File Explorer to check that it works.' $Fields
        }
    }
}
# OneDrive: which accounts are signed in, whether it is running, and which of the user's folders (Desktop, Documents,
# Pictures) it holds. Folders in OneDrive while OneDrive is not running are not being backed up; and "Files On-Demand"
# can make files look present that need the internet to open. How full the OneDrive storage is cannot be read here.
Invoke-Check 'OneDrive' {
    if (-not $UserHive) { Add-Item 'OneDrive' 'Could not be read (no signed-in user found)' 'Info'; return }
    $Accounts = @(Get-ChildItem -LiteralPath "$UserHive\Software\Microsoft\OneDrive\Accounts" -ErrorAction SilentlyContinue |
        Where-Object { $_.PSChildName -eq 'Personal' -or $_.PSChildName -like 'Business*' } |
        ForEach-Object { Get-ItemProperty -LiteralPath $_.PSPath } | Where-Object { $_.UserFolder })
    $Running = @(Get-Process -Name OneDrive -ErrorAction SilentlyContinue).Count -gt 0
    $Shell = Get-ItemProperty -LiteralPath "$UserHive\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" -ErrorAction SilentlyContinue
    $Folders = foreach ($F in @(@('Desktop', 'Desktop'), @('Personal', 'Documents'), @('My Pictures', 'Pictures'))) {
        $Path = "$($Shell.($F[0]))"
        if ($UserProfile -and $Path -like '%USERPROFILE%*') { $Path = $UserProfile + $Path.Substring(13) }
        foreach ($A in $Accounts) { if ($Path -and $Path.StartsWith("$($A.UserFolder)\", [StringComparison]::OrdinalIgnoreCase)) { $F[1]; break } }
    }
    $Folders = @($Folders)
    if (-not $Accounts) { Add-Item 'OneDrive' 'Not set up' 'Info'; return }
    $Fields = @(
        foreach ($A in $Accounts) {
            $Kind = if ($A.PSChildName -eq 'Personal') { 'Personal account' } else { "Work or school$(if ($A.DisplayName) { " ($($A.DisplayName))" })" }
            New-Field $Kind "$(if ($A.UserEmail) { "$($A.UserEmail), " })folder $($A.UserFolder)"
        }
        New-Field 'Running' $(if ($Running) { 'Yes' } else { 'No' })
        New-Field 'Folders it backs up' $(if ($Folders) { $Folders -join ', ' } else { 'None of Desktop, Documents and Pictures' })
    )
    $Hint = 'OneDrive storage that is full stops syncing without much notice: check the OneDrive icon by the clock.'
    if (-not $Running -and $Folders) {
        Add-Item 'OneDrive' "Not running, but it holds $($Folders -join ', ')" 'Warning' "Changes to those folders are not being backed up or synced, and files kept online only cannot be opened. Start OneDrive from the Start menu. $Hint" $Fields
    } elseif (-not $Running) {
        Add-Item 'OneDrive' 'Signed in, not running' 'Note' "Files in the OneDrive folder are not syncing. Start OneDrive from the Start menu if it should be on. $Hint" $Fields
    } else {
        Add-Item 'OneDrive' "Running$(if ($Folders) { "; holds $($Folders -join ', ')" })" 'OK' $(if ($Folders) { "Those folders live in OneDrive: files marked with a cloud icon need the internet to open. $Hint" } else { $Hint }) $Fields
    }
}
Invoke-Check 'Disks' {
    foreach ($D in @(Get-PhysicalDisk | Sort-Object { [int]$_.DeviceId })) {
        $R = $D | Get-StorageReliabilityCounter
        $Bits = @("$($D.MediaType)", "$($D.BusType)", (Format-Size $D.Size)) | Where-Object { $_ -and $_ -ne 'Unspecified' }
        $Notes = @(); $Level = 'OK'
        if ("$($D.HealthStatus)" -ne 'Healthy') {
            $Level = 'Problem'
            $Notes += "Health: $($D.HealthStatus) ($(@($D.OperationalStatus) -join ', ')). Back up your files now: the drive may be failing."
        }
        if ($R) {
            if ($R.Temperature) {
                $Bits += "$($R.Temperature) C"
                if ($R.Temperature -ge 70) { if ($Level -eq 'OK') { $Level = 'Warning' }; $Notes += 'Running hot.' }
            }
            if ($R.Wear) {
                $Bits += "$($R.Wear)% worn"
                if ($R.Wear -ge 80) { if ($Level -eq 'OK') { $Level = 'Warning' }; $Notes += 'Close to the end of its rated life: plan to replace it.' }
            }
            if ($R.ReadErrorsUncorrected -gt 0) { if ($Level -eq 'OK') { $Level = 'Warning' }; $Notes += "$($R.ReadErrorsUncorrected) read errors that could not be corrected." }
            if ($R.PowerOnHours) { $Bits += "$($R.PowerOnHours) hours in use" }
        }
        Add-Item "Disk $($D.DeviceId): $($D.FriendlyName)" ($Bits -join ', ') $Level ($Notes -join ' ')
    }
}
# Each disk's partitions in order, with the gaps between them, for the bar in the window and a line in the report.
Invoke-Check 'Partitions' {
    foreach ($Disk in @(Get-Disk | Where-Object { $_.Size -gt 0 } | Sort-Object Number)) {
        $Parts = New-Object System.Collections.Generic.List[object]
        $At = [double]0
        foreach ($P in @(Get-Partition -DiskNumber $Disk.Number -ErrorAction SilentlyContinue | Sort-Object Offset)) {
            if ($P.Offset - $At -ge 100MB) { $Parts.Add(@{ Kind = 'Free'; Title = 'Unallocated'; Size = [double]($P.Offset - $At) }) }
            $At = [double]($P.Offset + $P.Size)
            $Gpt = "$($P.GptType)".Trim('{}').ToLowerInvariant()
            $Letter = "$($P.DriveLetter)".Trim([char]0)
            $Part = @{ Kind = 'Other'; Title = 'Partition'; Size = [double]$P.Size; Letter = $Letter }
            if ($Gpt -eq 'c12a7328-f81f-11d2-ba4b-00a0c93ec93b' -or "$($P.Type)" -eq 'System') { $Part.Kind = 'System'; $Part.Title = 'EFI system' }
            elseif ($Gpt -eq 'e3c9e316-0b5c-4db8-817d-f92df00215ae' -or "$($P.Type)" -eq 'Reserved') { $Part.Kind = 'System'; $Part.Title = 'Reserved' }
            elseif ($Gpt -eq 'de94bba4-06d1-4d40-a16a-bfd50179d6ac' -or "$($P.Type)" -eq 'Recovery' -or $P.MbrType -eq 39) { $Part.Kind = 'Recovery'; $Part.Title = 'Recovery' }
            elseif ($P.IsActive -and -not $Letter) { $Part.Kind = 'System'; $Part.Title = 'System reserved' }
            else {
                $Volume = $P | Get-Volume -ErrorAction SilentlyContinue
                $Part.Kind = 'Data'
                $Part.Title = if ($Letter) { "${Letter}:" } else { 'No letter' }
                $Part.Label = if ("${Letter}:" -eq $env:SystemDrive) { 'Windows' } else { "$($Volume.FileSystemLabel)" }
                $Part.FileSystem = "$($Volume.FileSystem)"
                if ($Volume.Size) { $Part.Free = [double]$Volume.SizeRemaining }
            }
            $Parts.Add($Part)
        }
        if ($Disk.Size - $At -ge 100MB) { $Parts.Add(@{ Kind = 'Free'; Title = 'Unallocated'; Size = [double]($Disk.Size - $At) }) }
        if (-not $Parts.Count) { $Parts.Add(@{ Kind = 'Free'; Title = 'Unallocated'; Size = [double]$Disk.Size }) }
        $Style = switch ("$($Disk.PartitionStyle)") { 'GPT' { 'GPT' } 'MBR' { 'MBR' } default { 'not set up' } }
        $Fields = @($Parts | ForEach-Object {
            $Bits = @($_.Label, $_.FileSystem, (Format-Size $_.Size)) | Where-Object { $_ }
            New-Field $_.Title "$($Bits -join ', ')$(if ($null -ne $_.Free) { ", $(Format-Size $_.Free) free" })"
        })
        Add-Item "Disk $($Disk.Number) partitions" "$("$($Disk.FriendlyName)".Trim()), $(Format-Size $Disk.Size), $Style" 'Info' '' -Fields $Fields -Map @{ Size = [double]$Disk.Size; Parts = $Parts.ToArray() }
    }
}
Invoke-Check 'Disk check' {
    $Dirty = (& fsutil.exe dirty query $env:SystemDrive) -join ' '
    if ($LASTEXITCODE -eq 0 -and $Dirty -match ' is dirty') {
        Add-Item 'Disk check' "Windows has marked $env:SystemDrive for a disk check" 'Problem' 'The file system needs repair. "Always check the disk for errors" schedules it for the next restart.'
    }
}
Invoke-Check 'Disk errors (30 days)' {
    $Ev = Get-Events @{ LogName = 'System'; ProviderName = 'disk', 'Ntfs', 'Microsoft-Windows-Ntfs', 'stornvme', 'storahci', 'iaStorA', 'iaStorAC', 'iaStorAVC'; StartTime = $Since30 } 2000
    $Ev = @($Ev | Where-Object { $_.Level -in 1, 2, 3 -and (($_.ProviderName -eq 'disk' -and $_.Id -in 7, 51, 153) -or ($_.ProviderName -like '*Ntfs' -and $_.Id -in 55, 98, 137, 140) -or $_.Id -eq 129) })
    if (-not $Ev) { Add-Item 'Disk errors (30 days)' 'None' 'OK'; return }
    # Which disk: "\Device\Harddisk1\DR1" in the message. Errors on the Windows disk matter most.
    $WindowsDisk = (Get-Partition -DriveLetter $env:SystemDrive.TrimEnd(':') -ErrorAction SilentlyContinue).DiskNumber
    $Labelled = @($Ev | ForEach-Object {
        $Disk = if ($_.Message -match '\\Harddisk(\d+)\\') { [int]$Matches[1] } else { $null }
        $What = switch ($_.Id) { 7 { 'bad block' } 51 { 'paging error' } 153 { 'retried read or write' } 129 { 'device reset' } 55 { 'file system damage' } 98 { 'volume needs repair' } default { "$($_.ProviderName -replace '^Microsoft-Windows-', '') event $($_.Id)" } }
        [PSCustomObject]@{ Key = "$What (event $($_.Id))$(if ($null -ne $Disk) { " on disk $Disk" })"; Disk = $Disk; Id = $_.Id }
    })
    $Serious = @($Labelled | Where-Object { $_.Id -in 7, 51, 55 -and ($null -eq $_.Disk -or $_.Disk -eq $WindowsDisk) }).Count
    $Hint = if ($Serious) { 'Bad blocks (disk 7), paging errors (disk 51) and file system damage (Ntfs 55) on the Windows disk point to a failing drive or cable: back up your files.' } else { 'Errors on another disk (often a USB stick or external drive that was unplugged without ejecting) do not affect Windows itself, but that disk may be failing.' }
    Add-Item 'Disk errors (30 days)' (Get-TopList ($Labelled | Group-Object Key)) $(if ($Serious) { 'Problem' } else { 'Warning' }) "Last on $($Ev[0].TimeCreated.ToString('g')). The Windows disk is disk $WindowsDisk. $Hint Resets (129) and retries (153) often come from a storage driver or a loose cable."
}

# ---------------------------------------------------------------------------
Start-Section 'Devices and drivers'
Invoke-Check 'Devices' {
    $Meaning = @{ 1 = 'not configured correctly'; 3 = 'driver may be damaged'; 10 = 'cannot start'; 12 = 'not enough resources'; 14 = 'needs a restart'
                  18 = 'drivers need reinstalling'; 19 = 'settings damaged'; 24 = 'not present or not working'; 28 = 'no driver installed'; 31 = 'not working properly'
                  32 = 'driver disabled'; 37 = 'driver failed to start'; 39 = 'driver missing or damaged'; 41 = 'hardware not found'; 43 = 'stopped after reporting a problem'
                  48 = 'driver blocked'; 52 = 'driver signature could not be verified' }
    $Bad = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -notin 22, 45 })
    if (-not $Bad) { Add-Item 'Devices' 'All working' 'OK'; return }
    foreach ($Device in ($Bad | Select-Object -First 15)) {
        $Code = [int]$Device.ConfigManagerErrorCode
        $What = if ($Meaning[$Code]) { $Meaning[$Code] } else { 'problem' }
        $Name = if ($Device.Name) { $Device.Name } else { $Device.PNPDeviceID }
        Add-Item $Name "Code $Code`: $What" 'Warning' 'Install the driver from the computer maker''s website, or look in Device Manager.'
    }
}
# Devices that dropped off by themselves: Windows logs a device that disappears without being ejected ("surprise
# removed", event 1010) or that stopped answering ("reported to be failing", 1011). Only USB, HID and Bluetooth devices:
# monitors disappear whenever they go to sleep, and network media players come and go.
Invoke-Check 'Devices that dropped (7 days)' {
    $Ev = @(Get-Events @{ LogName = 'Microsoft-Windows-Kernel-PnP/Device Management'; Id = 1010, 1011; StartTime = $Since7 } 5000 |
        Where-Object { "$($_.Properties[0].Value)" -match '^(USB|HID|BTHENUM|BTHLE|BTHLEDEVICE|USBSTOR)\\' })
    $Groups = @($Ev | Group-Object { "$($_.Properties[0].Value)" } | Where-Object { $_.Count -ge 3 -or @($_.Group | Where-Object Id -eq 1011).Count } | Sort-Object Count -Descending)
    if (-not $Groups) { Add-Item 'Devices that dropped (7 days)' 'None' 'OK'; return }
    $Failing = $false
    $Fields = @(foreach ($G in $Groups | Select-Object -First 10) {
        $Device = Get-PnpDevice -InstanceId $G.Name -ErrorAction SilentlyContinue
        $Name = if ($G.Name -match 'VID_0000&PID_0') { 'Unknown USB device (did not answer)' } elseif ($Device.FriendlyName) { "$($Device.FriendlyName)" } else { $G.Name }
        $Bad = @($G.Group | Where-Object Id -eq 1011).Count
        if ($Bad) { $Failing = $true }
        $Days = @($G.Group | ForEach-Object { $_.TimeCreated.Date } | Select-Object -Unique).Count
        New-Field $Name "$($G.Count) time(s) on $Days day(s)$(if ($Bad) { ", $Bad reported failing" }), last on $($G.Group[0].TimeCreated.ToString('g'))"
    })
    $Level = if ($Failing -or $Groups[0].Count -ge 10) { 'Warning' } else { 'Note' }
    $Value = "$($Groups.Count) device(s); the most: $($Groups[0].Count) times"
    Add-Item 'Devices that dropped (7 days)' $Value $Level ('Disconnected without being ejected: unplugged by hand, or dropped by itself. One that drops by itself: try another USB port (on the back of a desktop, not a hub or front panel) and another cable, turn off "Allow the computer to turn off this device to save power" for the USB hubs in Device Manager, and update the chipset driver from the computer maker. "Did not answer" means a device or cable that is failing.') $Fields
}
Invoke-Check 'Graphics' {
    foreach ($G in @(Get-CimInstance Win32_VideoController)) {
        $Date = $G.DriverDate
        $Detail = "Driver $($G.DriverVersion)$(if ($Date) { ', dated ' + $Date.ToString('yyyy-MM-dd') })."
        $Level = 'Info'
        if ($G.Name -match 'Basic Display|Basic Render') { $Level = 'Warning'; $Detail += ' No real graphics driver is installed: get it from the computer maker or the graphics maker (Intel, AMD or NVIDIA).' }
        elseif ($Date -and $Date -lt (Get-Date).AddYears(-2)) { $Level = 'Note'; $Detail += ' An old graphics driver is a common cause of blue screens, flickering and crashes in games and browsers.' }
        $Mode = if ($G.CurrentHorizontalResolution) { " ($($G.CurrentHorizontalResolution) x $($G.CurrentVerticalResolution))" } else { '' }
        Add-Item 'Graphics' "$($G.Name)$Mode" $Level $Detail
    }
}

# "The screen goes black for a second": Windows restarts a graphics driver that stopped responding (event 4101), and
# Windows Error Reporting records it as a "live kernel event" 141 or 117 (a hang it recovered from).
Invoke-Check 'Display driver resets (30 days)' {
    $Tdr = @(Get-Events @{ LogName = 'System'; ProviderName = 'Display'; Id = 4101; StartTime = $Since30 } 500)
    $Live = @(Get-Events @{ LogName = 'Application'; ProviderName = 'Windows Error Reporting'; Id = 1001; StartTime = $Since30 } 1000 |
        Where-Object { "$($_.Properties[2].Value)" -eq 'LiveKernelEvent' -and "$($_.Properties[5].Value)" -in '141', '117' })
    $Times = @(@($Tdr) + @($Live) | ForEach-Object TimeCreated | Sort-Object -Descending)
    # The two often describe the same reset: count resets a minute apart once.
    $Resets = @(); foreach ($T in $Times) { if (-not $Resets -or ($Resets[-1] - $T).TotalSeconds -gt 60) { $Resets += $T } }
    if (-not $Resets) { Add-Item 'Display driver resets (30 days)' 'None' 'OK'; return }
    $Days = @($Resets | ForEach-Object { $_.Date } | Select-Object -Unique).Count
    Add-Item 'Display driver resets (30 days)' "$($Resets.Count) on $Days day(s), last on $($Resets[0].ToString('g'))" $(if ($Resets.Count -ge 3) { 'Warning' } else { 'Note' }) 'The graphics driver stopped responding and Windows restarted it: the screen goes black or freezes for a moment, and games or videos may crash. Install the newest graphics driver from Intel, AMD or NVIDIA (or the computer maker), check that the graphics card is not overheating (dust, fans), and on a desktop that the power supply is strong enough.'
}
# Sound, microphone and camera. The default speaker and microphone, their volume and mute come from Windows' Core Audio
# (a little C#, the same calls the volume icon uses). Turned-off devices come from the audio device list in the
# registry. Privacy settings that block camera or microphone are the signed-in person's.
Invoke-Check 'Sound' {
    $Audio = [bool]('FixUpAudio.Audio' -as [type])
    if (-not $Audio) {
        try {
        Add-Type -ErrorAction Stop -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
namespace FixUpAudio {
    [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumerator { }
    [Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceEnumerator {
        [PreserveSig] int EnumAudioEndpoints(int dataFlow, int stateMask, out IMMDeviceCollection devices);
        [PreserveSig] int GetDefaultAudioEndpoint(int dataFlow, int role, out IMMDevice device);
    }
    [Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDeviceCollection {
        [PreserveSig] int GetCount(out int count);
        [PreserveSig] int Item(int index, out IMMDevice device);
    }
    [Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioSessionManager2 {
        [PreserveSig] int GetAudioSessionControl(IntPtr sessionGuid, int flags, out IntPtr control);
        [PreserveSig] int GetSimpleAudioVolume(IntPtr sessionGuid, int flags, out IntPtr volume);
        [PreserveSig] int GetSessionEnumerator(out IAudioSessionEnumerator sessions);
    }
    [Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioSessionEnumerator {
        [PreserveSig] int GetCount(out int count);
        [PreserveSig] int GetSession(int index, out IAudioSessionControl2 session);
    }
    [Guid("bfb7ff88-7239-4fc9-8fa2-07c950be9c6d"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioSessionControl2 {
        [PreserveSig] int GetState(out int state);
        [PreserveSig] int GetDisplayName(out IntPtr name);
        [PreserveSig] int SetDisplayName(IntPtr name, IntPtr context);
        [PreserveSig] int GetIconPath(out IntPtr path);
        [PreserveSig] int SetIconPath(IntPtr path, IntPtr context);
        [PreserveSig] int GetGroupingParam(out Guid grouping);
        [PreserveSig] int SetGroupingParam(IntPtr grouping, IntPtr context);
        [PreserveSig] int RegisterAudioSessionNotification(IntPtr notify);
        [PreserveSig] int UnregisterAudioSessionNotification(IntPtr notify);
        [PreserveSig] int GetSessionIdentifier(out IntPtr id);
        [PreserveSig] int GetSessionInstanceIdentifier(out IntPtr id);
        [PreserveSig] int GetProcessId(out int processId);
    }
    [Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IMMDevice {
        [PreserveSig] int Activate(ref Guid iid, int clsCtx, IntPtr activationParams, [MarshalAs(UnmanagedType.IUnknown)] out object iface);
        [PreserveSig] int OpenPropertyStore(int access, out IPropertyStore store);
        [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id);
        [PreserveSig] int GetState(out int state);
    }
    [Guid("886d8eeb-8cf2-4446-8d02-cdba1dbdcf99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPropertyStore {
        [PreserveSig] int GetCount(out int count);
        [PreserveSig] int GetAt(int index, out PropertyKey key);
        [PreserveSig] int GetValue(ref PropertyKey key, out PropVariant value);
    }
    [StructLayout(LayoutKind.Sequential)] struct PropertyKey { public Guid FormatId; public int PropertyId; }
    [StructLayout(LayoutKind.Explicit)] struct PropVariant { [FieldOffset(0)] public short Type; [FieldOffset(8)] public IntPtr Pointer; }
    [Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IAudioEndpointVolume {
        [PreserveSig] int RegisterControlChangeNotify(IntPtr notify);
        [PreserveSig] int UnregisterControlChangeNotify(IntPtr notify);
        [PreserveSig] int GetChannelCount(out int count);
        [PreserveSig] int SetMasterVolumeLevel(float level, ref Guid context);
        [PreserveSig] int SetMasterVolumeLevelScalar(float level, ref Guid context);
        [PreserveSig] int GetMasterVolumeLevel(out float level);
        [PreserveSig] int GetMasterVolumeLevelScalar(out float level);
        [PreserveSig] int SetChannelVolumeLevel(int channel, float level, ref Guid context);
        [PreserveSig] int SetChannelVolumeLevelScalar(int channel, float level, ref Guid context);
        [PreserveSig] int GetChannelVolumeLevel(int channel, out float level);
        [PreserveSig] int GetChannelVolumeLevelScalar(int channel, out float level);
        [PreserveSig] int SetMute(bool mute, ref Guid context);
        [PreserveSig] int GetMute(out bool mute);
    }
    public class Endpoint { public string Id; public string Name; public int Volume = -1; public bool Muted; }
    public static class Audio {
        // The processes recording from any microphone right now: active audio sessions on the turned-on input devices.
        public static int[] RecordingProcesses() {
            System.Collections.Generic.List<int> ids = new System.Collections.Generic.List<int>();
            IMMDeviceEnumerator devices = (IMMDeviceEnumerator)new MMDeviceEnumerator();
            IMMDeviceCollection inputs;
            if (devices.EnumAudioEndpoints(1, 1, out inputs) != 0 || inputs == null) return ids.ToArray();
            int count;
            inputs.GetCount(out count);
            for (int i = 0; i < count; i++) {
                IMMDevice device;
                if (inputs.Item(i, out device) != 0 || device == null) continue;
                Guid iid = typeof(IAudioSessionManager2).GUID;
                object manager;
                if (device.Activate(ref iid, 23, IntPtr.Zero, out manager) != 0) continue;
                IAudioSessionEnumerator sessions;
                if (((IAudioSessionManager2)manager).GetSessionEnumerator(out sessions) != 0 || sessions == null) continue;
                int sessionCount;
                sessions.GetCount(out sessionCount);
                for (int j = 0; j < sessionCount; j++) {
                    IAudioSessionControl2 session;
                    if (sessions.GetSession(j, out session) != 0 || session == null) continue;
                    int state, processId;
                    // State 1: active (recording now). Process 0 is the system's own sounds.
                    if (session.GetState(out state) == 0 && state == 1 && session.GetProcessId(out processId) == 0 && processId != 0 && !ids.Contains(processId)) ids.Add(processId);
                }
            }
            return ids.ToArray();
        }
        // flow: 0 output (speakers), 1 input (microphones); role 1: the default for music and videos.
        public static Endpoint Default(int flow) {
            IMMDeviceEnumerator devices = (IMMDeviceEnumerator)new MMDeviceEnumerator();
            IMMDevice device;
            if (devices.GetDefaultAudioEndpoint(flow, 1, out device) != 0 || device == null) return null;
            Endpoint result = new Endpoint();
            string id;
            if (device.GetId(out id) == 0) result.Id = id;
            IPropertyStore store;
            if (device.OpenPropertyStore(0, out store) == 0) {
                PropertyKey key = new PropertyKey { FormatId = new Guid("a45c254e-df1c-4efd-8020-67d146a850e0"), PropertyId = 14 };
                PropVariant value;
                if (store.GetValue(ref key, out value) == 0 && value.Type == 31) result.Name = Marshal.PtrToStringUni(value.Pointer);
            }
            Guid iid = typeof(IAudioEndpointVolume).GUID;
            object control;
            if (device.Activate(ref iid, 23, IntPtr.Zero, out control) == 0) {
                IAudioEndpointVolume volume = (IAudioEndpointVolume)control;
                float level; bool muted;
                if (volume.GetMasterVolumeLevelScalar(out level) == 0) result.Volume = (int)Math.Round(level * 100);
                if (volume.GetMute(out muted) == 0) result.Muted = muted;
            }
            return result;
        }
    }
}
"@
        $Audio = $true
        } catch { } # compiling is blocked (some security programs and policies): the device list still works
    }
    $Boot = (Get-CimInstance Win32_OperatingSystem -Property LastBootUpTime).LastBootUpTime
    $RunningPaths = @(Get-Process -ErrorAction SilentlyContinue | ForEach-Object { Get-ProcessPath $_ } | Where-Object { $_ })
    # The audio devices Windows knows (output: Render, input: Capture): state 1 on, 2 turned off, 4 not present, 8 unplugged.
    function Get-AudioDevices([string]$Kind) {
        foreach ($K in @(Get-ChildItem -LiteralPath "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\$Kind" -ErrorAction SilentlyContinue)) {
            $State = [int](Get-ItemProperty -LiteralPath $K.PSPath).DeviceState
            $Props = Get-ItemProperty -LiteralPath (Join-Path $K.PSPath 'Properties') -ErrorAction SilentlyContinue
            $Name = "$($Props.'{a45c254e-df1c-4efd-8020-67d146a850e0},2')"
            $Card = "$($Props.'{b3f8fa53-0004-438e-9003-51a46e139bfc},6')"
            [pscustomobject]@{ Name = $(if ($Card) { "$Name ($Card)" } else { $Name }); State = $State }
        }
    }
    # Camera or microphone privacy: the policy, the switch for the whole device, the signed-in person's switch, and the
    # one for desktop apps. And which app is using it now (started since the last restart and not yet stopped, and for a
    # desktop app, that program running). Newer Windows no longer keeps this record up to date (it moved to a database
    # only the system can read), so it only ever adds a camera in use; the microphone's comes from the audio engine.
    function Get-Privacy([string]$Kind) {
        $Policy = [int](Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' -ErrorAction SilentlyContinue).$(if ($Kind -eq 'webcam') { 'LetAppsAccessCamera' } else { 'LetAppsAccessMicrophone' })
        $Store = "SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\$Kind"
        $Device = "$((Get-ItemProperty -LiteralPath "HKLM:\$Store" -ErrorAction SilentlyContinue).Value)"
        $User = if ($UserHive) { "$((Get-ItemProperty -LiteralPath "$UserHive\$Store" -ErrorAction SilentlyContinue).Value)" } else { '' }
        $Desktop = if ($UserHive) { "$((Get-ItemProperty -LiteralPath "$UserHive\$Store\NonPackaged" -ErrorAction SilentlyContinue).Value)" } else { '' }
        $What = if ($Kind -eq 'webcam') { 'Camera' } else { 'Microphone' }
        $Blocked = if ($Policy -eq 2) { 'turned off by an organization''s policy' }
                   elseif ($Device -eq 'Deny') { "turned off for the whole computer (Settings > Privacy & security > $What > $What access)" }
                   elseif ($User -eq 'Deny') { "turned off for apps (Settings > Privacy & security > $What > Let apps access your $($What.ToLower()))" }
                   elseif ($Desktop -eq 'Deny') { "turned off for desktop programs such as Zoom and Teams (Settings > Privacy & security > $What > Let desktop apps access)" }
                   else { '' }
        $Uses = @(if ($UserHive) {
            foreach ($K in @(Get-ChildItem -LiteralPath "$UserHive\$Store" -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath "$UserHive\$Store\NonPackaged" -ErrorAction SilentlyContinue)) {
                if ($K.PSChildName -eq 'NonPackaged') { continue }
                $P = Get-ItemProperty -LiteralPath $K.PSPath
                if (-not $P.LastUsedTimeStart) { continue }
                $Path = if ($K.PSParentPath -like '*NonPackaged') { $K.PSChildName -replace '#', '\' } else { '' }
                $App = if ($Path) { [IO.Path]::GetFileNameWithoutExtension($Path) } else { ($K.PSChildName -split '_')[0] }
                $Start = [DateTime]::FromFileTime([long]$P.LastUsedTimeStart)
                $Stop = if ($P.LastUsedTimeStop) { [DateTime]::FromFileTime([long]$P.LastUsedTimeStop) } else { $null }
                $Now = -not $Stop -and $Start -gt $Boot -and (-not $Path -or $RunningPaths -contains $Path)
                [pscustomobject]@{ App = $App; Now = [bool]$Now; Last = $(if ($Stop) { $Stop } else { $Start }) }
            }
        })
        @{
            Blocked = $Blocked
            InUse = @($Uses | Where-Object Now | ForEach-Object App | Select-Object -Unique)
        }
    }
    $Service = Get-CimInstance Win32_Service -Filter "Name='Audiosrv'"
    $ServiceOk = $Service.State -eq 'Running'

    # Speakers and headphones.
    $Out = if ($Audio) { try { [FixUpAudio.Audio]::Default(0) } catch { $null } } else { $null }
    $Outputs = @(Get-AudioDevices 'Render')
    $Off = @($Outputs | Where-Object State -eq 2 | ForEach-Object Name)
    $Fields = @(
        if ($Out) { New-Field 'Volume' $(if ($Out.Volume -ge 0) { "$($Out.Volume)%$(if ($Out.Muted) { ', muted' })" }) }
        New-Field 'Other outputs' "$(@($Outputs | Where-Object { $_.State -eq 1 }).Count - [int][bool]$Out) more turned on"
        if ($Off) { New-Field 'Turned off' ($Off -join '; ') }
        New-Field 'Windows Audio service' "$($Service.State)"
    )
    if (-not $Audio) { Add-Item 'Sound output' "$(@($Outputs | Where-Object State -eq 1).Count) turned on (volume and mute could not be read)" 'Info' '' $Fields }
    elseif (-not $ServiceOk) { Add-Item 'Sound output' 'Windows Audio is not running' 'Problem' 'Without the Windows Audio service there is no sound at all. The standard repairs start it; restarting the computer usually does too.' $Fields }
    elseif (-not $Out) { Add-Item 'Sound output' 'No speakers or headphones' 'Problem' "No sound device is turned on.$(if ($Off) { ' Some are turned off: Settings > System > Sound > All sound devices.' } else { ' Check that speakers or headphones are plugged in, and the sound driver in Device Manager.' })" $Fields }
    elseif ($Out.Muted -or $Out.Volume -eq 0) { Add-Item 'Sound output' "$($Out.Name): $(if ($Out.Muted) { 'muted' } else { 'volume 0' })" 'Warning' 'Nothing can be heard: unmute it or turn the volume up with the speaker icon by the clock (or the keyboard''s volume keys).' $Fields }
    else { Add-Item 'Sound output' "$($Out.Name), volume $($Out.Volume)%" 'OK' 'If sound comes out of the wrong device, pick another with the speaker icon by the clock.' $Fields }

    # Microphone.
    $In = if ($Audio) { try { [FixUpAudio.Audio]::Default(1) } catch { $null } } else { $null }
    $Mic = Get-Privacy 'microphone'
    # Who records right now, from the audio engine itself (Windows' privacy record is not reliable for this).
    if ($Audio) { try { $Mic.InUse = @([FixUpAudio.Audio]::RecordingProcesses() | ForEach-Object { (Get-Process -Id $_ -ErrorAction SilentlyContinue).ProcessName } | Where-Object { $_ } | Select-Object -Unique) } catch { } }
    $Fields = @(
        if ($In) { New-Field 'Level' $(if ($In.Volume -ge 0) { "$($In.Volume)%$(if ($In.Muted) { ', muted' })" }) }
        New-Field 'Access for apps' $(if ($Mic.Blocked) { $Mic.Blocked } else { 'Allowed' })
        New-Field 'In use now by' ($Mic.InUse -join ', ')
    )
    if (-not $Audio) { Add-Item 'Microphone' "Access for apps: $(if ($Mic.Blocked) { $Mic.Blocked } else { 'allowed' }) (level and mute could not be read)" $(if ($Mic.Blocked) { 'Warning' } else { 'Info' }) '' $Fields }
    elseif (-not $In) { Add-Item 'Microphone' 'None' 'Info' 'No microphone is turned on (a webcam or headset usually has one).' $Fields }
    elseif ($Mic.Blocked) { Add-Item 'Microphone' "$($In.Name): apps cannot use it" 'Warning' "Access is $($Mic.Blocked), so calls and recordings get no sound from it." $Fields }
    elseif ($In.Muted -or $In.Volume -eq 0) { Add-Item 'Microphone' "$($In.Name): $(if ($In.Muted) { 'muted' } else { 'level 0' })" 'Warning' 'Others cannot hear you: Settings > System > Sound > the microphone > Input volume, and unmute it there.' $Fields }
    else { Add-Item 'Microphone' "$($In.Name), level $($In.Volume)%" 'OK' '' $Fields }

    # Camera.
    $Cameras = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.PNPClass -in 'Camera', 'Image' -and $_.Name -notmatch 'scanner|printer' })
    $Cam = Get-Privacy 'webcam'
    $Working = @($Cameras | Where-Object { -not $_.ConfigManagerErrorCode })
    $Fields = @(
        foreach ($C in $Cameras) { New-Field 'Camera' "$($C.Name): $(switch ([int]$C.ConfigManagerErrorCode) { 0 { 'working' } 22 { 'turned off in Device Manager' } default { "problem (code $_)" } })" }
        New-Field 'Access for apps' $(if ($Cam.Blocked) { $Cam.Blocked } else { 'Allowed' })
        New-Field 'In use now by' ($Cam.InUse -join ', ')
    )
    if (-not $Cameras) { Add-Item 'Camera' 'None found' 'Info' 'A laptop camera that is missing may be turned off with a key (often F8 or F10 with a camera icon) or a slider over the lens.' $Fields }
    elseif (-not $Working) { Add-Item 'Camera' 'Not working' 'Warning' 'Turn the camera on in Device Manager (Cameras), or reinstall its driver from the computer maker.' $Fields }
    elseif ($Cam.Blocked) { Add-Item 'Camera' 'Apps cannot use it' 'Warning' "Access is $($Cam.Blocked)." $Fields }
    elseif ($Cam.InUse) { Add-Item 'Camera' "In use by $($Cam.InUse -join ', ')" 'Info' 'Most cameras work for one app at a time: close the other app if another one shows a black picture.' $Fields }
    else { Add-Item 'Camera' "$(@($Working | ForEach-Object Name) -join ', ')" 'OK' 'A black picture with a camera that works: check for a privacy shutter over the lens or a camera key on the keyboard.' $Fields }
}
Invoke-Check 'Displays' {
    $Makers = @{ ACR = 'Acer'; AOC = 'AOC'; APP = 'Apple'; AUS = 'ASUS'; BNQ = 'BenQ'; DEL = 'Dell'; GSM = 'LG'; HWP = 'HP'; LEN = 'Lenovo'; MSI = 'MSI'; PHL = 'Philips'; SAM = 'Samsung'; SNY = 'Sony'; VSC = 'ViewSonic'; GBT = 'Gigabyte'; HPN = 'HP'; IVM = 'iiyama'; NEC = 'NEC'; MEI = 'Panasonic'; SHP = 'Sharp'; TCL = 'TCL'; HSD = 'HannStar' }
    $Links = @{}; foreach ($Pair in @{ 0 = 'VGA'; 4 = 'DVI'; 5 = 'HDMI'; 6 = 'built in'; 10 = 'DisplayPort'; 11 = 'built in'; 13 = 'built in'; 15 = 'wireless'; 16 = 'wireless'; 2147483648 = 'built in' }.GetEnumerator()) { $Links[[long]$Pair.Key] = $Pair.Value }
    $Sizes = @{}; foreach ($B in @(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBasicDisplayParams -ErrorAction SilentlyContinue)) { if ($B.MaxHorizontalImageSize) { $Sizes[$B.InstanceName] = [Math]::Round([Math]::Sqrt([Math]::Pow($B.MaxHorizontalImageSize, 2) + [Math]::Pow($B.MaxVerticalImageSize, 2)) / 2.54) } }
    $Kinds = @{}; foreach ($C in @(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorConnectionParams -ErrorAction SilentlyContinue)) { $Kinds[$C.InstanceName] = $Links[[long]$C.VideoOutputTechnology] }
    function Get-EdidText($Codes) { return (-join @($Codes | Where-Object { $_ } | ForEach-Object { [char]$_ })).Trim() }
    $Monitors = @(Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorID -ErrorAction Stop | Where-Object { $_.Active })
    if (-not $Monitors) { return }
    $Fields = @($Monitors | ForEach-Object {
        $Code = Get-EdidText $_.ManufacturerName
        $Maker = if ($Makers[$Code]) { $Makers[$Code] } else { $Code }
        $Name = Get-EdidText $_.UserFriendlyName
        $Serial = Get-EdidText $_.SerialNumberID
        $Bits = @($(if ($Sizes[$_.InstanceName]) { "$($Sizes[$_.InstanceName]) inch" }), $Kinds[$_.InstanceName], $(if ($Serial -and $Serial -ne '0') { "serial $Serial" })) | Where-Object { $_ }
        $Label = if ($Name) { if ($Name -like "$Maker*") { $Name } else { "$Maker $Name" } } elseif ($Kinds[$_.InstanceName] -eq 'built in') { 'Built-in screen' } else { "$Maker screen" }
        New-Field $Label ($Bits -join ', ')
    })
    Add-Item 'Displays' "$($Monitors.Count) connected" 'Info' '' -Fields $Fields
}
Invoke-Check 'Printers' {
    $Spooler = Get-Service -Name Spooler -ErrorAction SilentlyContinue
    if ($Spooler -and "$($Spooler.Status)" -ne 'Running') {
        Add-Item 'Printers' 'The Print Spooler service is not running' 'Warning' 'Nothing can print until it runs. Restarting the computer usually starts it; Windows Fix-Up also restarts it when it runs.'
        return
    }
    $Printers = @(Get-CimInstance Win32_Printer | Sort-Object { -not $_.Default }, Name)
    if (-not $Printers) { Add-Item 'Printers' 'None' 'Info'; return }
    $Jobs = @(Get-CimInstance Win32_PrintJob -ErrorAction SilentlyContinue)
    $States = @{ 4 = 'printing'; 5 = 'warming up'; 6 = 'stopped'; 7 = 'offline' }
    $Fields = @($Printers | ForEach-Object {
        $Bits = @($(if ($_.Default) { 'default' }), $(if ($_.WorkOffline) { 'set to work offline' } else { $States[[int]$_.PrinterStatus] }), "$($_.PortName)") | Where-Object { $_ }
        New-Field $_.Name ($Bits -join ', ')
    })
    $Default = $Printers | Where-Object { $_.Default } | Select-Object -First 1
    $Level = 'Info'; $Detail = @()
    if ($Default.WorkOffline) { $Level = 'Note'; $Detail += "The default printer is set to work offline, so documents wait instead of printing (open it in Settings > Bluetooth & devices > Printers & scanners and turn that off)." }
    if ($Jobs.Count) { $Level = 'Note'; $Detail += "$($Jobs.Count) document$(if ($Jobs.Count -ne 1) { 's are' } else { ' is' }) waiting to print. A stuck document blocks the ones after it; Windows Fix-Up clears stuck print jobs when it runs." }
    Add-Item 'Printers' "$($Printers.Count)$(if ($Default) { ", default: $($Default.Name)" })" $Level ($Detail -join ' ') -Fields $Fields
}

# ---------------------------------------------------------------------------
Start-Section 'Network'
Invoke-Check 'Network adapters' {
    $Up = @(Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq 'Up' })
    if (-not $Up) { Add-Item 'Network adapters' 'None connected' 'Problem' 'No network adapter is connected. Check the cable or Wi-Fi, and that airplane mode is off.'; return }
    # The Wi-Fi network each wireless adapter is joined to, from "netsh wlan show interfaces" (Name ... SSID pairs).
    $Ssids = @{}
    $WlanName = $null
    foreach ($Line in @(& netsh.exe wlan show interfaces 2>$null)) {
        if ($Line -match '^\s*Name\s*:\s*(.+?)\s*$') { $WlanName = $Matches[1] }
        elseif ($WlanName -and $Line -match '^\s*SSID\s*:\s*(.+?)\s*$') { $Ssids[$WlanName] = $Matches[1] }
    }
    foreach ($C in $Up) {
        $Ip = @($C.IPv4Address | ForEach-Object IPAddress) -join ', '
        $Ip6 = @($C.IPv6Address | ForEach-Object IPAddress) -join ', '
        $Gw = @($C.IPv4DefaultGateway | ForEach-Object NextHop) -join ', '
        $Dns = @($C.DNSServer | Where-Object AddressFamily -eq 2 | ForEach-Object ServerAddresses | Select-Object -Unique) -join ', '
        $Mac = "$($C.NetAdapter.MacAddress)"
        $Ssid = $Ssids[$C.InterfaceAlias]
        $Level = 'OK'; $Hint = ''
        if ($Ip -match '(^|, )169\.254\.') { $Level = 'Problem'; $Hint = ' The adapter got no address from the router (169.254.x.x): restart the router, or try "Reset network settings".' }
        elseif (-not $Gw) { $Level = 'Info'; $Hint = ' No gateway: this connection does not lead to the internet.' }
        # A VLAN set on the adapter itself. Most computers leave VLANs to the switch, and then this stays empty: the
        # switch's own answer comes from the "Find switch port and VLAN" button.
        $Vlan = ''
        try {
            $Prop = Get-NetAdapterAdvancedProperty -Name $C.InterfaceAlias -AllProperties -ErrorAction Stop | Where-Object { $_.RegistryKeyword -match '^\*?VlanId$' -and "$($_.RegistryValue)" -match '^[1-9]\d*$' } | Select-Object -First 1
            if ($Prop) { $Vlan = "$($Prop.RegistryValue)" }
        } catch { }
        if (-not $Vlan -and $C.NetAdapter.InterfaceDescription -like 'Hyper-V Virtual Ethernet*' -and (Get-Command Get-VMNetworkAdapterVlan -ErrorAction SilentlyContinue)) {
            try {
                $HyperV = Get-VMNetworkAdapterVlan -ManagementOS -ErrorAction Stop | Where-Object { $C.InterfaceAlias -eq "vEthernet ($($_.ParentAdapter.Name))" } | Select-Object -First 1
                if ("$($HyperV.OperationMode)" -eq 'Access' -and $HyperV.AccessVlanId) { $Vlan = "$($HyperV.AccessVlanId)" }
            } catch { }
        }
        $Facts = @(
            (New-Field 'Wi-Fi network' $Ssid)
            (New-Field 'IPv4 address' $(if ($Ip) { $Ip } else { 'none' }))
            (New-Field 'IPv6 address' $Ip6)
            (New-Field 'Gateway' $(if ($Gw) { $Gw } else { 'none' }))
            (New-Field 'DNS servers' $(if ($Dns) { $Dns } else { 'none' }))
            (New-Field 'MAC address' $Mac)
            (New-Field 'VLAN (set on this adapter)' $Vlan)
        )
        $Wired = $C.NetAdapter.HardwareInterface -and "$($C.NetAdapter.PhysicalMediaType)" -eq '802.3' -and -not $Ssid
        $Probe = if ($Wired) { @{ Adapter = $C.InterfaceAlias } } else { $null }
        Add-Item $C.InterfaceAlias "$($C.NetAdapter.InterfaceDescription), $($C.NetAdapter.LinkSpeed)" $Level $Hint -Fields $Facts -Probe $Probe
    }
    # Adapters that are not connected right now, for their MAC address (asked for by IT, or to allow a computer on a network).
    foreach ($A in @(Get-NetAdapter -Physical | Where-Object { $_.Status -ne 'Up' -and $_.MacAddress } | Sort-Object Name)) {
        Add-Item $A.Name "$($A.InterfaceDescription), not connected" 'Info' '' -Fields @((New-Field 'MAC address' $A.MacAddress))
    }
}
# Wi-Fi quality: signal, band, standard and speed from "netsh wlan show interfaces". Its labels are translated, so the
# values are recognized by their form (87%, 5 GHz, 802.11ax) and only SSID, channel and the speeds need English labels.
# A drop is a disconnect (WLAN event 8003) followed by connecting again (8001) within 5 minutes, not around sleep,
# resume or shutdown: what people notice as "the Wi-Fi keeps dropping".
Invoke-Check 'Wi-Fi' {
    $Pairs = @(foreach ($L in @(& netsh.exe wlan show interfaces 2>$null)) { if ($L -match '^\s*(\S.*?)\s+:\s(.*)$') { @{ Label = $Matches[1]; Value = $Matches[2].Trim() } } })
    function Get-Pair([string]$Pattern, [switch]$ByLabel) { "$((@($Pairs | Where-Object { if ($ByLabel) { $_.Label -match $Pattern } else { $_.Value -match $Pattern } }) | Select-Object -First 1).Value)" }
    $Signal = Get-Pair '^\d{1,3}\s?%$'
    $Wlan = Get-Events @{ LogName = 'Microsoft-Windows-WLAN-AutoConfig/Operational'; Id = 8001, 8002, 8003; StartTime = $Since7 } 5000
    if (-not $Signal -and -not $Wlan) { return } # no Wi-Fi in use: the adapter list covers it
    $Quiet = @(Get-Events @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power', 'Microsoft-Windows-Kernel-General'; Id = 42, 107, 109, 12, 13; StartTime = $Since7 } 2000 | ForEach-Object TimeCreated)
    $Ups = @($Wlan | Where-Object Id -eq 8001 | ForEach-Object TimeCreated)
    $Drops = @($Wlan | Where-Object Id -eq 8003 | Where-Object {
        $T = $_.TimeCreated
        @($Ups | Where-Object { $_ -gt $T -and $_ -le $T.AddMinutes(5) }).Count -and -not @($Quiet | Where-Object { [Math]::Abs(($_ - $T).TotalMinutes) -le 3 }).Count
    })
    $Failed = @($Wlan | Where-Object Id -eq 8002).Count
    $Radio = Get-Pair '^802\.11\S*$'
    $Standard = switch -Regex ($Radio) { 'be$' { 'Wi-Fi 7' } 'ax$' { 'Wi-Fi 6' } 'ac$' { 'Wi-Fi 5' } 'n$' { 'Wi-Fi 4' } default { '' } }
    $Band = Get-Pair '^\d+(\.\d+)?\s?GHz$'
    $Speed = Get-Pair '^Receive rate' -ByLabel
    $Pct = if ($Signal) { [int]($Signal -replace '\D', '') } else { -1 }
    $Fields = @(
        New-Field 'Network' (Get-Pair '^SSID$' -ByLabel)
        New-Field 'Signal' $Signal
        New-Field 'Band' $Band
        New-Field 'Standard' $(if ($Radio) { "$(if ($Standard) { "$Standard " })($Radio)" })
        New-Field 'Channel' (Get-Pair '^Channel$' -ByLabel)
        New-Field 'Speed' $(if ($Speed) { "$Speed Mbps receive, $(Get-Pair '^Transmit rate' -ByLabel) Mbps send" })
        New-Field 'Drops (7 days)' "$($Drops.Count)$(if ($Drops) { ", last on $($Drops[0].TimeCreated.ToString('g'))" })"
        New-Field 'Failed to connect (7 days)' $(if ($Failed) { "$Failed" })
    )
    $Value = if ($Signal) { "Signal $Signal$(if ($Band) { ", $Band" })$(if ($Speed) { ", $Speed Mbps" })$(if ($Drops) { ", dropped $($Drops.Count) time(s) in 7 days" })" } else { "Not connected now; dropped $($Drops.Count) time(s) in 7 days" }
    $Level = if (($Pct -ge 0 -and $Pct -lt 40) -or $Drops.Count -ge 10) { 'Warning' } elseif (($Pct -ge 0 -and $Pct -lt 60) -or $Drops.Count -ge 3) { 'Note' } else { 'OK' }
    $Detail = @(
        if ($Pct -ge 0 -and $Pct -lt 60) { 'The signal is weak: move closer to the router, away from walls, metal and microwaves, or add a mesh point or repeater.' }
        if ($Drops.Count -ge 3) { 'The connection keeps dropping and coming back: restart the router, update the Wi-Fi driver from the computer maker, and turn off "Allow the computer to turn off this device to save power" for the Wi-Fi adapter in Device Manager.' }
        if ($Band -match '^2\.4' -and $Level -ne 'OK') { '2.4 GHz reaches farther but is slower and more crowded: if the router offers 5 GHz, try it.' }
    ) -join ' '
    Add-Item 'Wi-Fi' $Value $Level $Detail $Fields
}
# The internet, step by step: the first step that fails says where the problem is: no network, the router, DNS
# (turning names into addresses), the internet itself, or secure (HTTPS) connections. A router that does not answer a
# ping is only noted (many never do), and a DNS failure is tried again with a public DNS server to tell the two apart.
Invoke-Check 'Internet' {
    $Steps = New-Object System.Collections.Generic.List[object]
    function Add-Step([string]$Name, [bool]$Ok, [string]$Text) { $Steps.Add(@{ Name = $Name; Ok = $Ok; Text = $Text }) }
    function Test-Tcp([string]$Address, [int]$Port) {
        $Client = New-Object System.Net.Sockets.TcpClient
        try { $Task = $Client.ConnectAsync($Address, $Port); return ($Task.Wait(3000) -and $Client.Connected) } catch { return $false } finally { $Client.Close() }
    }
    $Up = @(Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq 'Up' -and $_.IPv4DefaultGateway })
    $Gateway = "$(@($Up | ForEach-Object { $_.IPv4DefaultGateway.NextHop } | Where-Object { $_ -and $_ -ne '0.0.0.0' })[0])"
    $Fail = $null; $Hint = ''
    if (-not $Up) { $Fail = 'Network'; Add-Step 'Network' $false 'No connected adapter leads to the internet (no gateway)'; $Hint = 'Check the cable or Wi-Fi, and that airplane mode is off.' }
    else {
        Add-Step 'Network' $true "$(($Up | ForEach-Object InterfaceAlias) -join ', ')"
        try { $Reply = (New-Object System.Net.NetworkInformation.Ping).Send($Gateway, 1500) } catch { $Reply = $null }
        Add-Step "Router ($Gateway)" $true $(if ($Reply.Status -eq 'Success') { "answers in $($Reply.RoundtripTime) ms" } else { 'does not answer a ping (many routers never do)' })
        $Dns = $null
        try { $Dns = @(Resolve-DnsName -Name 'www.msftconnecttest.com' -Type A -DnsOnly -QuickTimeout -ErrorAction Stop | Where-Object { $_.IPAddress }) } catch { }
        if ($Dns) { Add-Step 'DNS (names to addresses)' $true "works ($($Dns[0].IPAddress))" }
        else {
            $Public = $false
            try { $Public = [bool](Resolve-DnsName -Name 'www.msftconnecttest.com' -Type A -DnsOnly -Server 1.1.1.1 -QuickTimeout -ErrorAction Stop) } catch { }
            $Fail = 'DNS'
            Add-Step 'DNS (names to addresses)' $false $(if ($Public) { 'the DNS servers this computer uses do not answer; a public one does' } else { 'no DNS server answers' })
            $Hint = if ($Public) { 'Restart the router; if that does not help, set DNS to automatic (DHCP) in the adapter settings, or remove a DNS address set by hand or by a VPN.' } else { 'Restart the router. A VPN or security program that filters DNS can also cause this.' }
        }
        if (-not $Fail) {
            $ByAddress = Test-Tcp '1.1.1.1' 443
            try {
                $R = Invoke-WebRequest -Uri 'http://www.msftconnecttest.com/connecttest.txt' -UseBasicParsing -TimeoutSec 8
                if ("$($R.Content)".Trim() -eq 'Microsoft Connect Test') { Add-Step 'Internet' $true "reachable$(if (-not $ByAddress) { ' (a direct connection by address is blocked: a proxy or firewall is in between)' })" }
                else { $Fail = 'Sign-in page'; Add-Step 'Internet' $false 'something answers in its place: a Wi-Fi sign-in page, a filter or a proxy'; $Hint = 'Open a browser: a hotel, guest or public Wi-Fi shows its sign-in page there.' }
            } catch {
                $Fail = 'Internet'
                Add-Step 'Internet' $false "not reachable ($($_.Exception.Message))"
                $Hint = if ($ByAddress) { 'Addresses on the internet can be reached, but web requests fail: a proxy (see below), a security program or a firewall rule is blocking them.' } else { 'The router has no internet: restart the modem and router, and check for an outage with the internet provider.' }
            }
        }
        if (-not $Fail) {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            try { [void](Invoke-WebRequest -Uri 'https://www.microsoft.com/' -Method Head -UseBasicParsing -TimeoutSec 8); Add-Step 'Secure sites (HTTPS)' $true 'work' }
            catch {
                $Message = $_.Exception.Message
                if ($_.Exception.Response) { Add-Step 'Secure sites (HTTPS)' $true 'work' } # the server answered (any status): the secure connection itself worked
                else {
                    $Fail = 'HTTPS'
                    Add-Step 'Secure sites (HTTPS)' $false "fail ($Message)"
                    $Hint = 'Plain web pages load but secure ones fail: usually a wrong clock (see Clock), or a security program or proxy that inspects secure connections.'
                }
            }
        }
    }
    $Fields = @(foreach ($S in $Steps) { New-Field $S.Name "$(if ($S.Ok) { 'OK' } else { 'FAILED' }): $($S.Text)" })
    # The "Test the connection" button: how fast and steady the router and the internet answer, when there is a network.
    $Test = if ($Up) { @{ Kind = 'Connection'; Gateway = $Gateway } } else { $null }
    if (-not $Fail) { Add-Item 'Internet' 'Connected' 'OK' 'Slow, or keeps dropping? The test below shows whether it is the Wi-Fi (or cable) or the internet connection.' $Fields -Action $Test }
    elseif ($Fail -eq 'Sign-in page') { Add-Item 'Internet' 'Blocked by a sign-in page or filter' 'Warning' $Hint $Fields -Action $Test }
    else { Add-Item 'Internet' "Not working: stops at $Fail" 'Problem' "$Hint Updates, the Store and activation need the internet." $Fields -Action $Test }
}
Invoke-Check 'Proxy' {
    # The signed-in person's settings (these details run as administrator, whose own settings are someone else's).
    $Settings = if ($UserHive) { "$UserHive\Software\Microsoft\Windows\CurrentVersion\Internet Settings" } else { 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' }
    $User = Get-ItemProperty -LiteralPath $Settings -ErrorAction SilentlyContinue
    $Set = @()
    if ($User.ProxyEnable -eq 1 -and $User.ProxyServer) { $Set += "proxy $($User.ProxyServer)" }
    if ($User.AutoConfigURL) { $Set += "setup script $($User.AutoConfigURL)" }
    $WinHttp = (& netsh.exe winhttp show proxy) -join ' '
    if ($WinHttp -match 'Proxy Server\(s\)\s*:\s*(\S+)') { $Set += "system (WinHTTP) proxy $($Matches[1])" }
    if ($Set) { Add-Item 'Proxy' ($Set -join '; ') 'Note' 'A proxy that no longer works blocks Windows Update, the Store and some programs. Check Settings > Network & internet > Proxy.' }
    else { Add-Item 'Proxy' 'None' 'OK' }
}
Invoke-Check 'Hosts file' {
    $Lines = @(Get-Content "$env:windir\System32\drivers\etc\hosts" -ErrorAction SilentlyContinue | Where-Object { $_ -match '^\s*[^#\s]' })
    $Microsoft = @($Lines | Where-Object { $_ -match 'microsoft|windowsupdate|msftncsi|msftconnecttest|live\.com|bing\.com|msedge|xbox' })
    if ($Microsoft) { Add-Item 'Hosts file' "$($Microsoft.Count) entries for Microsoft sites" 'Warning' ('Entries like these (often added by privacy "tweak" tools) block Windows Update, activation or the Store. File: ' + "$env:windir\System32\drivers\etc\hosts. First: " + (($Microsoft | Select-Object -First 3 | ForEach-Object { ($_ -replace '\s+', ' ').Trim() }) -join '; ')) }
    elseif ($Lines) { Add-Item 'Hosts file' "$($Lines.Count) custom entries" 'Note' "$env:windir\System32\drivers\etc\hosts sends these names to fixed addresses." }
    else { Add-Item 'Hosts file' 'No custom entries' 'OK' }
}

# ---------------------------------------------------------------------------
# TCP connections to and from other computers when the details are collected, by program. A connection is incoming
# when its local port is one this computer listens on. Host names come from Windows' DNS cache (the names programs
# looked up), then from reverse lookups that get three seconds in all.
# Folders this computer shares on the network, and who may open them. Windows' own hidden shares (C$, ADMIN$, IPC$,
# print$) are left out. Shared with Everyone, Guests or anonymous users to change: anyone on the network can.
Invoke-Check 'Shared folders' {
    if (-not (Get-Command Get-SmbShare -ErrorAction SilentlyContinue)) { return }
    $Shares = @(Get-SmbShare -ErrorAction Stop | Where-Object { -not $_.Special -and "$($_.ShareType)" -eq 'FileSystemDirectory' -and $_.Name -notin 'print$', 'prnproxy$' } | Sort-Object Name)
    if (-not $Shares) { Add-Item 'Shared folders' 'None' 'OK'; return }
    $Anyone = @(foreach ($Sid in 'S-1-1-0', 'S-1-5-32-546', 'S-1-5-7') { try { (New-Object Security.Principal.SecurityIdentifier $Sid).Translate([Security.Principal.NTAccount]).Value } catch { } })
    $Open = New-Object System.Collections.Generic.List[string]
    $Fields = @(foreach ($S in $Shares) {
        $Access = @(Get-SmbShareAccess -Name $S.Name -ErrorAction SilentlyContinue)
        $Who = @($Access | ForEach-Object { "$($_.AccountName -replace '^(NT AUTHORITY|BUILTIN)\\', ''): $($_.AccessRight)$(if ("$($_.AccessControlType)" -eq 'Deny') { ' (denied)' })" })
        if (@($Access | Where-Object { "$($_.AccessControlType)" -eq 'Allow' -and "$($_.AccessRight)" -in 'Full', 'Change' -and ($Anyone -contains $_.AccountName -or $_.AccountName -in 'Everyone', 'Guests', 'ANONYMOUS LOGON') }).Count) { $Open.Add($S.Name) }
        New-Field $S.Name "$($S.Path)$(if ($Who) { "; $($Who -join ', ')" })" "$(if ($S.Description) { $S.Description })"
    })
    $Value = "$($Shares.Count) shared folder$(if ($Shares.Count -ne 1) { 's' })"
    if ($Open.Count) {
        Add-Item 'Shared folders' "$Value, $($Open.Count) open to anyone to change" 'Warning' "Anyone on the same network can open and change: $($Open -join ', '). On a home network that can be on purpose; on public Wi-Fi or at work it is risky. To limit it: right-click the folder > Properties > Sharing > Advanced Sharing > Permissions." $Fields
    } else {
        Add-Item 'Shared folders' $Value 'Note' 'Other computers on the network can open these folders, as allowed for each (Full, Change or Read). Stop sharing one: right-click the folder > Properties > Sharing > Advanced Sharing.' $Fields
    }
}
# SMB version 1, the oldest way of sharing files: it has no protection against the attacks WannaCry and others used, and
# Windows leaves it off. Some old NAS drives, and printers that scan to a folder, still need it.
Invoke-Check 'Old file sharing (SMBv1)' {
    $Server = try { [bool](Get-SmbServerConfiguration -ErrorAction Stop).EnableSMB1Protocol } catch { $false }
    $Driver = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\mrxsmb10' -ErrorAction SilentlyContinue
    $Client = [bool]($Driver -and $Driver.Start -ne 4)
    $On = @(if ($Server) { 'sharing (server)' }; if ($Client) { 'connecting (client)' })
    if ($On) {
        Add-Item 'Old file sharing (SMBv1)' "On for $($On -join ' and ')" 'Warning' 'SMB version 1 is outdated and unsafe: worms like WannaCry spread through it. Turn it off unless an old NAS drive or a printer that scans to a folder needs it: Control Panel > Programs > Turn Windows features on or off > clear "SMB 1.0/CIFS File Sharing Support", then restart.'
    } else {
        Add-Item 'Old file sharing (SMBv1)' 'Off' 'OK'
    }
}
Start-Section 'Network connections'
Invoke-Check 'Connections' {
    $All = @(Get-NetTCPConnection -ErrorAction Stop)
    $Loopback = '^(127\.|::1$|::ffff:127\.|0\.0\.0\.0$|::$)'
    $ListenPorts = @{}
    foreach ($L in @($All | Where-Object { "$($_.State)" -eq 'Listen' })) { $ListenPorts[[int]$L.LocalPort] = $true }
    $Open = @($All | Where-Object { "$($_.State)" -eq 'Established' -and "$($_.RemoteAddress)" -notmatch $Loopback })

    # Program names; for svchost, the services it runs.
    $Services = @{}
    foreach ($S in @(Get-CimInstance Win32_Service -Filter 'ProcessId > 0')) {
        $K = [int]$S.ProcessId
        if (-not $Services.ContainsKey($K)) { $Services[$K] = New-Object System.Collections.Generic.List[string] }
        $Services[$K].Add($S.Name)
    }
    $Programs = @{}
    function Get-ProgramName([int]$Id) {
        if (-not $Programs.ContainsKey($Id)) {
            $P = Get-Process -Id $Id -ErrorAction SilentlyContinue
            $N = if ($Id -eq 4) { 'System' } elseif ($P) { $P.ProcessName } else { "process $Id" }
            if ($N -eq 'svchost' -and $Services.ContainsKey($Id)) { $N = "svchost ($(@($Services[$Id] | Select-Object -First 3) -join ', '))" }
            $Programs[$Id] = $N
        }
        return $Programs[$Id]
    }

    $Hosts = @{}
    foreach ($E in @(Get-DnsClientCache -ErrorAction SilentlyContinue | Where-Object { $_.Type -in 1, 28 -and $_.Data })) {
        if (-not $Hosts.ContainsKey("$($E.Data)")) { $Hosts["$($E.Data)"] = "$($E.Entry)" }
    }
    # Addresses the cache has no name for, incoming and outgoing, are looked up (reverse DNS, and NetBIOS on the local
    # network) and kept for the live updates: the name, the lookup while it is still running, or when it found none (it is
    # tried again 5 minutes later). The live updates do not wait: a name that comes late shows in the next update. Some
    # programs (browsers with secure DNS, for one) look names up themselves, so the cache does not have them.
    if (-not $global:DetailHostNames) { $global:DetailHostNames = @{} }
    $Known = $global:DetailHostNames
    $Lookups = @(foreach ($Ip in @($Open | ForEach-Object { "$($_.RemoteAddress)" -replace '^::ffff:', '' } | Select-Object -Unique | Where-Object {
            -not $Hosts.ContainsKey($_) -and (-not $Known.ContainsKey($_) -or ($Known[$_] -is [datetime] -and ((Get-Date) - $Known[$_]).TotalMinutes -ge 5)) })) {
        try { $Known[$Ip] = [System.Net.Dns]::GetHostEntryAsync($Ip); $Known[$Ip] } catch { $Known[$Ip] = Get-Date }
    })
    if ($Lookups.Count -and -not $OnlyChecks.Count) { try { [void][System.Threading.Tasks.Task]::WaitAll([System.Threading.Tasks.Task[]]$Lookups, 3000) } catch { } }
    foreach ($Ip in @($Known.Keys)) {
        $Name = $Known[$Ip]
        if ($Name -is [System.Threading.Tasks.Task]) {
            if (-not $Name.IsCompleted) { continue }
            $Name = if ($Name.Status -eq 'RanToCompletion' -and $Name.Result.HostName -and $Name.Result.HostName -ne $Ip) { "$($Name.Result.HostName)" } else { Get-Date }
            $Known[$Ip] = $Name
        }
        if ($Name -is [string] -and $Name -and -not $Hosts.ContainsKey($Ip)) { $Hosts[$Ip] = $Name }
    }
    # The files of the programs, shown when the mouse is over a program's name.
    function Get-ProgramFiles($Ids) {
        (@($Ids | Sort-Object -Unique | ForEach-Object { Get-ProcessPath (Get-Process -Id $_ -ErrorAction SilentlyContinue) } | Where-Object { $_ } | Select-Object -Unique)) -join "`n"
    }

    $Rows = @(foreach ($C in $Open) {
        $Remote = "$($C.RemoteAddress)" -replace '^::ffff:', ''
        [PSCustomObject]@{
            Direction = if ($ListenPorts.ContainsKey([int]$C.LocalPort)) { 'In' } else { 'Out' }
            Program = Get-ProgramName $C.OwningProcess
            Id = [int]$C.OwningProcess
            LocalPort = [int]$C.LocalPort
            Address = $Remote
            Port = [int]$C.RemotePort
            Host = $Hosts[$Remote]
            Private = $Remote -match '^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.|169\.254\.|f[cd][0-9a-f]{2}:|fe80:)'
        }
    })
    function Format-Endpoint($R) { if ($R.Host) { "$($R.Host) ($($R.Address)), port $($R.Port)" } else { "$($R.Address), port $($R.Port)" } }
    # One connection as a line: its DNS name first, then address:port ([address]:port for IPv6); only the address when
    # it has no name.
    function New-ConnectionField($R, [string]$Suffix = '') {
        $Address = if ($R.Address -match ':') { "[$($R.Address)]:$($R.Port)" } else { "$($R.Address):$($R.Port)" }
        New-Field '' $(if ($R.Host) { "$($R.Host) ($Address)$Suffix" } else { "$Address$Suffix" })
    }
    $NamedFirst = { [bool]-not $_.Host }
    function Format-ConnectionTable($List) {
        $Lines = @("Direction`tProgram`tProcess ID`tLocal port`tRemote address`tRemote port`tHost name")
        $Lines += @($List | ForEach-Object { "$($_.Direction)`t$($_.Program)`t$($_.Id)`t$($_.LocalPort)`t$($_.Address)`t$($_.Port)`t$($_.Host)" })
        return ($Lines -join "`r`n")
    }

    $In = @($Rows | Where-Object Direction -eq 'In')
    $Out = @($Rows | Where-Object Direction -eq 'Out')
    $Summary = "$($In.Count) incoming, $($Out.Count) outgoing, with $(@($Rows | Select-Object -ExpandProperty Address -Unique).Count) addresses"
    Add-Item 'Connections now' $Summary 'Info' 'Updated every few seconds while this window is open. Open programs keep connections to their servers: that is normal. Right-click for all of them as a table.' -Table (Format-ConnectionTable $Rows)

    # Incoming: someone else's computer connected to this one. From the internet that deserves a look.
    foreach ($G in @($In | Group-Object Program | Sort-Object Count -Descending)) {
        $Public = @($G.Group | Where-Object { -not $_.Private })
        $Level = if ($Public) { 'Note' } else { 'Info' }
        $Detail = if ($Public) { 'A computer on the internet is connected to this one: make sure you know this program (remote access tools let someone control the computer).' } else { '' }
        Add-Item "In: $($G.Name)" "$($G.Count) incoming connection$(if ($G.Count -ne 1) { 's' })" $Level $Detail -Fields @($G.Group | Sort-Object $NamedFirst, Host, Address | ForEach-Object { New-ConnectionField $_ " to local port $($_.LocalPort)" }) -Table (Format-ConnectionTable $G.Group) -Tip (Get-ProgramFiles ($G.Group | ForEach-Object Id))
    }
    # Outgoing, by program: where it connects to.
    foreach ($G in @($Out | Group-Object Program | Sort-Object Count -Descending)) {
        Add-Item "Out: $($G.Name)" "$($G.Count) outgoing connection$(if ($G.Count -ne 1) { 's' })" 'Info' '' -Fields @($G.Group | Sort-Object $NamedFirst, Host, Address | ForEach-Object { New-ConnectionField $_ }) -Table (Format-ConnectionTable $G.Group) -Tip (Get-ProgramFiles ($G.Group | ForEach-Object Id))
    }
    # Programs waiting for connections from other computers (not only from this one).
    $Listening = @($All | Where-Object { "$($_.State)" -eq 'Listen' -and "$($_.LocalAddress)" -notmatch '^(127\.|::1$)' })
    $ByProgram = @($Listening | Group-Object { Get-ProgramName $_.OwningProcess } | Sort-Object Name | ForEach-Object {
        New-Field $_.Name (@($_.Group | ForEach-Object { [int]$_.LocalPort } | Sort-Object -Unique) -join ', ') (Get-ProgramFiles ($_.Group | ForEach-Object { [int]$_.OwningProcess }))
    })
    $AllPorts = @($Listening | ForEach-Object { [int]$_.LocalPort } | Sort-Object -Unique)
    if ($ByProgram) {
        Add-Item 'Listening' "$($AllPorts.Count) TCP ports, $($ByProgram.Count) programs" 'Info' 'Other computers can connect to these ports, as far as Windows Firewall lets them. Most belong to Windows itself.' -Fields $ByProgram
    }
    if ($AllPorts -contains 3389) {
        Add-Item 'Remote Desktop' 'On: this computer accepts Remote Desktop connections' 'Note' 'Anyone with an administrator or Remote Desktop Users account and the password can sign in from another computer. If you do not use it, turn it off in Settings > System > Remote Desktop.'
    }
}

# ---------------------------------------------------------------------------
Start-Section 'Security'
Invoke-Check 'Antivirus' {
    $Products = @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct | ForEach-Object {
        $Hex = '{0:X6}' -f [int]$_.productState
        [PSCustomObject]@{ Name = $_.displayName; On = $Hex.Substring(2, 2) -in '10', '11'; Current = $Hex.Substring(4, 2) -eq '00' }
    })
    $On = @($Products | Where-Object On)
    if ($On.Count -gt 1) { Add-Item 'Antivirus' (($On | ForEach-Object Name) -join ', ') 'Warning' 'More than one antivirus is active. Two at once slow Windows down and can make it unstable: keep one.' }
    elseif ($On.Count -eq 1) {
        if ($On[0].Current) { Add-Item 'Antivirus' $On[0].Name 'OK' }
        else { Add-Item 'Antivirus' "$($On[0].Name) (out of date)" 'Warning' 'Its definitions are out of date: open it and update.' }
    } elseif ($Products) { Add-Item 'Antivirus' "Off: $(($Products | ForEach-Object Name) -join ', ')" 'Problem' 'No antivirus is protecting this computer. Turn on Microsoft Defender in Windows Security > Virus & threat protection.' }
}
# Microsoft Defender: real-time protection, how old its definitions are, when it last scanned (it scans by itself
# during the computer's maintenance time, so a scan weeks ago means that does not happen) and tamper protection.
Invoke-Check 'Microsoft Defender' {
    $Mp = Get-MpComputerStatus
    if ($Mp -and $Mp.RealTimeProtectionEnabled) {
        $Age = [int]$Mp.AntivirusSignatureAge
        $Never = [uint32]::MaxValue
        $ScanText = { param($End, $Days) if ($End -and [uint32]$Days -ne $Never) { "$($End.ToString('g')) ($(Format-Age $End))" } else { 'never' } }
        $Fields = @(
            New-Field 'Last quick scan' (& $ScanText $Mp.QuickScanEndTime $Mp.QuickScanAge)
            New-Field 'Last full scan' (& $ScanText $Mp.FullScanEndTime $Mp.FullScanAge)
            New-Field 'Definitions' "$($Mp.AntivirusSignatureVersion)$(if ($Mp.AntivirusSignatureLastUpdated) { ", updated $($Mp.AntivirusSignatureLastUpdated.ToString('g'))" })"
            New-Field 'Engine' "$($Mp.AMEngineVersion)"
            New-Field 'Tamper protection' $(if ($null -eq $Mp.IsTamperProtected) { '' } elseif ($Mp.IsTamperProtected) { 'On' } else { 'Off' })
        )
        $Quick = [uint32]$Mp.QuickScanAge
        if ($Age -gt 7) {
            Add-Item 'Microsoft Defender' "Real-time protection on; definitions $Age day(s) old" 'Warning' 'Defender is not getting new definitions, which often means Windows Update is not working.' $Fields
        } elseif ($Quick -gt 14 -and [uint32]$Mp.FullScanAge -gt 14) {
            $When = if ($Quick -eq $Never) { 'has never scanned' } else { "last scanned $Quick days ago" }
            Add-Item 'Microsoft Defender' "Real-time protection on; $When" 'Note' 'Defender checks files as they are opened, but its regular scan has not run. It runs during the computer''s maintenance time, so a computer that is always off or asleep then never gets it. Run a quick scan: Windows Security > Virus & threat protection > Quick scan.' $Fields
        } else {
            Add-Item 'Microsoft Defender' "Real-time protection on; definitions $Age day(s) old" 'OK' $(if ($Mp.IsTamperProtected -eq $false) { 'Tamper protection is off, so other programs can change Defender''s settings. Turn it on in Windows Security > Virus & threat protection > Manage settings, unless your IT manages Defender.' } else { '' }) $Fields
        }
    } elseif ($Mp) { Add-Item 'Microsoft Defender' 'Real-time protection off' 'Info' 'Normal when another antivirus is active.' }
}
# What Microsoft Defender found in the last 30 days and what became of it. Only Defender's own findings: another
# antivirus keeps its own list.
Invoke-Check 'Threats found (30 days)' {
    if (-not (Get-Command Get-MpThreatDetection -ErrorAction SilentlyContinue)) { return }
    $Found = @(Get-MpThreatDetection -ErrorAction Stop | Where-Object { $_.InitialDetectionTime -ge $Since30 } | Sort-Object InitialDetectionTime -Descending)
    if (-not $Found) { Add-Item 'Threats found (30 days)' 'None' 'OK'; return }
    $Threats = @{}; foreach ($T in @(Get-MpThreat -ErrorAction SilentlyContinue)) { $Threats["$($T.ThreatID)"] = $T }
    $Status = @{ 0 = 'status unknown'; 1 = 'found, not dealt with yet'; 2 = 'cleaned'; 3 = 'quarantined'; 4 = 'removed'; 5 = 'allowed (by someone)'; 6 = 'blocked'
                 102 = 'quarantine failed'; 103 = 'removal failed'; 104 = 'allowing failed'; 105 = 'abandoned'; 107 = 'blocking failed' }
    # Still a threat: Defender's own "active" flag when it has one (a failed action on something that is gone is
    # history), otherwise the status: found and not dealt with, abandoned, or an action that failed.
    function Test-Open($D) { $T = $Threats["$($D.ThreatID)"]; if ($T) { [bool]$T.IsActive } else { [int]$D.ThreatStatusID -in 0, 1, 105 -or [int]$D.ThreatStatusID -ge 102 } }
    $Open = @($Found | Where-Object { Test-Open $_ })
    $Fields = @(foreach ($D in $Found | Select-Object -First 10) {
        $T = $Threats["$($D.ThreatID)"]
        $Where = "$(@($D.Resources)[0])" -replace '^\w+:_', ''
        New-Field $(if ($T.ThreatName) { "$($T.ThreatName)" } else { "Threat $($D.ThreatID)" }) "$($Status[[int]$D.ThreatStatusID])$(if ((-not (Test-Open $D)) -and ([int]$D.ThreatStatusID -in 0, 1, 105 -or [int]$D.ThreatStatusID -ge 102)) { ' (no longer active)' }), $($D.InitialDetectionTime.ToString('g'))$(if ($Where) { ", in $Where" })$(if ($D.ProcessName -and $D.ProcessName -ne 'Unknown') { ", by $($D.ProcessName)" })"
    })
    if ($Open) { Add-Item 'Threats found (30 days)' "$($Found.Count), $($Open.Count) not dealt with" 'Warning' 'Open Windows Security > Virus & threat protection > Protection history and choose what to do with each (remove it, unless you know it is safe), then run a full scan.' $Fields }
    else { Add-Item 'Threats found (30 days)' "$($Found.Count), all dealt with" 'Note' 'Defender removed or quarantined these. If the same one keeps coming back, something on the computer brings it back: run a full scan, or Microsoft Defender Offline scan.' $Fields }
}
# Failed sign-ins in the last 7 days, from the security log (event 4625; 4740: an account was locked out), per account.
# A few are typos. Many for one account, or for names that do not exist, mean someone or something is guessing; an old
# password saved in a mapped drive, app or phone can also fail over and over.
Invoke-Check 'Failed sign-ins (7 days)' {
    # Without administrator rights a filtered query answers "no events" instead of "access denied": try the log itself first.
    try { [void](Get-WinEvent -LogName Security -MaxEvents 1 -ErrorAction Stop) } catch {
        if ("$($_.FullyQualifiedErrorId)" -like '*UnauthorizedAccess*') { Add-Item 'Failed sign-ins (7 days)' 'Could not read the security log' 'Info' 'Reading it needs administrator rights.'; return }
    }
    try { $Ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4625, 4740; StartTime = $Since7 } -MaxEvents 5000 -ErrorAction Stop) }
    catch {
        if ("$($_.FullyQualifiedErrorId)" -like 'NoMatchingEventsFound*') { $Ev = @() }
        else { Add-Item 'Failed sign-ins (7 days)' 'Could not read the security log' 'Info' 'Reading it needs administrator rights.'; return }
    }
    $Reasons = @{ 'C000006A' = 'wrong password'; 'C0000064' = 'no such account'; 'C0000234' = 'account locked'; 'C0000072' = 'account turned off'
                  'C000006F' = 'outside allowed hours'; 'C0000070' = 'not allowed on this computer'; 'C0000071' = 'password expired'
                  'C0000193' = 'account expired'; 'C0000224' = 'password must be changed'; 'C000015B' = 'this way of signing in not allowed'; 'C000006D' = 'wrong user name or password' }
    $Types = @{ 2 = 'at the screen'; 3 = 'over the network'; 4 = 'scheduled task'; 5 = 'service'; 7 = 'unlocking'; 8 = 'over the network'; 9 = 'run as'; 10 = 'Remote Desktop'; 11 = 'at the screen' }
    $Fails = @(foreach ($E in @($Ev | Where-Object Id -eq 4625)) {
        $P = $E.Properties
        $User = "$($P[5].Value)"; $Domain = "$($P[6].Value)"
        $Raw = try { [int64]$P[9].Value } catch { [int64]0 }; if (-not $Raw) { $Raw = try { [int64]$P[7].Value } catch { [int64]0 } }
        $Code = '{0:X8}' -f ($Raw -band 0xFFFFFFFFL)
        $Ip = "$($P[19].Value)"; $Station = "$($P[13].Value)"
        $From = if ($Ip -and $Ip -notin '-', '127.0.0.1', '::1') { $Ip } elseif ($Station -and $Station -ne '-' -and $Station -ne $env:COMPUTERNAME) { $Station } else { '' }
        [PSCustomObject]@{
            Account = if ($Domain -and $Domain -ne '-') { "$Domain\$User" } else { $User }; Time = $E.TimeCreated; From = $From
            Reason = $(if ($Reasons.ContainsKey($Code)) { $Reasons[$Code] } else { "error 0x$Code" })
            Type = $(if ($Browsers.ContainsKey(("$($P[18].Value)" -replace '^.*\\', '').ToLower())) { "$($Browsers[("$($P[18].Value)" -replace '^.*\\', '').ToLower()]) asking for the Windows password (to show a saved password)" } else { $Types[[int]$P[10].Value] })
        }
    })
    $Locked = @($Ev | Where-Object Id -eq 4740 | ForEach-Object { "$($_.Properties[0].Value)" } | Select-Object -Unique)
    if (-not $Fails -and -not $Locked) { Add-Item 'Failed sign-ins (7 days)' 'None' 'OK'; return }
    $Groups = @($Fails | Group-Object Account | Sort-Object Count -Descending)
    $Fields = @(foreach ($G in $Groups | Select-Object -First 12) {
        $Last = ($G.Group | Sort-Object Time -Descending)[0].Time
        $Why = @($G.Group | Group-Object Reason | Sort-Object Count -Descending | ForEach-Object Name) -join ', '
        $How = @($G.Group | Where-Object Type | Group-Object Type | Sort-Object Count -Descending | ForEach-Object Name) -join ', '
        $From = @($G.Group | Where-Object From | Group-Object From | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ', '
        New-Field $(if ($G.Name) { $G.Name } else { '(no name)' }) "$($G.Count) time$(if ($G.Count -ne 1) { 's' }), last $($Last.ToString('g')); $Why$(if ($How) { "; $How" })$(if ($From) { "; from $From" })"
    })
    if ($Groups.Count -gt 12) { $Fields += New-Field 'Other accounts' "$($Groups.Count - 12) more, $(@($Groups | Select-Object -Skip 12 | Measure-Object Count -Sum).Sum) attempts" }
    foreach ($L in $Locked) { $Fields += New-Field "Locked out: $L" 'too many wrong passwords' }
    $Unknown = @($Fails | Where-Object Reason -eq 'no such account' | ForEach-Object Account | Select-Object -Unique).Count
    $Most = if ($Groups) { $Groups[0].Count } else { 0 }
    $Remote = @($Fails | Where-Object { $_.From -or $_.Type -eq 'Remote Desktop' }).Count
    $Table = (@("Time`tAccount`tReason`tHow`tFrom") + @($Fails | Sort-Object Time -Descending | ForEach-Object { "$($_.Time.ToString('yyyy-MM-dd HH:mm:ss'))`t$($_.Account)`t$($_.Reason)`t$($_.Type)`t$($_.From)" })) -join "`n"
    $Value = "$($Fails.Count) failed sign-in$(if ($Fails.Count -ne 1) { 's' })$(if ($Locked) { ", $($Locked.Count) account(s) locked out" })"
    if ($Most -ge 20 -or $Unknown -ge 5 -or $Locked) {
        $Why = if ($Unknown -ge 5) { "Sign-ins were tried with $Unknown account names that do not exist, which is what password-guessing tools do." } elseif ($Remote) { 'Many came from other computers or Remote Desktop.' } else { 'Many failed for the same account.' }
        Add-Item 'Failed sign-ins (7 days)' $Value 'Warning' "$Why If that was not you or your IT: make sure Remote Desktop and shared folders are not open to the internet, and use long passwords. An old password saved in a mapped drive, an app or a phone also fails over and over: update it there." $Fields -Table $Table
    } else {
        Add-Item 'Failed sign-ins (7 days)' $Value 'Note' 'A few failed sign-ins are normal: a mistyped password or PIN. Right-click for every attempt as a table.' $Fields -Table $Table
    }
}
Invoke-Check 'Firewall' {
    $Off = @(Get-NetFirewallProfile | Where-Object { -not $_.Enabled } | ForEach-Object Name)
    $Other = @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName FirewallProduct | ForEach-Object displayName)
    if ($Other) { Add-Item 'Firewall' ($Other -join ', ') 'Info' }
    elseif ($Off) { Add-Item 'Firewall' "Off for: $($Off -join ', ')" 'Warning' 'Turn it back on in Windows Security > Firewall & network protection.' }
    else { Add-Item 'Firewall' 'On' 'OK' }
}
Invoke-Check 'User Account Control' {
    $Lua = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System').EnableLUA
    if ($Lua -eq 0) { Add-Item 'User Account Control' 'Off' 'Warning' 'With User Account Control off, Store apps and some settings stop working, and any program gets full control of Windows. Turn it back on in Control Panel > User Accounts.' }
    else { Add-Item 'User Account Control' 'On' 'OK' }
}
# SmartScreen: Windows warns before running a downloaded program or opening a site that is known to be bad or rarely
# seen. "Debloat" tools often turn it off. Also Smart App Control (Windows 11) and Defender's blocking of potentially
# unwanted apps (bundled adware, toolbars, coin miners).
Invoke-Check 'SmartScreen' {
    $Pol = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -ErrorAction SilentlyContinue
    $Explorer = "$((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' -ErrorAction SilentlyContinue).SmartScreenEnabled)"
    $AppsOff = $false
    $Apps = if ($null -ne $Pol.EnableSmartScreen) {
        if ($Pol.EnableSmartScreen -eq 0) { $AppsOff = $true; 'Off (set by a policy)' } elseif ("$($Pol.ShellSmartScreenLevel)" -eq 'Block') { 'On, blocks (set by a policy)' } else { 'On, warns (set by a policy)' }
    } elseif ($Explorer -eq 'Off') { $AppsOff = $true; 'Off' } else { 'On' }
    $Hive = if ($UserHive) { $UserHive } else { 'HKCU:' }
    $Web = (Get-ItemProperty "$Hive\Software\Microsoft\Windows\CurrentVersion\AppHost" -ErrorAction SilentlyContinue).EnableWebContentEvaluation
    $EdgePol = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -ErrorAction SilentlyContinue).SmartScreenEnabled
    $Sac = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue).VerifiedAndReputablePolicyState
    $Pua = try { (Get-MpPreference -ErrorAction Stop).PUAProtection } catch { $null }
    $Fields = @(
        New-Field 'Apps and files' $Apps
        New-Field 'Microsoft Store apps' $(if ($Web -eq 0) { 'Off' } else { 'On' })
        New-Field 'Microsoft Edge' $(if ($EdgePol -eq 0) { 'Off (set by a policy)' } elseif ($EdgePol -eq 1) { 'On (set by a policy)' } else { 'As set in Edge (on unless turned off there)' })
        New-Field 'Smart App Control' $(switch ($Sac) { 0 { 'Off' } 1 { 'On' } 2 { 'Evaluating (it decides by itself whether to turn on)' } default { '' } })
        New-Field 'Block potentially unwanted apps' $(switch ($Pua) { 0 { 'Off' } 1 { 'On' } 2 { 'Audit only (logs, does not block)' } default { '' } })
    )
    if ($AppsOff) {
        Add-Item 'SmartScreen' 'Off for apps and files' 'Warning' 'Windows no longer warns before running a downloaded program that is known to be malicious or rarely seen. Turn it back on: Windows Security > App & browser control > Reputation-based protection > Check apps and files.' $Fields
    } elseif ($Web -eq 0 -or $EdgePol -eq 0 -or $Pua -eq 0) {
        Add-Item 'SmartScreen' 'On, with some parts off' 'Note' 'Some of the protection is off (see below). Windows Security > App & browser control > Reputation-based protection turns the parts back on.' $Fields
    } else {
        Add-Item 'SmartScreen' 'On' 'OK' '' $Fields
    }
}
# Windows Hello: what this computer can use to sign in (face camera, fingerprint reader, PIN, security key), who has
# set up face or fingerprint, and the settings and policies around it. A PIN itself is stored where only Windows can
# read it, so it shows only when it must exist (face or fingerprint need one) or Windows reports it.
Invoke-Check 'Windows Hello' {
    $Bio = @(Get-CimInstance Win32_PnPEntity -Filter "PNPClass='Biometric'" -ErrorAction SilentlyContinue)
    $Face = @($Bio | Where-Object { $_.Name -match 'Facial|Face' })
    $Finger = @($Bio | Where-Object { $_.Name -notmatch 'Facial|Face' })
    $Service = Get-Service -Name WbioSrvc -ErrorAction SilentlyContinue
    $Fido = Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Authentication\Credential Providers\{F8A1793B-7873-4046-B2A7-1F318747F427}'

    # Who has set up face or fingerprint (the bits are Windows' biometric types: 2 face, 8 fingerprint, 16 iris).
    $Kinds = @{ 2 = 'face'; 8 = 'fingerprint'; 16 = 'iris' }
    $People = @(Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WinBio\AccountInfo' -ErrorAction SilentlyContinue | ForEach-Object {
        $Info = Get-ItemProperty $_.PSPath
        $Factors = [int]$Info.EnrolledFactors
        if (-not $Factors) { return }
        $Name = try { (New-Object System.Security.Principal.SecurityIdentifier $_.PSChildName).Translate([System.Security.Principal.NTAccount]).Value -replace '^[^\\]*\\', '' } catch { 'An account that was deleted' }
        $Ways = @(2, 8, 16 | Where-Object { $Factors -band $_ } | ForEach-Object {
            $Way = $Kinds[$_]
            if ($_ -eq 2 -and -not $Face) { "$Way (no face camera connected now)" } elseif ($_ -eq 8 -and -not $Finger) { "$Way (no fingerprint reader connected now)" } else { $Way }
        })
        $Dates = @(
            $(if ($Info.BioEnrolledTime) { try { "set up $([datetime]::FromFileTime([long]$Info.BioEnrolledTime).ToString('yyyy-MM-dd'))" } catch { } }),
            $(if ($Info.LastBioUseTime) { try { "last used $(Format-Age ([datetime]::FromFileTime([long]$Info.LastBioUseTime)))" } catch { } })
        ) | Where-Object { $_ }
        [PSCustomObject]@{ Name = $Name; Text = "$((@('PIN') + $Ways) -join ', ')$(if ($Dates) { "; $($Dates -join ', ')" })" }
    })

    # The signed-in person (also when Windows Fix-Up runs as a different administrator), for their own settings.
    $UserSid = try { (New-Object System.Security.Principal.NTAccount (Get-CimInstance Win32_ComputerSystem).UserName).Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { '' }
    $HelloForBusinessPin = (@(& dsregcmd.exe /status 2>$null) -match '^\s*NgcSet\s*:\s*YES') -as [bool]

    $Providers = @{
        '{8AF662BF-65A0-4D0A-A540-A338A999D36F}' = 'Face'; '{BEC09223-B018-416D-A0AC-523971B639F5}' = 'Fingerprint'
        '{D6886603-9D2F-4EB2-B667-1971041FA96B}' = 'PIN'; '{CB82EA12-9F71-446D-89E1-8D0924E1256E}' = 'PIN'
        '{60B78E88-EAD8-445C-9CFD-0B87F74EA6CD}' = 'Password'; '{F8A1793B-7873-4046-B2A7-1F318747F427}' = 'Security key'
        '{2135F72A-90B5-4ED3-A7F1-8BB705AC276A}' = 'Picture password'; '{8FD7E19C-3BF7-489B-A72C-846AB3678C96}' = 'Smart card'
    }
    $Last = $Providers["$((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Authentication\LogonUI' -ErrorAction SilentlyContinue).LastLoggedOnProvider)".ToUpperInvariant()]
    $Passwordless = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\PasswordLess\Device' -ErrorAction SilentlyContinue).DevicePasswordLessBuildVersion
    $Enhanced = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\SecureBiometrics' -ErrorAction SilentlyContinue).Enabled -eq 1
    $DynamicLock = if ($UserSid) { (Get-ItemProperty "Registry::HKEY_USERS\$UserSid\Software\Microsoft\Windows NT\CurrentVersion\Winlogon" -ErrorAction SilentlyContinue).EnableGoodbye -eq 1 } else { $null }
    $Business = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\PassportForWork' -ErrorAction SilentlyContinue
    $BioPolicy = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Biometrics' -ErrorAction SilentlyContinue

    $Fields = @(
        (New-Field 'Face recognition' $(if ($Face) { 'Available (a Windows Hello camera)' } else { 'No Windows Hello face camera' }))
        (New-Field 'Fingerprint' $(if ($Finger) { "Available ($(($Finger | ForEach-Object { $_.Name }) -join ', '))" } else { 'No fingerprint reader' }))
        (New-Field 'PIN' $(if ($HelloForBusinessPin) { 'Set up (Windows Hello for Business)' }))
        (New-Field 'Security key' $(if ($Fido) { 'Supported (a USB or NFC key, or a phone)' }))
    )
    $Fields += @($People | ForEach-Object { New-Field "Set up by $($_.Name)" $_.Text })
    $Fields += @(
        (New-Field 'Last sign-in used' $Last)
        (New-Field 'Only Windows Hello for Microsoft accounts' $(switch ("$Passwordless") { '2' { 'On (no password sign-in on this computer)' } '0' { 'Off' } default { '' } }))
        (New-Field 'Enhanced Sign-in Security' $(if ($Enhanced) { 'On (face and fingerprint data kept in a protected part of memory)' } elseif ($Face -or $Finger) { 'Off' }))
        (New-Field 'Dynamic lock' $(if ($null -ne $DynamicLock) { if ($DynamicLock) { 'On (locks when your paired phone goes out of range)' } else { 'Off' } }))
        (New-Field 'Windows Hello for Business' $(if ($Business -and $Business.Enabled -eq 1) { "Set up by your organization$(if ($Business.RequireSecurityDevice -eq 1) { ', TPM required' })" } elseif ($Business -and $Business.Enabled -eq 0) { 'Turned off by your organization' }))
    )

    $Level = 'Info'; $Detail = @()
    if (($Face -or $Finger) -and $Service -and "$($Service.StartType)" -eq 'Disabled') { $Level = 'Warning'; $Detail += 'The Windows Biometric Service is turned off, so face and fingerprint sign-in cannot work. Set it back to Automatic in Services.' }
    $Broken = @($Bio | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 0 })
    if ($Broken) { $Level = 'Warning'; $Detail += "$(($Broken | ForEach-Object { $_.Name }) -join ', ') has a problem (code $($Broken[0].ConfigManagerErrorCode)), so it cannot be used to sign in. Look in Device Manager." }
    if ($BioPolicy -and $BioPolicy.Enabled -eq 0) { $Detail += 'A policy turns off face and fingerprint sign-in on this computer.' }
    if ($Business -and $Business.Enabled -eq 0) { $Detail += 'Your organization has turned off Windows Hello.' }
    if (($Face -or $Finger) -and -not $People -and $Level -eq 'Info') { $Detail += "This computer can sign in with $(@($(if ($Face) { 'your face' }), $(if ($Finger) { 'a fingerprint' })) -join ' or '), but nobody has set it up. It is quicker than a password and harder to steal: Settings > Accounts > Sign-in options." }

    $Ways = @($(if ($Face) { 'face' }), $(if ($Finger) { 'fingerprint' }), 'PIN', $(if ($Fido) { 'security key' })) | Where-Object { $_ }
    $Value = if ($People) { "Set up by $(($People | ForEach-Object { $_.Name }) -join ', ')" } else { "Can use: $($Ways -join ', ')" }
    Add-Item 'Windows Hello' $Value $Level ($Detail -join ' ') -Fields $Fields
}
Invoke-Check 'Core isolation' {
    $Guard = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard -ErrorAction Stop
    $Integrity = @($Guard.SecurityServicesRunning) -contains 2
    $Vbs = [int]$Guard.VirtualizationBasedSecurityStatus
    $VbsText = switch ($Vbs) { 2 { 'Running' } 1 { 'Turned on, not running' } default { 'Off' } }
    $Detail = if (-not $Integrity) { 'Memory integrity stops malicious and vulnerable drivers. Turn it on in Windows Security > Device security > Core isolation, unless an old driver keeps it off.' } else { '' }
    Add-Item 'Core isolation' "Memory integrity $(if ($Integrity) { 'on' } else { 'off' })" $(if ($Integrity) { 'OK' } else { 'Info' }) $Detail -Fields @((New-Field 'Virtualization-based security' $VbsText))
}
Invoke-Check 'Secure Boot and TPM' {
    $Sb = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State' -ErrorAction SilentlyContinue).UEFISecureBootEnabled
    $SbText = if ($Sb -eq 1) { 'Secure Boot on' } elseif ($null -ne $Sb) { 'Secure Boot off' } else { 'Secure Boot not supported (older BIOS mode)' }
    $IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $Tpm = if ($IsAdmin) { Get-CimInstance -Namespace root\cimv2\Security\MicrosoftTpm -ClassName Win32_Tpm -ErrorAction SilentlyContinue } # (administrators only)
    $TpmText = if ($Tpm) { "TPM $(("$($Tpm.SpecVersion)" -split ',')[0].Trim())$(if (-not $Tpm.IsEnabled_InitialValue) { ' (disabled)' })" } elseif ($IsAdmin) { 'no TPM found' } else { 'TPM not readable without administrator rights' }
    Add-Item 'Secure Boot and TPM' "$SbText, $TpmText" 'Info'
}

# Remote access programs: scammers who call pretending to be support install one of these to control the computer, and
# they can stay behind afterwards. Installed programs, services and running programs are matched by name. Quick Assist
# and Remote Desktop are part of Windows and only work while someone lets them in, so they are not listed.
Invoke-Check 'Remote access programs' {
    $Known = $RemoteTools
    $Uninstall = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') +
        @(if ($UserHive) { "$UserHive\Software\Microsoft\Windows\CurrentVersion\Uninstall" })
    $Installed = @(foreach ($K in $Uninstall) { Get-ChildItem -LiteralPath $K -ErrorAction SilentlyContinue | ForEach-Object { $I = Get-ItemProperty -LiteralPath $_.PSPath; if ($I.DisplayName) { [pscustomobject]@{ Text = "$($I.DisplayName)"; Path = "$($I.InstallLocation)".Trim('"').TrimEnd('\') } } } })
    $Services = @(Get-CimInstance Win32_Service | ForEach-Object { [pscustomobject]@{ Text = "$($_.Name) $($_.DisplayName) $($_.PathName)"; State = $_.State; Start = $_.StartMode; Path = $(if ("$($_.PathName)" -match '^\s*"([^"]+)"|^\s*(\S+\.exe)') { "$($Matches[1])$($Matches[2])" } else { "$($_.PathName)" }) } })
    $Procs = @(Get-Process | ForEach-Object { $Path = Get-ProcessPath $_; [pscustomobject]@{ Text = "$($_.ProcessName) $Path"; Path = $Path } })
    $Found = foreach ($Name in $Known.Keys) {
        $Rx = $Known[$Name]
        $Inst = @($Installed | Where-Object { $_.Text -match $Rx })
        $Svc = @($Services | Where-Object { $_.Text -match $Rx })
        $Proc = @($Procs | Where-Object { $_.Text -match $Rx })
        $Run = $Proc.Count -gt 0 -or @($Svc | Where-Object State -eq 'Running').Count -gt 0
        # Where it is: the running file first, then the service's file, then the folder it was installed to.
        $Where = @(@($Proc.Path) + @($Svc.Path) + @($Inst.Path) | Where-Object { $_ } | Select-Object -Unique)
        if ($Inst -or $Svc -or $Run) {
            [pscustomobject]@{
                Name = $Name; Running = $Run; Path = ($Where | Select-Object -First 2) -join '; '
                Text = "$(if ($Run) { 'Running now' } elseif ($Svc | Where-Object Start -eq 'Auto') { 'Installed, starts with Windows' } else { 'Installed, not running' })$(if ($Inst) { " ($($Inst[0].Text))" })"
            }
        }
    }
    $Found = @($Found)
    if (-not $Found) { Add-Item 'Remote access programs' 'None found' 'OK'; return }
    $Fields = @(foreach ($F in $Found) { New-Field $F.Name "$($F.Text)$(if ($F.Path) { ", at $($F.Path)" })" })
    $Managed = (Get-Management).Managed
    $Names = ($Found | ForEach-Object Name) -join ', '
    $Detail = 'These let someone control this computer from elsewhere. That is fine when it is your own, or your IT or a support company you trust. ' +
        'If you do not know why it is here, or someone called or messaged you offering help: disconnect from the internet, uninstall it (Settings > Apps), change your passwords from another device, and check your bank.' +
        $(if ($Managed) { ' This computer is managed by an organization, which often uses such a program.' })
    $Level = if (@($Found | Where-Object Running).Count -and -not $Managed) { 'Warning' } else { 'Note' }
    Add-Item 'Remote access programs' $Names $Level $Detail $Fields
}
# Remote Desktop, Windows' own: whether others can connect to this computer, whether they must sign in before a session
# starts (Network Level Authentication: without it, the sign-in screen is open to anyone who reaches the computer), who
# may connect, and who connected in the last 30 days (the session manager's log, event 21).
Invoke-Check 'Remote Desktop' {
    $Edition = "$((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').EditionID)"
    if ($Edition -match '^Core') { Add-Item 'Remote Desktop' 'Not available on Windows Home' 'Info' 'Others cannot connect to this computer with Remote Desktop; it can still connect to other computers.'; return }
    $Ts = 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server'
    $Pol = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services' -ErrorAction SilentlyContinue
    $Deny = (Get-ItemProperty $Ts -ErrorAction SilentlyContinue).fDenyTSConnections
    $ByPolicy = $null -ne $Pol.fDenyTSConnections
    $On = if ($ByPolicy) { $Pol.fDenyTSConnections -eq 0 } else { $Deny -eq 0 }
    $Rdp = Get-ItemProperty "$Ts\WinStations\RDP-Tcp" -ErrorAction SilentlyContinue
    $Nla = if ($null -ne $Pol.UserAuthentication) { $Pol.UserAuthentication -eq 1 } else { $Rdp.UserAuthentication -ne 0 }
    $Port = [int]$Rdp.PortNumber
    $Allowed = @(@(Get-GroupMembers 'S-1-5-32-544') + @(Get-GroupMembers 'S-1-5-32-555') | ForEach-Object { $_.Name -replace '^BUILTIN\\', '' } | Select-Object -Unique)
    $Sessions = @(Get-Events @{ LogName = 'Microsoft-Windows-TerminalServices-LocalSessionManager/Operational'; Id = 21; StartTime = $Since30 } 1000 |
        Where-Object { "$($_.Properties[2].Value)" -and "$($_.Properties[2].Value)" -ne 'LOCAL' })
    $Fields = @(
        New-Field 'Sign-in first (NLA)' $(if ($Nla) { 'Required' } else { 'Not required' })
        New-Field 'Port' $(if ($Port -and $Port -ne 3389) { "$Port (not the usual 3389)" } elseif ($Port) { "$Port" })
        New-Field 'Who may connect' ($Allowed -join ', ')
        foreach ($G in @($Sessions | Group-Object { "$($_.Properties[0].Value)" } | Sort-Object Count -Descending | Select-Object -First 6)) {
            $Last = ($G.Group | Sort-Object TimeCreated -Descending)[0]
            New-Field "Connected: $($G.Name)" "$($G.Count) time$(if ($G.Count -ne 1) { 's' }), last $($Last.TimeCreated.ToString('g')) from $($Last.Properties[2].Value)"
        }
    )
    $Set = if ($ByPolicy) { ' (set by a policy)' } else { '' }
    if (-not $On) {
        Add-Item 'Remote Desktop' "Off$Set" 'OK' '' $(if ($Sessions) { $Fields } else { @() })
    } elseif (-not $Nla) {
        Add-Item 'Remote Desktop' "On, without sign-in first$Set" 'Warning' 'Others can connect to this computer with Remote Desktop, and its sign-in screen opens to anyone who reaches it. Require Network Level Authentication: Settings > System > Remote Desktop > Advanced settings. If nobody needs it, turn Remote Desktop off there.' $Fields
    } else {
        Add-Item 'Remote Desktop' "On$Set" 'Note' 'The accounts below can connect to this computer with Remote Desktop. That is fine when it is used on purpose; it should never be reachable from the internet directly (only through a VPN). If nobody needs it, turn it off in Settings > System > Remote Desktop.' $Fields
    }
}
# Scheduled tasks that look like adware or malware coming back: hidden or encoded PowerShell, script hosts running
# scripts from outside Windows and Program Files, a DLL run from a user folder, or an unsigned program in a user or
# temporary folder. Signed programs in user folders (OneDrive, Teams, many updaters) are normal and left out. Tasks
# whose program no longer exists are leftovers of uninstalled programs: harmless, but listed.
Invoke-Check 'Scheduled tasks' {
    $Safe = '^(?i)(' + ((@($env:windir, $env:ProgramFiles, ${env:ProgramFiles(x86)}) | Where-Object { $_ } | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')\\'
    $UserPlace = '(?i)\\(AppData|Temp|Downloads|Users\\Public|Desktop)\\|^[a-z]:\\ProgramData\\[^\\]+\.(exe|dll|vbs|js|ps1|bat|cmd)$'
    $Signed = @{}
    $Odd = New-Object System.Collections.Generic.List[object]; $Missing = New-Object System.Collections.Generic.List[object]
    $All = @(Get-ScheduledTask -ErrorAction Stop | Where-Object { "$($_.State)" -ne 'Disabled' })
    foreach ($T in $All) {
        foreach ($A in @($T.Actions | Where-Object { $_.Execute })) {
            $Exe = [Environment]::ExpandEnvironmentVariables("$($A.Execute)".Trim().Trim('"'))
            $Arguments = [Environment]::ExpandEnvironmentVariables("$($A.Arguments)")
            $File = [IO.Path]::GetFileName($Exe).ToLowerInvariant() -replace '\.exe$', ''
            # The script or DLL it runs, when it is a file.
            $Target = if ($Arguments -match '(?i)"?([a-z]:\\[^"]+?\.(ps1|vbs|vbe|js|jse|wsf|hta|dll|bat|cmd))"?') { $Matches[1] } else { '' }
            $Why = ''
            if ($File -in 'powershell', 'pwsh' -and $Arguments -match '(?i)(^|\s)-e(c|nc|ncodedcommand)?\s|frombase64string|downloadstring|downloadfile|invoke-webrequest|\biwr\b|\biex\b|invoke-expression|https?://') { $Why = 'runs encoded or downloading PowerShell' }
            elseif ($File -in 'powershell', 'pwsh' -and $Arguments -match '(?i)-w(indowstyle)?\s+h' -and $Target -and $Target -notmatch $Safe) { $Why = 'runs a hidden PowerShell script from outside Windows and Program Files' }
            elseif ($File -in 'wscript', 'cscript', 'mshta' -and ($Arguments -match '(?i)https?:|javascript:|vbscript:' -or ($Target -and $Target -notmatch $Safe))) { $Why = "runs a script with $File" }
            elseif ($File -eq 'rundll32' -and $Target -and $Target -match $UserPlace) { $Why = 'runs a DLL from a user folder' }
            elseif ($File -in 'cmd' -and $Arguments -match '(?i)powershell.+(-e(nc)?\s|http)|https?://|\\AppData\\.+\.(vbs|js|ps1)') { $Why = 'runs hidden commands through cmd' }
            elseif ($Exe -match '^[a-zA-Z]:\\' -and $Exe -match $UserPlace -and (Test-Path -LiteralPath $Exe)) {
                if (-not $Signed.ContainsKey($Exe)) { $Signed[$Exe] = (Get-AuthenticodeSignature -FilePath $Exe -ErrorAction SilentlyContinue).Status -eq 'Valid' }
                if (-not $Signed[$Exe]) { $Why = 'runs an unsigned program from a user or temporary folder' }
            }
            $Name = "$($T.TaskPath)$($T.TaskName)"
            $Command = "$Exe $Arguments".Trim(); if ($Command.Length -gt 180) { $Command = $Command.Substring(0, 180) + '...' }
            if ($Why) { $Odd.Add((New-Field $Name "$Why`: $Command")) }
            elseif ($T.TaskPath -notlike '\Microsoft\*' -and $Exe -match '^[a-zA-Z]:\\' -and -not (Test-Path -LiteralPath $Exe)) { $Missing.Add((New-Field $Name "program missing: $Exe")) }
        }
    }
    $Fields = [object[]]$Odd.ToArray() + [object[]]@($Missing.ToArray() | Select-Object -First 10)
    if ($Odd.Count) {
        $Managed = (Get-Management).Managed
        Add-Item 'Scheduled tasks' "$($Odd.Count) look suspicious (of $($All.Count))" $(if ($Managed) { 'Note' } else { 'Warning' }) ('Adware and malware use tasks like these to come back after being removed. If you do not recognize one, run a full antivirus scan (or Malwarebytes), then delete what is left in Task Scheduler.' + $(if ($Managed) { ' This computer is managed by an organization, whose IT may use tasks like these.' })) $Fields
    } elseif ($Missing.Count) {
        Add-Item 'Scheduled tasks' "None look suspicious; $($Missing.Count) left over" 'Note' 'Leftovers from uninstalled programs: their program is gone, so they fail each time they run. Harmless; they can be deleted in Task Scheduler.' $Fields
    } else { Add-Item 'Scheduled tasks' "None look suspicious (of $($All.Count))" 'OK' }
}
# Browser policies: settings that an organization, or a program that hijacks the browser, forces on Edge, Chrome, Brave
# and Firefox: extensions that cannot be removed, the search engine, the home page and the pages opened at start. The
# browser then says "Managed by your organization". Extension names come from the user's own browser profile.
# Browser extensions of the signed-in user, in each profile of Edge, Chrome, Brave and Firefox: on or off, where each
# came from, and when it was added. Adware and "search helpers" usually arrive as an extension that another program
# added, not from the browser's store, or one loaded from a folder (developer mode). Chromium browsers keep each
# extension's record (with its manifest) in a profile's Secure Preferences; Firefox in extensions.json. Built-in parts
# of the browser are left out.
Invoke-Check 'Browser extensions' {
    if (-not $UserProfile) { return }
    $Local = Join-Path $UserProfile 'AppData\Local'
    function Read-Json([string]$Path) { try { $S = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite'); try { (New-Object IO.StreamReader $S).ReadToEnd() | ConvertFrom-Json } finally { $S.Close() } } catch { $null } }
    # A name like __MSG_appName__ is looked up in the extension's own translations.
    function Get-LocalName($Name, [string]$Folder, [string]$Locale) {
        if ("$Name" -notmatch '^__MSG_(.+)__$' -or -not $Folder) { return "$Name" }
        $Key = $Matches[1]
        foreach ($L in @($Locale, 'en', 'en_US') | Where-Object { $_ } | Select-Object -Unique) {
            $Msgs = Read-Json (Join-Path $Folder "_locales\$L\messages.json")
            $P = @($Msgs.PSObject.Properties | Where-Object { $_.Name -ieq $Key })[0]
            if ($P) { return "$($P.Value.message)" }
        }
        "$Name"
    }
    # Google's own apps that Chrome adds by itself (Docs Offline and the like) are not another program's doing.
    $Defaults = 'ghbmnnjooekpmoecnnnilnnbdlolhkhi', 'lmjegmlicamnimmfhcmpkclmigmmcbeh', 'apdfllckaahabafndbhieahigkjlhalf', 'aapocclcgogkmnckokdopfmhonfmgoek', 'felcaaldnbdncclmgdcncolpebgiejap', 'pjkljhegncpnkpknbcohdijeoejaedia', 'blpcfgokakmgnkcojhhkbfbldkacnbeo', 'aohghmighlieiainnegkcijnfilokake', 'coobgpohoikkiipiblmjeljniedjpjpf'
    $Found = New-Object System.Collections.Generic.List[object]
    foreach ($B in @(@{ Name = 'Edge'; Data = "$Local\Microsoft\Edge\User Data"; Store = 'Edge Add-ons' }, @{ Name = 'Chrome'; Data = "$Local\Google\Chrome\User Data"; Store = 'Chrome Web Store' }, @{ Name = 'Brave'; Data = "$Local\BraveSoftware\Brave-Browser\User Data"; Store = 'Chrome Web Store' })) {
        if (-not (Test-Path -LiteralPath $B.Data)) { continue }
        $Names = (Read-Json (Join-Path $B.Data 'Local State')).profile.info_cache
        foreach ($Dir in @(Get-ChildItem -LiteralPath $B.Data -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' })) {
            $Settings = (Read-Json (Join-Path $Dir.FullName 'Secure Preferences')).extensions.settings
            if (-not $Settings) { $Settings = (Read-Json (Join-Path $Dir.FullName 'Preferences')).extensions.settings }
            if (-not $Settings) { continue }
            $ProfileName = "$($Names.($Dir.Name).name)"; if (-not $ProfileName) { $ProfileName = $Dir.Name }
            foreach ($Id in @($Settings.PSObject.Properties.Name)) {
                $X = $Settings.$Id
                $Where = [int]$X.location
                # 0: left from an uninstall; 5 and 10: part of the browser.
                if ($Where -in 0, 5, 10 -or $X.was_installed_by_default -eq $true) { continue }
                $Folder = if ([IO.Path]::IsPathRooted("$($X.path)")) { "$($X.path)" } elseif ($X.path) { Join-Path $Dir.FullName "Extensions\$($X.path)" } else { '' }
                $Manifest = $X.manifest
                if (-not $Manifest -and $Folder) { $Manifest = Read-Json (Join-Path $Folder 'manifest.json') }
                if ("$($Manifest.type)" -in 'hosted_app', 'legacy_packaged_app', 'theme') { continue } # (apps and themes, not extensions)
                $Name = Get-LocalName $Manifest.name $Folder "$($Manifest.default_locale)"
                $Source = switch ($Where) {
                    1 { $B.Store }
                    4 { 'loaded from a folder (developer mode)' }
                    { $_ -in 7, 9 } { 'added by an organization policy' }
                    default { if ($Defaults -contains $Id) { "added by $($B.Name) itself" } else { 'added by another program' } }
                }
                $Added = try { [datetime]::FromFileTimeUtc([int64]$X.first_install_time * 10).ToLocalTime() } catch { $null }
                $Found.Add([PSCustomObject]@{
                    Browser = $B.Name; Profile = $ProfileName; Name = $(if ($Name) { $Name } else { $Id }); Id = $Id; Version = "$($Manifest.version)"
                    On = -not @($X.disable_reasons | Where-Object { $_ }).Count -and "$($X.state)" -ne '0'; Source = $Source; Added = $Added
                    Flag = $(if ($Where -eq 4) { 'Folder' } elseif ($Source -eq 'added by another program') { 'Program' } else { '' })
                })
            }
        }
    }
    foreach ($Dir in @(Get-ChildItem -LiteralPath (Join-Path $UserProfile 'AppData\Roaming\Mozilla\Firefox\Profiles') -Directory -ErrorAction SilentlyContinue)) {
        $Addons = @((Read-Json (Join-Path $Dir.FullName 'extensions.json')).addons | Where-Object { $_.type -eq 'extension' -and "$($_.location)" -notlike 'app-builtin*' -and "$($_.location)" -notlike 'app-system-*' })
        foreach ($A in $Addons) {
            $Other = $A.foreignInstall -eq $true -or "$($A.location)" -ne 'app-profile'
            $Found.Add([PSCustomObject]@{
                Browser = 'Firefox'; Profile = ($Dir.Name -replace '^[^.]+\.', ''); Name = $(if ($A.defaultLocale.name) { "$($A.defaultLocale.name)" } else { "$($A.id)" }); Id = "$($A.id)"; Version = "$($A.version)"
                On = $A.active -eq $true; Source = $(if ($Other) { 'added by another program' } else { 'Firefox Add-ons' })
                Added = $(if ($A.installDate) { [DateTimeOffset]::FromUnixTimeMilliseconds([int64]$A.installDate).LocalDateTime } else { $null })
                Flag = $(if ($Other) { 'Program' } elseif ([int]$A.signedState -lt 0) { 'Unsigned' } else { '' })
            })
        }
    }
    foreach ($G in @($Found | Group-Object Browser)) {
        $List = @($G.Group | Sort-Object @{ Expression = { -not $_.On } }, Name)
        $Profiles = @($List | ForEach-Object Profile | Select-Object -Unique)
        $Fields = @(foreach ($E in $List) {
            $Label = if ($Profiles.Count -gt 1) { "$($E.Name) ($($E.Profile))" } else { $E.Name }
            New-Field $Label "$(if ($E.On) { 'On' } else { 'Off' }), $($E.Source)$(if ($E.Added) { ", added $($E.Added.ToString('d'))" })$(if ($E.Version) { ", version $($E.Version)" })" "ID: $($E.Id)"
        })
        $On = @($List | Where-Object On)
        $Value = "$($On.Count) on$(if ($List.Count -gt $On.Count) { ", $($List.Count - $On.Count) off" })"
        $Odd = @($On | Where-Object Flag)
        $Name = "$($G.Name) extensions"
        if ($Odd) {
            Add-Item $Name "$Value; not from the store: $(($Odd | ForEach-Object Name | Select-Object -Unique) -join ', ')" 'Warning' 'These did not come from the browser''s store. Some programs add a useful one (a password manager, an antivirus), but adware and "search helpers" arrive the same way, and change the home page, the search engine or the ads you see. Remove any you do not recognize: in the browser, open the extensions page (Menu > Extensions).' $Fields
        } elseif ($On.Count -ge 15) {
            Add-Item $Name $Value 'Note' 'Many extensions slow the browser down and each one can read the pages you visit: remove the ones you no longer use (Menu > Extensions).' $Fields
        } else {
            Add-Item $Name $Value $(if ($On) { 'OK' } else { 'Info' }) 'Each one can read the pages you visit: keep only ones you know.' $Fields
        }
    }
    if (-not $Found.Count) { Add-Item 'Browser extensions' 'None' 'OK' }
}
Invoke-Check 'Browser policies' {
    $Roots = @('HKLM:\SOFTWARE\Policies') + @(if ($UserHive) { "$UserHive\Software\Policies" })
    $LocalApp = if ($UserProfile) { Join-Path $UserProfile 'AppData\Local' } else { $null }
    function Get-ExtensionName($Id, $DataDir) {
        if (-not $DataDir) { return $Id }
        foreach ($Manifest in @(Get-ChildItem -Path (Join-Path $DataDir "*\Extensions\$Id\*\manifest.json") -ErrorAction SilentlyContinue | Select-Object -First 1)) {
            try {
                $J = Get-Content -LiteralPath $Manifest.FullName -Raw | ConvertFrom-Json
                $N = "$($J.name)"
                if ($N -match '^__MSG_(.+)__$') {
                    $Key = $Matches[1]
                    $Loc = if ($J.default_locale) { $J.default_locale } else { 'en' }
                    $Msgs = Get-Content -LiteralPath (Join-Path $Manifest.DirectoryName "_locales\$Loc\messages.json") -Raw -ErrorAction Stop | ConvertFrom-Json
                    $Prop = $Msgs.PSObject.Properties | Where-Object { $_.Name -ieq $Key } | Select-Object -First 1
                    $N = "$($Prop.Value.message)"
                }
                if ($N) { return "$N ($Id)" }
            } catch { }
        }
        $Id
    }
    $Browsers = @(
        @{ Name = 'Edge'; Key = 'Microsoft\Edge'; Data = $(if ($LocalApp) { Join-Path $LocalApp 'Microsoft\Edge\User Data' }) }
        @{ Name = 'Chrome'; Key = 'Google\Chrome'; Data = $(if ($LocalApp) { Join-Path $LocalApp 'Google\Chrome\User Data' }) }
        @{ Name = 'Brave'; Key = 'BraveSoftware\Brave'; Data = $(if ($LocalApp) { Join-Path $LocalApp 'BraveSoftware\Brave-Browser\User Data' }) }
    )
    $Fields = [System.Collections.Generic.List[object]]::new()
    $Forced = 0
    foreach ($B in $Browsers) {
        $Ext = [System.Collections.Generic.List[string]]::new(); $Set = [System.Collections.Generic.List[string]]::new()
        foreach ($R in $Roots) {
            $P = Join-Path $R $B.Key
            if (-not (Test-Path -LiteralPath $P)) { continue }
            $Pol = Get-ItemProperty -LiteralPath $P -ErrorAction SilentlyContinue
            $List = Get-ItemProperty -LiteralPath (Join-Path $P 'ExtensionInstallForcelist') -ErrorAction SilentlyContinue
            if ($List) { foreach ($V in $List.PSObject.Properties | Where-Object { $_.Name -match '^\d+$' }) { $Ext.Add((("$($V.Value)" -split ';')[0])) } }
            if ($Pol.ExtensionSettings) {
                try { foreach ($E in (ConvertFrom-Json "$($Pol.ExtensionSettings)").PSObject.Properties) { if ("$($E.Value.installation_mode)" -match 'force_installed|normal_installed') { $Ext.Add($E.Name) } } } catch { }
            }
            if ($Pol.DefaultSearchProviderSearchURL) {
                $Url = "$($Pol.DefaultSearchProviderSearchURL)"
                $SearchHost = try { ([uri]$Url.Replace('{searchTerms}', 'x')).Host } catch { $null }
                $Set.Add("search $(if ($SearchHost) { $SearchHost } else { $Url })")
            }
            if ($Pol.HomepageLocation) { $Set.Add("home page $($Pol.HomepageLocation)") }
            if ($Pol.NewTabPageLocation) { $Set.Add("new tab $($Pol.NewTabPageLocation)") }
            $Start = Get-ItemProperty -LiteralPath (Join-Path $P 'RestoreOnStartupURLs') -ErrorAction SilentlyContinue
            if ($Start) { foreach ($V in $Start.PSObject.Properties | Where-Object { $_.Name -match '^\d+$' }) { $Set.Add("opens $($V.Value)") } }
        }
        $Ext = @($Ext | Where-Object { $_ -and $_ -ne '*' } | Select-Object -Unique)
        if ($Ext) { $Fields.Add((New-Field "$($B.Name) extensions" (($Ext | ForEach-Object { Get-ExtensionName $_ $B.Data }) -join '; '))); $Forced += $Ext.Count }
        if ($Set.Count) { $Fields.Add((New-Field "$($B.Name) settings" (@($Set | Select-Object -Unique) -join '; '))); $Forced += $Set.Count }
    }
    # Firefox: registry policies, and a policies.json next to firefox.exe.
    $Fx = [System.Collections.Generic.List[string]]::new()
    foreach ($R in $Roots) {
        $P = Join-Path $R 'Mozilla\Firefox'
        if (-not (Test-Path -LiteralPath $P)) { continue }
        $Inst = Get-ItemProperty -LiteralPath (Join-Path $P 'Extensions\Install') -ErrorAction SilentlyContinue
        if ($Inst) { foreach ($V in $Inst.PSObject.Properties | Where-Object { $_.Name -match '^\d+$' }) { $Fx.Add("extension $($V.Value)") } }
        $FxHome = (Get-ItemProperty -LiteralPath (Join-Path $P 'Homepage') -ErrorAction SilentlyContinue).URL
        if ($FxHome) { $Fx.Add("home page $FxHome") }
        $Search = (Get-ItemProperty -LiteralPath (Join-Path $P 'SearchEngines') -ErrorAction SilentlyContinue).Default
        if ($Search) { $Fx.Add("search $Search") }
    }
    foreach ($Dir in @("$env:ProgramFiles\Mozilla Firefox", "${env:ProgramFiles(x86)}\Mozilla Firefox")) {
        $Json = Join-Path $Dir 'distribution\policies.json'
        if (Test-Path -LiteralPath $Json) { $Fx.Add("policies file $Json") }
    }
    if ($Fx.Count) { $Fields.Add((New-Field 'Firefox' (@($Fx | Select-Object -Unique) -join '; '))); $Forced += $Fx.Count }
    if (-not $Forced) { Add-Item 'Browser policies' 'None' 'OK'; return }
    $Managed = (Get-Management).Managed
    $Detail = 'These are forced on the browser, which then says "Managed by your organization", and cannot be changed in its settings. ' +
        $(if ($Managed) { 'This computer is managed by an organization, which usually sets them.' }
          else { 'This computer is not managed by an organization, so a program put them there: often adware or a browser hijacker. Uninstall programs you do not recognize (Settings > Apps), then remove the policies (a malware scanner such as Malwarebytes does both).' })
    Add-Item 'Browser policies' "$Forced forced setting(s) or extension(s)" $(if ($Managed) { 'Note' } else { 'Warning' }) $Detail @($Fields)
}

# ---------------------------------------------------------------------------
# BitLocker (and Windows Home's "device encryption", which is BitLocker too), read through WMI so it also works where
# the BitLocker PowerShell module is missing. Each recovery key is sent to the window with Add-KeyItem: the window
# shows it only on request, and the text report never contains it.
Start-Section 'BitLocker drive encryption'

Invoke-Check 'BitLocker' {
    $IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $IsAdmin) { Add-Item 'BitLocker' 'Not readable without administrator rights' 'Info'; return }
    try {
        $Volumes = @(Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftVolumeEncryption' -ClassName Win32_EncryptableVolume -ErrorAction Stop | Where-Object DriveLetter | Sort-Object DriveLetter)
    } catch {
        Add-Item 'BitLocker' 'Not available on this computer' 'Info' 'This edition of Windows or this hardware does not support BitLocker or device encryption.'
        return
    }
    if (-not $Volumes) { Add-Item 'BitLocker' 'No drives that can be encrypted' 'Info'; return }
    $Methods = @{ 1 = 'AES 128 with Diffuser'; 2 = 'AES 256 with Diffuser'; 3 = 'AES 128'; 4 = 'AES 256'; 5 = 'hardware encryption'; 6 = 'XTS-AES 128'; 7 = 'XTS-AES 256' }
    $ProtectorNames = @{ 1 = 'TPM'; 2 = 'startup key'; 3 = 'recovery key'; 4 = 'TPM, PIN and startup key'; 5 = 'TPM and startup key'; 6 = 'TPM and PIN'; 7 = 'certificate'; 8 = 'password'; 9 = 'TPM certificate'; 10 = 'account or group' }
    # Event 845: the recovery key was saved to the organization's Microsoft Entra ID (work or school computers).
    $EntraBackups = @(Get-Events @{ LogName = 'Microsoft-Windows-BitLocker/BitLocker Management'; Id = 845 } 200)
    $InDomain = (Get-CimInstance Win32_ComputerSystem).PartOfDomain

    foreach ($V in $Volumes) {
        $Drive = $V.DriveLetter
        $Letter = $Drive.TrimEnd(':')   # "Drive D", so that "Drive D: <state>" reads right in Worth a look
        $Label = if ($V.VolumeType -eq 0) { "Drive $Letter (Windows)" } else { "Drive $Letter" }
        $Conversion = Invoke-CimMethod -InputObject $V -MethodName GetConversionStatus
        $Protection = (Invoke-CimMethod -InputObject $V -MethodName GetProtectionStatus).ProtectionStatus
        $Method = $Methods[[int](Invoke-CimMethod -InputObject $V -MethodName GetEncryptionMethod).EncryptionMethod]
        $Protectors = @(@((Invoke-CimMethod -InputObject $V -MethodName GetKeyProtectors -Arguments @{ KeyProtectorType = [uint32]0 }).VolumeKeyProtectorID) | Where-Object { $_ } | ForEach-Object {
            [PSCustomObject]@{ Id = $_; Type = [int](Invoke-CimMethod -InputObject $V -MethodName GetKeyProtectorType -Arguments @{ VolumeKeyProtectorID = $_ }).KeyProtectorType }
        })
        $Unlocks = (@($Protectors | Where-Object { $_.Type -ne 3 } | ForEach-Object { $ProtectorNames[$_.Type] }) | Select-Object -Unique) -join ', '
        $Percent = [int]$Conversion.EncryptionPercentage
        $With = if ($Method) { " ($Method)" } else { '' }

        switch ([int]$Conversion.ConversionStatus) {
            0 { Add-Item $Label 'Not encrypted' 'Info' }
            2 { Add-Item $Label "Encrypting: $Percent% done$With" 'Info' 'It carries on in the background, also after a restart.' }
            3 { Add-Item $Label "Decrypting: $Percent% encrypted" 'Info' 'BitLocker is being turned off. It carries on in the background.' }
            4 { Add-Item $Label "Encryption paused at $Percent%" 'Note' 'Resume it in Control Panel > BitLocker Drive Encryption.' }
            5 { Add-Item $Label "Decryption paused at $Percent%" 'Note' 'Resume or turn off BitLocker in Control Panel > BitLocker Drive Encryption.' }
            default {
                if ($Protection -eq 1) { Add-Item $Label "On$With" 'OK' $(if ($Unlocks) { "Unlocked with: $Unlocks." } else { '' }) }
                elseif ($Protection -eq 2) { Add-Item $Label "Locked$With" 'Info' 'Unlock it in File Explorer to see more.' }
                elseif (-not $Protectors) { Add-Item $Label "Encrypted, waiting to be turned on$With" 'Note' 'Windows encrypted the drive but has not finished turning on protection, so its key is still stored unprotected on the drive. That usually finishes when you sign in with a Microsoft account (Settings > Privacy & security > Device encryption).' }
                else { Add-Item $Label "Encrypted, but protection is suspended$With" 'Warning' 'The drive is encrypted, but its key is stored unprotected, so anyone with the computer can read it. Windows suspends protection for BIOS and some Windows updates and resumes it after the next restart or few. If it stays suspended, choose Resume protection in Control Panel > BitLocker Drive Encryption.' }
            }
        }

        # The recovery keys: what the blue BitLocker recovery screen asks for after a BIOS update, a hardware change or a repair.
        $Keys = @($Protectors | Where-Object { $_.Type -eq 3 })
        if (-not $Keys -and $Protectors) {
            Add-Item "Recovery key ($Drive)" 'None' 'Warning' "This drive has no recovery key. If Windows ever asks for one, the files on it cannot be recovered. To add one, run this as administrator: manage-bde -protectors -add $Drive -RecoveryPassword. Then save the key that it shows."
        }
        foreach ($K in $Keys) {
            $Password = (Invoke-CimMethod -InputObject $V -MethodName GetKeyProtectorNumericalPassword -Arguments @{ VolumeKeyProtectorID = $K.Id }).NumericalPassword
            if (-not $Password) { continue }
            $KeyId = $K.Id.Trim('{}').Substring(0, 8).ToUpperInvariant()
            $Pattern = [regex]::Escape($K.Id.Trim('{}'))
            $Saved = @($EntraBackups | Where-Object { "$($_.Message) $(($_.Properties | ForEach-Object { $_.Value }) -join ' ')" -match $Pattern }) | Select-Object -First 1
            if ($Saved) {
                Add-KeyItem "Recovery key ($Drive)" "Key ID $KeyId" 'OK' "Saved to your organization's Microsoft Entra ID on $($Saved.TimeCreated.ToString('d')): IT can look it up. You can also keep your own copy." $Password
            } elseif ($InDomain) {
                Add-KeyItem "Recovery key ($Drive)" "Key ID $KeyId" 'Note' 'Your organization may keep a copy in Active Directory; ask IT. If you are not sure, copy the key and keep it somewhere safe that is not this computer.' $Password
            } else {
                Add-KeyItem "Recovery key ($Drive)" "Key ID $KeyId" 'Note' 'Windows cannot tell whether a copy is saved in your Microsoft account: check at account.microsoft.com/devices/recoverykey (the key ID must match). If it is not there, copy the key and keep it somewhere safe that is not this computer: printed, in a password manager or on your phone.' $Password
            }
        }
    }
}

# ---------------------------------------------------------------------------
# Local accounts and groups, read through ADSI (WinNT://), which works in both PowerShell versions, and where the
# LocalAccounts module stops at a group member it cannot name (an account deleted, or one from Microsoft Entra ID).
Start-Section 'Accounts and groups'
Invoke-Check 'Signed in' {
    $Signed = "$((Get-CimInstance Win32_ComputerSystem).UserName)"
    $Running = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    if ($Signed) {
        $Detail = if ($Running -ne $Signed) { "Windows Fix-Up runs as $Running, the account given on the permission prompt." } else { '' }
        Add-Item 'Signed in' $Signed 'Info' $Detail
    }
}
# The signed-in user's profile (their folder and settings): signed in to a temporary one, which looks like files and
# settings are gone, and the profile service's errors and warnings.
Invoke-Check 'Profile' {
    if (-not $UserSid) { return }
    $List = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList'
    $Path = "$((Get-ItemProperty -LiteralPath "$List\$UserSid" -ErrorAction SilentlyContinue).ProfileImagePath)"
    $Backup = Test-Path -LiteralPath "$List\$UserSid.bak"
    # 1530 (a program left the user's settings open), 1533 and 1534 (cleaning up) are routine.
    $Ev = @(Get-Events @{ LogName = 'Application'; ProviderName = 'Microsoft-Windows-User Profiles Service'; Level = 1, 2, 3; StartTime = $Since30 } 500 | Where-Object { $_.Id -notin 1530, 1533, 1534 })
    $Temp = @($Ev | Where-Object { $_.Id -in 1511, 1515 })
    $Fields = @(
        New-Field 'Folder' $Path
        foreach ($G in @($Ev | Group-Object Id | Sort-Object Count -Descending | Select-Object -First 4)) { New-Field "Event $($G.Name) x$($G.Count)" "Last $($G.Group[0].TimeCreated.ToString('g')): $((("$($G.Group[0].Message)" -split '(?<=\.)\s+')[0]))" }
    )
    $Fix = 'Restart first. If it keeps happening, the profile needs repair (in the registry, under ProfileList): best done by someone experienced or IT. Your files are usually still in your own folder under C:\Users.'
    if ($Path -match '\\TEMP(\.[^\\]*)?$') {
        Add-Item 'Profile' 'Signed in with a temporary profile' 'Problem' "Windows could not load this account's own profile, so its files, desktop and settings seem gone, and changes are lost at sign-out. $Fix" $Fields
    } elseif ($Path -and -not (Test-Path -LiteralPath $Path)) {
        Add-Item 'Profile' 'Profile folder missing' 'Problem' "The folder Windows has for this account is not there. $Fix" $Fields
    } elseif ($Temp) {
        Add-Item 'Profile' "Temporary profile used $($Temp.Count) time(s) in 30 days" 'Warning' "Windows could not load an account's own profile at sign-in and used a temporary one, where files seem gone and changes are lost. $Fix" $Fields
    } elseif ($Ev) {
        Add-Item 'Profile' "$($Ev.Count) error(s) or warning(s) in 30 days" 'Note' 'From the service that loads profiles at sign-in. Slow sign-ins or settings that do not stick can come from these.' $Fields
    } else {
        Add-Item 'Profile' 'Loaded normally' 'OK' $(if ($Backup) { 'A backup entry (.bak) is left from an earlier profile problem; while sign-in works normally it can stay.' } else { '' }) $Fields
    }
}
# Every user profile stored on this computer, also those of people who signed in once (cached profiles), and when each
# was really last used. Found as Windows Profile Cleanup finds them (Additional\Windows-Profile-Cleanup, Get-ProfileList
# and Get-OrphanedFolder): keep the two alike. Not Win32_UserProfile's LastUseTime, which backups, antivirus scans and
# updates move; the newest of Windows' sign-in and sign-out record, the User Profile Service's sign-in history and a
# local account's last sign-in; failing those, an estimate. Also the orphaned folders in the profiles folder (no
# profile points to them). Sizes and removal are left to Windows Profile Cleanup.
Invoke-Check 'User profiles' {
    $ListPath = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList'
    $Now = Get-Date
    # Registry DWORD pairs (High, Low) to a date; DWORDs come back signed, so the bits are reinterpreted.
    $FromParts = {
        param($High, $Low)
        if ($null -eq $High -or $null -eq $Low) { return $null }
        $H = [uint64][BitConverter]::ToUInt32([BitConverter]::GetBytes([int32]$High), 0)
        $L = [uint64][BitConverter]::ToUInt32([BitConverter]::GetBytes([int32]$Low), 0)
        $FileTime = [int64](($H -shl 32) -bor $L)
        if ($FileTime -le 0) { return $null }
        try { [DateTime]::FromFileTime($FileTime) } catch { $null }
    }
    $LocalAccounts = @{}
    Get-CimInstance -ClassName Win32_UserAccount -Filter 'LocalAccount=True' -ErrorAction SilentlyContinue | ForEach-Object { $LocalAccounts[$_.SID] = $_.Name }
    $MachineSid = $LocalAccounts.Keys | Where-Object { $_ -like 'S-1-5-21-*' } | Select-Object -First 1 | ForEach-Object { $_ -replace '-\d+$', '' }
    $Cim = @{}
    Get-CimInstance -ClassName Win32_UserProfile -ErrorAction SilentlyContinue | ForEach-Object { $Cim[$_.SID] = $_ }
    # Sign-ins (1) and sign-outs (3) the User Profile Service logged, newest per user.
    $Logged = @{}
    Get-Events @{ LogName = 'Microsoft-Windows-User Profile Service/Operational'; Id = 1, 3 } 5000 |
        ForEach-Object { $Who = "$($_.UserId)"; if ($Who -and -not $Logged.ContainsKey($Who)) { $Logged[$Who] = $_.TimeCreated } }
    $ListKey = Get-Item -LiteralPath $ListPath -ErrorAction Stop
    $Found = New-Object System.Collections.Generic.List[object]
    foreach ($Key in @(Get-ChildItem -LiteralPath $ListPath -ErrorAction Stop)) {
        $Sid = $Key.PSChildName
        # People only: local and domain accounts (S-1-5-21) and Microsoft Entra accounts (S-1-12-1); not system
        # accounts or the "SID.bak" leftovers of broken profiles.
        if ($Sid -notmatch '^S-1-(5-21|12-1)-[\d-]+$') { continue }
        $Info = $Cim[$Sid]
        $Folder = [Environment]::ExpandEnvironmentVariables("$($Key.GetValue('ProfileImagePath'))")
        $FolderExists = [bool]($Folder -and (Test-Path -LiteralPath $Folder))
        $Leaf = if ($Folder) { Split-Path $Folder -Leaf } else { $Sid }
        $Account = try { (New-Object Security.Principal.SecurityIdentifier $Sid).Translate([Security.Principal.NTAccount]).Value } catch { $null }
        $Type = if ($Sid -like 'S-1-12-1-*') { 'Microsoft Entra' } elseif ($MachineSid -and $Sid -like "$MachineSid-*") { 'Local' } else { 'Domain' }
        $Notes = @()
        if (-not $Account) { $Notes += if ($Type -eq 'Local') { 'account deleted' } else { 'account not found' } }
        $Evidence = @()
        foreach ($Pair in @(@('LocalProfileLoadTime', 'Windows sign-in record'), @('LocalProfileUnloadTime', 'Windows sign-out record'), @('ProfileLoadTime', 'Windows sign-in record'))) {
            $When = & $FromParts $Key.GetValue("$($Pair[0])High") $Key.GetValue("$($Pair[0])Low")
            if ($When) { $Evidence += [PSCustomObject]@{ Time = $When; Source = $Pair[1] } }
        }
        if ($Logged.ContainsKey($Sid)) { $Evidence += [PSCustomObject]@{ Time = $Logged[$Sid]; Source = 'Windows sign-in history (event log)' } }
        if ($Type -eq 'Local' -and $LocalAccounts.ContainsKey($Sid)) {
            try {
                $LastLogin = ([ADSI]"WinNT://$env:COMPUTERNAME/$($LocalAccounts[$Sid]),user").Properties['LastLogin'].Value
                if ($LastLogin -is [datetime]) { $Evidence += [PSCustomObject]@{ Time = $LastLogin; Source = 'local account sign-in' } }
            } catch { }
        }
        $Best = $Evidence | Where-Object { $_.Time -le $Now.AddDays(1) } | Sort-Object Time -Descending | Select-Object -First 1
        $HiveTime = $null
        if (-not $Best -and $FolderExists) {
            # Estimates: when the user last opened a file (updates don't write there), else their settings files.
            $Recent = Join-Path $Folder 'AppData\Roaming\Microsoft\Windows\Recent'
            $Opened = @(Get-Item -LiteralPath $Recent -Force -ErrorAction SilentlyContinue) +
                @(Get-ChildItem -LiteralPath $Recent -Force -ErrorAction SilentlyContinue) +
                @(Get-ChildItem -LiteralPath (Join-Path $Recent 'AutomaticDestinations') -Force -ErrorAction SilentlyContinue) |
                Where-Object { $_ -and $_.LastWriteTime -le $Now.AddDays(1) } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($Opened) { $Best = [PSCustomObject]@{ Time = $Opened.LastWriteTime; Source = 'estimate: last file opened' } }
            else {
                $HiveTime = @('NTUSER.DAT', 'AppData\Local\Microsoft\Windows\UsrClass.dat') |
                    ForEach-Object { Get-Item -LiteralPath (Join-Path $Folder $_) -Force -ErrorAction SilentlyContinue } |
                    Where-Object { $_ } | ForEach-Object LastWriteTime | Sort-Object -Descending | Select-Object -First 1
                if ($HiveTime) { $Best = [PSCustomObject]@{ Time = $HiveTime; Source = 'estimate: user settings last saved' } }
            }
        }
        $Loaded = [bool](($Info -and $Info.Loaded) -or (Test-Path -LiteralPath "Registry::HKEY_USERS\$Sid"))
        if ($Loaded) { $Notes += 'in use now' }
        if ($Info) {
            if ($Info.Status -band 1) { $Notes += 'temporary profile' }
            if ($Info.Status -band 8) { $Notes += 'corrupt' }
            if ($Info.RoamingConfigured) { $Notes += 'roaming' }
        }
        if (-not $FolderExists) { $Notes += 'folder missing' }
        $Found.Add([PSCustomObject]@{
            UserName = if ($Account) { $Account } else { "(unknown) $Leaf" }; Type = $Type; Folder = $Folder; Sid = $Sid
            LastUsed = if ($Best) { $Best.Time } else { $null }; Source = if ($Best) { $Best.Source } else { 'unknown' }
            Notes = $Notes; HiveTime = $HiveTime; Orphan = $false
        })
    }
    # Settings files that changed within minutes of each other in 3 or more profiles were changed by Windows (usually
    # an update), not by the users: that date says nothing.
    $Hives = @($Found | Where-Object HiveTime | Sort-Object HiveTime)
    foreach ($H in $Hives) {
        $Near = @($Hives | Where-Object { [Math]::Abs(($_.HiveTime - $H.HiveTime).TotalMinutes) -le 30 })
        if ($Near.Count -ge 3) { foreach ($P in $Near) { if ($P.LastUsed) { $P.Notes = @("date unknown: all profiles' settings changed together on $($P.HiveTime.ToString('yyyy-MM-dd HH:mm')) (an update)") + @($P.Notes); $P.LastUsed = $null; $P.Source = 'unknown' } } }
    }
    # Orphaned folders: directly in the profiles folder, not a link, and not used by Windows or any profile entry
    # (also "SID.bak" entries and system accounts).
    $Root = [Environment]::ExpandEnvironmentVariables("$($ListKey.GetValue('ProfilesDirectory'))")
    if (-not $Root) { $Root = Split-Path $env:PUBLIC }
    $Root = $Root.TrimEnd('\')
    $Keep = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($Name in 'Default', 'Public', 'ProgramData') { $V = $ListKey.GetValue($Name); if ($V) { [void]$Keep.Add([Environment]::ExpandEnvironmentVariables("$V").TrimEnd('\')) } }
    foreach ($Name in 'Public', 'Default', 'Default User', 'All Users') { [void]$Keep.Add("$Root\$Name") }
    foreach ($Sub in @(Get-ChildItem -LiteralPath $ListPath -ErrorAction Stop)) { $V = $Sub.GetValue('ProfileImagePath'); if ($V) { [void]$Keep.Add([Environment]::ExpandEnvironmentVariables("$V").TrimEnd('\')) } }
    if ($env:USERPROFILE) { [void]$Keep.Add($env:USERPROFILE.TrimEnd('\')) }
    foreach ($Dir in @(Get-ChildItem -LiteralPath $Root -Directory -Force -ErrorAction SilentlyContinue)) {
        if ($Dir.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        if ($Keep.Contains($Dir.FullName.TrimEnd('\'))) { continue }
        $Last = @(@($Dir.LastWriteTime) + @(foreach ($F in 'NTUSER.DAT', 'AppData\Local\Microsoft\Windows\UsrClass.dat') { $I = Get-Item -LiteralPath (Join-Path $Dir.FullName $F) -Force -ErrorAction SilentlyContinue; if ($I) { $I.LastWriteTime } }) | Sort-Object -Descending)[0]
        $Found.Add([PSCustomObject]@{ UserName = "(orphaned folder) $($Dir.Name)"; Type = 'Orphaned folder'; Folder = $Dir.FullName; Sid = ''; LastUsed = $Last; Source = 'estimate: folder last changed'; Notes = @('no profile uses it'); HiveTime = $null; Orphan = $true })
    }
    if (-not $Found.Count) { return }
    $Old = 90
    $Sorted = @($Found | Sort-Object @{ Expression = { if ($_.LastUsed) { $_.LastUsed } else { [datetime]::MinValue } } }, UserName) # oldest (and unknown) first
    $Profiles = @($Sorted | Where-Object { -not $_.Orphan })
    $Orphans = @($Sorted | Where-Object { $_.Orphan })
    $Stale = @($Profiles | Where-Object { $_.LastUsed -and ($Now - $_.LastUsed).TotalDays -ge $Old })
    $Fields = @(foreach ($P in $Sorted) {
        $When = if ($P.LastUsed) { "last used $($P.LastUsed.ToString('yyyy-MM-dd')) ($(Format-Age $P.LastUsed))" } else { 'last use unknown' }
        $Kind = if ($P.Orphan) { '' } else { "$($P.Type) account" }
        $Line = (@($When, $Kind) + @($P.Notes) | Where-Object { $_ }) -join ', '
        New-Field $P.UserName $Line "Folder: $($P.Folder)`nHow it is known: $($P.Source)$(if ($P.Sid) { "`nSID: $($P.Sid)" })"
    })
    $Value = "$($Profiles.Count) profile$(if ($Profiles.Count -ne 1) { 's' })"
    if ($Stale) { $Value += ", $($Stale.Count) not used in $Old days" }
    if ($Orphans) { $Value += ", $($Orphans.Count) orphaned folder$(if ($Orphans.Count -ne 1) { 's' })" }
    $Level = if ($Stale -or $Orphans) { 'Note' } else { 'Info' }
    $Table = (@("User`tAccount type`tLast used`tHow it is known`tFolder`tNotes`tSID") + @($Sorted | ForEach-Object { "$($_.UserName)`t$($_.Type)`t$(if ($_.LastUsed) { $_.LastUsed.ToString('yyyy-MM-dd HH:mm') })`t$($_.Source)`t$($_.Folder)`t$(@($_.Notes) -join '; ')`t$($_.Sid)" })) -join "`n"
    $Detail = 'Every profile stored on this computer, also of people who signed in only once (cached profiles); oldest first. "Last used" comes from Windows'' sign-in records, not the date Windows shows, which backups and updates move. Hover a line for its folder. Old profiles take up space: Windows Profile Cleanup (in Additional on the Windows Fix-Up GitHub page) shows their sizes and removes the ones you choose.'
    Add-Item 'User profiles' $Value $Level $Detail $Fields -Table $Table
}
Invoke-Check 'Local groups' {
    $Computer = [ADSI]"WinNT://$env:COMPUTERNAME,computer"
    $Children = @($Computer.Children)
    # A member's name: local accounts without the computer's name in front, built-in ones without NT AUTHORITY\ or BUILTIN\.
    $Local = "$env:COMPUTERNAME\"
    function Get-MemberName($Member) {
        $Bytes = $Member.GetType().InvokeMember('objectSid', 'GetProperty', $null, $Member, $null)
        $Sid = New-Object Security.Principal.SecurityIdentifier ([byte[]]$Bytes, 0)
        try { $Name = $Sid.Translate([Security.Principal.NTAccount]).Value } catch { $Name = $null }
        if (-not $Name) {
            if ($Sid.Value -like 'S-1-12-1-*') { return "Microsoft Entra ID account or group ($($Sid.Value))" }
            return "Unknown account ($($Sid.Value)), probably deleted"
        }
        if ($Name.StartsWith($Local, [StringComparison]::OrdinalIgnoreCase)) { return $Name.Substring($Local.Length) }
        return ($Name -replace '^(NT AUTHORITY|BUILTIN)\\', '')
    }
    $Groups = @($Children | Where-Object { $_.SchemaClassName -eq 'Group' } | ForEach-Object {
        $G = $_
        [PSCustomObject]@{
            Name = [string]$G.Properties['Name'][0]
            Sid = (New-Object Security.Principal.SecurityIdentifier ([byte[]]$G.Properties['objectSid'][0], 0)).Value
            Description = [string]$G.Properties['Description'][0]
            Members = @(@($G.psbase.Invoke('Members')) | ForEach-Object { try { Get-MemberName $_ } catch { } } | Where-Object { $_ })
        }
    })
    # Administrators by its SID, S-1-5-32-544: the group has another name in other languages.
    $AdminGroup = $Groups | Where-Object Sid -eq 'S-1-5-32-544' | Select-Object -First 1
    $Admins = if ($AdminGroup) { @($AdminGroup.Members) } else { @() }

    # Local user accounts. Built-in accounts that are turned off (as they normally are) share one line.
    $Off = New-Object System.Collections.Generic.List[string]
    foreach ($U in @($Children | Where-Object { $_.SchemaClassName -eq 'User' })) {
        $Name = [string]$U.Properties['Name'][0]
        $Rid = [int](((New-Object Security.Principal.SecurityIdentifier ([byte[]]$U.Properties['objectSid'][0], 0)).Value -split '-')[-1])
        $Disabled = ([int]$U.Properties['UserFlags'][0] -band 2) -ne 0
        $Full = [string]$U.Properties['FullName'][0]
        $Kind = if ($Admins -contains $Name) { 'Administrator' } else { 'Standard user' }
        if ($Disabled -and $Rid -lt 1000) { $Off.Add($Name); continue }
        $Detail = @()
        $Level = 'Info'
        if ($Rid -eq 500 -and -not $Disabled) { $Level = 'Note'; $Detail += 'The built-in Administrator account is turned on. It is normally off: it is never asked for permission, so anything run with it can change everything.' }
        if ($Rid -eq 501 -and -not $Disabled) { $Level = 'Warning'; $Detail += 'The Guest account is turned on: anyone can sign in without a password.' }
        Add-Item "User $Name" "$Kind$(if ($Disabled) { ', turned off' })" $Level ($Detail -join ' ') -Fields @((New-Field 'Account name' $Name), (New-Field 'Full name' $Full))
    }
    if ($Off.Count) { Add-Item 'Built-in accounts' "Turned off: $($Off -join ', ')" 'OK' 'Windows creates these and keeps them off.' }

    # Groups with members, Administrators first. Who is in Administrators can change everything on the computer.
    $Empty = New-Object System.Collections.Generic.List[string]
    foreach ($G in @($Groups | Sort-Object { if ($_.Sid -eq 'S-1-5-32-544') { 0 } else { 1 } }, Name)) {
        if (-not $G.Members) { $Empty.Add($G.Name); continue }
        $Detail = $G.Description
        if ($G.Sid -eq 'S-1-5-32-544') { $Detail = "These accounts can change anything on this computer, and approve the permission prompt. $Detail" }
        Add-Item "Group $($G.Name)" "$($G.Members.Count) member$(if ($G.Members.Count -ne 1) { 's' })" 'Info' $Detail -Fields @($G.Members | ForEach-Object { New-Field '' $_ })
    }
    if ($Empty.Count) { Add-Item 'Groups with no members' ($Empty -join ', ') 'Info' }
}
# Local accounts' passwords: when each was last changed, whether it ever expires, and accounts that need none. An
# administrator's password unchanged for years, or not needed at all, is worth changing. Accounts that sign in with a
# Microsoft account have their password changed online. Whether a password is empty cannot be read.
Invoke-Check 'Local account passwords' {
    if (-not (Get-Command Get-LocalUser -ErrorAction SilentlyContinue)) { return }
    $Users = @(Get-LocalUser -ErrorAction Stop | Where-Object Enabled)
    if (-not $Users) { return }
    $AdminSids = @(Get-GroupMembers 'S-1-5-32-544' | ForEach-Object Sid)
    $Stale = New-Object System.Collections.Generic.List[string]
    $Fields = @(foreach ($U in $Users | Sort-Object Name) {
        $Admin = $AdminSids -contains "$($U.SID)"
        $Parts = @(if ($Admin) { 'administrator' } else { 'standard user' })
        if ("$($U.PrincipalSource)" -eq 'MicrosoftAccount') {
            $Parts += 'signs in with a Microsoft account (its password is changed at account.microsoft.com)'
        } else {
            if ($U.PasswordLastSet) {
                $Parts += "password changed $($U.PasswordLastSet.ToString('yyyy-MM-dd')) ($(Format-Age $U.PasswordLastSet))"
                if ($Admin -and $U.PasswordLastSet -lt (Get-Date).AddYears(-3)) { $Stale.Add($U.Name) }
            } else { $Parts += 'password never set' }
            if (-not $U.PasswordRequired) { $Parts += 'no password required'; if ($Admin) { $Stale.Add($U.Name) } }
            $Parts += if ($U.PasswordExpires) { "expires $($U.PasswordExpires.ToString('yyyy-MM-dd'))" } else { 'never expires' }
        }
        if ($U.LastLogon) { $Parts += "last signed in $($U.LastLogon.ToString('yyyy-MM-dd'))" }
        New-Field $U.Name ($Parts -join ', ')
    })
    $Stale = @($Stale | Select-Object -Unique)
    if ($Stale) {
        Add-Item 'Local account passwords' "$($Users.Count) account$(if ($Users.Count -ne 1) { 's' }), $($Stale.Count) administrator password(s) to change" 'Note' "Administrator accounts can change everything on the computer, so their passwords matter most: $($Stale -join ', ') has a password unchanged for over 3 years, or needs none. Change it with Ctrl+Alt+Del > Change a password while signed in to it, or Computer Management > Local Users and Groups." $Fields
    } else {
        Add-Item 'Local account passwords' "$($Users.Count) account$(if ($Users.Count -ne 1) { 's' })" 'Info' '' $Fields
    }
}

$Queue.Enqueue(@{ Kind = 'Done' })
'@

$DetailLook = [ordered]@{
    Problem = @{ Glyph = [char]0xE783; Color = '#B42318'; Mark = 'x' }
    Warning = @{ Glyph = [char]0xE7BA; Color = '#B54708'; Mark = '!' }
    Note    = @{ Glyph = [char]0xE946; Color = '#0067C0'; Mark = 'i' }
    OK      = @{ Glyph = [char]0xE73E; Color = '#107C10'; Mark = '+' }
    Info    = @{ Glyph = [char]0xE946; Color = '#8A9099'; Mark = '-' }
}

# --- "What it does by default" window ---
# What each default step does and why, matched to the step's description. Get-PlannedSteps reads the steps from the
# repairs below, so the window always lists what really runs; a new default step without an entry here still shows up.
$DefaultStepInfo = @(
    @{ Match = '^Checking for a pending restart'; What = 'Sees whether Windows is waiting to restart to finish an update or an installation.'
       Why = 'Repairs and updates often fail, or report misleading results, until that restart has happened, so it warns you first.' }
    @{ Match = '^Creating a System Restore point'; What = 'Makes a restore point before anything changes. If System Protection is off, it turns it on for the Windows drive (using up to 5% of it) when there is room.'
       Why = 'If a repair, or an update that was waiting, makes things worse, System Restore can put Windows back the way it was. Your files are not affected either way.' }
    @{ Match = '^Checking and repairing the WMI'; What = 'Checks WMI, the database Windows and many programs use to read information about the computer, and rebuilds it if it is damaged.'
       Why = 'A damaged WMI breaks pages in Settings, device information, updates and management tools, and several later steps rely on it.' }
    @{ Match = '^Saving a system inventory'; What = 'Writes the computer model, Windows version, running programs and startup items to the log file.'
       Why = 'If something is still wrong afterwards, the log shows whoever is helping you what the computer looked like before the repairs.' }
    @{ Match = '^Re-enabling core Windows services'; What = 'Turns back on the Windows services needed for updates, the Microsoft Store, networking, sound, printing and the firewall, if they have been disabled, using Windows'' own default settings.'
       Why = '"Speed-up" tools and some malware switch these off, which quietly breaks updates, the Store and more.' }
    @{ Match = '^Synchronizing the system clock'; What = 'Sets the clock from the internet time server.'
       Why = 'A wrong clock breaks secure connections, so Windows Update, the Store and websites fail with certificate errors.' }
    @{ Match = '^Clearing the DNS cache'; What = 'Clears the list of website addresses Windows has remembered.'
       Why = 'Old or wrong entries make websites fail to load ("this site can''t be reached") even when the internet works.' }
    @{ Match = '^Checking if we can connect to Microsoft'; What = 'Tests the internet connection to Microsoft.'
       Why = 'Several repairs download files from Microsoft. If it cannot connect, it says so, so that a later failure makes sense.' }
    @{ Match = '^Checking drive health'; What = 'Reads the drives'' own health reports (SMART), wear and error counts.'
       Why = 'A failing drive causes crashes, damaged files and slowness that no repair can fix, so it is better to know first.' }
    @{ Match = '^Checking free space'; What = 'Checks the free space on the Windows drive, and clears old temporary files if there is less than 10 GB.'
       Why = 'DISM and Windows Update need room to work and fail with confusing errors when the drive is nearly full.' }
    @{ Match = '^Checking the Windows Recovery Environment'; What = 'Checks that the Windows Recovery Environment is turned on, and turns it on if it is not.'
       Why = '"Reset this PC", startup repair and some updates need it, and they fail with unclear errors when it is off.' }
    @{ Match = '^Rebuilding the recovery partition'; What = 'Creates a recovery partition at the very end of the disk if the recovery environment has none, and moves the recovery environment onto it. The space comes from free space at the end of the disk, or from the end of the last partition there.'
       Why = 'Without one, the recovery environment sits on the Windows drive or is missing, and "Reset this PC", startup repair and recovery updates can fail.' }
    @{ Match = '^Disabling background services by common computer brands'; What = 'Finds the services of HP, Dell, ASUS, Lenovo and Acer (by name, or by who made the program) and disables the background extras among them: telemetry, support and diagnostic agents and app-delivery helpers. Services that run hardware, and any it does not recognize, are left on.'
       Why = 'These extras start with Windows and run all the time, and they do nothing for the hardware. It runs after the app, Windows and Winget updates, which can turn them back on.' }
    @{ Match = '^Checking Microsoft Defender'; What = 'Checks that an antivirus is on (and that only one is), turns Defender''s real-time protection back on if it was switched off, and updates its definitions.'
       Why = 'Out-of-date or switched-off protection leaves the computer open to malware, and two antivirus programs at once slow it down and fight each other.' }
    @{ Match = '^Checking the page file'; What = 'Checks the page file, the space on the drive Windows uses when memory is full, and lets Windows manage it again if it was turned off.'
       Why = '"Speed-up" guides often say to turn it off, which makes programs crash and Windows blue-screen when memory runs low.' }
    @{ Match = '^Checking for a leftover Windows Update server'; What = 'Looks for a setting that sends Windows Update to a company''s own update server. If the computer is not managed by an organization and that server cannot be reached, it removes the setting.'
       Why = 'Leftovers from a former work computer or a tweaking tool make Windows Update ask a server that no longer exists, so updates never arrive.' }
    @{ Match = '^Scanning and repairing system files with SFC'; What = 'System File Checker compares Windows'' own files with known-good copies and replaces any that are damaged.'
       Why = 'Damaged system files cause crashes, error messages and features that stop working.' }
    @{ Match = '^Cleaning up the component store'; What = 'Removes old, replaced update files from the component store (WinSxS), where Windows keeps its spare copies.'
       Why = 'It frees space and leaves a smaller store for the repair that follows. Updates that are already installed can no longer be uninstalled afterwards.' }
    @{ Match = '^Checking system image health'; What = 'A quick check of whether Windows has already recorded damage to its own image.'
       Why = 'A fast first look before the slower scan.' }
    @{ Match = '^Scanning for component store corruption'; What = 'Scans the whole component store, the source SFC copies good files from, for damage.'
       Why = 'If that source is damaged, SFC cannot repair files properly.' }
    @{ Match = '^Repairing the system image'; What = 'Repairs the component store, downloading good copies from Windows Update where needed.'
       Why = 'This fixes the problems SFC cannot fix on its own.' }
    @{ Match = '^Running SFC again'; What = 'Runs System File Checker a second time, now that its source has been repaired.'
       Why = 'Files it could not fix the first time can usually be fixed now.' }
    @{ Match = '^Running fixes on the Print Spooler'; What = 'Stops the print service, deletes print jobs that are stuck, and starts it again.'
       Why = 'One stuck print job blocks everything printed after it.' }
    @{ Match = '^Clearing the Microsoft Store cache'; What = 'Clears the Microsoft Store''s cache (the same as running wsreset).'
       Why = 'A damaged cache stops Store apps from downloading, updating or opening.' }
    @{ Match = '^Invoking Windows Store app updates'; What = 'Asks the Microsoft Store to check for app updates.'
       Why = 'Built-in apps such as Photos, Calculator and the Store itself get their fixes through the Store.' }
    @{ Match = '^Re-registering all Windows AppX packages'; What = 'Registers the built-in apps again (Start menu, Settings, Photos and the rest) for every user.'
       Why = 'It fixes apps and parts of the Start menu that will not open, or have gone missing, after an update or a profile problem.' }
    @{ Match = '^Finishing .NET Framework optimization'; What = 'Compiles the .NET Framework parts that updates leave waiting (ngen executeQueuedItems).'
       Why = 'Until that is done, programs built on .NET start slowly, and the "Native Image Generator" keeps the processor busy in the background.' }
    @{ Match = '^Checking whether the Windows drive needs a disk check'; What = 'Checks whether Windows has found damage to the file system on the Windows drive, and if so schedules a disk check (CHKDSK) for the next restart.'
       Why = 'That kind of damage can only be repaired while Windows is not running. The check is only scheduled when it is needed, because it can take a long time.' }
    @{ Match = '^Rebuilding the Windows Search index'; What = 'Has Windows Search remove its index and build a new one, the same way Windows resets it.'
       Why = 'A damaged index makes searching from the Start menu and File Explorer slow, incomplete or broken. It rebuilds in the background over the next few hours.' }
    @{ Match = '^Looking for recent crashes'; What = 'Looks at recent blue screens, programs that crashed and devices with problems.'
       Why = 'These usually need a different fix (a driver update, or a failing device), so they are listed in the summary at the end.' }
)

function New-StepText([string]$Text, [string]$Color, [double]$Top) {
    $Block = New-Object System.Windows.Controls.TextBlock
    $Block.Text = $Text; $Block.TextWrapping = 'Wrap'; $Block.Foreground = New-Brush $Color
    $Block.Margin = New-Object System.Windows.Thickness(0, $Top, 0, 0)
    return $Block
}

function Show-DefaultSteps {
    [xml]$StepsXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up - What it does by default" Width="760" Height="720" MinWidth="520" MinHeight="400"
        WindowStartupLocation="CenterOwner" Background="#F1F4F8"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">
  <Grid Margin="18,16,18,16">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>
    <Border Grid.Row="0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="18,14">
      <StackPanel>
        <TextBlock Text="What it does by default" FontFamily="{StaticResource HeadingFont}" FontSize="18" FontWeight="SemiBold"/>
        <TextBlock x:Name="StepsIntro" Foreground="#4B5563" Margin="0,4,0,0" TextWrapping="Wrap"/>
      </StackPanel>
    </Border>
    <Border Grid.Row="1" Margin="0,12,0,0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="4,6,0,6">
      <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
        <StackPanel x:Name="StepsList" Margin="14,4,18,4"/>
      </ScrollViewer>
    </Border>
    <DockPanel Grid.Row="2" Margin="0,14,0,0" LastChildFill="False">
      <TextBlock DockPanel.Dock="Left" VerticalAlignment="Center" Foreground="#6B7280" FontSize="12" TextWrapping="Wrap" MaxWidth="460"
                 Text="The optional fixes you switch on run in between these steps. Every step is written to the log file."/>
      <Button x:Name="StepsClose" DockPanel.Dock="Right" Content="Close" IsCancel="True" IsDefault="True"/>
    </DockPanel>
  </Grid>
</Window>
'@
    $StepsWindow = New-ThemedWindow $StepsXaml
    $StepsWindow.Owner = $Window
    $StepsWindow.Icon = $Window.Icon
    $Steps = @(Get-PlannedSteps @('Unattended', 'SkipInteractive'))
    $StepsWindow.FindName('StepsIntro').Text = "Every run does these $($Steps.Count) checks and repairs, in this order, and lists what it found at the end. None of them remove your documents, photos or programs. Scanning and repairing system files (SFC and DISM) takes most of the time."
    $List = $StepsWindow.FindName('StepsList')
    $Number = 0
    foreach ($Step in $Steps) {
        $Number++
        if ($Number -gt 1) {
            $Line = New-Object System.Windows.Controls.Border
            $Line.Height = 1; $Line.Background = New-Brush '#EEF0F3'
            [void]$List.Children.Add($Line)
        }
        $Row = New-Object System.Windows.Controls.DockPanel
        $Row.Margin = New-Object System.Windows.Thickness(0, 10, 0, 10)
        $Badge = New-Object System.Windows.Controls.Border
        $Badge.Width = 26; $Badge.Height = 26; $Badge.CornerRadius = New-Object System.Windows.CornerRadius(13)
        $Badge.Background = New-Brush '#E8F1FB'; $Badge.VerticalAlignment = 'Top'; $Badge.Margin = New-Object System.Windows.Thickness(0, 0, 12, 0)
        $BadgeText = New-Object System.Windows.Controls.TextBlock
        $BadgeText.Text = "$Number"; $BadgeText.FontSize = 12; $BadgeText.FontWeight = 'SemiBold'; $BadgeText.Foreground = New-Brush '#0067C0'
        $BadgeText.HorizontalAlignment = 'Center'; $BadgeText.VerticalAlignment = 'Center'
        $Badge.Child = $BadgeText
        [System.Windows.Controls.DockPanel]::SetDock($Badge, 'Left')
        [void]$Row.Children.Add($Badge)
        $Text = New-Object System.Windows.Controls.StackPanel
        $Title = New-StepText $Step.Text '#111827' 3
        $Title.FontWeight = 'SemiBold'
        [void]$Text.Children.Add($Title)
        $Info = $DefaultStepInfo | Where-Object { $Step.Text -match $_.Match } | Select-Object -First 1
        if ($Info) {
            [void]$Text.Children.Add((New-StepText $Info.What '#374151' 3))
            $Why = New-StepText '' '#4B5563' 3
            $WhyLabel = New-Object System.Windows.Documents.Run('Why: ')
            $WhyLabel.FontWeight = 'SemiBold'
            $Why.Inlines.Add($WhyLabel)
            $Why.Inlines.Add((New-Object System.Windows.Documents.Run($Info.Why)))
            [void]$Text.Children.Add($Why)
        }
        [void]$Row.Children.Add($Text)
        [void]$List.Children.Add($Row)
    }
    $StepsWindow.FindName('StepsClose').Add_Click({ param($ClickSender, $E) [System.Windows.Window]::GetWindow($ClickSender).Close() })
    [void]$StepsWindow.ShowDialog()
}

# --- "Choose steps" window: run single steps, or a few, instead of the whole repair ---
# Every step there is, in the order the repairs run them: the default ones, then each optional fix's own steps
# (the steps that switch adds), marked with the fix they belong to. -OnlySteps runs them by line number.
function Get-StepCatalog {
    $Base = @(Get-PlannedSteps @('Unattended', 'SkipInteractive'))
    $Catalog = @($Base | ForEach-Object { [PSCustomObject]@{ Step = $_; Option = $null } })
    $Seen = @{}
    foreach ($Step in $Base) { $Seen[$Step.Line] = $true }
    foreach ($Opt in @($Options | Where-Object { $_.Available })) {
        foreach ($Step in @(Get-PlannedSteps @($Opt.Name, 'Unattended', 'SkipInteractive'))) {
            if ($Seen.ContainsKey($Step.Line)) { continue }
            $Seen[$Step.Line] = $true
            $Catalog += [PSCustomObject]@{ Step = $Step; Option = $Opt }
        }
    }
    return @($Catalog | Sort-Object { $_.Step.Line })
}

# Steps that cannot do their job without another one first: clearing a browser's files needs the browser closed.
$StepNeeds = @(
    @{ Match = '^Clearing browser'; Needs = '^Closing web browsers' }
)

function Show-StepPicker {
    [xml]$PickXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up - Choose steps" Width="820" Height="760" MinWidth="560" MinHeight="420"
        WindowStartupLocation="CenterOwner" Background="#F1F4F8"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">
  <Grid Margin="18,16,18,16">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>
    <Border Grid.Row="0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="18,14">
      <StackPanel>
        <DockPanel>
          <TextBox x:Name="PickSearch" DockPanel.Dock="Right" Style="{StaticResource SearchBox}" Tag="Find a step" Width="230"
                   VerticalAlignment="Center" ToolTip="Type part of a step's name or what it does (Esc clears)"/>
          <TextBlock Text="Choose steps" FontFamily="{StaticResource HeadingFont}" FontSize="18" FontWeight="SemiBold" VerticalAlignment="Center"/>
        </DockPanel>
        <TextBlock x:Name="PickIntro" Foreground="#4B5563" Margin="0,4,0,0" TextWrapping="Wrap"/>
      </StackPanel>
    </Border>
    <Border Grid.Row="1" Margin="0,12,0,0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="4,6,0,6">
      <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
        <StackPanel x:Name="PickList" Margin="8,4,14,4"/>
      </ScrollViewer>
    </Border>
    <DockPanel Grid.Row="2" Margin="0,14,0,0" LastChildFill="False">
      <Button x:Name="PickNone" DockPanel.Dock="Left" Content="Clear" Padding="12,5" MinWidth="0" Margin="0,0,10,0"/>
      <TextBlock x:Name="PickCount" DockPanel.Dock="Left" VerticalAlignment="Center" Foreground="#6B7280" FontSize="12"/>
      <Button x:Name="PickClose" DockPanel.Dock="Right" Content="Close" IsCancel="True" Margin="8,0,0,0"/>
      <Button x:Name="PickRun" DockPanel.Dock="Right" Content="Run selected" Style="{StaticResource Primary}" IsEnabled="False"/>
    </DockPanel>
  </Grid>
</Window>
'@
    $PickWindow = New-ThemedWindow $PickXaml
    $PickWindow.Owner = $Window
    $PickWindow.Icon = $Window.Icon
    $Catalog = @(Get-StepCatalog)
    $PickWindow.FindName('PickIntro').Text = "All $($Catalog.Count) steps, in the order they run. Run one with its Run button, or switch on a few and run them together with Run selected: they run in this order, and the summary at the end lists what they found. Steps that belong to an optional fix say which one. Type in the box to find a step."
    $List = $PickWindow.FindName('PickList')
    $State = @{ Boxes = @(); Window = $PickWindow; Chosen = $null; Count = $PickWindow.FindName('PickCount'); Run = $PickWindow.FindName('PickRun') }
    $Update = {
        $On = @($State.Boxes | Where-Object { $_.IsChecked }).Count
        $State.Count.Text = if ($On) { "$On of $($State.Boxes.Count) chosen" } else { 'None chosen' }
        $State.Run.IsEnabled = $On -gt 0
        $State.Run.Content = if ($On -gt 1) { "Run $On steps" } else { 'Run selected' }
    }.GetNewClosure()

    $Number = 0
    foreach ($Entry in $Catalog) {
        $Number++
        $Step = $Entry.Step
        $Text = New-Object System.Windows.Controls.StackPanel
        $Title = New-StepText "$Number. $($Step.Text)" '#111827' 0
        $Title.FontWeight = 'SemiBold'
        [void]$Text.Children.Add($Title)
        if ($Entry.Option) {
            $Tag = New-StepText "Optional fix: $($Entry.Option.Label)" '#0067C0' 2
            $Tag.FontSize = 12
            [void]$Text.Children.Add($Tag)
        }
        $Info = $DefaultStepInfo | Where-Object { $Step.Text -match $_.Match } | Select-Object -First 1
        if ($Info) {
            [void]$Text.Children.Add((New-StepText $Info.What '#374151' 3))
            $Why = New-StepText '' '#4B5563' 3
            $WhyLabel = New-Object System.Windows.Documents.Run('Why: ')
            $WhyLabel.FontWeight = 'SemiBold'
            $Why.Inlines.Add($WhyLabel)
            $Why.Inlines.Add((New-Object System.Windows.Documents.Run($Info.Why)))
            [void]$Text.Children.Add($Why)
        } elseif ($Entry.Option) {
            [void]$Text.Children.Add((New-StepText $Entry.Option.Detail '#374151' 3))
        }
        if ($Entry.Option.Caution) {
            $Caution = New-StepText "Caution: $($Entry.Option.Caution)" '#B54708' 3
            $Caution.FontSize = 12
            [void]$Text.Children.Add($Caution)
        }

        $Row = New-Object System.Windows.Controls.DockPanel
        $Row.Margin = New-Object System.Windows.Thickness(0, 1, 0, 1)
        $Row.Tag = "$($Step.Text) $($Info.What) $($Info.Why) $($Entry.Option.Label) $($Entry.Option.Detail) $($Entry.Option.Name)"
        $RunOne = New-Object System.Windows.Controls.Button
        $RunOne.Content = 'Run'
        $RunOne.MinWidth = 0
        $RunOne.Padding = New-Object System.Windows.Thickness(14, 4, 14, 4)
        $RunOne.Margin = New-Object System.Windows.Thickness(8, 8, 0, 0)
        $RunOne.VerticalAlignment = 'Top'
        $RunOne.Tag = $Entry
        $RunOne.ToolTip = "Run only this step now"
        $RunOne.Add_Click({ param($ClickSender, $E) $State.Chosen = @($ClickSender.Tag); $State.Window.Close() }.GetNewClosure())
        [System.Windows.Controls.DockPanel]::SetDock($RunOne, 'Right')
        [void]$Row.Children.Add($RunOne)
        $Box = New-Object System.Windows.Controls.CheckBox
        $Box.Style = $PickWindow.FindResource('Toggle')
        $Box.Content = $Text
        $Box.Tag = $Entry
        $Box.Add_Click($Update)
        [void]$Row.Children.Add($Box)
        $State.Boxes += $Box
        [void]$List.Children.Add($Row)
    }
    $NoMatch = New-StepText '' '#6B7280' 0
    $NoMatch.Margin = New-Object System.Windows.Thickness(6, 14, 0, 14)
    $NoMatch.Visibility = 'Collapsed'
    [void]$List.Children.Add($NoMatch)
    $Search = $PickWindow.FindName('PickSearch')
    $IsMatch = ${function:Test-SearchMatch} # (the closure below cannot see the script's functions)
    $Search.Add_TextChanged({
        param($S, $E)
        $Shown = 0
        foreach ($Row in @($List.Children)) {
            if ($Row -eq $NoMatch) { continue }
            $Match = & $IsMatch $Row.Tag $S.Text
            $Row.Visibility = if ($Match) { 'Visible' } else { 'Collapsed' }
            if ($Match) { $Shown++ }
        }
        $NoMatch.Text = "No step matches `"$($S.Text.Trim())`"."
        $NoMatch.Visibility = if ($Shown) { 'Collapsed' } else { 'Visible' }
    }.GetNewClosure())
    $Search.Add_PreviewKeyDown({ param($S, $E) if ($E.Key -eq 'Escape' -and $S.Text) { $S.Text = ''; $E.Handled = $true } })
    $PickWindow.Add_ContentRendered({ $Search.Focus() }.GetNewClosure())
    $PickWindow.FindName('PickNone').Add_Click({ foreach ($B in $State.Boxes) { $B.IsChecked = $false }; & $Update }.GetNewClosure())
    $State.Run.Add_Click({ $State.Chosen = @($State.Boxes | Where-Object { $_.IsChecked } | ForEach-Object { $_.Tag }); $State.Window.Close() }.GetNewClosure())
    $PickWindow.FindName('PickClose').Add_Click({ $State.Window.Close() }.GetNewClosure())
    & $Update
    [void]$PickWindow.ShowDialog()
    if (-not $State.Chosen) { return }

    # Add what the chosen steps need, then put them in the order they run.
    $Chosen = [System.Collections.ArrayList]@($State.Chosen)
    foreach ($Rule in $StepNeeds) {
        if (@($Chosen | Where-Object { $_.Step.Text -match $Rule.Match }).Count -and -not @($Chosen | Where-Object { $_.Step.Text -match $Rule.Needs }).Count) {
            $Needed = $Catalog | Where-Object { $_.Step.Text -match $Rule.Needs } | Select-Object -First 1
            if ($Needed) { [void]$Chosen.Add($Needed) }
        }
    }
    Start-FixUp -Picked @($Chosen | Sort-Object { $_.Step.Line })
}

# --- "Previous runs" window: earlier runs, read from their log files ---
function Get-RunLogs {
    return @(Get-ChildItem -LiteralPath $ScriptRoot -Filter 'Windows-Fix-Up_*.log' -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 50)
}

# What a log says about its run: when, how long, which version and options, whether it finished, and its findings.
function Read-RunLog([IO.FileInfo]$Log) {
    $Run = [PSCustomObject]@{ File = $Log.FullName; Start = $null; End = $null; Version = ''; Engine = ''; Options = @(); AllOptions = $false; Completed = $false; Findings = @() }
    if ($Log.Name -match '_(\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2})\.log$') {
        $Run.Start = [datetime]::ParseExact($Matches[1], 'yyyy-MM-dd_HH-mm-ss', [Globalization.CultureInfo]::InvariantCulture)
    }
    $Patterns = '^Start time: \d{14}', '^End time: \d{14}', '^Windows Fix-Up \d{4}\.', '^PSVersion: ', '^Options: ', '^All optional fixes are switched on', '^\[Summary\] ', 'Windows Fix Up completed!'
    $Findings = New-Object System.Collections.Generic.List[object]
    foreach ($Hit in @(Select-String -LiteralPath $Log.FullName -Pattern $Patterns -ErrorAction SilentlyContinue)) {
        $Line = $Hit.Line.Trim()
        if ($Line -match '^Start time: (\d{14})' -and -not $Run.Start) { $Run.Start = [datetime]::ParseExact($Matches[1], 'yyyyMMddHHmmss', $null) }
        elseif ($Line -match '^End time: (\d{14})') { $Run.End = [datetime]::ParseExact($Matches[1], 'yyyyMMddHHmmss', $null) }
        elseif ($Line -match '^Windows Fix-Up (\d{4}\.\S+)$') { $Run.Version = $Matches[1] }
        elseif ($Line -match '^PSVersion: (\d+\.\d+)' -and -not $Run.Engine) { $Run.Engine = "PowerShell $($Matches[1])" }
        elseif ($Line -match '^Options: (.+)$') {
            $Run.Options = @($Matches[1] -split '\s+' | ForEach-Object { $_.TrimStart('-') } | Where-Object { $OptionInfo.ContainsKey($_) } | ForEach-Object { $OptionInfo[$_].Label })
            if ($Matches[1] -match '-OnlySteps\b') { $Run.Options += 'Chosen steps only' }
        }
        elseif ($Line -match '^All optional fixes are switched on') { $Run.AllOptions = $true }
        elseif ($Line -match $SummaryPattern) { $Findings.Add([PSCustomObject]@{ Level = $Matches[1]; Text = $Matches[2] }) }
        elseif ($Line -match 'Windows Fix Up completed!') { $Run.Completed = $true }
    }
    $Run.Findings = $Findings.ToArray()
    return $Run
}

function Format-RunLength($Run) {
    if (-not $Run.Start -or -not $Run.End) { return '' }
    $Minutes = [int][Math]::Round(($Run.End - $Run.Start).TotalMinutes)
    if ($Minutes -lt 1) { return 'under a minute' }
    if ($Minutes -lt 60) { return "$Minutes min" }
    return '{0} h {1} min' -f [int][Math]::Floor($Minutes / 60), ($Minutes % 60)
}

# One finding: icon and text, as on the finished screen.
# Places in Windows that the findings and System details mention, so a link can open them instead of the reader having
# to find them. Any text that mentions one (spelled as here, case-sensitive) gets an "Open ..." link under it (see
# Add-OpenLinks). Checked in order, and
# each place is linked once; put the more specific pattern first.
$OpenTargets = @(
    @{ Pattern = 'reliability history|Reliability Monitor'; Label = 'Open Reliability Monitor'; Target = 'perfmon.exe'; Arguments = '/rel' }
    @{ Pattern = 'BitLocker Drive Encryption'; Label = 'Open BitLocker settings'; Target = 'control.exe'; Arguments = '/name Microsoft.BitLockerDriveEncryption' }
    @{ Pattern = 'Device encryption'; Label = 'Open Device encryption'; Target = 'ms-settings:deviceencryption' }
    @{ Pattern = 'System Protection'; Label = 'Open System Protection'; Target = 'SystemPropertiesProtection.exe' }
    @{ Pattern = '"Create a restore point"'; Label = 'Open System Restore'; Target = 'rstrui.exe' }
    @{ Pattern = 'User Account Control|Control Panel > User Accounts'; Label = 'Open User Account Control settings'; Target = 'UserAccountControlSettings.exe' }
    @{ Pattern = 'Device Manager'; Label = 'Open Device Manager'; Target = 'devmgmt.msc' }
    @{ Pattern = 'Network & internet > Proxy'; Label = 'Open proxy settings'; Target = 'ms-settings:network-proxy' }
    @{ Pattern = 'Advanced system settings'; Label = 'Open Performance Options'; Target = 'SystemPropertiesPerformance.exe' }
    @{ Pattern = 'Time & language > Date & time'; Label = 'Open date and time settings'; Target = 'ms-settings:dateandtime' }
    @{ Pattern = 'Windows Update > Update history'; Label = 'Open update history'; Target = 'ms-settings:windowsupdate-history' }
    @{ Pattern = 'Settings > Windows Update'; Label = 'Open Windows Update'; Target = 'ms-settings:windowsupdate' }
    @{ Pattern = 'Firewall & network protection'; Label = 'Open firewall settings'; Target = 'windowsdefender://network' }
    @{ Pattern = 'Virus & threat protection|Defender in Windows Security'; Label = 'Open Virus & threat protection'; Target = 'windowsdefender://threat' }
    @{ Pattern = 'Task Manager'; Label = 'Open Task Manager'; Target = 'taskmgr.exe' }
    @{ Pattern = 'Resource Monitor'; Label = 'Open Resource Monitor'; Target = 'resmon.exe' }
    @{ Pattern = 'Power Options'; Label = 'Open Power Options'; Target = 'control.exe'; Arguments = '/name Microsoft.PowerOptions' }
    @{ Pattern = 'Power & battery'; Label = 'Open Power & battery settings'; Target = 'ms-settings:powersleep' }
    @{ Pattern = 'Printers & scanners'; Label = 'Open Printers & scanners'; Target = 'ms-settings:printers' }
    @{ Pattern = 'Core isolation'; Label = 'Open Core isolation'; Target = 'windowsdefender://coreisolation' }
    @{ Pattern = 'Sign-in options'; Label = 'Open Sign-in options'; Target = 'ms-settings:signinoptions' }
    @{ Pattern = 'Settings > System > Remote Desktop'; Label = 'Open Remote Desktop settings'; Target = 'ms-settings:remotedesktop' }
    @{ Pattern = 'Windows Memory Diagnostic'; Label = 'Open Windows Memory Diagnostic'; Target = 'mdsched.exe' }
    @{ Pattern = 'account\.microsoft\.com/devices/recoverykey'; Label = 'Open your recovery keys online'; Target = 'https://account.microsoft.com/devices/recoverykey' }
)

# Opens one of $OpenTargets. Settings pages, Windows Security and web pages go through Explorer, so they open as the
# signed-in user (a browser started from this administrator window would run as administrator too).
function Open-Target($Entry) {
    try {
        if ($Entry.Target -match '^[a-z-]+:') { Start-Process -FilePath (Join-Path $env:windir 'explorer.exe') -ArgumentList "`"$($Entry.Target)`"" }
        elseif ($Entry.Arguments) { Start-Process -FilePath $Entry.Target -ArgumentList $Entry.Arguments }
        else { Start-Process -FilePath $Entry.Target }
    } catch {
        Show-Message $_.Exception.Message -Icon Warning -Title 'Could not open it' | Out-Null
    }
}

# Adds a line of "Open ..." links to a panel for the places the text mentions. Nothing is added if it mentions none.
function Add-OpenLinks($Panel, [string]$Text) {
    $Found = @($OpenTargets | Where-Object { $Text -cmatch $_.Pattern })   # case-sensitive: the names as Windows writes them
    if (-not $Found) { return }
    $Line = New-Object System.Windows.Controls.TextBlock
    $Line.TextWrapping = 'Wrap'
    $Line.FontSize = 12
    $Line.Margin = New-Object System.Windows.Thickness 0, 3, 0, 0
    foreach ($Entry in $Found) {
        if ($Line.Inlines.Count) { $Line.Inlines.Add((New-Object System.Windows.Documents.Run "    ")) }
        $Link = New-Object System.Windows.Documents.Hyperlink (New-Object System.Windows.Documents.Run $Entry.Label)
        $Link.Foreground = New-Brush '#0067C0'
        $Link.Tag = $Entry
        $Link.ToolTip = if ($Entry.Arguments) { "$($Entry.Target) $($Entry.Arguments)" } else { $Entry.Target }
        $Link.Add_Click({ Open-Target $this.Tag })
        $Line.Inlines.Add($Link)
    }
    [void]$Panel.Children.Add($Line)
}

function New-FindingRow([string]$Level, [string]$Text) {
    $Row = New-Object System.Windows.Controls.DockPanel
    $Row.Margin = New-Object System.Windows.Thickness(0, 3, 0, 3)
    $Icon = New-Object System.Windows.Controls.TextBlock
    $Icon.FontFamily = New-Object System.Windows.Media.FontFamily('Segoe MDL2 Assets')
    $Icon.Text = $SummaryLook[$Level].Glyph
    $Icon.Foreground = New-Brush $SummaryLook[$Level].Color
    $Icon.Width = 22
    $Icon.Margin = New-Object System.Windows.Thickness(0, 4, 0, 0)
    $Icon.VerticalAlignment = 'Top'
    [System.Windows.Controls.DockPanel]::SetDock($Icon, 'Left')
    $Body = New-Object System.Windows.Controls.StackPanel
    $BodyText = New-Object System.Windows.Controls.TextBlock
    $BodyText.Text = $Text
    $BodyText.TextWrapping = 'Wrap'
    [void]$Body.Children.Add($BodyText)
    Add-OpenLinks $Body $Text
    [void]$Row.Children.Add($Icon)
    [void]$Row.Children.Add($Body)
    return $Row
}

function Show-RunHistory {
    [xml]$HistoryXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up - Previous runs" Width="900" Height="640" MinWidth="640" MinHeight="400"
        WindowStartupLocation="CenterOwner" Background="#F1F4F8"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">
  <Grid Margin="18,16,18,16">
    <Grid.RowDefinitions>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>
    <Grid.ColumnDefinitions>
      <ColumnDefinition Width="270"/>
      <ColumnDefinition Width="*"/>
    </Grid.ColumnDefinitions>
    <Border Grid.Column="0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="4">
      <ListBox x:Name="RunList" BorderThickness="0" Background="Transparent" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/>
    </Border>
    <Border Grid.Column="1" Margin="12,0,0,0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="18,14,6,14">
      <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
        <StackPanel Margin="0,0,12,0">
          <TextBlock x:Name="RunTitle" FontFamily="{StaticResource HeadingFont}" FontSize="18" FontWeight="SemiBold" TextWrapping="Wrap"/>
          <TextBlock x:Name="RunFacts" Foreground="#4B5563" Margin="0,4,0,0" TextWrapping="Wrap"/>
          <TextBlock x:Name="RunOptions" Foreground="#4B5563" Margin="0,4,0,0" TextWrapping="Wrap"/>
          <TextBlock Text="What it found" FontFamily="{StaticResource HeadingFont}" FontWeight="SemiBold" FontSize="14" Margin="0,16,0,4"/>
          <StackPanel x:Name="RunFindings"/>
        </StackPanel>
      </ScrollViewer>
    </Border>
    <DockPanel Grid.Row="1" Grid.ColumnSpan="2" Margin="0,14,0,0" LastChildFill="False">
      <TextBlock x:Name="LogsFolder" DockPanel.Dock="Left" VerticalAlignment="Center" Foreground="#6B7280" FontSize="12" TextTrimming="CharacterEllipsis" MaxWidth="420"/>
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
        <Button x:Name="OpenRunLog" Content="Open log"/>
        <Button x:Name="OpenLogsFolder" Content="Open folder"/>
        <Button x:Name="HistoryClose" Content="Close" IsCancel="True"/>
      </StackPanel>
    </DockPanel>
  </Grid>
</Window>
'@
    $History = New-ThemedWindow $HistoryXaml
    $History.Owner = $Window
    $History.Icon = $Window.Icon
    $script:Hist = @{ Window = $History }
    foreach ($Name in 'RunList', 'RunTitle', 'RunFacts', 'RunOptions', 'RunFindings', 'LogsFolder') { $script:Hist[$Name] = $History.FindName($Name) }
    $script:Hist.LogsFolder.Text = "Logs are saved in $ScriptRoot"
    $script:Hist.LogsFolder.ToolTip = $ScriptRoot

    foreach ($Log in Get-RunLogs) {
        $Run = Read-RunLog $Log
        $Problems = @($Run.Findings | Where-Object { $_.Level -eq 'Problem' }).Count
        $Warnings = @($Run.Findings | Where-Object { $_.Level -eq 'Warning' }).Count
        $Parts = @($(if ($Run.Completed) { 'Finished' } else { 'Did not finish' }))
        $Length = Format-RunLength $Run
        if ($Length) { $Parts += $Length }
        if ($Problems) { $Parts += "$Problems problem$(if ($Problems -ne 1) { 's' })" }
        if ($Warnings) { $Parts += "$Warnings warning$(if ($Warnings -ne 1) { 's' })" }
        $Item = New-Object System.Windows.Controls.ListBoxItem
        $Item.Padding = New-Object System.Windows.Thickness(10, 7, 10, 7)
        $Item.Tag = $Run
        $Stack = New-Object System.Windows.Controls.StackPanel
        $When = New-Object System.Windows.Controls.TextBlock
        $When.Text = if ($Run.Start) { $Run.Start.ToString('g') } else { $Log.Name }
        $When.FontWeight = 'SemiBold'
        $Sub = New-Object System.Windows.Controls.TextBlock
        $Sub.Text = $Parts -join "  $([char]0x2022)  "
        $Sub.FontSize = 12
        $Sub.Foreground = New-Brush $(if ($Problems) { '#B42318' } elseif ($Warnings) { '#B54708' } elseif (-not $Run.Completed) { '#6B7280' } else { '#4B5563' })
        [void]$Stack.Children.Add($When)
        [void]$Stack.Children.Add($Sub)
        $Item.Content = $Stack
        [void]$script:Hist.RunList.Items.Add($Item)
    }
    $script:Hist.RunList.Add_SelectionChanged({ Show-RunDetail })
    $History.FindName('OpenRunLog').Add_Click({
        $Selected = $script:Hist.RunList.SelectedItem
        if ($Selected) { Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$($Selected.Tag.File)`"" }
    })
    $History.FindName('OpenLogsFolder').Add_Click({ Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$ScriptRoot`"" })
    $History.FindName('HistoryClose').Add_Click({ $script:Hist.Window.Close() })
    if ($script:Hist.RunList.Items.Count) { $script:Hist.RunList.SelectedIndex = 0 }
    [void]$History.ShowDialog()
}

function Show-RunDetail {
    $Selected = $script:Hist.RunList.SelectedItem
    if (-not $Selected) { return }
    $Run = $Selected.Tag
    $script:Hist.RunTitle.Text = if ($Run.Start) { $Run.Start.ToString('f') } else { [IO.Path]::GetFileName($Run.File) }
    $Facts = @()
    if ($Run.Completed) { $Length = Format-RunLength $Run; $Facts += "Finished$(if ($Length) { " in $Length" })" }
    else { $Facts += 'Did not finish (it was stopped, or the computer restarted or lost power)' }
    if ($Run.Version) { $Facts += "version $($Run.Version)" }
    if ($Run.Engine) { $Facts += $Run.Engine }
    $script:Hist.RunFacts.Text = $Facts -join "  $([char]0x2022)  "
    $script:Hist.RunOptions.Text = if ($Run.AllOptions) { 'Optional fixes: all of them' }
        elseif ($Run.Options.Count) { "Optional fixes: $($Run.Options -join ', ')" }
        else { 'Standard repairs only (no optional fixes)' }
    $script:Hist.RunFindings.Children.Clear()
    $Shown = 0
    foreach ($Level in $SummaryLook.Keys) {
        foreach ($Finding in @($Run.Findings | Where-Object { $_.Level -eq $Level })) {
            [void]$script:Hist.RunFindings.Children.Add((New-FindingRow $Level $Finding.Text))
            $Shown++
        }
    }
    if (-not $Shown) {
        $None = New-Object System.Windows.Controls.TextBlock
        $None.Text = if ($Run.Completed) { 'Nothing was recorded. Older versions of Windows Fix-Up did not list their findings; the log has the details.' } else { 'Nothing was recorded, because the run did not reach the end. The log shows how far it got.' }
        $None.Foreground = New-Brush '#6B7280'
        $None.TextWrapping = 'Wrap'
        [void]$script:Hist.RunFindings.Children.Add($None)
    }
}

function Show-SystemDetails {
    if ($script:Det -and $script:Det.Window.IsVisible) { [void]$script:Det.Window.Activate(); return }
    [xml]$DetailsXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up - System details" Width="1060" Height="760" MinWidth="820" MinHeight="480"
        WindowStartupLocation="CenterScreen" Background="#F1F4F8"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">
  <Window.Resources>
    <!-- Details or Timeline: two tabs in a pill; the chosen one is tinted blue. -->
    <Style x:Key="ViewTab" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#4B5563"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="Pill" Background="Transparent" CornerRadius="6" Padding="12,4,12,5" MinWidth="96">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="#0067C0"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Pill" Property="BorderBrush" Value="#0067C0"/><Setter TargetName="Pill" Property="BorderThickness" Value="1"/></Trigger>
              <Trigger Property="IsChecked" Value="True"><Setter TargetName="Pill" Property="Background" Value="#E8F1FB"/><Setter Property="Foreground" Value="#0067C0"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Grid Margin="18,16,18,16">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>
    <Border x:Name="DetailsTop" Grid.Row="0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="18,14">
      <StackPanel>
        <DockPanel>
          <TextBox x:Name="DetailsSearch" DockPanel.Dock="Right" Style="{StaticResource SearchBox}" Tag="Find in details" Width="240"
                   VerticalAlignment="Center" ToolTip="Shows only the rows that mention what you type: a name, a value or a section (Esc clears)"/>
          <!-- Folds the tiles away, or shows them again (kept in glance-folded.txt, see Switch-DetailFold). -->
          <TextBlock x:Name="GlanceFold" DockPanel.Dock="Right" VerticalAlignment="Center" Margin="0,0,16,0" FontSize="12"><Run x:Name="GlanceFoldGlyph" FontFamily="Segoe MDL2 Assets" FontSize="10" Foreground="#0067C0" BaselineAlignment="Center"/><Run Text=" "/><Hyperlink x:Name="GlanceFoldLink" Foreground="#0067C0"><Run x:Name="GlanceFoldText"/></Hyperlink></TextBlock>
          <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
            <TextBlock Text="System details" FontFamily="{StaticResource HeadingFont}" FontSize="18" FontWeight="SemiBold" VerticalAlignment="Center"/>
            <!-- Details (by section) or Timeline (the last 14 days, by day): see Show-DetailView. -->
            <Border Margin="18,0,0,0" Background="#F1F2F4" CornerRadius="8" Padding="3" VerticalAlignment="Center">
              <StackPanel Orientation="Horizontal">
                <RadioButton x:Name="ViewDetails" GroupName="DetailView" IsChecked="True" Style="{StaticResource ViewTab}" ToolTip="Everything about the computer, by section">
                  <StackPanel Orientation="Horizontal"><TextBlock Text="&#xE8FD;" FontFamily="Segoe MDL2 Assets" FontSize="12" Margin="0,2,7,0" VerticalAlignment="Center"/><TextBlock Text="Details" VerticalAlignment="Center"/></StackPanel>
                </RadioButton>
                <RadioButton x:Name="ViewTimeline" GroupName="DetailView" Style="{StaticResource ViewTab}" ToolTip="What happened in the last 14 days, day by day: updates, programs, devices, problems, restarts, sign-ins and locks, the network, and checks and repairs">
                  <StackPanel Orientation="Horizontal"><TextBlock Text="&#xE81C;" FontFamily="Segoe MDL2 Assets" FontSize="12" Margin="0,2,7,0" VerticalAlignment="Center"/><TextBlock Text="Timeline" VerticalAlignment="Center"/>
                    <Border x:Name="TimelineBadge" Background="#B42318" CornerRadius="8" Padding="6,0,6,1" Margin="7,1,0,0" VerticalAlignment="Center" Visibility="Collapsed"><TextBlock x:Name="TimelineBadgeText" Foreground="#FFFFFF" FontSize="11" FontWeight="SemiBold"/></Border>
                  </StackPanel>
                </RadioButton>
              </StackPanel>
            </Border>
          </StackPanel>
        </DockPanel>
        <DockPanel Margin="0,2,0,0">
          <CheckBox x:Name="DetailsLive" DockPanel.Dock="Right" Style="{StaticResource Toggle}" Content="Live updates" VerticalAlignment="Top" Margin="12,0,0,0" Visibility="Collapsed"
                    ToolTip="Busiest programs and Connections update every few seconds while they are on screen. Switch off if the window feels slow."/>
          <TextBlock x:Name="DetailsStatus" Foreground="#4B5563" TextWrapping="Wrap" Text="Collecting..."/>
        </DockPanel>
        <ProgressBar x:Name="DetailsProgress" Height="4" IsIndeterminate="True" Foreground="#0067C0" Background="#E5E7EB" BorderThickness="0" Margin="0,8,0,0"/>
        <!-- At a glance: processor, memory, drive activity, network, the Windows drive, the last restart, security and updates (see New-GlanceTile). -->
        <UniformGrid x:Name="GlanceTiles" Columns="4" Margin="-4,6,-4,-4"/>
        <StackPanel x:Name="AttentionPanel" Margin="0,10,0,0" Visibility="Collapsed">
          <!-- One line per item (see Update-AttentionList). A click on the heading folds the list away to its count (kept in
               attention-folded.txt, see Switch-DetailFold). -->
          <DockPanel Margin="0,0,0,4">
            <StackPanel x:Name="AttentionHeader" Orientation="Horizontal" HorizontalAlignment="Left" Background="Transparent" Cursor="Hand" Focusable="True">
              <TextBlock Text="Worth a look" FontFamily="{StaticResource HeadingFont}" FontWeight="SemiBold" FontSize="14" VerticalAlignment="Center"/>
              <TextBlock x:Name="AttentionCount" Foreground="#6B7280" FontSize="12" Margin="10,1,0,0" VerticalAlignment="Center"/>
              <TextBlock x:Name="AttentionChevron" Text="&#xE70D;" FontFamily="Segoe MDL2 Assets" FontSize="10" Foreground="#6B7280" Margin="8,2,0,0" VerticalAlignment="Center"/>
            </StackPanel>
          </DockPanel>
          <!-- Its own scroll area on a short window, so the sections below keep most of the room (Update-DetailTopFit). -->
          <ScrollViewer x:Name="AttentionScroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
            <StackPanel x:Name="AttentionList"/>
          </ScrollViewer>
        </StackPanel>
      </StackPanel>
    </Border>
    <Grid x:Name="DetailsBody" Grid.Row="1" Margin="0,12,0,0">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="Auto"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>
      <!-- The sections, on the left: a click scrolls to one; the one being read is highlighted. -->
      <Border x:Name="SectionNav" Grid.Column="0" Width="210" Margin="0,0,12,0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="6,10,6,10" Visibility="Collapsed">
        <DockPanel>
          <TextBlock DockPanel.Dock="Top" Text="Sections" Foreground="#6B7280" FontSize="12" Margin="10,0,0,6"/>
          <ScrollViewer x:Name="SectionScroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
            <StackPanel x:Name="SectionLinks"/>
          </ScrollViewer>
        </DockPanel>
      </Border>
      <ScrollViewer x:Name="DetailsScroll" Grid.Column="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
        <StackPanel Margin="0,0,6,0">
          <TextBlock x:Name="DetailsNoMatch" Foreground="#6B7280" Margin="4,8,0,8" TextWrapping="Wrap" Visibility="Collapsed"/>
          <StackPanel x:Name="SectionsPanel"/>
        </StackPanel>
      </ScrollViewer>
    </Grid>
    <!-- The timeline, in place of the sections (see Update-Timeline): a bar for each of the 14 days, the kinds of events
         to show, and the events by day on a line, newest first. -->
    <Border x:Name="TimelinePanel" Grid.Row="1" Margin="0,12,0,0" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Visibility="Collapsed">
      <DockPanel>
        <StackPanel DockPanel.Dock="Top" Margin="20,14,20,0">
          <DockPanel>
            <TextBlock x:Name="TimelineRange" DockPanel.Dock="Right" Foreground="#6B7280" FontSize="12" VerticalAlignment="Center"/>
            <TextBlock x:Name="TimelineSummary" Foreground="#374151" TextWrapping="Wrap" Text="Collecting..." VerticalAlignment="Center"/>
          </DockPanel>
          <Grid x:Name="TimelineStrip" Height="76" Margin="0,12,0,0"/>
          <WrapPanel x:Name="TimelineFilters" Margin="0,12,0,4"/>
        </StackPanel>
        <Rectangle DockPanel.Dock="Top" Height="1" Fill="#E1E5EB" Margin="0,8,0,0"/>
        <ScrollViewer x:Name="TimelineScroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
          <StackPanel x:Name="TimelineList" Margin="20,4,20,16"/>
        </ScrollViewer>
      </DockPanel>
    </Border>
    <DockPanel Grid.Row="2" Margin="0,14,0,0" LastChildFill="False">
      <TextBlock DockPanel.Dock="Left" VerticalAlignment="Center" Foreground="#6B7280" FontSize="12" TextWrapping="Wrap" MaxWidth="330"
                 Text="Read-only: nothing is changed. A saved report includes the computer name, serial number, accounts and network details."/>
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
        <Button x:Name="DetailsConnect"
                ToolTip="Read System details from another computer on the network, over PowerShell remoting"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE8AB;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Other computer..." VerticalAlignment="Center"/></StackPanel></Button>
        <Button x:Name="DetailsRefresh" IsEnabled="False"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE72C;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Refresh" VerticalAlignment="Center"/></StackPanel></Button>
        <Button x:Name="DetailsCopy" IsEnabled="False"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE8C8;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Copy report" VerticalAlignment="Center"/></StackPanel></Button>
        <Button x:Name="DetailsSave" IsEnabled="False"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE74E;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Save report..." VerticalAlignment="Center"/></StackPanel></Button>
        <Button x:Name="DetailsClose" IsCancel="True"><StackPanel Orientation="Horizontal"><TextBlock Text="&#xE8BB;" FontFamily="Segoe MDL2 Assets" FontSize="14" Margin="0,1,8,0" VerticalAlignment="Center"/><TextBlock Text="Close" VerticalAlignment="Center"/></StackPanel></Button>
      </StackPanel>
    </DockPanel>
  </Grid>
</Window>
'@
    $Details = New-ThemedWindow $DetailsXaml
    Set-DetailWindowSize $Details
    # With -Details the main window is never shown, and a window that has not been shown cannot own another. Centered
    # on the screen (its owner's, if it has one), where most of the screen fits; centered on a small owner it could go off the edge.
    if ($Window.IsVisible) { $Details.Owner = $Window }
    $Details.Icon = $Window.Icon
    # Target: the other computer the details are read from ($null: this one), with Name and maybe Credential.
    # Computer: the name of the one the details came from, for the status line and the reports.
    $script:Det = @{ Window = $Details; Items = New-Object System.Collections.ArrayList; Sections = @{}; Shell = $null; Runspace = $null; Queue = $null
        Target = $(if ($script:Remote) { @{ Name = $script:Remote.Name; Credential = $script:Remote.Credential } } elseif ($ComputerName) { @{ Name = $ComputerName; Credential = $Credential } }); Computer = $env:COMPUTERNAME; SystemDrive = $env:SystemDrive }
    foreach ($Name in 'DetailsSearch', 'DetailsNoMatch', 'DetailsStatus', 'DetailsLive', 'DetailsProgress', 'GlanceTiles', 'SectionNav', 'SectionScroll', 'SectionLinks', 'DetailsTop', 'DetailsBody', 'TimelinePanel', 'TimelineRange', 'TimelineSummary', 'TimelineStrip', 'TimelineFilters', 'TimelineScroll', 'TimelineList', 'ViewDetails', 'ViewTimeline', 'TimelineBadge', 'TimelineBadgeText', 'AttentionPanel', 'AttentionScroll', 'AttentionList', 'AttentionCount', 'AttentionHeader', 'AttentionChevron', 'GlanceFold', 'GlanceFoldGlyph', 'GlanceFoldLink', 'GlanceFoldText', 'SectionsPanel', 'DetailsScroll', 'DetailsConnect', 'DetailsRefresh', 'DetailsCopy', 'DetailsSave', 'DetailsClose') { $script:Det[$Name] = $Details.FindName($Name) }
    $DetailsScroll = $Details.FindName('DetailsScroll')
    $DetailsScroll.Add_PreviewMouseWheel({ param($Source, $WheelArgs) $this.ScrollToVerticalOffset($this.VerticalOffset - $WheelArgs.Delta * 0.5); $WheelArgs.Handled = $true })
    $DetailsScroll.Add_ScrollChanged({ Update-SectionNav })
    # Details or Timeline.
    $script:Det.View = 'Details'
    $script:Det.ViewDetails.Add_Checked({ Show-DetailView 'Details' })
    $script:Det.ViewTimeline.Add_Checked({ Show-DetailView 'Timeline' })
    $script:Det.TimelineScroll.Add_PreviewMouseWheel({ param($Source, $WheelArgs) $this.ScrollToVerticalOffset($this.VerticalOffset - $WheelArgs.Delta * 0.5); $WheelArgs.Handled = $true })
    # The list of sections is wider by its scroll bar while it has one, so the names keep the room they have without it
    # (a name that fits on one line does not wrap because the scroll bar took some of its width).
    # A short window: compact tiles, and Worth a look in a smaller scroll area of its own.
    $Details.Add_SizeChanged({ Update-DetailTopFit })
    $script:Det.DetailsTop.Add_SizeChanged({ Update-DetailTopFit })
    $Details.Add_Closing({ Save-DetailWindowSize $this })
    $script:Det.SectionScroll.Add_ScrollChanged({
        $Width = 210 + [Math]::Max([double]0, [Math]::Round($this.ActualWidth - $this.ViewportWidth))
        if ($script:Det.SectionNav.Width -ne $Width) { $script:Det.SectionNav.Width = $Width }
    })
    $script:Det.Poll = New-Object System.Windows.Threading.DispatcherTimer
    $script:Det.Poll.Interval = [TimeSpan]::FromMilliseconds(150)
    $script:Det.Poll.Add_Tick({ Receive-DetailItem })
    $script:Det.DetailsSearch.Add_TextChanged({ Update-DetailFilter })
    $script:Det.DetailsSearch.Add_PreviewKeyDown({ param($S, $E) if ($E.Key -eq 'Escape' -and $S.Text) { $S.Text = ''; $E.Handled = $true } })
    # Off at first on a computer with few processor threads, where the updates cost the most.
    $script:Det.DetailsLive.IsChecked = [Environment]::ProcessorCount -gt 4
    $script:Det.DetailsLive.Add_Click({ Update-DetailLiveState })
    $script:Det.DetailsRefresh.Add_Click({ Start-DetailCollection })
    $script:Det.AttentionFolded = Test-Path -LiteralPath $DetailFoldFiles.Attention
    $script:Det.GlanceFolded = Test-Path -LiteralPath $DetailFoldFiles.Glance
    $script:Det.AttentionHeader.Add_MouseLeftButtonUp({ Switch-DetailFold 'Attention' })
    $script:Det.AttentionHeader.Add_KeyDown({ param($Source, $KeyArgs) if ($KeyArgs.Key -in 'Enter', 'Space') { Switch-DetailFold 'Attention'; $KeyArgs.Handled = $true } })
    $script:Det.GlanceFoldLink.Add_Click({ Switch-DetailFold 'Glance' })
    Update-GlanceFold
    $script:Det.DetailsConnect.Add_Click({ Show-ConnectDialog })
    $script:Det.DetailsCopy.Add_Click({
        Copy-Text (Get-DetailReport)
        $script:Det.DetailsStatus.Text = 'Copied the report. Paste it into an email or a message.'
    })
    $script:Det.DetailsSave.Add_Click({
        $Dialog = New-Object Microsoft.Win32.SaveFileDialog
        $Dialog.FileName = "System-details_$($script:Det.Computer)_$((Get-Date).ToString('yyyy-MM-dd')).txt"
        $Dialog.Filter = 'Text file (*.txt)|*.txt|Web page (*.html)|*.html'
        $Dialog.InitialDirectory = [Environment]::GetFolderPath('Desktop')
        if ($Dialog.ShowDialog($script:Det.Window)) {
            $Report = if ([IO.Path]::GetExtension($Dialog.FileName) -in '.html', '.htm') { Get-DetailHtmlReport } else { Get-DetailReport }
            [IO.File]::WriteAllText($Dialog.FileName, $Report, (New-Object Text.UTF8Encoding $true))
            $script:Det.DetailsStatus.Text = "Saved to $($Dialog.FileName)"
        }
    })
    $script:Det.DetailsClose.Add_Click({ $script:Det.Window.Close() })
    Initialize-GlanceTiles
    $Details.Add_StateChanged({ if ($script:Det.Window.WindowState -ne 'Minimized') { Update-GlanceLive } })
    $Details.Add_Closed({ Stop-DetailCollection; $script:Det.GlanceTimer.Stop(); if ('FixUpGui.NetTrace' -as [type]) { try { [FixUpGui.NetTrace]::Stop() } catch { } } })
    if ($DetailsOnly -and -not $Window.IsVisible) {
        # -Details: this is the only window, and closing it ends Windows Fix-Up.
        $Details.Add_ContentRendered({ Start-DetailCollection })
        [void]$Details.ShowDialog()
        return
    }
    $Details.Show()
    Start-DetailCollection
}

# The collector with the functions it borrows from this script put in front.
function Get-DetailCollector { "function Get-PendingRestartReason {$(${function:Get-PendingRestartReason})}`nfunction Get-PendingRestartInfo {$(${function:Get-PendingRestartInfo})}`nfunction Get-FileAssociationProblem {$(${function:Get-FileAssociationProblem})}`n$DiagnosticsScript" }

# --- System details for another computer, over PowerShell remoting (WinRM) ---
# The collector runs there, in a few workers side by side as it does here, and each message it makes comes back as
# text (PSSerializer) that this computer turns into the same hashtable a local check would have made. Nothing is
# copied to or left on the other computer, and nothing there is changed.
# $RemoteDetailWrapper runs on the other computer: first a Hello (its name, its Windows drive) and a Glance (what the
# tiles show, read once), then the items as the workers make them.
$RemoteDetailWrapper = @'
param($Collector)
$ErrorActionPreference = 'SilentlyContinue'
$Send = { param($Msg) [System.Management.Automation.PSSerializer]::Serialize($Msg, 8) }
$Threads = [Environment]::ProcessorCount
& $Send @{ Kind = 'Hello'; Computer = $env:COMPUTERNAME; Drive = $env:SystemDrive; Threads = $Threads }
# Read before the workers start, so their own work does not count.
$Os = Get-CimInstance Win32_OperatingSystem -Property FreePhysicalMemory, TotalVisibleMemorySize
$Load = @(Get-CimInstance Win32_Processor -Property LoadPercentage | ForEach-Object { $_.LoadPercentage } | Where-Object { $null -ne $_ })
$Glance = @{ Kind = 'Glance'; Threads = $Threads }
if ($Load) { $Glance.Cpu = [Math]::Round(($Load | Measure-Object -Average).Average) }
if ($Os.TotalVisibleMemorySize) { $Glance.MemTotal = [double]$Os.TotalVisibleMemorySize * 1KB; $Glance.MemFree = [double]$Os.FreePhysicalMemory * 1KB }
try { $Disk = New-Object System.IO.DriveInfo $env:SystemDrive; $Glance.DriveFree = [double]$Disk.AvailableFreeSpace; $Glance.DriveSize = [double]$Disk.TotalSize } catch { }
& $Send $Glance
$Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
$Claims = New-Object 'System.Collections.Concurrent.ConcurrentDictionary[string,bool]'
$Workers = [Math]::Max(2, [Math]::Min(6, [int][Math]::Floor($Threads / 2)))
$Shells = @(for ($i = 0; $i -lt $Workers; $i++) {
    $Runspace = [runspacefactory]::CreateRunspace()
    $Runspace.Open()
    $Shell = [powershell]::Create()
    $Shell.Runspace = $Runspace
    [void]$Shell.AddScript($Collector).AddArgument($Queue).AddArgument([string[]]@()).AddArgument($Claims)
    @{ Shell = $Shell; Handle = $Shell.BeginInvoke() }
})
try {
    $Msg = $null
    while ($true) {
        $Busy = @($Shells | Where-Object { -not $_.Handle.IsCompleted }).Count
        while ($Queue.TryDequeue([ref]$Msg)) { if ($Msg.Kind -ne 'Done') { & $Send $Msg } }
        if (-not $Busy) { break }
        Start-Sleep -Milliseconds 100
    }
    & $Send @{ Kind = 'Finished' }
} finally {
    # Also when this computer stops the collection (Refresh, Close): the workers stop with it.
    foreach ($S in $Shells) { try { [void]$S.Shell.BeginStop($null, $null) } catch { } }
}
'@

# $RemoteDetailScript runs in a runspace on this computer. It opens a session (Open-FixUpSession, from $OpenFunction)
# and runs the wrapper in it. Ends with Done, or with Failed (Reason: Name, Port, Trust, Access, Password, Lost or Other; Got:
# how many items came before; see Get-RemoteFailureText).
$RemoteDetailScript = @'
param($Queue, $Collector, $Wrapper, $Open, $OpenFunction)
. ([scriptblock]::Create($OpenFunction))
$Got = 0
$Fail = { param([string]$Reason, [string]$Message) $Queue.Enqueue(@{ Kind = 'Failed'; Reason = $Reason; Message = $Message.Trim(); Got = $Got }) }
$Try = Open-FixUpSession $Open
if (-not $Try.Session) { & $Fail $Try.Reason $Try.Message; return }
$Session = $Try.Session
try {
    $Finished = $false
    Invoke-Command -Session $Session -ScriptBlock ([scriptblock]::Create($Wrapper)) -ArgumentList $Collector -ErrorAction SilentlyContinue -ErrorVariable Errors | ForEach-Object {
        $Msg = [System.Management.Automation.PSSerializer]::Deserialize($_)
        if ($Msg.Kind -eq 'Finished') { $Finished = $true; return }
        if ($Msg.Kind -eq 'Item') { $Got++ }
        $Queue.Enqueue($Msg)
    }
    if ($Finished) { $Queue.Enqueue(@{ Kind = 'Done' }) }
    else { & $Fail 'Lost' "$(@($Errors | ForEach-Object { $_.Exception.Message } | Select-Object -Last 1))" }
} finally {
    # (A method, not Remove-PSSession: when the window stops this, the pipeline is stopping and runs no more commands.)
    try { $Session.Runspace.Dispose() } catch { }
}
'@

# The other computer could not be read, or stopped answering: what came before stays, and the person is asked again.
function Complete-RemoteFailure($Msg) {
    $script:Det.Poll.Stop()
    $script:Det.Shells = @()
    $script:Det.DetailsProgress.Visibility = 'Collapsed'
    $Why = Get-RemoteFailureText $Msg $script:Det.Computer
    $script:Det.DetailsRefresh.IsEnabled = $true
    if (-not $script:Det.Timeline) { $script:Det.Timeline = @{ Events = @(); Failed = $true }; Update-Timeline }
    if ($script:Det.Items.Count) {
        Complete-DetailOrder
        $script:Det.DetailsCopy.IsEnabled = $true
        $script:Det.DetailsSave.IsEnabled = $true
        $script:Det.DetailsStatus.Text = "$($Why.Title) after $($script:Det.Items.Count) details, shown below. Refresh tries again."
        return
    }
    $script:Det.DetailsStatus.Text = "$($Why.Title). Refresh tries again; Other computer... tries another one."
    # Asked again with what went wrong, once this tick is over (the dialog waits for an answer).
    $script:Det.Failure = $Why
    [void]$script:Det.Window.Dispatcher.BeginInvoke([action] { Show-ConnectDialog $script:Det.Failure })
}

# System details' "Other computer...": Connect starts the collection there; "This computer" goes back to this one.
# $Failure: why the last try failed (see Get-RemoteFailureText).
function Show-ConnectDialog($Failure = $null) {
    $Choice = Read-RemoteTarget -Owner $script:Det.Window -Target $script:Det.Target -Failure $Failure -Local:([bool]$script:Det.Target) -Heading 'Look at another computer' `
        -Intro 'System details can read another computer on your network, over PowerShell remoting. Nothing is changed or left there. It takes an administrator account of that computer: your own works if both are in the same domain.'
    if (-not $Choice) { return }
    $script:Det.Target = $Choice.Target # ($null: this computer)
    Start-DetailCollection
}

# Asks for another computer: its name and, when its own account is needed, a user name and password. $Target: the one
# to show (Name, Credential); $Failure: why the last try failed (see Get-RemoteFailureText), shown above the buttons;
# -Local: offers "This computer". Returns $null (Cancel), Choice Local, or Choice Go with Target (Name, Credential).
function Read-RemoteTarget($Owner, $Target, $Failure, [switch]$Local, [string]$Heading, [string]$Intro) {
    [xml]$ConnectXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Windows Fix-Up - Other computer" Width="720" SizeToContent="Height" ResizeMode="NoResize" ShowInTaskbar="False"
        WindowStartupLocation="CenterOwner" Background="#F1F4F8"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">
  <Border Margin="16" Background="#FFFFFF" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="10" Padding="20,16,20,16">
    <StackPanel>
      <TextBlock x:Name="ConnectHeading" FontFamily="{StaticResource HeadingFont}" FontSize="17" FontWeight="SemiBold"/>
      <TextBlock x:Name="ConnectIntro" Foreground="#4B5563" TextWrapping="Wrap" Margin="0,4,0,0"/>
      <TextBlock Text="Computer name or IP address" Margin="0,14,0,4"/>
      <TextBox x:Name="ConnectName" Padding="6,4" Background="#FFFFFF" BorderBrush="#C9CED6" Foreground="#1F2328" CaretBrush="#1F2328"/>
      <CheckBox x:Name="ConnectOther" Content="Sign in with another account" Margin="0,12,0,0" Foreground="#1F2328"/>
      <StackPanel x:Name="ConnectAccount" Visibility="Collapsed" Margin="24,8,0,0">
        <TextBlock Text="User name" Margin="0,0,0,4"/>
        <TextBox x:Name="ConnectUser" Padding="6,4" Background="#FFFFFF" BorderBrush="#C9CED6" Foreground="#1F2328" CaretBrush="#1F2328"/>
        <TextBlock Foreground="#4B5563" FontSize="12" Margin="0,3,0,0" TextWrapping="Wrap"
                   Text="An account of that computer: just its name, or COMPUTER\name. A domain account: DOMAIN\name or name@domain."/>
        <TextBlock Text="Password" Margin="0,8,0,4"/>
        <PasswordBox x:Name="ConnectPassword" Padding="6,4" Background="#FFFFFF" BorderBrush="#C9CED6" Foreground="#1F2328" CaretBrush="#1F2328"/>
      </StackPanel>
      <!-- What went wrong: a red title, then plain text on a quiet background, each command in a box of its own to copy. -->
      <Border x:Name="ConnectProblem" Visibility="Collapsed" Background="#F1F2F4" BorderBrush="#E1E5EB" BorderThickness="1" CornerRadius="6" Padding="12,10" Margin="0,14,0,0">
        <StackPanel>
          <DockPanel>
            <TextBlock DockPanel.Dock="Left" Text="&#xE7BA;" FontFamily="Segoe MDL2 Assets" FontSize="14" Foreground="#B42318" Margin="0,2,8,0"/>
            <TextBlock x:Name="ConnectProblemTitle" FontWeight="SemiBold" Foreground="#B42318" TextWrapping="Wrap"/>
          </DockPanel>
          <StackPanel x:Name="ConnectProblemBody"/>
        </StackPanel>
      </Border>
      <DockPanel Margin="0,16,0,0" LastChildFill="False">
        <Button x:Name="ConnectLocal" DockPanel.Dock="Left" Content="This computer" Visibility="Collapsed" Margin="0"
                ToolTip="Go back to the computer Windows Fix-Up is running on"/>
        <Button x:Name="ConnectGo" DockPanel.Dock="Right" Content="Connect" Style="{StaticResource Primary}" FontSize="13" Padding="18,6" MinWidth="96" Margin="8,0,0,0" IsDefault="True"/>
        <Button x:Name="ConnectCancel" DockPanel.Dock="Right" Content="Cancel" IsCancel="True" Margin="0"/>
      </DockPanel>
    </StackPanel>
  </Border>
</Window>
'@
    $Dialog = New-ThemedWindow $ConnectXaml
    $Dialog.Owner = $Owner
    $Dialog.Icon = $Owner.Icon
    $C = @{ Dialog = $Dialog; Choice = $null }
    foreach ($Name in 'ConnectHeading', 'ConnectIntro', 'ConnectName', 'ConnectOther', 'ConnectAccount', 'ConnectUser', 'ConnectPassword', 'ConnectProblem', 'ConnectProblemTitle', 'ConnectProblemBody', 'ConnectLocal', 'ConnectGo') { $C[$Name] = $Dialog.FindName($Name) }
    $C.ConnectHeading.Text = $Heading
    $C.ConnectIntro.Text = $Intro
    if ($Local) { $C.ConnectLocal.Visibility = 'Visible' }
    if ($Target) {
        $C.ConnectName.Text = $Target.Name
        if ($Target.Credential) { $C.ConnectOther.IsChecked = $true; $C.ConnectUser.Text = $Target.Credential.UserName }
    }
    $C.Problem = {
        param($Title, $Text)
        $C.ConnectProblemTitle.Text = $Title
        $Body = $C.ConnectProblemBody
        $Body.Children.Clear()
        # Each paragraph: its text, then its commands (lines that start with one), each in a box that can be copied from.
        foreach ($Paragraph in ("$Text" -split "`r`n`r`n")) {
            $Lines = @($Paragraph -split "`r`n" | Where-Object { $_.Trim() })
            $Prose = @($Lines | Where-Object { $_ -notmatch '^(Enable-PSRemoting|Start-Service|Set-Item) ' }) -join ' '
            if ($Prose) {
                $Block = New-Object System.Windows.Controls.TextBlock
                $Block.Text = $Prose
                $Block.TextWrapping = 'Wrap'
                $Block.Margin = New-Object System.Windows.Thickness 0, 8, 0, 0
                $Block.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'Theme1F2328')
                [void]$Body.Children.Add($Block)
            }
            foreach ($Command in @($Lines | Where-Object { $_ -match '^(Enable-PSRemoting|Start-Service|Set-Item) ' })) {
                $Box = New-Object System.Windows.Controls.TextBox
                $Box.Text = $Command
                $Box.IsReadOnly = $true
                $Box.TextWrapping = 'Wrap'
                $Box.FontFamily = New-Object System.Windows.Media.FontFamily 'Consolas'
                $Box.FontSize = 12.5
                $Box.Padding = New-Object System.Windows.Thickness 6, 4, 6, 4
                $Box.Margin = New-Object System.Windows.Thickness 0, 4, 0, 0
                $Box.ToolTip = 'Select the text and press Ctrl+C to copy it'
                $Box.SetResourceReference([System.Windows.Controls.Control]::BackgroundProperty, 'ThemeFFFFFF')
                $Box.SetResourceReference([System.Windows.Controls.Control]::BorderBrushProperty, 'ThemeC9CED6')
                $Box.SetResourceReference([System.Windows.Controls.Control]::ForegroundProperty, 'Theme1F2328')
                [void]$Body.Children.Add($Box)
            }
        }
        $C.ConnectProblem.Visibility = 'Visible'
    }.GetNewClosure()
    if ($Failure) {
        & $C.Problem $Failure.Title $Failure.Text
        if ($Failure.Account) { $C.ConnectOther.IsChecked = $true }
    }
    $C.ShowAccount = { $C.ConnectAccount.Visibility = if ($C.ConnectOther.IsChecked) { 'Visible' } else { 'Collapsed' } }.GetNewClosure()
    & $C.ShowAccount
    $C.ConnectOther.Add_Click({ if ($C.ConnectOther.IsChecked) { [void]$C.ConnectUser.Focus() } }.GetNewClosure())
    $C.ConnectOther.Add_Checked($C.ShowAccount)
    $C.ConnectOther.Add_Unchecked($C.ShowAccount)
    # What went wrong is about the name tried: it goes when the name changes.
    $C.ConnectName.Add_TextChanged({ $C.ConnectProblem.Visibility = 'Collapsed' }.GetNewClosure())
    $C.ConnectLocal.Add_Click({ $C.Choice = 'Local'; $C.Dialog.Close() }.GetNewClosure())
    $C.ConnectGo.Add_Click({
        $Typed = $C.ConnectName.Text.Trim()
        if ($Typed -notmatch '^[A-Za-z0-9][A-Za-z0-9._:-]{0,252}$') {
            & $C.Problem 'Type the name of the computer, or its IP address' ''
            [void]$C.ConnectName.Focus()
            return
        }
        if ($C.ConnectOther.IsChecked -and -not $C.ConnectUser.Text.Trim()) {
            & $C.Problem 'Type the user name of an administrator account of that computer' ''
            [void]$C.ConnectUser.Focus()
            return
        }
        $C.Choice = 'Go'
        $C.Dialog.Close()
    }.GetNewClosure())
    $Dialog.Add_ContentRendered({
        $Box = if ($C.ConnectOther.IsChecked -and $C.ConnectUser.Text) { $C.ConnectPassword } elseif ($C.ConnectOther.IsChecked -and $C.ConnectName.Text) { $C.ConnectUser } else { $C.ConnectName }
        [void]$Box.Focus()
        if ($Box -eq $C.ConnectName) { $C.ConnectName.SelectAll() }
    }.GetNewClosure())
    [void]$Dialog.ShowDialog()

    if ($C.Choice -eq 'Local') { return @{ Choice = 'Local'; Target = $null } }
    if ($C.Choice -ne 'Go') { return $null }
    $Name = $C.ConnectName.Text.Trim()
    if ($Name -in '.', 'localhost', '127.0.0.1', '::1', $env:COMPUTERNAME) { return @{ Choice = 'Local'; Target = $null } }
    $New = @{ Name = $Name }
    if ($C.ConnectOther.IsChecked) {
        $User = $C.ConnectUser.Text.Trim()
        # A bare name is an account of that computer (by its name; an address can't name a computer's accounts).
        if ($User -notmatch '[\\@]' -and $Name -notmatch '^[\d.]+$|:') { $User = "$($Name.Split('.')[0])\$User" }
        $New.Credential = New-Object System.Management.Automation.PSCredential ($User, $C.ConnectPassword.SecurePassword)
    }
    return @{ Choice = 'Go'; Target = $New }
}

# Live updates: once the details are collected, these checks run again every few seconds (the collector runs only them,
# in a runspace of its own) and their rows are replaced where they are, until the window closes or Refresh. Only the
# checks whose section is in view run ($State.Checks); none while the switch is off or the window is minimized
# ($State.Paused; $Wake starts a round when a check comes into view). A round waits at least 3 times as long as the
# last one took, so a slow computer is not kept busy.
$DetailLiveChecks = [string[]]@('Busiest programs', 'Connections')
$DetailLiveScript = @'
param($Queue, $Collector, $Checks, $Stop, $State, $Wake)
$Body = [scriptblock]::Create($Collector)
$Handles = [System.Threading.WaitHandle[]]@($Stop, $Wake)
$Wait = 5000
while ([System.Threading.WaitHandle]::WaitAny($Handles, $Wait) -ne 0) {
    $Run = [string[]]@($State.Checks | Where-Object { $Checks -contains $_ })
    if ($State.Paused -or -not $Run) { $Wait = -1; continue } # until woken
    $Clock = [System.Diagnostics.Stopwatch]::StartNew()
    $Round = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    try { & $Body $Round $Run } catch { }
    $Wait = [int][Math]::Max(5000, 3 * $Clock.ElapsedMilliseconds)
    $Queue.Enqueue(@{ Kind = 'Live'; Checks = $Run; Items = @($Round.ToArray() | Where-Object { $_.Kind -eq 'Item' }) })
}
'@

function Start-DetailLive {
    Stop-DetailLive
    $script:Det.LiveQueue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $script:Det.LiveStop = New-Object System.Threading.ManualResetEvent $false
    $script:Det.LiveWake = New-Object System.Threading.AutoResetEvent $false
    $script:Det.LiveState = [hashtable]::Synchronized(@{ Paused = $true; Checks = [string[]]@() })
    # The sections each live check's rows are in: a check runs only while one of them is in view.
    $script:Det.LiveCardsOf = @{}
    foreach ($Check in $DetailLiveChecks) {
        $script:Det.LiveCardsOf[$Check] = @($script:Det.Items | Where-Object { $_.Check -eq $Check } | ForEach-Object { $_.Section } | Select-Object -Unique |
            ForEach-Object { $script:Det.Sections[$_] } | Where-Object { $_ } | ForEach-Object { $_.Parent })
    }
    $script:Det.LiveCards = @($script:Det.LiveCardsOf.Values | ForEach-Object { $_ } | Select-Object -Unique)
    Update-DetailLiveState
    $Runspace = [runspacefactory]::CreateRunspace()
    $Runspace.Open()
    $Shell = [powershell]::Create()
    $Shell.Runspace = $Runspace
    [void]$Shell.AddScript($DetailLiveScript).AddArgument($script:Det.LiveQueue).AddArgument((Get-DetailCollector)).AddArgument($DetailLiveChecks).AddArgument($script:Det.LiveStop).AddArgument($script:Det.LiveState).AddArgument($script:Det.LiveWake)
    [void]$Shell.BeginInvoke()
    $script:Det.LiveShell = $Shell
    if (-not $script:Det.LivePoll) {
        $script:Det.LivePoll = New-Object System.Windows.Threading.DispatcherTimer
        $script:Det.LivePoll.Interval = [TimeSpan]::FromMilliseconds(500)
        $script:Det.LivePoll.Add_Tick({ Receive-DetailLive })
    }
    $script:Det.LivePoll.Start()
}

function Stop-DetailLive {
    if ($script:Det.LivePoll) { $script:Det.LivePoll.Stop() }
    if ($script:Det.LiveStop) { [void]$script:Det.LiveStop.Set() } # the loop ends at its next wait, paused or not
    $script:Det.LiveState = $null
    if ($script:Det.LiveShell) {
        $Shell = $script:Det.LiveShell
        $script:Det.LiveShell = $null
        try { [void]$Shell.BeginStop($null, $null) } catch { }
    }
}

# The live checks someone would see: the switch is on, the window is not minimized and one of the check's sections is
# at least partly in view (not scrolled away or hidden by Find).
function Get-DetailLiveWanted {
    if (-not $script:Det.DetailsLive.IsChecked -or $script:Det.Window.WindowState -eq 'Minimized') { return [string[]]@() }
    $Scroll = $script:Det.DetailsScroll
    [string[]]@(foreach ($Check in $DetailLiveChecks) {
        foreach ($Card in @($script:Det.LiveCardsOf[$Check])) {
            if (-not $Card.IsVisible) { continue }
            $Top = $Card.TranslatePoint((New-Object System.Windows.Point 0, 0), $Scroll).Y
            if ($Top -lt $Scroll.ViewportHeight -and $Top + $Card.ActualHeight -gt 0) { $Check; break }
        }
    })
}

# Tells the loop which checks to run. One coming into view starts a round at once, so its rows are not left old.
function Update-DetailLiveState {
    $State = $script:Det.LiveState
    if (-not $State) { return }
    $Want = Get-DetailLiveWanted
    $Before = [string[]]@($State.Checks)
    $State.Checks = $Want
    if (-not $Want) { $State.Paused = $true; return }
    $New = @($Want | Where-Object { $Before -notcontains $_ })
    if ($State.Paused -or $New) { $State.Paused = $false; [void]$script:Det.LiveWake.Set() }
}

# What a check's items show, to tell whether a round changed anything.
function Get-DetailItemsText($Items) {
    (@($Items) | ForEach-Object { "$($_.Name)|$($_.Value)|$($_.Level)|$($_.Detail)|$($_.Tip)|$((@($_.Fields) | ForEach-Object { "$($_.Label)=$($_.Value)~$($_.Tip)^$($_.Share)" }) -join ';')" }) -join "`n"
}

# Only the newest round matters, and only the checks in view whose rows it changes are redrawn. One that arrives while
# the person is busy in those rows, or after they went out of view, is dropped (the next one comes a few seconds later).
function Receive-DetailLive {
    Update-DetailLiveState
    $Msg = $null; $Last = $null
    while ($script:Det.LiveQueue.TryDequeue([ref]$Msg)) { $Last = $Msg }
    if (-not $Last -or $script:Det.LiveState.Paused) { return }
    $Changed = [string[]]@(foreach ($Check in @($Last.Checks | Where-Object { $script:Det.LiveState.Checks -contains $_ })) {
        $New = @($Last.Items | Where-Object { $_.Check -eq $Check })
        $Old = @($script:Det.Items | Where-Object { $_.Check -eq $Check })
        if ((Get-DetailItemsText $New) -cne (Get-DetailItemsText $Old)) { $Check }
    })
    if ($Changed) {
        Update-DetailCheckRows $Changed @($Last.Items | Where-Object { $Changed -contains $_.Check })
        foreach ($Section in @($script:Det.Items | Where-Object { $Changed -contains $_.Check } | ForEach-Object { $_.Section } | Select-Object -Unique)) { Update-SectionBadge $Section }
    }
}

# Replaces the rows of the checks named, and their lines in the report, with new items in the same place. Not while
# text is being selected in one of those sections or a row's menu is open: the row would change under the mouse.
# Sections above the part in view keep it still when they grow or shrink.
function Update-DetailCheckRows([string[]]$Checks, $Items) {
    $Items = @($Items)
    $Stacks = New-Object System.Collections.Generic.List[object]
    foreach ($I in @($script:Det.Items | Where-Object { $Checks -contains $_.Check }) + $Items) {
        $S = $script:Det.Sections[$I.Section]
        if ($S -and -not $Stacks.Contains($S)) { $Stacks.Add($S) }
    }
    $Focused = [System.Windows.Input.Keyboard]::FocusedElement
    foreach ($Stack in $Stacks) {
        if ($Stack.IsMouseOver -and [System.Windows.Input.Mouse]::LeftButton -eq 'Pressed') { return }
        if ($Stack.IsKeyboardFocusWithin -and $Focused -is [System.Windows.Controls.TextBox] -and $Focused.SelectionLength -gt 0) { return }
        foreach ($R in @($Stack.Children)) { if ($R.ContextMenu -and $R.ContextMenu.IsOpen) { return } }
    }
    $Scroll = $script:Det.DetailsScroll
    $Above = @(foreach ($Stack in $Stacks) {
        $Card = $Stack.Parent
        if ($Card.IsVisible -and $Card.TranslatePoint((New-Object System.Windows.Point 0, $Card.ActualHeight), $Scroll).Y -le 0) { @{ Card = $Card; Height = $Card.ActualHeight } }
    })
    $Retext = $false
    foreach ($Check in $Checks) {
        $New = @($Items | Where-Object { $_.Check -eq $Check })
        # The report: the check's items, where the first one was.
        $Index = -1
        for ($i = 0; $i -lt $script:Det.Items.Count; $i++) {
            if ($script:Det.Items[$i].Check -eq $Check) { if ($Index -lt 0) { $Index = $i }; $script:Det.Items.RemoveAt($i); $i-- }
        }
        if ($Index -lt 0) { $Index = $script:Det.Items.Count }
        if ($New) { $script:Det.Items.InsertRange($Index, [object[]]$New) }
        # The window: the check's rows. Rows stay in the page wherever they can, since making rows (their text boxes) is
        # what makes the window stall, and a row taken out and put back costs as much as a new one. Each new item takes
        # the old row of the same name in its section, in order; that row keeps its place and gets the new text. Rows
        # left over go, and only items without a row, or whose row changed in kind, get a new one, in their place.
        $Old = @(foreach ($S in @($script:Det.Sections.Values)) { foreach ($R in @($S.Children)) { if ($R -is [System.Windows.Controls.Grid] -and $R.Tag -and $R.Tag.Check -eq $Check) { $R } } })
        $Position = -1; $Stack = $null
        if ($Old) { $Stack = $Old[0].Parent; $Position = $Stack.Children.IndexOf($Old[0]) }
        $Pair = @{}; $Used = @{}; $Last = -1
        for ($i = 0; $i -lt $New.Count; $i++) {
            for ($j = $Last + 1; $j -lt $Old.Count; $j++) {
                if ($Old[$j].Tag.Section -eq $New[$i].Section -and $Old[$j].Tag.Name -ceq $New[$i].Name) { $Pair[$i] = $Old[$j]; $Used[$j] = $true; $Last = $j; break }
            }
        }
        for ($j = 0; $j -lt $Old.Count; $j++) { if (-not $Used[$j]) { Remove-DetailRow $Old[$j] } }
        $Prev = $null
        for ($i = 0; $i -lt $New.Count; $i++) {
            $NewItem = $New[$i]; $R = $Pair[$i]
            if ($R) {
                if ((Get-DetailItemsText $R.Tag) -ceq (Get-DetailItemsText $NewItem)) { $R.Tag = $NewItem; $Prev = $R; continue }
                if (Set-DetailRowText $R $NewItem) { $Retext = $true; $Prev = $R; continue }
                $At = $R.Parent.Children.IndexOf($R)
                Remove-DetailRow $R
            } else {
                $Target = $script:Det.Sections[$NewItem.Section]
                $At = if ($Prev -and $Target -and $Prev.Parent -eq $Target) { $Target.Children.IndexOf($Prev) + 1 } elseif ($Target -and $Target -eq $Stack) { $Position } else { -1 }
            }
            Add-DetailRow $NewItem # added at the end of its section
            $Target = $script:Det.Sections[$NewItem.Section]
            $Row = $Target.Children[$Target.Children.Count - 1]
            if ($At -ge 0 -and $At -lt $Target.Children.Count - 1) {
                $Target.Children.RemoveAt($Target.Children.Count - 1)
                $Target.Children.Insert($At, $Row)
            }
            $Prev = $Row
        }
    }
    if ($Retext -and "$($script:Det.DetailsSearch.Text)".Trim()) { Update-DetailFilter } # new text may match Find, or not
    Update-AttentionList
    if ($Above) {
        $script:Det.SectionsPanel.UpdateLayout()
        $Change = 0.0
        foreach ($A in $Above) { $Change += $A.Card.ActualHeight - $A.Height }
        if ($Change) { $Scroll.ScrollToVerticalOffset($Scroll.VerticalOffset + $Change) }
    }
}

# Puts a new item's text into its row as it is: making a row's text boxes again is what makes the window stall, so
# this is what live updates do most of the time. Only when the row is of the same kind: the same name and mark, a value,
# fields (labeled or not) and an explanation where it had them, the same links, no bar, map, key or button and no Worth
# a look line. Field lines are reused in order, with lines added or taken away to match. The row is checked against the
# old item before anything changes; $false when it has to be made again.
function Set-DetailRowText($Row, $New) {
    $Old = $Row.Tag
    if ($Old.Name -cne $New.Name -or $Old.Level -ne $New.Level -or $New.Level -in 'Problem', 'Warning') { return $false }
    if ([bool]$Old.Value -ne [bool]$New.Value -or [bool]$Old.Detail -ne [bool]$New.Detail) { return $false }
    foreach ($Part in 'Usage', 'Map', 'Probe', 'Action', 'RecoveryKey') { if ($Old.$Part -or $New.$Part) { return $false } }
    $OldFields = @($Old.Fields); $NewFields = @($New.Fields)
    if ([bool]$OldFields.Count -ne [bool]$NewFields.Count) { return $false }
    $Labeled = @($NewFields | Where-Object { $_.Label }).Count -gt 0
    if ($OldFields.Count -and (@($OldFields | Where-Object { $_.Label }).Count -gt 0) -ne $Labeled) { return $false }
    $Links = { param($Item) (@($OpenTargets | Where-Object { "$($Item.Value) $($Item.Detail)" -cmatch $_.Pattern }) | ForEach-Object { $_.Label }) -join '|' }
    if ((& $Links $Old) -cne (& $Links $New)) { return $false }

    # The parts of a field line (New-FieldRow): its label (when it has one), its text and its copy button.
    $Parts = {
        param($Line, [bool]$WithLabel, $Field)
        if ($Line -isnot [System.Windows.Controls.Border] -or $Line.Child -isnot [System.Windows.Controls.Grid]) { return $null }
        $Kids = @($Line.Child.Children)
        $Box = @($Kids | Where-Object { $_ -is [System.Windows.Controls.TextBox] })
        $Button = @($Kids | Where-Object { $_ -is [System.Windows.Controls.Button] -and $_.Tag -is [hashtable] })
        $Label = @($Kids | Where-Object { $_ -is [System.Windows.Controls.TextBlock] })
        if ($Box.Count -ne 1 -or $Button.Count -ne 1 -or $Label.Count -ne [int]$WithLabel -or $Box[0].Text -cne "$($Field.Value)") { return $null }
        if ($WithLabel -and $Label[0].Text -cne "$($Field.Label)") { return $null }
        @{ Line = $Line; Box = $Box[0]; Button = $Button[0]; Label = $(if ($WithLabel) { $Label[0] }) }
    }
    $Right = @($Row.Children | Where-Object { [System.Windows.Controls.Grid]::GetColumn($_) -eq 2 -and $_ -is [System.Windows.Controls.StackPanel] })
    if ($Right.Count -ne 1) { return $false }
    $Kids = @($Right[0].Children); $At = 0
    $ValueLine = $null; $List = $null; $DetailBox = $null; $Lines = @()
    if ($Old.Value) { $ValueLine = & $Parts $Kids[$At] $false @{ Value = $Old.Value }; $At++; if (-not $ValueLine) { return $false } }
    if ($OldFields.Count) {
        $List = $Kids[$At]; $At++
        if ($List -isnot [System.Windows.Controls.StackPanel] -or $List.Children.Count -ne $OldFields.Count) { return $false }
        $WithLabel = @($OldFields | Where-Object { $_.Label }).Count -gt 0
        $Lines = New-Object System.Collections.Generic.List[object]
        for ($i = 0; $i -lt $OldFields.Count; $i++) {
            $P = & $Parts $List.Children[$i] $WithLabel $OldFields[$i]
            if (-not $P) { return $false }
            $Lines.Add($P)
        }
    }
    if ($Old.Detail) {
        $DetailBox = $Kids[$At]
        if ($DetailBox -isnot [System.Windows.Controls.TextBox] -or $DetailBox.Text -cne $Old.Detail) { return $false }
    }

    # Field lines stay where they are; lines are added or taken away only when the number of fields changed (a labeled
    # line coming into or leaving the section's shared label column makes the whole section lay out again).
    # A line without a label whose text changed is made again in its place: with accessibility software listening (screen
    # readers, password managers and others), every text change is reported to it and can stall the window, while a new
    # line costs little. A labeled line keeps its place in the label column and gets the new text.
    $SetLine = {
        param($P, $Label, $Value, $Tip, [string]$Color = '#1F2328', [double]$Share = -1)
        if (-not $P.Label -and ($P.Box.Text -cne $Value -or [double]$P.Button.Tag.Share -ne $Share)) {
            $Panel = $P.Line.Parent
            $Index = $Panel.Children.IndexOf($P.Line)
            $Line = New-FieldRow '' $Value $Color 13 -NoLabel -Tip $Tip -Share $Share
            Set-TextBoxMenu $Line $Row.ContextMenu
            $Panel.Children.RemoveAt($Index)
            $Panel.Children.Insert($Index, $Line)
            return
        }
        if ($P.Box.Text -cne $Value) { $P.Box.Text = $Value }
        $P.Button.Tag.Value = $Value # what its copy button copies
        if ($P.Label -and $P.Label.Text -cne $Label) { $P.Label.Text = $Label; $P.Button.ToolTip = "Copy $Label" }
        if ("$($P.Line.ToolTip)" -cne $Tip) { $P.Line.ToolTip = $(if ($Tip) { $Tip } else { $null }) }
    }
    $ValueColor = if ($New.Level -in 'Problem', 'Warning') { $DetailLook[$New.Level].Color } else { '#1F2328' }
    if ($ValueLine) { & $SetLine $ValueLine '' "$($New.Value)" '' $ValueColor }
    for ($i = 0; $i -lt $NewFields.Count; $i++) {
        $F = $NewFields[$i]
        $FShare = if ($null -ne $F.Share) { [double]$F.Share } else { -1 }
        if ($i -lt $Lines.Count) { & $SetLine $Lines[$i] "$($F.Label)" "$($F.Value)" "$($F.Tip)" '#1F2328' $FShare; continue }
        $Line = New-FieldRow $F.Label $F.Value '#1F2328' 13 -NoLabel:(-not $Labeled) -Tip "$($F.Tip)" -Share $FShare
        Set-TextBoxMenu $Line $Row.ContextMenu
        [void]$List.Children.Add($Line)
    }
    while ($List -and $List.Children.Count -gt $NewFields.Count) { $List.Children.RemoveAt($List.Children.Count - 1) }
    if ($DetailBox -and $DetailBox.Text -cne $New.Detail) { $DetailBox.Text = $New.Detail }
    $NameBlock = @($Row.Children | Where-Object { [System.Windows.Controls.Grid]::GetColumn($_) -eq 1 -and $_ -is [System.Windows.Controls.TextBlock] })
    if ($NameBlock -and "$($NameBlock[0].ToolTip)" -cne "$($New.Tip)") { $NameBlock[0].ToolTip = $(if ($New.Tip) { $New.Tip } else { $null }) }
    $Row.Tag = $New
    return $true
}

# Takes a row out of its section, with its Worth a look line.
function Remove-DetailRow($Row) {
    $Row.Parent.Children.Remove($Row)
    foreach ($L in @($script:Det.AttentionList.Children | Where-Object { $_.Tag -eq $Row })) { $script:Det.AttentionList.Children.Remove($L) }
    Update-AttentionList
}

function Stop-DetailCollection {
    Stop-DetailLive
    Stop-SwitchProbe
    Stop-RunningAction
    $script:Det.Poll.Stop()
    $Shells = @($script:Det.Shells)
    $script:Det.Shells = @()
    foreach ($Shell in $Shells) { try { [void]$Shell.BeginStop($null, $null) } catch { } }
}

# The collector's checks in their order (its top-level Invoke-Check 'Name' lines): where each one's rows go.
function Get-DetailCheckOrder {
    $Ast = [System.Management.Automation.Language.Parser]::ParseInput($DiagnosticsScript, [ref]$null, [ref]$null)
    @(foreach ($S in $Ast.EndBlock.Statements) {
        if ($S -isnot [System.Management.Automation.Language.PipelineAst] -or $S.PipelineElements.Count -ne 1) { continue }
        $C = $S.PipelineElements[0]
        if ($C -is [System.Management.Automation.Language.CommandAst] -and $C.GetCommandName() -eq 'Invoke-Check' -and $C.CommandElements[1] -is [System.Management.Automation.Language.StringConstantExpressionAst]) { $C.CommandElements[1].Value }
    })
}

function Start-DetailCollection {
    Stop-DetailCollection
    $script:Det.SectionsPanel.Children.Clear()
    $script:Det.SectionLinks.Children.Clear()
    $script:Det.SectionNav.Visibility = 'Collapsed'
    $script:Det.CurrentLink = $null
    $script:Det.AttentionList.Children.Clear()
    $script:Det.AttentionPanel.Visibility = 'Collapsed'
    $script:Det.Items.Clear()
    $script:Det.Sections = @{}
    $script:Det.NavLinks = @{}
    $Target = $script:Det.Target
    $script:Det.Computer = if ($Target) { $Target.Name } else { $env:COMPUTERNAME }
    $script:Det.SystemDrive = $env:SystemDrive # (another computer's comes with its Hello)
    $script:Det.Window.Title = if ($Target) { "Windows Fix-Up - System details - $($Target.Name)" } else { 'Windows Fix-Up - System details' }
    Reset-GlanceTiles
    $script:Det.Timeline = $null; $script:Det.TimelineDay = $null; $script:Det.TimelineLimit = $TimelinePage
    Update-TimelineBadge; Update-Timeline
    # Each program's network traffic is counted from now on, for "Using the network now" (this computer only).
    if (-not $Target -and ('FixUpGui.NetTrace' -as [type])) { try { [void][FixUpGui.NetTrace]::Start() } catch { } }
    foreach ($B in 'DetailsRefresh', 'DetailsCopy', 'DetailsSave') { $script:Det[$B].IsEnabled = $false }
    $script:Det.DetailsProgress.Visibility = 'Visible'
    $script:Det.DetailsStatus.Text = 'Collecting... This takes a few seconds, up to half a minute on a slower computer.'
    $script:Det.Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    # Live updates and the buttons in the rows (switch port, program updates, connection test) work on this computer only.
    $script:Det.DetailsLive.Visibility = 'Collapsed'
    $Names = [string[]](Get-DetailCheckOrder)
    $script:Det.Order = @{}
    for ($i = 0; $i -lt $Names.Count; $i++) { if (-not $script:Det.Order.ContainsKey($Names[$i])) { $script:Det.Order[$Names[$i]] = $i } }
    $script:Det.SectionRank = @{}
    $script:Det.Seq = 0
    if ($Target) {
        # One runspace here, which reads the other computer (see $RemoteDetailScript); it says Done or Failed.
        $script:Det.DetailsStatus.Text = "Connecting to $($Target.Name)..."
        $Runspace = [runspacefactory]::CreateRunspace()
        $Runspace.Open()
        $Shell = [powershell]::Create()
        $Shell.Runspace = $Runspace
        [void]$Shell.AddScript($RemoteDetailScript).AddArgument($script:Det.Queue).AddArgument((Get-DetailCollector)).AddArgument($RemoteDetailWrapper).AddArgument((Get-RemoteConnection $Target)).AddArgument($RemoteOpenFunction)
        [void]$Shell.BeginInvoke()
        $script:Det.Shells = @($Shell)
        $script:Det.Workers = 0 # (until the Hello: there it runs a few side by side)
        $script:Det.Pending = 1
        $script:Det.Poll.Start()
        return
    }
    # The checks run side by side in a few workers: most of the time each one waits on Windows (WMI, the event logs),
    # so together they finish in a fraction of the time. Each worker goes down the list and takes the next check no
    # other worker has taken. Each row still goes where it would in check order.
    # Half as many as the processor has threads (2 to 6): more stopped making it faster, and a small computer stays usable.
    $Workers = if ($Names.Count -lt 8) { 1 } else { [Math]::Max(2, [Math]::Min(6, [int][Math]::Floor([Environment]::ProcessorCount / 2))) }
    $Claims = New-Object 'System.Collections.Concurrent.ConcurrentDictionary[string,bool]'
    $Collector = Get-DetailCollector
    $script:Det.Shells = @(for ($i = 0; $i -lt $Workers; $i++) {
        $Runspace = [runspacefactory]::CreateRunspace()
        $Runspace.Open()
        $Shell = [powershell]::Create()
        $Shell.Runspace = $Runspace
        [void]$Shell.AddScript($Collector).AddArgument($script:Det.Queue).AddArgument([string[]]@()).AddArgument($Claims)
        [void]$Shell.BeginInvoke()
        $Shell
    })
    $script:Det.Workers = $script:Det.Pending = $script:Det.Shells.Count
    $script:Det.Poll.Start()
}

# A new row, which Add-DetailRow put at the end of its section, moved to its place in check order (rows of the same
# check stay in the order they came), and its section to its place among the sections.
function Move-DetailRowToPlace($Item) {
    $Rank = $script:Det.Order[$Item.Check]
    if ($null -eq $Rank) { return }
    $Stack = $script:Det.Sections[$Item.Section]
    if (-not $Stack) { return }
    $Row = $Stack.Children[$Stack.Children.Count - 1]
    for ($i = 1; $i -lt $Stack.Children.Count - 1; $i++) {
        $Other = $Stack.Children[$i]
        if ($Other -isnot [System.Windows.Controls.Grid] -or -not $Other.Tag) { continue }
        $OtherRank = $script:Det.Order[$Other.Tag.Check]
        if ($null -ne $OtherRank -and $OtherRank -gt $Rank) {
            $Stack.Children.RemoveAt($Stack.Children.Count - 1)
            $Stack.Children.Insert($i, $Row)
            break
        }
    }
    # The section: placed by its first check that has rows.
    $Name = $Item.Section
    $Old = $script:Det.SectionRank[$Name]
    if ($null -ne $Old -and $Old -le $Rank) { return }
    $script:Det.SectionRank[$Name] = $Rank
    $Card = $Stack.Parent
    $Link = $script:Det.NavLinks[$Name]
    $At = @($script:Det.SectionRank.Keys | Where-Object { $_ -ne $Name -and $script:Det.SectionRank[$_] -lt $Rank }).Count
    $Panel = $script:Det.SectionsPanel
    if ($Panel.Children.IndexOf($Card) -ne $At) {
        $Panel.Children.Remove($Card)
        $Panel.Children.Insert([Math]::Min($At, $Panel.Children.Count), $Card)
    }
    if ($Link -and $script:Det.SectionLinks.Children.IndexOf($Link) -ne $At) {
        $script:Det.SectionLinks.Children.Remove($Link)
        $script:Det.SectionLinks.Children.Insert([Math]::Min($At, $script:Det.SectionLinks.Children.Count), $Link)
        Update-SectionNav
    }
}

# Once every worker is done: the report in check order, and Worth a look problems first, then in check order.
function Complete-DetailOrder {
    $RankOf = { param($I) $R = $script:Det.Order[$I.Check]; if ($null -eq $R) { 99999 } else { $R } }
    $Sorted = @($script:Det.Items | Sort-Object { & $RankOf $_ }, { [int]$_.Seq })
    $script:Det.Items.Clear()
    if ($Sorted) { $script:Det.Items.AddRange([object[]]$Sorted) }
    $Lines = @($script:Det.AttentionList.Children | Sort-Object { if ($_.Tag.Tag.Level -eq 'Problem') { 0 } else { 1 } }, { & $RankOf $_.Tag.Tag }, { [int]$_.Tag.Tag.Seq })
    $script:Det.AttentionList.Children.Clear()
    foreach ($L in $Lines) { [void]$script:Det.AttentionList.Children.Add($L) }
    Update-AttentionList
}

function Receive-DetailItem {
    $Msg = $null
    while ($script:Det.Queue.TryDequeue([ref]$Msg)) {
        $Where = if ($script:Det.Target) { " on $($script:Det.Computer)" } else { '' }
        if ($Msg.Kind -eq 'Section') { if ($script:Det.Workers -eq 1) { $script:Det.DetailsStatus.Text = "Collecting: $($Msg.Section)..." } }
        elseif ($Msg.Kind -eq 'Item') {
            $Msg.Seq = ++$script:Det.Seq
            # The row buttons would run on this computer, not on the one the row is about.
            if ($script:Det.Target) { $Msg.Probe = $null; $Msg.Action = $null }
            [void]$script:Det.Items.Add($Msg); Add-DetailRow $Msg; Move-DetailRowToPlace $Msg; Update-GlanceFromItem $Msg; Update-SectionBadge $Msg.Section
            if ($script:Det.Workers -gt 1) { $script:Det.DetailsStatus.Text = "Collecting$Where... $($script:Det.Items.Count) details so far." }
        }
        elseif ($Msg.Kind -eq 'Hello') {
            # The other computer answered: its own name (the one typed may be an address) and its Windows drive.
            if ($Msg.Computer) { $script:Det.Computer = "$($Msg.Computer)" }
            if ($Msg.Drive) { $script:Det.SystemDrive = "$($Msg.Drive)" }
            $script:Det.Workers = 2 # (a few side by side there: the status line counts the details)
            $script:Det.Glance.drive.Title.Text = "Drive $($script:Det.SystemDrive)"
            $script:Det.DetailsStatus.Text = "Collecting on $($script:Det.Computer)..."
        }
        elseif ($Msg.Kind -eq 'Glance') { $script:Det.RemoteGlance = $Msg; Update-GlanceLive }
        elseif ($Msg.Kind -eq 'Timeline') {
            $script:Det.Timeline = @{ Events = @($Msg.Events | Where-Object { $_ }); Total = [int]$Msg.Total }
            Update-TimelineBadge; Update-Timeline
        }
        elseif ($Msg.Kind -eq 'Failed') { Complete-RemoteFailure $Msg; return }
        elseif ($Msg.Kind -eq 'Done') {
            # Each worker says when it is done; the collection is done when all of them are.
            if (--$script:Det.Pending -gt 0) { continue }
            Complete-DetailOrder
            $script:Det.Poll.Stop()
            if (-not $script:Det.Timeline) { $script:Det.Timeline = @{ Events = @(); Failed = $true }; Update-Timeline } # (its check failed)
            $script:Det.DetailsProgress.Visibility = 'Collapsed'
            $Problems = @($script:Det.Items | Where-Object { $_.Level -eq 'Problem' }).Count
            $Warnings = @($script:Det.Items | Where-Object { $_.Level -eq 'Warning' }).Count
            $Tally = if ($Problems -or $Warnings) { "$Problems problem(s) and $Warnings warning(s), listed below." } else { 'Nothing looks wrong.' }
            $script:Det.DetailsStatus.Text = "Collected $((Get-Date).ToString('t')) on $($script:Det.Computer). $Tally"
            foreach ($B in 'DetailsRefresh', 'DetailsCopy', 'DetailsSave') { $script:Det[$B].IsEnabled = $true }
            if (-not $script:Det.Target) {
                $script:Det.DetailsLive.Visibility = 'Visible'
                Start-DetailLive
            }
        }
    }
}

function New-DetailText([string]$Text, [string]$Color = '#1F2328', [string]$Weight = 'Normal', [double]$Size = 13) {
    $T = New-Object System.Windows.Controls.TextBlock
    $T.Text = $Text
    $T.TextWrapping = 'Wrap'
    $T.Foreground = New-Brush $Color
    $T.FontSize = $Size
    $T.FontWeight = [System.Windows.FontWeights]::$Weight
    return $T
}

function New-DetailIcon([string]$Level) {
    $Look = $DetailLook[$Level]
    $I = New-Object System.Windows.Controls.TextBlock
    $I.Text = [string]$Look.Glyph
    $I.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
    $I.FontSize = 13
    $I.Foreground = New-Brush $Look.Color
    $I.VerticalAlignment = 'Top'
    $I.Margin = New-Object System.Windows.Thickness 0, 4, 8, 0 # lines up with the middle of the text beside it
    return $I
}

# Each section's icon (Segoe MDL2 Assets), in its heading and in the list on the left.
$SectionGlyphs = @{
    'Computer and Windows' = 0xE770; 'Startup and running programs' = 0xECAA; 'Processor and memory' = 0xE950
    'Power and sleep' = 0xE7E8; 'Drives' = 0xEDA2; 'Network' = 0xE968; 'Network connections' = 0xE71B
    'Security' = 0xEA18; 'Accounts and groups' = 0xE716; 'BitLocker drive encryption' = 0xE72E
    'Crashes and stability' = 0xE9D9; 'Devices and drivers' = 0xE772; 'Updates and recent changes' = 0xE895
    'Windows 11 compatibility' = 0xE73E; 'Apps, Office and Search' = 0xE71D
}
function New-SectionIcon([string]$Name, [double]$Size) {
    $I = New-Object System.Windows.Controls.TextBlock
    $I.Text = [string][char]$(if ($SectionGlyphs[$Name]) { $SectionGlyphs[$Name] } else { 0xE946 })
    $I.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
    $I.FontSize = $Size
    $I.Foreground = New-Brush '#0067C0'
    $I.VerticalAlignment = 'Top'
    return $I
}

# The count beside a section in the list on the left: its problems (red) or else its warnings (amber); none, no badge.
function Update-SectionBadge([string]$Section) {
    $Link = $script:Det.NavLinks[$Section]
    if (-not $Link) { return }
    $Mine = @($script:Det.Items | Where-Object { $_.Section -eq $Section })
    $Problems = @($Mine | Where-Object { $_.Level -eq 'Problem' }).Count
    $Warnings = @($Mine | Where-Object { $_.Level -eq 'Warning' }).Count
    $Badge = $Link.Resources['Badge']
    if (-not ($Problems + $Warnings)) { $Badge.Visibility = 'Collapsed'; return }
    $Badge.Child.Text = "$($Problems + $Warnings)"
    $Badge.Background = New-Brush $(if ($Problems) { '#B42318' } else { '#B54708' })
    $Badge.Child.Foreground = New-Brush $(if ($Problems) { '#FFF8F7' } else { '#FFFCF5' })
    $Badge.ToolTip = (@($(if ($Problems) { "$Problems problem(s)" }), $(if ($Warnings) { "$Warnings warning(s)" })) | Where-Object { $_ }) -join ', '
    $Badge.Visibility = 'Visible'
}

# --- At a glance: eight tiles under the title ---
# Processor, memory, drive activity and network traffic are read every 2 seconds while live updates are on (with a graph
# of the last 2 minutes of the processor, the drive and the network); the Windows drive's free space with them.
# Time since restart, security and the last update come from the collected items as they arrive, with the item's mark:
# a warning or problem tints the tile amber or red.
$GlanceLook = @{
    OK      = @{ Back = '#F3FAF3'; Edge = '#E7F4E7'; Accent = '#107C10' }
    Info    = @{ Back = '#FFFFFF'; Edge = '#E1E5EB'; Accent = '#0067C0' }
    Note    = @{ Back = '#FFFFFF'; Edge = '#E1E5EB'; Accent = '#0067C0' }
    Warning = @{ Back = '#FFFCF5'; Edge = '#FEF0C7'; Accent = '#B54708' }
    Problem = @{ Back = '#FFF8F7'; Edge = '#FECDCA'; Accent = '#B42318' }
}
$GlanceSparkPoints = 60

function New-GlanceTile([string]$Key, [int]$Glyph, [string]$Title, [switch]$Bar, [switch]$Spark) {
    $Card = New-Object System.Windows.Controls.Border
    $Card.CornerRadius = New-Object System.Windows.CornerRadius 8
    $Card.BorderThickness = New-Object System.Windows.Thickness 1
    $Card.Padding = New-Object System.Windows.Thickness 10, 8, 10, 8
    $Card.Margin = New-Object System.Windows.Thickness 4, 4, 4, 4
    $Stack = New-Object System.Windows.Controls.StackPanel
    $Head = New-Object System.Windows.Controls.StackPanel
    $Head.Orientation = 'Horizontal'
    $Icon = New-Object System.Windows.Controls.TextBlock
    $Icon.Text = [string][char]$Glyph
    $Icon.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
    $Icon.FontSize = 12
    $Icon.Margin = New-Object System.Windows.Thickness 0, 2, 6, 0
    [void]$Head.Children.Add($Icon)
    $Name = New-DetailText $Title '#6B7280' 'Normal' 12
    $Name.TextWrapping = 'NoWrap'; $Name.TextTrimming = 'CharacterEllipsis'
    [void]$Head.Children.Add($Name)
    [void]$Stack.Children.Add($Head)
    $Value = New-DetailText '...' '#1F2328' 'SemiBold' 17
    $Value.TextWrapping = 'NoWrap'; $Value.TextTrimming = 'CharacterEllipsis'
    $Value.FontFamily = $Window.FindResource('HeadingFont')
    $Value.Margin = New-Object System.Windows.Thickness 0, 2, 0, 0
    [void]$Stack.Children.Add($Value)
    $Sub = New-DetailText '' '#6B7280' 'Normal' 11
    $Sub.TextWrapping = 'NoWrap'; $Sub.TextTrimming = 'CharacterEllipsis'
    [void]$Stack.Children.Add($Sub)
    $Tile = @{ Key = $Key; Card = $Card; Icon = $Icon; Title = $Name; Value = $Value; Sub = $Sub; Level = 'Info' }
    if ($Bar) {
        # How full: a thin bar under the text.
        $Track = New-Object System.Windows.Controls.Grid
        $Track.Height = 4
        $Track.Margin = New-Object System.Windows.Thickness 0, 6, 0, 0
        $Back = New-Object System.Windows.Controls.Border
        $Back.CornerRadius = New-Object System.Windows.CornerRadius 2
        $Back.Background = New-Brush '#E5E7EB'
        [void]$Track.Children.Add($Back)
        $Fill = New-Object System.Windows.Controls.Border
        $Fill.CornerRadius = New-Object System.Windows.CornerRadius 2
        $Fill.HorizontalAlignment = 'Left'
        $Fill.Width = 0
        [void]$Track.Children.Add($Fill)
        [void]$Stack.Children.Add($Track)
        $Tile.Track = $Track; $Tile.Fill = $Fill
    }
    if ($Spark) {
        # The last few readings as a line, newest on the right; scaled 0-100%, or to the biggest reading (AutoScale).
        $Canvas = New-Object System.Windows.Controls.Canvas
        $Canvas.Height = 22
        $Canvas.Margin = New-Object System.Windows.Thickness 0, 4, 0, 0
        $Canvas.ClipToBounds = $true
        # A faint baseline across the tile, and the area under the line lightly filled.
        $Base = New-Object System.Windows.Shapes.Rectangle
        $Base.Height = 1
        $Base.Fill = New-Brush '#E5E7EB'
        [System.Windows.Controls.Canvas]::SetBottom($Base, 0)
        [void]$Canvas.Children.Add($Base)
        $Area = New-Object System.Windows.Shapes.Polygon
        $Area.Opacity = 0.18
        [void]$Canvas.Children.Add($Area)
        $Line = New-Object System.Windows.Shapes.Polyline
        $Line.StrokeThickness = 1.5
        $Line.StrokeLineJoin = 'Round'
        [void]$Canvas.Children.Add($Line)
        [void]$Stack.Children.Add($Canvas)
        $Tile.Canvas = $Canvas; $Tile.Line = $Line; $Tile.Area = $Area; $Tile.Base = $Base; $Tile.History = New-Object System.Collections.Generic.List[double]
        $Canvas.Tag = $Key
        $Canvas.Add_SizeChanged({ Update-GlanceSpark $script:Det.Glance[$this.Tag] })
    }
    $Card.Child = $Stack
    Set-GlanceLevel $Tile 'Info'
    # A click shows the row that explains the tile (Show-GlanceTarget); the edge turns blue under the mouse.
    $Card.Tag = $Key
    $Card.Cursor = [System.Windows.Input.Cursors]::Hand
    $Card.Add_MouseEnter({ $this.BorderBrush = New-Brush '#0067C0' })
    $Card.Add_MouseLeave({ $G = $script:Det.Glance[$this.Tag]; if ($G) { Set-GlanceLevel $G $G.Level } })
    $Card.Add_MouseLeftButtonUp({ Show-GlanceTarget $this.Tag })
    return $Tile
}

function Set-GlanceLevel($Tile, [string]$Level) {
    if (-not $GlanceLook[$Level]) { $Level = 'Info' }
    $Look = $GlanceLook[$Level]
    $Tile.Level = $Level
    $Tile.Card.Background = New-Brush $Look.Back
    $Tile.Card.BorderBrush = New-Brush $Look.Edge
    $Tile.Icon.Foreground = New-Brush $Look.Accent
    if ($Tile.Fill) { $Tile.Fill.Background = New-Brush $Look.Accent }
    if ($Tile.Line) { $Tile.Line.Stroke = New-Brush $Look.Accent; $Tile.Area.Fill = New-Brush $Look.Accent }
}

function Set-GlanceTile([string]$Key, [string]$Value, [string]$Sub, [string]$Level = 'Info', [double]$Share = -1, [string]$Tip = '') {
    $Tile = $script:Det.Glance[$Key]
    if (-not $Tile) { return }
    if ($Tile.Value.Text -cne $Value) { $Tile.Value.Text = $Value }
    if ($Tile.Sub.Text -cne $Sub) { $Tile.Sub.Text = $Sub }
    if ($Tile.Level -ne $Level) { Set-GlanceLevel $Tile $Level }
    $Tile.Card.ToolTip = (@($Tip, 'Click to see more.') | Where-Object { $_ }) -join "`n"
    if ($Tile.Fill -and $Share -ge 0) {
        $Width = $Tile.Track.ActualWidth
        if ($Width -gt 0) { $Tile.Fill.Width = [Math]::Max(2.0, [Math]::Min(1.0, $Share) * $Width) }
        $Tile.Share = $Share
    }
}

function Update-GlanceSpark($Tile) {
    if (-not $Tile -or -not $Tile.Canvas) { return }
    $W = $Tile.Canvas.ActualWidth; $H = $Tile.Canvas.Height
    $Points = New-Object System.Windows.Media.PointCollection
    $Count = $Tile.History.Count
    $Top = 100.0
    if ($Tile.AutoScale) { $Top = [double]$Tile.AutoScale; foreach ($V in $Tile.History) { if ($V -gt $Top) { $Top = $V } } }
    for ($i = 0; $i -lt $Count; $i++) {
        $X = $W - ($Count - 1 - $i) * ($W / ($GlanceSparkPoints - 1))
        $Y = 1 + ($H - 2) * (1 - [Math]::Min(1.0, $Tile.History[$i] / $Top))
        $Points.Add((New-Object System.Windows.Point $X, $Y))
    }
    $Tile.Line.Points = $Points
    $Tile.Base.Width = $W
    $Under = New-Object System.Windows.Media.PointCollection
    if ($Count -ge 2) {
        foreach ($P in $Points) { $Under.Add($P) }
        $Under.Add((New-Object System.Windows.Point $Points[$Count - 1].X, $H))
        $Under.Add((New-Object System.Windows.Point $Points[0].X, $H))
    }
    $Tile.Area.Points = $Under
}

function Initialize-GlanceTiles {
    $script:Det.Glance = @{}
    $Drive = $env:SystemDrive
    foreach ($T in @(
        (New-GlanceTile 'cpu' 0xE950 'Processor' -Spark),
        (New-GlanceTile 'mem' 0xE964 'Memory' -Bar),
        (New-GlanceTile 'disk' 0xE9D9 "Drive $Drive activity" -Spark),
        (New-GlanceTile 'net' 0xE968 'Network' -Spark),
        (New-GlanceTile 'drive' 0xEDA2 "Drive $Drive" -Bar),
        (New-GlanceTile 'restart' 0xE777 'Since restart'),
        (New-GlanceTile 'security' 0xEA18 'Security'),
        (New-GlanceTile 'updates' 0xE895 'Updates')
    )) {
        $script:Det.Glance[$T.Key] = $T
        [void]$script:Det.GlanceTiles.Children.Add($T.Card)
        if ($T.Track) { $T.Track.Add_SizeChanged({ param($Source) foreach ($G in $script:Det.Glance.Values) { if ($G.Track -eq $Source -and $null -ne $G.Share) { $G.Fill.Width = [Math]::Max(2.0, [Math]::Min(1.0, $G.Share) * $Source.ActualWidth) } } }) }
    }
    # The lines of drive activity and network scale to their biggest reading (at least 10 operations a second, and
    # 100 Kbps), so a quiet computer shows a low line rather than one that fills the tile.
    $script:Det.Glance.disk.AutoScale = 10
    $script:Det.Glance.net.AutoScale = 100e3
    Update-GlanceCompact
    # One row of eight when each tile has room for 150 pixels, otherwise two rows of four: the live readings, then the rest.
    $script:Det.GlanceTiles.Add_SizeChanged({ $Columns = if ($this.ActualWidth -ge 8 * 150) { 8 } else { 4 }; if ($this.Columns -ne $Columns) { $this.Columns = $Columns } })
    $script:Det.GlanceTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:Det.GlanceTimer.Interval = [TimeSpan]::FromSeconds(2)
    $script:Det.GlanceTimer.Add_Tick({ if ($script:Det.DetailsLive.IsChecked -or -not $script:Det.Glance.cpu.History.Count) { Update-GlanceLive } })
    Update-GlanceLive
    $script:Det.GlanceTimer.Start()
}

# The tiles that come from the collected items, back to "..." for a new collection.
function Reset-GlanceTiles {
    if (-not $script:Det.Glance) { return }
    $script:Det.GlanceFrom = @{}
    $script:Det.DriveLevel = $null
    foreach ($Key in 'restart', 'security', 'updates') { Set-GlanceTile $Key '...' '' 'Info' }
    # The processor, memory and drive tiles too when the computer changes (another one's, or this one again).
    $Remote = [bool]$script:Det.Target
    if ($Remote -or $script:Det.GlanceRemote) {
        foreach ($Key in 'cpu', 'mem', 'disk', 'net', 'drive') { Set-GlanceTile $Key '...' '' 'Info' }
        foreach ($Key in 'cpu', 'disk', 'net') {
            $Tile = $script:Det.Glance[$Key]
            $Tile.History.Clear(); Update-GlanceSpark $Tile
        }
        $script:Det.CpuTimes = $null; $script:Det.DiskTotals = $null; $script:Det.NetTotals = $null
        $script:Det.Glance.drive.Title.Text = "Drive $($script:Det.SystemDrive)"
    }
    $script:Det.GlanceRemote = $Remote
    $script:Det.RemoteGlance = $null
    Update-GlanceCompact
}

# Another computer's processor, memory and Windows drive: read there once, when the collection starts (its Glance).
function Update-GlanceRemote {
    $G = $script:Det.RemoteGlance
    if (-not $G) { return }
    $Tip = "Read on $($script:Det.Computer) when the details were collected."
    # Drive activity and network traffic are rates, read every 2 seconds: only on this computer.
    foreach ($Key in 'disk', 'net') { Set-GlanceTile $Key '-' 'This computer only' 'Info' -Tip 'Shown only when System details is open on this computer.' }
    if ($null -ne $G.Cpu) {
        $Level = if ($G.Cpu -ge 90) { 'Warning' } else { 'Info' }
        Set-GlanceTile 'cpu' "$($G.Cpu)%" "$($G.Threads) threads" $Level -Tip "How busy the processor was. $Tip"
    }
    if ($G.MemTotal) {
        $Used = [double]$G.MemTotal - [double]$G.MemFree
        $Share = $Used / $G.MemTotal
        $Level = if ($Share -ge 0.9) { 'Warning' } else { 'Info' }
        Set-GlanceTile 'mem' "$([Math]::Round($Share * 100))%" "$(Format-SizeText $Used) of $(Format-SizeText $G.MemTotal)" $Level $Share "Memory in use. $Tip"
    }
    if ($G.DriveSize) {
        $Free = [double]$G.DriveFree; $Size = [double]$G.DriveSize
        $Level = if ($Free -lt 5GB) { 'Problem' } elseif ($Free -lt 15GB -or $Free / $Size -lt 0.1) { 'Warning' } else { 'Info' }
        if ($script:Det.DriveLevel -eq 'Problem' -or ($script:Det.DriveLevel -eq 'Warning' -and $Level -eq 'Info')) { $Level = $script:Det.DriveLevel }
        Set-GlanceTile 'drive' (Format-SizeText $Free) "free of $(Format-SizeText $Size)" $Level (1 - $Free / $Size) "Free space on the Windows drive. Windows needs about 10 GB for updates and repairs. $Tip"
    }
}

# Processor (busy share of the time since the last reading), memory in use and the Windows drive's free space.
function Update-GlanceLive {
    if ($script:Det.Window.WindowState -eq 'Minimized') { return }
    if ($script:Det.GlanceRemote) { Update-GlanceRemote; return }
    $Idle = [long]0; $Kernel = [long]0; $User = [long]0
    if ([FixUpGui.Meter]::GetSystemTimes([ref]$Idle, [ref]$Kernel, [ref]$User)) {
        $Prev = $script:Det.CpuTimes
        $script:Det.CpuTimes = @($Idle, ($Kernel + $User))
        if ($Prev) {
            $Total = ($Kernel + $User) - $Prev[1]
            if ($Total -gt 0) {
                $Busy = [Math]::Round(100 * (1 - ($Idle - $Prev[0]) / $Total))
                $Busy = [Math]::Max(0.0, [Math]::Min(100.0, $Busy))
                $Tile = $script:Det.Glance.cpu
                $Tile.History.Add($Busy)
                while ($Tile.History.Count -gt $GlanceSparkPoints) { $Tile.History.RemoveAt(0) }
                $Recent = @($Tile.History | Select-Object -Last 15)
                $Average = ($Recent | Measure-Object -Average).Average
                $Level = if ($Recent.Count -ge 10 -and $Average -ge 90) { 'Warning' } else { 'Info' }
                Set-GlanceTile 'cpu' "$Busy%" "$([Environment]::ProcessorCount) threads" $Level -Tip 'How busy the processor is, read every 2 seconds while live updates are on. The line shows the last 2 minutes.'
                Update-GlanceSpark $Tile
            }
        } else { Set-GlanceTile 'cpu' '...' "$([Environment]::ProcessorCount) threads" }
    }
    $Mem = [FixUpGui.Meter]::Memory()
    if ($Mem.TotalPhys) {
        $Used = [double]($Mem.TotalPhys - $Mem.AvailPhys)
        $Share = $Used / $Mem.TotalPhys
        $Level = if ($Share -ge 0.9) { 'Warning' } else { 'Info' }
        Set-GlanceTile 'mem' "$([Math]::Round($Share * 100))%" "$(Format-SizeText $Used) of $(Format-SizeText $Mem.TotalPhys)" $Level $Share 'Memory in use. Over 90% for long, Windows slows down: close programs or add memory.'
    }
    Update-GlanceDisk
    Update-GlanceNetwork
    try {
        $Info = New-Object System.IO.DriveInfo $env:SystemDrive
        $Free = [double]$Info.AvailableFreeSpace; $Size = [double]$Info.TotalSize
        $Level = if ($Free -lt 5GB) { 'Problem' } elseif ($Free -lt 15GB -or $Free / $Size -lt 0.1) { 'Warning' } else { 'Info' }
        # The Drives section's own verdict on this drive, when it is worse.
        if ($script:Det.DriveLevel -eq 'Problem' -or ($script:Det.DriveLevel -eq 'Warning' -and $Level -eq 'Info')) { $Level = $script:Det.DriveLevel }
        Set-GlanceTile 'drive' (Format-SizeText $Free) "free of $(Format-SizeText $Size)" $Level (1 - $Free / $Size) 'Free space on the Windows drive. Windows needs about 10 GB for updates and repairs.'
    } catch { }
}

# Adds a reading to a tile's line, keeping the last 2 minutes.
function Add-GlanceReading($Tile, [double]$Value) {
    $Tile.History.Add($Value)
    while ($Tile.History.Count -gt $GlanceSparkPoints) { $Tile.History.RemoveAt(0) }
    Update-GlanceSpark $Tile
}

# The Windows drive's activity since the last reading: reads and writes a second (IOPS), how much, and how busy it was.
function Update-GlanceDisk {
    $Now = $null
    try { $Now = [FixUpGui.Meter]::DiskTotals($env:SystemDrive) } catch { }
    if (-not $Now) { Set-GlanceTile 'disk' '-' 'Not available' 'Info' -Tip 'Windows did not give the activity of this drive.'; return }
    $Prev = $script:Det.DiskTotals
    $script:Det.DiskTotals = $Now
    if (-not $Prev) { Set-GlanceTile 'disk' '...' ''; return }
    $Seconds = ($Now[5] - $Prev[5]) / 1e7
    if ($Seconds -le 0.2) { return }
    $Ops = [Math]::Max(0.0, (($Now[3] + $Now[4]) - ($Prev[3] + $Prev[4])) / $Seconds)
    $Read = [Math]::Max(0.0, ($Now[0] - $Prev[0]) / $Seconds)
    $Written = [Math]::Max(0.0, ($Now[1] - $Prev[1]) / $Seconds)
    $Busy = [Math]::Round([Math]::Max(0.0, [Math]::Min(100.0, 100 * (1 - (($Now[2] - $Prev[2]) / 1e7) / $Seconds))))
    $Tile = $script:Det.Glance.disk
    Add-GlanceReading $Tile $Ops
    # Busy nearly all the time for a while: the drive is what the computer is waiting for.
    if (-not $Tile.Busy) { $Tile.Busy = New-Object System.Collections.Generic.List[double] }
    $Tile.Busy.Add($Busy)
    while ($Tile.Busy.Count -gt 15) { $Tile.Busy.RemoveAt(0) }
    $Level = if ($Tile.Busy.Count -ge 10 -and ($Tile.Busy | Measure-Object -Average).Average -ge 90) { 'Warning' } else { 'Info' }
    $Rate = { param([double]$Bytes) if ($Bytes -ge 1GB) { '{0:N1} GB/s' -f ($Bytes / 1GB) } elseif ($Bytes -ge 1MB) { '{0:N1} MB/s' -f ($Bytes / 1MB) } else { '{0:N0} KB/s' -f ($Bytes / 1KB) } }
    $Tip = "Drive $($env:SystemDrive) right now: $([Math]::Round($Ops)) reads and writes a second (IOPS), $(& $Rate $Read) read and $(& $Rate $Written) written. Busy $Busy% of the time.`nRead every 2 seconds while live updates are on; the line shows the last 2 minutes. Busy near 100% for long means the computer is waiting for the drive: see Drives."
    Set-GlanceTile 'disk' "$([Math]::Round($Ops).ToString('N0')) IOPS" "$(& $Rate ($Read + $Written)), $Busy% busy" $Level -Tip $Tip
}

# Network traffic since the last reading, in and out, on the adapters that reach the internet (those with a gateway:
# a virtual switch's adapter carries the same traffic as the network card under it, so adding up all of them would
# count it twice). The list of adapters is read again every 30 seconds, for a cable plugged in or Wi-Fi changed.
function Format-BitRate([double]$Bits) {
    if ($Bits -ge 1e9) { '{0:N2} Gbps' -f ($Bits / 1e9) } elseif ($Bits -ge 1e6) { '{0:N1} Mbps' -f ($Bits / 1e6) } else { '{0:N0} Kbps' -f ($Bits / 1e3) }
}
function Update-GlanceNetwork {
    $Clock = [Diagnostics.Stopwatch]::GetTimestamp()
    if (-not $script:Det.NetAdapters -or ($Clock - $script:Det.NetAdaptersAt) / [Diagnostics.Stopwatch]::Frequency -gt 30) {
        $script:Det.NetAdapters = @(try { [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces() | Where-Object {
            $_.OperationalStatus -eq 'Up' -and $_.NetworkInterfaceType -notin 'Loopback', 'Tunnel' -and @($_.GetIPProperties().GatewayAddresses | Where-Object { -not $_.Address.Equals([Net.IPAddress]::Any) -and -not $_.Address.Equals([Net.IPAddress]::IPv6Any) }).Count
        } } catch { })
        $script:Det.NetAdaptersAt = $Clock
    }
    $Now = @{}
    foreach ($A in $script:Det.NetAdapters) { try { $S = $A.GetIPStatistics(); $Now[$A.Id] = @([double]$S.BytesReceived, [double]$S.BytesSent) } catch { } }
    $Prev = $script:Det.NetTotals
    $script:Det.NetTotals = @{ At = $Clock; Adapters = $Now }
    if (-not $Now.Count) { Set-GlanceTile 'net' 'Not connected' '' 'Info' -Tip 'No network adapter that reaches the internet is connected.'; return }
    if (-not $Prev) { Set-GlanceTile 'net' '...' ''; return }
    $Seconds = ($Clock - $Prev.At) / [Diagnostics.Stopwatch]::Frequency
    if ($Seconds -le 0.2) { return }
    $In = 0.0; $Out = 0.0
    foreach ($Id in $Now.Keys) {
        $Was = $Prev.Adapters[$Id]
        if (-not $Was) { continue } # (new since the last reading: from the next one)
        $In += [Math]::Max(0.0, $Now[$Id][0] - $Was[0]); $Out += [Math]::Max(0.0, $Now[$Id][1] - $Was[1])
    }
    $In = 8 * $In / $Seconds; $Out = 8 * $Out / $Seconds
    Add-GlanceReading $script:Det.Glance.net ($In + $Out)
    $Names = ($script:Det.NetAdapters | ForEach-Object { $_.Name }) -join ', '
    Set-GlanceTile 'net' "$(Format-BitRate $In) in" "$(Format-BitRate $Out) out" 'Info' -Tip "Network traffic right now: $(Format-BitRate $In) coming in (downloads) and $(Format-BitRate $Out) going out (uploads), on $Names.`nRead every 2 seconds while live updates are on; the line shows both together over the last 2 minutes. Network connections lists the programs using the network."
}

# A collected item that one of the tiles shows.
function Update-GlanceFromItem($Item) {
    if (-not $script:Det.Glance) { return }
    $Short = { param([string]$Text) ($Text -replace '\s*\(.*$', '').Trim() }
    if ($Item.Name -like "Drive $($script:Det.SystemDrive)*") { $script:Det.DriveLevel = "$($Item.Level)"; Update-GlanceLive; return }
    switch ($Item.Name) {
        'Time since restart' {
            # "23 days 4 hours (since 12/3/2026 8:12 AM)": "23 days", and the date under it.
            $Long = & $Short $Item.Value
            $Big = if ($Long -match '^(\d+\s+\S+)') { $Matches[1] } else { $Long }
            $Since = if ($Item.Value -match '\(since (\S+)') { "since $($Matches[1])" } else { '' }
            Set-GlanceTile 'restart' $Big $Since $Item.Level -Tip ((@($Item.Value, $Item.Detail) | Where-Object { $_ }) -join "`n")
        }
        'Last update installed' {
            $Ago = if ($Item.Value -match '\(([^)]+)\)') { $Matches[1] } else { "$($Item.Value)" }
            Set-GlanceTile 'updates' $Ago "last on $(& $Short $Item.Value)" $Item.Level -Tip ((@($Item.Value, $Item.Detail) | Where-Object { $_ }) -join "`n")
        }
        { $_ -in 'Antivirus', 'Firewall', 'Microsoft Defender' } {
            # The worst of the three, with the antivirus's name.
            if (-not $script:Det.GlanceFrom) { $script:Det.GlanceFrom = @{} }
            $script:Det.GlanceFrom[$Item.Name] = $Item
            $Order = @('Problem', 'Warning', 'Note', 'OK', 'Info')
            $Parts = @($script:Det.GlanceFrom.Values)
            $Worst = @($Parts | Sort-Object { $L = [array]::IndexOf($Order, "$($_.Level)"); if ($L -lt 0) { 9 } else { $L } })[0]
            $Av = $script:Det.GlanceFrom['Antivirus']
            $Level = if ($Worst.Level -in 'Problem', 'Warning') { $Worst.Level } elseif (@($Parts | Where-Object { $_.Level -eq 'OK' }).Count) { 'OK' } else { 'Info' }
            $Text = switch ($Level) { 'Problem' { 'At risk' } 'Warning' { 'Check' } default { 'Protected' } }
            $Sub = if ($Level -in 'Problem', 'Warning') { "$($Worst.Name): $($Worst.Value)" } elseif ($Av) { "$($Av.Value)" } else { '' }
            Set-GlanceTile 'security' $Text $Sub $Level -Tip ((@($Parts | ForEach-Object { "$($_.Name): $($_.Value)" })) -join "`n")
        }
    }
}

# What each tile shows when clicked: the row that explains it (the worst, if several match), or its section while
# that row is not there yet.
$GlanceTargets = @{
    cpu      = @{ Rows = @('Using the processor now'); Section = 'Startup and running programs' }
    mem      = @{ Rows = @('Using the most memory'); Section = 'Startup and running programs' }
    disk     = @{ Rows = @('Reading and writing the most'); Section = 'Startup and running programs' }
    net      = @{ Rows = @('Using the network now'); Section = 'Network connections' }
    drive    = @{ Rows = @('What fills the Windows drive'); Section = 'Drives' }
    restart  = @{ Rows = @('Time since restart'); Section = 'Computer and Windows' }
    security = @{ Rows = @('Antivirus', 'Firewall', 'Microsoft Defender'); Section = 'Security' }
    updates  = @{ Rows = @('Last update installed'); Section = 'Updates and recent changes' }
}
function Show-GlanceTarget([string]$Key) {
    $Target = $GlanceTargets[$Key]
    if (-not $Target) { return }
    Show-DetailView 'Details'
    Show-DetailRow (@($Target.Rows) + @(if ($Key -eq 'drive') { "Drive $($script:Det.SystemDrive)*" })) $Target.Section
}
# Scrolls to the row with one of these names (wildcards allowed; the worst, if several match, then the first name's) and
# lights it up for a moment; or, while that row is not there, to the section.
function Show-DetailRow([string[]]$Names, [string]$Section) {
    $Rows = @(foreach ($Card in @($script:Det.SectionsPanel.Children)) {
        foreach ($Row in @($Card.Child.Children)) {
            if ($Row -is [System.Windows.Controls.Grid] -and $Row.Tag -and @($Names | Where-Object { "$($Row.Tag.Name)" -like $_ })) { $Row }
        }
    })
    $Order = @('Problem', 'Warning')
    $Row = @($Rows | Sort-Object { $L = [array]::IndexOf($Order, "$($_.Tag.Level)"); if ($L -lt 0) { 9 } else { $L } }, { $Name = "$($_.Tag.Name)"; [array]::IndexOf($Names, @($Names | Where-Object { $Name -like $_ })[0]) })[0]
    if (-not $Row) {
        $Stack = if ($Section) { $script:Det.Sections[$Section] }
        if ($Stack) { Show-DetailSection $Stack.Parent }
        return
    }
    if (-not $Row.IsVisible) { $script:Det.DetailsSearch.Text = ''; $script:Det.Window.UpdateLayout() } # (hidden by Find in details)
    $Top = $Row.TranslatePoint((New-Object System.Windows.Point 0, 0), $script:Det.SectionsPanel).Y
    $script:Det.DetailsScroll.ScrollToVerticalOffset([Math]::Max([double]0, $Top - 8))
    # A light blue that fades, so the eye finds the row.
    $Brush = (New-Brush '#E8F1FB').Clone()
    $Row.Background = $Brush
    $Fade = New-Object System.Windows.Media.Animation.ColorAnimation
    $Fade.To = [System.Windows.Media.Color]::FromArgb(0, $Brush.Color.R, $Brush.Color.G, $Brush.Color.B)
    $Fade.BeginTime = [TimeSpan]::FromSeconds(0.8)
    $Fade.Duration = New-Object System.Windows.Duration ([TimeSpan]::FromSeconds(1.2))
    $Brush.BeginAnimation([System.Windows.Media.SolidColorBrush]::ColorProperty, $Fade)
}

function Get-DetailSection([string]$Name) {
    if ($script:Det.Sections[$Name]) { return $script:Det.Sections[$Name] }
    $Card = New-Object System.Windows.Controls.Border
    $Card.Background = New-Brush '#FFFFFF'
    $Card.BorderBrush = New-Brush '#E1E5EB'
    $Card.BorderThickness = New-Object System.Windows.Thickness 1
    $Card.CornerRadius = New-Object System.Windows.CornerRadius 10
    $Card.Padding = New-Object System.Windows.Thickness 18, 12, 18, 12
    $Card.Margin = New-Object System.Windows.Thickness 0, 0, 0, 10
    $Stack = New-Object System.Windows.Controls.StackPanel
    [System.Windows.Controls.Grid]::SetIsSharedSizeScope($Stack, $true) # the rows' field labels share one column width
    # The heading: the section's icon and name.
    $Title = New-Object System.Windows.Controls.StackPanel
    $Title.Orientation = 'Horizontal'
    $Title.Margin = New-Object System.Windows.Thickness 0, 0, 0, 6
    $TitleIcon = New-SectionIcon $Name 15
    $TitleIcon.Margin = New-Object System.Windows.Thickness 0, 2, 10, 0
    [void]$Title.Children.Add($TitleIcon)
    $TitleText = New-DetailText $Name '#1F2328' 'SemiBold' 15
    $TitleText.FontFamily = $Window.FindResource('HeadingFont')
    [void]$Title.Children.Add($TitleText)
    [void]$Stack.Children.Add($Title)
    $Card.Child = $Stack
    [void]$script:Det.SectionsPanel.Children.Add($Card)
    $script:Det.Sections[$Name] = $Stack
    if ($script:Det.SectionLinks) { Add-SectionLink $Name $Card }
    return $Stack
}

# A link to a section, in the list on the left: a click scrolls the section to the top.
function Add-SectionLink([string]$Name, $Card) {
    $Link = New-Object System.Windows.Controls.Border
    $Link.Background = [System.Windows.Media.Brushes]::Transparent
    $Link.CornerRadius = New-Object System.Windows.CornerRadius 6
    $Link.Padding = New-Object System.Windows.Thickness 10, 5, 8, 6
    $Link.Margin = New-Object System.Windows.Thickness 0, 0, 0, 1
    $Link.Cursor = [System.Windows.Input.Cursors]::Hand
    # The section's icon, its name, and on the right how many warnings and problems it has (Update-SectionBadge).
    $Row = New-Object System.Windows.Controls.DockPanel
    $Icon = New-SectionIcon $Name 13
    $Icon.Margin = New-Object System.Windows.Thickness 0, 2, 9, 0
    $Icon.Foreground = New-Brush '#6B7280'
    [System.Windows.Controls.DockPanel]::SetDock($Icon, 'Left')
    [void]$Row.Children.Add($Icon)
    $Badge = New-Object System.Windows.Controls.Border
    $Badge.CornerRadius = New-Object System.Windows.CornerRadius 8
    $Badge.Padding = New-Object System.Windows.Thickness 6, 0, 6, 1
    $Badge.Margin = New-Object System.Windows.Thickness 6, 1, 0, 0
    $Badge.VerticalAlignment = 'Top'
    $Badge.Visibility = 'Collapsed'
    $Badge.Child = New-DetailText '' '#FFFFFF' 'SemiBold' 11
    [System.Windows.Controls.DockPanel]::SetDock($Badge, 'Right')
    [void]$Row.Children.Add($Badge)
    # The name takes the room it needs in semibold, as when its section is the one being read, so highlighting it
    # never moves it to a second line. A hidden semibold copy under it keeps that room.
    $Text = New-DetailText $Name '#374151' 'Normal' 13
    $Room = New-DetailText $Name '#374151' 'SemiBold' 13
    $Room.Visibility = 'Hidden'
    $Names = New-Object System.Windows.Controls.Grid
    [void]$Names.Children.Add($Room)
    [void]$Names.Children.Add($Text)
    [void]$Row.Children.Add($Names)
    $Link.Child = $Row
    $Link.Resources['Text'] = $Text
    $Link.Resources['Icon'] = $Icon
    $Link.Resources['Badge'] = $Badge
    $Link.Tag = $Card
    $script:Det.NavLinks[$Name] = $Link
    $Link.Add_MouseEnter({ if ($this -ne $script:Det.CurrentLink) { $this.Background = New-Brush '#F3F6FA' } })
    $Link.Add_MouseLeave({ if ($this -ne $script:Det.CurrentLink) { $this.Background = [System.Windows.Media.Brushes]::Transparent } })
    $Link.Add_MouseLeftButtonUp({ Show-DetailSection $this.Tag })
    [void]$script:Det.SectionLinks.Children.Add($Link)
    $script:Det.SectionNav.Visibility = 'Visible'
    if (-not $script:Det.CurrentLink) { Update-SectionNav }
}

# Highlights the link of the section being read: the first one shown whose end is still below the top of the view.
function Update-SectionNav {
    $Scroll = $script:Det.DetailsScroll
    $Current = $null
    foreach ($Link in @($script:Det.SectionLinks.Children)) {
        $Card = $Link.Tag
        if ($Card.Visibility -ne 'Visible') { continue }
        if ($Card.TranslatePoint((New-Object System.Windows.Point 0, $Card.ActualHeight), $Scroll).Y -gt 24) { $Current = $Link; break }
    }
    if ($Current -eq $script:Det.CurrentLink) { return }
    foreach ($Link in @($script:Det.CurrentLink, $Current)) {
        if (-not $Link) { continue }
        $On = $Link -eq $Current
        $Link.Background = if ($On) { New-Brush '#E8F1FB' } else { [System.Windows.Media.Brushes]::Transparent }
        $Link.Resources['Text'].Foreground = New-Brush $(if ($On) { '#0067C0' } else { '#374151' })
        $Link.Resources['Text'].FontWeight = [System.Windows.FontWeights]::$(if ($On) { 'SemiBold' } else { 'Normal' })
        $Link.Resources['Icon'].Foreground = New-Brush $(if ($On) { '#0067C0' } else { '#6B7280' })
    }
    $script:Det.CurrentLink = $Current
}
function Show-DetailSection($Card) {
    $Scroll = $script:Det.DetailsScroll
    $Top = $Card.TranslatePoint((New-Object System.Windows.Point 0, 0), $script:Det.SectionsPanel).Y
    $Scroll.ScrollToVerticalOffset([Math]::Max([double]0, $Top))
}

# A BitLocker recovery key: hidden until Show key, and Copy key puts it on the clipboard. It is never in the report.
function New-RecoveryKeyPanel([string]$Key) {
    $Panel = New-Object System.Windows.Controls.StackPanel
    $Panel.Margin = New-Object System.Windows.Thickness 0, 4, 0, 2
    $Text = New-Object System.Windows.Controls.TextBox
    $Text.IsReadOnly = $true
    $Text.BorderThickness = New-Object System.Windows.Thickness 0
    $Text.Background = [System.Windows.Media.Brushes]::Transparent
    $Text.Foreground = New-Brush '#1F2328'
    $Text.FontFamily = New-Object System.Windows.Media.FontFamily 'Cascadia Mono, Consolas'
    $Text.FontSize = 14
    $Text.Padding = New-Object System.Windows.Thickness 0
    $Text.Text = $Key -replace '[A-Za-z0-9]', [string][char]0x2022
    [void]$Panel.Children.Add($Text)
    $Buttons = New-Object System.Windows.Controls.StackPanel
    $Buttons.Orientation = 'Horizontal'
    $Buttons.Margin = New-Object System.Windows.Thickness 0, 6, 0, 0
    $Show = New-Object System.Windows.Controls.Button
    $Show.Content = 'Show key'; $Show.Padding = New-Object System.Windows.Thickness 12, 4, 12, 4; $Show.MinWidth = 0; $Show.Margin = New-Object System.Windows.Thickness 0
    $Show.Tag = @{ Text = $Text; Key = $Key }
    $Show.Add_Click({ Switch-RecoveryKeyShown $this })
    $Copy = New-Object System.Windows.Controls.Button
    $Copy.Content = 'Copy key'; $Copy.Padding = New-Object System.Windows.Thickness 12, 4, 12, 4; $Copy.MinWidth = 0
    $Copy.ToolTip = 'Puts the key on the clipboard, to paste into a password manager, a note or a document you print. It is kept out of clipboard history.'
    $Copy.Tag = $Key
    $Copy.Add_Click({ Copy-RecoveryKey $this })
    [void]$Buttons.Children.Add($Show)
    [void]$Buttons.Children.Add($Copy)
    [void]$Panel.Children.Add($Buttons)
    return $Panel
}

function Switch-RecoveryKeyShown($Button) {
    $State = $Button.Tag
    if ($Button.Content -eq 'Show key') {
        $State.Text.Text = $State.Key
        $Button.Content = 'Hide key'
    } else {
        $State.Text.Text = $State.Key -replace '[A-Za-z0-9]', [string][char]0x2022
        $Button.Content = 'Show key'
    }
}

# Puts text on the clipboard. -Private marks it so that Windows keeps it out of clipboard history (Win+V) and cloud
# clipboard sync: for keys.
function Copy-Text([string]$Text, [switch]$Private) {
    $Data = New-Object System.Windows.DataObject
    $Data.SetData([System.Windows.DataFormats]::UnicodeText, $Text)
    if ($Private) {
        foreach ($Format in 'CanIncludeInClipboardHistory', 'CanUploadToCloudClipboard') {
            $Data.SetData($Format, (New-Object System.IO.MemoryStream (, [BitConverter]::GetBytes([int]0))))
        }
    }
    [System.Windows.Clipboard]::SetDataObject($Data, $true)
}

function Copy-RecoveryKey($Button) {
    try {
        Copy-Text ([string]$Button.Tag) -Private
        $Button.Content = 'Copied'
    } catch {
        Show-Message "$($_.Exception.Message)`n`nClick Show key and write it down instead." -Icon Warning -Title 'The key could not be copied' | Out-Null
    }
}

# --- Switch port and VLAN ---
# Office switches announce themselves on each port every 30 or 60 seconds, with LLDP (most makers) or CDP (Cisco): the
# switch's name, the port, and the port's VLAN. Windows has no tool that shows these, but Packet Monitor (pktmon, part
# of Windows 10 2004 and later) can capture them. This runs in the background: capture for 32 seconds, look, and if
# nothing came, another 33 (CDP comes every 60). It needs administrator rights, and leaves Packet Monitor as it found
# it: it removes its own filters. When another program's filters or capture are there it stops and shows what it can
# find out about them (Packet Monitor does not record who set them up), and runs anyway only when asked to (Force).
# Its own filters left from a search that was cut off (the window was killed) are removed without asking.
$SwitchProbeScript = @'
$ErrorActionPreference = 'Continue' # (with SilentlyContinue, Windows PowerShell drops what pktmon writes to stderr)

function Get-Text([byte[]]$F, [int]$At, [int]$Count) {
    if ($Count -le 0 -or $At + $Count -gt $F.Length) { return '' }
    return ([Text.Encoding]::UTF8.GetString($F, $At, $Count) -replace '[\x00-\x09\x0B-\x1F]+', ' ').Trim() # (keeps line breaks, for the model's first line)
}
# An LLDP chassis or port ID: a subtype byte, then a name or a MAC address.
function Get-Id([byte[]]$F, [int]$At, [int]$Count) {
    $Bytes = @($F[($At + 1)..($At + $Count - 1)])
    if ($Count -eq 7 -and @($Bytes | Where-Object { $_ -lt 32 -or $_ -gt 126 }).Count) { return (($Bytes | ForEach-Object { '{0:X2}' -f $_ }) -join '-') }
    return (Get-Text $F ($At + 1) ($Count - 1))
}
function Read-Lldp([byte[]]$F, [int]$At) {
    $R = @{ VlanNames = @() }
    while ($At + 2 -le $F.Length) {
        $Head = ([int]$F[$At] -shl 8) -bor $F[$At + 1]
        $Type = $Head -shr 9; $Count = $Head -band 0x1FF; $V = $At + 2
        if ($Type -eq 0 -or $V + $Count -gt $F.Length) { break }
        if ($Type -eq 1) { $R.Chassis = Get-Id $F $V $Count }
        elseif ($Type -eq 2) { $R.Port = Get-Id $F $V $Count }
        elseif ($Type -eq 4) { $R.PortDescription = Get-Text $F $V $Count }
        elseif ($Type -eq 5) { $R.Name = Get-Text $F $V $Count }
        elseif ($Type -eq 6) { $R.Model = Get-Text $F $V $Count }
        elseif ($Type -eq 8 -and $F[$V] -eq 5 -and $F[$V + 1] -eq 1) { $R.Address = @($F[($V + 2)..($V + 5)]) -join '.' }
        elseif ($Type -eq 127 -and $Count -ge 6) {
            $Oui = '{0:X2}{1:X2}{2:X2}' -f $F[$V], $F[$V + 1], $F[$V + 2]
            $Sub = $F[$V + 3]
            if ($Oui -eq '0080C2' -and $Sub -eq 1) { $R.Vlan = ([int]$F[$V + 4] -shl 8) -bor $F[$V + 5] }               # port VLAN ID
            elseif ($Oui -eq '0080C2' -and $Sub -eq 3) { $R.VlanNames += "$(([int]$F[$V + 4] -shl 8) -bor $F[$V + 5]) $(Get-Text $F ($V + 7) $F[$V + 6])" }
            elseif ($Oui -eq '0012BB' -and $Sub -eq 2 -and $F[$V + 4] -eq 1) { $R.Voice = (([int]$F[$V + 5] -band 0x1F) -shl 7) -bor ($F[$V + 6] -shr 1) } # LLDP-MED voice policy
        }
        $At = $V + $Count
    }
    return (New-SwitchResult 'LLDP' $R)
}
function Read-Cdp([byte[]]$F, [int]$At) {
    $R = @{ VlanNames = @() }
    while ($At + 4 -le $F.Length) {
        $Type = ([int]$F[$At] -shl 8) -bor $F[$At + 1]
        $Count = ([int]$F[$At + 2] -shl 8) -bor $F[$At + 3]
        if ($Count -lt 4 -or $At + $Count -gt $F.Length) { break }
        $V = $At + 4; $N = $Count - 4
        if ($Type -eq 1) { $R.Name = Get-Text $F $V $N }
        elseif ($Type -eq 3) { $R.Port = Get-Text $F $V $N }
        elseif ($Type -eq 6) { $R.Model = Get-Text $F $V $N }
        elseif ($Type -eq 10 -and $N -ge 2) { $R.Vlan = ([int]$F[$V] -shl 8) -bor $F[$V + 1] }       # native VLAN
        elseif ($Type -eq 14 -and $N -ge 3) { $R.Voice = ([int]$F[$V + 1] -shl 8) -bor $F[$V + 2] }   # voice (appliance) VLAN
        elseif ($Type -eq 2 -and $N -ge 9) {
            # Addresses: a count, then entries of protocol type, protocol length, protocol, address length, address.
            $P = $V + 4; $Q = $P + 2 + $F[$P + 1]
            if ($F[$P + 2] -eq 0xCC -and $Q + 6 -le $V + $N -and (([int]$F[$Q] -shl 8) -bor $F[$Q + 1]) -eq 4) { $R.Address = @($F[($Q + 2)..($Q + 5)]) -join '.' }
        }
        $At += $Count
    }
    return (New-SwitchResult 'CDP' $R)
}
function New-SwitchResult([string]$Protocol, $R) {
    $Model = "$($R.Model)" -split '[\r\n]' | Select-Object -First 1
    if ($Model.Length -gt 120) { $Model = $Model.Substring(0, 117) + '...' }
    $Fields = @(
        @{ Label = 'Switch'; Value = $(if ($R.Name) { $R.Name } else { $R.Chassis }) }
        @{ Label = 'Switch port'; Value = $R.Port }
        @{ Label = 'Port description'; Value = $(if ($R.PortDescription -ne $R.Port) { $R.PortDescription }) }
        @{ Label = 'VLAN'; Value = $(if ($R.Vlan) { "$($R.Vlan)" }) }
        @{ Label = 'VLAN names'; Value = ($R.VlanNames -join ', ') }
        @{ Label = 'Voice VLAN'; Value = $(if ($R.Voice) { "$($R.Voice)" }) }
        @{ Label = 'Switch address'; Value = $R.Address }
        @{ Label = 'Switch model'; Value = $Model }
    ) | Where-Object { "$($_.Value)".Trim() } | ForEach-Object { @{ Label = $_.Label; Value = "$($_.Value)".Trim() } }
    return @{ Protocol = $Protocol; Fields = @($Fields) }
}
# A switch announcement in an Ethernet frame: LLDP (EtherType 88CC) or CDP (802.3 with SNAP 00000C, 2000).
function Read-SwitchFrame([byte[]]$F) {
    if ($F.Length -lt 26) { return }
    $At = 12
    $Type = ([int]$F[$At] -shl 8) -bor $F[$At + 1]
    if ($Type -eq 0x8100) { $At += 4; $Type = ([int]$F[$At] -shl 8) -bor $F[$At + 1] }
    if ($Type -eq 0x88CC) { return (Read-Lldp $F ($At + 2)) }
    if ($Type -le 1500 -and $F[$At + 2] -eq 0xAA -and $F[$At + 3] -eq 0xAA -and $F[$At + 5] -eq 0 -and $F[$At + 6] -eq 0 -and $F[$At + 7] -eq 0x0C -and $F[$At + 8] -eq 0x20 -and $F[$At + 9] -eq 0) { return (Read-Cdp $F ($At + 14)) }
}
# The packets in a pcapng file (Enhanced Packet Blocks).
function Read-Pcapng([string]$Path) {
    if (-not (Test-Path $Path)) { return }
    $B = [IO.File]::ReadAllBytes($Path)
    $At = 0
    while ($At + 12 -le $B.Length) {
        $Type = [BitConverter]::ToUInt32($B, $At)
        $Length = [int][BitConverter]::ToUInt32($B, $At + 4)
        if ($Length -lt 12 -or $At + $Length -gt $B.Length) { break }
        if ($Type -eq 6 -and $Length -ge 32) {
            $Captured = [int][BitConverter]::ToUInt32($B, $At + 20)
            if ($At + 28 + $Captured -le $B.Length) {
                $Frame = New-Object byte[] $Captured
                [Array]::Copy($B, $At + 28, $Frame, 0, $Captured)
                , $Frame
            }
        }
        $At += $Length
    }
}

# What is set up in Packet Monitor now, from "pktmon filter list" ($List), "pktmon status" and Windows' list of trace
# sessions: the filters (ours are the ones named Windows Fix-Up), whether a capture is running and the file it writes
# (ours go to Windows\Temp\WindowsFixUp-switch-...), and pktmon programs still running and what started them.
function Get-PacketMonitorState([string]$List, $Status = $null, $Sessions = $null, $Processes = $null) {
    $Pkt = Join-Path $env:windir 'System32\PktMon.exe'
    $Result = @{ Ours = @(); Theirs = @(); Running = $false; TheirCapture = $false; Clues = @() }
    # The filters: a row per filter under a header ("#  Name  EtherType  Protocol  IP Address  Port"); the header's
    # column positions split each row.
    $Lines = @($List -split "`r?`n")
    $Header = $Lines | Where-Object { $_ -match '^\s*#\s+Name\b' } | Select-Object -First 1
    # (the # column holds the row number: blanked so it does not join the Name column, which is one space away)
    $Columns = if ($Header) { @([regex]::Matches(($Header -replace '#', ' '), '\S+(?: \S+)*') | ForEach-Object { @{ Name = $_.Value; At = $_.Index } }) } else { @() }
    foreach ($Line in $Lines) {
        if ($Line -notmatch '^\s*\d+\s+\S') { continue }
        $Name = ''; $Parts = @()
        if ($Columns.Count -ge 2) {
            for ($I = 0; $I -lt $Columns.Count; $I++) {
                $Start = $Columns[$I].At
                if ($Start -ge $Line.Length) { continue }
                $End = if ($I + 1 -lt $Columns.Count) { [Math]::Min($Columns[$I + 1].At, $Line.Length) } else { $Line.Length }
                $Value = $Line.Substring($Start, $End - $Start).Trim()
                if (-not $Value) { continue }
                if ($I -eq 0) { $Name = $Value } else { $Parts += "$($Columns[$I].Name) $Value" }
            }
        }
        if (-not $Name -and -not $Parts) { $Name = ($Line.Trim() -replace '^\d+\s+', '' -replace '\s{2,}', ', ') }
        if ($Name -match '^Windows ?Fix') { $Result.Ours += $Name; continue }
        $Result.Theirs += $Name
        $Result.Clues += @{ Label = 'Filter'; Value = "$(if ($Name -and $Name -ne '<empty>') { $Name } else { '(no name)' })$(if ($Parts) { " ($($Parts -join ', '))" })" }
    }
    # A capture running: Windows' trace session list names Packet Monitor's session; pktmon status names its file.
    if ($null -eq $Sessions) { $Sessions = (& logman.exe query -ets 2>&1 | ForEach-Object { "$_" }) -join "`n" }
    if ($null -eq $Status) { $Status = (& $Pkt status 2>&1 | ForEach-Object { "$_" }) -join "`n" }
    $Session = [regex]::Match($Sessions, '(?im)^\s*(PktMon\S*)\s')
    $Result.Running = $Session.Success -or ($Status -and $Status -notmatch 'not running|Access is denied|^\s*$' -and $Status -match '(?i)\.etl|Logger|Collected')
    $File = [regex]::Match($Status, '(?i)[A-Z]:\\[^\r\n]*?\.etl').Value
    if (-not $File -and $Session.Success) {
        $Detail = (& logman.exe query $Session.Groups[1].Value -ets 2>&1 | ForEach-Object { "$_" }) -join "`n"
        $File = [regex]::Match($Detail, '(?i)[A-Z]:\\[^\r\n]*?\.etl').Value
    }
    if ($Result.Running -and $File -notmatch 'WindowsFixUp-switch-') {
        $Result.TheirCapture = $true
        $Result.Clues += @{ Label = 'Capture running'; Value = $(if ($File) { "Yes, saving to $File" } else { 'Yes' }) }
    }
    # pktmon itself still running (a live capture keeps it open), with its command and what started it.
    if ($null -eq $Processes) { $Processes = @(Get-CimInstance Win32_Process -Filter "Name='pktmon.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.ProcessId -ne $PID }) }
    foreach ($P in @($Processes)) {
        $Parent = Get-CimInstance Win32_Process -Filter "ProcessId=$([int]$P.ParentProcessId)" -ErrorAction SilentlyContinue
        $Owner = try { $O = Invoke-CimMethod -InputObject $P -MethodName GetOwner -ErrorAction Stop; if ($O.User) { "$(if ($O.Domain) { "$($O.Domain)\" })$($O.User)" } } catch { '' }
        $Bits = @("$($P.CommandLine)".Trim(), $(if ($Parent) { "started by $($Parent.Name)" }), $(if ($Owner) { "as $Owner" }), $(if ($P.CreationDate) { "at $(([datetime]$P.CreationDate).ToString('g'))" })) | Where-Object { $_ }
        $Result.Clues += @{ Label = 'Program running'; Value = ($Bits -join ', ') }
        $Result.TheirCapture = $true
    }
    if ($Result.Theirs.Count -and -not $Result.TheirCapture) { $Result.Clues += @{ Label = ''; Value = 'No capture is running now, so these may be left over: filters stay until they are removed or the computer restarts.' } }
    return $Result
}

if ($args.Count -and $args[0] -eq 'ParseOnly') { return } # (tests load the functions above)
$Pkt = Join-Path $env:windir 'System32\PktMon.exe'
if (-not (Test-Path $Pkt)) { return @{ Error = 'This version of Windows does not have Packet Monitor (pktmon), which this needs. It came with Windows 10 version 2004.' } }
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $IsAdmin) { return @{ Error = 'This needs administrator rights.' } }
$Shared = @($args | Where-Object { $_ -is [hashtable] })[0] # (tells the window when there is something of ours to clean up)
if (-not $Shared) { $Shared = @{} }
$Force = $args -contains 'Force'
$Before = (& $Pkt filter list 2>&1 | ForEach-Object { "$_" }) -join "`n"
if ($Before -match 'Access is denied') { return @{ Error = 'This needs administrator rights.' } }
$State = Get-PacketMonitorState $Before
if ($State.Theirs.Count -or $State.TheirCapture) {
    if (-not $Force) {
        $What = if ($State.Theirs.Count -and $State.TheirCapture) { 'Another program is capturing with Packet Monitor and has set up filters' } elseif ($State.TheirCapture) { 'Another program is capturing with Packet Monitor' } else { 'Packet Monitor already has filters that something else set up' }
        return @{ Error = "$What, so this did not run. Packet Monitor does not record who set them up; this is what it shows:"; Clues = @($State.Clues); Capture = [bool]$State.TheirCapture }
    }
}
$Shared.Added = $true
if ($State.Theirs.Count -or $State.Ours.Count -or $State.Running) {
    # Ours left over from a search that was cut off, or theirs when asked to (Force). pktmon removes all filters at once.
    [void](& $Pkt stop 2>&1)
    [void](& $Pkt filter remove 2>&1)
}
$Base = Join-Path $env:windir "Temp\WindowsFixUp-switch-$([guid]::NewGuid().ToString('N'))"
$Found = $null
try {
    [void](& $Pkt filter add 'WindowsFixUp-LLDP' -d 35020 2>&1)
    [void](& $Pkt filter add 'WindowsFixUp-CDP' -m 01-00-0C-CC-CC-CC 2>&1)
    foreach ($Seconds in 32, 33) {
        $Etl = "$Base-$Seconds.etl"
        $Out = (& $Pkt start --capture --comp nics --pkt-size 0 --file-name $Etl 2>&1 | ForEach-Object { "$_" }) -join ' '
        if ($LASTEXITCODE -ne 0) { return @{ Error = "Packet Monitor could not start: $Out" } }
        Start-Sleep -Seconds $Seconds
        [void](& $Pkt stop 2>&1)
        [void](& $Pkt etl2pcap $Etl --out "$Etl.pcapng" 2>&1)
        foreach ($Frame in @(Read-Pcapng "$Etl.pcapng")) {
            $Result = Read-SwitchFrame $Frame
            if ($Result -and $Result.Fields.Count) { $Found = $Result; break }
        }
        if ($Found) { break }
    }
} finally {
    [void](& $Pkt stop 2>&1)
    [void](& $Pkt filter remove 2>&1)
    Remove-Item "$Base*" -Force -ErrorAction SilentlyContinue
}
if ($Found) { return $Found }
return @{ Fields = @() }
'@

# The button under a wired adapter, and where the answer goes.
function New-SwitchProbePanel($Item, $Row) {
    $Panel = New-Object System.Windows.Controls.StackPanel
    $Panel.Margin = New-Object System.Windows.Thickness 0, 6, 0, 0
    $Button = New-Object System.Windows.Controls.Button
    $Button.Content = 'Find switch port and VLAN'
    $Button.FontSize = 12
    $Button.Padding = New-Object System.Windows.Thickness 10, 3, 10, 3
    $Button.MinWidth = 0
    $Button.Margin = New-Object System.Windows.Thickness 0
    $Button.HorizontalAlignment = 'Left'
    $Button.ToolTip = 'Listens for up to a minute for the network switch to announce itself (LLDP or CDP): the switch, the port this cable is plugged into, and its VLAN. Office switches do this; home routers usually do not.'
    $Status = New-DetailText '' '#6B7280' 'Normal' 12
    $Status.Margin = New-Object System.Windows.Thickness 0, 4, 0, 0
    $Status.Visibility = 'Collapsed'
    [void]$Panel.Children.Add($Button)
    [void]$Panel.Children.Add($Status)
    $Button.Tag = @{ Item = $Item; Row = $Row; Panel = $Panel; Button = $Button; Status = $Status; Shell = $null; Handle = $null; Timer = $null; Start = $null; Force = $false; Clues = $null; Shared = $null }
    $Button.Add_Click({ Start-SwitchProbe $this.Tag })
    return $Panel
}

function Start-SwitchProbe($State) {
    Stop-SwitchProbe
    $State.Button.IsEnabled = $false
    $State.Status.Visibility = 'Visible'
    $State.Status.Text = 'Listening for the switch...'
    if ($State.Clues) { $State.Panel.Children.Remove($State.Clues); $State.Clues = $null }
    $State.Shared = [hashtable]::Synchronized(@{ Added = $false })
    $Shell = [powershell]::Create()
    [void]$Shell.AddScript($SwitchProbeScript).AddArgument($State.Shared)
    if ($State.Force) { [void]$Shell.AddArgument('Force'); $State.Force = $false }
    $State.Shell = $Shell
    $State.Handle = $Shell.BeginInvoke()
    $State.Start = Get-Date
    $State.Timer = New-Object System.Windows.Threading.DispatcherTimer
    $State.Timer.Interval = [TimeSpan]::FromMilliseconds(500)
    $State.Timer.Tag = $State
    $State.Timer.Add_Tick({ Update-SwitchProbe $this.Tag })
    $State.Timer.Start()
    $script:SwitchProbe = $State
}

function Update-SwitchProbe($State) {
    if (-not $State.Handle.IsCompleted) {
        $Left = [int][Math]::Max(1, 66 - ((Get-Date) - $State.Start).TotalSeconds)
        $State.Status.Text = "Listening for the switch to announce itself: up to $Left more seconds. Office switches do this every 30 or 60 seconds."
        return
    }
    $State.Timer.Stop()
    $script:SwitchProbe = $null
    $Result = try { @($State.Shell.EndInvoke($State.Handle)) | Where-Object { $_ -is [hashtable] } | Select-Object -Last 1 } catch { @{ Error = $_.Exception.Message } }
    $State.Shell.Dispose()
    $State.Button.IsEnabled = $true
    if (-not $Result) { $Result = @{ Error = 'The search stopped without an answer.' } }
    if ($Result.Error) {
        $State.Status.Text = $Result.Error
        $State.Button.Content = 'Try again'
        if ($Result.Clues) {
            # What Packet Monitor shows about the other program, and the choice to clear it away and search anyway.
            $List = New-FieldList @($Result.Clues)
            $List.Margin = New-Object System.Windows.Thickness 0, 4, 0, 4
            $State.Panel.Children.Insert(0, $List)
            Set-TextBoxMenu $List $State.Row.ContextMenu
            $State.Clues = $List
            $State.Status.Text = $Result.Error
            $State.Panel.Children.Remove($State.Status); $State.Panel.Children.Insert(0, $State.Status)
            $State.Button.Content = if ($Result.Capture) { 'Stop that capture, remove the filters and search' } else { 'Remove these filters and search' }
            $State.Button.ToolTip = 'Only if nobody is using Packet Monitor: this ends their capture and removes all of its filters. Restarting the computer also clears them.'
            $State.Force = $true
        }
        return
    }
    if (-not @($Result.Fields).Count) {
        $State.Status.Text = 'No switch announced itself in about a minute. Home routers, unmanaged switches and some office switches do not; whoever runs the network can tell which VLAN this port is on.'
        $State.Button.Content = 'Try again'
        return
    }
    $State.Button.Visibility = 'Collapsed'
    $State.Status.Text = "From the switch ($($Result.Protocol)):"
    $List = New-FieldList @($Result.Fields)
    [void]$State.Panel.Children.Add($List)
    Set-TextBoxMenu $List $State.Row.ContextMenu
    $State.Item.Fields = @($State.Item.Fields) + @($Result.Fields) # for the menu and the report
}

# Ends a search that is still running (the window closed, or Refresh): stopping the PowerShell runs its cleanup; the
# pktmon commands are for when it cannot.
function Stop-SwitchProbe {
    $State = $script:SwitchProbe
    if (-not $State) { return }
    $script:SwitchProbe = $null
    try { $State.Timer.Stop() } catch { }
    if (-not $State.Handle.IsCompleted) {
        try { $State.Shell.Stop() } catch { }
        # Only once the search has set up its own filters: before that, whatever is there belongs to someone else.
        $Pkt = Join-Path $env:windir 'System32\PktMon.exe'
        if ($State.Shared -and $State.Shared.Added -and (Test-Path $Pkt)) { & $Pkt stop 2>&1 | Out-Null; & $Pkt filter remove 2>&1 | Out-Null }
    }
    try { $State.Shell.Dispose() } catch { }
}

# --- Buttons that find out more (Add-Item -Action) ---
# A row can have a button for something that takes too long to do for every look, or that is only wanted sometimes.
# Each kind ($DetailActions) has the button's text, the script that runs in the background with the item's details,
# how long it may take, what to show while it runs and what to show when it is done. They run side by side.

# Program updates: "winget upgrade" lists the installed programs that have a newer version. It prints a table for
# people: its columns start where the headings do (the line before the dashes), in any language. A spinner before the
# table is erased with carriage returns, so only what follows the last one on a line counts.
$WingetScript = @'
param($Path, $Shared)
$Info = New-Object System.Diagnostics.ProcessStartInfo $Path, 'upgrade --accept-source-agreements --disable-interactivity'
$Info.RedirectStandardOutput = $true; $Info.RedirectStandardError = $true; $Info.UseShellExecute = $false; $Info.CreateNoWindow = $true
$Info.StandardOutputEncoding = [Text.Encoding]::UTF8
try { $P = [Diagnostics.Process]::Start($Info) } catch { return @{ Error = "winget did not start: $($_.Exception.Message)" } }
$Shared.Process = $P
$Errors = $P.StandardError.ReadToEndAsync()
$Out = $P.StandardOutput.ReadToEnd()
$P.WaitForExit()
$Lines = @($Out -split "`r?`n" | ForEach-Object { ("$_" -split "`r")[-1] })
$Rows = New-Object System.Collections.Generic.List[object]
for ($i = 1; $i -lt $Lines.Count; $i++) {
    if ($Lines[$i] -notmatch '^-{20,}\s*$') { continue }
    $Starts = @([regex]::Matches($Lines[$i - 1], '(?<=^|\s)\S') | ForEach-Object { $_.Index })
    if ($Starts.Count -lt 4) { continue }
    for ($j = $i + 1; $j -lt $Lines.Count; $j++) {
        $L = $Lines[$j]
        if ($L.Length -le $Starts[3]) { break } # the line after the table ("7 upgrades available.")
        $Cells = @(for ($k = 0; $k -lt 4; $k++) {
            $End = if ($k + 1 -lt $Starts.Count) { [Math]::Min($Starts[$k + 1], $L.Length) } else { $L.Length }
            $L.Substring($Starts[$k], $End - $Starts[$k]).Trim()
        })
        $Rows.Add(@{ Name = $Cells[0]; Id = $Cells[1]; Version = $Cells[2]; Available = $Cells[3] })
    }
}
$Last = @($Lines | Where-Object { "$_".Trim() -and "$_" -notmatch '^[\s\-\\|/]*$' })
return @{ Rows = $Rows.ToArray(); Note = $(if ($Last) { "$($Last[-1])".Trim() } else { '' }); Code = $P.ExitCode; Errors = "$($Errors.Result)".Trim() }
'@

# Connection quality: the router and a server on the internet pinged every 0.7 seconds for 14 seconds, and a few DNS
# lookups of names no one has looked up (so no cache answers; "no such name" is the expected answer). Loss and lag up
# to the router point at the Wi-Fi or the cable; after it, at the internet connection itself.
$ConnectionScript = @'
param($Gateway, $Shared)
$Ping = New-Object System.Net.NetworkInformation.Ping
$Targets = @(
    @{ Name = 'Router'; Address = $Gateway; Times = New-Object System.Collections.Generic.List[double]; Lost = 0 }
    @{ Name = 'Internet'; Address = '1.1.1.1'; Times = New-Object System.Collections.Generic.List[double]; Lost = 0 }
)
$Dns = New-Object System.Collections.Generic.List[double]; $DnsFailed = 0
$Rounds = 20
for ($i = 1; $i -le $Rounds; $i++) {
    $Started = [DateTime]::UtcNow
    foreach ($T in $Targets) {
        if (-not $T.Address) { continue }
        $R = try { $Ping.Send($T.Address, 1000) } catch { $null }
        if ($R -and "$($R.Status)" -eq 'Success') { $T.Times.Add([double]$R.RoundtripTime) } else { $T.Lost++ }
    }
    # Some networks block 1.1.1.1: another public server then.
    if ($i -eq 3 -and $Targets[1].Address -eq '1.1.1.1' -and $Targets[1].Times.Count -eq 0) { $Targets[1].Address = '8.8.8.8'; $Targets[1].Lost = 0 }
    if ($i % 4 -eq 0) {
        $Clock = [Diagnostics.Stopwatch]::StartNew()
        $Answered = $true
        try { [void](Resolve-DnsName -Name "fixup-$([guid]::NewGuid().ToString('N').Substring(0, 12)).example.com" -Type A -DnsOnly -QuickTimeout -ErrorAction Stop) }
        catch { $Answered = [int]$_.Exception.NativeErrorCode -eq 9003 } # 9003: no such name, the answer expected
        if ($Answered) { $Dns.Add($Clock.Elapsed.TotalMilliseconds) } else { $DnsFailed++ }
    }
    $Shared.Done = $i
    $Wait = 700 - ([DateTime]::UtcNow - $Started).TotalMilliseconds
    if ($Wait -gt 0 -and $i -lt $Rounds) { Start-Sleep -Milliseconds ([int]$Wait) }
}
function Get-Stats($Times, [int]$Lost) {
    $T = $Times.ToArray()
    $Jitter = 0.0
    for ($k = 1; $k -lt $T.Count; $k++) { $Jitter += [Math]::Abs($T[$k] - $T[$k - 1]) }
    @{ Sent = $T.Count + $Lost; Lost = $Lost; Avg = $(if ($T) { ($T | Measure-Object -Average).Average } else { 0 }); Min = $(if ($T) { ($T | Measure-Object -Minimum).Minimum } else { 0 }); Max = $(if ($T) { ($T | Measure-Object -Maximum).Maximum } else { 0 }); Jitter = $(if ($T.Count -gt 1) { $Jitter / ($T.Count - 1) } else { 0 }) }
}
return @{
    Router = (Get-Stats $Targets[0].Times $Targets[0].Lost) + @{ Address = $Targets[0].Address }
    Internet = (Get-Stats $Targets[1].Times $Targets[1].Lost) + @{ Address = $Targets[1].Address }
    Dns = (Get-Stats $Dns $DnsFailed)
}
'@

$DetailActions = @{
    Winget = @{
        Button = 'Check for program updates'; Tip = 'Asks winget which installed programs have a newer version. It only looks: nothing is installed.'
        Script = $WingetScript; Args = { param($Action) , @("$($Action.Path)") }; Seconds = 180
        Progress = { param($State) "Asking winget... ($([int]((Get-Date) - $State.Start).TotalSeconds) s; the first time can take a minute)" }
        Late = 'winget did not answer in 3 minutes. Check the internet connection and try again.'
        Done = { param($State, $Result) Show-WingetResult $State $Result }
    }
    Connection = @{
        Button = 'Test the connection'; Tip = 'For about 15 seconds, measures how fast and how steadily the router and the internet answer, and how fast names are looked up (DNS). It only measures: nothing is changed.'
        Script = $ConnectionScript; Args = { param($Action) , @("$($Action.Gateway)") }; Seconds = 60
        Progress = { param($State) "Testing the connection... $([int]$State.Shared.Done) of 20" }
        Late = 'The test did not finish. Try again.'
        Done = { param($State, $Result) Show-ConnectionResult $State $Result }
    }
}
$script:RunningActions = New-Object System.Collections.ArrayList

# The button under a row, and where the answer goes.
function New-ActionPanel($Item, $Row) {
    $Def = $DetailActions[$Item.Action.Kind]
    $Panel = New-Object System.Windows.Controls.StackPanel
    $Panel.Margin = New-Object System.Windows.Thickness 0, 6, 0, 0
    $Button = New-Object System.Windows.Controls.Button
    $Button.Content = $Def.Button
    $Button.FontSize = 12
    $Button.Padding = New-Object System.Windows.Thickness 10, 3, 10, 3
    $Button.MinWidth = 0
    $Button.Margin = New-Object System.Windows.Thickness 0
    $Button.HorizontalAlignment = 'Left'
    $Button.ToolTip = $Def.Tip
    $Status = New-DetailText '' '#6B7280' 'Normal' 12
    $Status.Margin = New-Object System.Windows.Thickness 0, 4, 0, 0
    $Status.Visibility = 'Collapsed'
    [void]$Panel.Children.Add($Button)
    [void]$Panel.Children.Add($Status)
    $Button.Tag = @{ Def = $Def; Item = $Item; Row = $Row; Panel = $Panel; Button = $Button; Status = $Status; Shell = $null; Handle = $null; Timer = $null; Start = $null; Shared = $null; List = $null; Base = @($Item.Fields) }
    $Button.Add_Click({ Start-DetailAction $this.Tag })
    return $Panel
}

function Start-DetailAction($State) {
    Stop-DetailAction $State
    $State.Button.IsEnabled = $false
    $State.Status.Visibility = 'Visible'
    $State.Start = Get-Date
    $State.Shared = [hashtable]::Synchronized(@{ Process = $null; Done = 0 })
    $State.Status.Text = & $State.Def.Progress $State
    if ($State.List) { $State.Panel.Children.Remove($State.List); $State.List = $null }
    $Shell = [powershell]::Create()
    [void]$Shell.AddScript($State.Def.Script)
    foreach ($Arg in @(& $State.Def.Args $State.Item.Action)) { [void]$Shell.AddArgument($Arg) }
    [void]$Shell.AddArgument($State.Shared)
    $State.Shell = $Shell
    $State.Handle = $Shell.BeginInvoke()
    $State.Timer = New-Object System.Windows.Threading.DispatcherTimer
    $State.Timer.Interval = [TimeSpan]::FromMilliseconds(500)
    $State.Timer.Tag = $State
    $State.Timer.Add_Tick({ Update-DetailAction $this.Tag })
    $State.Timer.Start()
    [void]$script:RunningActions.Add($State)
}

function Update-DetailAction($State) {
    if (-not $State.Handle.IsCompleted) {
        $Took = ((Get-Date) - $State.Start).TotalSeconds
        if ($Took -lt $State.Def.Seconds) { $State.Status.Text = & $State.Def.Progress $State; return }
        Stop-DetailAction $State
        $State.Button.IsEnabled = $true
        $State.Button.Content = 'Try again'
        $State.Status.Text = $State.Def.Late
        return
    }
    $State.Timer.Stop()
    $script:RunningActions.Remove($State)
    $Result = try { @($State.Shell.EndInvoke($State.Handle)) | Where-Object { $_ -is [hashtable] } | Select-Object -Last 1 } catch { @{ Error = $_.Exception.Message } }
    $State.Shell.Dispose()
    $State.Button.IsEnabled = $true
    $State.Button.Content = 'Check again'
    if (-not $Result) { $Result = @{ Error = 'It stopped without an answer.' } }
    if ($Result.Error) { $State.Status.Text = $Result.Error; return }
    & $State.Def.Done $State $Result
}

# What a button found: the text under it, the list of what it found, maybe a new value for the row, and maybe more
# under the list ($Extra, such as a button). The item gets them after its own fields (and the text as a last one), for
# the menu and the report.
function Set-ActionResult($State, [string]$Text, $Fields, [string]$Value, $Extra = $null) {
    $State.Status.Text = $Text
    if (@($Fields).Count) {
        $List = New-Object System.Windows.Controls.StackPanel # (taken away whole when the button runs again)
        $List.Margin = New-Object System.Windows.Thickness 0, 4, 0, 0
        [void]$List.Children.Add((New-FieldList @($Fields)))
        if ($Extra) { [void]$List.Children.Add($Extra) }
        [void]$State.Panel.Children.Add($List)
        Set-TextBoxMenu $List $State.Row.ContextMenu
        $State.List = $List
    }
    $State.Item.Fields = @($State.Base) + @($Fields) + @(@{ Label = 'Result'; Value = $Text })
    if ($Value) {
        $State.Item.Value = $Value
        $Right = @($State.Row.Children | Where-Object { [System.Windows.Controls.Grid]::GetColumn($_) -eq 2 })[0]
        $Box = Find-FirstTextBox $Right # the row's value: the first text box on its right side
        if ($Box) { $Box.Text = $Value }
    }
}

function Show-WingetResult($State, $Result) {
    $Rows = @($Result.Rows)
    if (-not $Rows) {
        $State.Status.Text = if ($Result.Code -eq 0 -or $Result.Note) { "No newer versions found. (winget: $(if ($Result.Note) { $Result.Note } else { 'nothing to update' }))" } else { 'winget could not check (error 0x{0:X8}). {1}' -f ([int64]$Result.Code -band 4294967295), $Result.Errors }
        return
    }
    # The command that updates each one, to paste into a terminal. winget shortens a long name or ID with "..." (one
    # character): such an ID would not be found, so then the name, and if both are shortened, the list again.
    $Cut = [string][char]0x2026
    $Fields = @(foreach ($R in $Rows) {
        $Command = if ($R.Id -and -not $R.Id.Contains($Cut)) { "winget upgrade --id $($R.Id) --exact" }
                   elseif ($R.Name -and -not $R.Name.Contains($Cut)) { "winget upgrade --name `"$($R.Name)`" --exact" }
                   else { 'winget upgrade' }
        @{ Label = $R.Name; Value = "$($R.Version) -> $($R.Available)"; Tip = "ID: $($R.Id)`n$Command"; Copy = $Command; CopyTip = "Copy the command that updates it: $Command" }
    })
    $All = New-Object System.Windows.Controls.Button
    $All.Content = New-Object System.Windows.Controls.StackPanel
    $All.Content.Orientation = 'Horizontal'
    $Glyph = New-Object System.Windows.Controls.TextBlock
    $Glyph.Text = [string][char]0xE8C8 # Copy
    $Glyph.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
    $Glyph.Margin = New-Object System.Windows.Thickness 0, 1, 8, 0
    $Glyph.VerticalAlignment = 'Center'
    $Label = New-Object System.Windows.Controls.TextBlock
    $Label.Text = 'Copy the command that updates them all'
    $Label.VerticalAlignment = 'Center'
    [void]$All.Content.Children.Add($Glyph)
    [void]$All.Content.Children.Add($Label)
    $All.FontSize = 12
    $All.Padding = New-Object System.Windows.Thickness 10, 3, 10, 3
    $All.MinWidth = 0
    $All.Margin = New-Object System.Windows.Thickness 0, 6, 0, 0
    $All.HorizontalAlignment = 'Left'
    $All.ToolTip = 'Puts "winget upgrade --all" on the clipboard, to paste into Terminal or PowerShell. Some programs ask for permission as they update.'
    $All.Tag = @{ Label = $Label; Text = $Label.Text }
    $All.Add_Click({
        try { Copy-Text 'winget upgrade --all' } catch { return }
        $Done = $this.Tag
        $Done.Label.Text = 'Copied: winget upgrade --all'
        $Timer = New-Object System.Windows.Threading.DispatcherTimer
        $Timer.Interval = [TimeSpan]::FromSeconds(2)
        $Done.Timer = $Timer
        $Timer.Add_Tick({ $Done.Timer.Stop(); $Done.Label.Text = $Done.Text }.GetNewClosure())
        $Timer.Start()
    })
    Set-ActionResult $State "$($Rows.Count) program(s) have a newer version. The option ""Update installed apps"" installs them all. To update them in a terminal instead, copy a command: point at a line for the copy icon of the command that updates that one, or use the button under the list for all of them." $Fields "$($Rows.Count) with a newer version" $All
}

function Show-ConnectionResult($State, $Result) {
    $R = $Result.Router; $I = $Result.Internet; $D = $Result.Dns
    $Line = { param($S) if ($S.Sent -eq $S.Lost) { "no answer to $($S.Sent) pings" } else { '{0:N0} ms on average ({1:N0} to {2:N0}), {3} of {4} lost, varies by {5:N0} ms' -f $S.Avg, $S.Min, $S.Max, $S.Lost, $S.Sent, $S.Jitter } }
    $Fields = @(
        if ($R.Address) { @{ Label = "Router ($($R.Address))"; Value = (& $Line $R) } }
        @{ Label = "Internet ($($I.Address))"; Value = (& $Line $I) }
        @{ Label = 'Name lookups (DNS)'; Value = $(if ($D.Sent -eq $D.Lost) { "no answer to $($D.Sent) lookups" } else { '{0:N0} ms on average ({1:N0} to {2:N0}), {3} of {4} failed' -f $D.Avg, $D.Min, $D.Max, $D.Lost, $D.Sent }) }
    )
    $Loss = { param($S) if ($S.Sent) { $S.Lost / $S.Sent } else { 0 } }
    $RouterAnswers = $R.Address -and $R.Sent -gt $R.Lost
    $Found = @(
        if ($RouterAnswers -and ((& $Loss $R) -ge 0.05 -or $R.Avg -gt 20 -or $R.Jitter -gt 20)) { 'Wi-Fi or cable: the router answers slowly, unevenly or not every time. Move closer to the router or use a cable, restart the router, and on Wi-Fi try its 5 GHz network.' }
        if ($I.Sent -eq $I.Lost) { 'The internet does not answer pings: the connection is down, or this network blocks pings.' }
        elseif ((& $Loss $I) -ge 0.05 -or $I.Avg -gt 100 -or $I.Jitter -gt 30) { $(if ($RouterAnswers -and (& $Loss $R) -lt 0.05 -and $R.Avg -le 20) { 'The internet connection: the router answers well, but past it the connection is slow, uneven or loses data. Restart the modem and router; if it stays like this, contact the internet provider.' } else { 'The internet connection is slow, uneven or loses data too.' }) }
        if ($D.Sent -gt $D.Lost -and $D.Avg -gt 300) { 'Looking up names (DNS) is slow, so every new site starts late: restart the router, or set a public DNS server in the adapter settings.' }
        elseif ($D.Sent -and $D.Sent -eq $D.Lost) { 'Name lookups (DNS) do not get an answer: see the Internet steps above.' }
    )
    if ($Found) { Set-ActionResult $State ("Connection test: " + ($Found -join ' ')) $Fields }
    else { Set-ActionResult $State 'Connection test: healthy. Quick and steady answers, nothing lost.' $Fields }
}

function Find-FirstTextBox($Element) {
    if ($Element -is [System.Windows.Controls.TextBox]) { return $Element }
    if ($Element -isnot [System.Windows.DependencyObject]) { return $null }
    foreach ($Child in [System.Windows.LogicalTreeHelper]::GetChildren($Element)) { $Found = Find-FirstTextBox $Child; if ($Found) { return $Found } }
    return $null
}

# Ends a button's work that is still running (the window closed, or Refresh), its program too.
function Stop-DetailAction($State) {
    if (-not $script:RunningActions.Contains($State)) { return }
    $script:RunningActions.Remove($State)
    try { $State.Timer.Stop() } catch { }
    if (-not $State.Handle.IsCompleted) {
        try { if ($State.Shared.Process -and -not $State.Shared.Process.HasExited) { $State.Shared.Process.Kill() } } catch { }
        try { [void]$State.Shell.BeginStop($null, $null) } catch { }
    } else {
        try { $State.Shell.Dispose() } catch { }
    }
}
function Stop-RunningAction { foreach ($State in @($script:RunningActions)) { Stop-DetailAction $State } }

# Text that can be selected and copied (Ctrl+C), but looks like the other text: a read-only text box without a frame.
function New-SelectableText([string]$Text, [string]$Color = '#1F2328', [double]$Size = 13, [string]$Weight = 'Normal') {
    $T = New-Object System.Windows.Controls.TextBox
    $T.Text = $Text
    $T.IsReadOnly = $true
    $T.IsReadOnlyCaretVisible = $false
    $T.BorderThickness = New-Object System.Windows.Thickness 0
    $T.Background = [System.Windows.Media.Brushes]::Transparent
    $T.Padding = New-Object System.Windows.Thickness 0
    $T.Margin = New-Object System.Windows.Thickness -2, 0, 0, 0 # the text box draws its text 2 px in
    $T.TextWrapping = 'Wrap'
    $T.Foreground = New-Brush $Color
    $T.SelectionBrush = New-Brush '#0067C0'
    $T.FontSize = $Size
    $T.FontWeight = [System.Windows.FontWeights]::$Weight
    $T.IsTabStop = $false
    return $T
}

# One value with its copy icon, which shows while the pointer is over the line. With a label, the label column lines up
# with the other fields of the same list (SharedSizeGroup).
# -Copy: what its copy button copies instead of the value (with -CopyTip, the button's tip), for example a command.
function New-FieldRow([string]$Label, [string]$Value, [string]$Color = '#1F2328', [double]$Size = 13, [switch]$NoLabel, [string]$Tip = '', [double]$Share = -1, [string]$Copy = '', [string]$CopyTip = '') {
    $Line = New-Object System.Windows.Controls.Border
    $Line.CornerRadius = New-Object System.Windows.CornerRadius 4
    $Line.Background = [System.Windows.Media.Brushes]::Transparent
    $Line.Padding = New-Object System.Windows.Thickness 4, 1, 0, 1
    $Line.Margin = New-Object System.Windows.Thickness -4, 0, 0, 0
    $Grid = New-Object System.Windows.Controls.Grid
    $Column = 0
    if (-not $NoLabel) {
        $LabelColumn = New-Object System.Windows.Controls.ColumnDefinition
        $LabelColumn.Width = [System.Windows.GridLength]::Auto
        $LabelColumn.SharedSizeGroup = 'FieldLabel'
        [void]$Grid.ColumnDefinitions.Add($LabelColumn)
        $Name = New-DetailText $Label '#6B7280' 'Normal' 12
        $Name.Margin = New-Object System.Windows.Thickness 0, 1, 16, 0
        $Name.MaxWidth = 220
        [void]$Grid.Children.Add($Name)
        $Column = 1
    }
    if ($Share -ge 0) {
        # With a share: the text in a column of its own (so the bars start together), then the bar.
        $TextColumn = New-Object System.Windows.Controls.ColumnDefinition
        $TextColumn.Width = [System.Windows.GridLength]::Auto
        $TextColumn.MinWidth = 190
        [void]$Grid.ColumnDefinitions.Add($TextColumn)
    }
    [void]$Grid.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
    $IconColumn = New-Object System.Windows.Controls.ColumnDefinition
    $IconColumn.Width = [System.Windows.GridLength]::Auto
    [void]$Grid.ColumnDefinitions.Add($IconColumn)
    $Text = New-SelectableText $Value $Color $Size
    [System.Windows.Controls.Grid]::SetColumn($Text, $Column)
    [void]$Grid.Children.Add($Text)
    if ($Share -ge 0) {
        $Column++
        $Bar = New-Object System.Windows.Controls.Grid
        $Bar.Width = 160; $Bar.Height = 6
        $Bar.HorizontalAlignment = 'Left'; $Bar.VerticalAlignment = 'Center'
        $Bar.Margin = New-Object System.Windows.Thickness 8, 1, 0, 0
        $Track = New-Object System.Windows.Controls.Border
        $Track.CornerRadius = New-Object System.Windows.CornerRadius 3
        $Track.Background = New-Brush '#E5E7EB'
        [void]$Bar.Children.Add($Track)
        $Fill = New-Object System.Windows.Controls.Border
        $Fill.CornerRadius = New-Object System.Windows.CornerRadius 3
        $Fill.Background = New-Brush '#0067C0'
        $Fill.HorizontalAlignment = 'Left'
        $Fill.Width = [Math]::Max(3.0, 160 * [Math]::Min(1.0, $Share))
        [void]$Bar.Children.Add($Fill)
        [System.Windows.Controls.Grid]::SetColumn($Bar, $Column)
        [void]$Grid.Children.Add($Bar)
    }
    $Icon = New-Object System.Windows.Controls.Button
    $Icon.Style = $Window.FindResource('CopyIcon')
    $Glyph = New-Object System.Windows.Controls.TextBlock
    $Glyph.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
    $Glyph.FontSize = 12
    $Glyph.Text = [string][char]0xE8C8 # Copy
    $Icon.Content = $Glyph
    $Icon.ToolTip = if ($CopyTip) { $CopyTip } elseif ($Label) { "Copy $Label" } else { 'Copy' }
    $Icon.Opacity = 0
    $Icon.VerticalAlignment = 'Top'
    $Icon.Margin = New-Object System.Windows.Thickness 6, -1, 2, -1
    $Icon.Tag = @{ Value = $(if ($Copy) { $Copy } else { $Value }); Glyph = $Glyph; Line = $Line; Copied = $false; Share = $Share; Tip = $Icon.ToolTip }
    $Icon.Add_Click({ Copy-FieldValue $this })
    [System.Windows.Controls.Grid]::SetColumn($Icon, $Column + 1)
    [void]$Grid.Children.Add($Icon)
    $Line.Child = $Grid
    $Line.Tag = $Icon
    if ($Tip) { $Line.ToolTip = $Tip } # a program's file; the copy button keeps its own
    $Line.Add_MouseEnter({ $this.Background = New-Brush '#F3F6FA'; $this.Tag.Opacity = 1 })
    $Line.Add_MouseLeave({ $this.Background = [System.Windows.Media.Brushes]::Transparent; if (-not $this.Tag.Tag.Copied) { $this.Tag.Opacity = 0 } })
    return $Line
}

# The fields of a row, one per line. -Section: the labels line up with those of the other rows of the section
# (the section is the shared-size scope); otherwise only with each other.
function New-FieldList($Fields, [switch]$Section) {
    $List = New-Object System.Windows.Controls.StackPanel
    $List.Margin = New-Object System.Windows.Thickness 0, 3, 0, 0
    if (-not $Section) { [System.Windows.Controls.Grid]::SetIsSharedSizeScope($List, $true) }
    $Labeled = @($Fields | Where-Object { $_.Label }).Count -gt 0
    foreach ($F in $Fields) { [void]$List.Children.Add((New-FieldRow $F.Label $F.Value '#1F2328' 13 -NoLabel:(-not $Labeled) -Tip "$($F.Tip)" -Share $(if ($null -ne $F.Share) { $F.Share } else { -1 }) -Copy "$($F.Copy)" -CopyTip "$($F.CopyTip)")) }
    return $List
}

# Copies one value; the icon turns into a green check mark for a moment.
function Copy-FieldValue($Icon) {
    $State = $Icon.Tag
    try { Copy-Text $State.Value } catch { return }
    $State.Copied = $true
    $State.Glyph.Text = [string][char]0xE73E # CheckMark
    $State.Glyph.Foreground = New-Brush '#107C10'
    $Icon.ToolTip = 'Copied'
    $Timer = New-Object System.Windows.Threading.DispatcherTimer
    $Timer.Interval = [TimeSpan]::FromSeconds(1.5)
    $Done = @{ Timer = $Timer; Icon = $Icon; State = $State }
    $Timer.Add_Tick({
        $Done.Timer.Stop()
        $Done.State.Copied = $false
        $Done.State.Glyph.Text = [string][char]0xE8C8
        $Done.State.Glyph.ClearValue([System.Windows.Controls.TextBlock]::ForegroundProperty)
        $Done.Icon.ToolTip = $Done.State.Tip
        if (-not $Done.State.Line.IsMouseOver) { $Done.Icon.Opacity = 0 }
    }.GetNewClosure())
    $Timer.Start()
}
# A disk drawn as a bar: each partition as wide as its share of the disk (small ones get a minimum width, so they can
# be seen), labeled with its letter or kind and size; a drive with a letter has a strip showing how full it is.
# Partitions too narrow for words are only colored; the fields under the bar list every partition.
$PartitionLook = @{
    Data = @{ Fill = '#E8F1FB'; Edge = '#0067C0' }
    System = @{ Fill = '#F1F2F4'; Edge = '#C9CED6' }
    Recovery = @{ Fill = '#FFFCF5'; Edge = '#B54708' }
    Other = @{ Fill = '#F1F2F4'; Edge = '#C9CED6' }
    Free = @{ Fill = '#FFFFFF'; Edge = '#C9CED6' }
}
# The space bar and the partition map are drawn the same width, so they line up: up to this many pixels.
$DetailGraphicWidth = 560

function New-DiskMap($Map) {
    # Capped at $DetailGraphicWidth like the space bar: a grid column with a maximum keeps it to the left.
    $Box = New-Object System.Windows.Controls.Grid
    $BoxColumn = New-Object System.Windows.Controls.ColumnDefinition
    $BoxColumn.MaxWidth = $DetailGraphicWidth
    [void]$Box.ColumnDefinitions.Add($BoxColumn)
    [void]$Box.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition -Property @{ Width = [System.Windows.GridLength]::Auto }))
    $Outer = New-Object System.Windows.Controls.StackPanel
    $Outer.Margin = New-Object System.Windows.Thickness 0, 6, 0, 4
    [void]$Box.Children.Add($Outer)
    $Bar = New-Object System.Windows.Controls.Grid
    $Bar.Height = 52
    [void]$Outer.Children.Add($Bar)

    $Total = [Math]::Max(1, [double]$Map.Size)
    $Index = 0
    foreach ($P in $Map.Parts) {
        $Share = [double]$P.Size / $Total
        $Narrow = $Share -lt 0.15
        $Column = New-Object System.Windows.Controls.ColumnDefinition
        $Column.Width = New-Object System.Windows.GridLength ([Math]::Max($Share, 0.035)), ([System.Windows.GridUnitType]::Star)
        [void]$Bar.ColumnDefinitions.Add($Column)
        $Look = $PartitionLook[$P.Kind]
        $Cell = New-Object System.Windows.Controls.Border
        $Cell.Background = New-Brush $Look.Fill
        $Cell.BorderBrush = New-Brush $Look.Edge
        $Cell.BorderThickness = New-Object System.Windows.Thickness 1, 1, 1, $(if ($P.Kind -eq 'Data') { 3 } else { 1 })
        $Cell.CornerRadius = New-Object System.Windows.CornerRadius 4
        $Cell.Margin = New-Object System.Windows.Thickness 0, 0, 3, 0
        $Cell.ClipToBounds = $true
        $Inner = New-Object System.Windows.Controls.DockPanel
        $Inner.LastChildFill = $true
        if ($null -ne $P.Free -and $P.Size) {
            # How full: a strip along the bottom, used part in blue.
            $Strip = New-Object System.Windows.Controls.Grid
            $Strip.Height = 4
            $Strip.Margin = $(if ($Narrow) { New-Object System.Windows.Thickness 3, 0, 3, 4 } else { New-Object System.Windows.Thickness 6, 0, 6, 5 })
            $UsedShare = [Math]::Min([double]1, [Math]::Max([double]0, ($P.Size - $P.Free) / $P.Size))
            foreach ($Share in $UsedShare, (1 - $UsedShare)) {
                $C = New-Object System.Windows.Controls.ColumnDefinition
                $C.Width = New-Object System.Windows.GridLength ([Math]::Max($Share, 0.0001)), ([System.Windows.GridUnitType]::Star)
                [void]$Strip.ColumnDefinitions.Add($C)
            }
            $Used = New-Object System.Windows.Shapes.Rectangle; $Used.Fill = New-Brush '#0067C0'
            $Rest = New-Object System.Windows.Shapes.Rectangle; $Rest.Fill = New-Brush '#C9CED6'
            [System.Windows.Controls.Grid]::SetColumn($Rest, 1)
            [void]$Strip.Children.Add($Used); [void]$Strip.Children.Add($Rest)
            [System.Windows.Controls.DockPanel]::SetDock($Strip, 'Bottom')
            [void]$Inner.Children.Add($Strip)
        }
        $Words = New-Object System.Windows.Controls.StackPanel
        $Words.Margin = New-Object System.Windows.Thickness 6, 4, 4, 0
        $Title = New-DetailText $P.Title '#1F2328' 'SemiBold' 12
        $Title.TextWrapping = 'NoWrap'; $Title.TextTrimming = 'CharacterEllipsis'
        $Sub = New-DetailText ((@($P.Label, (Format-SizeText $P.Size)) | Where-Object { $_ }) -join '  ') '#6B7280' 'Normal' 11
        $Sub.TextWrapping = 'NoWrap'; $Sub.TextTrimming = 'CharacterEllipsis'
        if (-not $Narrow) {
            [void]$Words.Children.Add($Title); [void]$Words.Children.Add($Sub)
            [void]$Inner.Children.Add($Words)
        }
        $Cell.Child = $Inner
        $Tip = @("$($P.Title)$(if ($P.Label) { " ($($P.Label))" })", (Format-SizeText $P.Size))
        if ($P.FileSystem) { $Tip += $P.FileSystem }
        if ($null -ne $P.Free) { $Tip += "$(Format-SizeText $P.Free) free" }
        switch ($P.Kind) {
            'System' { $Tip += 'Windows needs this to start. Leave it alone.' }
            'Recovery' { $Tip += 'Windows Recovery: the repair tools you get when Windows does not start.' }
            'Free' { $Tip += 'Space no partition uses. Disk Management can add it to a drive.' }
        }
        $Cell.ToolTip = $Tip -join "`n"
        [System.Windows.Controls.Grid]::SetColumn($Cell, $Index)
        [void]$Bar.Children.Add($Cell)
        $Index++
    }

    return $Box
}
# How full a drive is, like File Explorer's bar: the used part in blue, amber when it is getting full, red when it is
# almost full; under it, used and free.
function New-UsageBar($Usage, [string]$Level) {
    $Size = [Math]::Max(1, [double]$Usage.Size)
    $Used = [Math]::Min($Size, [Math]::Max([double]0, $Size - [double]$Usage.Free))
    $Share = $Used / $Size
    $Color = switch ($Level) { 'Problem' { '#B42318' } 'Warning' { '#B42318' } 'Note' { '#B54708' } default { '#0067C0' } }
    # As wide as the partition map ($DetailGraphicWidth), narrower when the window is (a capped column keeps it left).
    $Outer = New-Object System.Windows.Controls.Grid
    $Outer.Margin = New-Object System.Windows.Thickness 0, 5, 0, 2
    $Column = New-Object System.Windows.Controls.ColumnDefinition
    $Column.MaxWidth = $DetailGraphicWidth
    [void]$Outer.ColumnDefinitions.Add($Column)
    [void]$Outer.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition -Property @{ Width = [System.Windows.GridLength]::Auto }))
    $Panel = New-Object System.Windows.Controls.StackPanel
    [void]$Outer.Children.Add($Panel)
    $Track = New-Object System.Windows.Controls.Border
    $Track.Height = 12
    $Track.CornerRadius = New-Object System.Windows.CornerRadius 6
    $Track.Background = New-Brush '#E5E7EB'
    $Track.ToolTip = "$(Format-SizeText $Used) used, $(Format-SizeText $Usage.Free) free, of $(Format-SizeText $Size)"
    $Bar = New-Object System.Windows.Controls.Grid
    foreach ($Part in $Share, (1 - $Share)) {
        $Column = New-Object System.Windows.Controls.ColumnDefinition
        $Column.Width = New-Object System.Windows.GridLength ([Math]::Max($Part, 0.0001)), ([System.Windows.GridUnitType]::Star)
        [void]$Bar.ColumnDefinitions.Add($Column)
    }
    $Fill = New-Object System.Windows.Controls.Border
    $Fill.Background = New-Brush $Color
    $Fill.CornerRadius = New-Object System.Windows.CornerRadius 6
    [void]$Bar.Children.Add($Fill)
    $Track.Child = $Bar
    [void]$Panel.Children.Add($Track)
    $Caption = New-Object System.Windows.Controls.DockPanel
    $Caption.Margin = New-Object System.Windows.Thickness 0, 3, 0, 0
    $UsedText = New-DetailText "$(Format-SizeText $Used) used" '#6B7280' 'Normal' 11
    $FreeText = New-DetailText "$(Format-SizeText $Usage.Free) free" '#6B7280' 'Normal' 11
    [System.Windows.Controls.DockPanel]::SetDock($FreeText, 'Right')
    [void]$Caption.Children.Add($FreeText)
    [void]$Caption.Children.Add($UsedText)
    [void]$Panel.Children.Add($Caption)
    return $Outer
}
function Format-SizeText([double]$Bytes) {
    if ($Bytes -ge 1TB) { return '{0:N1} TB' -f ($Bytes / 1TB) }
    if ($Bytes -ge 1GB) { return '{0:N1} GB' -f ($Bytes / 1GB) }
    return '{0:N0} MB' -f ($Bytes / 1MB)
}

# Right-click on a row: copy the selected text, one field, the line, everything, or the table. Keys are never in it.
# The menu is filled in as it opens, so that it knows whether text is selected.
function Get-ItemText($Item) {
    $Lines = @("$($Item.Name): $($Item.Value)")
    foreach ($F in @($Item.Fields)) { $Lines += $(if ($F.Label) { "  $($F.Label): $($F.Value)" } else { "  $($F.Value)" }) }
    if ($Item.Detail) { $Lines += "  $($Item.Detail)" }
    return ($Lines -join "`r`n")
}
function Add-MenuCopy($Menu, [string]$Header, [string]$Text) {
    $Entry = New-Object System.Windows.Controls.MenuItem
    $Words = New-Object System.Windows.Controls.TextBlock # (a plain string header would turn _ into a shortcut key)
    $Words.Text = $Header
    $Entry.Header = $Words
    $Entry.Tag = $Text
    $Entry.Add_Click({ try { Copy-Text $this.Tag } catch { } })
    [void]$Menu.Items.Add($Entry)
}
# Gives every text box under $Root the row's menu.
function Set-TextBoxMenu($Root, $Menu) {
    $Pending = New-Object System.Collections.Generic.Queue[object]
    $Pending.Enqueue($Root)
    while ($Pending.Count) {
        $Node = $Pending.Dequeue()
        if ($Node -is [System.Windows.Controls.TextBox]) { $Node.ContextMenu = $Menu; continue }
        foreach ($Child in [System.Windows.LogicalTreeHelper]::GetChildren($Node)) { if ($Child -is [System.Windows.DependencyObject]) { $Pending.Enqueue($Child) } }
    }
}
function New-MenuLine {
    $Line = New-Object System.Windows.Controls.Separator
    $Line.Style = $Window.FindResource('MenuLine')
    return $Line
}
function Update-RowMenu($Row, $OpenArgs) {
    $Item = $Row.Tag
    $Menu = $Row.ContextMenu
    $Menu.Items.Clear()
    # The text box under the pointer, if any, and what is selected in it.
    $Node = $OpenArgs.OriginalSource
    while ($Node -and $Node -isnot [System.Windows.Controls.TextBox] -and $Node -ne $Row) {
        $Node = if ($Node -is [System.Windows.Media.Visual]) { [System.Windows.Media.VisualTreeHelper]::GetParent($Node) } else { $null }
    }
    if ($Node -is [System.Windows.Controls.TextBox] -and $Node.SelectedText) {
        Add-MenuCopy $Menu 'Copy' $Node.SelectedText
        [void]$Menu.Items.Add((New-MenuLine))
    }
    if ($Item.Value) {
        $Short = if ($Item.Value.Length -gt 40) { $Item.Value.Substring(0, 39) + '...' } else { $Item.Value }
        Add-MenuCopy $Menu "Copy `"$Short`"" $Item.Value
    }
    # Fields with names of their own (IPv4 address, Build) get an entry each; a list (members, connections) is copied whole.
    $Fields = @($Item.Fields)
    $IsList = $Item.Table -or $Fields.Count -gt 8 -or @($Fields | Where-Object { -not $_.Label }).Count
    if ($Fields.Count -and -not $IsList) { foreach ($F in $Fields) { Add-MenuCopy $Menu "Copy $($F.Label)" $F.Value } }
    elseif ($Fields.Count) { Add-MenuCopy $Menu 'Copy the list' (@($Fields | ForEach-Object { if ($_.Label) { "$($_.Label)`t$($_.Value)" } else { $_.Value } }) -join "`r`n") }
    $Commands = @($Fields | Where-Object { $_.Copy } | ForEach-Object { $_.Copy } | Select-Object -Unique) # (program updates)
    if ($Commands) { Add-MenuCopy $Menu 'Copy the commands' ($Commands -join "`r`n") }
    [void]$Menu.Items.Add((New-MenuLine))
    Add-MenuCopy $Menu 'Copy all of this' (Get-ItemText $Item)
    if ($Item.Table) { Add-MenuCopy $Menu 'Copy as a table (for Excel)' $Item.Table }
}
function Add-DetailRow($Item) {
    $Stack = Get-DetailSection $Item.Section
    $Row = New-Object System.Windows.Controls.Grid
    $Row.Margin = New-Object System.Windows.Thickness 0, 4, 0, 4
    foreach ($Width in 21, 230) {
        $Column = New-Object System.Windows.Controls.ColumnDefinition
        $Column.Width = New-Object System.Windows.GridLength $Width
        [void]$Row.ColumnDefinitions.Add($Column)
    }
    [void]$Row.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
    $Icon = New-DetailIcon $Item.Level
    $Name = New-DetailText $Item.Name '#1F2328' 'SemiBold'
    $Name.Margin = New-Object System.Windows.Thickness 0, 0, 12, 0
    if ($Item.Tip) { $Name.ToolTip = $Item.Tip } # a program's file
    $Right = New-Object System.Windows.Controls.StackPanel
    $ValueColor = if ($Item.Level -in 'Problem', 'Warning') { $DetailLook[$Item.Level].Color } else { '#1F2328' }
    if ($Item.Value) { [void]$Right.Children.Add((New-FieldRow '' $Item.Value $ValueColor 13 -NoLabel)) }
    if ($Item.RecoveryKey) { [void]$Right.Children.Add((New-RecoveryKeyPanel $Item.RecoveryKey)) }
    if ($Item.Usage) { [void]$Right.Children.Add((New-UsageBar $Item.Usage $Item.Level)) }
    if ($Item.Map) { [void]$Right.Children.Add((New-DiskMap $Item.Map)) }
    if (@($Item.Fields).Count) { [void]$Right.Children.Add((New-FieldList $Item.Fields -Section)) }
    if ($Item.Probe) { [void]$Right.Children.Add((New-SwitchProbePanel $Item $Row)) }
    if ($Item.Detail) {
        $DetailText = New-SelectableText $Item.Detail '#6B7280' 12
        $DetailText.Margin = New-Object System.Windows.Thickness -2, 2, 0, 0 # the text box draws its text 2 px in
        [void]$Right.Children.Add($DetailText)
    }
    if ($Item.Action -and $DetailActions[$Item.Action.Kind]) { [void]$Right.Children.Add((New-ActionPanel $Item $Row)) } # (under its explanation)
    Add-OpenLinks $Right "$($Item.Value) $($Item.Detail)"
    # One menu for the row and every text box in it (a text box would otherwise show its own Copy/Paste menu).
    $Row.Background = [System.Windows.Media.Brushes]::Transparent # so a right-click anywhere on the row opens the menu
    $Row.Tag = $Item
    $Menu = New-Object System.Windows.Controls.ContextMenu
    $Menu.Resources.MergedDictionaries.Add($ThemeResources) # its colors (a menu is a window of its own)
    [void]$Menu.Items.Add((New-Object System.Windows.Controls.MenuItem)) # replaced as it opens
    $Row.ContextMenu = $Menu
    $Row.Add_ContextMenuOpening({ param($Source, $OpenArgs) Update-RowMenu $this $OpenArgs })
    Set-TextBoxMenu $Right $Menu
    [System.Windows.Controls.Grid]::SetColumn($Name, 1)
    [System.Windows.Controls.Grid]::SetColumn($Right, 2)
    foreach ($Element in $Icon, $Name, $Right) { [void]$Row.Children.Add($Element) }
    [void]$Stack.Children.Add($Row)
    if ("$($script:Det.DetailsSearch.Text)".Trim()) { Update-DetailFilter }

    # Warnings and problems are also listed at the top; clicking one scrolls to it. Problems come first.
    if ($Item.Level -in 'Problem', 'Warning') {
        $script:Det.AttentionPanel.Visibility = 'Visible'
        $Line = New-Object System.Windows.Controls.DockPanel
        $Line.Margin = New-Object System.Windows.Thickness 0, 2, 0, 2
        $Line.Cursor = [System.Windows.Input.Cursors]::Hand
        $Line.Tag = $Row
        $LineIcon = New-DetailIcon $Item.Level
        [System.Windows.Controls.DockPanel]::SetDock($LineIcon, 'Left')
        [void]$Line.Children.Add($LineIcon)
        $LineText = New-DetailText "$($Item.Name): $($Item.Value)" $DetailLook[$Item.Level].Color
        $LineText.TextWrapping = 'NoWrap' # one line each; the whole text in the tip and in the row it shows
        $LineText.TextTrimming = 'CharacterEllipsis'
        [void]$Line.Children.Add($LineText)
        $Line.ToolTip = "$($Item.Name): $($Item.Value)`nClick to show this item"
        $Line.Add_MouseLeftButtonUp({ param($Source) if (-not $Source.Tag.IsVisible) { $script:Det.DetailsSearch.Text = '' }; $Source.Tag.BringIntoView() })
        $Index = $script:Det.AttentionList.Children.Count
        if ($Item.Level -eq 'Problem') { $Index = @($script:Det.Items | Where-Object { $_.Level -eq 'Problem' }).Count - 1 }
        $script:Det.AttentionList.Children.Insert([Math]::Max(0, [Math]::Min($Index, $script:Det.AttentionList.Children.Count)), $Line)
        Update-AttentionList
    }
}

# System details' tiles (Glance) and Worth a look (Attention) folded away, or not: each choice is kept for next time.
$DetailFoldFiles = @{
    Attention = Join-Path $env:LOCALAPPDATA 'Windows-Fix-Up\attention-folded.txt'
    Glance    = Join-Path $env:LOCALAPPDATA 'Windows-Fix-Up\glance-folded.txt'
}
function Switch-DetailFold([string]$Which) {
    $Folded = -not $script:Det["$($Which)Folded"]
    $script:Det["$($Which)Folded"] = $Folded
    $Path = $DetailFoldFiles[$Which]
    try {
        if ($Folded) {
            New-Item -ItemType Directory -Path (Split-Path $Path) -Force -ErrorAction Stop | Out-Null
            Set-Content -LiteralPath $Path -Value 'Folded' -Encoding Ascii -ErrorAction Stop
        } else { Remove-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue }
    } catch { } # (then it is only for this window)
    if ($Which -eq 'Glance') { Update-GlanceFold } else { Update-AttentionList }
}

# System details opens at most of the screen (85% of its width and 90% of its height, up to 1500 x 1050, and not
# smaller than 1060 x 760 where that fits), or at the size it had when it was closed after being resized or maximized
# (details-size.txt: width, height, and "Maximized").
$DetailSizeFile = Join-Path $env:LOCALAPPDATA 'Windows-Fix-Up\details-size.txt'
function Set-DetailWindowSize($Win) {
    $Area = [System.Windows.SystemParameters]::WorkArea
    $FitWidth = [Math]::Max([double]320, $Area.Width - 16); $FitHeight = [Math]::Max([double]240, $Area.Height - 16)
    $Width = [Math]::Max([Math]::Min(1500.0, $Area.Width * 0.85), [Math]::Min(1060.0, $FitWidth))
    $Height = [Math]::Max([Math]::Min(1050.0, $Area.Height * 0.9), [Math]::Min(760.0, $FitHeight))
    $Maximized = $false
    try {
        $Saved = @("$(Get-Content -LiteralPath $DetailSizeFile -TotalCount 1 -ErrorAction Stop)".Trim() -split '\s+')
        if ($Saved.Count -ge 2 -and $Saved[0] -match '^\d+$' -and $Saved[1] -match '^\d+$') { $Width = [double]$Saved[0]; $Height = [double]$Saved[1]; $Maximized = $Saved -contains 'Maximized' }
    } catch { }
    $Win.Width = [Math]::Round([Math]::Max($Win.MinWidth, [Math]::Min($Width, $FitWidth)))
    $Win.Height = [Math]::Round([Math]::Max($Win.MinHeight, [Math]::Min($Height, $FitHeight)))
    if ($Maximized) { $Win.WindowState = 'Maximized' }
    $script:DetailOpenSize = @($Win.Width, $Win.Height, $Maximized)
}
# Kept only when it was changed: a window left at the size it opened at follows the screen next time (a bigger one, or a laptop's).
function Save-DetailWindowSize($Win) {
    $Maximized = $Win.WindowState -eq 'Maximized'
    $Bounds = if ($Win.WindowState -eq 'Normal') { New-Object System.Windows.Rect $Win.Left, $Win.Top, $Win.ActualWidth, $Win.ActualHeight } else { $Win.RestoreBounds }
    if ($Bounds.IsEmpty -or $Bounds.Width -lt 200 -or $Bounds.Height -lt 200) { return }
    $Open = $script:DetailOpenSize
    if ($Open -and [Math]::Abs($Bounds.Width - $Open[0]) -lt 3 -and [Math]::Abs($Bounds.Height - $Open[1]) -lt 3 -and $Maximized -eq $Open[2]) { return }
    try {
        New-Item -ItemType Directory -Path (Split-Path $DetailSizeFile) -Force -ErrorAction Stop | Out-Null
        Set-Content -LiteralPath $DetailSizeFile -Value "$([int]$Bounds.Width) $([int]$Bounds.Height)$(if ($Maximized) { ' Maximized' })" -Encoding Ascii -ErrorAction Stop
    } catch { }
}

# On a short window (a small laptop screen, or a big one at 150% scaling), the tiles and Worth a look would leave the
# sections little room. So the tiles drop their graphs and bars (and on a very short window the line under the
# number), and Worth a look scrolls in its own area, so that the sections keep 400 pixels, or half of a short window.
# Worth a look always shows two and a half lines: the line cut in half shows there is more.
function Update-DetailTopFit {
    $D = $script:Det
    if (-not $D -or -not $D.Window -or -not $D.DetailsTop) { return }
    $Height = $D.Window.Content.ActualHeight
    if ($Height -le 0) { return }
    $Compact = if ($Height -lt 560) { 2 } elseif ($Height -lt 740) { 1 } else { 0 }
    if ($D.GlanceCompact -ne $Compact) { $D.GlanceCompact = $Compact; Update-GlanceCompact }
    $Fixed = $D.DetailsTop.ActualHeight - $D.AttentionScroll.ActualHeight
    $Keep = [Math]::Min(400.0, 0.5 * $Height) + 12 # (and the gap above the sections)
    $Max = [Math]::Floor([Math]::Max(56.0, $Height - $Keep - $Fixed))
    if ($D.AttentionScroll.MaxHeight -ne $Max) { $D.AttentionScroll.MaxHeight = $Max }
}
function Update-GlanceCompact {
    if (-not $script:Det.Glance) { return }
    $Compact = [int]$script:Det.GlanceCompact
    foreach ($Tile in $script:Det.Glance.Values) {
        # (Another computer's tiles have one reading, or none: no line to draw.)
        if ($Tile.Canvas) { $Tile.Canvas.Visibility = if ($Compact -ge 1 -or $script:Det.GlanceRemote) { 'Collapsed' } else { 'Visible' } }
        if ($Tile.Track) { $Tile.Track.Visibility = if ($Compact -ge 1) { 'Collapsed' } else { 'Visible' } }
        $Tile.Sub.Visibility = if ($Compact -ge 2) { 'Collapsed' } else { 'Visible' }
    }
}

function Update-GlanceFold {
    $Folded = [bool]$script:Det.GlanceFolded
    $script:Det.GlanceTiles.Visibility = if ($Folded) { 'Collapsed' } else { 'Visible' }
    $script:Det.GlanceFoldGlyph.Text = if ($Folded) { [string][char]0xE70D } else { [string][char]0xE70E } # down, up
    $script:Det.GlanceFoldText.Text = if ($Folded) { 'Show tiles' } else { 'Hide tiles' }
    $script:Det.GlanceFold.ToolTip = if ($Folded) { 'Show the processor, memory, drive activity, network, drive, restart, security and updates tiles' } else { 'Hide the processor, memory, drive activity, network, drive, restart, security and updates tiles' }
}

# Worth a look: how many problems and warnings, then every one of them, a line each (problems first).
# --- Timeline: the last 14 days, day by day (the collector's Timeline check) ---
# Each kind of event: its name in the filters, its icon, and its colors (a tinted circle with the icon in the accent
# color). A problem is red and a warning amber, whatever its kind.
$TimelineKinds = [ordered]@{
    Problem = @{ Label = 'Problems'; Glyph = 0xE7BA; Accent = '#B54708'; Tint = '#FEF0C7' }
    Update  = @{ Label = 'Updates'; Glyph = 0xE895; Accent = '#0067C0'; Tint = '#E8F1FB' }
    Program = @{ Label = 'Programs'; Glyph = 0xE71D; Accent = '#6E3FC4'; Tint = '#F1EBFB' }
    Driver  = @{ Label = 'Devices and drivers'; Glyph = 0xE772; Accent = '#0E7490'; Tint = '#E6F4F7' }
    Power   = @{ Label = 'Starts and sleep'; Glyph = 0xE7E8; Accent = '#4B5563'; Tint = '#F1F2F4' }
    Session = @{ Label = 'Sign-ins and locks'; Glyph = 0xE72E; Accent = '#B4236C'; Tint = '#FCE7F3' }
    Network = @{ Label = 'Network'; Glyph = 0xE701; Accent = '#4F46E5'; Tint = '#EEF2FF' }
    Change  = @{ Label = 'Checks and repairs'; Glyph = 0xE90F; Accent = '#107C10'; Tint = '#E7F4E7' }
}
$TimelinePage = 150 # events drawn at a time (each costs the window time); "Show more" adds as many again

function Get-TimelineLook($Event) {
    switch ("$($Event.Level)") {
        'Problem' { return @{ Glyph = 0xE783; Accent = '#B42318'; Tint = '#FEE4E2' } }
        'Warning' { return @{ Glyph = 0xE7BA; Accent = '#B54708'; Tint = '#FEF0C7' } }
    }
    $Kind = $TimelineKinds["$($Event.Kind)"]
    if ($Event.Kind -eq 'Session') {
        if ("$($Event.What)" -like 'Unlocked*') { return @{ Glyph = 0xE8D7; Accent = $Kind.Accent; Tint = $Kind.Tint } } # (a key)
        if ("$($Event.What)" -notlike 'Locked*') { return @{ Glyph = 0xE77B; Accent = $Kind.Accent; Tint = $Kind.Tint } } # (a person: signing in and out)
    }
    if ($Kind) { return $Kind } else { return $TimelineKinds.Change }
}
function Test-TimelineKind($Event, [string]$Filter) {
    if ($Filter -eq 'All') { return $true }
    if ($Filter -eq 'Problem') { return $Event.Kind -eq 'Problem' -or $Event.Level -in 'Problem', 'Warning' }
    return $Event.Kind -eq $Filter
}

# Details (the sections) or Timeline, in the same place under the tiles. Find in details searches the one shown.
function Show-DetailView([string]$View) {
    $D = $script:Det
    if ($D.View -eq $View) { return }
    $D.View = $View
    $Timeline = $View -eq 'Timeline'
    if ($D.ViewTimeline.IsChecked -ne $Timeline) { $D.ViewTimeline.IsChecked = $Timeline }
    if ($D.ViewDetails.IsChecked -eq $Timeline) { $D.ViewDetails.IsChecked = -not $Timeline }
    $D.DetailsBody.Visibility = if ($Timeline) { 'Collapsed' } else { 'Visible' }
    $D.TimelinePanel.Visibility = if ($Timeline) { 'Visible' } else { 'Collapsed' }
    $D.DetailsSearch.Tag = if ($Timeline) { 'Find in timeline' } else { 'Find in details' }
    if ($Timeline) { Update-Timeline } else { Update-DetailFilter }
    $D.Window.UpdateLayout()
}

# The timeline's red count on its tab: the problems and warnings in it.
function Update-TimelineBadge {
    $D = $script:Det
    $Count = if ($D.Timeline) { @($D.Timeline.Events | Where-Object { $_.Level -in 'Problem', 'Warning' }).Count } else { 0 }
    $D.TimelineBadge.Visibility = if ($Count) { 'Visible' } else { 'Collapsed' }
    $D.TimelineBadgeText.Text = "$Count"
    $D.TimelineBadge.ToolTip = "$Count problem(s) and warning(s) in the last 14 days"
}

# Draws the timeline: a summary, a bar for each day (problems red, warnings amber, the rest blue; a click shows only
# that day), the kinds to choose from with their counts, and the events by day on a line, newest first. Drawn when
# shown, and again when the kind, the day or the words in Find change.
function Update-Timeline {
    $D = $script:Det
    if (-not $D -or $D.View -ne 'Timeline') { return }
    $D.TimelineStrip.Children.Clear(); $D.TimelineStrip.ColumnDefinitions.Clear()
    $D.TimelineFilters.Children.Clear(); $D.TimelineList.Children.Clear()
    $Data = $D.Timeline
    if (-not $Data) { $D.TimelineSummary.Text = 'Collecting... The timeline appears when the details have been read.'; $D.TimelineRange.Text = ''; return }
    if ($Data.Failed) { $D.TimelineSummary.Text = 'The timeline could not be read on this computer.'; $D.TimelineRange.Text = ''; return }
    $All = @($Data.Events)
    $Today = (Get-Date).Date
    $First = $Today.AddDays(-13)
    $D.TimelineRange.Text = "$($First.ToString('d MMM')) to $($Today.ToString('d MMM'))"
    $Bad = @($All | Where-Object { $_.Level -in 'Problem', 'Warning' }).Count
    $Parts = @(
        if ($Bad) { "$Bad problem(s) and warning(s)" }
        foreach ($K in 'Update', 'Program') { $N = @($All | Where-Object { $_.Kind -eq $K -and $_.Level -notin 'Problem', 'Warning' }).Count; if ($N) { "$N $($K.ToLower())$(if ($N -ne 1) { 's' })" } }
    )
    $D.TimelineSummary.Text = if (-not $All) { 'Nothing was logged in the last 14 days.' } else {
        "$($All.Count) events in the last 14 days$(if ($Parts) { ': ' + ($Parts -join ', ') })." + $(if ($Data.Total -gt $All.Count) { " The newest $($All.Count) of $($Data.Total) are shown." } else { '' })
    }
    $Query = "$($D.DetailsSearch.Text)".Trim()
    $Searched = @($All | Where-Object { -not $Query -or (Test-SearchMatch "$($_.What) $($_.Detail)" $Query) })
    $Filter = if ($D.TimelineFilter) { $D.TimelineFilter } else { 'All' }
    $Matching = @($Searched | Where-Object { Test-TimelineKind $_ $Filter })

    # A bar for each day, oldest on the left.
    $ByDay = @{}
    foreach ($E in $Matching) { $Key = ([datetime]$E.When).Date.ToString('yyyyMMdd'); if (-not $ByDay.ContainsKey($Key)) { $ByDay[$Key] = New-Object System.Collections.ArrayList }; [void]$ByDay[$Key].Add($E) }
    $Most = 4; foreach ($V in $ByDay.Values) { if ($V.Count -gt $Most) { $Most = $V.Count } }
    for ($i = 0; $i -lt 14; $i++) {
        $Day = $First.AddDays($i)
        $Key = $Day.ToString('yyyyMMdd')
        $Events = @(if ($ByDay.ContainsKey($Key)) { $ByDay[$Key].ToArray() })
        [void]$D.TimelineStrip.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
        $Cell = New-Object System.Windows.Controls.Border
        $Cell.CornerRadius = New-Object System.Windows.CornerRadius 6
        $Cell.Margin = New-Object System.Windows.Thickness 2, 0, 2, 0
        $Cell.Padding = New-Object System.Windows.Thickness 0, 4, 0, 2
        $Cell.Cursor = [System.Windows.Input.Cursors]::Hand
        $Cell.Tag = $Day
        $Chosen = $D.TimelineDay -and $D.TimelineDay -eq $Day
        $Cell.Background = if ($Chosen) { New-Brush '#E8F1FB' } else { [System.Windows.Media.Brushes]::Transparent }
        [System.Windows.Controls.Grid]::SetColumn($Cell, $i)
        $Dock = New-Object System.Windows.Controls.DockPanel
        $Label = New-Object System.Windows.Controls.StackPanel
        [System.Windows.Controls.DockPanel]::SetDock($Label, 'Bottom')
        $IsToday = $Day -eq $Today
        $Number = New-DetailText $(if ($IsToday) { 'Today' } else { $Day.ToString('%d') }) $(if ($IsToday -or $Chosen) { '#0067C0' } else { '#374151' }) $(if ($IsToday -or $Chosen) { 'SemiBold' } else { 'Normal' }) 11
        $Number.HorizontalAlignment = 'Center'
        [void]$Label.Children.Add($Number)
        $Week = New-DetailText $Day.ToString('ddd') '#8A9099' 'Normal' 10
        $Week.HorizontalAlignment = 'Center'
        if (-not $IsToday) { [void]$Label.Children.Add($Week) }
        [void]$Dock.Children.Add($Label)
        $Bar = New-Object System.Windows.Controls.StackPanel
        $Bar.VerticalAlignment = 'Bottom'
        $Bar.Margin = New-Object System.Windows.Thickness 0, 0, 0, 4
        $Bar.MaxWidth = 26
        $Red = @($Events | Where-Object { $_.Level -eq 'Problem' }).Count
        $Amber = @($Events | Where-Object { $_.Level -eq 'Warning' }).Count
        $Rest = $Events.Count - $Red - $Amber
        if ($Events.Count) {
            foreach ($Part in @(@($Red, '#B42318'), @($Amber, '#B54708'), @($Rest, '#0067C0'))) {
                if (-not $Part[0]) { continue }
                $Block = New-Object System.Windows.Controls.Border
                $Block.Height = [Math]::Max(3.0, 36.0 * $Part[0] / $Most)
                $Block.CornerRadius = New-Object System.Windows.CornerRadius 3
                $Block.Margin = New-Object System.Windows.Thickness 0, 1, 0, 0
                $Block.Background = New-Brush $Part[1]
                if ($Part[1] -eq '#0067C0') { $Block.Opacity = 0.55 }
                [void]$Bar.Children.Add($Block)
            }
        } else {
            $Flat = New-Object System.Windows.Controls.Border
            $Flat.Height = 2; $Flat.CornerRadius = New-Object System.Windows.CornerRadius 1
            $Flat.Background = New-Brush '#E5E7EB'
            [void]$Bar.Children.Add($Flat)
        }
        [void]$Dock.Children.Add($Bar)
        $Cell.Child = $Dock
        $What = if ($Events.Count) { "$($Events.Count) event(s)$(if ($Red -or $Amber) { ", $($Red + $Amber) of them problems or warnings" })" } else { 'nothing' }
        $Cell.ToolTip = "$($Day.ToString('dddd d MMMM')): $What.`n$(if ($Chosen) { 'Click to show every day again.' } else { 'Click to show only this day.' })"
        $Cell.Add_MouseEnter({ if (-not ($script:Det.TimelineDay -and $script:Det.TimelineDay -eq $this.Tag)) { $this.Background = New-Brush '#F3F6FA' } })
        $Cell.Add_MouseLeave({ if (-not ($script:Det.TimelineDay -and $script:Det.TimelineDay -eq $this.Tag)) { $this.Background = [System.Windows.Media.Brushes]::Transparent } })
        $Cell.Add_MouseLeftButtonUp({
            $script:Det.TimelineDay = if ($script:Det.TimelineDay -and $script:Det.TimelineDay -eq $this.Tag) { $null } else { $this.Tag }
            $script:Det.TimelineLimit = $TimelinePage
            Update-Timeline
        })
        [void]$D.TimelineStrip.Children.Add($Cell)
    }

    # The kinds, with how many of each (after Find); and the chosen day, to go back to every day.
    $Chips = @(@{ Key = 'All'; Label = 'All'; Glyph = 0xE8FD; Accent = '#0067C0'; Tint = '#E8F1FB'; Count = $Searched.Count })
    foreach ($K in $TimelineKinds.Keys) {
        $N = @($Searched | Where-Object { Test-TimelineKind $_ $K }).Count
        if ($N) { $Look = $TimelineKinds[$K]; $Chips += @{ Key = $K; Label = $Look.Label; Glyph = $Look.Glyph; Accent = $Look.Accent; Tint = $Look.Tint; Count = $N } }
    }
    if ($D.TimelineDay) { $Chips += @{ Key = 'Day'; Label = "Only $($D.TimelineDay.ToString('ddd d MMM'))"; Glyph = 0xE711; Accent = '#0067C0'; Tint = '#E8F1FB'; Count = $null } }
    foreach ($C in $Chips) {
        $Chip = New-Object System.Windows.Controls.Border
        $Chip.CornerRadius = New-Object System.Windows.CornerRadius 14
        $Chip.Padding = New-Object System.Windows.Thickness 10, 4, 12, 5
        $Chip.Margin = New-Object System.Windows.Thickness 0, 0, 8, 6
        $Chip.BorderThickness = New-Object System.Windows.Thickness 1
        $Chip.Cursor = [System.Windows.Input.Cursors]::Hand
        $On = $C.Key -eq $Filter -or $C.Key -eq 'Day'
        $Chip.Background = if ($On) { New-Brush $C.Tint } else { New-Brush '#FFFFFF' }
        $Chip.BorderBrush = if ($On) { New-Brush $C.Accent } else { New-Brush '#E1E5EB' }
        $Chip.Tag = $C.Key
        $Line = New-Object System.Windows.Controls.StackPanel
        $Line.Orientation = 'Horizontal'
        $Icon = New-DetailText ([string][char]$C.Glyph) $C.Accent 'Normal' 11
        $Icon.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
        $Icon.Margin = New-Object System.Windows.Thickness 0, 2, 7, 0
        [void]$Line.Children.Add($Icon)
        [void]$Line.Children.Add((New-DetailText $C.Label $(if ($On) { '#1F2328' } else { '#374151' }) $(if ($On) { 'SemiBold' } else { 'Normal' }) 12))
        if ($null -ne $C.Count) { $Num = New-DetailText "$($C.Count)" '#6B7280' 'Normal' 12; $Num.Margin = New-Object System.Windows.Thickness 6, 0, 0, 0; [void]$Line.Children.Add($Num) }
        $Chip.Child = $Line
        $Chip.ToolTip = if ($C.Key -eq 'Day') { 'Show every day again' } elseif ($C.Key -eq 'All') { 'Show every kind of event' } else { "Show only $($C.Label.ToLower())" }
        $Chip.Add_MouseLeftButtonUp({
            if ($this.Tag -eq 'Day') { $script:Det.TimelineDay = $null } else { $script:Det.TimelineFilter = $this.Tag }
            $script:Det.TimelineLimit = $TimelinePage
            Update-Timeline
        })
        [void]$D.TimelineFilters.Children.Add($Chip)
    }

    # The events by day, newest first.
    $Shown = @($Matching | Where-Object { -not $D.TimelineDay -or ([datetime]$_.When).Date -eq $D.TimelineDay })
    if (-not $Shown) {
        $None = New-DetailText $(if ($All) { 'Nothing matches. Choose All, or clear Find.' } else { 'Nothing was logged in the last 14 days: no updates, installs, problems or restarts.' }) '#6B7280' 'Normal' 13
        $None.Margin = New-Object System.Windows.Thickness 0, 14, 0, 0
        [void]$D.TimelineList.Children.Add($None)
        return
    }
    $Limit = if ($D.TimelineLimit) { $D.TimelineLimit } else { $TimelinePage }
    $Page = @($Shown | Select-Object -First $Limit)
    foreach ($Group in @($Page | Group-Object { ([datetime]$_.When).Date.ToString('yyyyMMdd') } | Sort-Object Name -Descending)) {
        $Day = ([datetime]$Group.Group[0].When).Date
        $Head = New-Object System.Windows.Controls.DockPanel
        $Head.Margin = New-Object System.Windows.Thickness 0, 14, 0, 6
        $Count = New-DetailText "$(@($Shown | Where-Object { ([datetime]$_.When).Date -eq $Day }).Count) event(s)" '#8A9099' 'Normal' 12
        $Count.VerticalAlignment = 'Bottom'
        [System.Windows.Controls.DockPanel]::SetDock($Count, 'Right')
        [void]$Head.Children.Add($Count)
        $Name = if ($Day -eq $Today) { "Today, $($Day.ToString('dddd d MMMM'))" } elseif ($Day -eq $Today.AddDays(-1)) { "Yesterday, $($Day.ToString('dddd d MMMM'))" } else { $Day.ToString('dddd d MMMM') }
        $Title = New-DetailText $Name '#1F2328' 'SemiBold' 14
        $Title.FontFamily = $Window.FindResource('HeadingFont')
        [void]$Head.Children.Add($Title)
        [void]$D.TimelineList.Children.Add($Head)
        $Items = @($Group.Group)
        for ($j = 0; $j -lt $Items.Count; $j++) {
            $E = $Items[$j]
            $Look = Get-TimelineLook $E
            $Entry = New-Object System.Windows.Controls.Border
            $Entry.CornerRadius = New-Object System.Windows.CornerRadius 6
            $Entry.Background = [System.Windows.Media.Brushes]::Transparent
            $Grid = New-Object System.Windows.Controls.Grid
            foreach ($W in 78, 40) { $Col = New-Object System.Windows.Controls.ColumnDefinition; $Col.Width = New-Object System.Windows.GridLength $W; [void]$Grid.ColumnDefinitions.Add($Col) }
            [void]$Grid.ColumnDefinitions.Add((New-Object System.Windows.Controls.ColumnDefinition))
            # The time (none for a program whose installer records only the day).
            $Time = New-DetailText $(if ($E.DayOnly) { '' } else { ([datetime]$E.When).ToString('t') }) '#6B7280' 'Normal' 12
            $Time.HorizontalAlignment = 'Right'
            $Time.Margin = New-Object System.Windows.Thickness 0, 5, 12, 0
            [void]$Grid.Children.Add($Time)
            # The line through the day, and the event's circle on it.
            $Rail = New-Object System.Windows.Controls.Grid
            [System.Windows.Controls.Grid]::SetColumn($Rail, 1)
            if ($Items.Count -gt 1) {
                $Track = New-Object System.Windows.Shapes.Rectangle
                $Track.Width = 2
                $Track.Fill = New-Brush '#E1E5EB'
                $Track.HorizontalAlignment = 'Center'
                if ($j -eq $Items.Count - 1) { $Track.VerticalAlignment = 'Top'; $Track.Height = 14 }
                elseif ($j -eq 0) { $Track.Margin = New-Object System.Windows.Thickness 0, 14, 0, 0 }
                [void]$Rail.Children.Add($Track)
            }
            $Dot = New-Object System.Windows.Controls.Border
            $Dot.Width = 26; $Dot.Height = 26
            $Dot.CornerRadius = New-Object System.Windows.CornerRadius 13
            $Dot.VerticalAlignment = 'Top'
            $Dot.Margin = New-Object System.Windows.Thickness 0, 1, 0, 0
            $Dot.Background = New-Brush $Look.Tint
            $Dot.BorderBrush = New-Brush '#FFFFFF'
            $Dot.BorderThickness = New-Object System.Windows.Thickness 2
            $Glyph = New-DetailText ([string][char]$Look.Glyph) $Look.Accent 'Normal' 11
            $Glyph.FontFamily = New-Object System.Windows.Media.FontFamily 'Segoe MDL2 Assets'
            $Glyph.HorizontalAlignment = 'Center'; $Glyph.VerticalAlignment = 'Center'
            $Dot.Child = $Glyph
            [void]$Rail.Children.Add($Dot)
            [void]$Grid.Children.Add($Rail)
            # What happened, and more about it.
            $Body = New-Object System.Windows.Controls.StackPanel
            $Body.Margin = New-Object System.Windows.Thickness 6, 4, 8, 12
            [System.Windows.Controls.Grid]::SetColumn($Body, 2)
            $Color = switch ("$($E.Level)") { 'Problem' { '#B42318' } 'Warning' { '#B54708' } default { '#1F2328' } }
            $Text = New-DetailText "$($E.What)" $Color $(if ($E.Level -eq 'Problem') { 'SemiBold' } else { 'Normal' }) 13
            $Text.TextWrapping = 'Wrap'
            [void]$Body.Children.Add($Text)
            if ($E.Detail) { $More = New-DetailText "$($E.Detail)" '#6B7280' 'Normal' 12; $More.TextWrapping = 'Wrap'; $More.Margin = New-Object System.Windows.Thickness 0, 1, 0, 0; [void]$Body.Children.Add($More) }
            [void]$Grid.Children.Add($Body)
            $Entry.Child = $Grid
            # A click shows the row with its details.
            if ($E.Row) {
                $Entry.Tag = "$($E.Row)"
                $Entry.Cursor = [System.Windows.Input.Cursors]::Hand
                $Entry.ToolTip = "Click to see $($E.Row) in Details"
                $Entry.Add_MouseEnter({ $this.Background = New-Brush '#F3F6FA' })
                $Entry.Add_MouseLeave({ $this.Background = [System.Windows.Media.Brushes]::Transparent })
                $Entry.Add_MouseLeftButtonUp({ $Row = "$($this.Tag)"; Show-DetailView 'Details'; Show-DetailRow @($Row) '' })
            }
            [void]$D.TimelineList.Children.Add($Entry)
        }
    }
    if ($Shown.Count -gt $Page.Count) {
        $Next = New-Object System.Windows.Controls.Button
        $Next.Content = "Show $([Math]::Min($TimelinePage, $Shown.Count - $Page.Count)) more ($($Shown.Count - $Page.Count) left)"
        $Next.HorizontalAlignment = 'Left'
        $Next.Margin = New-Object System.Windows.Thickness 118, 6, 0, 0
        $Next.Add_Click({ $script:Det.TimelineLimit = ($(if ($script:Det.TimelineLimit) { $script:Det.TimelineLimit } else { $TimelinePage })) + $TimelinePage; Update-Timeline })
        [void]$D.TimelineList.Children.Add($Next)
    }
}

function Update-AttentionList {
    $Lines = @($script:Det.AttentionList.Children)
    $Problems = @($Lines | Where-Object { $_.Tag.Tag.Level -eq 'Problem' }).Count
    $Warnings = $Lines.Count - $Problems
    $script:Det.AttentionCount.Text = (@(
        if ($Problems) { "$Problems problem$(if ($Problems -ne 1) { 's' })" }
        if ($Warnings) { "$Warnings warning$(if ($Warnings -ne 1) { 's' })" }
    ) -join ', ')
    $Folded = [bool]$script:Det.AttentionFolded
    $script:Det.AttentionList.Visibility = if ($Folded) { 'Collapsed' } else { 'Visible' }
    $script:Det.AttentionChevron.Text = if ($Folded) { [string][char]0xE76C } else { [string][char]0xE70D } # right, down
    $script:Det.AttentionHeader.ToolTip = if ($Folded) { 'Show the list' } else { 'Hide the list' }
    $script:Det.AttentionPanel.Visibility = if ($Lines.Count) { 'Visible' } else { 'Collapsed' }
}

# "Find in details": shows the rows whose section, name, value, fields or explanation contain every word typed, and
# hides sections left empty. The report (Copy, Save) always has everything.
function Update-DetailFilter {
    if ($script:Det.View -eq 'Timeline') { Update-Timeline; return }
    $Query = "$($script:Det.DetailsSearch.Text)".Trim()
    $Shown = 0
    foreach ($Card in @($script:Det.SectionsPanel.Children)) {
        $Any = $false
        foreach ($Row in @($Card.Child.Children)) {
            if ($Row -isnot [System.Windows.Controls.Grid] -or -not $Row.Tag) { continue }
            $I = $Row.Tag
            $Text = "$($I.Section) $($I.Name) $($I.Value) $($I.Detail) " + ((@($I.Fields) | ForEach-Object { "$($_.Label) $($_.Value)" }) -join ' ')
            $Match = -not $Query -or (Test-SearchMatch $Text $Query)
            $Row.Visibility = if ($Match) { 'Visible' } else { 'Collapsed' }
            if ($Match) { $Any = $true; $Shown++ }
        }
        $Card.Visibility = if ($Any -or -not $Query) { 'Visible' } else { 'Collapsed' }
    }
    foreach ($Link in @($script:Det.SectionLinks.Children)) { $Link.Visibility = $Link.Tag.Visibility } # sections Find hides
    $script:Det.DetailsNoMatch.Text = "Nothing in the details matches `"$Query`"."
    $script:Det.DetailsNoMatch.Visibility = if ($Query -and -not $Shown) { 'Visible' } else { 'Collapsed' }
}

# The details as plain text, for pasting into a message or saving.
function Get-DetailReport {
    $Lines = New-Object System.Collections.Generic.List[string]
    $Lines.Add("Windows Fix-Up $ScriptVersion - system details for $($script:Det.Computer), $((Get-Date).ToString('g'))")
    $Attention = @($script:Det.Items | Where-Object { $_.Level -in 'Problem', 'Warning' } | Sort-Object { if ($_.Level -eq 'Problem') { 0 } else { 1 } })
    if ($Attention) {
        $Lines.Add('')
        $Lines.Add('WORTH A LOOK')
        foreach ($I in $Attention) { $Lines.Add("  [$($DetailLook[$I.Level].Mark)] $($I.Name): $($I.Value)") }
    }
    $Section = $null
    foreach ($I in $script:Det.Items) {
        if ($I.Section -ne $Section) { $Section = $I.Section; $Lines.Add(''); $Lines.Add($Section.ToUpper()) }
        $Lines.Add("  [$($DetailLook[$I.Level].Mark)] $($I.Name): $($I.Value)")
        # A program's file (shown on hover in the window) goes after it.
        if ($I.Tip) { $Lines.Add("        Program file: $($I.Tip -replace "`n", '; ')") }
        foreach ($F in @($I.Fields)) {
            $Tip = if ($F.Tip) { " ($($F.Tip))" } else { '' }
            $Lines.Add($(if ($F.Label) { "        $($F.Label): $($F.Value)$Tip" } else { "        $($F.Value)$Tip" }))
        }
        if ($I.Detail) { $Lines.Add("        $($I.Detail)") }
    }
    # The timeline, newest first.
    if ($script:Det.Timeline -and @($script:Det.Timeline.Events).Count) {
        $Lines.Add('')
        $Lines.Add('TIMELINE (LAST 14 DAYS)')
        foreach ($E in @($script:Det.Timeline.Events)) {
            $Mark = switch ("$($E.Level)") { 'Problem' { '[x]' } 'Warning' { '[!]' } default { '   ' } }
            $When = ([datetime]$E.When).ToString($(if ($E.DayOnly) { 'yyyy-MM-dd' } else { 'yyyy-MM-dd HH:mm' }))
            $Lines.Add("  $($When.PadRight(16)) $Mark $($E.What)$(if ($E.Detail) { " ($($E.Detail))" })")
        }
    }
    $Lines.Add('')
    $Lines.Add('[x] problem  [!] warning  [i] note  [+] OK  [-] information')
    return ($Lines -join "`r`n")
}

# The same report as a web page that opens in any browser: Worth a look first, a link to each section, every item with
# its mark, fields and explanation, and drive space as a bar. One file, no scripts, nothing loaded from the internet;
# it prints well too. Like the text report, it never contains a recovery key or the product key.
function Get-DetailHtmlReport {
    function Get-HtmlText([string]$Text) { [System.Net.WebUtility]::HtmlEncode($Text) }
    $Words = @{ Problem = 'Problem'; Warning = 'Warning'; Note = 'Note'; OK = 'OK'; Info = 'Info' }
    function Get-ItemHtml($I) {
        $Look = $DetailLook[$I.Level]
        $Parts = New-Object System.Collections.Generic.List[string]
        $Parts.Add("<div class=`"item $($I.Level.ToLower())`"><span class=`"mark`" style=`"background:$($Look.Color)`">$($Words[$I.Level])</span><div class=`"body`"><div class=`"line`"><b>$(Get-HtmlText $I.Name)</b> <span class=`"value`">$(Get-HtmlText $I.Value)</span></div>")
        if ($I.Usage -and $I.Usage.Size) {
            $Used = [Math]::Round(100 * ([double]$I.Usage.Size - [double]$I.Usage.Free) / [double]$I.Usage.Size)
            $Parts.Add("<div class=`"bar`"><div style=`"width:$([Math]::Max(0, [Math]::Min(100, $Used)))%;background:$(if ($I.Level -in 'Problem', 'Warning') { '#B42318' } elseif ($I.Level -eq 'Note') { '#B54708' } else { '#0067C0' })`"></div></div>")
        }
        $Fields = @($I.Fields)
        if ($Fields) {
            $Parts.Add('<table class="fields">')
            foreach ($F in $Fields) { $File = if ($F.Tip) { ' <span class="file">' + (Get-HtmlText $F.Tip) + '</span>' } else { '' }; $Parts.Add("<tr><th>$(Get-HtmlText $F.Label)</th><td>$(Get-HtmlText $F.Value)$File</td></tr>") }
            $Parts.Add('</table>')
        }
        if ($I.Detail) { $Parts.Add("<div class=`"detail`">$(Get-HtmlText $I.Detail)</div>") }
        if ($I.Tip) { $Parts.Add("<div class=`"detail`">Program file: $(Get-HtmlText ($I.Tip -replace "`n", '; '))</div>") }
        $Parts.Add('</div></div>')
        return ($Parts -join '')
    }
    $Sections = [ordered]@{}
    foreach ($I in $script:Det.Items) { if (-not $Sections.Contains($I.Section)) { $Sections[$I.Section] = New-Object System.Collections.Generic.List[object] }; $Sections[$I.Section].Add($I) }
    $Attention = @($script:Det.Items | Where-Object { $_.Level -in 'Problem', 'Warning' } | Sort-Object { if ($_.Level -eq 'Problem') { 0 } else { 1 } })
    $Title = "System details for $($script:Det.Computer)"
    $Html = New-Object System.Collections.Generic.List[string]
    $Html.Add("<!DOCTYPE html><html lang=`"en`"><head><meta charset=`"utf-8`"><meta name=`"viewport`" content=`"width=device-width, initial-scale=1`"><title>$(Get-HtmlText $Title)</title><style>")
    $Html.Add('body{font-family:"Segoe UI",system-ui,sans-serif;font-size:14px;color:#1F2328;background:#F1F4F8;margin:0;padding:24px}main{max-width:980px;margin:0 auto}')
    $Html.Add('h1{font-size:22px;margin:0 0 2px}h2{font-size:16px;margin:0 0 8px}.sub{color:#4B5563;margin-bottom:12px}.card{background:#fff;border:1px solid #E1E5EB;border-radius:10px;padding:14px 18px;margin-bottom:12px}')
    $Html.Add('nav a{display:inline-block;background:#F1F2F4;border-radius:11px;padding:2px 10px;margin:0 6px 6px 0;color:#374151;text-decoration:none;font-size:12px}nav a:hover{background:#E8F1FB}')
    $Html.Add('.item{display:flex;gap:10px;padding:6px 0;border-top:1px solid #F1F2F4}.item:first-of-type{border-top:0}.mark{flex:0 0 64px;height:18px;line-height:18px;border-radius:9px;color:#fff;font-size:11px;text-align:center;margin-top:1px}')
    $Html.Add('.body{flex:1;min-width:0}.problem .value,.warning .value{font-weight:600}.problem .value{color:#B42318}.warning .value{color:#B54708}.detail{color:#6B7280;font-size:12px;margin-top:2px}')
    $Html.Add('.fields{border-collapse:collapse;margin-top:3px;font-size:13px}.fields th{text-align:left;font-weight:normal;color:#6B7280;padding:1px 14px 1px 0;vertical-align:top;white-space:nowrap}.fields td{padding:1px 0;word-break:break-word}.file{color:#6B7280;font-size:12px}')
    $Html.Add('.timeline{border-collapse:collapse;width:100%}.timeline td{padding:3px 0;vertical-align:top;border-top:1px solid #F1F2F4}.timeline .time{width:80px;color:#6B7280;font-size:12px;padding-right:12px;white-space:nowrap}.timeline .day{text-align:left;padding:12px 0 4px;font-size:14px}.timeline .problem .what{color:#B42318;font-weight:600}.timeline .warning .what{color:#B54708}')
    $Html.Add('.bar{height:10px;max-width:560px;background:#E5E7EB;border-radius:5px;overflow:hidden;margin-top:4px}.bar div{height:100%}.foot{color:#6B7280;font-size:12px}')
    $Html.Add('@media print{body{background:#fff;padding:0}.card{break-inside:avoid;border-color:#ccc}nav{display:none}.mark{-webkit-print-color-adjust:exact;print-color-adjust:exact}}')
    $Html.Add('</style></head><body><main>')
    $Html.Add("<div class=`"card`"><h1>$(Get-HtmlText $Title)</h1><div class=`"sub`">Windows Fix-Up $(Get-HtmlText $ScriptVersion), $(Get-HtmlText (Get-Date).ToString('f')). Read-only: nothing was changed.</div><nav>")
    $Index = 0
    foreach ($Name in $Sections.Keys) { $Index++; $Html.Add("<a href=`"#s$Index`">$(Get-HtmlText $Name)</a>") }
    $TimelineEvents = if ($script:Det.Timeline) { @($script:Det.Timeline.Events) } else { @() }
    if ($TimelineEvents) { $Html.Add('<a href="#timeline">Timeline</a>') }
    $Html.Add('</nav>')
    if ($Attention) { $Html.Add('<h2 style="margin-top:8px">Worth a look</h2>'); foreach ($I in $Attention) { $Html.Add((Get-ItemHtml $I)) } }
    $Html.Add('</div>')
    $Index = 0
    foreach ($Name in $Sections.Keys) {
        $Index++
        $Html.Add("<section class=`"card`" id=`"s$Index`"><h2>$(Get-HtmlText $Name)</h2>")
        foreach ($I in $Sections[$Name]) { $Html.Add((Get-ItemHtml $I)) }
        $Html.Add('</section>')
    }
    if ($TimelineEvents) {
        $Html.Add('<section class="card" id="timeline"><h2>Timeline (last 14 days)</h2><table class="timeline">')
        $LastDay = $null
        foreach ($E in $TimelineEvents) {
            $When = [datetime]$E.When
            if ($When.Date -ne $LastDay) { $LastDay = $When.Date; $Html.Add("<tr><th colspan=`"2`" class=`"day`">$(Get-HtmlText $When.ToString('dddd d MMMM yyyy'))</th></tr>") }
            $Class = switch ("$($E.Level)") { 'Problem' { ' class="problem"' } 'Warning' { ' class="warning"' } default { '' } }
            $Time = if ($E.DayOnly) { '' } else { Get-HtmlText $When.ToString('t') }
            $More = if ($E.Detail) { '<div class="detail">' + (Get-HtmlText "$($E.Detail)") + '</div>' } else { '' }
            $Html.Add("<tr$Class><td class=`"time`">$Time</td><td><span class=`"what`">$(Get-HtmlText "$($E.What)")</span>$More</td></tr>")
        }
        $Html.Add('</table></section>')
    }
    $Html.Add('<p class="foot">This report includes the computer name, serial number, accounts and network details: share it only with someone you trust.</p></main></body></html>')
    return ($Html -join "`n")
}
$Ui.DetailsButton.Add_Click({ Show-SystemDetails })
$Ui.HistoryButton.Add_Click({ Show-RunHistory })
$Ui.PickStepsButton.Add_Click({ Show-StepPicker })
if ((Get-RunLogs).Count) { $Ui.HistoryButton.Visibility = 'Visible' }
$Ui.RunDetailsButton.Add_Click({ Show-SystemDetails })


$Window.Add_Closing({
    param($Source, $E)
    if ($script:RemoteRun -and -not $script:Finished -and -not $script:RemoteRun.State.Exited) {
        # It runs on there by itself: closing only stops watching it.
        $Run = $script:RemoteRun
        $Where = if ($Run.State.Dir) { ", in $($Run.State.Dir)" } else { '' }
        $Answer = Show-Message "The repairs keep running on $($Run.Name) after this window closes, and its log stays there$Where. To stop them, choose Keep watching, then Stop." -Buttons YesNo -Icon Warning -Title "Windows Fix-Up is still running on $($Run.Name)" -YesText 'Close' -NoText 'Keep watching'
        if ($Answer -ne 'Yes') { $E.Cancel = $true; return }
    }
    if ($script:Proc -and -not $script:Finished -and -not $script:Proc.HasExited) {
        $Answer = Show-Message 'Closing the window stops the current step. It is safe to run Windows Fix-Up again later.' -Buttons YesNo -Icon Warning -Title 'Windows Fix-Up is still running' -YesText 'Stop and close' -NoText 'Keep running'
        if ($Answer -ne 'Yes') { $E.Cancel = $true; return }
        $script:UserStopped = $true
        Stop-FixUpProcess
    }
    $RestartTimer.Stop()
    $PollTimer.Stop()
})

if ($DetailsOnly) { Show-SystemDetails } else { [void]$Window.ShowDialog() }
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

# -ComputerName with repair switches (or -All): they run on that computer instead (see $RemoteFixUpScript), and this
# console shows what it prints. Nothing runs here, so this needs no administrator rights here.
if ($ComputerName) {
    $RemoteName = $ComputerName
    $Target = @{ Name = $RemoteName; Credential = $Credential }
    $Asks = -not $Unattended -and -not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected
    Write-Host "Connecting to $RemoteName..."
    for ($Try = 1; ; $Try++) {
        $Probe = & ([scriptblock]::Create($RemoteProbeScript)) (Get-RemoteConnection $Target) $RemoteOpenFunction (Get-RemoteHelperText)
        if ($Probe.Info) { break }
        $Why = Get-RemoteFailureText $Probe $RemoteName
        Write-Host $Why.Title -ForegroundColor Red
        Write-Host $Why.Text
        if (-not ($Why.Account -and $Asks -and $Try -le 3)) { exit 1 }
        $Target.Credential = Get-Credential -Message "An administrator account of $RemoteName (for an account of that computer itself: $RemoteName\name)"
        if (-not $Target.Credential) { exit 1 }
    }
    $Info = $Probe.Info

    # What runs there: the optional fixes asked for (-All: all those that fit that computer), and the run's settings.
    $Pass = @()
    $Named = @()
    foreach ($Key in $MyInvocation.MyCommand.Parameters.Keys) {
        $Help = ($MyInvocation.MyCommand.Parameters[$Key].Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] }).HelpMessage
        if ([string]::IsNullOrWhiteSpace($Help)) { continue }
        $Wanted = $PSBoundParameters.ContainsKey($Key) -and [bool]$PSBoundParameters[$Key]
        if (-not $Wanted -and -not ($All -and -not $OptionInfo[$Key].NotInAll)) { continue }
        if (-not (Test-OptionFits $Key $Info)) {
            if ($Wanted -and $OptionInfo[$Key].NotRemote) {
                Write-Host "-$Key can't run on another computer: it would cut off the connection to it. Run it on $RemoteName itself." -ForegroundColor Red
                exit 1
            }
            if ($Wanted) { Write-Host "Left out -${Key}: $RemoteName doesn't have $($OptionInfo[$Key].OnlyIf)." -ForegroundColor Yellow }
            continue
        }
        $Pass += "-$Key"
        $Named += $(if ($OptionInfo[$Key]) { $OptionInfo[$Key].Label } else { $Help })
    }
    if ($SkipRestorePoint) { $Pass += '-SkipRestorePoint' }
    if ($OnlySteps) {
        $Lines = @($OnlySteps -split '[,; ]+' | Where-Object { $_ -match '^\d+$' })
        if ($Lines) { $Pass += "-OnlySteps $($Lines -join ',')" }
    }

    Write-Host "Connected to $($Info.Computer): $($Info.Caption) (build $($Info.Build)), $('{0:N1}' -f ($Info.Free / 1GB)) GB free on $($Info.Drive)."
    if (@($Info.Pending).Count) { Write-Host "Windows is waiting to restart $RemoteName ($(@($Info.Pending) -join ', ')). Some repairs may fail until it restarts." -ForegroundColor Yellow }
    if ($Info.Battery) { Write-Host "$RemoteName is running on battery." -ForegroundColor Yellow }
    if ($Named) { Write-Host "Optional fixes: $($Named -join ', ')" } else { Write-Host 'Standard repairs only (no optional fixes).' }
    if ($Asks) {
        $Answer = Read-Host "Start the repairs on $($RemoteName)? They can take several hours. [Y/N]"
        if ($Answer -notmatch '^(y|yes)$') { exit 0 }
    }

    $RemoteQueue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
    $State = [hashtable]::Synchronized(@{ Stop = $false; Exited = $false; ExitCode = $null })
    $Runspace = [runspacefactory]::CreateRunspace()
    $Runspace.Open()
    $Shell = [PowerShell]::Create()
    $Shell.Runspace = $Runspace
    [void]$Shell.AddScript($RemoteFixUpScript).AddArgument($RemoteQueue).AddArgument($State).AddArgument((Get-RemoteConnection $Target)).AddArgument($RemoteOpenFunction).AddArgument($PSCommandPath).AddArgument(($Pass -join ' ')).AddArgument((Join-Path $PSScriptRoot 'Remote-logs'))
    $Handle = $Shell.BeginInvoke()
    # Ctrl+C asks to stop the repairs there (and waits until they have); without a console, it ends only this.
    $Keys = $Asks
    if ($Keys) { try { [Console]::TreatControlCAsInput = $true; Write-Host 'Press Ctrl+C to stop the repairs there.' -ForegroundColor DarkGray } catch { $Keys = $false } }
    try {
        $Line = $null
        while ($true) {
            while ($RemoteQueue.TryDequeue([ref]$Line)) { Write-Host $Line }
            if ($Handle.IsCompleted -and $RemoteQueue.IsEmpty) { break }
            if ($Keys -and -not $State.Stop) {
                while ([Console]::KeyAvailable) {
                    $Key = [Console]::ReadKey($true)
                    if ($Key.Key -eq 'C' -and ($Key.Modifiers -band [ConsoleModifiers]::Control)) {
                        if ((Read-Host "Stop the repairs on $($RemoteName)? [Y/N]") -match '^(y|yes)$') { $State.Stop = $true }
                    }
                }
            }
            Start-Sleep -Milliseconds 200
        }
    } finally {
        if ($Keys) { try { [Console]::TreatControlCAsInput = $false } catch { } }
        try { $Shell.Dispose(); $Runspace.Dispose() } catch { }
    }
    if ($State.LogCopy) { Write-Host "The log is copied here: $($State.LogCopy)" }
    $Code = if ($null -ne $State.ExitCode) { [int]$State.ExitCode } else { 1 }
    if ($Code -eq 0 -and $Asks -and -not $State.Stop -and (Read-Host "Restart $RemoteName now, to finish the repairs? [Y/N]") -match '^(y|yes)$') {
        $Again = Open-FixUpSession (Get-RemoteConnection $Target)
        if ($Again.Session) {
            try { Invoke-Command -Session $Again.Session -ScriptBlock { & shutdown.exe /r /t 5 /c 'Restarting to finish Windows Fix-Up...' 2>&1 } | Out-Null; Write-Host "$RemoteName is restarting." }
            catch { Write-Host "Could not restart ${RemoteName}: $($_.Exception.Message)" -ForegroundColor Red }
            finally { try { $Again.Session.Runspace.Dispose() } catch { } }
        } else { Write-Host "Could not restart ${RemoteName}: $((Get-RemoteFailureText $Again $RemoteName).Title)" -ForegroundColor Red }
    }
    exit $Code
}

# -UseWindowsPowerShell: run this whole fix-up in Windows PowerShell 5.1 instead of PowerShell 7.
if ($UseWindowsPowerShell -and $IsPwsh -and (Test-Path -LiteralPath $WinPowerShellExe)) {
    $RelaunchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $PSCommandPath) + @($PSBoundParameters.Keys | ForEach-Object { "-$_"; if ($PSBoundParameters[$_] -is [string]) { $PSBoundParameters[$_] } })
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
        $ArgumentList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$($MyInvocation.MyCommand.Path)`"")
        # Re-add any passed parameters (switches by name; -OnlySteps with its value)
        foreach ($Parameter in $PSBoundParameters.Keys) {
            if ($PSBoundParameters[$Parameter] -is [string]) { $ArgumentList += "-$Parameter `"$($PSBoundParameters[$Parameter])`"" }
            else { $ArgumentList += "-$Parameter" }
        }

        # Say why and wait for Enter before Windows asks (not with -Unattended); ask again if the prompt is declined.
        # Relaunches in the same PowerShell (7 or 5.1) that is running now, in a new window.
        Write-Host ''
        Write-Host '  Windows Fix-Up needs your permission' -ForegroundColor Cyan
        Write-Host '  To repair Windows it fixes system files, services and settings, which only an administrator can change.'
        Write-Host '  Next, Windows asks "Do you want to allow this app to make changes to your device?" It names'
        Write-Host '  PowerShell: that is the program Windows Fix-Up runs in. Click Yes there.' -ForegroundColor Gray
        Write-Host ''
        if (-not $Unattended) {
            $Answer = Read-Host '  Press Enter to continue, or type Q to quit'
            if ($Answer -match '^\s*q') { exit 1 }
        }
        while ($true) {
            try {
                Start-Process -FilePath ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) -Verb RunAs -ArgumentList $ArgumentList -ErrorAction Stop
                Write-Host '  Windows Fix-Up continues in the new administrator window.' -ForegroundColor Green
                Start-Sleep -Seconds 2
                exit
            } catch {
                Write-Host '  Windows Fix-Up can''t repair anything without administrator rights. Nothing has been changed.' -ForegroundColor Yellow
                if ($Unattended) { exit 1 }
                $Answer = Read-Host '  Press Enter to ask again, or type Q to quit'
                if ($Answer -match '^\s*q') { exit 1 }
            }
        }
    }
}

# Add a Window Title (there is no window when the GUI runs this script)
try { $Host.UI.RawUI.WindowTitle = "Windows Fix Up - Running as Administrator - $env:COMPUTERNAME" } catch { }

#region ============================ Console view ============================
# In a console window the repairs run as a second, hidden copy of this script whose output is read here, the
# same way the GUI does it. The window shows one tidy line per step, the notes and findings under it and a
# summary at the end; everything else (tool output, the verbose detail, the inventory) goes to the log file only.
# When the output is redirected (the GUI, a remote management tool, "> file.txt") there is no console view:
# the script prints everything as plain lines, as before.

# Characters for the console view. Fancy ones only when the console's code page can show them.
function Get-ConsoleGlyph {
    $Fancy = @{ Rule = [char]0x2500; Done = [char]0x221A; Skip = [char]0x00B7; Run = [char]0x00BB; Bar = [char]0x2588; BarEmpty = [char]0x2591; Dot = [char]0x00B7 }
    try {
        $Encoding = [Console]::OutputEncoding
        $Sample = -join $Fancy.Values
        if ($Encoding.GetString($Encoding.GetBytes($Sample)) -eq $Sample) { return $Fancy }
    } catch { }
    return @{ Rule = '-'; Done = '+'; Skip = '-'; Run = '>'; Bar = '#'; BarEmpty = '.'; Dot = '-' }
}
$Glyph = Get-ConsoleGlyph
$FindingLook = [ordered]@{
    Problem = @{ Mark = 'x'; Color = 'Red' }
    Warning = @{ Mark = '!'; Color = 'Yellow' }
    Note    = @{ Mark = 'i'; Color = 'Cyan' }
    OK      = @{ Mark = $Glyph.Done; Color = 'Green' }
}

function Get-ViewWidth {
    $Width = try { [Console]::WindowWidth - 1 } catch { 99 }
    return [Math]::Max(50, [Math]::Min(110, $Width))
}

function Format-Duration([TimeSpan]$Span) {
    if ($Span.TotalHours -ge 1) { return '{0}:{1:mm}:{1:ss}' -f [int][Math]::Floor($Span.TotalHours), $Span }
    return '{0}:{1:ss}' -f [int][Math]::Floor($Span.TotalMinutes), $Span
}

# Splits text into lines that fit the window, for printing with an indent.
function Split-ToWidth([string]$Text, [int]$Width) {
    $Lines = @()
    $Line = ''
    foreach ($Word in ($Text -split '\s+' | Where-Object { $_ })) {
        if ($Line -and ($Line.Length + 1 + $Word.Length) -gt $Width) { $Lines += $Line; $Line = $Word }
        elseif ($Line) { $Line += " $Word" }
        else { $Line = $Word }
        while ($Line.Length -gt $Width) { $Lines += $Line.Substring(0, $Width); $Line = $Line.Substring($Width) }
    }
    if ($Line) { $Lines += $Line }
    return $Lines
}

# Prints text with a first-line prefix and the rest indented under it.
function Write-Wrapped([string]$Prefix, [string]$PrefixColor, [string]$Text, [string]$Color) {
    $Indent = ' ' * $Prefix.Length
    $First = $true
    foreach ($Line in (Split-ToWidth $Text ((Get-ViewWidth) - $Prefix.Length))) {
        if ($First) { Write-Host $Prefix -ForegroundColor $PrefixColor -NoNewline; $First = $false }
        else { Write-Host $Indent -NoNewline }
        Write-Host $Line -ForegroundColor $Color
    }
}

function Write-Rule { Write-Host ('  ' + ([string]$Glyph.Rule * ((Get-ViewWidth) - 2))) -ForegroundColor DarkGray }

function Write-ViewHeader {
    Write-Host ''
    if ((Get-Date).Month -eq 12) {
        # December's greeting, as in the window (see the holiday touch there).
        Write-Host '  Windows Fix-Up' -ForegroundColor Cyan -NoNewline
        Write-Host " $ScriptVersion" -ForegroundColor DarkGray -NoNewline
        Write-Host "  $($Glyph.Dot)  Happy Holidays!" -ForegroundColor DarkGray
    } else {
        Write-Host '  Windows Fix-Up' -ForegroundColor Cyan -NoNewline
        Write-Host " $ScriptVersion" -ForegroundColor DarkGray
    }
    $Os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction SilentlyContinue
    $Engine = if ($IsPwsh) { "PowerShell $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)" } else { 'Windows PowerShell 5.1' }
    Write-Host "  $env:COMPUTERNAME  $($Glyph.Dot)  $($Os.Caption) (build $($Os.BuildNumber))  $($Glyph.Dot)  $Engine" -ForegroundColor DarkGray
    Write-Host '  https://github.com/bryceforsm/Windows-Fix-Up' -ForegroundColor DarkGray
    Write-Rule
}

# The optional fixes as a numbered list, grouped like the GUI, and the restore point setting on its own line
# (R). Returns the names of the fixes switched on, plus SkipRestorePoint when the restore point is off.
function Read-OptionMenu([object[]]$MenuOptions) {
    $Ordered = @($MenuOptions | Sort-Object { [array]::IndexOf($GroupOrder, $_.Group) }, { $_.Order })
    $RestorePoint = -not $SkipRestorePoint
    $SafeMode = (Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).BootupState -like 'Fail*'
    while ($true) {
        Clear-Host
        Write-ViewHeader
        Write-Host ''
        Write-Wrapped '  ' Gray 'Runs the standard repairs (WMI, system files, the system image, Microsoft Store apps, search and more) plus the optional fixes you switch on below. It can take several hours, and some Windows components are reset to their default settings. A second run sometimes fixes what the first could not.' Gray
        if ($SafeMode) { Write-Host ''; Write-Wrapped '  ! ' Red 'You are in Safe Mode. Some repairs may not work.' Red }
        $Group = $null
        for ($i = 0; $i -lt $Ordered.Count; $i++) {
            $Option = $Ordered[$i]
            if ($Option.Group -ne $Group) {
                $Group = $Option.Group
                Write-Host ''
                Write-Host "  $Group" -ForegroundColor White
            }
            $Number = ('{0,4}' -f ($i + 1))
            if ($Option.Selected) {
                Write-Host "$Number  [x] " -ForegroundColor Green -NoNewline
                Write-Host $Option.Label -ForegroundColor Green
                if ($Option.Caution) { Write-Wrapped '            ' Yellow $Option.Caution DarkYellow }
            } else {
                Write-Host "$Number  [ ] " -ForegroundColor DarkGray -NoNewline
                Write-Host $Option.Label
            }
        }
        Write-Host ''
        Write-Host '  Before the repairs' -ForegroundColor White
        if ($RestorePoint) {
            Write-Host '     R  [x] ' -ForegroundColor Green -NoNewline
            Write-Host $RestorePointLabel -ForegroundColor Green
        } else {
            Write-Host '     R  [ ] ' -ForegroundColor DarkGray -NoNewline
            Write-Host $RestorePointLabel
            Write-Wrapped '            ' Yellow $RestorePointCaution DarkYellow
        }
        Write-Host ''
        Write-Wrapped '  ' Gray 'Type numbers to switch options on or off (for example 1,3), A for all, N for none, R for the restore point, or press Enter to start.' DarkGray
        $Selection = Read-Host '  Choice'
        if ([string]::IsNullOrWhiteSpace($Selection)) { break }
        foreach ($Item in ($Selection -split '[,\s]+' | Where-Object { $_ })) {
            if ($Item -match '^r$') { $RestorePoint = -not $RestorePoint }
            elseif ($Item -match '^(a|all)$') { foreach ($Option in $Ordered) { if (-not $Option.NotInAll) { $Option.Selected = $true } } }
            elseif ($Item -match '^(n|none)$') { foreach ($Option in $Ordered) { $Option.Selected = $false } }
            elseif ($Item -match '^(\d+)-(\d+)$') {
                foreach ($Index in ([int]$Matches[1])..([int]$Matches[2])) { if ($Index -ge 1 -and $Index -le $Ordered.Count) { $Ordered[$Index - 1].Selected = -not $Ordered[$Index - 1].Selected } }
            }
            elseif ($Item -match '^\d+$' -and [int]$Item -ge 1 -and [int]$Item -le $Ordered.Count) { $Ordered[[int]$Item - 1].Selected = -not $Ordered[[int]$Item - 1].Selected }
        }
    }
    return @($Ordered | Where-Object Selected | ForEach-Object Name) + @(if (-not $RestorePoint) { 'SkipRestorePoint' })
}

# The switches that have a HelpMessage are the optional fixes (in param() order).
$MenuOptions = @()
foreach ($Key in $MyInvocation.MyCommand.Parameters.Keys) {
    $Help = ($MyInvocation.MyCommand.Parameters[$Key].Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] }).HelpMessage
    if ([string]::IsNullOrWhiteSpace($Help)) { continue }
    $Info = $OptionInfo[$Key]
    if (-not (Test-OptionFits $Key)) { continue } # (not installed here: not in the menu or -All)
    if (-not $Info) { $Info = @{ Group = 'Other'; Label = $Help } }
    $MenuOptions += [PSCustomObject]@{
        Name = $Key; Order = $MenuOptions.Count; Group = $Info.Group; Label = $Info.Label; Caution = $Info.Caution; NotInAll = [bool]$Info.NotInAll
        Selected = [bool](Get-Variable -Name $Key -ValueOnly -ErrorAction SilentlyContinue)
    }
}

if ($PSCommandPath -and -not [Console]::IsOutputRedirected) {
    # One run per round. After a run, M comes back here to the menu, with the options still chosen; -OnlySteps (from
    # the command line) applies to the first run only.
    $BackToMenu = $false
    while ($true) {
        # --- Choose the options ---
        $Chosen = @($PSBoundParameters.Keys)
        if ($BackToMenu) { $Chosen = @($Chosen | Where-Object { $_ -ne 'OnlySteps' }); $OnlySteps = '' }
        if (-not $Unattended -and (-not $SkipInteractive -or $BackToMenu)) {
            $Picked = @(Read-OptionMenu $MenuOptions)
            $Chosen = @($Chosen | Where-Object { $MenuOptions.Name -notcontains $_ -and $_ -ne 'SkipRestorePoint' }) + $Picked
        }
        $On = if ($Chosen -contains 'All') { @($MenuOptions | Where-Object { -not $_.NotInAll } | ForEach-Object Name) + $Chosen } else { $Chosen }

        Clear-Host
        Write-ViewHeader
        $Labels = @($MenuOptions | Where-Object { $On -contains $_.Name } | ForEach-Object Label)
        if ($Labels) { Write-Wrapped '  Optional fixes: ' DarkGray ($Labels -join ', ') DarkGray }
        else { Write-Host '  Standard repairs only (no optional fixes).' -ForegroundColor DarkGray }
        if ($On -contains 'SkipRestorePoint') { Write-Host '  No restore point will be made.' -ForegroundColor DarkYellow }

        # --- A restart Windows is already waiting for: offer it first ---
        $PendingReasons = @(Get-PendingRestartReason)
        if ($PendingReasons -and -not $Unattended) {
            $Pending = @(Get-PendingRestartInfo)
            $Fresh = @($Pending | Where-Object { -not $_.Stuck })
            $AllStuck = -not $Fresh.Count
            Write-Host ''
            if ($AllStuck) {
                Write-Wrapped '  ! ' Yellow 'Windows still says it is waiting to restart, even though the computer has restarted since, so restarting again probably will not help.' Yellow
            } else {
                Write-Wrapped '  ! ' Yellow 'Windows is waiting to restart. Repairs and updates may fail until it does.' Yellow
            }
            foreach ($P in $Pending) { Write-Wrapped '    - ' DarkGray $P.Summary Gray }
            Write-Wrapped '    ' DarkGray $(if ($AllStuck) { $Pending[0].Advice } else { $Fresh[0].Advice }) Gray
            $Answer = Read-Host '  Type R to restart now (then run Windows Fix-Up again), or press Enter to continue anyway'
            if ($Answer -match '^\s*r') {
                shutdown.exe /r /t 5 /c 'Restarting before Windows Fix-Up. Run it again afterwards.'
                exit
            }
        }
        Write-Host ''

        # --- The steps that will run, read from this file like the GUI does ---
        $ScriptAst = [System.Management.Automation.Language.Parser]::ParseFile($PSCommandPath, [ref]$null, [ref]$null)
        $SwitchNames = @($ScriptAst.ParamBlock.Parameters | ForEach-Object { $_.Name.VariablePath.UserPath })
        $Steps = @(Get-PlannedSteps (@($On) + @('SkipInteractive')))
        if ($OnlySteps) {
            $OnlyLines = @($OnlySteps -split '[,; ]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
            $Steps = @($Steps | Where-Object { $OnlyLines -contains $_.Line })
        }

        # --- Start the repairs: this same file, its output read here ---
        $WorkerArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"") +
            @($Chosen | Where-Object { $_ -ne 'Cli' } | Select-Object -Unique | ForEach-Object { if ($_ -eq 'OnlySteps') { "-OnlySteps `"$OnlySteps`"" } else { "-$_" } }) + @('-SkipInteractive')
        $Psi = New-Object System.Diagnostics.ProcessStartInfo
        $Psi.FileName = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
        $Psi.Arguments = $WorkerArgs -join ' '
        $Psi.WorkingDirectory = $PSScriptRoot
        $Psi.UseShellExecute = $false
        $Psi.RedirectStandardOutput = $true
        $Psi.RedirectStandardError = $true
        try {
            $OemEncoding = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
            $Psi.StandardOutputEncoding = $OemEncoding
            $Psi.StandardErrorEncoding = $OemEncoding
        } catch { }
        $Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
        $Worker = [System.Diagnostics.Process]::Start($Psi)
        $Readers = @((Start-Reader $Worker.StandardOutput $Queue), (Start-Reader $Worker.StandardError $Queue))

        # --- Show its progress ---
        $View = @{
            Index = -1; StepStart = $null; Percent = $null; Live = $false; LogFile = $null; InInventory = $false
            Completed = $false; Summary = @(); AfterNotes = @(); Countdown = $null; Done = 0; Skipped = 0
            Notes = @(); LastNote = $null   # The running step's notes: printed under its line once it is done
        }
        $RunStart = Get-Date

        function Clear-LiveLine {
            if ($View.Live) { Write-Host ("`r" + (' ' * (Get-ViewWidth)) + "`r") -NoNewline; $View.Live = $false }
        }

        # One step line: "  <mark>  Text  middle ........ right", cut to fit the window: the text first, then the middle
        # part (a progress bar or the latest note). It never fills the last column: the console would wrap and the
        # live line could not be redrawn in place.
        function Write-StepLine([string]$Mark, [string]$MarkColor, [string]$Text, [string]$TextColor, [string]$Middle, [string]$MiddleColor, [string]$Right, [switch]$Live) {
            $Room = (Get-ViewWidth) - 5 - $Right.Length - 3
            if ($Text.Length -gt $Room) { $Text = $Text.Substring(0, [Math]::Max(0, $Room - 3)) + '...' }
            $Left = $Room - $Text.Length
            if ($Middle -and $Left -lt 10) { $Middle = '' }
            if ($Middle) {
                if ($Middle.Length -gt $Left - 2) { $Middle = $Middle.Substring(0, $Left - 5) + '...' }
                $Left -= $Middle.Length + 2
            }
            $Leader = ' ' + ('.' * ($Left + 1)) + ' '
            if ($Live) { Write-Host "`r" -NoNewline }
            Write-Host "  $Mark  " -ForegroundColor $MarkColor -NoNewline
            Write-Host $Text -ForegroundColor $TextColor -NoNewline
            if ($Middle) { Write-Host "  $Middle" -ForegroundColor $MiddleColor -NoNewline }
            Write-Host $Leader -ForegroundColor DarkGray -NoNewline
            if ($Live) { Write-Host $Right -ForegroundColor DarkGray -NoNewline; $View.Live = $true }
            else { Write-Host $Right -ForegroundColor DarkGray }
        }

        function Show-LiveLine {
            if ($View.Countdown) {
                Write-Host ("`r  " + $View.Countdown).PadRight((Get-ViewWidth)) -ForegroundColor Yellow -NoNewline
                $View.Live = $true
                return
            }
            if ($View.Index -lt 0 -or -not $View.StepStart) { return }
            if ($null -ne $View.Percent) {
                $Filled = [int][Math]::Round([Math]::Min(100, $View.Percent) / 10)
                $Middle = ([string]$Glyph.Bar * $Filled) + ([string]$Glyph.BarEmpty * (10 - $Filled)) + (' {0,3}%' -f [int]$View.Percent)
                $MiddleColor = 'Cyan'
            } else {
                $Middle = $View.LastNote
                $MiddleColor = 'DarkGray'
            }
            $Counter = "$($View.Index + 1)/$($Steps.Count)  "
            Write-StepLine $Glyph.Run Cyan $Steps[$View.Index].Text Cyan $Middle $MiddleColor ($Counter + (Format-Duration ((Get-Date) - $View.StepStart))) -Live
        }

        # Prints a note or a finding ("Warning: ..."), indented under its step.
        function Write-ViewNote([string]$Message) {
            Clear-LiveLine
            if ($Message -match '^(Problem|Warning|Note|OK): (.+)$') {
                $Look = $FindingLook[$Matches[1]]
                Write-Wrapped "       $($Look.Mark)  " $Look.Color $Matches[2] $Look.Color
            } else {
                Write-Wrapped '          ' DarkGray $Message DarkGray
            }
        }

        function Complete-ViewStep {
            if ($View.Index -lt 0 -or -not $View.StepStart) { return }
            Clear-LiveLine
            Write-StepLine $Glyph.Done Green $Steps[$View.Index].Text Gray '' '' (Format-Duration ((Get-Date) - $View.StepStart))
            foreach ($Note in $View.Notes) { Write-ViewNote $Note }
            $View.Notes = @()
            $View.LastNote = $null
            $View.StepStart = $null
            $View.Percent = $null
            $View.Done++
        }

        function Start-ViewStep([string]$Message) {
            for ($j = $View.Index + 1; $j -lt $Steps.Count; $j++) {
                if ($Message -notmatch $Steps[$j].Pattern) { continue }
                Complete-ViewStep
                Clear-LiveLine
                for ($k = $View.Index + 1; $k -lt $j; $k++) {
                    Write-StepLine $Glyph.Skip DarkGray $Steps[$k].Text DarkGray '' '' 'not needed'
                    $View.Skipped++
                }
                $View.Index = $j
                $View.StepStart = Get-Date
                return $true
            }
            return $false
        }

        function Receive-WorkerLine([string]$Line) {
            $Clean = ($Line -replace "`0", '' -replace '\x1B\[[0-9;?]*[A-Za-z]', '').TrimEnd()
            if ($View.InInventory) {
                if ($Clean -like '*END OF SYSTEM INVENTORY*') { $View.InInventory = $false }
                return
            }
            if ($Clean -like '*SYSTEM INVENTORY (before any changes)*') { $View.InInventory = $true; return }
            if (-not $View.LogFile -and $Clean -match '^\s*\[detail\] Log file: (.+)$') {
                $View.LogFile = $Matches[1].Trim()
                Clear-LiveLine
                Write-Host "  Log file: $($View.LogFile)" -ForegroundColor DarkGray
                Write-Host ''
                return
            }
            if ($Clean -match $StepEndPattern) { Complete-ViewStep; return }
            if ($Clean -match $DismProgressPattern -or $Clean -match $SfcProgressPattern) { $View.Percent = [double]$Matches[1]; return }
            if ($Clean -match $SummaryPattern) { $View.Summary += [PSCustomObject]@{ Level = $Matches[1]; Text = $Matches[2] }; return }
            if ($Clean -notmatch $StepPattern) { return } # Tool output, verbose detail, errors: log file only
            $Message = $Matches[1]
            if ($Message -like 'Windows Fix Up completed!*') { Complete-ViewStep; $View.Completed = $true; return }
            if ($View.Completed) {
                if ($Message -match '^Restart in \d+') { $View.Countdown = $Message } else { $View.AfterNotes += $Message }
                return
            }
            if (Start-ViewStep $Message) { return }
            if ($View.StepStart) {
                # During a step: the latest note shows on its live line; all of them go under the step when it is done.
                $View.Notes += $Message
                $View.LastNote = $Message -replace '^(Problem|Warning|Note|OK): ', ''
            } else {
                Write-ViewNote $Message
            }
        }

        $ExitCode = $null
        try {
            try { [Console]::CursorVisible = $false } catch { }
            while ($true) {
                $Line = $null
                while ($Queue.TryDequeue([ref]$Line)) { Receive-WorkerLine $Line }
                if ($Worker.HasExited -and $Queue.IsEmpty -and -not ($Readers | Where-Object { -not $_.Handle.IsCompleted })) { break }
                Show-LiveLine
                Start-Sleep -Milliseconds 250
            }
            $ExitCode = $Worker.ExitCode
        } finally {
            Clear-LiveLine
            foreach ($Note in $View.Notes) { Write-ViewNote $Note } # A step that never finished
            try { [Console]::CursorVisible = $true } catch { }
            if (-not $Worker.HasExited) {
                # Stopped with Ctrl+C: stop the repairs too, with everything they started.
                & taskkill.exe /PID $Worker.Id /T /F 2>&1 | Out-Null
                Write-Host ''
                Write-Host '  Stopped. The repairs were cancelled.' -ForegroundColor Yellow
            }
            foreach ($Reader in $Readers) { try { $Reader.Shell.Dispose(); $Reader.Runspace.Dispose() } catch { } }
        }

        # --- The end: what was found, and what to do next ---
        Write-Host ''
        Write-Rule
        $Tally = "$($View.Done) steps done" + $(if ($View.Skipped) { ", $($View.Skipped) not needed" })
        if ($View.Completed) {
            Write-Host "  Finished in $(Format-Duration ((Get-Date) - $RunStart))  $($Glyph.Dot)  $Tally" -ForegroundColor Green
        } else {
            $CodeText = if ($null -ne $ExitCode) { " (exit code $ExitCode)" } else { '' }
            Write-Host "  Windows Fix-Up stopped before it finished$CodeText  $($Glyph.Dot)  $Tally" -ForegroundColor Red
        }
        if ($View.Summary) {
            Write-Host ''
            Write-Host '  What Windows Fix-Up found' -ForegroundColor White
            foreach ($Level in $FindingLook.Keys) {
                foreach ($Item in @($View.Summary | Where-Object Level -eq $Level)) {
                    Write-Wrapped "    $($FindingLook[$Level].Mark)  " $FindingLook[$Level].Color $Item.Text $FindingLook[$Level].Color
                }
            }
        }
        if ($View.AfterNotes) {
            Write-Host ''
            foreach ($Note in $View.AfterNotes) { Write-Wrapped '  ' Yellow $Note Yellow }
        }
        if ($View.LogFile) { Write-Host ''; Write-Wrapped '  Log file: ' DarkGray $View.LogFile DarkGray }
        Write-Host ''
        $BackToMenu = $false
        if (-not $Unattended) {
            Write-Host '  Press M to go back to the menu, L to open the log file, or Enter to close.' -ForegroundColor DarkGray
            while ($true) {
                $Key = [Console]::ReadKey($true)
                if ($Key.Key -eq 'L' -and $View.LogFile -and (Test-Path -LiteralPath $View.LogFile)) { Start-Process notepad.exe -ArgumentList "`"$($View.LogFile)`"" }
                elseif ($Key.Key -eq 'M') { $BackToMenu = $true; break }
                elseif ($Key.Key -in 'Enter', 'Escape') { break }
            }
        }
        if (-not $BackToMenu) { exit $(if ($View.Completed) { 0 } else { 1 }) }
    }
}
#endregion

# --- Start Logging ---
# Create a log file in the same directory as the script
$LogFile = Join-Path -Path $PSScriptRoot -ChildPath "Windows-Fix-Up_$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss').log"
Start-Transcript -Path $LogFile | Out-Null
Write-Host "Windows Fix-Up $ScriptVersion"

# When each run started and ended, so System details can tell what Windows Fix-Up caused itself (it restarts
# services such as Windows Search, and "Reset Windows Update" clears the update history) from real problems.
# One "start<TAB>end" line per run (end empty while it runs), the last 20 runs.
$RunsFile = Join-Path $env:ProgramData 'Windows-Fix-Up\Fix-Up-runs.txt'
$RunStart = (Get-Date).ToString('s')
function Save-RunTime([string]$End) {
    try {
        $Folder = Split-Path $RunsFile
        if (-not (Test-Path -LiteralPath $Folder)) { New-Item -ItemType Directory -Path $Folder -Force | Out-Null }
        $Lines = @(Get-Content -LiteralPath $RunsFile -ErrorAction SilentlyContinue | Where-Object { $_ -and -not $_.StartsWith("$RunStart`t") } | Select-Object -Last 19)
        Set-Content -LiteralPath $RunsFile -Value (@($Lines) + "$RunStart`t$End") -Encoding Ascii
    } catch { }
}
Save-RunTime ''
Write-Host "Running on PowerShell $($PSVersionTable.PSVersion) ($($PSVersionTable.PSEdition))"

# Extremely verbose log: every cmdlet reports what it does (each service stopped, file removed, setting changed),
# and every step ends with its duration, exit code and the full details of any error, even ones that are ignored.
# The GUI hides these "VERBOSE:" and "[detail]" lines on screen; the log file keeps all of them.
$SavedVerbosePreference = $global:VerbosePreference
$global:VerbosePreference = 'Continue'
$VerbosePreference = 'Continue'
# Commands only report the changes they make (each file removed, service stopped, setting changed) when -Verbose
# is passed to them, so pass it to every command that has it.
$PSDefaultParameterValues['*:Verbose'] = $true
$Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
Write-Host "  [detail] Log file: $LogFile"
Write-Host "  [detail] Script: $PSCommandPath"
Write-Host "  [detail] Command line: $([Environment]::CommandLine)"
Write-Host "  [detail] Options: $(if ($PSBoundParameters.Count) { ($PSBoundParameters.Keys | ForEach-Object { '-' + $_ }) -join ' ' } else { '(none)' })"
Write-Host "  [detail] Running as: $($Identity.Name), administrator: $((New-Object Security.Principal.WindowsPrincipal $Identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))"
Write-Host "  [detail] Process: $PID, $([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName), $(if ([Environment]::Is64BitProcess) { '64-bit' } else { '32-bit' })"
Write-Host "  [detail] Culture: $((Get-Culture).Name), console encoding: $([Console]::OutputEncoding.WebName)"

$ProgressPreference = 'SilentlyContinue'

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
    # In the Windows Temp folder when running as administrator: a file an administrator creates there cannot be
    # changed by a standard user, unlike one in the user's own Temp folder.
    $TempFolder = [IO.Path]::GetTempPath()
    $Elevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($Elevated -and (Test-Path -LiteralPath "$env:windir\Temp")) { $TempFolder = "$env:windir\Temp" }
    $StepScript = Join-Path $TempFolder "Windows-Fix-Up_step_$([guid]::NewGuid().ToString('N')).ps1"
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

    # -OnlySteps: skip every step that was not chosen (a step is known by the line its Invoke-Task call is on).
    if ($OnlyStepLines.Count -and $OnlyStepLines -notcontains $MyInvocation.ScriptLineNumber) { return }
    Write-HostTimestamp $Description
    # Start each step with a clean error list and exit code, so what is logged below belongs to this step.
    $Error.Clear()
    $global:LASTEXITCODE = 0
    $Watch = [Diagnostics.Stopwatch]::StartNew()
    & $ScriptBlock
    $Watch.Stop()
    $ErrorLimit = if ($MaximumErrorCount) { $MaximumErrorCount } else { 256 } # (fixed at 256 in PowerShell 7)
    Write-StepError
    # This line marks the end of the step: the GUI and the console view move on when they read it.
    Write-Host ('  [detail] Step "{0}" took {1:hh\:mm\:ss}; last exit code {2}; {3} error(s) recorded{4}.' -f $Description.TrimEnd('.'), $Watch.Elapsed, $LASTEXITCODE, $Error.Count,
        $(if ($Error.Count -ge $ErrorLimit) { " (only the last $ErrorLimit are kept)" }))
    Write-Host ''
}

# Every error recorded during a step, oldest first, including the ones the script deliberately ignores
# (-ErrorAction SilentlyContinue): the message, what kind of error, what it was about and the line that raised it.
function Write-StepError {
    $Records = @($Error)
    [array]::Reverse($Records)
    $Number = 0
    foreach ($Record in $Records) {
        $Number++
        if ($Record -is [System.Management.Automation.ErrorRecord]) {
            $Target = "$($Record.TargetObject)"
            if ($Target.Length -gt 200) { $Target = $Target.Substring(0, 197) + '...' }
            Write-Host "  [detail] Error ${Number}: $($Record.Exception.Message -replace '\s*\r?\n\s*', ' ')"
            Write-Host "  [detail]   Type: $($Record.Exception.GetType().FullName) | Category: $($Record.CategoryInfo.Category) | Id: $($Record.FullyQualifiedErrorId)$(if ($Target) { ' | Target: ' + $Target })"
            if ($Record.InvocationInfo -and $Record.InvocationInfo.ScriptLineNumber) {
                Write-Host "  [detail]   At line $($Record.InvocationInfo.ScriptLineNumber): $("$($Record.InvocationInfo.Line)".Trim())"
            }
            if ($Record.Exception.HResult) { Write-Host ("  [detail]   HResult: 0x{0:X8}" -f ([int64]$Record.Exception.HResult -band 4294967295)) }
        } else {
            Write-Host "  [detail] Error ${Number}: $Record"
        }
    }
}

# --- Findings: what the repairs found, listed in plain words at the end (and on the GUI's finished screen) ---
# Problem = needs action the tool cannot take; Warning = worth attention; Note = something it changed or noticed;
# OK = a check that passed.
$script:Findings = New-Object System.Collections.ArrayList
$FindingColors = [ordered]@{ Problem = 'Red'; Warning = 'Yellow'; Note = 'Cyan'; OK = 'Green' }
function Add-Finding {
    param(
        [ValidateSet('Problem', 'Warning', 'Note', 'OK')][string]$Level,
        [string]$Text
    )
    [void]$script:Findings.Add([PSCustomObject]@{ Level = $Level; Text = $Text })
    Write-HostTimestamp "${Level}: $Text" -ForegroundColor $FindingColors[$Level]
}
$InPlaceUpgradeHint = 'Run the Windows In-Place Upgrade tool (github.com/bryceforsm/Windows-Fix-Up, Additional folder): it reinstalls Windows and keeps your files and apps.'

# Reads what SFC did from the CBS log ("[SR]" lines written since $Since): Clean, Repaired, Unrepaired or Unknown.
function Get-SfcOutcome([datetime]$Since) {
    $Log = "$env:windir\Logs\CBS\CBS.log"
    if (-not (Test-Path -LiteralPath $Log)) { return 'Unknown' }
    $Repaired = $false; $Unrepaired = $false; $Verified = $false
    $Reader = $null
    try {
        $Reader = New-Object System.IO.StreamReader((New-Object System.IO.FileStream($Log, 'Open', 'Read', 'ReadWrite')))
        while ($null -ne ($Line = $Reader.ReadLine())) {
            if ($Line.Length -lt 19 -or $Line.IndexOf('[SR]') -lt 0) { continue }
            $Stamp = [datetime]::MinValue
            if (-not [datetime]::TryParseExact($Line.Substring(0, 19), 'yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture, 'None', [ref]$Stamp)) { continue }
            if ($Stamp -lt $Since) { continue }
            if ($Line -match 'Cannot repair member file') { $Unrepaired = $true }
            elseif ($Line -match 'Repairing corrupted file|Repaired file') { $Repaired = $true }
            if ($Line -match 'Verify complete') { $Verified = $true }
        }
    } catch {
        return 'Unknown'
    } finally {
        if ($Reader) { $Reader.Dispose() }
    }
    if ($Unrepaired) { return 'Unrepaired' }
    if ($Repaired) { return 'Repaired' }
    if ($Verified) { return 'Clean' }
    return 'Unknown'
}

# Prompts only when someone is at a console window: not with -Unattended and not when the output is read by
# the GUI or the console view (they ask their own questions).
$Interactive = -not $Unattended -and -not [Console]::IsOutputRedirected

# The text menu, when the console view could not start (for example when this script was pasted into a window).
if ($Interactive -and -not $SkipInteractive) {
    $Picked = @(Read-OptionMenu $MenuOptions)
    foreach ($Option in @($MenuOptions) + @([PSCustomObject]@{ Name = 'SkipRestorePoint' })) {
        $IsOn = $Picked -contains $Option.Name
        Set-Variable -Name $Option.Name -Value ([switch]$IsOn)
        if ($IsOn) { $PSBoundParameters[$Option.Name] = $true } elseif ($PSBoundParameters.ContainsKey($Option.Name)) { [void]$PSBoundParameters.Remove($Option.Name) }
    }
}

# -All switches on every optional fix, except those that erase personal things (NotInAll), which are chosen on their own.
if ($All) {
    $AllOn = @($MenuOptions | Where-Object { -not $_.NotInAll })
    foreach ($Option in $AllOn) { Set-Variable -Name $Option.Name -Value ([switch]$true) }
    Write-Host "All optional fixes are switched on: $(($AllOn | ForEach-Object Name) -join ', ')"
} elseif ($PSBoundParameters.Count -gt 0) {
    Write-Host "Options: $(($PSBoundParameters.Keys | ForEach-Object { '-' + $_ }) -join ' ')"
}
$OnlyStepLines = @(if ($OnlySteps) { $OnlySteps -split '[,; ]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ } })
if ($OnlyStepLines.Count) { Write-Host "Only the chosen steps run ($($OnlyStepLines.Count)); the rest are skipped." }
if ($Unattended) { Write-Host 'Running in Unattended mode. User prompts will be skipped.' }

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

# A restart that Windows is already waiting for makes SFC, DISM and Windows Update fail or mislead.
Invoke-Task -Description 'Checking for a pending restart...' -ScriptBlock {
    $Reasons = @(Get-PendingRestartReason)
    if (-not $Reasons) {
        Write-HostTimestamp 'No restart is pending.'
        return
    }
    $Pending = @(Get-PendingRestartInfo)
    $Stuck = @($Pending | Where-Object { $_.Stuck })
    Write-HostTimestamp "Windows is waiting to restart ($($Reasons -join ', ')). Repairs and updates may fail until it does." -ForegroundColor Yellow
    foreach ($P in $Pending) { Write-HostTimestamp "Waiting for $($P.Summary). $($P.Advice)" }
    if ($Interactive) {
        $Answer = Read-Host 'Type R to restart now (then run Windows Fix-Up again), or press Enter to continue anyway'
        if ($Answer -match '^\s*r') {
            Stop-Transcript | Out-Null
            shutdown.exe /r /t 5 /c 'Restarting before Windows Fix-Up. Run it again afterwards.'
            exit
        }
    }
    if ($Stuck) {
        Add-Finding Warning "Windows is still waiting to restart even though it has restarted since: $(($Stuck | ForEach-Object { $_.Summary }) -join '; '). $($Stuck[0].Advice)"
    } else {
        Add-Finding Warning "Windows was already waiting to restart when Windows Fix-Up started ($($Reasons -join ', ')). If problems remain after restarting, run Windows Fix-Up again."
    }
}

# A System Restore point before anything changes, so the computer can be put back if something goes wrong.
# (Through WMI rather than Checkpoint-Computer, which PowerShell 7 does not have.)
if ($SkipRestorePoint) {
    Write-HostTimestamp 'Not creating a System Restore point (-SkipRestorePoint).'
} else {
    Invoke-Task -Description 'Creating a System Restore point...' -ScriptBlock {
        if ((Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore' -ErrorAction SilentlyContinue).DisableSR -eq 1) {
            Add-Finding Note 'No restore point was made: System Restore is turned off by a policy (common on work and school computers).'
            return
        }
        $Drive = "$WindowsDriveLetter\"
        $IsOn = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' -ErrorAction SilentlyContinue).RPSessionInterval -eq 1
        if (-not $IsOn) {
            # Turn System Protection on for the Windows drive, capped at 5% of it, but only with room to spare.
            $Free = (Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$WindowsDriveLetter'" -ErrorAction SilentlyContinue).FreeSpace
            if ($Free -lt 20GB) {
                Add-Finding Note "No restore point was made: System Protection is off, and with $([Math]::Round($Free / 1GB, 1)) GB free there is not enough room to turn it on (it needs about 20 GB free)."
                return
            }
            Write-HostTimestamp "System Protection is off. Turning it on for $WindowsDriveLetter (up to 5% of the drive)..."
            $Result = Invoke-CimMethod -Namespace root/default -ClassName SystemRestore -MethodName Enable -Arguments @{ Drive = $Drive } -ErrorAction SilentlyContinue
            if (-not $Result -or $Result.ReturnValue -ne 0) {
                Add-Finding Warning "Could not turn on System Protection (code $($Result.ReturnValue)), so no restore point was made. It can be turned on in Control Panel > System > System Protection."
                return
            }
            & vssadmin.exe resize shadowstorage /for=$WindowsDriveLetter /on=$WindowsDriveLetter /maxsize=5% 2>&1 | Out-Host
            Add-Finding Note "Turned on System Protection for $WindowsDriveLetter (it uses up to 5% of the drive), so restore points can be made."
        }

        # Windows makes at most one restore point a day this way: if there is a recent one, that one is the safety net.
        $Newest = Get-CimInstance -Namespace root/default -ClassName SystemRestore -ErrorAction SilentlyContinue |
            ForEach-Object { [PSCustomObject]@{ Time = [Management.ManagementDateTimeConverter]::ToDateTime($_.CreationTime); Name = $_.Description } } |
            Sort-Object Time | Select-Object -Last 1
        if ($Newest -and $Newest.Time -gt (Get-Date).AddHours(-24)) {
            Write-HostTimestamp "A restore point from $($Newest.Time.ToString('g')) already exists ($($Newest.Name)). Windows allows one a day, so that one will be used."
            return
        }
        $Result = Invoke-CimMethod -Namespace root/default -ClassName SystemRestore -MethodName CreateRestorePoint -Arguments @{ Description = 'Before Windows Fix-Up'; RestorePointType = [uint32]12; EventType = [uint32]100 } -ErrorAction SilentlyContinue
        if ($Result -and $Result.ReturnValue -eq 0) {
            Write-HostTimestamp 'Created the restore point "Before Windows Fix-Up". To go back: search the Start menu for "Create a restore point" > System Restore.'
        } else {
            Add-Finding Warning "Could not create a restore point (code $($Result.ReturnValue)). The repairs still run; the Volume Shadow Copy service may be broken, which the DISM repair can fix."
        }
    }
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

    # "winmgmt /resetrepository" needs the WMI service stopped, and Windows refuses to stop it while services
    # that depend on it are running (error 0x8007041B), for example Hyper-V (vmms), Internet Connection
    # Sharing, IP Helper or management agents. So: stop those with it, reset, then start again whatever was
    # running. A program can restart WMI the moment it stops, so it is tried a few times.
    function Reset-WmiRepository {
        $Running = @()
        try { $Running = @((Get-Service -Name winmgmt -ErrorAction Stop).DependentServices | Where-Object Status -eq 'Running') } catch { }
        if ($Running) { Write-HostTimestamp "Stopping the services that depend on WMI (started again afterwards): $(($Running | ForEach-Object Name) -join ', ')" }
        $Reset = $false
        for ($Try = 1; $Try -le 3 -and -not $Reset; $Try++) {
            try { Stop-Service -Name winmgmt -Force -ErrorAction Stop }
            catch { Write-HostTimestamp "Could not stop the WMI service: $($_.Exception.Message)" -ForegroundColor Yellow }
            $Output = (& winmgmt.exe /resetrepository 2>&1 | Out-String).Trim()
            $Code = $LASTEXITCODE
            if ($Output) { Write-Host $Output }
            if ($Code -eq 0) { $Reset = $true }
            else {
                Write-HostTimestamp "Resetting the WMI repository failed (attempt $Try of 3, exit code $Code)." -ForegroundColor Yellow
                if ($Try -lt 3) { Start-Sleep -Seconds 3 }
            }
        }
        try { Start-Service -Name winmgmt -ErrorAction Stop } catch { Write-HostTimestamp "Could not start the WMI service again: $($_.Exception.Message)" -ForegroundColor Red }
        foreach ($Service in $Running) {
            try { Start-Service -Name $Service.Name -ErrorAction Stop }
            catch { Add-Finding Warning "The service '$($Service.DisplayName)' ($($Service.Name)) was stopped to reset WMI and did not start again: $($_.Exception.Message). A restart starts it." }
        }
        if (-not $Reset) {
            Add-Finding Problem "The WMI repository could not be reset ($Output). Restart the computer and run Windows Fix-Up again with 'Force a WMI rebuild'."
        }
        return $Reset
    }

    function Start-BuildWMI {
        Write-HostTimestamp "Rebuilding the WMI repository."
        $mofcompPath = "$System32Path\wbem\mofcomp.exe"
        if (Test-Path $mofcompPath) {
            if (-not (Reset-WmiRepository)) { return }
            Write-HostTimestamp "WMI repository is rebuilding. This can take some time."
            Get-ChildItem "$System32Path\wbem\*.mof" -File | Where-Object { $_.Name -notmatch 'uninstall|remove' } | ForEach-Object {
                Write-Host "Processing $($_.FullName)"
                Start-Process -FilePath $mofcompPath -ArgumentList $_.FullName -Wait -WindowStyle Hidden
            }
            Get-ChildItem -Path "$System32Path\wbem\en-us\*.mfl" -File | Where-Object { $_.Name -notmatch 'uninstall|remove' } | ForEach-Object {
                Write-Host "Processing $($_.FullName)"
                Start-Process -FilePath $mofcompPath -ArgumentList $_.FullName -Wait -WindowStyle Hidden
            }
            $Check = (& winmgmt.exe /verifyrepository 2>&1 | Out-String).Trim()
            if ($Check -match 'is consistent') {
                Write-HostTimestamp "WMI repository has been rebuilt and is consistent."
                Add-Finding OK 'The WMI repository was rebuilt.'
            } else {
                Add-Finding Problem "The WMI repository was reset, but the check afterwards says: $Check. Restart and run Windows Fix-Up again."
            }
        }
        else {
            Write-HostTimestamp "Unable to start WMI repository reset. Missing mofcomp.exe." -ForegroundColor Red
        }
    }
    
    if ($ResetWMI) {
        Write-HostTimestamp "-ResetWMI switch detected. Forcing WMI repository rebuild." -ForegroundColor Cyan
        Start-BuildWMI
    }
    else {
        $WinMgmtOutput = winmgmt.exe /verifyrepository
        if ($WinMgmtOutput -eq 'WMI repository is consistent') {
            Write-HostTimestamp 'WMI repository appears to be healthy.'
        }
        else {
            Write-HostTimestamp 'WMI repository may have issues. Trying to salvage it.'
            $null = winmgmt.exe /salvagerepository # Run salvage twice for good measure
            $WinMgmtOutput = winmgmt.exe /salvagerepository
            if ($WinMgmtOutput -eq 'WMI repository is consistent') {
                Write-HostTimestamp 'WMI repository has been salvaged.'
            }
            else {
                Write-HostTimestamp 'WMI repository salvage was unsuccessful.'
                Start-BuildWMI
            }
        }
    }
}

# Inventory of the computer, every running process and everything that starts automatically, written to the log
# before anything is changed. Nothing here changes the system. The GUI and the console view show none of it.
function Write-SystemInventory {
    function Write-Section([string]$Title) { Write-Host ''; Write-Host "==== $Title ====" }
    function Write-Field([string]$Name, $Value) { Write-Host ('  {0,-24} {1}' -f "${Name}:", $Value) }
    function Invoke-Safely([string]$What, [scriptblock]$Block) {
        try { & $Block } catch { Write-Host "  (Could not read $What`: $($_.Exception.Message))" }
    }
    function Get-Size($Bytes) {
        if ($null -eq $Bytes) { return '' }
        $Bytes = [double]$Bytes
        if ($Bytes -ge 1TB) { return '{0:N1} TB' -f ($Bytes / 1TB) }
        if ($Bytes -ge 1GB) { return '{0:N1} GB' -f ($Bytes / 1GB) }
        return '{0:N0} MB' -f ($Bytes / 1MB)
    }
    function Get-Short([string]$Text, [int]$Max) { if ($Text.Length -le $Max) { $Text } else { $Text.Substring(0, $Max - 3) + '...' } }

    # Who made a file, and who signed it (cached: many items share the same file).
    $CompanyCache = @{}; $SignerCache = @{}
    function Get-FileCompany([string]$Path) {
        if (-not $Path) { return '' }
        if (-not $CompanyCache.ContainsKey($Path)) {
            $CompanyCache[$Path] = try { if (Test-Path -LiteralPath $Path -PathType Leaf) { "$([Diagnostics.FileVersionInfo]::GetVersionInfo($Path).CompanyName)".Trim() } else { '' } } catch { '' }
        }
        return $CompanyCache[$Path]
    }
    function Get-FileSigner([string]$Path) {
        if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) { return 'file not found' }
        if (-not $SignerCache.ContainsKey($Path)) {
            $SignerCache[$Path] = try {
                $Sig = Get-AuthenticodeSignature -LiteralPath $Path -ErrorAction Stop
                if ($Sig.Status -eq 'Valid') { ($Sig.SignerCertificate.Subject -replace '^CN="?([^",]+)"?.*$', '$1') }
                elseif ($Sig.Status -eq 'NotSigned') { 'NOT SIGNED' }
                else { "signature $($Sig.Status)" }
            } catch { 'unknown' }
        }
        return $SignerCache[$Path]
    }

    # The program a command line runs: handles quotes, unquoted paths with spaces, %variables%, \SystemRoot\
    # and bare names such as "rundll32.exe".
    function Get-CommandPath([string]$Command) {
        if (-not $Command) { return '' }
        $Command = [Environment]::ExpandEnvironmentVariables($Command.Trim()) -replace '^\\\?\?\\', '' -replace '^\\SystemRoot\\', "$env:windir\"
        if ($Command.StartsWith('"')) { $Path = $Command.Substring(1).Split('"')[0] }
        else {
            $Path = $null
            $Parts = $Command -split ' '
            for ($i = 1; $i -le $Parts.Count; $i++) {
                $Try = ($Parts[0..($i - 1)] -join ' ').TrimEnd(',')
                if (Test-Path -LiteralPath $Try -PathType Leaf) { $Path = $Try; break }
                if (Test-Path -LiteralPath "$Try.exe" -PathType Leaf) { $Path = "$Try.exe"; break }
            }
            if (-not $Path) { $Path = $Parts[0].TrimEnd(',') }
        }
        if ($Path -and -not [IO.Path]::IsPathRooted($Path)) {
            foreach ($Dir in @("$env:windir\System32", $env:windir)) {
                foreach ($Name in @($Path, "$Path.exe")) { if (Test-Path -LiteralPath (Join-Path $Dir $Name) -PathType Leaf) { return (Join-Path $Dir $Name) } }
            }
        }
        return $Path
    }

    # Running processes by program path, to show which startup items are running right now.
    $AllProcesses = @(Get-CimInstance -ClassName Win32_Process -ErrorAction SilentlyContinue)
    $RunningByPath = @{}
    foreach ($P in $AllProcesses) {
        if (-not $P.ExecutablePath) { continue }
        $Key = $P.ExecutablePath.ToLowerInvariant()
        if (-not $RunningByPath.ContainsKey($Key)) { $RunningByPath[$Key] = @() }
        $RunningByPath[$Key] += $P.ProcessId
    }
    function Get-RunningText([string]$Path) {
        if ($Path -and $RunningByPath.ContainsKey($Path.ToLowerInvariant())) { return "yes (PID $($RunningByPath[$Path.ToLowerInvariant()] -join ', '))" }
        return 'no'
    }
    function Write-StartupItem($Name, $Enabled, $Location, $Command, $Path, $Scope) {
        $State = if ($Enabled) { 'ENABLED ' } else { 'disabled' }
        Write-Host "  [$State] $Name"
        Write-Host "      Registered in:  $Location"
        Write-Host "      Applies to:     $Scope"
        Write-Host "      Command:        $Command"
        Write-Host "      Runs from:      $(if ($Path) { $Path } else { '(unknown)' })$(if ($Path -and -not (Test-Path -LiteralPath $Path)) { '   <-- FILE NOT FOUND' })"
        Write-Host "      Publisher:      $(Get-FileCompany $Path)   |   Signed by: $(Get-FileSigner $Path)"
        Write-Host "      Running now:    $(Get-RunningText $Path)"
    }

    # User profiles on this computer (SID, name, folder) and whether their registry is loaded (signed in).
    $Profiles = @(Get-ChildItem -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList' -ErrorAction SilentlyContinue |
        Where-Object { $_.PSChildName -like 'S-1-5-21-*' } | ForEach-Object {
            $Sid = $_.PSChildName
            $User = try { (New-Object Security.Principal.SecurityIdentifier $Sid).Translate([Security.Principal.NTAccount]).Value } catch { $Sid }
            [PSCustomObject]@{
                Sid = $Sid; User = $User
                Folder = [Environment]::ExpandEnvironmentVariables("$($_.GetValue('ProfileImagePath'))")
                Hive = "Registry::HKEY_USERS\$Sid"
                Loaded = Test-Path -LiteralPath "Registry::HKEY_USERS\$Sid"
            }
        })

    Write-Host ''
    Write-Host '#################### SYSTEM INVENTORY (before any changes) ####################'

    #region Computer
    Write-Section 'Computer'
    Invoke-Safely 'computer information' {
        $Cs = Get-CimInstance -ClassName Win32_ComputerSystem
        $Os = Get-CimInstance -ClassName Win32_OperatingSystem
        $Bios = Get-CimInstance -ClassName Win32_BIOS
        $Board = Get-CimInstance -ClassName Win32_BaseBoard -ErrorAction SilentlyContinue
        $Cur = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
        $Joined = if ($Cs.PartOfDomain) { "domain $($Cs.Domain)" } else { "workgroup $($Cs.Workgroup)" }
        $Dsreg = & dsregcmd.exe /status 2>$null | Out-String
        if ($Dsreg -match 'AzureAdJoined\s*:\s*YES') { $Joined += ', Microsoft Entra joined' }
        $Uptime = (Get-Date) - $Os.LastBootUpTime
        Write-Field 'Computer name' $env:COMPUTERNAME
        Write-Field 'Started by' "$env:USERDOMAIN\$env:USERNAME (signed in: $($Cs.UserName))"
        Write-Field 'Joined to' $Joined
        Write-Field 'Make and model' "$($Cs.Manufacturer) $($Cs.Model)"
        Write-Field 'Serial number' $Bios.SerialNumber
        Write-Field 'BIOS / UEFI' "$($Bios.Manufacturer) $($Bios.SMBIOSBIOSVersion) ($(if ($Bios.ReleaseDate) { $Bios.ReleaseDate.ToString('yyyy-MM-dd') }))"
        if ($Board) { Write-Field 'Motherboard' "$($Board.Manufacturer) $($Board.Product)" }
        Write-Field 'Windows' "$($Os.Caption) $($Cur.DisplayVersion) (build $($Cur.CurrentBuild).$($Cur.UBR), $($Os.OSArchitecture))"
        Write-Field 'Installed' $Os.InstallDate.ToString('yyyy-MM-dd')
        Write-Field 'Last restart' ('{0} (up {1}d {2}h {3}m)' -f $Os.LastBootUpTime.ToString('yyyy-MM-dd HH:mm'), $Uptime.Days, $Uptime.Hours, $Uptime.Minutes)
        Write-Field 'Language / time zone' "$((Get-Culture).Name) / $((Get-TimeZone).Id)"
        Write-Field 'PowerShell' "$($PSVersionTable.PSVersion) ($($PSVersionTable.PSEdition))"
    }

    Write-Section 'Hardware'
    Invoke-Safely 'processor' {
        foreach ($Cpu in @(Get-CimInstance -ClassName Win32_Processor)) {
            Write-Field 'Processor' "$("$($Cpu.Name)".Trim()) ($($Cpu.NumberOfCores) cores, $($Cpu.NumberOfLogicalProcessors) threads)"
        }
    }
    Invoke-Safely 'memory' {
        $Modules = @(Get-CimInstance -ClassName Win32_PhysicalMemory)
        $Total = ($Modules | Measure-Object -Property Capacity -Sum).Sum
        $Speed = ($Modules | Where-Object { $_.ConfiguredClockSpeed } | Select-Object -First 1).ConfiguredClockSpeed
        Write-Field 'Memory' ("{0} ({1})$(if ($Speed) { ", $Speed MT/s" })" -f (Get-Size $Total), (($Modules | ForEach-Object { Get-Size $_.Capacity }) -join ' + '))
    }
    Invoke-Safely 'graphics' {
        foreach ($Gpu in @(Get-CimInstance -ClassName Win32_VideoController)) {
            Write-Field 'Graphics' "$($Gpu.Name) (driver $($Gpu.DriverVersion)$(if ($Gpu.DriverDate) { ', ' + $Gpu.DriverDate.ToString('yyyy-MM-dd') }))"
        }
    }
    Invoke-Safely 'drives' {
        foreach ($Disk in @(Get-PhysicalDisk -ErrorAction Stop | Sort-Object DeviceId)) {
            Write-Field "Drive $($Disk.DeviceId)" "$($Disk.FriendlyName) | $($Disk.MediaType) | $($Disk.BusType) | $(Get-Size $Disk.Size) | health: $($Disk.HealthStatus)"
        }
    }
    Invoke-Safely 'volumes' {
        $Encryption = @{}
        Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftVolumeEncryption' -ClassName Win32_EncryptableVolume -ErrorAction SilentlyContinue |
            ForEach-Object { $Encryption[$_.DriveLetter] = if ($_.ProtectionStatus -eq 1) { 'BitLocker on' } else { 'BitLocker off' } }
        foreach ($Vol in @(Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType=3')) {
            $Enc = if ($Encryption.ContainsKey($Vol.DeviceID)) { " | $($Encryption[$Vol.DeviceID])" } else { '' }
            Write-Field "Volume $($Vol.DeviceID)" "$(if ($Vol.VolumeName) { $Vol.VolumeName + ' | ' })$($Vol.FileSystem) | $(Get-Size $Vol.FreeSpace) free of $(Get-Size $Vol.Size)$Enc"
        }
    }
    Invoke-Safely 'battery' {
        $Static = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction SilentlyContinue)
        $Full = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction SilentlyContinue)
        for ($i = 0; $i -lt [Math]::Min($Static.Count, $Full.Count); $i++) {
            if ($Static[$i].DesignedCapacity -gt 0) {
                Write-Field 'Battery' ('{0:N0}% of its original capacity ({1:N0} of {2:N0} mWh)' -f (100 * $Full[$i].FullChargedCapacity / $Static[$i].DesignedCapacity), $Full[$i].FullChargedCapacity, $Static[$i].DesignedCapacity)
            }
        }
    }

    Write-Section 'Security'
    Invoke-Safely 'Secure Boot' {
        $SecureBoot = try { if (Confirm-SecureBootUEFI -ErrorAction Stop) { 'on' } else { 'off' } } catch { 'not supported (legacy BIOS) or unknown' }
        Write-Field 'Secure Boot' $SecureBoot
    }
    Invoke-Safely 'TPM' {
        $Tpm = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName Win32_Tpm -ErrorAction Stop
        if ($Tpm) { Write-Field 'TPM' "version $((("$($Tpm.SpecVersion)") -split ',')[0]), enabled: $($Tpm.IsEnabled_InitialValue), activated: $($Tpm.IsActivated_InitialValue)" }
        else { Write-Field 'TPM' 'none found' }
    }
    Invoke-Safely 'antivirus' {
        $Av = @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop | ForEach-Object { $_.displayName })
        Write-Field 'Antivirus' $(if ($Av) { $Av -join ', ' } else { 'none registered' })
    }
    Invoke-Safely 'Microsoft Defender' {
        $Mp = Get-MpComputerStatus -ErrorAction Stop
        Write-Field 'Microsoft Defender' "mode: $($Mp.AMRunningMode), real-time protection: $($Mp.RealTimeProtectionEnabled), definitions: $($Mp.AntivirusSignatureLastUpdated)"
    }

    Write-Section 'Network'
    Invoke-Safely 'network adapters' {
        foreach ($Nic in @(Get-NetAdapter -ErrorAction Stop | Sort-Object Status, Name)) {
            Write-Host "  $($Nic.Name): $($Nic.InterfaceDescription) | $($Nic.Status)$(if ($Nic.Status -eq 'Up') { ' | ' + $Nic.LinkSpeed }) | MAC $($Nic.MacAddress)"
            if ($Nic.Status -eq 'Up') {
                $Ip = Get-NetIPConfiguration -InterfaceIndex $Nic.ifIndex -ErrorAction SilentlyContinue
                if ($Ip) {
                    Write-Host "      IPv4: $(($Ip.IPv4Address.IPAddress) -join ', ')   Gateway: $(($Ip.IPv4DefaultGateway.NextHop) -join ', ')   DNS: $(($Ip.DNSServer | Where-Object { $_.AddressFamily -eq 2 }).ServerAddresses -join ', ')"
                }
            }
        }
    }
    Invoke-Safely 'proxy' {
        $Proxy = (& netsh.exe winhttp show proxy 2>$null | Out-String)
        Write-Field 'System proxy (WinHTTP)' $(if ($Proxy -match 'Direct access') { 'none (direct)' } else { ($Proxy -replace '\s+', ' ').Trim() })
    }

    Write-Section 'Power'
    Invoke-Safely 'power plan' { Write-Field 'Power plan' ((& powercfg.exe /getactivescheme 2>$null | Out-String).Trim() -replace '^.*?:\s*', '') }
    Invoke-Safely 'hibernation' {
        $Hibernation = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction Stop).HibernateEnabled -ne 0
        $Fast = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction Stop).HiberbootEnabled -eq 1
        Write-Field 'Hibernation' $(if ($Hibernation) { 'on' } else { 'off' })
        Write-Field 'Fast Startup' $(if ($Fast -and $Hibernation) { 'on' } elseif ($Fast) { 'off (switched on, but needs hibernation)' } else { 'off' })
    }

    Write-Section 'Most recent updates'
    Invoke-Safely 'updates' {
        Get-HotFix -ErrorAction Stop | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 10 |
            ForEach-Object { Write-Host "  $($_.InstalledOn.ToString('yyyy-MM-dd'))  $($_.HotFixID)  $($_.Description)" }
    }
    #endregion

    #region Processes
    Write-Section "Running processes ($($AllProcesses.Count), largest memory use first)"
    Invoke-Safely 'processes' {
        $Users = @{}; $Cpu = @{}
        $Procs = try { @(Get-Process -IncludeUserName -ErrorAction Stop) } catch { @(Get-Process) }
        foreach ($P in $Procs) { $Users[$P.Id] = $P.UserName; try { $Cpu[$P.Id] = $P.TotalProcessorTime.TotalSeconds } catch { } }
        Write-Host ('  {0,7} {1,7} {2,9} {3,9}  {4,-28} {5,-30} {6,-24} {7}' -f 'PID', 'Parent', 'Memory', 'CPU sec', 'Name', 'User', 'Publisher', 'Runs from')
        foreach ($P in @($AllProcesses | Sort-Object WorkingSetSize -Descending)) {
            Write-Host ('  {0,7} {1,7} {2,9} {3,9}  {4,-28} {5,-30} {6,-24} {7}' -f $P.ProcessId, $P.ParentProcessId, (Get-Size $P.WorkingSetSize),
                $(if ($Cpu.ContainsKey([int]$P.ProcessId)) { '{0:N0}' -f $Cpu[[int]$P.ProcessId] } else { '' }),
                (Get-Short $P.Name 28), (Get-Short "$($Users[[int]$P.ProcessId])" 30), (Get-Short (Get-FileCompany $P.ExecutablePath) 24), $P.ExecutablePath)
        }
    }
    #endregion

    #region Startup
    Write-Section 'Startup items: registry Run keys'
    Write-Host '  (Per-user entries are listed only for users who are signed in right now; Windows does not load the others.)'
    Invoke-Safely 'Run keys' {
        $Locations = @(
            @{ Key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Approved = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'; Scope = 'all users' }
            @{ Key = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Approved = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32'; Scope = 'all users (32-bit)' }
            @{ Key = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce'; Scope = 'all users, next sign-in only' }
            @{ Key = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce'; Scope = 'all users, next sign-in only (32-bit)' }
        )
        foreach ($UserProfile in @($Profiles | Where-Object Loaded)) {
            $Locations += @{ Key = "$($UserProfile.Hive)\Software\Microsoft\Windows\CurrentVersion\Run"; Approved = "$($UserProfile.Hive)\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run"; Scope = $UserProfile.User; Label = "HKCU (as $($UserProfile.User))\Software\Microsoft\Windows\CurrentVersion\Run" }
            $Locations += @{ Key = "$($UserProfile.Hive)\Software\Microsoft\Windows\CurrentVersion\RunOnce"; Scope = "$($UserProfile.User), next sign-in only"; Label = "HKCU (as $($UserProfile.User))\Software\Microsoft\Windows\CurrentVersion\RunOnce" }
        }
        $Found = 0
        foreach ($Loc in $Locations) {
            $Key = Get-Item -LiteralPath $Loc.Key -ErrorAction SilentlyContinue
            if (-not $Key) { continue }
            $Approved = if ($Loc.Approved) { Get-Item -LiteralPath $Loc.Approved -ErrorAction SilentlyContinue }
            foreach ($Name in @($Key.GetValueNames() | Where-Object { $_ })) {
                $Command = "$($Key.GetValue($Name))"
                $Flag = if ($Approved) { $Approved.GetValue($Name) }
                # Task Manager's on/off switch: first byte even = on, odd = off
                $Enabled = -not ($Flag -is [byte[]] -and $Flag.Count -gt 0 -and ($Flag[0] -band 1))
                $Label = if ($Loc.Label) { $Loc.Label } else { $Loc.Key -replace '^HKLM:', 'HKLM' }
                Write-StartupItem $Name $Enabled $Label $Command (Get-CommandPath $Command) $Loc.Scope
                $Found++
            }
        }
        if (-not $Found) { Write-Host '  (none)' }
    }

    Write-Section 'Startup items: Startup folders'
    Invoke-Safely 'Startup folders' {
        $Shell = New-Object -ComObject WScript.Shell
        $Folders = @(@{ Path = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup"; Scope = 'all users'; Approved = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder' })
        foreach ($UserProfile in $Profiles) {
            $Folders += @{ Path = "$($UserProfile.Folder)\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup"; Scope = $UserProfile.User
                           Approved = if ($UserProfile.Loaded) { "$($UserProfile.Hive)\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder" } }
        }
        $Found = 0
        foreach ($Folder in $Folders) {
            $Approved = if ($Folder.Approved) { Get-Item -LiteralPath $Folder.Approved -ErrorAction SilentlyContinue }
            foreach ($File in @(Get-ChildItem -LiteralPath $Folder.Path -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' })) {
                $Command = $File.FullName; $Path = $File.FullName
                if ($File.Extension -eq '.lnk') {
                    $Link = $Shell.CreateShortcut($File.FullName)
                    $Command = "$($Link.TargetPath) $($Link.Arguments)".Trim()
                    $Path = $Link.TargetPath
                }
                $Flag = if ($Approved) { $Approved.GetValue($File.Name) }
                $Enabled = -not ($Flag -is [byte[]] -and $Flag.Count -gt 0 -and ($Flag[0] -band 1))
                Write-StartupItem $File.Name $Enabled $File.FullName $Command $Path $Folder.Scope
                $Found++
            }
        }
        if (-not $Found) { Write-Host '  (none)' }
    }

    Write-Section 'Startup items: sign-in programs (Winlogon)'
    Invoke-Safely 'Winlogon' {
        $Winlogon = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
        $ShellNote = if ("$($Winlogon.Shell)".Trim() -ne 'explorer.exe') { '   <-- NOT THE DEFAULT (explorer.exe)' } else { '' }
        $UserinitNote = if ("$($Winlogon.Userinit)".Trim().TrimEnd(',') -notmatch '^(C:\\Windows\\system32\\)?userinit\.exe$') { '   <-- NOT THE DEFAULT (userinit.exe)' } else { '' }
        Write-Field 'Shell' "$($Winlogon.Shell)$ShellNote"
        Write-Field 'Userinit' "$($Winlogon.Userinit)$UserinitNote"
    }

    Write-Section 'Startup items: scheduled tasks (all except Microsoft''s own)'
    Invoke-Safely 'scheduled tasks' {
        $Tasks = @(Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.TaskPath -notlike '\Microsoft\*' } | Sort-Object TaskPath, TaskName)
        foreach ($Task in $Tasks) {
            $When = @($Task.Triggers | ForEach-Object {
                switch -Wildcard ($_.CimClass.CimClassName) {
                    '*LogonTrigger' { 'at sign-in' }
                    '*BootTrigger' { 'at startup' }
                    '*DailyTrigger' { 'daily' }
                    '*WeeklyTrigger' { 'weekly' }
                    '*IdleTrigger' { 'when idle' }
                    '*EventTrigger' { 'on an event' }
                    '*SessionStateChangeTrigger' { 'on lock/unlock or connect' }
                    '*RegistrationTrigger' { 'when created' }
                    '*TimeTrigger' { if ($_.Repetition.Interval) { "repeating every $($_.Repetition.Interval)" } else { 'once' } }
                    default { $_.CimClass.CimClassName -replace '^MSFT_Task|Trigger$' }
                }
            })
            $RunAs = if ($Task.Principal.UserId) { $Task.Principal.UserId } else { $Task.Principal.GroupId }
            $Exec = @($Task.Actions | Where-Object { $_.Execute })
            $Command = if ($Exec) { (($Exec | ForEach-Object { "$($_.Execute) $($_.Arguments)".Trim() }) -join '  &  ') } else { '(COM handler)' }
            $Path = if ($Exec) { Get-CommandPath ('"' + [Environment]::ExpandEnvironmentVariables($Exec[0].Execute.Trim('"')) + '"') } else { '' }
            Write-StartupItem $Task.TaskName ($Task.State -ne 'Disabled') "Task Scheduler: $($Task.TaskPath)$($Task.TaskName)" $Command $Path "runs as $RunAs, $(if ($When) { $When -join ', ' } else { 'no trigger (started on demand)' })"
        }
        if (-not $Tasks) { Write-Host '  (none)' }
    }

    Write-Section 'Startup items: automatic services (all except Microsoft''s own)'
    Invoke-Safely 'services' {
        $Found = 0
        foreach ($Svc in @(Get-CimInstance -ClassName Win32_Service -Filter "StartMode='Auto'" -ErrorAction Stop | Sort-Object DisplayName)) {
            $Path = Get-CommandPath $Svc.PathName
            if ((Get-FileCompany $Path) -like 'Microsoft*') { continue }
            $Start = if ($Svc.DelayedAutoStart) { 'automatic (delayed)' } else { 'automatic' }
            Write-StartupItem "$($Svc.DisplayName) [$($Svc.Name)]" $true "Services: HKLM\SYSTEM\CurrentControlSet\Services\$($Svc.Name)" $Svc.PathName $Path "$Start, runs as $($Svc.StartName), now $($Svc.State)"
            $Found++
        }
        if (-not $Found) { Write-Host '  (none)' }
    }
    #endregion

    #region Installed programs
    Write-Section 'Installed programs'
    Invoke-Safely 'installed programs' {
        $Keys = @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') +
                @($Profiles | Where-Object Loaded | ForEach-Object { "$($_.Hive)\Software\Microsoft\Windows\CurrentVersion\Uninstall" })
        $Apps = @(foreach ($Key in $Keys) {
            Get-ChildItem -LiteralPath $Key -ErrorAction SilentlyContinue | ForEach-Object {
                $Name = $_.GetValue('DisplayName')
                if ($Name -and $_.GetValue('SystemComponent') -ne 1 -and -not $_.GetValue('ParentKeyName')) {
                    [PSCustomObject]@{ Name = "$Name".Trim(); Version = $_.GetValue('DisplayVersion'); Publisher = $_.GetValue('Publisher'); Date = $_.GetValue('InstallDate') }
                }
            }
        }) | Sort-Object Name, Version -Unique
        Write-Host "  $($Apps.Count) programs (installed date as yyyyMMdd)"
        foreach ($App in $Apps) {
            Write-Host ('  {0,-60} {1,-22} {2,-34} {3}' -f (Get-Short $App.Name 60), (Get-Short "$($App.Version)" 22), (Get-Short "$($App.Publisher)" 34), $App.Date)
        }
    }
    #endregion

    Write-Host ''
    Write-Host '#################### END OF SYSTEM INVENTORY ####################'
}

# Save an inventory of the computer to the log before anything is changed (for troubleshooting later).
Invoke-Task -Description 'Saving a system inventory to the log (computer, processes, startup items)...' -ScriptBlock {
    Write-SystemInventory
}

# Put core services back to their normal startup type if something (a "debloat" tool, malware) disabled them.
# Only services that are Disabled are touched; anything else is left as it is.
Invoke-Task -Description 'Re-enabling core Windows services that were turned off...' -ScriptBlock {
    # Service = Windows' normal startup type (sc.exe values: auto, delayed-auto, demand = Manual)
    $Defaults = [ordered]@{
        wuauserv = 'demand'; BITS = 'demand'; UsoSvc = 'delayed-auto'; CryptSvc = 'auto'; TrustedInstaller = 'demand'
        msiserver = 'demand'; InstallService = 'demand'; AppXSvc = 'demand'; ClipSVC = 'demand'; wlidsvc = 'demand'
        W32Time = 'demand'; Winmgmt = 'auto'; EventLog = 'auto'; Dhcp = 'auto'; Dnscache = 'auto'; LanmanWorkstation = 'auto'
        BFE = 'auto'; mpssvc = 'auto'; Audiosrv = 'auto'; AudioEndpointBuilder = 'auto'; Spooler = 'auto'
    }
    $RegistryStart = @{ auto = 2; 'delayed-auto' = 2; demand = 3 }
    $Restored = @()
    foreach ($Name in $Defaults.Keys) {
        $Service = Get-Service -Name $Name -ErrorAction SilentlyContinue
        if (-not $Service -or "$($Service.StartType)" -ne 'Disabled') { continue }
        $StartType = $Defaults[$Name]
        & sc.exe config $Name start= $StartType 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            # Some services refuse sc.exe; their registry entry usually still works.
            try {
                $Key = "HKLM:\SYSTEM\CurrentControlSet\Services\$Name"
                Set-ItemProperty -LiteralPath $Key -Name Start -Value $RegistryStart[$StartType] -Type DWord -ErrorAction Stop
                if ($StartType -eq 'delayed-auto') { Set-ItemProperty -LiteralPath $Key -Name DelayedAutostart -Value 1 -Type DWord -ErrorAction SilentlyContinue }
            } catch {
                Write-HostTimestamp "Could not re-enable $($Service.DisplayName): $($_.Exception.Message)" -ForegroundColor Yellow
                continue
            }
        }
        Write-Host "- $($Service.DisplayName) was disabled; set back to its normal startup type."
        $Restored += $Service.DisplayName
    }
    if ($Restored) {
        Add-Finding Note "Re-enabled Windows services that had been turned off: $($Restored -join ', ')."
    } else {
        Write-HostTimestamp 'All core Windows services are enabled.'
    }
}

# A wrong clock breaks Windows Update, the Microsoft Store and secure websites (errors such as 0x80072F8F).
Invoke-Task -Description 'Synchronizing the system clock...' -ScriptBlock {
    $TimeService = Get-Service -Name W32Time -ErrorAction SilentlyContinue
    if (-not $TimeService) {
        Add-Finding Warning 'The Windows Time service is missing, so the clock could not be synced. Check the date and time in Settings.'
        return
    }
    if ("$($TimeService.StartType)" -eq 'Disabled') { & sc.exe config W32Time start= demand 2>&1 | Out-Null }
    if ($TimeService.Status -ne 'Running') {
        Start-Service -Name W32Time -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
    }
    # Where this computer gets its time. A time server set by Group Policy, by the domain, or by hand is never
    # changed: the source is only replaced when it is clearly broken (see below).
    $PolicyKey = 'HKLM:\SOFTWARE\Policies\Microsoft\W32Time'
    $Policy = Get-ItemProperty -LiteralPath "$PolicyKey\Parameters" -ErrorAction SilentlyContinue
    $SetByPolicy = [bool](Get-ChildItem -LiteralPath $PolicyKey -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.ValueCount -gt 0 }) -or
                   [bool]((Get-Item -LiteralPath $PolicyKey -ErrorAction SilentlyContinue).ValueCount)
    $Local = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Services\W32Time\Parameters' -ErrorAction SilentlyContinue
    $OnDomain = [bool](Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue).PartOfDomain

    # The server to measure the clock against: the one Windows actually uses, if it is a real server.
    $FirstServer = { param($List) if ($List) { (("$List".Trim() -split '\s+')[0] -split ',')[0] } }
    $Source = ((& w32tm.exe /query /source 2>&1 | Out-String).Trim() -split ',')[0]
    $TimeServer = if ($LASTEXITCODE -eq 0 -and $Source -match '^[\w.-]+$' -and $Source -notmatch 'CMOS|Free-running|VM IC') { $Source }
                  elseif ($Policy -and $Policy.NtpServer) { & $FirstServer $Policy.NtpServer }
                  elseif ($Local -and $Local.Type -eq 'NTP' -and $Local.NtpServer) { & $FirstServer $Local.NtpServer }
                  else { 'time.windows.com' }
    if ($SetByPolicy) { Write-HostTimestamp "The time server is set by Group Policy. It will not be changed." }

    # How far off is the clock, in seconds? $null if the time server cannot be reached.
    # (Reads the number from "22:10:40, +00.0048214s", so it works in any Windows language.)
    function Get-ClockOffset {
        $Sample = & w32tm.exe /stripchart /computer:$TimeServer /dataonly /samples:1 2>&1 | Out-String
        if ($Sample -match ',\s*([+-]?\d+(?:\.\d+)?)s') { return [double]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture) }
        return $null
    }
    # w32tm can exit with 0 even when it did not sync ("no time data was available"), so check its output too.
    function Invoke-Resync {
        $Output = @(& w32tm.exe /resync /force 2>&1 | ForEach-Object { "$_" })
        $Output | Where-Object { $_.Trim() } | ForEach-Object { Write-Host $_ }
        return ($LASTEXITCODE -eq 0 -and -not ($Output -match 'did not resync|error|0x8'))
    }

    $OffsetBefore = Get-ClockOffset
    $Synced = Invoke-Resync
    for ($Attempt = 2; -not $Synced -and $Attempt -le 3; $Attempt++) {
        if ($Attempt -eq 2) {
            # Only a home PC whose time source is clearly broken gets Microsoft's time server: syncing turned off
            # (NoSync), no server listed, or still set to a domain it is no longer part of. Anything else, and every
            # policy or domain setup, is kept as it is; the service is only restarted, which often is enough.
            $Broken = -not $Local -or $Local.Type -eq 'NoSync' -or ($Local.Type -eq 'NTP' -and -not "$($Local.NtpServer)".Trim()) -or
                      ($Local.Type -in @('NT5DS', 'AllSync') -and -not $OnDomain)
            # Networks that block outside time servers (common at work) are left alone too: switch only if
            # time.windows.com actually answers from here.
            $Reachable = $false
            if (-not $SetByPolicy -and -not $OnDomain -and $Broken) {
                $Saved = $TimeServer; $TimeServer = 'time.windows.com'
                $Reachable = $null -ne (Get-ClockOffset)
                if (-not $Reachable) { $TimeServer = $Saved }
            }
            if ($Reachable) {
                Write-HostTimestamp "The time source is not set up (type: $(if ($Local) { $Local.Type } else { 'none' })). Setting it to time.windows.com..." -ForegroundColor Yellow
                & w32tm.exe /config /manualpeerlist:"time.windows.com,0x9" /syncfromflags:manual /update 2>&1 | Out-Null
            } else {
                if ($Broken -and -not $SetByPolicy -and -not $OnDomain) {
                    Write-HostTimestamp 'time.windows.com cannot be reached from this network, so the time source is left as it is.' -ForegroundColor Yellow
                }
                Write-HostTimestamp 'Restarting the Windows Time service...' -ForegroundColor Yellow
            }
            Restart-Service -Name W32Time -Force -ErrorAction SilentlyContinue
        }
        # Give the service a moment to collect time samples.
        Start-Sleep -Seconds 5
        Write-HostTimestamp "Trying the sync again (attempt $Attempt of 3)..."
        $Synced = Invoke-Resync
    }

    # Judge by the clock itself, not by w32tm's message.
    $OffsetAfter = Get-ClockOffset
    if ($null -ne $OffsetAfter -and [Math]::Abs($OffsetAfter) -lt 5) {
        if ($null -ne $OffsetBefore -and [Math]::Abs($OffsetBefore) -ge 120) {
            Add-Finding Note ('The clock was off by {0:N0} minutes. It has been corrected.' -f ([Math]::Abs($OffsetBefore) / 60))
        } else {
            Write-HostTimestamp ('The clock is in sync with {0} (within {1:N1} seconds).' -f $TimeServer, [Math]::Abs($OffsetAfter))
        }
    } elseif ($null -ne $OffsetAfter) {
        Add-Finding Warning ('The clock is off by {0:N0} minutes from {1} and could not be corrected. Wrong time breaks Windows Update, the Microsoft Store and websites: set it in Settings > Time & language > Date & time (Sync now).' -f ([Math]::Abs($OffsetAfter) / 60), $TimeServer)
    } elseif ($Synced) {
        Write-HostTimestamp 'The clock was synced.'
    } else {
        Add-Finding Warning "Could not reach the time server ($TimeServer) to check the clock. A firewall or the network may be blocking it. If the date or time is wrong, set it in Settings > Time & language > Date & time."
    }
}

# Forget remembered website addresses, so sites that moved (or answers cached while the internet was down) work again.
Invoke-Task -Description 'Clearing the DNS cache...' -ScriptBlock {
    & ipconfig.exe /flushdns 2>&1 | Out-Host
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
        Write-HostTimestamp "If you believe this is an error with the network, re-run with `"-ResetNetwork`" flag enabled."
        Add-Finding Warning "Could not reach Microsoft.com, so repairs that download files (DISM, Windows Update, the Store) may have failed. Check the internet connection, or run again with 'Reset network settings' switched on."
    }
}

# A failing drive causes corruption that no repair can keep up with: back up first.
Invoke-Task -Description 'Checking drive health...' -ScriptBlock {
    $Disks = @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { "$($_.BusType)" -notin @('USB', 'SD', 'MMC', 'Virtual', 'File Backed Virtual') })
    if (-not $Disks) {
        Write-HostTimestamp 'Could not read drive information. Skipping the drive health check.' -ForegroundColor Yellow
        return
    }
    # SMART "predict failure" flags, by PNP device instance (older drives report health only through this).
    $SmartFailing = @(Get-CimInstance -Namespace root\wmi -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction SilentlyContinue |
        Where-Object { $_.PredictFailure } | ForEach-Object { $_.InstanceName })
    $AllHealthy = $true
    foreach ($Disk in $Disks) {
        $Name = "$($Disk.FriendlyName) ($($Disk.MediaType), {0:N0} GB)" -f ($Disk.Size / 1GB)
        $Health = "$($Disk.HealthStatus)"
        $Counters = $Disk | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
        $Details = @()
        if ($Counters) {
            if ($null -ne $Counters.Wear) { $Details += "wear $($Counters.Wear)%" }
            if ($Counters.ReadErrorsUncorrected) { $Details += "$($Counters.ReadErrorsUncorrected) unrecoverable read errors" }
            if ($null -ne $Counters.Temperature -and $Counters.Temperature -gt 0) { $Details += "$($Counters.Temperature) C" }
        }
        Write-Host "- ${Name}: $Health$(if ($Details) { ', ' + ($Details -join ', ') })"
        if ($Health -eq 'Unhealthy') {
            Add-Finding Problem "The drive $Name is failing. Back up your files now and replace the drive: repairs will not hold on a failing drive."
            $AllHealthy = $false
        } elseif ($Health -eq 'Warning' -or ($Counters -and ($Counters.Wear -ge 90 -or $Counters.ReadErrorsUncorrected -gt 0))) {
            Add-Finding Warning "The drive $Name is showing signs of wear or errors$(if ($Details) { ' (' + ($Details -join ', ') + ')' }). Keep a current backup and plan to replace it."
            $AllHealthy = $false
        }
    }
    if ($SmartFailing -and $AllHealthy) {
        # SMART instance names do not say which drive is which, so name it only when there is one.
        $Which = if ($Disks.Count -eq 1) { "The drive $($Disks[0].FriendlyName)" } else { 'One of the drives' }
        Add-Finding Problem "$Which reports that it is about to fail (SMART). Back up your files now and replace the drive: repairs will not hold on a failing drive."
        $AllHealthy = $false
    }
    if ($AllHealthy) { Add-Finding OK 'The drives report healthy.' }
}

# Repairs, updates and the component store all need room to work.
Invoke-Task -Description "Checking free space on $WindowsDriveLetter..." -ScriptBlock {
    $LowSpace = 10GB
    $Volume = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$WindowsDriveLetter'" -ErrorAction SilentlyContinue
    if (-not $Volume) {
        Write-HostTimestamp "Could not read the free space on $WindowsDriveLetter." -ForegroundColor Yellow
        return
    }
    $Before = [double]$Volume.FreeSpace
    Write-HostTimestamp ('{0:N1} GB free on {1}.' -f ($Before / 1GB), $WindowsDriveLetter)
    if ($Before -ge $LowSpace) { return }

    # Make some room before DISM and Windows Update run: clear temp files older than a day (newer ones may be in use).
    Write-HostTimestamp 'Low on space. Clearing temporary files first...' -ForegroundColor Yellow
    $Cutoff = (Get-Date).AddDays(-1)
    $TempFolders = @("$env:windir\Temp") + @(Get-ChildItem -LiteralPath (Split-Path $env:PUBLIC) -Directory -Force -ErrorAction SilentlyContinue |
        ForEach-Object { Join-Path $_.FullName 'AppData\Local\Temp' } | Where-Object { Test-Path -LiteralPath $_ })
    foreach ($Folder in $TempFolders) {
        Get-ChildItem -LiteralPath $Folder -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt $Cutoff } |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }
    $After = [double](Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='$WindowsDriveLetter'").FreeSpace
    Write-HostTimestamp ('Freed {0:N1} GB. Now {1:N1} GB free.' -f ([Math]::Max(0.0, $After - $Before) / 1GB), ($After / 1GB))
    if ($After -lt $LowSpace) {
        $Tip = if ($RunDiskCleanup) { 'Junk-file cleanup runs later in this run; if space is still low, move photos and videos to another drive and uninstall apps you do not use.' }
               else { "Run again with 'Clean up junk files' switched on, move photos and videos to another drive, and uninstall apps you do not use." }
        Add-Finding Warning ('Only {0:N1} GB is free on {1}. Windows needs about 10 GB for updates and repairs. {2}' -f ($After / 1GB), $WindowsDriveLetter, $Tip)
    }
}

# The Windows Recovery Environment: needed for "Reset this PC", startup repair and some updates.
Invoke-Task -Description 'Checking the Windows Recovery Environment...' -ScriptBlock {
    # When it is enabled, reagentc lists its location (\\?\GLOBALROOT\...), in every language.
    $Info = (& reagentc.exe /info 2>&1 | Out-String)
    Write-Host $Info.Trim()
    if ($LASTEXITCODE -ne 0) { Write-HostTimestamp "Could not read the recovery environment's status (exit code $LASTEXITCODE). Skipping." -ForegroundColor Yellow; return }
    if ($Info -match 'GLOBALROOT') { Write-HostTimestamp 'The recovery environment is turned on.'; return }
    Write-HostTimestamp 'The recovery environment is turned off. Turning it on...' -ForegroundColor Yellow
    & reagentc.exe /enable 2>&1 | Out-Host
    if ((& reagentc.exe /info 2>&1 | Out-String) -match 'GLOBALROOT') {
        Add-Finding Note 'Turned the Windows Recovery Environment back on. "Reset this PC", startup repair and some updates need it.'
    } else {
        Add-Finding Warning "The Windows Recovery Environment is off and could not be turned on (its files may be missing). ""Reset this PC"" and some updates may fail. $InPlaceUpgradeHint"
    }
}

# --- Recovery partition (-RebuildRecoveryPartition) ---
# Partition types: the Windows recovery partition (GPT; 0x27 on MBR disks), basic data partitions, and dynamic disk
# (LDM) partitions, which Windows Fix-Up leaves alone.
$RecoveryGptType = '{de94bba4-06d1-4d40-a16a-bfd50179d6ac}'
$BasicDataGptType = '{ebd0a0a2-b9e5-4433-87c0-68b6b72699c7}'
$LdmGptTypes = @('{5808c8aa-7e8f-42e0-85d2-e1e90434cfb3}', '{af9b60a0-1431-4f62-bc68-3311714a69ad}')

# A partition's drive letter, or '' (Get-Partition gives the character 0 when it has none).
function Get-PartitionLetter($Partition) { "$($Partition.DriveLetter)".Trim([char]0, ' ') }

# Where a new recovery partition goes: always at the end of the disk, never between the Windows partition and a
# partition after it. It uses free space at the end of the disk, or else shrinks the last partition, only when that is
# an NTFS data partition with a drive letter and room to spare. $LastVolume describes the last partition's volume:
# FileSystem, Free (its free space) and SizeMin (the smallest size Windows can shrink it to). Returns Ok and Offset,
# Size, Shrink (the partition to shrink, or $null), ShrinkTo and ShrinkBy; or Ok = $false and Reason.
function Get-RecoveryPartitionPlan($Disk, $Partitions, [int64]$Size, $LastVolume) {
    $Refuse = { param([string]$Why) [PSCustomObject]@{ Ok = $false; Reason = $Why } }
    $Parts = @($Partitions | Sort-Object { [int64]$_.Offset })
    $Style = "$($Disk.PartitionStyle)"
    if (-not $Parts) { return & $Refuse 'The disk has no partitions.' }
    if ($Style -notin 'GPT', 'MBR') { return & $Refuse "The disk's partition style ($Style) is not GPT or MBR." }
    if (@($Parts | Where-Object { $LdmGptTypes -contains "$($_.GptType)" -or [int]$_.MbrType -eq 0x42 }).Count) { return & $Refuse 'It is a dynamic disk, which Windows Fix-Up does not change.' }
    if ($Style -eq 'MBR') {
        if (@($Parts | Where-Object { [int]$_.MbrType -in 5, 15 }).Count) { return & $Refuse 'The disk has an extended partition, which Windows Fix-Up does not change.' }
        if ($Parts.Count -ge 4) { return & $Refuse 'The disk already has four partitions, the most an MBR disk can have.' }
    }
    $LastPart = $Parts[-1]
    $LastEnd = [int64]$LastPart.Offset + [int64]$LastPart.Size
    # The last 1 MB stays clear: a GPT disk keeps a copy of its partition table there.
    $Offset = [int64][Math]::Floor(([int64]$Disk.Size - 1MB - $Size) / 1MB) * 1MB
    if ($Offset -ge $LastEnd) {
        return [PSCustomObject]@{ Ok = $true; Offset = $Offset; Size = $Size; Shrink = $null; ShrinkTo = [int64]0; ShrinkBy = [int64]0; ShrinkName = '' }
    }
    # Not enough free space at the end of the disk: the last partition gives it, if it can.
    $Letter = Get-PartitionLetter $LastPart
    $Name = if ($Letter) { "drive ${Letter}:" } else { "partition $($LastPart.PartitionNumber)" }
    if ("$($LastPart.GptType)" -eq $RecoveryGptType -or [int]$LastPart.MbrType -eq 0x27) {
        return & $Refuse "The disk already ends with a recovery partition ($Name, $([Math]::Round([int64]$LastPart.Size / 1MB)) MB) that the recovery environment does not use; it may be too small or damaged, or belong to the computer maker's own recovery tools."
    }
    $IsData = if ($Style -eq 'GPT') { "$($LastPart.GptType)" -eq $BasicDataGptType } else { [int]$LastPart.MbrType -eq 7 }
    if (-not $IsData -or -not $Letter) {
        return & $Refuse "The last partition on the disk ($Name) is not a data partition with a drive letter, and there is no free space after it. The recovery partition goes only at the end of the disk."
    }
    if ("$($LastVolume.FileSystem)" -ne 'NTFS') { return & $Refuse "The last partition on the disk ($Name) is not NTFS, so it cannot be shrunk to make room at the end of the disk." }
    $ShrinkTo = [int64][Math]::Floor(($Offset - [int64]$LastPart.Offset) / 1MB) * 1MB
    $ShrinkBy = [int64]$LastPart.Size - $ShrinkTo
    $ByText = "$([Math]::Ceiling($ShrinkBy / 1MB)) MB"
    if ($ShrinkTo -lt [int64]$LastVolume.SizeMin) { return & $Refuse "$Name cannot be shrunk by $ByText to make room at the end of the disk: Windows cannot move some files near its end." }
    if ([int64]$LastVolume.Free - $ShrinkBy -lt 5GB) { return & $Refuse "$Name would have less than 5 GB free after giving $ByText to the recovery partition." }
    return [PSCustomObject]@{ Ok = $true; Offset = $Offset; Size = $Size; Shrink = $LastPart; ShrinkTo = $ShrinkTo; ShrinkBy = $ShrinkBy; ShrinkName = $Name }
}

# Puts the disk back as it was before New-RecoveryPartition: removes the new partition and gives its space back.
function Undo-RecoveryPartition($Disk, $Plan, $Made) {
    if ($Made) { Remove-Partition -DiskNumber $Disk.Number -PartitionNumber $Made.PartitionNumber -Confirm:$false -ErrorAction SilentlyContinue }
    if ($Plan.Shrink) { Resize-Partition -DiskNumber $Disk.Number -PartitionNumber $Plan.Shrink.PartitionNumber -Size ([int64]$Plan.Shrink.Size) -ErrorAction SilentlyContinue }
}

# Makes the partition the plan describes: shrinks the last partition if needed, creates the new one, formats it (NTFS,
# "Windows RE tools") and marks it as a recovery partition that Windows protects and gives no drive letter. If any part
# fails, the disk is put back as it was and it returns $null.
function New-RecoveryPartition($Disk, $Plan) {
    $DiskNumber = [int]$Disk.Number
    $Gpt = "$($Disk.PartitionStyle)" -eq 'GPT'
    $Made = $null; $Shrunk = $false
    try {
        if ($Plan.Shrink) {
            Write-HostTimestamp "Shrinking $($Plan.ShrinkName) by $([Math]::Ceiling($Plan.ShrinkBy / 1MB)) MB to make room at the end of the disk..."
            Resize-Partition -DiskNumber $DiskNumber -PartitionNumber $Plan.Shrink.PartitionNumber -Size $Plan.ShrinkTo -ErrorAction Stop
            $Shrunk = $true
        }
        Write-HostTimestamp "Creating a $([Math]::Round($Plan.Size / 1MB)) MB recovery partition at the end of disk $DiskNumber..."
        $Made = if ($Gpt) { New-Partition -DiskNumber $DiskNumber -Offset $Plan.Offset -Size $Plan.Size -ErrorAction Stop }
                else { New-Partition -DiskNumber $DiskNumber -Offset $Plan.Offset -Size $Plan.Size -MbrType IFS -ErrorAction Stop }
        # diskpart formats it and sets the type and attributes (protected, no drive letter): the Storage cmdlets cannot
        # set GPT attributes.
        $Lines = @("select disk $DiskNumber", "select partition $($Made.PartitionNumber)", 'format quick fs=ntfs label="Windows RE tools"')
        $Lines += if ($Gpt) { 'set id="de94bba4-06d1-4d40-a16a-bfd50179d6ac" override', 'gpt attributes=0x8000000000000001' } else { 'set id=27 override' }
        $ScriptFile = Join-Path $env:windir "Temp\Windows-Fix-Up_recovery_$([guid]::NewGuid().ToString('N')).txt"
        try {
            [IO.File]::WriteAllLines($ScriptFile, [string[]]$Lines)
            $Output = & diskpart.exe /s $ScriptFile 2>&1 | Out-String
            $Code = $LASTEXITCODE
        } finally { Remove-Item -LiteralPath $ScriptFile -Force -ErrorAction SilentlyContinue }
        Write-Host $Output.Trim()
        if ($Code -ne 0) { throw "diskpart could not format and mark the new partition (exit code $Code)." }
        $Check = Get-Partition -DiskNumber $DiskNumber -PartitionNumber $Made.PartitionNumber -ErrorAction Stop
        $Marked = if ($Gpt) { "$($Check.GptType)" -eq $RecoveryGptType } else { [int]$Check.MbrType -eq 0x27 }
        if (-not $Marked) { throw 'The new partition was not marked as a recovery partition.' }
        # No drive letter: Windows may have given it one while it was still a data partition.
        foreach ($Path in @($Check.AccessPaths | Where-Object { $_ -match '^[A-Za-z]:\\$' })) {
            Remove-PartitionAccessPath -DiskNumber $DiskNumber -PartitionNumber $Made.PartitionNumber -AccessPath $Path -ErrorAction SilentlyContinue
        }
        return $Check
    } catch {
        Write-HostTimestamp "Could not create the recovery partition: $($_.Exception.Message) Putting the disk back as it was..." -ForegroundColor Yellow
        Undo-RecoveryPartition $Disk ([PSCustomObject]@{ Shrink = $(if ($Shrunk) { $Plan.Shrink }) }) $Made
        return $null
    }
}

# Whether an image is for the same Windows as this one: the same build, or builds that share their files and differ
# only by an enablement package (Windows 10 2004 to 22H2; Windows 11 22H2/23H2; Windows 11 24H2/25H2 and the Insider
# builds 26220 and 26300 made from them).
function Test-SameWindowsBuild([int]$A, [int]$B) {
    if ($A -eq $B) { return $true }
    foreach ($Family in @(@(19041, 19042, 19043, 19044, 19045), @(22621, 22631), @(26100, 26200, 26220, 26300))) {
        if ($Family -contains $A -and $Family -contains $B) { return $true }
    }
    return $false
}

# The build of the first image in a Windows image file (install.wim or install.esd), or 0.
function Get-ImageBuild([string]$Image) {
    $Info = & dism.exe /English /Get-WimInfo "/WimFile:$Image" /Index:1 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0 -and $Info -match 'Version\s*:\s*\d+\.\d+\.(\d+)') { return [int]$Matches[1] }
    return 0
}

# Copies Winre.wim out of a Windows image file into $Work (an install.esd is first exported to a temporary
# install.wim, since only a .wim can be opened). Returns its path, or $null.
function Export-WinreImage([string]$Image, [string]$Work) {
    $Wim = $Image
    if ($Image -like '*.esd') {
        $Free = (Get-PSDrive -Name $WindowsDriveLetter.Trim(':') -ErrorAction SilentlyContinue).Free
        if ($Free -lt 12GB) { Write-HostTimestamp "Skipping $Image`: opening an .esd file needs 12 GB free on $WindowsDriveLetter." -ForegroundColor Yellow; return $null }
        $Wim = Join-Path $Work 'install.wim'
        & dism.exe /English /Export-Image "/SourceImageFile:$Image" /SourceIndex:1 "/DestinationImageFile:$Wim" /Compress:max 2>&1 | Out-Host
        if ($LASTEXITCODE -ne 0) { Remove-Item -LiteralPath $Wim -Force -ErrorAction SilentlyContinue; return $null }
    }
    $Mount = Join-Path $Work 'mount'
    $Result = $null
    New-Item -ItemType Directory -Path $Mount -Force | Out-Null
    & dism.exe /English /Mount-Image "/ImageFile:$Wim" /Index:1 "/MountDir:$Mount" /ReadOnly 2>&1 | Out-Host
    if ($LASTEXITCODE -eq 0) {
        $Source = Join-Path $Mount 'Windows\System32\Recovery\Winre.wim'
        if (Test-Path -LiteralPath $Source) {
            Copy-Item -LiteralPath $Source -Destination (Join-Path $Work 'Winre.wim') -Force -ErrorAction SilentlyContinue
            if (Test-Path -LiteralPath (Join-Path $Work 'Winre.wim')) { $Result = Join-Path $Work 'Winre.wim' }
        }
    }
    & dism.exe /English /Unmount-Image "/MountDir:$Mount" /Discard 2>&1 | Out-Host
    if ($LASTEXITCODE -ne 0) { & dism.exe /English /Cleanup-Mountpoints 2>&1 | Out-Host }
    if ($Wim -ne $Image) { Remove-Item -LiteralPath $Wim -Force -ErrorAction SilentlyContinue }
    return $Result
}

# Copies a Winre.wim left on one of the disk's recovery partitions (Recovery\WindowsRE, where the recovery environment
# keeps it) into $Work. Each partition is opened at a temporary folder, never given a drive letter, and closed again.
# Returns its path, or $null.
function Copy-WinreFromRecoveryPartition([int]$DiskNumber, [string]$Work) {
    $Parts = @(Get-Partition -DiskNumber $DiskNumber -ErrorAction SilentlyContinue | Where-Object { "$($_.GptType)" -eq $RecoveryGptType -or [int]$_.MbrType -eq 0x27 })
    foreach ($Part in $Parts) {
        $Folder = Join-Path $Work "partition$($Part.PartitionNumber)"
        New-Item -ItemType Directory -Path $Folder -Force | Out-Null
        $Opened = $false
        try {
            Add-PartitionAccessPath -DiskNumber $DiskNumber -PartitionNumber $Part.PartitionNumber -AccessPath "$Folder\" -ErrorAction Stop
            $Opened = $true
            $Source = Join-Path $Folder 'Recovery\WindowsRE\Winre.wim'
            if (Test-Path -LiteralPath $Source) {
                $Copy = Join-Path $Work 'Winre.wim'
                Copy-Item -LiteralPath $Source -Destination $Copy -Force -ErrorAction Stop
                Write-HostTimestamp "Found the recovery environment image on recovery partition $($Part.PartitionNumber)."
                return $Copy
            }
        } catch {
            Write-HostTimestamp "Could not look inside recovery partition $($Part.PartitionNumber): $($_.Exception.Message)" -ForegroundColor Yellow
        } finally {
            if ($Opened) { Remove-PartitionAccessPath -DiskNumber $DiskNumber -PartitionNumber $Part.PartitionNumber -AccessPath "$Folder\" -ErrorAction SilentlyContinue }
            Remove-Item -LiteralPath $Folder -Force -ErrorAction SilentlyContinue
        }
    }
    return $null
}

# The recovery environment's image (Winre.wim) for this Windows, where "reagentc /enable" takes it from
# (System32\Recovery). It is already there while the recovery environment is turned off. If it is gone, it may still be
# on one of the disk's recovery partitions; if not, it comes from Windows installation media for the same version: a
# USB drive or DVD, or an ISO file in someone's Downloads or Desktop folder (opened read-only and closed again).
# Returns its path, or $null.
function Get-WinreImage([int]$DiskNumber) {
    $Target = Join-Path $env:windir 'System32\Recovery\Winre.wim'
    if (Test-Path -LiteralPath $Target) { Write-HostTimestamp "Using the recovery environment image in $Target."; return $Target }
    $Build = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue).CurrentBuildNumber
    $Work = Join-Path $env:windir 'Temp\Windows-Fix-Up_winre'
    if (-not (Test-Path -LiteralPath (Join-Path $Work 'mount'))) { Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $Work -Force | Out-Null
    Write-HostTimestamp "The recovery environment image is not in $Target. Looking on the disk's recovery partitions..."
    $Found = Copy-WinreFromRecoveryPartition $DiskNumber $Work
    if (-not $Found) { Write-HostTimestamp "Not there either. Looking for Windows installation media for build $Build..." }
    $TryImage = {
        param([string]$Image)
        $ImageBuild = Get-ImageBuild $Image
        if (-not (Test-SameWindowsBuild $ImageBuild $Build)) { Write-HostTimestamp "Skipping $Image`: it is build $ImageBuild, not $Build."; return $null }
        Write-HostTimestamp "Taking the recovery environment image from $Image (build $ImageBuild)..."
        Export-WinreImage $Image $Work
    }
    # Drives: a Windows USB drive or DVD, or an ISO that is already open.
    foreach ($Volume in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and "$($_.DriveLetter)" -ne $WindowsDriveLetter.Trim(':') })) {
        foreach ($Name in 'install.wim', 'install.esd') {
            $Image = "$($Volume.DriveLetter):\sources\$Name"
            if (-not $Found -and (Test-Path -LiteralPath $Image)) { $Found = & $TryImage $Image }
        }
    }
    # ISO files in Downloads and on the desktop (Windows ISOs are several GB), newest first.
    if (-not $Found) {
        $Isos = @(Get-ChildItem -Path "$env:SystemDrive\Users\*\Downloads\*.iso", "$env:SystemDrive\Users\*\Desktop\*.iso" -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Length -gt 2GB } | Sort-Object LastWriteTime -Descending)
        foreach ($Iso in $Isos) {
            if ($Found) { break }
            $Opened = $null
            try {
                $Opened = Mount-DiskImage -ImagePath $Iso.FullName -Access ReadOnly -PassThru -ErrorAction Stop
                $Letter = (Get-Volume -DiskImage $Opened -ErrorAction Stop).DriveLetter
                foreach ($Name in 'install.wim', 'install.esd') {
                    $Image = "${Letter}:\sources\$Name"
                    if (-not $Found -and (Test-Path -LiteralPath $Image)) { $Found = & $TryImage $Image }
                }
            } catch {
                Write-HostTimestamp "Could not open $($Iso.FullName): $($_.Exception.Message)" -ForegroundColor Yellow
            } finally {
                if ($Opened) { Dismount-DiskImage -ImagePath $Iso.FullName -ErrorAction SilentlyContinue | Out-Null }
            }
        }
    }
    if ($Found) {
        Copy-Item -LiteralPath $Found -Destination $Target -Force -ErrorAction SilentlyContinue
        if (-not (Test-Path -LiteralPath $Target)) { $Found = $null }
    }
    if (-not (Test-Path -LiteralPath (Join-Path $Work 'mount\Windows'))) { Remove-Item -LiteralPath $Work -Recurse -Force -ErrorAction SilentlyContinue }
    if ($Found) { return $Target }
    return $null
}

# The recovery environment on a recovery partition of its own, at the end of the disk. Runs after the standard check
# above, which may have just turned it on (on the Windows drive when there is no recovery partition).
if ($RebuildRecoveryPartition) {
    Invoke-Task -Description 'Rebuilding the recovery partition...' -ScriptBlock {
        $Info = (& reagentc.exe /info 2>&1 | Out-String)
        if ($LASTEXITCODE -ne 0) { Add-Finding Warning "Could not read the recovery environment's status (exit code $LASTEXITCODE), so the recovery partition was not rebuilt."; return }
        try {
            $WindowsPartition = Get-Partition -DriveLetter $WindowsDriveLetter.Trim(':') -ErrorAction Stop
            $Disk = Get-Disk -Number $WindowsPartition.DiskNumber -ErrorAction Stop
        } catch { Add-Finding Warning "Could not read the Windows drive's disk ($($_.Exception.Message)), so the recovery partition was not rebuilt."; return }

        # Already on a recovery partition: nothing to do. Anywhere else (the Windows drive, or a partition that is gone):
        # turning it off puts its image back in System32\Recovery, ready to move.
        $WasOn = $false
        if ($Info -match 'GLOBALROOT\\device\\harddisk(\d+)\\partition(\d+)') {
            $Where = Get-Partition -DiskNumber ([int]$Matches[1]) -PartitionNumber ([int]$Matches[2]) -ErrorAction SilentlyContinue
            if ($Where -and ("$($Where.GptType)" -eq $RecoveryGptType -or [int]$Where.MbrType -eq 0x27)) {
                Add-Finding OK "The recovery environment already has a recovery partition of its own (disk $($Matches[1]), partition $($Matches[2])). Nothing was changed."
                return
            }
            Write-HostTimestamp 'The recovery environment is not on a recovery partition of its own. Turning it off to move it...'
            & reagentc.exe /disable 2>&1 | Out-Host
            $WasOn = $true
        }
        $TurnBackOn = { if ($WasOn) { Write-HostTimestamp 'Turning the recovery environment back on where it was...'; & reagentc.exe /enable 2>&1 | Out-Host } }

        $Image = Get-WinreImage $Disk.Number
        if (-not $Image) {
            & $TurnBackOn
            $Build = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue).CurrentBuildNumber
            Add-Finding Warning "The recovery partition was not rebuilt: the recovery environment's files are missing, and no Windows installation media for this version (build $Build) was found to take them from. Connect a Windows installation USB drive for this version, or download the Windows ISO file from microsoft.com/software-download into the Downloads folder, then run this option again."
            return
        }

        # 1 GB, or more for a large image: some updates of the recovery environment need room to spare on its partition.
        $Size = [int64][Math]::Max(1GB, [Math]::Ceiling(((Get-Item -LiteralPath $Image -Force).Length + 400MB) / 1MB) * 1MB)
        $Partitions = @(Get-Partition -DiskNumber $Disk.Number -ErrorAction SilentlyContinue)

        # The recovery partition may still be there, unused because the recovery environment was turned off or its
        # files were lost: turning it on puts it back there, when there is room. If it lands anywhere else (the Windows
        # drive), it is turned off again and a new partition is made.
        $Existing = @($Partitions | Where-Object { "$($_.GptType)" -eq $RecoveryGptType -or [int]$_.MbrType -eq 0x27 })
        if ($Existing) {
            Write-HostTimestamp "The disk has a recovery partition already (partition $(($Existing | ForEach-Object PartitionNumber) -join ', ')). Turning the recovery environment on to use it..."
            & reagentc.exe /enable 2>&1 | Out-Host
            $Now = (& reagentc.exe /info 2>&1 | Out-String)
            if ($Now -match 'GLOBALROOT\\device\\harddisk(\d+)\\partition(\d+)') {
                $NowDisk = [int]$Matches[1]; $NowPart = [int]$Matches[2]
                if ($NowDisk -eq [int]$Disk.Number -and @($Existing | ForEach-Object { [int]$_.PartitionNumber }) -contains $NowPart) {
                    Add-Finding Note "Turned the Windows Recovery Environment back on, on the existing recovery partition (disk $NowDisk, partition $NowPart). No partitions were changed."
                    return
                }
                Write-HostTimestamp 'It went onto the Windows drive instead (the recovery partition is probably too small). Turning it off again...'
                & reagentc.exe /disable 2>&1 | Out-Host
            }
            if (-not (Test-Path -LiteralPath (Join-Path $env:windir 'System32\Recovery\Winre.wim'))) {
                & $TurnBackOn
                Add-Finding Warning "The recovery environment could not be turned on with the existing recovery partition, and its image is no longer in System32\Recovery. $InPlaceUpgradeHint"
                return
            }
            $Image = Join-Path $env:windir 'System32\Recovery\Winre.wim'
        }
        $LastPart = @($Partitions | Sort-Object { [int64]$_.Offset })[-1]
        $LastVolume = [PSCustomObject]@{ FileSystem = ''; Free = [int64]0; SizeMin = [int64]$LastPart.Size }
        try {
            $Volume = Get-Volume -Partition $LastPart -ErrorAction Stop
            $LastVolume.FileSystem = "$($Volume.FileSystem)"
            $LastVolume.Free = [int64]$Volume.SizeRemaining
            $LastVolume.SizeMin = [int64](Get-PartitionSupportedSize -DiskNumber $Disk.Number -PartitionNumber $LastPart.PartitionNumber -ErrorAction Stop).SizeMin
        } catch { }
        $Plan = Get-RecoveryPartitionPlan $Disk $Partitions $Size $LastVolume
        if (-not $Plan.Ok) {
            & $TurnBackOn
            Add-Finding Warning "The recovery partition was not rebuilt, and nothing on the disk was changed: $($Plan.Reason)"
            return
        }
        Write-Host "  [detail] Disk $($Disk.Number) ($($Disk.PartitionStyle), $([Math]::Round($Disk.Size / 1GB, 1)) GB): new partition at offset $($Plan.Offset), $($Plan.Size) bytes$(if ($Plan.Shrink) { "; $($Plan.ShrinkName) shrinks from $($Plan.Shrink.Size) to $($Plan.ShrinkTo) bytes" })."

        $Made = New-RecoveryPartition $Disk $Plan
        if (-not $Made) {
            & $TurnBackOn
            Add-Finding Warning 'Could not create the recovery partition, so the disk was put back as it was. The details are in the log.'
            return
        }
        & reagentc.exe /enable 2>&1 | Out-Host
        $After = (& reagentc.exe /info 2>&1 | Out-String)
        $SizeText = "$([Math]::Round($Plan.Size / 1MB)) MB"
        $ShrinkText = if ($Plan.Shrink) { " ($($Plan.ShrinkName) gave $([Math]::Ceiling($Plan.ShrinkBy / 1MB)) MB for it)" } else { '' }
        if ($After -match 'GLOBALROOT\\device\\harddisk(\d+)\\partition(\d+)' -and [int]$Matches[1] -eq [int]$Disk.Number -and [int]$Matches[2] -eq [int]$Made.PartitionNumber) {
            Add-Finding Note "Created a $SizeText recovery partition at the end of disk $($Disk.Number)$ShrinkText and put the Windows Recovery Environment on it."
            $Older = @(Get-Partition -DiskNumber $Disk.Number -ErrorAction SilentlyContinue | Where-Object { $_.PartitionNumber -ne $Made.PartitionNumber -and ("$($_.GptType)" -eq $RecoveryGptType -or [int]$_.MbrType -eq 0x27) })
            foreach ($Old in $Older) { Add-Finding Note "An older recovery partition is still on the disk (partition $($Old.PartitionNumber), $([Math]::Round($Old.Size / 1MB)) MB). The recovery environment no longer uses it; it may belong to the computer maker's own recovery tools." }
        } elseif ($After -match 'GLOBALROOT\\device\\harddisk(\d+)\\partition(\d+)') {
            Add-Finding Warning "Created a $SizeText recovery partition at the end of disk $($Disk.Number)$ShrinkText, but Windows turned the recovery environment on somewhere else (disk $($Matches[1]), partition $($Matches[2])). It works there; the new partition is unused."
        } else {
            Write-HostTimestamp 'The recovery environment could not be turned on with the new partition. Putting the disk back as it was...' -ForegroundColor Yellow
            Undo-RecoveryPartition $Disk $Plan $Made
            & $TurnBackOn
            Add-Finding Warning "The recovery environment could not be turned on with a new recovery partition, so the partition was removed and the disk put back as it was. $InPlaceUpgradeHint"
        }
    }
}

# Antivirus: is something protecting the computer, and are its definitions current?
Invoke-Task -Description 'Checking Microsoft Defender and updating its definitions...' -ScriptBlock {
    # Security Center knows every antivirus; productState's middle byte has 0x10 set when it is switched on.
    $Products = @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue)
    $Active = @($Products | Where-Object { (($_.productState -shr 8) -band 0x10) -ne 0 })
    $Others = @($Active | Where-Object { $_.displayName -notmatch 'Defender' })
    foreach ($P in $Products) { Write-Host "- Antivirus: $($P.displayName) ($(if ($Active -contains $P) { 'on' } else { 'off' }))" }
    if ($Others.Count -gt 1) {
        Add-Finding Warning "More than one antivirus is switched on ($(($Others | ForEach-Object displayName) -join ', ')). They slow the computer down and can block each other: keep one and uninstall the rest."
    }
    if ($Others) {
        Write-HostTimestamp "Protected by $(($Others | ForEach-Object displayName) -join ', '). Microsoft Defender steps aside while it is installed."
        return
    }
    if (-not (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue)) {
        Add-Finding Warning 'No antivirus could be found. Turn on Microsoft Defender in Windows Security, or install another antivirus.'
        return
    }
    $Status = Get-MpComputerStatus -ErrorAction SilentlyContinue
    if (-not $Status -or -not $Status.AntivirusEnabled) {
        Add-Finding Problem 'No antivirus is protecting this computer: Microsoft Defender is off and no other antivirus is installed. Open Windows Security > Virus & threat protection to turn it on.'
        return
    }
    if (-not $Status.RealTimeProtectionEnabled) {
        Write-HostTimestamp 'Real-time protection is off. Turning it back on...' -ForegroundColor Yellow
        Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction SilentlyContinue
        if ((Get-MpComputerStatus -ErrorAction SilentlyContinue).RealTimeProtectionEnabled) {
            Add-Finding Note 'Turned Microsoft Defender real-time protection back on.'
        } else {
            Add-Finding Warning 'Microsoft Defender real-time protection is off and could not be turned on (a policy or another program may be keeping it off). Check Windows Security > Virus & threat protection.'
        }
    }
    $Before = $Status.AntivirusSignatureLastUpdated
    Write-HostTimestamp "Definitions from $($Before.ToString('g')). Updating..."
    Update-MpSignature -ErrorAction SilentlyContinue
    $After = (Get-MpComputerStatus -ErrorAction SilentlyContinue).AntivirusSignatureLastUpdated
    if ($After -and $After -gt (Get-Date).AddDays(-2)) {
        Write-HostTimestamp "Definitions are up to date ($($After.ToString('g')))."
    } else {
        Add-Finding Warning "Microsoft Defender's definitions could not be updated (last updated $($Before.ToString('d'))). Windows Update may be broken: switch on 'Reset Windows Update' and run again."
    }
}

# The page file: with none, programs crash and Windows can blue-screen when memory runs low.
Invoke-Task -Description 'Checking the page file...' -ScriptBlock {
    $System = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue
    $Settings = @(Get-CimInstance -ClassName Win32_PageFileSetting -ErrorAction SilentlyContinue)
    if ($System.AutomaticManagedPagefile) { Write-HostTimestamp 'Windows manages the page file size automatically.'; return }
    foreach ($S in $Settings) { Write-Host "- Page file: $($S.Name), $($S.InitialSize)-$($S.MaximumSize) MB" }
    if (-not $Settings) {
        Write-HostTimestamp 'There is no page file. Letting Windows manage it again...' -ForegroundColor Yellow
        try {
            Set-CimInstance -InputObject $System -Property @{ AutomaticManagedPagefile = $true } -ErrorAction Stop
            Add-Finding Note 'The page file was turned off, which makes programs crash when memory runs low. Windows manages it again from the next restart.'
        } catch {
            Add-Finding Warning "There is no page file, and it could not be turned back on ($($_.Exception.Message)). Set it in System > Advanced system settings > Performance > Advanced > Virtual memory."
        }
        return
    }
    $Small = @($Settings | Where-Object { $_.MaximumSize -gt 0 -and $_.MaximumSize -lt 2048 })
    if ($Small) {
        Add-Finding Note "The page file is limited to $(($Small | ForEach-Object { "$($_.MaximumSize) MB" }) -join ', '), which can make programs crash when memory runs low. Letting Windows manage it is safest: System > Advanced system settings > Performance > Advanced > Virtual memory."
    }
}

# Reset local Group Policy and its cache. The folders are renamed, not deleted, so the reset can be undone.
if ($ResetGroupPolicy) {
    Invoke-Task -Description 'Resetting local Group Policy and its cache...' -ScriptBlock {
        $Cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue
        if ($Cs -and $Cs.PartOfDomain) {
            # Domain policies are downloaded again by the refresh below, so the domain must be reachable;
            # otherwise the computer would run without its organization's policies until it is.
            & nltest.exe /dsgetdc:$($Cs.Domain) 2>&1 | Out-Null
            if ($LASTEXITCODE -ne 0) {
                Add-Finding Warning "Group Policy was not reset: this computer belongs to the domain $($Cs.Domain), which cannot be reached right now. Connect to the organization's network (or VPN) and run it again."
                return
            }
            Write-HostTimestamp "The domain $($Cs.Domain) can be reached; its policies will be downloaded again."
        }
        $Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
        $Folders = @("$env:windir\System32\GroupPolicy", "$env:windir\System32\GroupPolicyUsers", "$env:ProgramData\Microsoft\Group Policy\History")
        $Backups = @()
        foreach ($Folder in $Folders) {
            # Remove backups from earlier resets, then rename the current folder to a new backup.
            Get-ChildItem -LiteralPath (Split-Path $Folder) -Directory -Force -Filter "$(Split-Path $Folder -Leaf).old_*" -ErrorAction SilentlyContinue |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            if (-not (Test-Path -LiteralPath $Folder)) { Write-Host "- $Folder does not exist (nothing to reset)."; continue }
            $Backup = "$Folder.old_$Stamp"
            try {
                Rename-Item -LiteralPath $Folder -NewName (Split-Path $Backup -Leaf) -Force -ErrorAction Stop
                Write-Host "- Moved $Folder to $Backup"
                $Backups += $Backup
            } catch {
                # Something has a file open: copy it as the backup, then empty the folder.
                Write-HostTimestamp "Could not rename $Folder ($($_.Exception.Message)); copying it and clearing it instead." -ForegroundColor Yellow
                Copy-Item -LiteralPath $Folder -Destination $Backup -Recurse -Force -ErrorAction SilentlyContinue
                Get-ChildItem -LiteralPath $Folder -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                $Backups += $Backup
            }
        }

        # Apply the now-empty local policy (this also removes the settings it had applied) and download domain
        # policy again. Answer "no" if it asks to sign out or restart; the restart at the end covers that.
        Write-HostTimestamp 'Refreshing Group Policy (gpupdate /force)...'
        'n', 'n' | & gpupdate.exe /force /wait:300 2>&1 | ForEach-Object { if ("$_".Trim()) { Write-Host "$_" } }
        $GpExit = $LASTEXITCODE
        $Where = if ($Backups) { " Backup: $($Backups -join ', ')." } else { '' }
        if ($GpExit -eq 0) {
            Add-Finding Note "Reset local Group Policy and its cache.$Where Restart to finish applying the change."
        } else {
            Add-Finding Warning "Local Group Policy was reset, but refreshing policy reported a problem (gpupdate exit code $GpExit). It refreshes again on restart.$Where"
        }
    }
}

# A Windows Update server setting left behind (by a former employer, school or a "tweak" tool) makes this computer
# ask a server it can no longer reach, so updates never arrive.
Invoke-Task -Description 'Checking for a leftover Windows Update server setting...' -ScriptBlock {
    $PolicyKey = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
    $Policy = Get-ItemProperty -LiteralPath $PolicyKey -ErrorAction SilentlyContinue
    $UseServer = (Get-ItemProperty -LiteralPath "$PolicyKey\AU" -ErrorAction SilentlyContinue).UseWUServer
    if (-not $Policy -or -not $Policy.WUServer -or $UseServer -ne 1) {
        Write-HostTimestamp 'Windows Update gets updates straight from Microsoft.'
        return
    }
    Write-HostTimestamp "Windows Update is set to use the server $($Policy.WUServer)."
    if ((Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue).PartOfDomain) {
        Write-HostTimestamp 'This computer is managed by an organization, so the setting is left alone.'
        return
    }
    # Can the server still be reached?
    $Reachable = $false
    try {
        $Uri = [uri]$Policy.WUServer
        $Port = if ($Uri.IsDefaultPort -or $Uri.Port -le 0) { if ($Uri.Scheme -eq 'https') { 443 } else { 80 } } else { $Uri.Port }
        $Client = New-Object System.Net.Sockets.TcpClient
        try {
            $Attempt = $Client.BeginConnect($Uri.Host, $Port, $null, $null)
            if ($Attempt.AsyncWaitHandle.WaitOne(5000) -and $Client.Connected) { $Reachable = $true }
        } finally { $Client.Close() }
    } catch { }
    if ($Reachable) {
        Write-HostTimestamp 'The server can be reached, so the setting is left alone.'
        Add-Finding Note "Windows Update gets updates from the server $($Policy.WUServer) instead of Microsoft. If this is not your organization's computer, that may be why updates are missing."
        return
    }
    Write-HostTimestamp 'The server cannot be reached. Removing the leftover setting so Windows Update uses Microsoft again...' -ForegroundColor Yellow
    foreach ($Value in @('WUServer', 'WUStatusServer', 'UpdateServiceUrlAlternate', 'DoNotConnectToWindowsUpdateInternetLocations')) {
        Remove-ItemProperty -LiteralPath $PolicyKey -Name $Value -ErrorAction SilentlyContinue
    }
    Remove-ItemProperty -LiteralPath "$PolicyKey\AU" -Name UseWUServer -ErrorAction SilentlyContinue
    Restart-Service -Name wuauserv -Force -ErrorAction SilentlyContinue
    Add-Finding Note "Removed a leftover Windows Update server setting ($($Policy.WUServer)) that pointed to a server that no longer answers. Windows Update now gets updates from Microsoft."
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

# Proxy settings and the hosts file: leftovers from adware, "privacy" tweaks or an old job can block the internet,
# Windows Update or the Store. The hosts file is backed up first; the old proxy settings are written to the log.
# The Configuration Manager client (CcmExec, which Software Center talks to): the usual reasons it won't start or
# stops getting apps and updates, and some housekeeping. Nothing is uninstalled or reinstalled: when its data is
# damaged or it won't start, the client's own repair (ccmrepair.exe) is started, which runs on in the background.
if ($RepairConfigMgrClient) {
    Invoke-Task -Description 'Repairing the Configuration Manager client (Software Center)...' -ScriptBlock {
        $Service = Get-Service -Name CcmExec -ErrorAction SilentlyContinue
        if (-not $Service) { Write-HostTimestamp 'The Configuration Manager client is not installed on this computer. Skipped.'; return }
        $Ccm = Join-Path $env:windir 'CCM'
        $Logs = Join-Path $Ccm 'Logs'
        $StartRepair = {
            param([string]$Why)
            $Tool = Join-Path $Ccm 'ccmrepair.exe'
            if (-not (Test-Path -LiteralPath $Tool)) {
                Add-Finding Problem "The Configuration Manager client $Why, and its repair tool ($Tool) is missing. Ask your IT department to reinstall the client."
                return
            }
            Write-Host "Starting the client's own repair: $Tool"
            Start-Process -FilePath $Tool -WindowStyle Hidden
            Add-Finding Warning "The Configuration Manager client $Why, so its own repair was started. It runs in the background for 10 to 30 minutes; Software Center works again when it is done (progress: $Logs\ccmrepair.log and $env:windir\ccmsetup\Logs\ccmsetup.log)."
        }

        # 1. The services it needs: what it depends on (WMI and others), and BITS, which it downloads with.
        $Needed = @(@($Service.ServicesDependedOn | ForEach-Object { $_.Name }) + 'Winmgmt', 'BITS' | Select-Object -Unique)
        foreach ($Name in $Needed + 'CcmExec') {
            $S = Get-Service -Name $Name -ErrorAction SilentlyContinue
            if (-not $S) { continue }
            if ($S.StartType -eq 'Disabled') {
                $Type = if ($Name -in 'Winmgmt', 'CcmExec') { 'Automatic' } else { 'Manual' }
                Set-Service -Name $Name -StartupType $Type -ErrorAction SilentlyContinue
                $Why = if ($Name -eq 'CcmExec') { 'it is the Configuration Manager client itself' } else { 'the Configuration Manager client needs it' }
                Add-Finding Note "Turned the $($S.DisplayName) service back on ($Type): it was disabled, and $Why."
            }
            if ($Name -ne 'CcmExec' -and $S.Status -ne 'Running') { Start-Service -Name $Name -ErrorAction SilentlyContinue } # (CcmExec: after its data is checked)
        }

        # 2. Its data in WMI (root\ccm), which the client and Software Center read. Damaged (often after a WMI rebuild):
        # only the client's repair can put it back.
        try {
            $Client = Get-CimInstance -Namespace 'root\ccm' -ClassName SMS_Client -ErrorAction Stop
            [void](Get-CimClass -Namespace 'root\ccm\ClientSDK' -ClassName CCM_Application -ErrorAction Stop)
        } catch {
            Write-Host "Its WMI data could not be read: $($_.Exception.Message)"
            & $StartRepair 'could not read its own data in WMI'
            return
        }
        $Site = Get-CimInstance -Namespace 'root\ccm' -ClassName SMS_Authority -ErrorAction SilentlyContinue | Select-Object -First 1
        Write-Host "Client version $($Client.ClientVersion)$(if ($Site) { ", site $($Site.Name -replace '^SMS:', ''), management point $($Site.CurrentManagementPoint)" })"
        if (-not (Test-Path -LiteralPath (Join-Path $Ccm 'ClientUX\SCClient.exe'))) { Write-Host 'Software Center (ClientUX\SCClient.exe) is missing.' }
        # Running, for the housekeeping below (the cache is reached through the client itself).
        $WaitRunning = {
            $Clock = [Diagnostics.Stopwatch]::StartNew()
            while ((Get-Service -Name CcmExec).Status -ne 'Running' -and $Clock.Elapsed.TotalSeconds -lt 60) { Start-Sleep -Seconds 2 }
            return (Get-Service -Name CcmExec).Status -eq 'Running'
        }
        Start-Service -Name CcmExec -ErrorAction SilentlyContinue
        if (-not (& $WaitRunning)) { & $StartRepair "would not start (see $Logs\CcmExec.log)"; return }

        # 3. Housekeeping: its downloads that BITS gave up on (they hold up new ones) ...
        Invoke-WindowsPowerShell {
            $Failed = @(Get-BitsTransfer -AllUsers -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'CCMDTS Job*' -and "$($_.JobState)" -eq 'Error' })
            foreach ($Job in $Failed) { Write-Host "Removing a failed download: $($Job.DisplayName) ($($Job.FileList.Count) file(s))"; $Job | Remove-BitsTransfer -ErrorAction SilentlyContinue }
            Write-Host "Failed Configuration Manager downloads removed: $($Failed.Count)"
        }
        # ... and cached content no deployment has used for 30 days and none is using now (the client downloads it
        # again if it is needed).
        try {
            $Cache = (New-Object -ComObject UIResource.UIResourceMgr).GetCacheInfo()
            $Old = @($Cache.GetCacheElements() | Where-Object { $_.ReferenceCount -eq 0 -and $_.LastReferenceTime -lt (Get-Date).AddDays(-30) })
            $Freed = 0
            foreach ($Item in $Old) { try { $Cache.DeleteCacheElement($Item.CacheElementID); $Freed += [double]$Item.ContentSize } catch { } }
            Write-Host "Cache ($($Cache.Location)): removed $($Old.Count) item(s) unused for 30 days, about $([Math]::Round($Freed / 1KB)) MB."
        } catch { Write-Host "The client's cache could not be read: $($_.Exception.Message)" }

        # 4. A fresh start, then policy, apps and updates asked for now instead of at the next scheduled time.
        Restart-Service -Name CcmExec -Force -ErrorAction SilentlyContinue
        if (-not (& $WaitRunning)) { & $StartRepair "would not start again (see $Logs\CcmExec.log)"; return }
        Start-Sleep -Seconds 15 # (it answers WMI requests a little after it starts)
        $Asked = 0
        # Machine policy retrieval and evaluation, application deployment evaluation, software updates scan and
        # deployment evaluation.
        foreach ($Id in '021', '022', '121', '113', '108') {
            try { [void](Invoke-CimMethod -Namespace 'root\ccm' -ClassName SMS_Client -MethodName TriggerSchedule -Arguments @{ sScheduleID = "{00000000-0000-0000-0000-000000000$Id}" } -ErrorAction Stop); $Asked++ } catch { }
        }
        Write-Host "Asked the client for policy, apps and updates ($Asked of 5 requests accepted)."
        Add-Finding Note 'Repaired the Configuration Manager client and restarted it. Software Center may take a few minutes to show new apps and updates.'
    }
}

# Intune check-in: what stops the computer from checking in (often turned off by "debloat" tools), then a sync.
# Nothing is enrolled, removed or reset; what can't be fixed here (an expired certificate, missing check-in tasks) is
# reported for the IT department.
if ($RepairIntuneCheckIn) {
    Invoke-Task -Description 'Fixing what stops Intune from checking in...' -ScriptBlock {
        $Enrollments = @(Get-IntuneEnrollment)
        if (-not $Enrollments) { Write-HostTimestamp 'This computer is not enrolled in Intune. Skipped.'; return }
        foreach ($E in $Enrollments) { Write-Host "Intune enrollment $($E.Id)$(if ($E.Account) { " ($($E.Account))" })" }
        $Changed = New-Object System.Collections.Generic.List[string]

        # 1. Services: the one that passes on Intune's "sync now" requests, the enrollment service, the clock, and the
        # Intune Management Extension (apps and scripts) when it is installed.
        foreach ($Svc in @(@('dmwappushservice', 'Manual'), @('DmEnrollmentSvc', 'Manual'), @('W32Time', 'Manual'), @('IntuneManagementExtension', 'Automatic'))) {
            $S = Get-Service -Name $Svc[0] -ErrorAction SilentlyContinue
            if (-not $S) { continue }
            if ($S.StartType -eq 'Disabled') {
                Set-Service -Name $Svc[0] -StartupType $Svc[1] -ErrorAction SilentlyContinue
                $Changed.Add("turned the $($S.DisplayName) service back on")
            }
            if ($Svc[0] -ne 'IntuneManagementExtension' -and $S.Status -ne 'Running') { Start-Service -Name $Svc[0] -ErrorAction SilentlyContinue }
        }

        # 2. The clock: signing in to Intune fails when it is off by more than a few minutes.
        & w32tm.exe /resync /force 2>&1 | Out-Host

        # 3. Each enrollment's check-in tasks.
        foreach ($E in $Enrollments) {
            $Tasks = @(Get-ScheduledTask -TaskPath "\Microsoft\Windows\EnterpriseMgmt\$($E.Id)\" -ErrorAction SilentlyContinue)
            if (-not $Tasks) {
                Add-Finding Warning "The check-in tasks of the Intune enrollment $($E.Id) are missing, so it cannot check in on its own. Ask your IT department to enroll the computer again."
                continue
            }
            foreach ($Task in @($Tasks | Where-Object { "$($_.State)" -eq 'Disabled' })) {
                [void](Enable-ScheduledTask -InputObject $Task -ErrorAction SilentlyContinue)
                $Changed.Add("turned the check-in task '$($Task.TaskName)' back on")
            }
        }

        # 4. The computer's Intune certificate: once it has expired, check-in fails until the computer is enrolled again.
        $Cert = @(Get-ChildItem -LiteralPath 'Cert:\LocalMachine\My' -ErrorAction SilentlyContinue | Where-Object { $_.Issuer -match 'Microsoft Intune MDM Device CA' } | Sort-Object NotAfter -Descending)[0]
        if ($Cert) {
            Write-Host "Intune certificate valid until $($Cert.NotAfter.ToString('yyyy-MM-dd'))"
            if ($Cert.NotAfter -lt (Get-Date)) { Add-Finding Problem "The computer's Intune certificate expired on $($Cert.NotAfter.ToShortDateString()), so it can't check in. Ask your IT department to enroll the computer again." }
        } else { Write-Host 'No Intune certificate was found in the computer''s certificate store.' }

        # 5. A fresh start for the Intune Management Extension (it checks for apps and scripts when it starts), then a sync.
        if (Get-Service -Name IntuneManagementExtension -ErrorAction SilentlyContinue) { Restart-Service -Name IntuneManagementExtension -Force -ErrorAction SilentlyContinue }
        $Synced = $false
        foreach ($E in $Enrollments) {
            $Push = @(Get-ScheduledTask -TaskPath "\Microsoft\Windows\EnterpriseMgmt\$($E.Id)\" -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -eq 'PushLaunch' -or $_.TaskName -like 'Schedule to run OMADMClient by client*' })
            $Task = @($Push | Sort-Object { $_.TaskName -ne 'PushLaunch' })[0]
            if ($Task) { try { Start-ScheduledTask -InputObject $Task -ErrorAction Stop; $Synced = $true; Write-Host "Started $($Task.TaskName)" } catch { } }
        }
        if ($Changed.Count) { Add-Finding Note "Intune check-in: $($Changed -join '; ')." }
        if ($Synced) { Add-Finding Note 'Started an Intune sync. Apps and settings assigned to this computer may arrive in the next few minutes (Settings > Accounts > Access work or school > Info shows the last sync).' }
        else { Add-Finding Warning 'Could not start an Intune sync: start one from Settings > Accounts > Access work or school > Info > Sync.' }
    }
}

# Programs, scripts or shortcuts that don't open: their file associations put back the Windows way, only where they
# differ (see Get-FileAssociationProblem and Repair-FileAssociation). A healthy computer is not changed at all.
if ($RepairFileAssociations) {
    Invoke-Task -Description 'Checking how programs, scripts and shortcuts open (file associations)...' -ScriptBlock {
        # Every account that is signed in: an account's own settings are only loaded while it is.
        $Sids = @(Get-ChildItem -LiteralPath 'Registry::HKEY_USERS' -ErrorAction SilentlyContinue | ForEach-Object { $_.PSChildName } | Where-Object { $_ -match '^S-1-5-21-[\d-]+$' })
        $Problems = @(Get-FileAssociationProblem -UserSids $Sids)
        if (-not $Problems) { Write-HostTimestamp 'Programs, scripts and shortcuts open the Windows way. Nothing was changed.'; return }
        $Who = @{}
        foreach ($Sid in $Sids) { $Who[$Sid] = try { (New-Object System.Security.Principal.SecurityIdentifier $Sid).Translate([System.Security.Principal.NTAccount]).Value } catch { $Sid } }
        foreach ($P in $Problems) { Write-Host "- $($P.Type): $($P.Text)$(if ($P.Where -ne 'system') { " (account $($Who[$P.Where]))" })" }
        $Backup = Join-Path $env:ProgramData "Windows-Fix-Up\Backups\file-associations_$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss').reg"
        try { $Result = Repair-FileAssociation $Problems $Backup }
        catch { Add-Finding Warning "Did not change the file associations: the backup of the current settings could not be saved ($($_.Exception.Message))."; return }
        foreach ($Line in $Result.Failed) { Write-Host "- Not fixed: $Line" }
        $Types = (@($Problems | ForEach-Object { $_.Type } | Select-Object -Unique) -join ', ')
        $Undo = if (Test-Path -LiteralPath $Backup) { " The previous settings are saved in $Backup (open it to put them back)." } else { '' }
        $Left = @(Get-FileAssociationProblem -UserSids $Sids)
        if ($Result.Fixed -and -not $Left) { Add-Finding Note "Put back how these open: $Types ($($Result.Fixed) setting(s)).$Undo" }
        elseif ($Left) { Add-Finding Warning "Could not put back $($Left.Count) file association setting(s) for $((@($Left | ForEach-Object { $_.Type } | Select-Object -Unique)) -join ', '). An antivirus may be protecting them, or malware is still setting them: run a malware scan.$Undo" }
    }
}

if ($ResetProxyAndHosts) {
    Invoke-Task -Description 'Resetting proxy settings and the hosts file...' -ScriptBlock {
        & netsh.exe winhttp show proxy 2>&1 | Out-Host
        & netsh.exe winhttp reset proxy 2>&1 | Out-Host

        # The signed-in user's proxy (this window may run as a different administrator account).
        $Hive = 'HKCU:'
        $ShellUser = (Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue).UserName
        if ($ShellUser) {
            try {
                $Sid = (New-Object System.Security.Principal.NTAccount($ShellUser)).Translate([System.Security.Principal.SecurityIdentifier]).Value
                if (Test-Path -LiteralPath "Registry::HKEY_USERS\$Sid") { $Hive = "Registry::HKEY_USERS\$Sid" }
            } catch { }
        }
        $Key = "$Hive\Software\Microsoft\Windows\CurrentVersion\Internet Settings"
        $Old = Get-ItemProperty -LiteralPath $Key -ErrorAction SilentlyContinue
        if ($Old -and ($Old.ProxyEnable -eq 1 -or $Old.AutoConfigURL)) {
            Write-Host "Previous proxy for $(if ($ShellUser) { $ShellUser } else { 'this account' }): enabled=$($Old.ProxyEnable) server=$($Old.ProxyServer) setup script=$($Old.AutoConfigURL)"
            Set-ItemProperty -LiteralPath $Key -Name ProxyEnable -Value 0 -ErrorAction SilentlyContinue
            Remove-ItemProperty -LiteralPath $Key -Name AutoConfigURL -ErrorAction SilentlyContinue
            Add-Finding Note "Turned off the proxy settings$(if ($Old.ProxyServer) { " ($($Old.ProxyServer))" })$(if ($Old.AutoConfigURL) { " and the setup script ($($Old.AutoConfigURL))" }). If a work or school network needs them, set them again in Settings > Network & internet > Proxy."
        } else {
            Write-HostTimestamp 'No proxy was set for the signed-in user.'
        }

        $Hosts = "$env:windir\System32\drivers\etc\hosts"
        $Custom = @(Get-Content -LiteralPath $Hosts -ErrorAction SilentlyContinue | Where-Object { $_ -match '^\s*[^#\s]' })
        if ($Custom) {
            $Backup = "$Hosts.bak-$(Get-Date -Format 'yyyy-MM-dd_HH-mm-ss')"
            try {
                Copy-Item -LiteralPath $Hosts -Destination $Backup -Force -ErrorAction Stop
                (Get-Item -LiteralPath $Hosts -Force).Attributes = 'Normal'
                $Default = @(
                    '# Hosts file reset to the Windows default by Windows Fix-Up.'
                    "# The previous file was saved as $Backup"
                    '#'
                    '# localhost name resolution is handled within DNS itself.'
                    '#	127.0.0.1       localhost'
                    '#	::1             localhost'
                ) -join "`r`n"
                [IO.File]::WriteAllText($Hosts, $Default + "`r`n", (New-Object Text.ASCIIEncoding))
                foreach ($Line in $Custom) { Write-Host "- Removed from hosts: $(($Line -replace '\s+', ' ').Trim())" }
                Add-Finding Note "Reset the hosts file: removed $($Custom.Count) custom entr$(if ($Custom.Count -eq 1) { 'y' } else { 'ies' }). The old file is saved as $Backup."
            } catch {
                Add-Finding Warning "Could not reset the hosts file ($($_.Exception.Message)). An antivirus may be protecting it."
            }
        } else {
            Write-HostTimestamp 'The hosts file has no custom entries.'
        }
        & ipconfig.exe /flushdns 2>&1 | Out-Null
    }
}

# Windows to run the System File Checker utility - Part 1
Invoke-Task -Description 'Scanning and repairing system files with SFC...' -ScriptBlock {
    $SfcStart = (Get-Date).AddSeconds(-5)
    sfc.exe /scannow
    $script:SfcFirstOutcome = Get-SfcOutcome -Since $SfcStart
    Write-HostTimestamp "SFC result: $script:SfcFirstOutcome"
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
        Write-HostTimestamp "DISM error: $($_.Exception.Message). This is often harmless: the next steps repair the image." -ForegroundColor Yellow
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
        Write-HostTimestamp "DISM error: $($_.Exception.Message). This is often harmless: the next steps repair the image." -ForegroundColor Yellow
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
        Write-HostTimestamp "DISM error: $($_.Exception.Message). This is often harmless: the next steps repair the image." -ForegroundColor Yellow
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
        $script:DismFailed = $true
        Add-Finding Problem "DISM could not repair the Windows system image ($($_.Exception.Message)). $InPlaceUpgradeHint"
    }
    if (-not $script:DismFailed) { Add-Finding OK 'The Windows system image is healthy (DISM).' }
}

# Windows to run the System File Checker utility - Part 2
Invoke-Task -Description 'Running SFC again to fix any remaining issues...' -ScriptBlock {
    $SfcStart = (Get-Date).AddSeconds(-5)
    sfc.exe /scannow
    $Outcome = Get-SfcOutcome -Since $SfcStart
    Write-HostTimestamp "SFC result: $Outcome"
    switch ($Outcome) {
        'Unrepaired' {
            if (-not $script:DismFailed) { Add-Finding Problem "Some Windows system files are damaged and could not be repaired (SFC). $InPlaceUpgradeHint" }
        }
        'Clean' {
            if ($script:SfcFirstOutcome -in @('Repaired', 'Unrepaired')) { Add-Finding Note 'Damaged Windows system files were found and repaired (SFC).' }
            else { Add-Finding OK 'Windows system files are intact (SFC).' }
        }
        'Repaired' { Add-Finding Note 'Damaged Windows system files were found and repaired (SFC).' }
        default { Write-HostTimestamp 'Could not read the SFC result from the CBS log.' -ForegroundColor Yellow }
    }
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
                Write-HostTimestamp "$($Service.DisplayName) did not stop within 60 seconds; continuing." -ForegroundColor Yellow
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
                Write-HostTimestamp "$Folder is in use; clearing its contents instead." -ForegroundColor Yellow
                Get-ChildItem -LiteralPath $Folder -Force -ErrorAction SilentlyContinue |
                    ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
            }
        }

        Write-HostTimestamp 'Starting the Windows Update services again...'
        foreach ($Name in $WuServices.Keys) {
            $Service = Get-Service -Name $Name -ErrorAction SilentlyContinue
            if (-not $Service) { continue }
            if ($Service.StartType -eq 'Disabled') {
                Write-HostTimestamp "$($Service.DisplayName) was disabled; setting it to $($WuServices[$Name])." -ForegroundColor Yellow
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
            Add-Finding Problem "Windows Update is not working on this computer (the update agent will not start). Run again with 'Reset Windows Update' switched on."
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
                        Add-Finding Warning "Windows Update could not check for updates (error $Code). Run again with 'Reset Windows Update' switched on, or try Settings > Windows Update."
                    }
                }
            }
            if (-not $SearchResult) { break }

            $ToInstall = @()
            for ($i = 0; $i -lt $SearchResult.Updates.Count; $i++) {
                $Update = $SearchResult.Updates.Item($i)
                if ($Failed.ContainsKey($Update.Identity.UpdateID)) { continue }
                if ($Update.InstallationBehavior.CanRequestUserInput) {
                    Write-HostTimestamp "Skipping (needs someone at the screen): $($Update.Title)" -ForegroundColor Yellow
                    continue
                }
                $ToInstall += $Update
            }
            if ($ToInstall.Count -eq 0) {
                if ($Pass -eq 1) {
                    Write-HostTimestamp 'No updates available. Windows is up to date.' -ForegroundColor Green
                    Add-Finding OK 'Windows is up to date.'
                }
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
                    Write-HostTimestamp "$($ResultNames[[int]$Outcome.ResultCode]): $Title" -ForegroundColor Green
                } catch {
                    $FailedCount++
                    $Failed[$Update.Identity.UpdateID] = $true
                    $Why = if ($_.Exception -is [System.Runtime.InteropServices.COMException]) { Format-HResult $_.Exception.HResult } else { $_.Exception.Message }
                    Write-HostTimestamp "Failed: $Title - $Why" -ForegroundColor Red
                }
            }
            # After a restart Windows may offer more; searching again now would only find the same pending ones.
            if ($RebootNeeded) { break }
        }

        if ($InstalledCount -or $FailedCount) {
            $Color = if ($FailedCount) { 'Yellow' } else { 'Green' }
            Write-HostTimestamp "Windows Update: $InstalledCount installed, $FailedCount failed." -ForegroundColor $Color
            if ($InstalledCount) { Add-Finding Note "Installed $InstalledCount Windows update(s)." }
            if ($FailedCount) {
                $Tip = if ($ResetWindowsUpdate) { 'Restart and run Windows Fix-Up again.' } else { "Restart, then run again with 'Reset Windows Update' switched on." }
                Add-Finding Warning "$FailedCount Windows update(s) failed to install. $Tip"
            }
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

# Manufacturer services: last of the steps that install things, because re-registering the built-in apps, Windows
# Update (drivers) and Winget can reinstall them or switch them back on.
# Which computer maker a service comes from: its display name, or the company that made its program file.
$BrandPatterns = [ordered]@{
    HP     = @{ Name = '\bHP\b|Hewlett'; Company = '^(HP Inc|Hewlett)' }
    Dell   = @{ Name = '\bDell\b|SupportAssist'; Company = '^Dell\b' }
    ASUS   = @{ Name = '\bASUS|Armoury'; Company = '^ASUS' }
    Lenovo = @{ Name = '\bLenovo\b'; Company = '^Lenovo\b' }
    Acer   = @{ Name = '\bAcer\b'; Company = '^Acer\b' }
}
# What a manufacturer service does, by its name and display name. Keep: it runs hardware (keys, sound, battery and
# charging, fans, docks, displays, wireless, printing...), and turning it off breaks that. Extra: telemetry, support
# and diagnostic agents and app-delivery helpers, which only run in the background. Keep wins over Extra, and a
# service that is neither is left alone: only what is known to be an extra is disabled.
$BrandKeepPattern = 'hot ?key|function key|\bfn\b|keyboard|mouse|peripheral|audio|sound|speaker|micro?phone|battery|charg|power|thermal|\bfan\b|cooling|touch ?pad|track ?pad|\bpen\b|stylus|display|monitor|dock|thunderbolt|\busb\b|wireless|wi-?fi|wlan|wwan|radio|bluetooth|camera|webcam|fingerprint|biometric|print|scan|smart ?card|firmware|sensor|driver|system interface|system control|optimization|drive ?guard|accelerometer|security'
$BrandExtraPattern = 'analytic|analysis|telemetry|data ?vault|collector|customer experience|usage|supportassist|support assist|tech ?hub|digital delivery|diagnos|system ?info|app ?helper|software manager|jump ?start|touchpoint|remediation|update ?check|link ?near|link ?remote|recommend|promot|offer'

# Classifies one service: Brand ('' when it is not a computer maker's), and Action (Disable or Keep) with Why.
function Get-BrandServiceVerdict([string]$Name, [string]$DisplayName, [string]$Company) {
    $Brand = ''
    foreach ($Key in $BrandPatterns.Keys) {
        if ("$Name $DisplayName" -match $BrandPatterns[$Key].Name -or $Company -match $BrandPatterns[$Key].Company) { $Brand = $Key; break }
    }
    if (-not $Brand) { return [PSCustomObject]@{ Brand = ''; Action = 'Keep'; Why = '' } }
    $Text = "$Name $DisplayName" -creplace '([a-z])([A-Z])', '$1 $2'
    if ($Text -match $BrandKeepPattern) { return [PSCustomObject]@{ Brand = $Brand; Action = 'Keep'; Why = "runs hardware ($($Matches[0].ToLower()))" } }
    if ($Text -match $BrandExtraPattern) { return [PSCustomObject]@{ Brand = $Brand; Action = 'Disable'; Why = "background extra ($($Matches[0].ToLower()))" } }
    return [PSCustomObject]@{ Brand = $Brand; Action = 'Keep'; Why = 'not a known background extra' }
}

# The program file a service runs (from its command line), or ''.
function Get-ServiceProgram([string]$PathName) {
    if ($PathName -match '^\s*"([^"]+)"') { return $Matches[1] }
    if ($PathName -match '^\s*(.+?\.exe)\b') { return $Matches[1] }
    return ''
}

if ($DisableBrandBloat) {
    Invoke-Task -Description 'Disabling background services by common computer brands...' -ScriptBlock {
        $Disabled = @()
        foreach ($Service in @(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Sort-Object DisplayName)) {
            $Program = Get-ServiceProgram "$($Service.PathName)"
            $Company = if ($Program -and (Test-Path -LiteralPath $Program)) { "$((Get-Item -LiteralPath $Program -Force -ErrorAction SilentlyContinue).VersionInfo.CompanyName)".Trim() } else { '' }
            $Verdict = Get-BrandServiceVerdict "$($Service.Name)" "$($Service.DisplayName)" $Company
            if (-not $Verdict.Brand) { continue }
            $Start = "$($Service.StartMode)"
            if ($Start -eq 'Disabled') { Write-Host "- $($Service.DisplayName) ($($Service.Name)): already disabled"; continue }
            if ($Verdict.Action -ne 'Disable') { Write-Host "- $($Service.DisplayName) ($($Service.Name)): left on, $($Verdict.Why)"; continue }
            Write-Host "- $($Service.DisplayName) ($($Service.Name)): disabling, $($Verdict.Why); startup was $Start"
            Stop-Service -Name $Service.Name -Force -ErrorAction SilentlyContinue
            Set-Service -Name $Service.Name -StartupType Disabled -ErrorAction SilentlyContinue
            if ((Get-CimInstance Win32_Service -Filter "Name='$($Service.Name)'" -ErrorAction SilentlyContinue).StartMode -eq 'Disabled') {
                $Disabled += "$($Service.DisplayName) (was $(if ($Start -eq 'Auto') { 'Automatic' } else { $Start }))"
            } else {
                Write-HostTimestamp "Could not disable $($Service.DisplayName)." -ForegroundColor Yellow
            }
        }
        if ($Disabled) {
            Add-Finding Note "Disabled $($Disabled.Count) manufacturer background service(s): $($Disabled -join '; '). Services that run the keys, sound, battery and other hardware were left on. To turn one back on, open Services, double-click it and set its Startup type back."
        } else {
            Write-HostTimestamp 'No manufacturer background extras to disable.'
        }
    }
}

# .NET Framework: compile the native images that .NET updates queue up. Until that is done, .NET programs start
# slowly and the "Native Image Generator" keeps using the processor in the background.
Invoke-Task -Description 'Finishing .NET Framework optimization...' -ScriptBlock {
    $Ran = 0
    foreach ($Folder in 'Framework\v4.0.30319', 'Framework64\v4.0.30319', 'Framework\v2.0.50727', 'Framework64\v2.0.50727') {
        $Ngen = Join-Path "$env:windir\Microsoft.NET" "$Folder\ngen.exe"
        if (-not (Test-Path -LiteralPath $Ngen)) { continue }
        Write-HostTimestamp "Running $Folder\ngen.exe executeQueuedItems..."
        # Its output lists every assembly; keep the full list in the log only.
        $Output = @(& $Ngen executeQueuedItems /nologo 2>&1 | ForEach-Object { "$_" })
        $Output | ForEach-Object { Write-Host "  [detail] $_" }
        Write-HostTimestamp "Done (exit code $LASTEXITCODE, $($Output.Count) line(s) of output)."
        $Ran++
    }
    if (-not $Ran) { Write-HostTimestamp '.NET Framework was not found. Skipping.' }
}

# Disable Hibernation and Fast Boot
if ($DisableHibernation) {
    Invoke-Task -Description 'Disabling hibernation and fast boot...' -ScriptBlock {
        powercfg.exe /hibernate off
    }
}

# Bring back Windows' own power plans: fixes missing plans and broken sleep or screen settings.
if ($RestorePowerPlans) {
    Invoke-Task -Description 'Restoring the default power plans...' -ScriptBlock {
        & powercfg.exe /list 2>&1 | Out-Host
        & powercfg.exe -restoredefaultschemes 2>&1 | Out-Host
        if ($LASTEXITCODE -eq 0) { Add-Finding Note 'Restored the default power plans. Custom plans, and plans added by the computer maker, were removed.' }
        else { Add-Finding Warning "Could not restore the default power plans (exit code $LASTEXITCODE)." }
    }
}

# Disk check (CHKDSK) at the next restart: when chosen, or when Windows has recorded signs that the file system
# on the Windows drive is damaged. Reading these signs is instant and changes nothing.
Invoke-Task -Description 'Checking whether the Windows drive needs a disk check (CHKDSK)...' -ScriptBlock {
    $Letter = $WindowsDriveLetter.Trim(':')
    $Reasons = @()
    $BadBlocks = $false

    # 1. The "dirty" flag: set by Windows when it finds damage it could not repair while running.
    $Dirty = (& fsutil.exe dirty query $WindowsDriveLetter 2>&1 | Out-String).Trim()
    Write-Host "fsutil dirty query: $Dirty"
    if ($Dirty -match 'is dirty' -and $Dirty -notmatch 'not dirty') { $Reasons += 'Windows has marked the drive as needing repair (dirty)' }

    # 2. NTFS self-healing: any state other than 0 means it found problems.
    $Repair = (& fsutil.exe repair state $WindowsDriveLetter 2>&1 | Out-String).Trim()
    Write-Host "fsutil repair state: $Repair"
    if ($Repair -match '0x([0-9a-fA-F]+)' -and [Convert]::ToInt64($Matches[1], 16) -ne 0) { $Reasons += "NTFS self-healing has found problems (state 0x$($Matches[1]))" }

    # 3. The System event log, last 30 days: file system corruption on this drive, NTFS asking for an offline
    #    check, and bad blocks on the disk Windows is on.
    $VolumeId = try { (Get-Volume -DriveLetter $Letter -ErrorAction Stop).Path.TrimEnd('\') } catch { $null }
    $DiskNumber = try { (Get-Partition -DriveLetter $Letter -ErrorAction Stop).DiskNumber } catch { $null }
    $Since = (Get-Date).AddDays(-30)
    $OnThisVolume = { param($Message) $Message -match "(^|[^A-Za-z])$Letter\:" -or ($VolumeId -and $Message.Contains($VolumeId)) }
    foreach ($Provider in 'Ntfs', 'Microsoft-Windows-Ntfs') {
        try {
            Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = $Provider; Id = 55, 98; StartTime = $Since } -ErrorAction Stop | ForEach-Object {
                $Message = ($_.Message -replace '\s+', ' ').Trim()
                if ($_.Id -eq 98 -and $Message -match 'is healthy|No action is needed') { return }
                if (-not (& $OnThisVolume $Message)) { return }
                Write-Host "Event $($_.Id) ($($_.TimeCreated)): $Message"
                $Reasons += "the event log reports file system damage on $(Get-Date $_.TimeCreated -Format 'yyyy-MM-dd') (NTFS event $($_.Id))"
            }
        } catch { }
    }
    if ($null -ne $DiskNumber) {
        try {
            $Bad = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'disk'; Id = 7; StartTime = $Since } -ErrorAction Stop |
                Where-Object { $_.Message -match "\\Harddisk$DiskNumber\\" })
            if ($Bad) {
                Write-Host "Disk event 7 (bad block) on Harddisk$DiskNumber`: $($Bad.Count) time(s), last $($Bad[0].TimeCreated)"
                $Reasons += "the disk reported bad blocks $($Bad.Count) time(s) (last $(Get-Date $Bad[0].TimeCreated -Format 'yyyy-MM-dd'))"
                $BadBlocks = $true
            }
        } catch { }
    }
    $Reasons = @($Reasons | Select-Object -Unique)

    if (-not $ScheduleDiskCheck -and -not $Reasons) {
        Write-HostTimestamp "No signs of file system damage on $WindowsDriveLetter. No disk check needed."
        return
    }
    if ($Reasons) { Write-HostTimestamp "Signs of damage on $WindowsDriveLetter`: $($Reasons -join '; ')." -ForegroundColor Yellow }

    # Schedule it: a file system check on an SSD; on a hard drive (or when the disk reported bad blocks) also
    # a scan for bad sectors.
    $IsSsd = $false
    try {
        $PhysicalDisk = Get-Partition -DriveLetter $Letter -ErrorAction Stop | Get-Disk -ErrorAction Stop | Get-PhysicalDisk -ErrorAction Stop
        $IsSsd = 'SSD' -in $PhysicalDisk.MediaType
    } catch {
        Write-HostTimestamp "Could not determine media type. Defaulting to full scan." -ForegroundColor Yellow
    }
    if ($IsSsd -and -not $BadBlocks) {
        Write-HostTimestamp "SSD detected. Scheduling file system check only (/F)..."
        'y' | CHKDSK.exe $WindowsDriveLetter /F /X
    } else {
        Write-HostTimestamp "Scheduling a file system check with a bad-sector scan (/F /R)..."
        'y' | CHKDSK.exe $WindowsDriveLetter /F /R /X
    }
    if ($Reasons) {
        Add-Finding Warning "The Windows drive shows signs of damage ($($Reasons -join '; ')). A disk check (CHKDSK) will run during the next restart to repair it. Let it finish: on a hard drive it can take an hour or more."
    } else {
        Add-Finding Note 'A disk check (CHKDSK) will run during the next restart. Let it finish: on a hard drive it can take an hour or more.'
    }
    $script:DiskCheckScheduled = $true
}
# Windows Memory Diagnostic at the next restart: the way to tell whether blue screens come from faulty memory.
if ($ScheduleMemoryTest) {
    Invoke-Task -Description 'Scheduling a memory test for the next restart...' -ScriptBlock {
        # The same as mdsched.exe's "check for problems the next time I start my computer": boot into it once.
        & bcdedit.exe /bootsequence '{memdiag}' 2>&1 | Out-Host
        if ($LASTEXITCODE -eq 0) {
            $Bytes = Get-InstalledMemory
            $Time = Get-MemoryTestTime $Bytes
            $Long = if ($Time) { "With $([Math]::Round($Bytes / 1GB)) GB of memory it takes $Time" } else { 'It takes longer the more memory the computer has' }
            Add-Finding Note "A memory test will run at the next restart. $Long; let it finish. Nobody needs to be there: it restarts into Windows by itself (pressing Esc while it runs cancels it). The result appears after signing in, and in System details under ""Crashes and stability""."
        } else {
            Add-Finding Warning "Could not schedule the memory test (exit code $LASTEXITCODE). Run it yourself: search the Start menu for Windows Memory Diagnostic."
        }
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

# Rebuild the Windows Search index the way Windows itself does: with SetupCompletedSuccessfully set to 0, the
# Search service removes its old index and creates a new one when it starts. (Deleting Windows.db while the
# service was stopped made its next start fail with 0x80040D06, which Windows records as a crash.)
Invoke-Task -Description 'Rebuilding the Windows Search index...' -ScriptBlock {
    $Service = Get-Service -Name WSearch -ErrorAction SilentlyContinue
    if (-not $Service) { Write-HostTimestamp 'Windows Search is not installed. Skipping.'; return }
    try {
        Write-HostTimestamp 'Stopping Windows Search...'
        Stop-Service -Name WSearch -Force -ErrorAction Stop
        $Service.WaitForStatus('Stopped', [TimeSpan]::FromSeconds(60))
        Set-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows Search' -Name SetupCompletedSuccessfully -Value 0 -Type DWord -ErrorAction Stop
        if ("$($Service.StartType)" -eq 'Disabled') {
            # Windows' normal setting for it: Automatic (Delayed Start).
            & sc.exe config WSearch start= delayed-auto | Out-Null
            Add-Finding Note 'Turned Windows Search back on (it was disabled), so searching from the Start menu and File Explorer works properly.'
        }
        Write-HostTimestamp 'Starting Windows Search. It removes the old index and builds a new one...'
        Start-Service -Name WSearch -ErrorAction Stop
        $Service.WaitForStatus('Running', [TimeSpan]::FromSeconds(60))
        Write-HostTimestamp 'Windows Search is building the new index in the background (this can take a few hours).'
    }
    catch {
        Write-HostTimestamp "Could not rebuild the Windows Search index: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}
# Blue screens, sudden power losses and devices with driver problems: things worth knowing about that SFC and DISM do not fix.
Invoke-Task -Description 'Looking for recent crashes and device problems...' -ScriptBlock {
    # Let Windows find devices whose drivers did not load and try them again.
    if (Get-Command pnputil.exe -ErrorAction SilentlyContinue) {
        & pnputil.exe /scan-devices 2>&1 | Out-Null
    }
    $Since = (Get-Date).AddDays(-30)

    # Blue screens ("The computer has rebooted from a bugcheck. The bugcheck was: 0x...")
    $Bugchecks = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WER-SystemErrorReporting'; Id = 1001; StartTime = $Since } -ErrorAction SilentlyContinue)
    if ($Bugchecks) {
        $Codes = @($Bugchecks | ForEach-Object { if ($_.Message -match 'bugcheck was:\s*(0x[0-9a-fA-F]+)') { $Matches[1] } } | Select-Object -Unique)
        $CodeText = if ($Codes) { " (stop code $($Codes -join ', '))" } else { '' }
        Add-Finding Warning "Windows crashed with a blue screen $($Bugchecks.Count) time(s) in the last 30 days$CodeText. If it keeps happening, update the drivers from the computer maker's website; search the stop code to see what it usually means.$(if (-not $ScheduleMemoryTest) { " To rule out faulty memory, run again with 'Test the memory at the next restart' switched on." })"
    }

    # Restarts without a clean shutdown (power loss, freezes, holding the power button)
    $PowerLosses = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $Since } -ErrorAction SilentlyContinue)
    if ($PowerLosses.Count -ge 3) {
        Add-Finding Warning "Windows shut down unexpectedly $($PowerLosses.Count) times in the last 30 days (power loss, a freeze, or the power button held down). Frequent ones can point to overheating, a failing power supply or battery, or a driver problem."
    }

    # Devices with a problem (22 = disabled on purpose, 45 = not plugged in: both are fine)
    $BadDevices = @(Get-CimInstance -ClassName Win32_PnPEntity -ErrorAction SilentlyContinue |
        Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -notin @(22, 45) })
    foreach ($Device in $BadDevices) {
        Write-Host "- Device problem (code $($Device.ConfigManagerErrorCode)): $($Device.Name)"
    }
    if ($BadDevices) {
        $Names = @($BadDevices | ForEach-Object { if ($_.Name) { $_.Name } else { $_.PNPDeviceID } } | Select-Object -Unique -First 5)
        $More = if ($BadDevices.Count -gt $Names.Count) { " and $($BadDevices.Count - $Names.Count) more" } else { '' }
        Add-Finding Warning "$($BadDevices.Count) device(s) have a driver problem: $($Names -join '; ')$More. Install the drivers from the computer maker's website, or check Device Manager."
    }

    if (-not $Bugchecks -and $PowerLosses.Count -lt 3 -and -not $BadDevices) {
        Add-Finding OK 'No recent crashes or device problems found.'
    }
}

# A Microsoft Defender quick scan (5 to 15 minutes): the places malware usually hides.
if ($RunDefenderScan) {
    Invoke-Task -Description 'Running a Microsoft Defender quick scan...' -ScriptBlock {
        $Status = if (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) { Get-MpComputerStatus -ErrorAction SilentlyContinue }
        if (-not $Status -or -not $Status.AntivirusEnabled) {
            Add-Finding Note 'Skipped the quick scan: Microsoft Defender is not the active antivirus. Run a scan from the antivirus that is installed.'
            return
        }
        $Started = Get-Date
        Start-MpScan -ScanType QuickScan -ErrorAction SilentlyContinue
        $Found = @(Get-MpThreatDetection -ErrorAction SilentlyContinue | Where-Object { $_.InitialDetectionTime -ge $Started.AddMinutes(-1) })
        if ($Found) {
            $Names = @($Found | ForEach-Object { (Get-MpThreat -ThreatID $_.ThreatID -ErrorAction SilentlyContinue).ThreatName } | Where-Object { $_ } | Select-Object -Unique)
            Add-Finding Warning "The quick scan found $($Found.Count) threat(s)$(if ($Names) { ': ' + ($Names -join ', ') }). Open Windows Security > Virus & threat protection > Protection history to see what was done, and consider a full scan."
        } else {
            Add-Finding OK 'The Microsoft Defender quick scan found no threats.'
        }
    }
}

# --- Browsers: cache, and history and autofill ---
# For every account on this computer. Chromium-based browsers (Edge, Chrome, Brave, Vivaldi, Opera) keep each profile
# in a folder of its own with a Preferences file; Firefox keeps profiles in Profiles\<name>, with the cache in the
# matching folder under AppData\Local (Opera too). Bookmarks, passwords, payment cards, cookies (sign-ins), open tabs,
# extensions and settings are not touched.
function Get-BrowserProfiles {
    $Chromium = [ordered]@{
        'Edge' = 'Microsoft\Edge\User Data'; 'Edge Beta' = 'Microsoft\Edge Beta\User Data'; 'Edge Dev' = 'Microsoft\Edge Dev\User Data'
        'Chrome' = 'Google\Chrome\User Data'; 'Brave' = 'BraveSoftware\Brave-Browser\User Data'; 'Vivaldi' = 'Vivaldi\User Data'; 'Chromium' = 'Chromium\User Data'
    }
    $Root = Split-Path $env:PUBLIC
    foreach ($Account in @(Get-ChildItem -LiteralPath $Root -Directory -Force -ErrorAction SilentlyContinue | Where-Object { @('Public', 'Default', 'Default User', 'All Users') -notcontains $_.Name })) {
        $Local = Join-Path $Account.FullName 'AppData\Local'
        $Roaming = Join-Path $Account.FullName 'AppData\Roaming'
        foreach ($Browser in $Chromium.Keys) {
            $Data = Join-Path $Local $Chromium[$Browser]
            foreach ($Dir in @(Get-ChildItem -LiteralPath $Data -Directory -Force -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'Preferences') })) {
                [PSCustomObject]@{ Browser = $Browser; Kind = 'Chromium'; Account = $Account.Name; Profile = $Dir.FullName; Cache = $Dir.FullName; Shared = $Data }
            }
        }
        # Opera: the profile under AppData\Roaming (newer versions in a Default folder inside it), its cache under Local.
        foreach ($Opera in @{ Name = 'Opera'; Folder = 'Opera Software\Opera Stable' }, @{ Name = 'Opera GX'; Folder = 'Opera Software\Opera GX Stable' }) {
            foreach ($Sub in '', 'Default') {
                $Dir = Join-Path (Join-Path $Roaming $Opera.Folder) $Sub
                if (Test-Path -LiteralPath (Join-Path $Dir 'Preferences')) {
                    [PSCustomObject]@{ Browser = $Opera.Name; Kind = 'Chromium'; Account = $Account.Name; Profile = $Dir; Cache = (Join-Path (Join-Path $Local $Opera.Folder) $Sub); Shared = $null }
                }
            }
        }
        foreach ($Dir in @(Get-ChildItem -LiteralPath (Join-Path $Roaming 'Mozilla\Firefox\Profiles') -Directory -Force -ErrorAction SilentlyContinue)) {
            [PSCustomObject]@{ Browser = 'Firefox'; Kind = 'Firefox'; Account = $Account.Name; Profile = $Dir.FullName; Cache = (Join-Path $Local "Mozilla\Firefox\Profiles\$($Dir.Name)"); Shared = $null }
        }
    }
}

# Deletes a file or folder and returns how many bytes went (0 if it was not there); what is in use stays.
function Remove-BrowserItem([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return [double]0 }
    $Size = {
        param($P)
        $Item = Get-Item -LiteralPath $P -Force -ErrorAction SilentlyContinue
        if (-not $Item) { return [double]0 }
        if (-not $Item.PSIsContainer) { return [double]$Item.Length }
        return [double](@(Get-ChildItem -LiteralPath $P -Recurse -File -Force -ErrorAction SilentlyContinue) | Measure-Object Length -Sum).Sum
    }
    $Before = & $Size $Path
    Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
    $After = if (Test-Path -LiteralPath $Path) { & $Size $Path } else { [double]0 }
    return [Math]::Max([double]0, $Before - $After)
}

# Runs SQL statements on a browser's database with Windows' own SQLite (winsqlite3.dll). A statement for a table this
# browser version does not have just fails on its own. Returns $false if the database is missing or in use.
function Invoke-BrowserSql([string]$Path, [string[]]$Statements) {
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    if (-not ('FixUp.Sqlite' -as [type])) {
        Add-Type -Namespace FixUp -Name Sqlite -MemberDefinition @'
[DllImport("winsqlite3.dll", EntryPoint = "sqlite3_open16", CharSet = CharSet.Unicode)] public static extern int Open(string path, out IntPtr db);
[DllImport("winsqlite3.dll", EntryPoint = "sqlite3_exec")] public static extern int Exec(IntPtr db, byte[] sql, IntPtr callback, IntPtr arg, IntPtr errmsg);
[DllImport("winsqlite3.dll", EntryPoint = "sqlite3_busy_timeout")] public static extern int BusyTimeout(IntPtr db, int ms);
[DllImport("winsqlite3.dll", EntryPoint = "sqlite3_close")] public static extern int Close(IntPtr db);
'@
    }
    $Db = [IntPtr]::Zero
    if ([FixUp.Sqlite]::Open($Path, [ref]$Db) -ne 0) { if ($Db -ne [IntPtr]::Zero) { [void][FixUp.Sqlite]::Close($Db) }; return $false }
    try {
        [void][FixUp.Sqlite]::BusyTimeout($Db, 2000)
        # Taking the write lock first tells whether the browser still has the database open (code 5: busy).
        if ([FixUp.Sqlite]::Exec($Db, [Text.Encoding]::UTF8.GetBytes("BEGIN IMMEDIATE`0"), [IntPtr]::Zero, [IntPtr]::Zero, [IntPtr]::Zero) -ne 0) { return $false }
        foreach ($Sql in $Statements) { [void][FixUp.Sqlite]::Exec($Db, [Text.Encoding]::UTF8.GetBytes("$Sql`0"), [IntPtr]::Zero, [IntPtr]::Zero, [IntPtr]::Zero) }
        if ([FixUp.Sqlite]::Exec($Db, [Text.Encoding]::UTF8.GetBytes("COMMIT`0"), [IntPtr]::Zero, [IntPtr]::Zero, [IntPtr]::Zero) -ne 0) { return $false }
        # Rewrites the file so the deleted entries do not linger in its free space.
        [void][FixUp.Sqlite]::Exec($Db, [Text.Encoding]::UTF8.GetBytes("VACUUM`0"), [IntPtr]::Zero, [IntPtr]::Zero, [IntPtr]::Zero)
        return $true
    } finally { [void][FixUp.Sqlite]::Close($Db) }
}

# Closes browsers the way Windows closes programs before it restarts for an update: Restart Manager asks each
# browser to end its session, so it saves all its windows and tabs and records a clean exit (no "didn't shut down
# correctly" or crash message next time). Only the browser's own process is asked; its tab and helper processes
# end with it. A browser that does not answer in time gets its windows closed, and what is left after that is stopped,
# such as one running in the background with no window (Edge's startup boost), which has no tabs open to lose.
function Close-Browser([System.Diagnostics.Process[]]$Process, [int]$Seconds = 20) {
    $Process = @($Process | Where-Object { -not $_.HasExited })
    if (-not $Process) { return }
    $Ids = @($Process | ForEach-Object { $_.Id })
    $Parents = @{}
    foreach ($C in @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)) { $Parents[[int]$C.ProcessId] = [int]$C.ParentProcessId }
    $Main = @($Process | Where-Object { $Ids -notcontains $Parents[$_.Id] -and $_.MainWindowHandle -ne [IntPtr]::Zero })
    if (-not ('FixUp.RestartManager' -as [type])) {
        Add-Type -Namespace FixUp -Name RestartManager -UsingNamespace System.Text -MemberDefinition @'
[StructLayout(LayoutKind.Sequential)] public struct UniqueProcess { public int ProcessId; public long StartTime; }
[DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)] public static extern int RmStartSession(out uint session, int flags, StringBuilder key);
[DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)] public static extern int RmRegisterResources(uint session, uint files, string[] fileNames, uint apps, UniqueProcess[] processes, uint services, string[] serviceNames);
[DllImport("rstrtmgr.dll")] public static extern int RmShutdown(uint session, uint flags, IntPtr status);
[DllImport("rstrtmgr.dll")] public static extern int RmEndSession(uint session);
'@
    }
    $Apps = @(foreach ($P in $Main) { try { $U = New-Object FixUp.RestartManager+UniqueProcess; $U.ProcessId = $P.Id; $U.StartTime = $P.StartTime.ToFileTime(); $U } catch { } })
    if ($Apps) {
        $Session = [uint32]0
        if ([FixUp.RestartManager]::RmStartSession([ref]$Session, 0, (New-Object System.Text.StringBuilder 64)) -eq 0) {
            try {
                if ([FixUp.RestartManager]::RmRegisterResources($Session, 0, $null, [uint32]$Apps.Count, [FixUp.RestartManager+UniqueProcess[]]$Apps, 0, $null) -eq 0) {
                    [void][FixUp.RestartManager]::RmShutdown($Session, 0, [IntPtr]::Zero)
                }
            } finally { [void][FixUp.RestartManager]::RmEndSession($Session) }
        }
    }
    # Restart Manager gives up on a browser that takes long to answer, which may still be saving: wait for it.
    $Until = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $Until -and @($Main | Where-Object { -not $_.HasExited })) { Start-Sleep -Milliseconds 500 }
    foreach ($Round in 1..5) {
        $Windows = @($Process | Where-Object { -not $_.HasExited } | ForEach-Object { $_.Refresh(); $_ } | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero })
        if (-not $Windows) { break }
        foreach ($P in $Windows) { try { [void]$P.CloseMainWindow() } catch { } }
        Start-Sleep -Seconds 3
    }
    $Left = @($Process | Where-Object { -not $_.HasExited })
    if ($Left) { Start-Sleep -Seconds 2; $Left = @($Left | Where-Object { -not $_.HasExited }); $Left | Stop-Process -Force -ErrorAction SilentlyContinue }
    # The browsers that had to be stopped.
    @($Left | Select-Object -ExpandProperty ProcessName -Unique)
}

function Format-BrowserSize([double]$Bytes) {
    if ($Bytes -ge 1GB) { return '{0:N1} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:N0} MB' -f ($Bytes / 1MB) }
    return '{0:N0} KB' -f ($Bytes / 1KB)
}

if ($ClearBrowserCache -or $ClearBrowserHistory) {
    # Browsers lock their files while they run. Those open on this desktop are closed the way Windows closes them for
    # an update restart (see Close-Browser), so they keep all their windows and tabs to restore next time. Browsers
    # open in another account that is signed in are left alone, and that account's browser is skipped.
    Invoke-Task -Description 'Closing web browsers...' -ScriptBlock {
        $Names = 'msedge', 'chrome', 'brave', 'vivaldi', 'opera', 'firefox', 'chromium'
        $Session = (Get-Process -Id $PID).SessionId
        $Open = @(Get-Process -Name $Names -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $Session })
        if (-not $Open) { Write-HostTimestamp 'No browsers are open.'; return }
        Write-HostTimestamp "Closing: $(($Open | Select-Object -ExpandProperty ProcessName -Unique) -join ', ')."
        $Stopped = @(Close-Browser -Process $Open)
        if ($Stopped) { Write-HostTimestamp "Stopped what did not close by itself (such as a browser running in the background): $($Stopped -join ', ')." }
        Start-Sleep -Seconds 1
    }
}

if ($ClearBrowserCache) {
    Invoke-Task -Description 'Clearing browser caches...' -ScriptBlock {
        # What the browser's own "Cached images and files" clears, and its graphics caches. Not "Service Worker": extensions
        # (Manifest V3) run as service workers whose scripts are kept there, and with them gone but still registered, the
        # extensions half work until the browser has been restarted twice; sites' offline data is kept there too.
        $Chromium = 'Cache', 'Code Cache', 'GPUCache', 'DawnCache', 'DawnGraphiteCache', 'DawnWebGPUCache'
        $ChromiumShared = 'ShaderCache', 'GrShaderCache', 'GraphiteDawnCache', 'GPUPersistentCache'
        $Firefox = 'cache2', 'startupCache', 'thumbnails', 'jumpListCache'
        $Total = [double]0; $Done = @{}; $Stuck = @{}
        $Profiles = @(Get-BrowserProfiles)
        foreach ($P in $Profiles) {
            $Freed = [double]0
            foreach ($Sub in $(if ($P.Kind -eq 'Firefox') { $Firefox } else { $Chromium })) { $Freed += Remove-BrowserItem (Join-Path $P.Cache $Sub) }
            $Left = @($(if ($P.Kind -eq 'Firefox') { $Firefox } else { $Chromium }) | Where-Object { Test-Path -LiteralPath (Join-Path $P.Cache "$_\*") })
            Write-HostTimestamp "$($P.Browser), $($P.Account), $(Split-Path $P.Profile -Leaf): $(Format-BrowserSize $Freed) cleared$(if ($Left) { " (in use: $($Left -join ', '))" })."
            $Total += $Freed
            $Done["$($P.Browser)"] = $true
            if ($Left) { $Stuck["$($P.Browser) ($($P.Account))"] = $true }
        }
        foreach ($Shared in @($Profiles | Where-Object { $_.Shared } | Select-Object -ExpandProperty Shared -Unique)) {
            foreach ($Sub in $ChromiumShared) { $Total += Remove-BrowserItem (Join-Path $Shared $Sub) }
        }
        $Accounts = @($Profiles | Select-Object -ExpandProperty Account -Unique).Count
        if (-not $Profiles) { Write-HostTimestamp 'No browser profiles were found.'; return }
        Add-Finding OK "Cleared $(Format-BrowserSize $Total) of browser cache ($(@($Done.Keys | Sort-Object) -join ', '); $Accounts account$(if ($Accounts -ne 1) { 's' }))."
        if ($Stuck.Count) { Add-Finding Note "Part of the cache of $(@($Stuck.Keys | Sort-Object) -join ', ') was in use, most likely because the browser is open in another account that is signed in. Close it there and run this again." }
    }
}

if ($ClearBrowserHistory) {
    Invoke-Task -Description 'Clearing browser history and autofill...' -ScriptBlock {
        # Chromium: the history databases are files of their own and are deleted (the browser makes new, empty ones).
        # Autofill is in "Web Data" next to passwords' metadata, payment cards and search engines, so only the autofill
        # and address tables are emptied there (their names changed over the years; all are tried).
        $ChromiumHistory = 'History', 'History-journal', 'Visited Links', 'Top Sites', 'Top Sites-journal', 'Shortcuts', 'Shortcuts-journal', 'Network Action Predictor', 'Network Action Predictor-journal', 'History Provider Cache'
        $ChromiumAutofill = @('autofill', 'autofill_profiles', 'autofill_profile_names', 'autofill_profile_emails', 'autofill_profile_phones', 'autofill_profile_addresses', 'addresses', 'address_type_tokens', 'local_addresses', 'local_addresses_type_tokens') | ForEach-Object { "DELETE FROM $_" }
        # Firefox: history shares places.sqlite with the bookmarks, so only visits, and pages that nothing (a bookmark or
        # a keyword) refers to, are deleted. Form entries are in formhistory.sqlite; saved addresses are in
        # autofill-profiles.json, next to payment cards, so only the addresses are taken out of it.
        $FirefoxHistory = @(
            'DELETE FROM moz_historyvisits', 'DELETE FROM moz_inputhistory', 'DELETE FROM moz_places_metadata', 'DELETE FROM moz_places_metadata_search_queries',
            'DELETE FROM moz_annos WHERE place_id IN (SELECT id FROM moz_places WHERE foreign_count = 0)',
            'DELETE FROM moz_places WHERE foreign_count = 0',
            'UPDATE moz_places SET visit_count = 0, last_visit_date = NULL',
            'DELETE FROM moz_origins WHERE id NOT IN (SELECT origin_id FROM moz_places WHERE origin_id IS NOT NULL)'
        )
        $Done = @{}; $Stuck = @{}
        $Profiles = @(Get-BrowserProfiles)
        if (-not $Profiles) { Write-HostTimestamp 'No browser profiles were found.'; return }
        foreach ($P in $Profiles) {
            $Failed = @()
            if ($P.Kind -eq 'Chromium') {
                foreach ($File in $ChromiumHistory) { [void](Remove-BrowserItem (Join-Path $P.Profile $File)) }
                if (Test-Path -LiteralPath (Join-Path $P.Profile 'History')) { $Failed += 'history' }
                $WebData = Join-Path $P.Profile 'Web Data'
                if ((Test-Path -LiteralPath $WebData) -and -not (Invoke-BrowserSql $WebData $ChromiumAutofill)) { $Failed += 'autofill' }
            } else {
                $Places = Join-Path $P.Profile 'places.sqlite'
                if ((Test-Path -LiteralPath $Places) -and -not (Invoke-BrowserSql $Places $FirefoxHistory)) { $Failed += 'history' }
                foreach ($File in 'formhistory.sqlite', 'formhistory.sqlite-wal', 'formhistory.sqlite-shm') { [void](Remove-BrowserItem (Join-Path $P.Profile $File)) }
                if (Test-Path -LiteralPath (Join-Path $P.Profile 'formhistory.sqlite')) { $Failed += 'form entries' }
                $Json = Join-Path $P.Profile 'autofill-profiles.json'
                if (Test-Path -LiteralPath $Json) {
                    try {
                        $Data = Get-Content -LiteralPath $Json -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
                        if ($Data.PSObject.Properties['addresses'] -and @($Data.addresses).Count) {
                            $Data.addresses = @()
                            [IO.File]::WriteAllText($Json, ($Data | ConvertTo-Json -Depth 20 -Compress))
                        }
                    } catch { $Failed += 'addresses' }
                }
            }
            Write-HostTimestamp "$($P.Browser), $($P.Account), $(Split-Path $P.Profile -Leaf): $(if ($Failed) { "could not clear $($Failed -join ', ') (in use)" } else { 'history and autofill cleared' })."
            if ($Failed) { $Stuck["$($P.Browser) ($($P.Account))"] = $true } else { $Done["$($P.Browser)"] = $true }
        }
        $Accounts = @($Profiles | Select-Object -ExpandProperty Account -Unique).Count
        if ($Done.Count) { Add-Finding OK "Cleared browser history and autofill ($(@($Done.Keys | Sort-Object) -join ', '); $Accounts account$(if ($Accounts -ne 1) { 's' })). Bookmarks, passwords and payment cards were kept. A browser that syncs history may bring it back from the cloud." }
        if ($Stuck.Count) { Add-Finding Note "Could not clear all history and autofill of $(@($Stuck.Keys | Sort-Object) -join ', '), most likely because the browser is open in another account that is signed in. Close it there and run this again." }
    }
}

# Rebuild the icon and thumbnail cache
if ($ResetIconCache) {
    Invoke-Task -Description 'Rebuilding the icon and thumbnail cache (Explorer restarts)...' -ScriptBlock {
        $ShellUser = (Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue).UserName
        Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 2
        # Explorer can restart by itself and lock the files again, so stop it once more if it did.
        Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue

        $Removed = 0
        $ProfileRoot = Split-Path $env:PUBLIC
        foreach ($UserProfile in @(Get-ChildItem -LiteralPath $ProfileRoot -Directory -Force -ErrorAction SilentlyContinue)) {
            $Local = Join-Path $UserProfile.FullName 'AppData\Local'
            $Files = @(Get-Item -LiteralPath (Join-Path $Local 'IconCache.db') -Force -ErrorAction SilentlyContinue) +
                     @(Get-ChildItem -Path (Join-Path $Local 'Microsoft\Windows\Explorer') -Include 'iconcache_*.db', 'thumbcache_*.db' -Recurse -Force -ErrorAction SilentlyContinue)
            foreach ($File in $Files) {
                Remove-Item -LiteralPath $File.FullName -Force -ErrorAction SilentlyContinue
                if (-not (Test-Path -LiteralPath $File.FullName)) { $Removed++ }
            }
        }
        Write-HostTimestamp "Removed $Removed cache file(s)."
        & "$env:windir\System32\ie4uinit.exe" -show 2>&1 | Out-Null

        # Bring Explorer back. Windows usually restarts it; if not, start it as the signed-in user (not as admin).
        Start-Sleep -Seconds 5
        if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) {
            $Started = $false
            if ($ShellUser) {
                try {
                    $TaskName = 'Windows-Fix-Up-Restart-Explorer'
                    $Action = New-ScheduledTaskAction -Execute "$env:windir\explorer.exe"
                    $Principal = New-ScheduledTaskPrincipal -UserId $ShellUser -LogonType Interactive
                    Register-ScheduledTask -TaskName $TaskName -Action $Action -Principal $Principal -Force -ErrorAction Stop | Out-Null
                    Start-ScheduledTask -TaskName $TaskName -ErrorAction Stop
                    Start-Sleep -Seconds 3
                    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
                    $Started = [bool](Get-Process -Name explorer -ErrorAction SilentlyContinue)
                } catch { }
            }
            if (-not $Started) { Start-Process -FilePath "$env:windir\explorer.exe" }
        }
        Add-Finding Note 'Rebuilt the icon and thumbnail cache. Icons may look plain for a minute while Windows redraws them.'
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

# Summary of what was found, most important first
if ($script:Findings.Count) {
    Write-Host ''
    Write-Host 'What Windows Fix-Up found:'
    foreach ($Level in $FindingColors.Keys) {
        foreach ($Finding in @($script:Findings | Where-Object { $_.Level -eq $Level })) {
            Write-Host "[Summary] $($Finding.Level): $($Finding.Text)" -ForegroundColor $FindingColors[$Level]
        }
    }
    Write-Host ''
}

# Done, restart when necessary
Save-RunTime (Get-Date).ToString('s')
Write-HostTimestamp 'Windows Fix Up completed!' -Foreground Green
if ($script:DiskCheckScheduled) { Write-HostTimestamp 'A restart is required to complete the repairs and the disk check (CHKDSK).' }
elseif (-not $OnlyStepLines.Count) { Write-HostTimestamp 'A restart is recommended to complete the repairs.' }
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
    if ($Interactive) {
        Read-Host -Prompt 'Close window or press enter to exit.'
    }
}

# Stop logging
$global:VerbosePreference = $SavedVerbosePreference
$PSDefaultParameterValues.Remove('*:Verbose')
Stop-Transcript
# --- End Logging ---
#endregion ============================ Repairs ============================
