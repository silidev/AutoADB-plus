<#
.SYNOPSIS
    Starts AutoADB with custom scrcpy parameters.

.DESCRIPTION
    Captures all passed arguments and forwards them to scrcpy.
    The '-s {}' parameter is automatically added by AutoADB and must not be passed manually.

.EXAMPLE
    .\AutoADB-plus.ps1 --no-audio --stay-awake --window-x=700 --window-y=1 --max-size=1168 --window-height=1050
:PUBLISH LOCATION
  https://github.com/Genymobile/scrcpy/wiki/Autostart-scrcpy-on-USB-connection-with-console-output-with-pwsh7-script
#>

[CmdletBinding()]
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ScrcpyArgs
)

# 1. Display help if no arguments were provided
if ($null -eq $ScrcpyArgs -or $ScrcpyArgs.Count -eq 0) {
    Write-Host "Usage:" -ForegroundColor Yellow
    Write-Host "  .\AutoADB-plus.ps1 <scrcpy-parameters>"
    Write-Host ""
    Write-Host "Example:" -ForegroundColor Yellow
    Write-Host "  .\AutoADB-plus.ps1 --no-audio --stay-awake --window-x=700 --window-y=1 --max-size=1168 --window-height=1050"
    exit
}

function Stop-StaleAutoAdbProcesses {
    <#
    .SYNOPSIS
        Stops previous autoadb, AutoADB-plus, wake-unlock-scrcpy, and USB scrcpy processes while preserving active Wi-Fi scrcpy sessions.
    #>
    Stop-Process -Name autoadb -Force -ErrorAction SilentlyContinue

    $procs = Get-CimInstance Win32_Process -Filter "Name = 'pwsh.exe' OR Name = 'powershell.exe' OR Name = 'scrcpy.exe'" -ErrorAction SilentlyContinue
    foreach ($proc in $procs) {
        if ($proc.Name -eq 'scrcpy.exe') {
            if ($proc.CommandLine -notmatch '-s\s+\d{1,3}(?:\.\d{1,3}){3}:\d+') {
                Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
            }
            continue
        }

        if ($proc.ProcessId -ne $PID -and $proc.CommandLine -match 'AutoADB-plus\.ps1|autoadb-with-output\.ps1|wake-unlock-scrcpy\.ps1') {
            Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
        }
    }
}

# 2. Terminate previous instances
Stop-StaleAutoAdbProcesses

# 3. Define paths
$autoAdbPath     = 'L:\Dropbox\progs\autoadb.exe'
$pwshPath        = (Get-Command pwsh -ErrorAction Stop).Source
$launcherPath    = Join-Path $PSScriptRoot 'wake-unlock-scrcpy.ps1'
$checkLockedPath = Join-Path $PSScriptRoot 'check-locked-device.ps1'

# 4. Combine launcher and passed scrcpy arguments with '{}' placeholder for AutoADB
$fullArgs = @($pwshPath, '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $launcherPath, '{}') + $ScrcpyArgs

# 5. Start AutoADB in the background
$job = & $autoAdbPath @fullArgs &

# 6. Capture live output in the terminal
$action = {
    $line = $Sender[$EventArgs.Index]
    [Console]::WriteLine("[scrcpy] $line")
}

$sub = Register-ObjectEvent -InputObject $job.ChildJobs[0].Output -EventName DataAdded -Action $action

# 7. Watch for USB device arrivals to detect locked phones without ADB
Unregister-Event -SourceIdentifier 'AutoAdbUsbArrival' -ErrorAction SilentlyContinue
$usbState = @{
    ScriptPath = $checkLockedPath
    LastRun    = [ref]([datetime]::MinValue)
    IsRunning  = [ref]$false
}
$usbAction = {
    if ($Event.MessageData.IsRunning.Value) {
        return
    }
    $now = [datetime]::UtcNow
    if (($now - $Event.MessageData.LastRun.Value).TotalSeconds -lt 5) {
        return
    }
    $Event.MessageData.IsRunning.Value = $true
    try {
        & $Event.MessageData.ScriptPath -DelayMs 1500
    } finally {
        $Event.MessageData.LastRun.Value = [datetime]::UtcNow
        $Event.MessageData.IsRunning.Value = $false
    }
}
$usbSub = Register-CimIndicationEvent -Query 'SELECT * FROM Win32_DeviceChangeEvent WHERE EventType = 2' -SourceIdentifier 'AutoAdbUsbArrival' -MessageData $usbState -Action $usbAction

Write-Host "AutoADB has been started (Job ID: $($job.Id))." -ForegroundColor Green

# 8. Initial check in case a locked phone is already plugged in
& $checkLockedPath -DelayMs 1500