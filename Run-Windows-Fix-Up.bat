@echo off
setlocal

:: Check for administrative privileges
NET SESSION >NUL 2>&1
IF %ERRORLEVEL% NEQ 0 (
    ECHO Requesting administrative privileges...
    :: Relaunch the script with admin rights, passing along any arguments.
    :: We check if arguments exist. If not, we call Start-Process without -ArgumentList.
    :: If they do, we pass them all using %*. This is the most reliable way.
    IF [%1]==[] (
        powershell -Command "Start-Process -FilePath '%~dpnx0' -Verb RunAs"
    ) ELSE (
        powershell -Command "Start-Process -FilePath '%~dpnx0' -Verb RunAs -ArgumentList '%*'"
    )
    EXIT /B
)

:: If we reach here, the script is running with administrative privileges.
ECHO Running with administrative privileges.

:: This batch file is a simple wrapper to execute the Windows-Fix-Up.ps1 PowerShell script.
:: It ensures that the script is run with an execution policy that allows it to execute,
:: and it passes along any arguments provided to this batch file.

:: Get the directory where this batch file is located.
set "SCRIPT_DIR=%~dp0"

:: Construct the full path to the PowerShell script.
set "PS_SCRIPT=%SCRIPT_DIR%Windows-Fix-Up.ps1"

:: Check if the script exists. If not, download it.
IF NOT EXIST "%PS_SCRIPT%" (
    ECHO Windows-Fix-Up.ps1 not found. Downloading from GitHub...
    powershell -Command "Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/bryceforsm/Windows-Fix-Up/refs/heads/main/Windows-Fix-Up.ps1' -OutFile '%PS_SCRIPT%'"
    IF NOT EXIST "%PS_SCRIPT%" (
        ECHO Failed to download Windows-Fix-Up.ps1.
        PAUSE
        EXIT /B 1
    )
    ECHO Download complete.
)

:: Use PowerShell 7 if it is installed, otherwise Windows PowerShell 5.1 (built into Windows).
set "PS_EXE="
if exist "%ProgramW6432%\PowerShell\7\pwsh.exe" set "PS_EXE=%ProgramW6432%\PowerShell\7\pwsh.exe"
if not defined PS_EXE if exist "%ProgramFiles%\PowerShell\7\pwsh.exe" set "PS_EXE=%ProgramFiles%\PowerShell\7\pwsh.exe"
if not defined PS_EXE for /f "delims=" %%P in ('where pwsh.exe 2^>nul') do if not defined PS_EXE set "PS_EXE=%%P"
if not defined PS_EXE set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

:: Execute the PowerShell script.
:: -ExecutionPolicy Bypass: Allows the script to run without changing the system-wide policy.
:: -File: Specifies the script to run.
:: %*: Passes all arguments from this batch file to the PowerShell script.
"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%" %*
