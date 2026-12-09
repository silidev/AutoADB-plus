<#
.SYNOPSIS
    Detects whether a connected Android phone is locked and unavailable over ADB.

.DESCRIPTION
    Inspects 'adb devices' output and Windows PnP USB devices. If an Android
    device is detected on USB (or is unauthorized/offline in ADB) without an
    active ADB 'device' connection, prints a clear notice telling the user to
    unlock the phone so scrcpy can start.
#>

[CmdletBinding()]
param(
    [switch]$NoRun,
    [int]$DelayMs = 0
)

function Get-LockedPhoneHint {
    <#
    .SYNOPSIS
        Returns a user-facing unlock hint if a phone is connected but ADB is unavailable.
    #>
    param(
        [string[]]$AdbDeviceLines,
        [bool]$HasAndroidUsbDevice
    )

    if ($AdbDeviceLines | Where-Object { $_ -match '^\S+\s+device(\s|$)' }) {
        return $null
    }

    if ($AdbDeviceLines | Where-Object { $_ -match '^\S+\s+unauthorized(\s|$)' }) {
        return '[AutoADB-plus] Phone detected via ADB (unauthorized) - please unlock your phone and accept USB debugging so scrcpy can start.'
    }

    if ($AdbDeviceLines | Where-Object { $_ -match '^\S+\s+offline(\s|$)' }) {
        return '[AutoADB-plus] Phone detected via ADB (offline) - please unlock your phone or reconnect USB so scrcpy can start.'
    }

    if ($HasAndroidUsbDevice) {
        return '[AutoADB-plus] Phone detected on USB, but no ADB connection is available - please unlock your phone so scrcpy can start.'
    }

    return $null
}

function Test-AdbHasAnyDevice {
    <#
    .SYNOPSIS
        Returns true if 'adb devices' already lists an attached device (device, unauthorized, or offline).
    #>
    param([string[]]$AdbDeviceLines)

    return [bool]($AdbDeviceLines | Where-Object { $_ -match '^\S+\s+(device|unauthorized|offline)(\s|$)' })
}

function Test-AndroidPnpOutput {
    <#
    .SYNOPSIS
        Checks whether pnputil output lines contain a known Android/Samsung USB device.
    #>
    param([string[]]$Lines)

    if ($null -eq $Lines -or $Lines.Count -eq 0) {
        return $false
    }

    $idPattern = 'VID_04E8|VID_18D1|VID_22B8|VID_0BB4|VID_2717|VID_2A70|Android|ADB'
    $namePattern = 'Samsung|Galaxy|Android|ADB'

    foreach ($line in $Lines) {
        if ($line -match $idPattern -or $line -match $namePattern) {
            return $true
        }
    }

    return $false
}

function Test-AndroidUsbDevicePresent {
    <#
    .SYNOPSIS
        Checks whether Windows currently sees a connected Android/Samsung USB device via pnputil.
    #>
    foreach ($cls in @('USB', 'AndroidUsbDeviceClass', 'WPD', 'Modem')) {
        $lines = @(& pnputil.exe /enum-devices /connected /class $cls 2>$null)
        if ($LASTEXITCODE -eq 0 -and (Test-AndroidPnpOutput -Lines $lines)) {
            return $true
        }
    }

    return $false
}

function Invoke-LockedPhoneCheck {
    <#
    .SYNOPSIS
        Runs the locked-phone check and writes a console notice if unlocking is needed.
    #>
    param([int]$WaitMs = 0)

    if ($WaitMs -gt 0) {
        Start-Sleep -Milliseconds $WaitMs
    }

    $adbLines = @(& adb devices 2>$null)
    $hasUsb = if (Test-AdbHasAnyDevice -AdbDeviceLines $adbLines) { $false } else { Test-AndroidUsbDevicePresent }
    $hint = Get-LockedPhoneHint -AdbDeviceLines $adbLines -HasAndroidUsbDevice $hasUsb

    if ($null -ne $hint) {
        [Console]::WriteLine($hint)
    }
}

if (-not $NoRun -and $MyInvocation.InvocationName -ne '.') {
    Invoke-LockedPhoneCheck -WaitMs $DelayMs
}
