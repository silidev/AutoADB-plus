<#
.SYNOPSIS
    Wakes the Android device, dismisses the keyguard, and launches scrcpy.

.DESCRIPTION
    Intended to be invoked by AutoADB on each USB connection with the device
    serial as the first positional argument followed by arbitrary scrcpy flags.
#>

$serial = $args[0]
$scrcpyArgs = if ($args.Count -gt 1) { @($args[1..($args.Count - 1)]) } else { @() }

function Invoke-DismissKeyguard {
    <#
    .SYNOPSIS
        Wakes the screen and opens the PIN/keyguard prompt via ADB.
    #>
    param([string]$DeviceSerial)

    try {
        & adb -s $DeviceSerial shell "input keyevent 224; sleep 0.3; wm dismiss-keyguard"
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[wake-unlock-scrcpy] Warning: dismiss-keyguard failed for $DeviceSerial" -ForegroundColor Yellow
        }
    } catch {
        Write-Host "[wake-unlock-scrcpy] Warning: dismiss-keyguard failed for $DeviceSerial" -ForegroundColor Yellow
    }
}

function Invoke-MinimizeAllWindows {
    <#
    .SYNOPSIS
        Minimizes all open windows before scrcpy launches so scrcpy stays visible.
    #>
    try {
        (New-Object -ComObject Shell.Application).MinimizeAll()
        Start-Sleep -Milliseconds 150
    } catch {
        Write-Host "[wake-unlock-scrcpy] Warning: failed to minimize windows: $_" -ForegroundColor Yellow
    }
}

function Start-Scrcpy {
    <#
    .SYNOPSIS
        Launches scrcpy targeting the given device serial with forwarded arguments.
    #>
    param(
        [string]$DeviceSerial,
        [string[]]$ForwardedArgs
    )

    & 'C:\progs\scrcpy\scrcpy.exe' -s $DeviceSerial @ForwardedArgs
    return $LASTEXITCODE
}

if ([string]::IsNullOrWhiteSpace($serial)) {
    Write-Host "[wake-unlock-scrcpy] Error: Device serial argument is required." -ForegroundColor Red
    exit 1
}

Invoke-DismissKeyguard -DeviceSerial $serial
Invoke-MinimizeAllWindows
$exitCode = Start-Scrcpy -DeviceSerial $serial -ForwardedArgs $scrcpyArgs
exit $exitCode
