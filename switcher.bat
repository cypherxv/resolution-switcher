@echo off
chcp 65001 >nul
title (cypherasd) Switch Resolution

:: ==========================================
::                 SETTINGS
:: ==========================================

:: LOGGING (1 = enabled, 0 = disabled)
set "ENABLE_LOGS=1"

:: FIRST RESOLUTION
set "WIDTH_1=1920"
set "HEIGHT_1=1080"

:: SECOND RESOLUTION
set "WIDTH_2=1280"
set "HEIGHT_2=1080"

:: REFRESH RATE
set "REFRESH_RATE=165"

:: DISPLAY
set "DISPLAY_NAME=\\.\DISPLAY1"

:: ==========================================
::             DO NOT TOUCH!!!
:: ==========================================

if not defined APP_NAME set "APP_NAME=SWITCH RESOLUTION"
if not defined AUTHOR set "AUTHOR=cypherasd"

set "BAT_PATH=%~f0"
set "PS_TEMP=%TEMP%\ResolutionSwitch_%RANDOM%.ps1"

cls
color 0D

echo.
echo  ============================================================
echo.
echo       ███████╗██╗    ██╗██╗████████╗ ██████╗██╗  ██╗
echo       ██╔════╝██║    ██║██║╚══██╔══╝██╔════╝██║  ██║
echo       ███████╗██║ █╗ ██║██║   ██║   ██║     ███████║
echo       ╚════██║██║███╗██║██║   ██║   ██║     ██╔══██║
echo       ███████║╚███╔███╔╝██║   ██║   ╚██████╗██║  ██║
echo       ╚══════╝ ╚══╝╚══╝ ╚═╝   ╚═╝    ╚═════╝╚═╝  ╚═╝
echo.
echo                    RESOLUTION SWITCHER
echo.
echo  ============================================================
echo.
echo       DEVELOPER : %AUTHOR%
echo       VERSION   : 0.2
echo.
echo  ------------------------------------------------------------
echo.
echo       FIRST RESOLUTION  : %WIDTH_1% x %HEIGHT_1%
echo       SECOND RESOLUTION : %WIDTH_2% x %HEIGHT_2%
echo.
echo       REFRESH RATE      : %REFRESH_RATE% Hz
echo       DISPLAY           : %DISPLAY_NAME%
echo       LOGGING           : %ENABLE_LOGS%
echo.
echo  ------------------------------------------------------------
echo.
echo                    INITIALIZING...
echo.

timeout /t 2 /nobreak >nul

echo       [OK] Configuration loaded
timeout /t 1 /nobreak >nul

echo       [OK] Display module initialized
timeout /t 1 /nobreak >nul

echo       [OK] Starting resolution switch...
timeout /t 1 /nobreak >nul

goto :START

###POWERSHELL###

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"

$appName = $env:APP_NAME
$author = $env:AUTHOR
$display = $env:DISPLAY_NAME
$loggingEnabled = ($env:ENABLE_LOGS -eq "1" -or $env:ENABLE_LOGS -ieq "true")

$logDirectory = Split-Path -Parent $env:BAT_PATH
$logFile = Join-Path $logDirectory "SwitchResolution.log"
$script:LogInitialized = $false

function Write-Log {
    param(
        [string]$Level,
        [string]$Message
    )

    if (-not $loggingEnabled) {
        return
    }

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss.fff"
    $line = "[$timestamp] [$Level] $Message"

    if (-not $script:LogInitialized) {
        Set-Content -LiteralPath $logFile -Value $line -Encoding UTF8
        $script:LogInitialized = $true
    }
    else {
        Add-Content -LiteralPath $logFile -Value $line -Encoding UTF8
    }
}

function Show-Result {
    param(
        [string]$Message,
        [int]$Icon
    )

    $shell = New-Object -ComObject WScript.Shell
    $shell.Popup($Message, 0, $appName, $Icon) | Out-Null
}

function Get-DisplayError {
    param([int]$Code)

    switch ($Code) {
        0  { return "Success" }
        1  { return "The display mode change requires a system restart." }
        -1 { return "The display driver reported a failure." }
        -2 { return "The display mode is not supported." }
        -3 { return "The display settings could not be saved." }
        -4 { return "The display settings flags are invalid." }
        -5 { return "The display settings parameter is invalid." }
        -6 { return "The display configuration is not supported." }
        default { return "Unknown display error." }
    }
}

