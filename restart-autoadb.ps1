<#
.SYNOPSIS
    Stops any running AutoADB/scrcpy instances and starts a fresh instance.

.DESCRIPTION
    Terminates running autoadb, scrcpy, and stale PowerShell host processes
    running AutoADB-plus.ps1 (or legacy autoadb-with-output.ps1), then launches
    a new instance either via the 'a.cmd' shim in PATH or directly via
    AutoADB-plus.ps1 when scrcpy arguments are provided.
#>

[CmdletBinding()]
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ScrcpyArgs
)

function Stop-AutoAdbInstances {
    <#
    .SYNOPSIS
        Stops running autoadb, USB scrcpy, and stale AutoADB-plus/wake-unlock-scrcpy host processes while preserving active Wi-Fi scrcpy sessions.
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

function Start-AutoAdbInstance {
    <#
    .SYNOPSIS
        Starts a new AutoADB-plus instance in a separate console window.
    #>
    param([string[]]$ForwardedArgs)

    if ($ForwardedArgs -and $ForwardedArgs.Count -gt 0) {
        $pwshPath = (Get-Command pwsh -ErrorAction Stop).Source
        $scriptPath = Join-Path $PSScriptRoot 'AutoADB-plus.ps1'
        $argList = @('-NoProfile', '-NoExit', '-File', $scriptPath) + $ForwardedArgs
        Start-Process -FilePath $pwshPath -ArgumentList $argList | Out-Null
        return
    }

    $shim = Get-Command 'a.cmd' -ErrorAction SilentlyContinue
    if ($null -eq $shim) {
        Write-Host "[restart-autoadb] Error: 'a.cmd' not found in PATH and no scrcpy arguments were provided." -ForegroundColor Red
        exit 1
    }

    Start-Process -FilePath $shim.Source | Out-Null
}

Stop-AutoAdbInstances
Start-AutoAdbInstance -ForwardedArgs $ScrcpyArgs
Write-Host "AutoADB-plus has been restarted." -ForegroundColor Green
