@echo off
:: ---------------------------------------------------------------------------
:: Windows Fix-Up (GUI)
:: Double-click this file to open the Windows Fix-Up window.
::
:: This file works on its own: if Windows-Fix-Up-GUI.ps1 or Windows-Fix-Up.ps1
:: are not in the same folder, they are downloaded from GitHub first.
:: The GUI asks for administrator rights (UAC) when it starts.
:: ---------------------------------------------------------------------------
setlocal

set "HERE=%~dp0"
set "RAW_BASE=https://raw.githubusercontent.com/bryceforsm/Windows-Fix-Up/refs/heads/main"

for %%F in (Windows-Fix-Up-GUI.ps1 Windows-Fix-Up.ps1) do (
    if not exist "%HERE%%%F" (
        echo Downloading %%F from GitHub...
        set "DL_URL=%RAW_BASE%/%%F"
        set "DL_OUT=%HERE%%%F"
        powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12; try { Invoke-WebRequest -UseBasicParsing -Uri $env:DL_URL -OutFile $env:DL_OUT -ErrorAction Stop } catch { Write-Host $_.Exception.Message -ForegroundColor Red }"
    )
)

if not exist "%HERE%Windows-Fix-Up-GUI.ps1" (
    echo.
    echo Could not find or download Windows-Fix-Up-GUI.ps1.
    echo Check your internet connection, or download the full package ^(Code ^> Download ZIP^) from:
    echo https://github.com/bryceforsm/Windows-Fix-Up
    pause
    exit /b 1
)

:: Start the GUI without a console window. It elevates itself (UAC prompt).
start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%HERE%Windows-Fix-Up-GUI.ps1"
exit /b 0
