@echo off
setlocal

:: Starts Windows-Profile-Cleanup.ps1 from the same folder (downloading it from GitHub if it is missing).
:: No arguments: opens the GUI. Any arguments: runs in this console, for example:
::     Run-Windows-Profile-Cleanup.bat -OlderThanDays 14 -IncludeSize
:: The window asks for administrator rights only when needed (Restart as administrator); the command line asks itself.

set "PS_SCRIPT=%~dp0Windows-Profile-Cleanup.ps1"
IF NOT EXIST "%PS_SCRIPT%" (
    ECHO Windows-Profile-Cleanup.ps1 not found. Downloading from GitHub...
    powershell -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/bryceforsm/Windows-Fix-Up/refs/heads/main/Additional/Windows-Profile-Cleanup/Windows-Profile-Cleanup.ps1' -OutFile '%PS_SCRIPT%'"
    IF NOT EXIST "%PS_SCRIPT%" (
        ECHO Failed to download Windows-Profile-Cleanup.ps1.
        PAUSE
        EXIT /B 1
    )
)

:: PowerShell 7 if it is installed, otherwise Windows PowerShell 5.1.
set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
IF EXIST "%ProgramW6432%\PowerShell\7\pwsh.exe" (
    set "PS_EXE=%ProgramW6432%\PowerShell\7\pwsh.exe"
) ELSE IF EXIST "%ProgramFiles%\PowerShell\7\pwsh.exe" (
    set "PS_EXE=%ProgramFiles%\PowerShell\7\pwsh.exe"
)

IF "%~1"=="" (
    start "" "%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%PS_SCRIPT%"
    EXIT /B 0
)
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%" %*
EXIT /B %ERRORLEVEL%