try {
    Write-Log "INFO" "$appName ($author) launched."
    Write-Log "INFO" "Target display: $display"
    if ($loggingEnabled) {
        Write-Log "INFO" "Log file: $logFile"
    }

    $width1 = 0
    $height1 = 0
    $width2 = 0
    $height2 = 0
    $refreshRate = 0

    $validConfig = (
        [int]::TryParse($env:WIDTH_1, [ref]$width1) -and
        [int]::TryParse($env:HEIGHT_1, [ref]$height1) -and
        [int]::TryParse($env:WIDTH_2, [ref]$width2) -and
        [int]::TryParse($env:HEIGHT_2, [ref]$height2) -and
        [int]::TryParse($env:REFRESH_RATE, [ref]$refreshRate)
    )

    if (-not $validConfig) {
        throw "Startup check failed: resolution and refresh rate settings must contain valid numbers."
    }

    if ($width1 -le 0 -or $height1 -le 0 -or $width2 -le 0 -or $height2 -le 0 -or $refreshRate -le 0) {
        throw "Startup check failed: resolution dimensions and refresh rate must be greater than zero."
    }

    if ($width1 -eq $width2 -and $height1 -eq $height2) {
        throw "Startup check failed: both configured resolutions are identical."
    }

    Write-Log "INFO" "Configuration: Mode 1 = ${width1}x${height1}; Mode 2 = ${width2}x${height2}; Refresh rate = ${refreshRate} Hz."

    Add-Type @"
using System;
using System.Runtime.InteropServices;

public class DisplayToggle
{
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Auto)]
    public struct DEVMODE
    {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string dmDeviceName;
        public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra;
        public int dmFields;
        public int dmPositionX, dmPositionY;
        public int dmDisplayOrientation, dmDisplayFixedOutput;
        public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)]
        public string dmFormName;
        public short dmLogPixels;
        public int dmBitsPerPel, dmPelsWidth, dmPelsHeight;
        public int dmDisplayFlags, dmDisplayFrequency;
        public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType;
        public int dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
    }

    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern bool EnumDisplaySettings(
        string deviceName, int modeNum, ref DEVMODE devMode);

    [DllImport("user32.dll", CharSet = CharSet.Auto)]
    public static extern int ChangeDisplaySettings(
        ref DEVMODE devMode, int flags);
}
"@

    $mode = New-Object DisplayToggle+DEVMODE
    $mode.dmSize = [Runtime.InteropServices.Marshal]::SizeOf($mode)

    if (-not [DisplayToggle]::EnumDisplaySettings($display, -1, [ref]$mode)) {
        throw "Startup check failed: could not detect the selected display."
    }

    $originalMode = $mode

    Write-Log "INFO" "Current display mode: $($mode.dmPelsWidth)x$($mode.dmPelsHeight) @ $($mode.dmDisplayFrequency) Hz."
    Write-Host "Current resolution: $($mode.dmPelsWidth) x $($mode.dmPelsHeight) @ $($mode.dmDisplayFrequency) Hz"

    $supportedMode1 = $false
    $supportedMode2 = $false
    $displayModeIndex = 0

    while ($true) {
        $availableMode = New-Object DisplayToggle+DEVMODE
        $availableMode.dmSize = [Runtime.InteropServices.Marshal]::SizeOf($availableMode)

        if (-not [DisplayToggle]::EnumDisplaySettings($display, $displayModeIndex, [ref]$availableMode)) {
            break
        }

        if ($availableMode.dmPelsWidth -eq $width1 -and
            $availableMode.dmPelsHeight -eq $height1 -and
            $availableMode.dmDisplayFrequency -eq $refreshRate) {
            $supportedMode1 = $true
        }

        if ($availableMode.dmPelsWidth -eq $width2 -and
            $availableMode.dmPelsHeight -eq $height2 -and
            $availableMode.dmDisplayFrequency -eq $refreshRate) {
            $supportedMode2 = $true
        }

        $displayModeIndex++
    }

    Write-Log "INFO" "Startup check: Mode 1 support = $supportedMode1; Mode 2 support = $supportedMode2."

    if (-not $supportedMode1) {
        throw "Startup check failed: Mode 1 (${width1}x${height1} @ ${refreshRate} Hz) is not available for the selected display."
    }

    if (-not $supportedMode2) {
        throw "Startup check failed: Mode 2 (${width2}x${height2} @ ${refreshRate} Hz) is not available for the selected display."
    }

    Write-Log "INFO" "Startup checks completed successfully."
    Write-Host "Startup checks completed."

    Start-Sleep -Seconds 1
    Write-Host "Changing resolution.."

    if ($mode.dmPelsWidth -eq $width1 -and $mode.dmPelsHeight -eq $height1) {
        $width = $width2
        $height = $height2
        Write-Log "INFO" "Smart Toggle: current mode is Mode 1. Switching to Mode 2."
    }
    elseif ($mode.dmPelsWidth -eq $width2 -and $mode.dmPelsHeight -eq $height2) {
        $width = $width1
        $height = $height1
        Write-Log "INFO" "Smart Toggle: current mode is Mode 2. Switching to Mode 1."
    }
    else {
        $width = $width1
        $height = $height1
        Write-Log "INFO" "Smart Toggle: current mode does not match either configured mode. Switching to Mode 1."
    }

    $mode.dmPelsWidth = $width
    $mode.dmPelsHeight = $height
    $mode.dmDisplayFrequency = $refreshRate
    $mode.dmFields = 0x580000

    Write-Log "INFO" "Requested display mode: ${width}x${height} @ ${refreshRate} Hz."

    $testResult = [DisplayToggle]::ChangeDisplaySettings([ref]$mode, 0x2)

    if ($testResult -ne 0) {
        $errorText = Get-DisplayError $testResult
        Write-Log "ERROR" "Safe Mode test failed. Code: $testResult. $errorText"
        throw "Safe Mode check failed.`n`nThe selected display mode could not be applied.`nError code: $testResult`n$errorText"
    }

    Write-Log "INFO" "Safe Mode test passed. Applying display mode."

    $result = [DisplayToggle]::ChangeDisplaySettings([ref]$mode, 0)

    if ($result -eq 0) {
        Write-Log "INFO" "Resolution changed successfully to ${width}x${height} @ ${refreshRate} Hz."

        $message = "Resolution changed!`n`nNow: $width x $height @ $refreshRate Hz"
        $icon = 64
    }
    else {
        $errorText = Get-DisplayError $result
        Write-Log "ERROR" "Display change failed. Code: $result. $errorText"

        Write-Log "WARN" "Safe Mode: attempting to restore the previous display mode."

        $rollbackResult = [DisplayToggle]::ChangeDisplaySettings([ref]$originalMode, 0)

        if ($rollbackResult -eq 0) {
            Write-Log "INFO" "Previous display mode restored successfully."
            $rollbackText = "The previous display mode was restored."
        }
        else {
            $rollbackError = Get-DisplayError $rollbackResult
            Write-Log "ERROR" "Could not restore the previous display mode. Code: $rollbackResult. $rollbackError"
            $rollbackText = "WARNING: Windows could not restore the previous display mode. Please check your display settings."
        }

        $message = "Something went wrong :(`n`nError code: $result`n$errorText`n`n$rollbackText"
        $icon = 16
    }

    Write-Log "INFO" "Execution completed."
    Show-Result $message $icon
}
catch {
    $errorMessage = $_.Exception.Message

    try {
        if ($loggingEnabled -and $logFile -and (Test-Path -LiteralPath $logDirectory)) {
            Write-Log "ERROR" $errorMessage
            Write-Log "INFO" "Execution stopped."
            Write-Log "INFO" "Log file: $logFile"
        }
    }
    catch {
        # Logging failure should not hide the original error.
    }

    Write-Host "ERROR: $errorMessage"

    $message = "Something went wrong :(`n`n$errorMessage"

    if ($loggingEnabled -and $logFile) {
        $message += "`n`nFull log:`n$logFile"
    }

    try {
        Show-Result $message 16
    }
    catch {
        Write-Host "Could not display the error notification."
    }

    exit 1
}

###END_POWERSHELL###

:START

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$c=[IO.File]::ReadAllText($env:BAT_PATH); $a=$c.IndexOf('###POWERSHELL###'); $b=$c.IndexOf('###END_POWERSHELL###'); if($a -lt 0 -or $b -le $a){exit 1}; $s=$c.Substring($a + '###POWERSHELL###'.Length, $b - $a - '###POWERSHELL###'.Length); [IO.File]::WriteAllText($env:PS_TEMP,$s,[Text.UTF8Encoding]::new($true))"
if errorlevel 1 (
    echo Failed to launch the script :(
    pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PS_TEMP%"

del "%PS_TEMP%" >nul 2>&1
exit /b
```[cite: 1, 2]