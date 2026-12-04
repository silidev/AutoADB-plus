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

# 2. Terminate previous instances
Stop-Process -Name autoadb, scrcpy -Force -ErrorAction SilentlyContinue

# 3. Define paths
$autoAdbPath  = 'L:\Dropbox\progs\autoadb.exe'
$pwshPath     = (Get-Command pwsh -ErrorAction Stop).Source
$launcherPath = Join-Path $PSScriptRoot 'wake-unlock-scrcpy.ps1'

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

Write-Host "AutoADB has been started (Job ID: $($job.Id))." -ForegroundColor Green